part of 'attendance_service.dart';

typedef AssignmentInput = ({
  String employee,
  String? shiftId,
  int? shiftRevision,
  CalendarDate start,
  CalendarDate? end,
  int weekdays,
  WorkAssignmentKind kind,
});

typedef WorkCopyDay = ({
  CalendarDate day,
  List<({String label, String revision})> source,
  List<({String label, String revision})> target,
});

extension AttendancePlans on AttendanceService {
  Future<List<Map<String, Object?>>> shifts({
    String? after,
    String search = '',
  }) => _owner(
    (db) => db.rawQuery(
      '''
    SELECT s.* FROM work_shift_revisions s WHERE NOT EXISTS(
      SELECT 1 FROM work_shift_revisions n WHERE n.id=s.id AND n.revision>s.revision)
    ${after == null ? '' : 'AND s.id>?'}
    ${search.trim().isEmpty ? '' : 'AND instr(lower(s.label),lower(?))>0'}
    ORDER BY s.id LIMIT 50
  ''',
      [?after, if (search.trim().isNotEmpty) search.trim()],
    ),
  );

  Future<String> saveShift(
    WorkShift shift, {
    String? id,
    int? expectedRevision,
    String? reason,
  }) => _owner((db) async {
    final flags = (await AttendanceService._configurationOn(db)).flags;
    if (flags & AttendanceFlags.schedule == 0) {
      throw const AppError('attendanceDisabled');
    }
    shift.validate();
    final key = id ?? _ids.next().value;
    final latest = await _latestWorkRow(db, 'work_shift_revisions', key);
    if (latest?['revision'] != expectedRevision ||
        (id != null && latest == null)) {
      throw const AppError('attendanceChanged');
    }
    await db.insert('work_shift_revisions', {
      'id': key,
      'revision': (expectedRevision ?? 0) + 1,
      ...shift.columns,
      'recorded_at': access.clock.milliseconds,
      'reason': expectedRevision == null
          ? null
          : AttendanceService._reason(reason ?? ''),
    });
    await access.audit(db, 'work_shift_saved', entityId: key);
    return key;
  }, write: true);

  Future<List<String>> assign(
    List<AssignmentInput> entries, {
    required String reason,
  }) => _owner((db) async {
    await AttendanceService._requireFeature(db, AttendanceFlags.schedule);
    if (entries.isEmpty || entries.length > 100) {
      throw const AppError('attendanceInvalidSchedule');
    }
    final zone = await AttendanceService._zone(db);
    final today = access.clock.today(zone);
    final why = AttendanceService._reason(reason);
    final ids = <String>[];
    for (final input in entries) {
      ids.add(await _assignOn(db, input, zone, today, why));
    }
    return ids;
  }, write: true);

  Future<void> retireAssignment(String id, int revision, String reason) =>
      _owner((db) async {
        await AttendanceService._requireFeature(db, AttendanceFlags.schedule);
        final old = await _latestWorkRow(db, 'work_assignment_revisions', id);
        if (old == null || old['revision'] != revision || old['active'] != 1) {
          throw const AppError('attendanceChanged');
        }
        final today = access.clock.today(await AttendanceService._zone(db));
        final previousDay = moveWorkDay(today, -1).iso;
        final truncate =
            old['kind'] == WorkAssignmentKind.pattern.name &&
            (old['start_day'] as String).compareTo(today.iso) < 0 &&
            (old['end_day'] == null ||
                (old['end_day'] as String).compareTo(today.iso) >= 0);
        if (!truncate &&
            (old['start_day'] as String).compareTo(today.iso) < 0) {
          throw const AppError('attendanceInvalidSchedule');
        }
        await db.insert('work_assignment_revisions', {
          ...old,
          'revision': revision + 1,
          'reason': AttendanceService._reason(reason),
          'recorded_at': access.clock.milliseconds,
          if (truncate) 'end_day': previousDay else 'active': 0,
        });
        await access.audit(db, 'work_assignment_retired', entityId: id);
      }, write: true);

  Future<List<WorkOccurrence>> schedule(String employee, CalendarDate day) =>
      _owner(
        (db) => AttendanceService._zone(
          db,
        ).then((zone) => _occurrencesOn(db, employee, day, zone)),
      );

  Future<void> copyWeek(
    String employee,
    CalendarDate previous,
    CalendarDate target,
    String reason, {
    List<WorkCopyDay>? expected,
  }) => _owner((db) async {
    await AttendanceService._requireFeature(db, AttendanceFlags.schedule);
    final zone = await AttendanceService._zone(db);
    final today = access.clock.today(zone);
    final why = AttendanceService._reason(reason);
    if (expected != null) {
      final current = await _copyPreviewOn(db, employee, previous, target);
      String identity(List<WorkCopyDay> list) => list
          .map(
            (row) =>
                '${row.day.iso}:${row.source.map((e) => e.revision).join(',')}:${row.target.map((e) => e.revision).join(',')}',
          )
          .join('|');
      if (identity(expected) != identity(current)) {
        throw const AppError('attendanceChanged');
      }
    }
    final original = <List<Map<String, Object?>>>[];
    for (var index = 0; index < 7; index++) {
      original.add(
        await _occurrenceRowsOn(db, employee, moveWorkDay(previous, index)),
      );
    }
    for (var index = 0; index < 7; index++) {
      final to = moveWorkDay(target, index);
      final sources = original[index];
      final first = sources.firstOrNull;
      if (first == null || first['kind'] == WorkAssignmentKind.holiday.name) {
        final cleared = await _assignOn(
          db,
          (
            employee: employee,
            shiftId: null,
            shiftRevision: null,
            start: to,
            end: to,
            weekdays: workWeekdayBit(to),
            kind: WorkAssignmentKind.holiday,
          ),
          zone,
          today,
          why,
        );
        if (database.schemaVersion >= attendanceHistoryVersion &&
            (first == null || first['cleared_day'] != null)) {
          await db.insert('work_week_cleared_days', {'assignment_id': cleared});
        }
        continue;
      }
      for (final (order, source) in sources.indexed) {
        await _assignOn(
          db,
          (
            employee: employee,
            shiftId: source['shift_id'] as String,
            shiftRevision: source['shift_revision'] as int,
            start: to,
            end: to,
            weekdays: workWeekdayBit(to),
            kind: order == 0
                ? WorkAssignmentKind.override
                : WorkAssignmentKind.extra,
          ),
          zone,
          today,
          why,
        );
      }
    }
  }, write: true);

  Future<List<WorkCopyDay>> copyWeekPreview(
    String employee,
    CalendarDate source,
    CalendarDate target,
  ) => _owner((db) => _copyPreviewOn(db, employee, source, target));

  Future<List<WorkCopyDay>> _copyPreviewOn(
    DatabaseExecutor db,
    String employee,
    CalendarDate source,
    CalendarDate target,
  ) async {
    Future<List<({String label, String revision})>> read(
      CalendarDate day,
    ) async => [
      for (final row in await _occurrenceRowsOn(db, employee, day))
        (
          label:
              row['label'] as String? ??
              (row['cleared_day'] == null
                  ? 'attendanceCategory_holiday'
                  : 'attendanceNoData'),
          revision: '${row['id']}/${row['revision']}',
        ),
    ];
    return [
      for (var offset = 0; offset < 7; offset++)
        (
          day: moveWorkDay(target, offset),
          source: await read(moveWorkDay(source, offset)),
          target: await read(moveWorkDay(target, offset)),
        ),
    ];
  }

  /// Swap two actual planned occurrences in one owner transaction. The audit
  /// records the approving Owner and reason without pretending either employee
  /// authenticated to request it.
  Future<void> swap(
    String firstEmployee,
    String secondEmployee,
    CalendarDate day,
    String reason, {
    ShiftSwapSource requestedBy = ShiftSwapSource.owner,
    String? requestingEmployee,
    String? operation,
  }) => _owner((db) async {
    await AttendanceService._requireFeature(db, AttendanceFlags.shift);
    if (firstEmployee == secondEmployee ||
        (requestedBy == ShiftSwapSource.employee
            ? requestingEmployee != firstEmployee &&
                  requestingEmployee != secondEmployee
            : requestingEmployee != null)) {
      throw const AppError('attendanceInvalidSchedule');
    }
    final provenance = database.schemaVersion >= attendanceSwapVersion;
    final why = AttendanceService._reason(reason);
    final swapId = operation == null ? _ids.next() : EntityId(operation);
    if (provenance) {
      final previous = (await db.rawQuery(
        '''
        SELECT s.work_day,s.request_source,s.requester_id,a.reason,
          a.employee_id AS first_employee,b.employee_id AS second_employee
        FROM work_shift_swaps s JOIN work_assignment_revisions a
          ON a.id=s.first_override_id AND a.revision=s.override_revision
        JOIN work_assignment_revisions b
          ON b.id=s.second_override_id AND b.revision=s.override_revision
        WHERE s.id=?
      ''',
        [swapId.value],
      )).singleOrNull;
      if (previous != null) {
        if (previous['work_day'] == day.iso &&
            previous['request_source'] == requestedBy.name &&
            previous['requester_id'] == requestingEmployee &&
            previous['reason'] == why &&
            previous['first_employee'] == firstEmployee &&
            previous['second_employee'] == secondEmployee) {
          return;
        }
        throw const AppError('attendanceChanged');
      }
    }
    final zone = await AttendanceService._zone(db);
    final today = access.clock.today(zone);
    final source = await _occurrenceRowsOn(db, firstEmployee, day);
    final target = await _occurrenceRowsOn(db, secondEmployee, day);
    if (source.length != 1 ||
        target.length != 1 ||
        source.single['shift_id'] == null ||
        target.single['shift_id'] == null) {
      throw const AppError('attendanceInvalidSchedule');
    }
    final overrides = <String>[];
    for (final (employee, other) in [
      (firstEmployee, target.single),
      (secondEmployee, source.single),
    ]) {
      overrides.add(
        await _assignOn(
          db,
          (
            employee: employee,
            shiftId: other['shift_id'] as String,
            shiftRevision: other['shift_revision'] as int,
            start: day,
            end: day,
            weekdays: workWeekdayBit(day),
            kind: WorkAssignmentKind.override,
          ),
          zone,
          today,
          why,
        ),
      );
    }
    if (!provenance) {
      await access.audit(db, 'work_shift_swap_approved');
      return;
    }
    final requester = requestingEmployee == null
        ? null
        : await AttendanceService._eligible(db, requestingEmployee, day);
    await access.audit(
      db,
      'work_shift_swap_approved',
      entityId: swapId.value,
      eventId: swapId,
    );
    await db.insert('work_shift_swaps', {
      'id': swapId.value,
      'work_day': day.iso,
      'request_source': requestedBy.name,
      'requester_id': requestingEmployee,
      'requester_revision': requester?.recordedSnapshot.revision,
      'first_source_id': source.single['id'],
      'first_source_revision': source.single['revision'],
      'second_source_id': target.single['id'],
      'second_source_revision': target.single['revision'],
      'first_override_id': overrides.first,
      'second_override_id': overrides.last,
    });
  }, write: true);

  Future<String> _assignOn(
    DatabaseExecutor db,
    AssignmentInput input,
    String zone,
    CalendarDate today,
    String reason,
  ) async {
    final recurring = input.kind == WorkAssignmentKind.pattern;
    final holiday = input.kind == WorkAssignmentKind.holiday;
    if (input.start.iso.compareTo(today.iso) < 0 ||
        input.weekdays < 1 ||
        input.weekdays > 127 ||
        (input.end != null && input.end!.iso.compareTo(input.start.iso) < 0) ||
        (!recurring &&
            (input.start != input.end ||
                input.weekdays != workWeekdayBit(input.start))) ||
        (holiday
            ? input.shiftId != null || input.shiftRevision != null
            : input.shiftId == null || input.shiftRevision == null)) {
      throw const AppError('attendanceInvalidSchedule');
    }
    final facts = await AttendanceService._eligible(
      db,
      input.employee,
      input.start,
    );
    if (input.end != null) {
      final end = await AttendanceService._eligible(
        db,
        input.employee,
        input.end!,
      );
      if (end.period != facts.period) {
        throw const AppError('attendanceEmployeeIneligible');
      }
    }
    WorkShift? plan;
    if (!holiday) {
      final active = await _latestWorkRow(
        db,
        'work_shift_revisions',
        input.shiftId!,
      );
      if (active == null || active['archived'] == 1) {
        throw const AppError('attendanceInvalidShift');
      }
      final rows = await db.query(
        'work_shift_revisions',
        where: 'id=? AND revision=?',
        whereArgs: [input.shiftId, input.shiftRevision],
      );
      if (rows.isEmpty) throw const AppError('attendanceInvalidShift');
      plan = WorkShift.fromRow(rows.single);
      plan.interval(access.clock, input.start, zone);
    }
    final id = _ids.next().value;
    await db.insert('work_assignment_revisions', {
      'id': id,
      'revision': 1,
      'employee_id': input.employee,
      'shift_id': input.shiftId,
      'shift_revision': input.shiftRevision,
      'start_day': input.start.iso,
      'end_day': input.end?.iso,
      'weekdays': input.weekdays,
      'kind': input.kind.name,
      'active': 1,
      'recorded_at': access.clock.milliseconds,
      'reason': reason,
    });
    final scoped = database.schemaVersion >= attendanceHistoryVersion;
    if (scoped) {
      await db.insert('work_assignment_periods', {
        'assignment_id': id,
        'employee_id': input.employee,
        'period': facts.period,
        'recorded_revision': facts.recordedSnapshot.revision,
        'period_revision': facts.periodSnapshot.revision,
        'source': 'assignment',
      });
    }
    if (recurring) {
      await _validatePatternOn(
        db,
        id,
        input,
        plan!,
        period: scoped ? facts.period : null,
      );
    } else {
      final intervals = <WorkOccurrence>[];
      for (var i = -1; i <= 1; i++) {
        intervals.addAll(
          await _occurrencesOn(
            db,
            input.employee,
            moveWorkDay(input.start, i),
            zone,
          ),
        );
      }
      intervals.sort((left, right) => left.start.compareTo(right.start));
      for (var i = 1; i < intervals.length; i++) {
        if (intervals[i - 1].end > intervals[i].start) {
          throw const AppError('attendanceScheduleOverlap');
        }
      }
    }
    await access.audit(db, 'work_assignment_saved', entityId: id);
    return id;
  }

  Future<void> _validatePatternOn(
    DatabaseExecutor db,
    String id,
    AssignmentInput rule,
    WorkShift plan, {
    int? period,
  }) async {
    final rows = await db.rawQuery(
      '''
      SELECT a.*,s.start_minute,s.end_minute FROM work_assignment_revisions a
      JOIN work_shift_revisions s ON s.id=a.shift_id AND s.revision=a.shift_revision
      WHERE a.employee_id=? AND a.id<>? AND a.active=1
      ${period == null ? '' : 'AND EXISTS(SELECT 1 FROM work_assignment_periods p WHERE p.assignment_id=a.id AND p.period=?)'}
      AND (a.end_day IS NULL OR a.end_day>=?)
      ${rule.end == null ? '' : 'AND a.start_day<=?'}
      AND NOT EXISTS(SELECT 1 FROM work_assignment_revisions n WHERE n.id=a.id AND n.revision>a.revision)
    ''',
      [
        rule.employee,
        id,
        ?period,
        moveWorkDay(rule.start, -1).iso,
        if (rule.end case final end?) moveWorkDay(end, 1).iso,
      ],
    );
    final newEnd = plan.endMinute + (plan.crossesMidnight ? 1440 : 0);
    for (final row in rows) {
      final peerStart = row['start_minute'] as int;
      final peerEnd = row['end_minute'] as int;
      final peerLength = peerEnd + (peerEnd < peerStart ? 1440 : 0);
      for (var offset = -1; offset <= 1; offset++) {
        if (plan.startMinute >= peerLength + offset * 1440 ||
            newEnd <= peerStart + offset * 1440) {
          continue;
        }
        final earliest = moveWorkDay(
          CalendarDate(row['start_day'] as String),
          -offset,
        );
        final start = earliest.iso.compareTo(rule.start.iso) > 0
            ? earliest
            : rule.start;
        final end = row['end_day'] == null
            ? null
            : moveWorkDay(CalendarDate(row['end_day'] as String), -offset);
        final stop =
            end != null &&
                (rule.end == null || end.iso.compareTo(rule.end!.iso) < 0)
            ? end
            : rule.end;
        for (var dayOffset = 0; dayOffset < 7; dayOffset++) {
          final day = moveWorkDay(start, dayOffset);
          if (stop != null && day.iso.compareTo(stop.iso) > 0) break;
          if (rule.weekdays & workWeekdayBit(day) != 0 &&
              (row['weekdays'] as int) &
                      workWeekdayBit(moveWorkDay(day, offset)) !=
                  0) {
            throw const AppError('attendanceScheduleOverlap');
          }
        }
      }
    }
  }
}

Future<Map<String, Object?>?> _latestWorkRow(
  DatabaseExecutor db,
  String table,
  String id,
) async => (await db.query(
  table,
  where: 'id=?',
  whereArgs: [id],
  orderBy: 'revision DESC',
  limit: 1,
)).singleOrNull;

Future<List<Map<String, Object?>>> _occurrenceRowsOn(
  DatabaseExecutor db,
  String employee,
  CalendarDate day,
) async {
  final scoped = await db.getVersion() >= attendanceHistoryVersion;
  final facts = scoped
      ? await EmployeeService.effectiveAtOn(db, employee, day)
      : null;
  if (scoped && facts?.eligible != true) return [];
  final rows = await db.rawQuery(
    '''
    SELECT a.*,s.label,s.color,s.start_minute,s.end_minute,s.break_mode,
      s.break_minutes,s.late_grace,s.early_grace,s.overtime,s.archived
      ${scoped ? ',c.assignment_id AS cleared_day' : ''}
    FROM work_assignment_revisions a
    LEFT JOIN work_shift_revisions s ON s.id=a.shift_id AND s.revision=a.shift_revision
    ${scoped ? 'JOIN work_assignment_periods p ON p.assignment_id=a.id LEFT JOIN work_week_cleared_days c ON c.assignment_id=a.id' : ''}
    WHERE a.employee_id=? AND a.active=1 AND a.start_day<=? AND (a.end_day IS NULL OR a.end_day>=?)
      AND a.weekdays & ?<>0
      ${scoped ? 'AND p.period=?' : ''}
      AND NOT EXISTS(SELECT 1 FROM work_assignment_revisions n WHERE n.id=a.id AND n.revision>a.revision)
    ORDER BY a.recorded_at DESC,a.rowid DESC
  ''',
    [
      employee,
      day.iso,
      day.iso,
      workWeekdayBit(day),
      if (scoped) facts!.period,
    ],
  );
  return _chooseOccurrenceRows(rows);
}

List<Map<String, Object?>> _chooseOccurrenceRows(
  List<Map<String, Object?>> rows,
) {
  final result = <Map<String, Object?>>[];
  for (final row in rows) {
    final kind = WorkAssignmentKind.values.byName(row['kind'] as String);
    if (kind == WorkAssignmentKind.holiday ||
        kind == WorkAssignmentKind.override) {
      result.removeWhere(
        (entry) => entry['kind'] == WorkAssignmentKind.pattern.name,
      );
      result.add(row);
      return result;
    }
    result.add(row);
  }
  return result;
}

extension on AttendanceService {
  Future<List<WorkOccurrence>> _occurrencesOn(
    DatabaseExecutor db,
    String employee,
    CalendarDate day,
    String zone,
  ) async {
    final rows = await _occurrenceRowsOn(db, employee, day);
    final result = <WorkOccurrence>[];
    for (final row in rows) {
      if (row['shift_id'] == null) continue;
      final shift = WorkShift.fromRow(row);
      final interval = shift.interval(access.clock, day, zone);
      result.add((
        id: row['id'] as String,
        revision: row['revision'] as int,
        day: day,
        shift: shift,
        start: interval.start,
        end: interval.end,
      ));
    }
    return result..sort((left, right) => left.start.compareTo(right.start));
  }
}
