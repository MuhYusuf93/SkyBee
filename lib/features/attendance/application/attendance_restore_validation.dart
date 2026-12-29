import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';
import '../../../data/database/attendance_schema.dart';
import '../domain/work_attendance.dart';
import 'attendance_service.dart';

/// Authenticated archives can contain legitimate business conflicts. Reject
/// inconsistent source references and histories, including corrupted states.
final class AttendanceRestoreValidation {
  static const _failure = FormatException('backupAttendanceHistoryInvalid');
  static const _sources = [
    'attendance_sessions',
    'work_leave_revisions',
    'work_overtime_revisions',
  ];

  static Future<void> validate(
    DatabaseExecutor db, {
    Future<void> Function(String)? onStage,
  }) async {
    try {
      await _policiesAndSources(db);
      final version = await db.getVersion();
      if (version >= attendanceHistoryVersion) {
        await _historicalSources(db);
      }
      if (version >= attendanceSwapVersion) await _shiftSwaps(db);
      if (onStage != null) await onStage('inspectAttendanceRevisionOrder');
      await _revisionOrder(db);
      if (onStage != null) await onStage('inspectAttendanceEventReplay');
      await _sessions(db);
      if (onStage != null) await onStage('inspectAttendanceReviewHistory');
      await _reviewHistory(db);
      await _approvedQuota(db);
    } on AppError {
      throw _failure;
    } on ArgumentError {
      throw _failure;
    } on TypeError {
      throw _failure;
    } on StateError {
      throw _failure;
    } on FormatException {
      throw _failure;
    }
  }

  static Future<void> _reject(DatabaseExecutor db, String query) async {
    if ((await db.rawQuery(query)).isNotEmpty) throw _failure;
  }

  static Future<void> _shiftSwaps(DatabaseExecutor db) => _reject(db, '''
    SELECT 1 FROM work_shift_swaps s
    JOIN audit_log log ON log.id=s.id
    JOIN work_assignment_revisions a ON a.id=s.first_source_id AND a.revision=s.first_source_revision
    JOIN work_assignment_revisions b ON b.id=s.second_source_id AND b.revision=s.second_source_revision
    JOIN work_assignment_revisions x ON x.id=s.first_override_id AND x.revision=s.override_revision
    JOIN work_assignment_revisions y ON y.id=s.second_override_id AND y.revision=s.override_revision
    WHERE log.action<>'work_shift_swap_approved' OR log.mode<>'management'
      OR log.actor_role IS NOT 'owner' OR log.entity_id IS NOT s.id
      OR a.employee_id=b.employee_id OR a.active<>1 OR b.active<>1
      OR NOT (s.work_day>=a.start_day AND s.work_day>=b.start_day
        AND (a.end_day IS NULL OR s.work_day<=a.end_day)
        AND (b.end_day IS NULL OR s.work_day<=b.end_day))
      OR x.kind<>'override' OR y.kind<>'override' OR x.active<>1 OR y.active<>1
      OR x.start_day<>s.work_day OR y.start_day<>s.work_day
      OR x.reason<>y.reason OR x.employee_id<>a.employee_id OR y.employee_id<>b.employee_id
      OR x.shift_id IS NOT b.shift_id OR x.shift_revision IS NOT b.shift_revision
      OR y.shift_id IS NOT a.shift_id OR y.shift_revision IS NOT a.shift_revision
      OR x.id IN (a.id,b.id) OR y.id IN (a.id,b.id)
      OR (s.requester_id IS NOT NULL AND s.requester_id NOT IN (a.employee_id,b.employee_id))
    LIMIT 1
  ''');

  static Future<void> _policiesAndSources(DatabaseExecutor db) async {
    final policy = (await db.rawQuery('''
      SELECT p.*,f.attendance_flags,f.employee_management_enabled FROM attendance_policy p
      CROSS JOIN store_feature_policy f WHERE p.id=1 AND f.id=1
    ''')).single;
    final flags = policy['attendance_flags'] as int;
    final mode = WorkMode.values.byName(policy['mode'] as String);
    if (!AttendanceFlags.valid(flags) ||
        (flags != 0 && policy['employee_management_enabled'] != 1) ||
        (mode == WorkMode.shift && flags & AttendanceFlags.shift == 0) ||
        (mode == WorkMode.fixed && flags & AttendanceFlags.schedule == 0)) {
      throw _failure;
    }
    await AttendanceService.preflightPolicyOn(db, flags);
    for (final table in _sources) {
      await _reject(db, '''
        SELECT 1 FROM $table s WHERE NOT EXISTS(
          SELECT 1 FROM employee_revisions a JOIN employee_revisions p
          ON p.employee_id=a.employee_id AND p.period=a.period
          WHERE a.employee_id=s.employee_id AND a.revision=s.recorded_revision
          AND p.revision=s.period_revision AND p.period=s.period
          AND a.archived=0 AND (
            (a.status='active' AND s.status_revision IS NULL) OR
            (a.status='ended' AND EXISTS(SELECT 1 FROM employee_revisions before_end
              WHERE before_end.employee_id=s.employee_id AND before_end.revision=s.status_revision
                AND before_end.period=s.period AND before_end.status='active'))
          )
        ) LIMIT 1
      ''');
    }
    await _reject(db, '''
      SELECT 1 FROM attendance_sessions s WHERE s.assignment_id IS NOT NULL AND NOT EXISTS(
        SELECT 1 FROM work_assignment_revisions a WHERE a.id=s.assignment_id
        AND a.revision=s.assignment_revision AND a.employee_id=s.employee_id AND a.active=1
        AND a.shift_id IS NOT NULL AND a.start_day<=s.work_day
        AND (a.end_day IS NULL OR a.end_day>=s.work_day)) LIMIT 1
    ''');
    await _reject(db, '''
      SELECT 1 FROM attendance_credentials WHERE
        card IS NOT NULL AND (substr(card,1,4)<>'SB-A' OR substr(card,5) GLOB '*[^0-9a-f]*')
      OR failures<4 AND retry_at<>0 OR failures>=4 AND retry_at=0 LIMIT 1
    ''');
  }

  static Future<void> _revisionOrder(DatabaseExecutor db) async {
    for (final table in [
      'work_shift_revisions',
      'work_assignment_revisions',
      'work_leave_types',
      'work_leave_revisions',
      'work_overtime_revisions',
    ]) {
      await _reject(db, '''
        SELECT 1 FROM $table r WHERE r.revision>1 AND NOT EXISTS(
          SELECT 1 FROM $table p WHERE p.id=r.id AND p.revision=r.revision-1)
        LIMIT 1
      ''');
    }
    await _reject(db, '''
      SELECT 1 FROM work_leave_quota_revisions q WHERE q.revision>1 AND NOT EXISTS(
        SELECT 1 FROM work_leave_quota_revisions p WHERE p.employee_id=q.employee_id
        AND p.type_id=q.type_id AND p.year=q.year AND p.revision=q.revision-1) LIMIT 1
    ''');
    await _reject(db, '''
      SELECT 1 FROM attendance_event_revisions r WHERE r.version>1 AND NOT EXISTS(
        SELECT 1 FROM attendance_event_revisions p WHERE p.session_id=r.session_id
        AND p.event_no=r.event_no AND p.version=r.version-1
        AND p.session_revision<r.session_revision AND p.action=r.action) LIMIT 1
    ''');
    await _reject(db, '''
      SELECT 1 FROM attendance_event_revisions r WHERE r.session_revision>1 AND NOT EXISTS(
        SELECT 1 FROM attendance_event_revisions p WHERE p.session_id=r.session_id
        AND p.session_revision=r.session_revision-1) LIMIT 1
    ''');
    // Each pair needs checking in only one orientation. The closed interval
    // bounds both ends of the index seek; open intervals have no upper bound.
    await _reject(db, '''
      SELECT 1 FROM attendance_sessions s
      JOIN attendance_sessions p ON p.employee_id=s.employee_id AND p.id<>s.id
      WHERE s.state='closed' AND p.state<>'reversed'
        AND p.first_at>=s.first_at AND p.first_at<s.last_at
        AND (p.state<>'closed' OR s.first_at<p.last_at)
      UNION ALL
      SELECT 1 FROM attendance_sessions s
      JOIN attendance_sessions p ON p.employee_id=s.employee_id AND p.id<>s.id
      WHERE s.state IN ('working','resting') AND p.state<>'reversed'
        AND p.first_at>=s.first_at
        AND (p.state<>'closed' OR s.first_at<p.last_at)
      LIMIT 1
    ''');
  }

  static Future<void> _historicalSources(DatabaseExecutor db) async {
    final clock = StoreClock();
    String? priorDay;
    int after = 0;
    while (true) {
      final policies = await db.query(
        'attendance_day_policies',
        where: 'id>?',
        whereArgs: [after],
        orderBy: 'id',
        limit: 128,
      );
      if (policies.isEmpty) break;
      for (final row in policies) {
        final day = CalendarDate(row['effective_day'] as String).iso;
        clock.validateZone(row['zone'] as String);
        final flags = row['flags'] as int;
        if (!AttendanceFlags.valid(flags) ||
            (priorDay != null && day.compareTo(priorDay) < 0) ||
            (row['mode'] == 'fixed' && flags & AttendanceFlags.schedule == 0) ||
            (row['mode'] == 'shift' && flags & AttendanceFlags.shift == 0)) {
          throw _failure;
        }
        priorDay = day;
      }
      after = policies.last['id'] as int;
    }
    await _reject(db, '''
      SELECT 1 FROM work_assignment_periods p JOIN work_assignment_revisions a
        ON a.id=p.assignment_id AND a.revision=1
      JOIN employee_revisions r ON r.employee_id=p.employee_id AND r.revision=p.recorded_revision
      JOIN employee_revisions s ON s.employee_id=p.employee_id AND s.revision=p.period_revision
      WHERE a.employee_id<>p.employee_id OR r.period<>p.period OR s.period<>p.period
        OR (p.source='session' AND NOT EXISTS(SELECT 1 FROM attendance_sessions e
          WHERE e.assignment_id=p.assignment_id AND e.period=p.period
          AND e.recorded_revision=p.recorded_revision AND e.period_revision=p.period_revision)) LIMIT 1
    ''');
    await _reject(db, '''
      SELECT 1 FROM work_leave_schedule_basis b JOIN work_leave_revisions a
      ON a.id=b.id AND a.revision=b.approved_revision
      WHERE a.state<>'approved' OR a.portion='full'
        OR NOT EXISTS(SELECT 1 FROM work_leave_schedule_intervals i WHERE i.id=b.id)
        OR EXISTS(SELECT 1 FROM work_leave_schedule_intervals x JOIN work_leave_schedule_intervals y
          ON x.id=y.id AND x.start_at<y.start_at AND y.start_at<x.end_at WHERE x.id=b.id) LIMIT 1
    ''');
    await _reject(db, '''
      SELECT 1 FROM work_overtime_intervals i JOIN work_overtime_revisions r ON r.id=i.id AND r.revision=1
      WHERE r.session_id IS NOT NULL OR r.candidate_ms<>i.end_at-i.start_at
        OR i.end_at>r.recorded_at OR r.candidate_ms NOT BETWEEN 60000 AND 86400000 LIMIT 1
    ''');
    await _reject(db, '''
      SELECT 1 FROM work_overtime_revisions a JOIN work_overtime_revisions b
        ON a.employee_id=b.employee_id AND a.period=b.period AND a.id<b.id
      JOIN work_overtime_intervals i ON i.id=a.id JOIN work_overtime_intervals j ON j.id=b.id
      WHERE a.state='approved' AND b.state='approved' AND i.start_at<j.end_at AND j.start_at<i.end_at
        AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=a.id AND n.revision>a.revision)
        AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=b.id AND n.revision>b.revision) LIMIT 1
    ''');
  }

  static Future<void> _sessions(DatabaseExecutor db) async {
    final clock = StoreClock();
    String? after;
    while (true) {
      final rows = await db.query(
        'attendance_sessions',
        where: after == null ? null : 'id>?',
        whereArgs: after == null ? null : [after],
        orderBy: 'id',
        limit: 64,
      );
      if (rows.isEmpty) break;
      final keys = rows.map((row) => row['id'] as String).toList();
      final marks = List.filled(keys.length, '?').join(',');
      final events = <String, List<Map<String, Object?>>>{};
      for (final event in await db.rawQuery(
        'SELECT * FROM attendance_event_revisions WHERE session_id IN ($marks) ORDER BY session_id,session_revision',
        keys,
      )) {
        events.putIfAbsent(event['session_id'] as String, () => []).add(event);
      }
      final approvals = <(String, int), Set<int>>{};
      for (final approval in await db.rawQuery(
        'SELECT DISTINCT session_id,session_revision,candidate_ms FROM work_overtime_revisions WHERE session_id IN ($marks)',
        keys,
      )) {
        approvals
            .putIfAbsent((
              approval['session_id'] as String,
              approval['session_revision'] as int,
            ), () => {})
            .add(approval['candidate_ms'] as int);
      }
      final reversals = (await db.rawQuery(
        'SELECT session_id FROM attendance_reversals WHERE session_id IN ($marks)',
        keys,
      )).map((row) => row['session_id']).toSet();
      final sources = {
        for (final source in await db.rawQuery('''
          SELECT s.id AS session_key,a.weekdays,w.* FROM attendance_sessions s
          JOIN work_assignment_revisions a ON a.id=s.assignment_id AND a.revision=s.assignment_revision
          JOIN work_shift_revisions w ON w.id=a.shift_id AND w.revision=a.shift_revision
          WHERE s.id IN ($marks)
        ''', keys))
          source['session_key']: source,
      };
      for (final row in rows) {
        final id = row['id'] as String;
        final zone = row['zone'] as String;
        clock.validateZone(zone);
        final workDay = CalendarDate(row['work_day'] as String);
        final revisions = events[id] ?? const <Map<String, Object?>>[];
        final current = <Map<String, Object?>>[];
        for (final (index, event) in revisions.indexed) {
          final number = event['event_no'] as int;
          final version = event['version'] as int;
          final instant = event['actual_at'] as int;
          if (event['session_revision'] != index + 1 ||
              workOffset(instant, zone) != event['offset_minutes'] ||
              instant > (event['recorded_at'] as int)) {
            throw _failure;
          }
          if (version == 1 && number == current.length + 1) {
            current.add(event);
          } else if (version > 1 &&
              number <= current.length &&
              version == (current[number - 1]['version'] as int) + 1) {
            current[number - 1] = event;
          } else {
            throw _failure;
          }
          final result = attendanceTotals(row, current);
          if (approvals[(id, index + 1)] case final candidates?) {
            if (result.state != AttendanceState.closed ||
                result.overtimeCandidate == null ||
                result.overtimeCandidate == 0 ||
                candidates.any((value) => value != result.overtimeCandidate)) {
              throw _failure;
            }
          }
          final firstDate = clock.dateAt(result.first, zone);
          if (firstDate != workDay && firstDate != moveWorkDay(workDay, 1)) {
            throw _failure;
          }
        }
        final totals = attendanceTotals(row, current);
        final reversed = row['state'] == AttendanceState.reversed.name;
        if (row['first_at'] != totals.first ||
            row['last_at'] != totals.last ||
            reversed != reversals.contains(id) ||
            (!reversed && row['state'] != totals.state.name) ||
            row['revision'] != revisions.length + (reversed ? 1 : 0)) {
          throw _failure;
        }
        if (row['assignment_id'] != null) {
          final source = sources[id];
          if (source == null) throw _failure;
          final shift = WorkShift.fromRow(source);
          final interval = shift.interval(clock, workDay, zone);
          if ((source['weekdays'] as int) & workWeekdayBit(workDay) == 0 ||
              interval.start != row['scheduled_start'] ||
              interval.end != row['scheduled_end'] ||
              shift.lateGrace != row['late_grace'] ||
              shift.earlyGrace != row['early_grace'] ||
              (row['break_mode'] != 'none' &&
                  row['break_mode'] != shift.breakMode.name) ||
              (row['break_mode'] == 'fixed' &&
                  row['break_minutes'] != shift.breakMinutes) ||
              (!shift.overtime && row['overtime'] == 1)) {
            throw _failure;
          }
        }
      }
      after = rows.last['id'] as String;
    }
  }

  static Future<void> _reviewHistory(DatabaseExecutor db) async {
    final clock = StoreClock();
    for (final table in [
      'work_shift_revisions',
      'work_assignment_revisions',
      'work_leave_revisions',
      'work_overtime_revisions',
    ]) {
      String? id;
      int? revision;
      Map<String, Object?>? prior;
      while (true) {
        final rows = await db.query(
          table,
          where: id == null ? null : '(id,revision)>(?,?)',
          whereArgs: id == null ? null : [id, revision],
          orderBy: 'id,revision',
          limit: 128,
        );
        if (rows.isEmpty) break;
        for (final row in rows) {
          if (prior?['id'] != row['id']) prior = null;
          if (table == 'work_shift_revisions') {
            WorkShift.fromRow(row).validate();
          } else if (table == 'work_assignment_revisions') {
            CalendarDate(row['start_day'] as String);
            if (row['end_day'] case final String end) CalendarDate(end);
            if (prior != null && prior['employee_id'] != row['employee_id']) {
              throw _failure;
            }
          } else {
            clock.validateZone(row['zone'] as String);
            final state = WorkDecision.values.byName(row['state'] as String);
            final before = prior == null
                ? null
                : WorkDecision.values.byName(prior['state'] as String);
            if (!validWorkDecision(before, state) ||
                (prior != null &&
                    [
                      'employee_id',
                      'zone',
                      if (table == 'work_leave_revisions') ...[
                        'type_id',
                        'type_revision',
                        'start_day',
                        'end_day',
                        'portion',
                        'half_days',
                      ] else ...[
                        'work_day',
                        'session_id',
                        'session_revision',
                        'candidate_ms',
                      ],
                    ].any((key) => prior![key] != row[key]))) {
              throw _failure;
            }
            if (table == 'work_leave_revisions') {
              final days =
                  workDaysBetween(
                    CalendarDate(row['start_day'] as String),
                    CalendarDate(row['end_day'] as String),
                  ) +
                  1;
              if (days < 1 ||
                  days > 366 ||
                  row['half_days'] !=
                      (row['portion'] == 'full' ? 2 * days : 1)) {
                throw _failure;
              }
            } else {
              CalendarDate(row['work_day'] as String);
              final approved = row['approved_minutes'] as int?;
              if (approved != null &&
                  approved * 60000 > (row['candidate_ms'] as int)) {
                throw _failure;
              }
            }
          }
          prior = row;
        }
        id = rows.last['id'] as String;
        revision = rows.last['revision'] as int;
      }
    }
    await _reject(db, '''
      SELECT 1 FROM work_overtime_revisions o WHERE o.session_id IS NOT NULL
      AND NOT EXISTS(SELECT 1 FROM attendance_sessions s JOIN attendance_event_revisions e
        ON e.session_id=s.id AND e.session_revision=o.session_revision
        WHERE s.id=o.session_id AND s.employee_id=o.employee_id
        AND s.period=o.period AND s.work_day=o.work_day) LIMIT 1
    ''');
    await _reject(db, '''
      SELECT 1 FROM work_leave_revisions a JOIN work_leave_revisions b
        ON a.employee_id=b.employee_id AND a.id<b.id
        AND a.start_day<=b.end_day AND b.start_day<=a.end_day
        AND (a.portion='full' OR b.portion='full' OR a.portion=b.portion)
      WHERE a.state='approved' AND b.state='approved'
        AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=a.id AND n.revision>a.revision)
        AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=b.id AND n.revision>b.revision)
      LIMIT 1
    ''');
    final intervals = await db.getVersion() >= attendanceHistoryVersion;
    await _reject(db, '''
      SELECT 1 FROM work_overtime_revisions a JOIN work_overtime_revisions b
        ON a.employee_id=b.employee_id AND a.id<b.id
        AND a.work_day=b.work_day AND a.session_id IS b.session_id
      ${intervals ? '''LEFT JOIN work_overtime_intervals x ON x.id=a.id
      LEFT JOIN work_overtime_intervals y ON y.id=b.id''' : ''}
      WHERE a.state IN ('pending','approved') AND b.state IN ('pending','approved')
        ${intervals ? 'AND ((x.id IS NULL AND y.id IS NULL) OR (x.start_at=y.start_at AND x.end_at=y.end_at))' : ''}
        AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=a.id AND n.revision>a.revision)
        AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=b.id AND n.revision>b.revision)
      LIMIT 1
    ''');
  }

  static Future<void> _approvedQuota(DatabaseExecutor db) => _reject(db, '''
    WITH requests AS (
      SELECT l.*,CAST(substr(l.start_day,1,4) AS INTEGER) AS first_year,
        CAST(substr(l.end_day,1,4) AS INTEGER) AS last_year,
        EXISTS(SELECT 1 FROM work_leave_types t WHERE t.id=l.type_id
          AND t.revision=l.type_revision AND t.limited=1) AS limited
      FROM work_leave_revisions l WHERE l.state='approved'
      AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n WHERE n.id=l.id AND n.revision>l.revision)
    ), years AS (
      SELECT employee_id,type_id,first_year AS year FROM requests WHERE limited=1
      UNION
      SELECT employee_id,type_id,last_year FROM requests WHERE limited=1
    ), consumed AS (
      SELECT y.employee_id,y.type_id,y.year,SUM(CASE WHEN r.portion='full' THEN
        2*(CAST(julianday(min(r.end_day,printf('%04d-12-31',y.year)))
          -julianday(max(r.start_day,printf('%04d-01-01',y.year))) AS INTEGER)+1)
        ELSE 1 END) AS units
      FROM years y JOIN requests r ON r.employee_id=y.employee_id AND r.type_id=y.type_id
        AND y.year BETWEEN r.first_year AND r.last_year
      GROUP BY y.employee_id,y.type_id,y.year
    )
    SELECT 1 FROM consumed c WHERE c.units>COALESCE((
      SELECT q.half_days FROM work_leave_quota_revisions q
      WHERE q.employee_id=c.employee_id AND q.type_id=c.type_id AND q.year=c.year
      ORDER BY q.revision DESC LIMIT 1),0) LIMIT 1
  ''');
}
