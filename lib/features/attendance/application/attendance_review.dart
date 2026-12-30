part of 'attendance_service.dart';

typedef AttendanceCursor = ({String day, String employee, String id});
typedef AttendanceReportRow = ({
  String id,
  String employee,
  String name,
  String? job,
  CalendarDate day,
  String zone,
  int revision,
  AttendanceTotals totals,
  bool conflict,
  bool outsideSchedule,
  int? approvedOvertime,
  bool approvalNeedsReview,
  bool reversed,
});
typedef AttendanceReportPage = ({
  List<AttendanceReportRow> rows,
  AttendanceCursor? next,
});
typedef AttendanceCashierCheck = ({bool identified, bool missing, int flags});

extension AttendanceReview on AttendanceService {
  Future<CalendarDate> storeDay() => _owner(
    (db) async => access.clock.today(await AttendanceService._zone(db)),
  );

  Future<({CalendarDate day, String zone})> calendarContext() =>
      _owner((db) async {
        final zone = await AttendanceService._zone(db);
        return (day: access.clock.today(zone), zone: zone);
      });

  /// No shared operational role is inferred to belong to an employee.
  /// This read occurs at the drawer entry point, outside checkout.
  Future<AttendanceCashierCheck> cashierCheck() {
    if (!supported) {
      return Future.value((identified: false, missing: false, flags: 0));
    }
    return database.read((db) => _cashierCheckOn(db, _hasOwnerDrawerAccess));
  }

  Future<AttendanceCashierCheck> _cashierCheckOn(
    DatabaseExecutor db,
    bool owner,
  ) async {
    final policy = await AttendanceService._configurationOn(db);
    if (policy.flags & AttendanceFlags.attendance == 0 ||
        policy.cashierFlags == 0) {
      return (identified: false, missing: false, flags: 0);
    }
    if (!owner) {
      return (identified: false, missing: false, flags: policy.cashierFlags);
    }
    await access.authorize(db);
    final zone = await AttendanceService._zone(db);
    final day = access.clock.today(zone);
    final rows = await db.query(
      'employees',
      columns: ['id'],
      where: "account='owner'",
    );
    if (rows.isEmpty) {
      return (identified: false, missing: false, flags: policy.cashierFlags);
    }
    final id = rows.single['id'] as String;
    final facts = await EmployeeService.effectiveAtOn(db, id, day);
    if (facts?.eligible != true || facts?.ownerLinked != true) {
      return (identified: false, missing: false, flags: policy.cashierFlags);
    }
    final open = await db.query(
      'attendance_sessions',
      columns: ['id'],
      where: "employee_id=? AND period=? AND state IN ('working','resting')",
      whereArgs: [id, facts!.period],
    );
    return (
      identified: true,
      missing: open.isEmpty,
      flags: policy.cashierFlags,
    );
  }

  Future<void> requireAttendanceForDrawerOn(
    DatabaseExecutor db, {
    required String operationKey,
    String? override,
  }) async {
    if (!supported) return;
    final check = await _cashierCheckOn(db, _hasOwnerDrawerAccess);
    if (!check.identified ||
        !check.missing ||
        check.flags & AttendanceService.cashierRequired == 0) {
      return;
    }
    if (override == null) throw const AppError('attendanceCashierRequired');
    final reason = AttendanceService._reason(override);
    await access.authorize(db);
    await db.insert('attendance_cashier_overrides', {
      'operation_key': operationKey,
      'recorded_at': access.clock.milliseconds,
      'reason': reason,
    });
    await access.audit(db, 'attendance_cashier_override');
  }

  bool get _hasOwnerDrawerAccess =>
      access.isUnlocked && access.role == ManagementRole.owner;

  Future<String> saveLeaveType({
    String? id,
    int? revision,
    required String label,
    required LeaveCategory category,
    required bool paid,
    required bool limited,
    bool active = true,
  }) => _owner((db) async {
    await AttendanceService._requireFeature(db, AttendanceFlags.leave);
    final name = label.trim();
    if (name.isEmpty || name.length > 80) {
      throw const AppError('attendanceInvalidLeave');
    }
    final key = id ?? _ids.next().value;
    final old = await _latestWorkRow(db, 'work_leave_types', key);
    if (old?['revision'] != revision || (id != null && old == null)) {
      throw const AppError('attendanceChanged');
    }
    await db.insert('work_leave_types', {
      'id': key,
      'revision': (revision ?? 0) + 1,
      'label': name,
      'category': category.name,
      'paid': paid ? 1 : 0,
      'limited': limited ? 1 : 0,
      'active': active ? 1 : 0,
      'recorded_at': access.clock.milliseconds,
    });
    await access.audit(db, 'work_leave_type_saved', entityId: key);
    return key;
  }, write: true);

  Future<List<Map<String, Object?>>> leaveTypes({
    String? after,
    String search = '',
  }) => _owner(
    (db) => db.rawQuery(
      '''
    SELECT t.* FROM work_leave_types t WHERE NOT EXISTS(
      SELECT 1 FROM work_leave_types n WHERE n.id=t.id AND n.revision>t.revision)
    ${after == null ? '' : 'AND t.id>?'}
    ${search.trim().isEmpty ? '' : 'AND instr(lower(t.label),lower(?))>0'}
    ORDER BY t.id LIMIT 50
  ''',
      [?after, if (search.trim().isNotEmpty) search.trim()],
    ),
  );

  Future<void> setLeaveQuota(
    String employee,
    String type,
    int year,
    int halfDays,
    String reason,
  ) => _owner((db) async {
    await AttendanceService._requireFeature(db, AttendanceFlags.leave);
    final why = AttendanceService._reason(reason);
    final leave = await _latestWorkRow(db, 'work_leave_types', type);
    if (leave == null ||
        year < 1900 ||
        year > 9999 ||
        halfDays < 0 ||
        halfDays < await _quotaUsedOn(db, employee, type, year)) {
      throw const AppError('attendanceInvalidQuota');
    }
    final prior = (await db.query(
      'work_leave_quota_revisions',
      where: 'employee_id=? AND type_id=? AND year=?',
      whereArgs: [employee, type, year],
      orderBy: 'revision DESC',
      limit: 1,
    )).singleOrNull;
    await db.insert('work_leave_quota_revisions', {
      'employee_id': employee,
      'type_id': type,
      'type_revision': leave['revision'],
      'year': year,
      'revision': ((prior?['revision'] as int?) ?? 0) + 1,
      'half_days': halfDays,
      'recorded_at': access.clock.milliseconds,
      'reason': why,
    });
    await access.audit(db, 'work_leave_quota_changed', entityId: employee);
  }, write: true);

  Future<({int? allowance, int used})> leaveQuota(
    String employee,
    String type,
    int year,
  ) => _owner(
    (db) async => (
      allowance: await _quotaAllowedOn(db, employee, type, year),
      used: await _quotaUsedOn(db, employee, type, year),
    ),
  );

  Future<String> requestLeave({
    required String employee,
    required String type,
    required CalendarDate start,
    required CalendarDate end,
    required LeavePortion portion,
    required String operation,
    required String reason,
    bool draft = false,
  }) => _owner((db) async {
    AttendanceService._operationKey(operation);
    await AttendanceService._requireFeature(db, AttendanceFlags.leave);
    final why = AttendanceService._reason(reason);
    final days = workDaysBetween(start, end) + 1;
    if (days < 1 || days > 366 || (days != 1 && portion != LeavePortion.full)) {
      throw const AppError('attendanceInvalidLeave');
    }
    final duplicate = await _operationOn(db, 'work_leave_revisions', operation);
    if (duplicate != null) {
      if (duplicate['employee_id'] == employee &&
          duplicate['type_id'] == type &&
          duplicate['start_day'] == start.iso &&
          duplicate['end_day'] == end.iso &&
          duplicate['portion'] == portion.name &&
          duplicate['reason'] == why &&
          duplicate['state'] == (draft ? 'draft' : 'pending')) {
        return duplicate['id'] as String;
      }
      throw const AppError('attendanceChanged');
    }
    final leave = await _latestWorkRow(db, 'work_leave_types', type);
    if (leave == null || leave['active'] != 1) {
      throw const AppError('attendanceInvalidLeave');
    }
    final facts = await _reviewRange(db, employee, start, end);
    final id = _ids.next().value;
    await db.insert('work_leave_revisions', {
      'id': id,
      'revision': 1,
      'operation_key': operation,
      'employee_id': employee,
      'type_id': type,
      'type_revision': leave['revision'],
      ..._sourceFacts(facts),
      'start_day': start.iso,
      'end_day': end.iso,
      'zone': await AttendanceService._zone(db),
      'portion': portion.name,
      'half_days': portion == LeavePortion.full ? days * 2 : 1,
      'state': draft ? 'draft' : 'pending',
      'recorded_at': access.clock.milliseconds,
      'reason': why,
    });
    await access.audit(db, 'work_leave_requested', entityId: id);
    return id;
  }, write: true);

  Future<void> decideLeave(
    String id,
    int revision,
    WorkDecision decision,
    String operation,
    String reason,
  ) => _owner((db) async {
    final row = await _decisionOn(
      db,
      'work_leave_revisions',
      id,
      revision,
      decision,
      operation,
      reason,
    );
    if (row == null) return;
    List<WorkInterval>? approvedSpans;
    String? approvedZone;
    if (decision == WorkDecision.approved) {
      final employee = row['employee_id'] as String;
      final start = CalendarDate(row['start_day'] as String);
      final end = CalendarDate(row['end_day'] as String);
      final facts = await _reviewRange(db, employee, start, end);
      if (facts.period != row['period']) {
        throw const AppError('attendanceEmployeeIneligible');
      }
      final overlaps = await db.rawQuery(
        '''
        SELECT 1 FROM work_leave_revisions r WHERE r.employee_id=?
          AND r.id<>? AND r.state='approved' AND r.start_day<=? AND r.end_day>=?
          AND (r.portion='full' OR ?='full' OR r.portion=?)
          AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n
            WHERE n.id=r.id AND n.revision>r.revision) LIMIT 1
      ''',
        [employee, id, end.iso, start.iso, row['portion'], row['portion']],
      );
      if (overlaps.isNotEmpty) throw const AppError('attendanceLeaveOverlap');
      final type = row['type_id'] as String;
      final typeRow = (await db.query(
        'work_leave_types',
        where: 'id=? AND revision=?',
        whereArgs: [type, row['type_revision']],
      )).single;
      if (typeRow['limited'] == 1) {
        final firstYear = int.parse(start.iso.substring(0, 4));
        final lastYear = int.parse(end.iso.substring(0, 4));
        for (var year = firstYear; year <= lastYear; year++) {
          final allowed = await _quotaAllowedOn(db, employee, type, year) ?? 0;
          final used = await _quotaUsedOn(db, employee, type, year, except: id);
          if (used + _leaveUnitsInYear(row, year) > allowed) {
            throw const AppError('attendanceInvalidQuota');
          }
        }
      }
      row.addAll(_sourceFacts(facts));
      final portion = LeavePortion.values.byName(row['portion'] as String);
      final policy = await _dayPolicyOn(db, start);
      if (database.schemaVersion >= attendanceHistoryVersion &&
          portion != LeavePortion.full &&
          policy != null &&
          policy.mode != WorkMode.free &&
          (await db.query(
            'work_leave_schedule_basis',
            columns: ['id'],
            where: 'id=?',
            whereArgs: [id],
          )).isEmpty) {
        final shifts = await _occurrencesOn(db, employee, start, policy.zone);
        if (shifts.isNotEmpty) {
          approvedSpans = leaveIntervals(shifts, portion);
          approvedZone = policy.zone;
          final peers = await db.rawQuery(
            '''
            SELECT i.start_at,i.end_at FROM work_leave_schedule_intervals i
            JOIN work_leave_revisions l ON l.id=i.id
            WHERE l.employee_id=? AND l.start_day=? AND l.id<>? AND l.state='approved'
              AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=l.id AND n.revision>l.revision)
          ''',
            [employee, start.iso, id],
          );
          if (approvedSpans.any(
            (span) => peers.any(
              (peer) =>
                  span.start < (peer['end_at'] as int) &&
                  (peer['start_at'] as int) < span.end,
            ),
          )) {
            throw const AppError('attendanceLeaveOverlap');
          }
        }
      }
    }
    await db.insert('work_leave_revisions', row);
    if (approvedSpans != null) {
      await db.insert('work_leave_schedule_basis', {
        'id': id,
        'approved_revision': row['revision'],
        'zone': approvedZone!,
      });
      for (final interval in approvedSpans) {
        await db.insert('work_leave_schedule_intervals', {
          'id': id,
          'start_at': interval.start,
          'end_at': interval.end,
        });
      }
    }
    await access.audit(db, 'work_leave_${decision.name}', entityId: id);
  }, write: true);

  Future<String> requestOvertime({
    required String employee,
    required CalendarDate day,
    String? sessionId,
    int? manualMinutes,
    WorkInterval? manualInterval,
    required String operation,
    required String reason,
  }) => _owner((db) async {
    AttendanceService._operationKey(operation);
    await AttendanceService._requireFeature(db, AttendanceFlags.overtime);
    final why = AttendanceService._reason(reason);
    final duplicate = await _operationOn(
      db,
      'work_overtime_revisions',
      operation,
    );
    final hasIntervals = database.schemaVersion >= attendanceHistoryVersion;
    if (manualInterval != null && (!hasIntervals || sessionId != null)) {
      throw const AppError('attendanceInvalidTime');
    }
    final manualDuration = manualInterval == null
        ? (manualMinutes ?? 0) * 60000
        : manualInterval.end - manualInterval.start;
    if (duplicate != null) {
      if (duplicate['employee_id'] == employee &&
          duplicate['work_day'] == day.iso &&
          duplicate['session_id'] == sessionId &&
          duplicate['reason'] == why &&
          (sessionId != null || duplicate['candidate_ms'] == manualDuration)) {
        final id = duplicate['id'] as String;
        if (!hasIntervals ||
            await _manualOvertimeInterval(db, id) == manualInterval) {
          return id;
        }
      }
      throw const AppError('attendanceChanged');
    }
    final zone = await AttendanceService._zone(db);
    if (day.iso.compareTo(access.clock.today(zone).iso) > 0) {
      throw const AppError('attendanceInvalidTime');
    }
    final facts = await AttendanceService._eligible(db, employee, day);
    int? sourceRevision;
    final int candidate;
    if (sessionId == null) {
      if (manualDuration < 60000 ||
          manualDuration > 86400000 ||
          (manualInterval != null &&
              (access.clock.dateAt(manualInterval.start, zone) != day ||
                  manualInterval.end > access.clock.milliseconds))) {
        throw const AppError('attendanceInvalidTime');
      }
      candidate = manualDuration;
    } else {
      final rows = await db.query(
        'attendance_sessions',
        where: "id=? AND employee_id=? AND work_day=? AND state='closed'",
        whereArgs: [sessionId, employee, day.iso],
      );
      final session = rows.singleOrNull;
      if (session == null ||
          session['period'] != facts.period ||
          await _sessionConflictOn(db, session)) {
        throw const AppError('attendanceOwnerReview');
      }
      final totals = attendanceTotals(
        session,
        await attendanceEventsOn(db, sessionId),
      );
      if (totals.overtimeCandidate == null || totals.overtimeCandidate == 0) {
        throw const AppError('attendanceInvalidTime');
      }
      candidate = totals.overtimeCandidate!;
      sourceRevision = session['revision'] as int;
    }
    final existing = await db.rawQuery(
      '''
      SELECT 1 FROM work_overtime_revisions r WHERE r.employee_id=? AND r.work_day=?
      AND r.session_id IS ${sessionId == null ? 'NULL' : '?'} AND r.state IN ('pending','approved')
      ${!hasIntervals || sessionId != null
          ? ''
          : manualInterval == null
          ? 'AND NOT EXISTS(SELECT 1 FROM work_overtime_intervals i WHERE i.id=r.id)'
          : 'AND EXISTS(SELECT 1 FROM work_overtime_intervals i WHERE i.id=r.id AND i.start_at=? AND i.end_at=?)'}
      AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=r.id AND n.revision>r.revision) LIMIT 1
    ''',
      [
        employee,
        day.iso,
        ?sessionId,
        if (manualInterval != null) ...[
          manualInterval.start,
          manualInterval.end,
        ],
      ],
    );
    if (existing.isNotEmpty) throw const AppError('attendanceChanged');
    final id = _ids.next().value;
    await db.insert('work_overtime_revisions', {
      'id': id,
      'revision': 1,
      'operation_key': operation,
      'employee_id': employee,
      ..._sourceFacts(facts),
      'session_id': sessionId,
      'session_revision': sourceRevision,
      'work_day': day.iso,
      'zone': zone,
      'candidate_ms': candidate,
      'state': 'pending',
      'recorded_at': access.clock.milliseconds,
      'reason': why,
    });
    if (manualInterval != null) {
      await db.insert('work_overtime_intervals', {
        'id': id,
        'start_at': manualInterval.start,
        'end_at': manualInterval.end,
      });
    }
    await access.audit(db, 'work_overtime_requested', entityId: id);
    return id;
  }, write: true);

  Future<void> decideOvertime(
    String id,
    int revision,
    WorkDecision decision,
    String operation,
    String reason, {
    int? minutes,
  }) => _owner((db) async {
    final row = await _decisionOn(
      db,
      'work_overtime_revisions',
      id,
      revision,
      decision,
      operation,
      reason,
      approvedMinutes: minutes,
      overtime: true,
    );
    if (row == null) return;
    if (decision == WorkDecision.approved) {
      if (minutes == null ||
          minutes < 0 ||
          minutes * 60000 > (row['candidate_ms'] as int)) {
        throw const AppError('attendanceInvalidTime');
      }
      final facts = await AttendanceService._eligible(
        db,
        row['employee_id'] as String,
        CalendarDate(row['work_day'] as String),
      );
      if (facts.period != row['period']) {
        throw const AppError('attendanceOwnerReview');
      }
      if (row['session_id'] case final String id) {
        final session = await _sessionOn(
          db,
          id,
          row['session_revision'] as int,
        );
        if (await _sessionConflictOn(db, session)) {
          throw const AppError('attendanceOwnerReview');
        }
      }
      if (database.schemaVersion >= attendanceHistoryVersion &&
          await _overtimeApprovalCollisionOn(db, row)) {
        throw const AppError('attendanceOvertimeOverlap');
      }
      row.addAll(_sourceFacts(facts));
    }
    await db.insert('work_overtime_revisions', {
      ...row,
      'approved_minutes': minutes,
    });
    await access.audit(db, 'work_overtime_${decision.name}', entityId: id);
  }, write: true);

  Future<Map<String, Object?>?> _decisionOn(
    DatabaseExecutor db,
    String table,
    String id,
    int revision,
    WorkDecision decision,
    String operation,
    String reason, {
    int? approvedMinutes,
    bool overtime = false,
  }) async {
    AttendanceService._operationKey(operation);
    final why = AttendanceService._reason(reason);
    final duplicate = await _operationOn(db, table, operation);
    if (duplicate != null) {
      if (duplicate['id'] == id &&
          duplicate['state'] == decision.name &&
          duplicate['reason'] == why &&
          (!overtime || duplicate['approved_minutes'] == approvedMinutes)) {
        return null;
      }
      throw const AppError('attendanceChanged');
    }
    final row = await _latestWorkRow(db, table, id);
    if (row == null ||
        row['revision'] != revision ||
        !validWorkDecision(
          WorkDecision.values.byName(row['state'] as String),
          decision,
        ) ||
        (overtime &&
            decision != WorkDecision.approved &&
            approvedMinutes != null)) {
      throw const AppError('attendanceChanged');
    }
    return {
      ...row,
      'revision': revision + 1,
      'state': decision.name,
      'reason': why,
      'operation_key': operation,
      'recorded_at': access.clock.milliseconds,
    };
  }

  Future<WorkInterval?> _manualOvertimeInterval(
    DatabaseExecutor db,
    String id,
  ) async {
    final interval = (await db.query(
      'work_overtime_intervals',
      where: 'id=?',
      whereArgs: [id],
    )).singleOrNull;
    return interval == null
        ? null
        : (start: interval['start_at'] as int, end: interval['end_at'] as int);
  }

  /// A duration-only request establishes no independent time interval. It
  /// can be approved alone, but cannot corroborate a second source that day.
  Future<bool> _overtimeApprovalCollisionOn(
    DatabaseExecutor db,
    Map<String, Object?> source,
  ) async {
    final id = source['id'] as String;
    final scope = CalendarDate(source['work_day'] as String);
    final result = await db.rawQuery(
      '''
      WITH active AS (
        SELECT r.id,r.work_day,r.session_id,i.start_at,i.end_at,s.first_at,s.last_at
        FROM work_overtime_revisions r LEFT JOIN work_overtime_intervals i ON i.id=r.id
        LEFT JOIN attendance_sessions s ON s.id=r.session_id
        WHERE r.employee_id=? AND r.period=? AND r.work_day BETWEEN ? AND ?
        AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=r.id AND n.revision>r.revision)
        AND (r.id=? OR r.state='approved')
      ) SELECT 1 FROM active a JOIN active b ON b.id<>a.id WHERE a.id=? AND (
        (a.work_day=b.work_day AND (
          (a.session_id IS NULL AND a.start_at IS NULL) OR (b.session_id IS NULL AND b.start_at IS NULL))) OR
        (coalesce(a.start_at,a.first_at)<coalesce(b.end_at,b.last_at) AND
         coalesce(b.start_at,b.first_at)<coalesce(a.end_at,a.last_at))
      ) LIMIT 1
    ''',
      [
        source['employee_id'],
        source['period'],
        moveWorkDay(scope, -1).iso,
        moveWorkDay(scope, 1).iso,
        id,
        id,
      ],
    );
    return result.isNotEmpty;
  }

  Future<List<Map<String, Object?>>> requests({
    required bool overtime,
    String? employee,
    ({int priority, String id})? after,
    WorkDecision? decision,
    CalendarDate? from,
    CalendarDate? to,
  }) => _owner((db) async {
    final table = overtime ? 'work_overtime_revisions' : 'work_leave_revisions';
    final start = overtime ? 'work_day' : 'start_day';
    final end = overtime ? 'work_day' : 'end_day';
    if (from != null && to != null && workDaysBetween(from, to) < 0) {
      throw const AppError('attendanceInvalidTime');
    }
    return db.rawQuery(
      '''
      SELECT r.*,CASE WHEN r.state='pending' THEN 0 ELSE 1 END AS priority
      FROM $table r WHERE NOT EXISTS(
        SELECT 1 FROM $table n WHERE n.id=r.id AND n.revision>r.revision)
      ${employee == null ? '' : 'AND r.employee_id=?'}
      ${decision == null ? '' : 'AND r.state=?'}
      ${from == null ? '' : 'AND r.$end>=?'} ${to == null ? '' : 'AND r.$start<=?'}
      ${after == null ? '' : "AND (CASE WHEN r.state='pending' THEN 0 ELSE 1 END,r.id)>(?,?)"}
      ORDER BY priority,r.id LIMIT 50
    ''',
      [
        ?employee,
        ?decision?.name,
        ?from?.iso,
        ?to?.iso,
        if (after != null) ...[after.priority, after.id],
      ],
    );
  });

  Future<AttendanceReportPage> report(
    CalendarDate from,
    CalendarDate to, {
    String? employee,
    AttendanceCursor? after,
  }) => _owner((db) => _reportOn(db, from, to, employee, after));

  Future<AttendanceReportPage> _reportOn(
    DatabaseExecutor db,
    CalendarDate from,
    CalendarDate to,
    String? employee,
    AttendanceCursor? after, {
    int pageSize = 50,
  }) async {
    if (workDaysBetween(from, to) < 0 || workDaysBetween(from, to) > 366) {
      throw const AppError('attendanceInvalidTime');
    }
    final rows = await db.rawQuery(
      '''
      SELECT s.*,r.name,r.job FROM attendance_sessions s
      JOIN employee_revisions r ON r.employee_id=s.employee_id AND r.revision=s.recorded_revision
      WHERE s.work_day BETWEEN ? AND ? ${employee == null ? '' : 'AND s.employee_id=?'}
      ${after == null ? '' : 'AND (s.work_day,s.employee_id,s.id)>(?,?,?)'}
      ORDER BY s.work_day,s.employee_id,s.id LIMIT ?
    ''',
      [
        from.iso,
        to.iso,
        ?employee,
        if (after != null) ...[after.day, after.employee, after.id],
        pageSize + 1,
      ],
    );
    final page = rows.take(pageSize).toList();
    if (page.isEmpty) return (rows: <AttendanceReportRow>[], next: null);
    final placeholders = List.filled(page.length, '?').join(',');
    final ids = page.map((row) => row['id']).toList();
    final events = await db.rawQuery('''
      SELECT e.* FROM attendance_event_revisions e WHERE e.session_id IN ($placeholders)
      AND NOT EXISTS(SELECT 1 FROM attendance_event_revisions n
        WHERE n.session_id=e.session_id AND n.event_no=e.event_no AND n.version>e.version)
      ORDER BY session_id,event_no
    ''', ids);
    final overtime = await db.rawQuery('''
      SELECT r.* ${database.schemaVersion < attendanceHistoryVersion ? '' : ',${_ambiguousOvertimeSql('r')} AS ambiguous'}
      FROM work_overtime_revisions r WHERE r.session_id IN ($placeholders)
      AND r.state='approved' AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n
        WHERE n.id=r.id AND n.revision>r.revision)
    ''', ids);
    final bySession = <String, List<Map<String, Object?>>>{};
    for (final row in events) {
      bySession.putIfAbsent(row['session_id'] as String, () => []).add(row);
    }
    final approvals = {
      for (final row in overtime) row['session_id'] as String: row,
    };
    final conflict = await _sessionConflictsOn(db, page);
    return (
      rows: [
        for (final row in page)
          (
            id: row['id'] as String,
            employee: row['employee_id'] as String,
            name: row['name'] as String,
            job: row['job'] as String?,
            day: CalendarDate(row['work_day'] as String),
            zone: row['zone'] as String,
            revision: row['revision'] as int,
            totals: attendanceTotals(row, bySession[row['id']]!),
            conflict: conflict.contains(row['id']),
            outsideSchedule:
                row['scheduled_start'] == null &&
                row['mode'] != WorkMode.free.name,
            approvedOvertime: approvals[row['id']]?['approved_minutes'] as int?,
            approvalNeedsReview:
                approvals[row['id']] != null &&
                (approvals[row['id']]!['session_revision'] != row['revision'] ||
                    approvals[row['id']]!['ambiguous'] == 1 ||
                    conflict.contains(row['id'])),
            reversed: row['state'] == 'reversed',
          ),
      ],
      next: rows.length <= pageSize
          ? null
          : (
              day: page.last['work_day'] as String,
              employee: page.last['employee_id'] as String,
              id: page.last['id'] as String,
            ),
    );
  }
}

/// V86 could approve a duration-only entry beside a session. Preserve both
/// decisions and mark the attribution as ambiguous until it is reviewed.
String _ambiguousOvertimeSql(String row) =>
    '''EXISTS(
  SELECT 1 FROM work_overtime_revisions peer
  WHERE peer.id<>$row.id AND peer.employee_id=$row.employee_id AND peer.work_day=$row.work_day
    AND peer.period=$row.period AND peer.state='approved' AND $row.state='approved'
    AND ((peer.session_id IS NULL AND NOT EXISTS(SELECT 1 FROM work_overtime_intervals i WHERE i.id=peer.id))
      OR ($row.session_id IS NULL AND NOT EXISTS(SELECT 1 FROM work_overtime_intervals i WHERE i.id=$row.id)))
    AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=peer.id AND n.revision>peer.revision))''';

Map<String, Object?> _sourceFacts(EmployeeEffectiveFacts facts) => {
  'period': facts.period,
  'recorded_revision': facts.recordedSnapshot.revision,
  'period_revision': facts.periodSnapshot.revision,
  'status_revision': facts.statusSnapshot?.revision,
};

Future<Map<String, Object?>?> _operationOn(
  DatabaseExecutor db,
  String table,
  String operation,
) async => (await db.query(
  table,
  where: 'operation_key=?',
  whereArgs: [operation],
)).singleOrNull;

Future<EmployeeEffectiveFacts> _reviewRange(
  DatabaseExecutor db,
  String employee,
  CalendarDate start,
  CalendarDate end,
) async {
  final facts = await AttendanceService._eligible(db, employee, start);
  final days = workDaysBetween(start, end);
  for (var first = 1; first <= days; first += 150) {
    final items = await EmployeeService.effectiveBatchOn(db, [
      for (var i = first; i <= days && i < first + 150; i++)
        (employee, moveWorkDay(start, i)),
    ]);
    if (items.any(
      (item) => item?.eligible != true || item?.period != facts.period,
    )) {
      throw const AppError('attendanceEmployeeIneligible');
    }
  }
  return facts;
}

Future<int?> _quotaAllowedOn(
  DatabaseExecutor db,
  String employee,
  String type,
  int year,
) async =>
    (await db.query(
          'work_leave_quota_revisions',
          columns: ['half_days'],
          where: 'employee_id=? AND type_id=? AND year=?',
          whereArgs: [employee, type, year],
          orderBy: 'revision DESC',
          limit: 1,
        )).singleOrNull?['half_days']
        as int?;

int _leaveUnitsInYear(Map<String, Object?> row, int year) {
  final first = '$year-01-01';
  final last = '$year-12-31';
  final start = row['start_day'] as String;
  final end = row['end_day'] as String;
  if (start.compareTo(last) > 0 || end.compareTo(first) < 0) return 0;
  if (row['portion'] != LeavePortion.full.name) return 1;
  return 2 *
      (workDaysBetween(
            CalendarDate(start.compareTo(first) < 0 ? first : start),
            CalendarDate(end.compareTo(last) > 0 ? last : end),
          ) +
          1);
}

Future<int> _quotaUsedOn(
  DatabaseExecutor db,
  String employee,
  String type,
  int year, {
  String? except,
}) async {
  final result = await db.rawQuery(
    '''
    SELECT COALESCE(SUM(CASE WHEN r.portion='full' THEN 2*(CAST(
      julianday(min(r.end_day,?))-julianday(max(r.start_day,?)) AS INTEGER)+1)
      ELSE 1 END),0) AS units
    FROM work_leave_revisions r WHERE r.employee_id=? AND r.type_id=?
    AND r.state='approved' AND r.start_day<=? AND r.end_day>=?
    ${except == null ? '' : 'AND r.id<>?'}
    AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=r.id AND n.revision>r.revision)
  ''',
    [
      '$year-12-31',
      '$year-01-01',
      employee,
      type,
      '$year-12-31',
      '$year-01-01',
      ?except,
    ],
  );
  return result.single['units'] as int;
}

extension on AttendanceService {
  Future<bool> _sessionConflictOn(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async => (await _sessionConflictsOn(db, [row])).isNotEmpty;

  Future<Set<String>> _sessionConflictsOn(
    DatabaseExecutor db,
    List<Map<String, Object?>> rows, {
    int? through,
  }) async {
    if (rows.isEmpty) return {};
    final conflicts = <String>{};
    final requests = <(String, CalendarDate), Set<(String, int)>>{};
    for (final row in rows) {
      final day = CalendarDate(row['work_day'] as String);
      final zone = row['zone'] as String;
      final first = access.clock.dateAt(row['first_at'] as int, zone);
      final last = access.clock.dateAt(row['last_at'] as int, zone);
      final id = row['id'] as String;
      final period = row['period'] as int;
      final employee = row['employee_id'] as String;
      final duration = workDaysBetween(first, last);
      if (duration > 31) conflicts.add(id);
      for (final date in {
        day,
        last,
        for (var i = 0; i <= duration && i <= 31; i++) moveWorkDay(first, i),
      }) {
        requests.putIfAbsent((employee, date), () => {}).add((id, period));
      }
    }
    final keys = requests.keys.toList();
    for (var offset = 0; offset < keys.length; offset += 150) {
      final chunk = keys.skip(offset).take(150).toList();
      final facts = await EmployeeService.effectiveBatchOn(
        db,
        chunk,
        throughRevision: through == null ? null : 0x1fffffffffffff,
        recordedBy: through,
      );
      for (final (index, fact) in facts.indexed) {
        for (final (id, period) in requests[chunk[index]]!) {
          if (fact?.eligible != true || fact?.period != period) {
            conflicts.add(id);
          }
        }
      }
    }
    final placeholders = List.filled(rows.length, '?').join(',');
    final scoped = database.schemaVersion >= attendanceHistoryVersion;
    final leave = await db.rawQuery(
      '''
      ${through == null ? '' : 'WITH projected(id,employee_id,period,work_day,first_at,last_at,state) AS (VALUES ${List.filled(rows.length, '(?,?,?,?,?,?,?)').join(',')})'}
      SELECT s.id FROM ${through == null ? 'attendance_sessions' : 'projected'} s
      WHERE s.id IN ($placeholders) AND (
        EXISTS(SELECT 1 FROM work_leave_revisions l JOIN work_leave_types t
          ON t.id=l.type_id AND t.revision=l.type_revision
          WHERE l.employee_id=s.employee_id AND l.period=s.period AND l.start_day<=s.work_day
          AND l.end_day>=s.work_day AND l.state='approved'
          AND t.category<>'fieldWork'
          ${through == null ? '' : 'AND l.recorded_at<=?'}
          ${scoped ? '''AND (l.portion='full' OR NOT EXISTS(SELECT 1 FROM work_leave_schedule_basis b WHERE b.id=l.id)
             OR EXISTS(SELECT 1 FROM work_leave_schedule_intervals i WHERE i.id=l.id
               AND i.end_at>s.first_at AND (i.start_at<s.last_at OR (s.state='working' AND i.start_at=s.first_at))))''' : ''}
          AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=l.id AND n.revision>l.revision
            ${through == null ? '' : 'AND n.recorded_at<=?'}))
        OR (SELECT ${scoped ? "CASE WHEN c.assignment_id IS NULL THEN a.kind ELSE 'clear' END" : 'a.kind'} FROM work_assignment_revisions a
          ${scoped ? 'JOIN work_assignment_periods p ON p.assignment_id=a.id AND p.period=s.period LEFT JOIN work_week_cleared_days c ON c.assignment_id=a.id' : ''}
          WHERE a.employee_id=s.employee_id AND a.start_day=s.work_day AND a.active=1
          ${through == null ? '' : 'AND a.recorded_at<=?'}
          AND a.kind IN ('holiday','override') AND NOT EXISTS(
            SELECT 1 FROM work_assignment_revisions n WHERE n.id=a.id AND n.revision>a.revision
              ${through == null ? '' : 'AND n.recorded_at<=?'})
          ORDER BY a.recorded_at DESC,a.rowid DESC LIMIT 1)='holiday'
      )
    ''',
      [
        if (through != null)
          for (final row in rows) ...[
            row['id'],
            row['employee_id'],
            row['period'],
            row['work_day'],
            row['first_at'],
            row['last_at'],
            row['state'],
          ],
        for (final row in rows) row['id'],
        if (through != null) ...[through, through, through, through],
      ],
    );
    conflicts.addAll(leave.map((row) => row['id'] as String));
    return conflicts;
  }
}
