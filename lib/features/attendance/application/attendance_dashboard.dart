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

typedef AttendanceAdministrativeRow = ({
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
});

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
  }) => _owner((db) async {
    final filters = [
      if (employeeId != null) 'id=?',
      if (after != null) '(name_key,id)>(?,?)',
    ];
    final profiles = await db.query(
      'employees',
      columns: ['id', 'name', 'name_key', 'job'],
      where: filters.isEmpty ? null : filters.join(' AND '),
      whereArgs: [
        ?employeeId,
        if (after != null) ...[after.nameKey, after.id],
      ],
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
  }) => _owner((db) => _selectedSessionsOn(db, from, to, employee, limit));

  /// Export and screen summaries use one lease for both actual records and
  /// latest administrative decisions. Inclusive calendar dates are retained.
  Future<AttendanceSelection> reportWithAdministration(
    CalendarDate from,
    CalendarDate to, {
    String? employee,
    required int limit,
  }) => _owner(
    (db) async => (
      sessions: await _selectedSessionsOn(db, from, to, employee, limit),
      administrative: await _administrationOn(db, from, to, employee, limit),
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
      final page = await _reportOn(db, from, to, employee, cursor);
      result.addAll(page.rows);
      if (result.length > limit) throw const AppError('m59FileLimit');
      cursor = page.next;
    } while (cursor != null);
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
    final rows = await db.rawQuery(
      '''
      SELECT a.id AS id,a.employee_id AS employee_id,a.period,r.name,
        a.start_day AS start_day,a.end_day,a.state,
        t.category,a.portion,t.paid,NULL AS candidate,NULL AS approved,0 AS revised
      FROM work_leave_revisions a JOIN work_leave_types t ON t.id=a.type_id AND t.revision=a.type_revision
      JOIN employee_revisions r ON r.employee_id=a.employee_id AND r.revision=a.recorded_revision
      WHERE a.start_day<=? AND a.end_day>=? $where
      AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=a.id AND n.revision>a.revision)
      UNION ALL
      SELECT a.id,a.employee_id,a.period,r.name,a.work_day,a.work_day,a.state,
        'overtime',NULL,NULL,a.candidate_ms,a.approved_minutes,
        EXISTS(SELECT 1 FROM attendance_sessions s WHERE s.id=a.session_id AND s.revision<>a.session_revision)
      FROM work_overtime_revisions a
      JOIN employee_revisions r ON r.employee_id=a.employee_id AND r.revision=a.recorded_revision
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
}
