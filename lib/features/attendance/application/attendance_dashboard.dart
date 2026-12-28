part of 'attendance_service.dart';

typedef AttendanceDayRow = ({
  String employee,
  String name,
  String? job,
  List<WorkOccurrence> shifts,
  List<String> statuses,
  int? first,
  int? last,
});

extension AttendanceDashboard on AttendanceService {
  Future<({List<AttendanceDayRow> rows, EmployeeCursor? next})> dayOverview(
    CalendarDate day, {
    EmployeeCursor? after,
  }) => _owner((db) async {
    final profiles = await db.query(
      'employees',
      columns: ['id', 'name', 'name_key', 'job'],
      where: after == null ? null : '(name_key,id)>(?,?)',
      whereArgs: after == null ? null : [after.nameKey, after.id],
      orderBy: 'name_key,id',
      limit: 26,
    );
    final shown = profiles.take(25).toList();
    if (shown.isEmpty) return (rows: <AttendanceDayRow>[], next: null);
    final zone = await AttendanceService._zone(db);
    final now = access.clock.milliseconds;
    final policy = await AttendanceService._configurationOn(db);
    final ids = shown.map((row) => row['id'] as String).toList();
    final placeholders = List.filled(ids.length, '?').join(',');
    final plans = await db.rawQuery(
      '''
      SELECT a.*,s.label,s.color,s.start_minute,s.end_minute,s.break_mode,
        s.break_minutes,s.late_grace,s.early_grace,s.overtime,s.archived
      FROM work_assignment_revisions a LEFT JOIN work_shift_revisions s
        ON s.id=a.shift_id AND s.revision=a.shift_revision
      WHERE a.employee_id IN ($placeholders) AND a.active=1 AND a.start_day<=?
        AND (a.end_day IS NULL OR a.end_day>=?) AND a.weekdays & ?<>0
        AND NOT EXISTS(SELECT 1 FROM work_assignment_revisions n WHERE n.id=a.id AND n.revision>a.revision)
      ORDER BY a.recorded_at DESC,a.rowid DESC
    ''',
      [...ids, day.iso, day.iso, workWeekdayBit(day)],
    );
    final administrative = await db.rawQuery(
      '''
      SELECT l.employee_id,l.state,t.category FROM work_leave_revisions l JOIN work_leave_types t
        ON t.id=l.type_id AND t.revision=l.type_revision
      WHERE l.employee_id IN ($placeholders) AND l.start_day<=? AND l.end_day>=?
      AND l.state IN ('approved','pending') AND NOT EXISTS(
        SELECT 1 FROM work_leave_revisions n WHERE n.id=l.id AND n.revision>l.revision)
    ''',
      [...ids, day.iso, day.iso],
    );
    final sessions = await db.rawQuery(
      '''
      SELECT * FROM attendance_sessions WHERE work_day=? AND employee_id IN ($placeholders)
      AND state<>'reversed' ORDER BY first_at
    ''',
      [day.iso, ...ids],
    );
    final conflicts = <String>{};
    for (var offset = 0; offset < sessions.length; offset += 50) {
      conflicts.addAll(
        await _sessionConflictsOn(db, sessions.skip(offset).take(50).toList()),
      );
    }
    final effective = await EmployeeService.effectiveBatchOn(db, [
      for (final id in ids) (id, day),
    ]);
    final result = <AttendanceDayRow>[];
    for (final (index, employee) in ids.indexed) {
      final person = shown[index];
      final ownPlans = _chooseOccurrenceRows(
        plans.where((p) => p['employee_id'] == employee).toList(),
      );
      final holiday = ownPlans.any((p) => p['kind'] == 'holiday');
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
      final own = sessions
          .where((row) => row['employee_id'] == employee)
          .toList();
      final leave = administrative.where(
        (row) => row['employee_id'] == employee,
      );
      final approved = leave
          .where((row) => row['state'] == 'approved')
          .toList();
      final eligible = effective[index]?.eligible == true;
      final absence =
          policy.mode != WorkMode.free &&
          eligible &&
          shifts.isNotEmpty &&
          own.isEmpty &&
          !holiday &&
          approved.isEmpty;
      if (!eligible && own.isEmpty && ownPlans.isEmpty && leave.isEmpty) {
        continue;
      }
      result.add((
        employee: employee,
        name:
            effective[index]?.recordedSnapshot.name ?? person['name'] as String,
        job: effective[index]?.recordedSnapshot.job ?? person['job'] as String?,
        shifts: shifts,
        first: own.firstOrNull?['first_at'] as int?,
        last: own.lastOrNull?['last_at'] as int?,
        statuses: [
          if (own.isNotEmpty) 'attendancePresent',
          if (own.any((row) => row['state'] != 'closed'))
            'attendanceIncomplete',
          if (own.any(
            (row) =>
                row['scheduled_start'] != null &&
                (row['first_at'] as int) >
                    (row['scheduled_start'] as int) +
                        (row['late_grace'] as int) * 60000,
          ))
            'attendanceLate',
          if (holiday) 'attendanceCategory_holiday',
          for (final row in approved) 'attendanceCategory_${row['category']}',
          if (leave.any((row) => row['state'] == 'pending'))
            'attendanceDecision_pending',
          if (absence)
            now >= shifts.last.end ? 'attendanceAbsent' : 'attendanceNotYet',
          if (invalidTime ||
              (!eligible && ownPlans.isNotEmpty) ||
              own.any((row) => conflicts.contains(row['id'])))
            'attendanceOwnerReview',
        ],
      ));
    }
    return (
      rows: result,
      next: profiles.length <= 25
          ? null
          : (nameKey: shown.last['name_key'] as String, id: ids.last),
    );
  });

  /// The same bounded report reader supplies detail and exports.
  Future<List<AttendanceReportRow>> reportSelection(
    CalendarDate from,
    CalendarDate to, {
    String? employee,
    required int limit,
  }) => _owner((db) async {
    if (limit < 1 || limit > 15000) throw const AppError('m59FileLimit');
    final result = <AttendanceReportRow>[];
    AttendanceCursor? cursor;
    do {
      final page = await _reportOn(db, from, to, employee, cursor);
      result.addAll(page.rows);
      if (result.length > limit) throw const AppError('m59FileLimit');
      cursor = page.next;
    } while (cursor != null);
    return result;
  });
}
