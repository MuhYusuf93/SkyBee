part of 'attendance_service.dart';

typedef AttendanceDayRow = ({
  CalendarDate day,
  String employee,
  String name,
  String? job,
  List<WorkOccurrence> shifts,
  List<String> statuses,
  int? first,
  int? last,
  int? assessableMilliseconds,
  int? actualMilliseconds,
});

typedef AttendanceAdministrativeRow = ({
  String id,
  int revision,
  String? sessionId,
  int? sessionRevision,
  WorkInterval? manualInterval,
  String name,
  String kind,
  WorkDecision decision,
  CalendarDate start,
  CalendarDate end,
  LeavePortion? portion,
  bool? paid,
  int? candidate,
  int? approved,
  bool conflict,
});

typedef AttendanceSelection = ({
  List<AttendanceReportRow> sessions,
  List<AttendanceAdministrativeRow> administrative,
  List<AttendanceDayRow> days,
});

num? attendanceLeaveDays(
  AttendanceAdministrativeRow item,
  CalendarDate from,
  CalendarDate to,
) {
  if (item.portion == null || item.decision != WorkDecision.approved) {
    return null;
  }
  final first = item.start.iso.compareTo(from.iso) < 0 ? from : item.start;
  final last = item.end.iso.compareTo(to.iso) > 0 ? to : item.end;
  final days = workDaysBetween(first, last) + 1;
  if (days <= 0) return null;
  return item.portion == LeavePortion.full ? days : 0.5;
}

({
  int present,
  int late,
  int incomplete,
  int review,
  int presence,
  int breaks,
  int net,
})
attendanceAggregate(Iterable<AttendanceReportRow> rows) {
  final present = <(String, CalendarDate)>{}, late = <(String, CalendarDate)>{};
  var incomplete = 0, review = 0, presence = 0, breaks = 0, net = 0;
  for (final row in rows) {
    if (row.reversed) continue;
    final day = (row.employee, row.day);
    final totals = row.totals;
    present.add(day);
    if ((totals.lateBeyondGrace ?? 0) > 0) late.add(day);
    if (totals.presence == null) incomplete++;
    if (row.conflict || totals.anomaly || row.approvalNeedsReview) review++;
    presence += totals.presence ?? 0;
    breaks += totals.breakTime ?? 0;
    net += totals.net ?? 0;
  }
  return (
    present: present.length,
    late: late.length,
    incomplete: incomplete,
    review: review,
    presence: presence,
    breaks: breaks,
    net: net,
  );
}

extension AttendanceDashboard on AttendanceService {
  Future<({List<AttendanceDayRow> rows, EmployeeCursor? next})> dayOverview(
    CalendarDate day, {
    String? employeeId,
    EmployeeCursor? after,
  }) => _owner((db) => _dayOverviewOn(db, day, employeeId, after));

  Future<({List<AttendanceDayRow> rows, EmployeeCursor? next})> _dayOverviewOn(
    DatabaseExecutor db,
    CalendarDate day,
    String? employeeId,
    EmployeeCursor? after,
  ) async {
    final profiles = await _attendanceProfilesOn(db, employeeId, after);
    final shown = profiles.take(25).toList();
    return (
      rows: await _projectDaysOn(db, shown, [day]),
      next: profiles.length <= 25
          ? null
          : (
              nameKey: shown.last['name_key'] as String,
              id: shown.last['id'] as String,
            ),
    );
  }

  Future<List<Map<String, Object?>>> _attendanceProfilesOn(
    DatabaseExecutor db,
    String? employeeId,
    EmployeeCursor? after, {
    int? through,
  }) {
    final filters = [
      if (employeeId != null) 'id=?',
      if (after != null) '(name_key,id)>(?,?)',
      if (through != null)
        'EXISTS(SELECT 1 FROM employee_revisions r WHERE r.employee_id=employees.id AND r.recorded_at<=?)',
    ];
    return db.query(
      'employees',
      columns: ['id', 'name', 'name_key', 'job'],
      where: filters.isEmpty ? null : filters.join(' AND '),
      whereArgs: [
        ?employeeId,
        if (after != null) ...[after.nameKey, after.id],
        ?through,
      ],
      orderBy: 'name_key,id',
      limit: 26,
    );
  }

  /// Reuse the same status classifier across the dashboard and period views.
  /// Five dates by 25 profiles keep effective employment lookup at 125 keys.
  Future<List<AttendanceDayRow>> _projectDaysOn(
    DatabaseExecutor db,
    List<Map<String, Object?>> shown,
    List<CalendarDate> dates, {
    int? through,
  }) async {
    if (shown.isEmpty) return [];
    final defaultZone = await AttendanceService._zone(db);
    final policies = {
      for (final day in dates)
        day: await _dayPolicyOn(db, day, through: through),
    };
    final now = through ?? access.clock.milliseconds;
    final scoped = database.schemaVersion >= attendanceHistoryVersion;
    final ids = shown.map((row) => row['id'] as String).toList();
    final placeholders = List.filled(ids.length, '?').join(',');
    final dayPlaceholders = List.filled(dates.length, '?').join(',');
    final plans = await db.rawQuery(
      '''
      SELECT a.*,s.label,s.color,s.start_minute,s.end_minute,s.break_mode,
        s.break_minutes,s.late_grace,s.early_grace,s.overtime,s.archived
        ${scoped ? ',p.period AS assignment_period,c.assignment_id AS cleared_day' : ''}
      FROM work_assignment_revisions a LEFT JOIN work_shift_revisions s
        ON s.id=a.shift_id AND s.revision=a.shift_revision
      ${scoped ? 'LEFT JOIN work_assignment_periods p ON p.assignment_id=a.id LEFT JOIN work_week_cleared_days c ON c.assignment_id=a.id' : ''}
      WHERE a.employee_id IN ($placeholders) AND a.active=1 AND a.start_day<=?
        AND (a.end_day IS NULL OR a.end_day>=?)
        ${through == null ? '' : 'AND a.recorded_at<=?'}
        AND NOT EXISTS(SELECT 1 FROM work_assignment_revisions n WHERE n.id=a.id AND n.revision>a.revision
          ${through == null ? '' : 'AND n.recorded_at<=?'})
      ORDER BY a.recorded_at DESC,a.rowid DESC
    ''',
      [...ids, dates.last.iso, dates.first.iso, ?through, ?through],
    );
    final administrative = await db.rawQuery(
      '''
      SELECT l.id,l.employee_id,l.state,l.period,l.portion,l.start_day,l.end_day,t.category FROM work_leave_revisions l JOIN work_leave_types t
        ON t.id=l.type_id AND t.revision=l.type_revision
      WHERE l.employee_id IN ($placeholders) AND l.start_day<=? AND l.end_day>=?
      ${through == null ? '' : 'AND l.recorded_at<=?'}
      AND l.state IN ('approved','pending') AND NOT EXISTS(
        SELECT 1 FROM work_leave_revisions n WHERE n.id=l.id AND n.revision>l.revision
          ${through == null ? '' : 'AND n.recorded_at<=?'})
    ''',
      [...ids, dates.last.iso, dates.first.iso, ?through, ?through],
    );
    final leaveSpans = scoped
        ? await _savedLeaveIntervals(db, administrative)
        : <String, List<WorkInterval>>{};
    // Each batch has at most five dates. Equality probes on the report index
    // avoid scanning the full attendance history for each of the 25 employees.
    final sessions = await db.rawQuery(
      '''
      SELECT s.* FROM attendance_sessions s WHERE work_day IN ($dayPlaceholders) AND employee_id IN ($placeholders)
      ${through == null ? "AND state<>'reversed'" : '''AND NOT EXISTS(
        SELECT 1 FROM attendance_reversals r WHERE r.session_id=s.id AND r.recorded_at<=?)'''}
      ORDER BY first_at,id
    ''',
      [for (final day in dates) day.iso, ...ids, ?through],
    );
    final classifiedSessions = through == null
        ? sessions
        : await _calendarSessionsAsOf(db, sessions, through);
    final conflicts = <String>{};
    for (var offset = 0; offset < classifiedSessions.length; offset += 80) {
      conflicts.addAll(
        await _sessionConflictsOn(
          db,
          classifiedSessions.skip(offset).take(80).toList(),
          through: through,
        ),
      );
    }
    final effective = await EmployeeService.effectiveBatchOn(
      db,
      [
        for (final day in dates)
          for (final id in ids) (id, day),
      ],
      throughRevision: through == null ? null : 0x1fffffffffffff,
      recordedBy: through,
    );
    final plansByEmployee = <String, List<Map<String, Object?>>>{};
    final leaveByEmployee = <String, List<Map<String, Object?>>>{};
    final sessionsByDay = <(String, String), List<Map<String, Object?>>>{};
    for (final plan in plans) {
      plansByEmployee
          .putIfAbsent(plan['employee_id'] as String, () => [])
          .add(plan);
    }
    for (final leave in administrative) {
      leaveByEmployee
          .putIfAbsent(leave['employee_id'] as String, () => [])
          .add(leave);
    }
    for (final session in classifiedSessions) {
      sessionsByDay
          .putIfAbsent((
            session['employee_id'] as String,
            session['work_day'] as String,
          ), () => [])
          .add(session);
    }
    final result = <AttendanceDayRow>[];
    for (final (dateIndex, day) in dates.indexed) {
      final policy = policies[day];
      final zone = policy?.zone ?? defaultZone;
      final weekdays = workWeekdayBit(day);
      for (final (index, employee) in ids.indexed) {
        final person = shown[index];
        final facts = effective[dateIndex * ids.length + index];
        final matching =
            (plansByEmployee[employee] ?? const <Map<String, Object?>>[]).where(
              (row) =>
                  (row['weekdays'] as int) & weekdays != 0 &&
                  (row['start_day'] as String).compareTo(day.iso) <= 0 &&
                  (row['end_day'] == null ||
                      (row['end_day'] as String).compareTo(day.iso) >= 0),
            );
        final unresolvedPlan =
            scoped &&
            matching.any(
              (row) =>
                  row['assignment_period'] == null ||
                  (!((facts?.eligible ?? false)) &&
                      row['assignment_period'] == facts?.period),
            );
        final ownPlans = _chooseOccurrenceRows(
          matching
              .where(
                (row) =>
                    !scoped ||
                    (facts?.eligible == true &&
                        row['assignment_period'] == facts?.period),
              )
              .toList(),
        );
        final holiday = ownPlans.any(
          (p) => p['kind'] == 'holiday' && p['cleared_day'] == null,
        );
        final shifts = <WorkOccurrence>[];
        var invalidTime = false;
        for (final plan in ownPlans.where((row) => row['shift_id'] != null)) {
          final shift = WorkShift.fromRow(plan);
          try {
            final span = shift.interval(access.clock, day, zone);
            shifts.add((
              id: plan['id'] as String,
              revision: plan['revision'] as int,
              day: day,
              shift: shift,
              start: span.start,
              end: span.end,
            ));
          } on AppError {
            invalidTime = true;
          }
        }
        shifts.sort((a, b) => a.start.compareTo(b.start));
        final own =
            sessionsByDay[(employee, day.iso)] ??
            const <Map<String, Object?>>[];
        if (through != null && own.length > 1) {
          own.sort(
            (a, b) => (a['first_at'] as int).compareTo(b['first_at'] as int),
          );
        }
        final leave =
            (leaveByEmployee[employee] ?? const <Map<String, Object?>>[]).where(
              (row) =>
                  (row['start_day'] as String).compareTo(day.iso) <= 0 &&
                  (row['end_day'] as String).compareTo(day.iso) >= 0,
            );
        final approved = leave
            .where(
              (row) =>
                  row['state'] == 'approved' && row['period'] == facts?.period,
            )
            .toList();
        final eligible = facts?.eligible == true;
        final excused = approved;
        final uncertainLeave = excused.any(
          (row) =>
              row['portion'] != 'full' && !leaveSpans.containsKey(row['id']),
        );
        final expected = shifts
            .map((shift) => (start: shift.start, end: shift.end))
            .toList();
        final exclusions = [
          for (final row in excused) ...?leaveSpans[row['id']],
        ];
        final working = excused.any((row) => row['portion'] == 'full')
            ? <WorkInterval>[]
            : subtractWorkIntervals(expected, exclusions);
        final unworked = working
            .where(
              (span) => !own.any(
                (session) =>
                    (session['first_at'] as int) < span.end &&
                    (session['state'] != 'closed' ||
                        (session['last_at'] as int) > span.start),
              ),
            )
            .toList();
        final assess =
            policy != null &&
            policy.mode != WorkMode.free &&
            policy.flags & AttendanceFlags.attendance != 0 &&
            eligible &&
            !holiday &&
            !uncertainLeave;
        final overlapping = shifts.indexed.any(
          (entry) => entry.$1 > 0 && shifts[entry.$1 - 1].end > entry.$2.start,
        );
        final review =
            invalidTime ||
            uncertainLeave ||
            unresolvedPlan ||
            (!eligible && ownPlans.isNotEmpty) ||
            own.any(
              (row) =>
                  row['history_anomaly'] == true ||
                  conflicts.contains(row['id']),
            ) ||
            through != null && overlapping;
        final completeHistory =
            through != null &&
            own.isNotEmpty &&
            !review &&
            own.every((row) => row['history_net'] is int) &&
            !own.indexed.any(
              (entry) =>
                  entry.$1 > 0 &&
                  (own[entry.$1 - 1]['last_at'] as int) >
                      (entry.$2['first_at'] as int),
            );
        if (!eligible &&
            !unresolvedPlan &&
            own.isEmpty &&
            ownPlans.isEmpty &&
            leave.isEmpty) {
          continue;
        }
        result.add((
          day: day,
          employee: employee,
          name:
              facts?.recordedSnapshot.name ??
              (through == null ? person['name'] as String : ''),
          job: through == null
              ? facts?.recordedSnapshot.job ?? person['job'] as String?
              : facts?.recordedSnapshot.job,
          shifts: shifts,
          first: own.firstOrNull?['first_at'] as int?,
          last: own.lastOrNull?['last_at'] as int?,
          assessableMilliseconds:
              !assess ||
                  review ||
                  working.isEmpty ||
                  working.any((span) => now < span.end)
              ? null
              : working.fold<int>(
                  0,
                  (sum, span) => sum + span.end - span.start,
                ),
          actualMilliseconds: completeHistory
              ? own.fold<int>(
                  0,
                  (sum, row) => sum + (row['history_net'] as int),
                )
              : null,
          statuses: [
            if (own.isNotEmpty) 'attendancePresent',
            if (own.any((row) => row['state'] != 'closed'))
              'attendanceIncomplete',
            if (own.any((row) {
              final start = row['scheduled_start'] as int?;
              final end = row['scheduled_end'] as int?;
              if (start == null || end == null || uncertainLeave) return false;
              final allowed = subtractWorkIntervals([
                (start: start, end: end),
              ], exclusions);
              if (allowed.isEmpty ||
                  excused.any((leave) => leave['portion'] == 'full')) {
                return false;
              }
              return (row['first_at'] as int) >
                  allowed.first.start + (row['late_grace'] as int) * 60000;
            }))
              'attendanceLate',
            if (holiday) 'attendanceCategory_holiday',
            for (final row in approved) 'attendanceCategory_${row['category']}',
            if (leave.any((row) => row['state'] == 'pending'))
              'attendanceDecision_pending',
            if (assess && unworked.any((span) => now >= span.end))
              own.isNotEmpty ||
                      working.fold(0, (n, span) => n + span.end - span.start) <
                          expected.fold(
                            0,
                            (n, span) => n + span.end - span.start,
                          )
                  ? 'attendancePartialAbsent'
                  : 'attendanceAbsent',
            if (assess && unworked.any((span) => now < span.end))
              'attendanceNotYet',
            if (policy == null && (ownPlans.isNotEmpty || unresolvedPlan))
              'attendanceLegacyPolicy',
            if (review) 'attendanceOwnerReview',
          ],
        ));
      }
    }
    return result;
  }

  /// Replay the same recorded events used by payroll and attendance reports.
  /// Current session state can reflect a correction or reversal after cutoff.
  Future<List<Map<String, Object?>>> _calendarSessionsAsOf(
    DatabaseExecutor db,
    List<Map<String, Object?>> sessions,
    int through,
  ) async {
    final result = <Map<String, Object?>>[];
    for (var offset = 0; offset < sessions.length; offset += 120) {
      final batch = sessions.skip(offset).take(120).toList();
      final ids = List.filled(batch.length, '?').join(',');
      final events = await db.rawQuery(
        '''
        SELECT e.* FROM attendance_event_revisions e
        WHERE e.session_id IN ($ids) AND e.recorded_at<=? AND NOT EXISTS(
          SELECT 1 FROM attendance_event_revisions n WHERE n.session_id=e.session_id
            AND n.event_no=e.event_no AND n.version>e.version AND n.recorded_at<=?)
        ORDER BY e.session_id,e.event_no''',
        [for (final row in batch) row['id'], through, through],
      );
      final grouped = <Object?, List<Map<String, Object?>>>{};
      for (final event in events) {
        grouped.putIfAbsent(event['session_id'], () => []).add(event);
      }
      for (final row in batch) {
        final history = grouped[row['id']];
        if (history == null) continue;
        final totals = attendanceTotals(row, history);
        result.add({
          ...row,
          'first_at': totals.first,
          'last_at': totals.last,
          'state': switch (history.last['action']) {
            'leave' => 'closed',
            'breakStart' => 'resting',
            _ => 'working',
          },
          'history_anomaly':
              totals.anomaly ||
              history.any((event) => (event['actual_at'] as int) > through),
          'history_net': totals.net,
          'history_late': totals.lateBeyondGrace,
          'history_early': totals.earlyBeyondGrace,
        });
      }
    }
    return result;
  }

  /// The same bounded report reader supplies detail and exports.
  Future<List<AttendanceReportRow>> reportSelection(
    CalendarDate from,
    CalendarDate to, {
    String? employee,
    required int limit,
  }) => _owner((db) => _selectedSessionsOn(db, from, to, employee, limit));

  /// Export and screen summaries use one lease for both actual records and
  /// latest administrative decisions. Inclusive calendar dates are retained.
  Future<AttendanceSelection> reportWithAdministration(
    CalendarDate from,
    CalendarDate to, {
    String? employee,
    required int limit,
    bool includeDays = false,
  }) => _owner(
    (db) async => (
      sessions: await _selectedSessionsOn(db, from, to, employee, limit),
      administrative: await _administrationOn(db, from, to, employee, limit),
      days: includeDays
          ? await _selectedDaysOn(db, from, to, employee, limit)
          : <AttendanceDayRow>[],
    ),
  );

  Future<List<AttendanceReportRow>> _selectedSessionsOn(
    DatabaseExecutor db,
    CalendarDate from,
    CalendarDate to,
    String? employee,
    int limit,
  ) async {
    if (limit < 1 || limit > 15000) throw const AppError('m59FileLimit');
    final result = <AttendanceReportRow>[];
    AttendanceCursor? cursor;
    do {
      final page = await _reportOn(
        db,
        from,
        to,
        employee,
        cursor,
        pageSize: 150,
      );
      result.addAll(page.rows);
      if (result.length > limit) throw const AppError('m59FileLimit');
      cursor = page.next;
    } while (cursor != null);
    return result;
  }

  Future<List<AttendanceDayRow>> _selectedDaysOn(
    DatabaseExecutor db,
    CalendarDate first,
    CalendarDate last,
    String? employee,
    int limit, {
    int? through,
  }) async {
    final people = employee == null
        ? (await db.rawQuery(
                'SELECT count(*) AS count FROM employees',
              )).single['count']
              as int
        : 1;
    final days = workDaysBetween(first, last) + 1;
    if (days < 1 || days > 367 || people * days > 75000) {
      throw const AppError('m59FileLimit');
    }
    final result = <AttendanceDayRow>[];
    for (var offset = 0; offset < days; offset += 5) {
      final dates = [
        for (var index = offset; index < offset + 5 && index < days; index++)
          moveWorkDay(first, index),
      ];
      EmployeeCursor? cursor;
      do {
        final profiles = await _attendanceProfilesOn(
          db,
          employee,
          cursor,
          through: through,
        );
        final shown = profiles.take(25).toList();
        final rows = await _projectDaysOn(db, shown, dates, through: through);
        result.addAll(
          rows.where((row) => row.shifts.isNotEmpty || row.statuses.isNotEmpty),
        );
        if (result.length > limit) throw const AppError('m59FileLimit');
        cursor = profiles.length <= 25
            ? null
            : (
                nameKey: shown.last['name_key'] as String,
                id: shown.last['id'] as String,
              );
      } while (cursor != null);
    }
    result.sort((a, b) {
      final byDay = a.day.iso.compareTo(b.day.iso);
      if (byDay != 0) return byDay;
      final byName = a.name.compareTo(b.name);
      return byName != 0 ? byName : a.employee.compareTo(b.employee);
    });
    return result;
  }

  Future<List<AttendanceAdministrativeRow>> _administrationOn(
    DatabaseExecutor db,
    CalendarDate from,
    CalendarDate to,
    String? employee,
    int limit,
  ) async {
    final where = employee == null ? '' : 'AND a.employee_id=?';
    final recorded = database.schemaVersion >= attendanceHistoryVersion;
    final rows = await db.rawQuery(
      '''
      SELECT a.id AS id,a.employee_id AS employee_id,a.period,r.name,
        a.start_day AS start_day,a.end_day,a.state,
        t.category,a.portion,t.paid,NULL AS candidate,NULL AS approved,0 AS revised,
        a.revision,NULL AS session_id,NULL AS session_revision,NULL AS manual_start,NULL AS manual_end
      FROM work_leave_revisions a JOIN work_leave_types t ON t.id=a.type_id AND t.revision=a.type_revision
      JOIN employee_revisions r ON r.employee_id=a.employee_id AND r.revision=a.recorded_revision
      WHERE a.start_day<=? AND a.end_day>=? $where
      AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=a.id AND n.revision>a.revision)
      UNION ALL
      SELECT a.id,a.employee_id,a.period,r.name,a.work_day,a.work_day,a.state,
        'overtime',NULL,NULL,a.candidate_ms,a.approved_minutes,
        (EXISTS(SELECT 1 FROM attendance_sessions s WHERE s.id=a.session_id AND s.revision<>a.session_revision)
         ${recorded ? 'OR ${_ambiguousOvertimeSql('a')}' : ''}),
        a.revision,a.session_id,a.session_revision,${recorded ? 'i.start_at,i.end_at' : 'NULL,NULL'}
      FROM work_overtime_revisions a
      JOIN employee_revisions r ON r.employee_id=a.employee_id AND r.revision=a.recorded_revision
      ${recorded ? 'LEFT JOIN work_overtime_intervals i ON i.id=a.id' : ''}
      WHERE a.work_day BETWEEN ? AND ? $where
      AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=a.id AND n.revision>a.revision)
      ORDER BY start_day,employee_id,id LIMIT ?
    ''',
      [to.iso, from.iso, ?employee, from.iso, to.iso, ?employee, limit + 1],
    );
    if (rows.length > limit) throw const AppError('m59FileLimit');
    final lookups = <(String, CalendarDate), List<(String, int)>>{};
    var combinations = 0;
    for (final row in rows) {
      final start = CalendarDate(row['start_day'] as String);
      final end = CalendarDate(row['end_day'] as String);
      final employee = row['employee_id'] as String;
      final source = (row['id'] as String, row['period'] as int);
      final first = start.iso.compareTo(from.iso) < 0 ? from : start;
      final last = end.iso.compareTo(to.iso) > 0 ? to : end;
      final span = workDaysBetween(first, last);
      combinations += span + 1;
      if (combinations > 75000) throw const AppError('m59FileLimit');
      for (var i = 0; i <= span; i++) {
        lookups
            .putIfAbsent((employee, moveWorkDay(first, i)), () => [])
            .add(source);
      }
    }
    final conflicts = <String>{};
    final keys = lookups.keys.toList();
    for (var i = 0; i < keys.length; i += 150) {
      final chunk = keys.skip(i).take(150).toList();
      final facts = await EmployeeService.effectiveBatchOn(db, chunk);
      for (final (index, fact) in facts.indexed) {
        for (final (id, period) in lookups[chunk[index]]!) {
          if (fact?.eligible != true || fact?.period != period) {
            conflicts.add(id);
          }
        }
      }
    }
    return [
      for (final row in rows)
        (
          id: row['id'] as String,
          revision: row['revision'] as int,
          sessionId: row['session_id'] as String?,
          sessionRevision: row['session_revision'] as int?,
          manualInterval: row['manual_start'] == null
              ? null
              : (
                  start: row['manual_start'] as int,
                  end: row['manual_end'] as int,
                ),
          name: row['name'] as String,
          kind: row['category'] as String,
          decision: WorkDecision.values.byName(row['state'] as String),
          start: CalendarDate(row['start_day'] as String),
          end: CalendarDate(row['end_day'] as String),
          portion: row['portion'] == null
              ? null
              : LeavePortion.values.byName(row['portion'] as String),
          paid: row['paid'] == null ? null : row['paid'] == 1,
          candidate: row['candidate'] as int?,
          approved: row['approved'] as int?,
          conflict: row['revised'] == 1 || conflicts.contains(row['id']),
        ),
    ];
  }

  Future<Map<String, List<WorkInterval>>> _savedLeaveIntervals(
    DatabaseExecutor db,
    Iterable<Map<String, Object?>> decisions,
  ) async {
    final ids = decisions
        .where((row) => row['state'] == 'approved' && row['portion'] != 'full')
        .map((row) => row['id'] as String)
        .toSet()
        .toList();
    final result = <String, List<WorkInterval>>{};
    for (var offset = 0; offset < ids.length; offset += 120) {
      final chunk = ids.skip(offset).take(120).toList();
      final marks = List.filled(chunk.length, '?').join(',');
      final rows = await db.rawQuery(
        'SELECT * FROM work_leave_schedule_intervals WHERE id IN ($marks) ORDER BY id,start_at',
        chunk,
      );
      for (final row in rows) {
        result.putIfAbsent(row['id'] as String, () => []).add((
          start: row['start_at'] as int,
          end: row['end_at'] as int,
        ));
      }
    }
    return result;
  }
}
