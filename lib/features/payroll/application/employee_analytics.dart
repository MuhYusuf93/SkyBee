part of 'payroll_service.dart';

/// All user selections for a single analytics read.
typedef EmployeeAnalyticsQuery = ({
  CalendarDate first,
  CalendarDate last,
  String? employee,
  String? employeeName,
  String? job,
  PayrollSource? source,
});

typedef EmployeeAnalyticsResult = (
  EmployeeAnalytics,
  ({int? sales, int? gross}),
);

/// Work-period figures and money movement use separate dates. A missing
/// attendance source leaves attendance metrics unavailable.
typedef EmployeeAnalytics = ({
  String currency,
  int scale,
  String zone,
  int employees,
  int? activeEmployees,
  int finalized,
  int drafts,
  BigInt gross,
  BigInt deductions,
  BigInt net,
  BigInt draftNet,
  BigInt paid,
  BigInt unpaid,
  BigInt overpaid,
  BigInt? advances,
  BigInt? recordedLabor,
  BigInt? previousLabor,
  List<({CalendarDate first, CalendarDate last, BigInt? labor, bool partial})>
  trend,
  int? laborEmployees,
  BigInt? averageGross,
  BigInt? averageLabor,
  BigInt? laborPerHour,
  int? laborCohortMilliseconds,
  bool laborPartial,
  int workedDays,
  int? workMilliseconds,
  int? scheduledDays,
  int? presentScheduled,
  int? scheduledMilliseconds,
  int? unassessedDays,
  bool calendarRangeLimit,
  int late,
  int lateMilliseconds,
  int early,
  int incomplete,
  int conflicts,
  int approvedOvertime,
  int pendingOvertime,
  List<({String category, int halfDays})> approvedLeave,
  List<Map<String, Object?>> components,
  bool componentsLimited,
  int revision,
  int attendanceThrough,
});

extension EmployeeAnalyticsQueries on PayrollService {
  Future<void> recheckEmployeeAnalytics(PayrollGrant grant) => _owner(
    (db) async {
      final date = CalendarDate('2000-01-01');
      await _analyticsAccess(db, date, date);
    },
    allowDisabled: true,
    expected: grant,
  );
  Future<bool> employeeAnalyticsEnabled() async =>
      financeSupported &&
      await database.read(
        (db) async =>
            (await db.query(
              'store_feature_policy',
              columns: ['employee_analytics_enabled'],
              where: 'id=1',
            )).single['employee_analytics_enabled'] ==
            1,
      );

  Future<EmployeeAnalytics> employeeAnalytics(
    CalendarDate first,
    CalendarDate last, {
    String? employee,
    String? job,
    PayrollSource? source,
    PayrollGrant? expected,
  }) => _owner(
    (db) => _employeeAnalyticsOn(db, first, last, employee, job, source),
    allowDisabled: true,
    expected: expected,
  );

  /// Payroll and business-wide ratios observe one authorized database lease.
  Future<EmployeeAnalyticsResult> employeeAnalyticsReport(
    EmployeeAnalyticsQuery query,
    FinanceService finance,
    PayrollGrant expected,
  ) => _owner(
    (db) async {
      final result = await _employeeAnalyticsOn(
        db,
        query.first,
        query.last,
        query.employee,
        query.job,
        query.source,
      );
      if (query.employee != null ||
          query.job != null ||
          query.source != null ||
          result.recordedLabor == null ||
          result.laborPartial) {
        return (result, (sales: null, gross: null));
      }
      return (
        result,
        await finance.payrollCostRatiosOn(db, (
          first: query.first,
          last: query.last,
        ), recordedLabor: result.recordedLabor),
      );
    },
    allowDisabled: true,
    expected: expected,
  );

  Future<EmployeeAnalytics> _employeeAnalyticsOn(
    DatabaseExecutor db,
    CalendarDate first,
    CalendarDate last,
    String? employee,
    String? job,
    PayrollSource? source,
  ) async {
    await _analyticsAccess(db, first, last);
    final arguments = <Object?>[
      first.iso,
      last.iso,
      ?employee,
      ?job,
      ?source?.name,
    ];
    final predicate = _analyticsFilter(employee, job, source);
    final settings = (await db.query(
      'store_settings',
      columns: ['currency_code', 'currency_scale', 'time_zone'],
      where: 'id=1',
    )).single;
    final zone = settings['time_zone'] as String;
    final start = access.clock.dayStart(first, zone).milliseconds;
    final end = access.clock.dayStart(last, zone, nextDay: true).milliseconds;
    final now = access.clock.milliseconds;
    final attendanceThrough = end <= now ? end - 1 : now;
    final activeEmployees = source == null
        ? await _analyticsActiveOn(db, last, end, employee, job)
        : null;
    final duration = workDaysBetween(first, last) + 1;
    CalendarDate? offsetDate(int n) {
      final day = DateTime.parse(
        '${first.iso}T00:00:00Z',
      ).subtract(Duration(days: n));
      return day.year < 1
          ? null
          : CalendarDate(day.toIso8601String().substring(0, 10));
    }

    final priorDay = offsetDate(duration);
    final earlierDay = offsetDate(duration * 2);
    final priorStart = priorDay == null
        ? start
        : access.clock.dayStart(priorDay, zone).milliseconds;
    final earlierStart = earlierDay == null
        ? priorStart
        : access.clock.dayStart(earlierDay, zone).milliseconds;
    final aggregates = (await db.rawQuery(
      '''WITH span(last_day,end_at,first_day) AS (VALUES (?,CAST(? AS INTEGER),?)), selected AS (
      SELECT s.*,p.last_day,row_number() OVER(PARTITION BY s.id ORDER BY s.revision DESC) AS priority
      FROM payroll_periods p JOIN payroll_slips s ON s.period_id=p.id
      WHERE p.last_day<=(SELECT last_day FROM span)
        AND s.recorded_at<(SELECT end_at FROM span) $predicate
    ), scope AS (
      SELECT s.*,coalesce((SELECT sum(CASE e.kind WHEN 'payment' THEN e.amount ELSE -e.amount END)
        FROM payroll_events e WHERE e.slip_id=s.id AND e.day<=(SELECT last_day FROM span)
          AND e.recorded_at<(SELECT end_at FROM span)
          AND e.kind IN ('payment','paymentReversal')),0) AS paid
      FROM selected s WHERE priority=1 AND state IN ('draft','finalized','adjusted')
    ), totals AS (SELECT *,state<>'draft' AS committed,
      last_day>=(SELECT first_day FROM span) AS in_period FROM scope)
    SELECT count(DISTINCT CASE WHEN committed AND in_period THEN employee_id END) AS employees,
      count(CASE WHEN committed AND in_period THEN 1 END) AS finalized,
      count(CASE WHEN NOT committed AND in_period THEN 1 END) AS drafts,
      ${exactSqlSum('gross', 'CASE WHEN committed AND in_period THEN gross END')},
      ${exactSqlSum('deductions', 'CASE WHEN committed AND in_period THEN deductions END')},
      ${exactSqlSum('net', 'CASE WHEN committed AND in_period THEN net END')},
      ${exactSqlSum('draft', 'CASE WHEN NOT committed AND in_period THEN net END')},
      ${exactSqlSum('unpaid', 'CASE WHEN committed AND net>paid THEN net-paid END')},
      ${exactSqlSum('overpaid', 'CASE WHEN committed AND net<paid THEN paid-net END')}
      FROM totals''',
      [last.iso, end, first.iso, ?employee, ?job, ?source?.name],
    )).single;
    final payments = (await db.rawQuery(
      '''SELECT ${exactSqlSum('paid', "CASE e.kind WHEN 'payment' THEN e.amount ELSE -e.amount END")}
      FROM payroll_events e JOIN payroll_slips s ON s.id=e.slip_id AND s.revision=e.slip_revision
      JOIN payroll_periods p ON p.id=s.period_id WHERE e.day BETWEEN ? AND ?
      AND e.recorded_at<? AND e.kind IN('payment','paymentReversal') $predicate''',
      [first.iso, last.iso, end, ?employee, ?job, ?source?.name],
    )).single;
    final advances = (await db.rawQuery(
      '''WITH span(last_day,end_at) AS (VALUES (?,CAST(? AS INTEGER))), balances AS (
      SELECT a.amount-coalesce((SELECT sum(CASE e.kind WHEN 'allocation' THEN e.amount ELSE -e.amount END)
        FROM payroll_events e WHERE e.advance_id=a.id AND e.kind IN('allocation','allocationReversal')
          AND e.day<=span.last_day AND e.recorded_at<span.end_at),0)-coalesce((SELECT sum(c.amount-c.previous_amount)
        FROM payroll_allocation_corrections c JOIN payroll_events e ON e.id=c.allocation_id
        JOIN payroll_slips s ON s.id=c.slip_id AND s.revision=c.slip_revision
        WHERE e.advance_id=a.id AND c.day<=span.last_day AND s.recorded_at<span.end_at),0) AS amount
      FROM payroll_advances a CROSS JOIN span WHERE a.day<=span.last_day AND a.recorded_at<span.end_at
        ${employee == null ? '' : 'AND a.employee_id=?'}
    ) SELECT ${exactSqlSum('advances', 'amount')} FROM balances''',
      [last.iso, end, ?employee],
    )).single;
    final found = await db.query(
      'finance_payroll_cutover',
      columns: ['effective_at'],
      where: 'id=1 AND effective_at<?',
      whereArgs: [end],
    );
    BigInt? labor, previousLabor, earlierLabor, laborPerHour;
    int? laborEmployees, laborCohortMilliseconds;
    if (found.isNotEmpty) {
      final cutoff = found.single['effective_at'] as int;
      final result = (await db.rawQuery(
        '''WITH span(start_at,prior_at,earlier_at,end_at) AS (VALUES (CAST(? AS INTEGER),CAST(? AS INTEGER),CAST(? AS INTEGER),CAST(? AS INTEGER)))
        SELECT ${exactSqlSum('labor', 'CASE WHEN f.effective_at>=span.start_at THEN l.minor END')},
          ${exactSqlSum('prior', 'CASE WHEN f.effective_at>=span.prior_at AND f.effective_at<span.start_at THEN l.minor END')},
          ${exactSqlSum('earlier', 'CASE WHEN f.effective_at<span.prior_at THEN l.minor END')},
          count(DISTINCT CASE WHEN f.effective_at>=span.start_at THEN s.employee_id END) AS employees
        FROM finance_payroll_posts f JOIN finance_payroll_legs l ON l.post_id=f.id
        JOIN payroll_slips s ON s.id=f.slip_id AND s.revision=f.slip_revision
        JOIN payroll_periods p ON p.id=s.period_id
        CROSS JOIN span
        WHERE f.effective_at>=span.earlier_at AND f.effective_at<span.end_at
          AND l.account_key='operatingExpense' $predicate''',
        [start, priorStart, earlierStart, end, ?employee, ?job, ?source?.name],
      )).single;
      labor = readExactSqlSum(result, 'labor');
      laborEmployees = result['employees'] as int;
      if (cutoff <= start &&
          labor > BigInt.zero &&
          source != PayrollSource.manual) {
        laborCohortMilliseconds = await _analyticsLaborHoursOn(
          db,
          first,
          last,
          start,
          end,
          attendanceThrough,
          zone,
          employee,
          job,
          source,
        );
        if (laborCohortMilliseconds != null) {
          laborPerHour =
              labor *
              BigInt.from(3600000) ~/
              BigInt.from(laborCohortMilliseconds);
        }
      }
      if (cutoff <= priorStart && start != priorStart) {
        previousLabor = readExactSqlSum(result, 'prior');
      }
      if (cutoff <= earlierStart && earlierStart < priorStart) {
        earlierLabor = readExactSqlSum(result, 'earlier');
      }
    }
    final components = await db.rawQuery(
      '''WITH slips AS (
      SELECT s.* FROM payroll_periods p JOIN payroll_slips s ON s.period_id=p.id
      WHERE p.last_day BETWEEN ? AND ? AND s.recorded_at<CAST(? AS INTEGER) $predicate
      AND s.state IN('finalized','adjusted') AND NOT EXISTS(SELECT 1 FROM payroll_slips n
        WHERE n.id=s.id AND n.revision>s.revision AND n.recorded_at<CAST(? AS INTEGER))
    ), items AS (
      SELECT json_extract(l.value,'\$.label') AS label,json_extract(l.value,'\$.kind') AS kind,
        json_extract(l.value,'\$.amount') AS amount
      FROM slips s JOIN json_each(s.snapshot,'\$.lines') l
      WHERE json_extract(l.value,'\$.source') NOT LIKE 'advance:%'
    ) SELECT label,kind,${exactSqlSum('amount', 'amount')}
       FROM items GROUP BY label,kind ORDER BY kind,label LIMIT 81''',
      [...arguments.take(2), end, ...arguments.skip(2), end],
    );
    final workingDays = <(String, String)>{};
    final workIntervals = <(String, String), List<WorkInterval>>{};
    var overlappingWork = false;
    var worked = 0,
        complete = 0,
        late = 0,
        lateMilliseconds = 0,
        early = 0,
        incomplete = 0,
        conflicts = 0;
    (String, String, String)? cursor;
    var visited = 0;
    while (source != PayrollSource.manual) {
      final page = await db.rawQuery(
        '''SELECT s.* FROM attendance_sessions s
        JOIN employee_revisions v ON v.employee_id=s.employee_id AND v.revision=s.recorded_revision
        WHERE s.work_day BETWEEN ? AND ?
          ${employee == null ? '' : 'AND s.employee_id=?'} ${job == null ? '' : 'AND v.job=?'}
          ${cursor == null ? '' : 'AND (s.work_day,s.employee_id,s.id)>(?,?,?)'}
          AND NOT EXISTS(SELECT 1 FROM attendance_reversals r WHERE r.session_id=s.id AND r.recorded_at<=?)
        ORDER BY s.work_day,s.employee_id,s.id LIMIT 80''',
        [
          first.iso,
          last.iso,
          ?employee,
          ?job,
          if (cursor != null) ...[cursor.$1, cursor.$2, cursor.$3],
          attendanceThrough,
        ],
      );
      if (page.isEmpty) break;
      visited += page.length;
      if (visited > 20000) throw const AppError('m59FileLimit');
      for (final session in await attendance.payrollSessionsAsOfOn(
        db,
        page,
        attendanceThrough,
      )) {
        if (session['history_anomaly'] == true) {
          conflicts++;
          continue;
        }
        final lateness = session['history_late'] as int? ?? 0;
        if (lateness > 0) {
          late++;
          lateMilliseconds += lateness;
        }
        if ((session['history_early'] as int? ?? 0) > 0) early++;
        if (session['history_net'] case final int hours) {
          final employeeId = session['employee_id'] as String;
          final span = (
            start: session['first_at'] as int,
            end: session['last_at'] as int,
          );
          final day = access.clock.dateAt(span.start, zone);
          final lastDay = access.clock.dateAt(span.end, zone);
          final days = workDaysBetween(day, lastDay);
          if (days > 31) {
            conflicts++;
            continue;
          }
          var overlap = false;
          for (var offset = 0; offset <= days; offset++) {
            final spans = workIntervals.putIfAbsent((
              employeeId,
              moveWorkDay(day, offset).iso,
            ), () => []);
            overlap |= spans.any(
              (other) => span.start < other.end && other.start < span.end,
            );
            spans.add(span);
          }
          if (overlap) {
            conflicts++;
            overlappingWork = true;
          }
          worked += hours;
          complete++;
          workingDays.add((
            session['employee_id'] as String,
            session['work_day'] as String,
          ));
        } else {
          incomplete++;
        }
      }
      cursor = (
        page.last['work_day'] as String,
        page.last['employee_id'] as String,
        page.last['id'] as String,
      );
    }
    final overtime = source == PayrollSource.manual
        ? (approved: 0, pending: 0)
        : (await db.rawQuery(
                '''SELECT coalesce(sum(o.approved_minutes),0) AS approved,
      count(CASE WHEN o.state='pending' THEN 1 END) AS pending
      FROM work_overtime_revisions o JOIN employee_revisions v ON v.employee_id=o.employee_id AND v.revision=o.recorded_revision
      WHERE o.work_day BETWEEN ? AND ? AND o.state IN('approved','pending') AND o.recorded_at<?
      ${employee == null ? '' : 'AND o.employee_id=?'} ${job == null ? '' : 'AND v.job=?'}
      AND NOT EXISTS(SELECT 1 FROM work_overtime_revisions n WHERE n.id=o.id AND n.revision>o.revision AND n.recorded_at<?)''',
                [first.iso, last.iso, end, ?employee, ?job, end],
              ))
              .map(
                (row) => (
                  approved: row['approved'] as int,
                  pending: row['pending'] as int,
                ),
              )
              .single;
    final leave = source == PayrollSource.manual
        ? <({String category, int halfDays})>[]
        : (await db.rawQuery(
                '''
        WITH span(first_day,last_day,end_at) AS (VALUES (?,?,CAST(? AS INTEGER)))
        SELECT t.category,sum(CASE WHEN l.portion='full'
          THEN (cast(julianday(min(l.end_day,span.last_day))-julianday(max(l.start_day,span.first_day)) AS INTEGER)+1)*2
          ELSE 1 END) AS half_days
        FROM work_leave_revisions l JOIN work_leave_types t ON t.id=l.type_id AND t.revision=l.type_revision
        JOIN employee_revisions v ON v.employee_id=l.employee_id AND v.revision=l.recorded_revision
        CROSS JOIN span
        WHERE l.start_day<=span.last_day AND l.end_day>=span.first_day
          AND l.state='approved' AND l.recorded_at<span.end_at
          ${employee == null ? '' : 'AND l.employee_id=?'} ${job == null ? '' : 'AND v.job=?'}
          AND NOT EXISTS(SELECT 1 FROM work_leave_revisions n
            WHERE n.id=l.id AND n.revision>l.revision AND n.recorded_at<span.end_at)
        GROUP BY t.category ORDER BY t.category
      ''',
                [first.iso, last.iso, end, ?employee, ?job],
              ))
              .map(
                (row) => (
                  category: row['category'] as String,
                  halfDays: row['half_days'] as int,
                ),
              )
              .toList();
    int? scheduled, present, scheduledMilliseconds, unassessed;
    var calendarRangeLimit = false;
    final calendarMayApply =
        source != PayrollSource.manual &&
        (await db.rawQuery(
          '''SELECT 1 FROM work_assignment_revisions
      WHERE start_day<=? AND (end_day IS NULL OR end_day>=?) AND recorded_at<=?
        ${employee == null ? '' : 'AND employee_id=?'} LIMIT 1''',
          [last.iso, first.iso, attendanceThrough, ?employee],
        )).isNotEmpty;
    if (calendarMayApply) {
      try {
        final calendar = await attendance.payrollCalendarCountsOn(
          db,
          first,
          last,
          employee: employee,
          job: job,
          through: attendanceThrough,
        );
        unassessed = calendar.awaiting;
        if (calendar.scheduled > 0) {
          scheduled = calendar.scheduled;
          present = calendar.present;
          scheduledMilliseconds = calendar.scheduledMilliseconds;
        }
      } on AppError catch (error) {
        if (error.message != 'm59FileLimit') rethrow;
        calendarRangeLimit = true;
      }
    }
    final employeeCount = aggregates['employees'] as int;
    final gross = readExactSqlSum(aggregates, 'gross');
    final partial =
        found.isNotEmpty && (found.single['effective_at'] as int) > start;
    return (
      currency: settings['currency_code'] as String,
      scale: settings['currency_scale'] as int,
      zone: zone,
      employees: employeeCount,
      activeEmployees: activeEmployees,
      finalized: aggregates['finalized'] as int,
      drafts: aggregates['drafts'] as int,
      gross: gross,
      deductions: readExactSqlSum(aggregates, 'deductions'),
      net: readExactSqlSum(aggregates, 'net'),
      draftNet: readExactSqlSum(aggregates, 'draft'),
      paid: readExactSqlSum(payments, 'paid'),
      unpaid: readExactSqlSum(aggregates, 'unpaid'),
      overpaid: readExactSqlSum(aggregates, 'overpaid'),
      advances: job == null && source == null
          ? readExactSqlSum(advances, 'advances')
          : null,
      recordedLabor: labor,
      previousLabor: previousLabor,
      trend: [
        (first: first, last: last, labor: labor, partial: partial),
        if (priorDay != null)
          (
            first: priorDay,
            last: offsetDate(1)!,
            labor: previousLabor,
            partial: false,
          ),
        if (earlierDay != null)
          (
            first: earlierDay,
            last: offsetDate(duration + 1)!,
            labor: earlierLabor,
            partial: false,
          ),
      ],
      laborEmployees: laborEmployees,
      averageGross: employeeCount > 0
          ? gross ~/ BigInt.from(employeeCount)
          : null,
      averageLabor: !partial && labor != null && laborEmployees! > 0
          ? labor ~/ BigInt.from(laborEmployees)
          : null,
      laborPerHour: laborPerHour,
      laborCohortMilliseconds: laborCohortMilliseconds,
      laborPartial: partial,
      workedDays: workingDays.length,
      workMilliseconds: complete == 0 || overlappingWork ? null : worked,
      scheduledDays: scheduled,
      presentScheduled: present,
      scheduledMilliseconds: scheduledMilliseconds,
      unassessedDays: unassessed,
      calendarRangeLimit: calendarRangeLimit,
      late: late,
      lateMilliseconds: lateMilliseconds,
      early: early,
      incomplete: incomplete,
      conflicts: conflicts,
      approvedOvertime: overtime.approved,
      pendingOvertime: overtime.pending,
      approvedLeave: leave,
      components: components.take(80).toList(growable: false),
      componentsLimited: components.length > 80,
      revision: database.revision,
      attendanceThrough: attendanceThrough,
    );
  }

  /// Compare posted cost only with the paid-work evidence referenced by that
  /// cost's own cohort. A correction spanning a different work period, manual
  /// units or an ambiguous session revision leaves the quotient unavailable.
  Future<int?> _analyticsLaborHoursOn(
    DatabaseExecutor db,
    CalendarDate first,
    CalendarDate last,
    int start,
    int end,
    int through,
    String zone,
    String? employee,
    String? job,
    PayrollSource? source,
  ) async {
    final slips = await db.rawQuery(
      '''
      SELECT s.snapshot,p.first_day,p.last_day,p.source,p.zone,f.kind,s.snapshot_contract
      FROM finance_payroll_posts f JOIN payroll_slips s ON s.id=f.slip_id AND s.revision=f.slip_revision
      JOIN payroll_periods p ON p.id=s.period_id
      WHERE f.effective_at>=? AND f.effective_at<? ${_analyticsFilter(employee, job, source)}
        AND EXISTS(SELECT 1 FROM finance_payroll_legs l WHERE l.post_id=f.id AND l.account_key='operatingExpense')
      ORDER BY f.effective_at,f.sequence LIMIT 2501''',
      [start, end, ?employee, ?job, ?source?.name],
    );
    if (slips.length > 2500) return null;
    final sessions = <String, ({int revision, int net})>{};
    for (final row in slips) {
      if (row['kind'] != 'payrollAccrual' ||
          row['source'] != 'attendance' ||
          row['snapshot_contract'] != 2 ||
          row['zone'] != zone ||
          (row['first_day'] as String).compareTo(first.iso) < 0 ||
          (row['last_day'] as String).compareTo(last.iso) > 0) {
        return null;
      }
      final snapshot =
          jsonDecode(row['snapshot'] as String) as Map<String, Object?>;
      var total = 0;
      for (final item
          in (snapshot['sources'] as List).cast<Map<String, Object?>>()) {
        if (item['type'] == 'manual') return null;
        if (item['type'] != 'session' || item['reversed'] == true) continue;
        if (item['usable'] != true ||
            item['net'] is! int ||
            item['zone'] != zone ||
            (item['last'] as int) > through) {
          return null;
        }
        final id = item['id'] as String;
        final evidence = (
          revision: item['revision'] as int,
          net: item['net'] as int,
        );
        if (sessions.containsKey(id) && sessions[id] != evidence) return null;
        sessions[id] = evidence;
        total += evidence.net;
      }
      if (total <= 0 ||
          total !=
              PayrollUnits.fromJson(
                snapshot['units'] as Map<String, Object?>,
              ).milliseconds) {
        return null;
      }
    }
    final entries = sessions.entries.toList();
    for (var i = 0; i < entries.length; i += 100) {
      final batch = entries.skip(i).take(100);
      final values = List.filled(
        batch.length,
        '(?, CAST(? AS INTEGER))',
      ).join(',');
      final discrepancies = await db.rawQuery(
        '''
        WITH source(id,revision) AS (VALUES $values)
        SELECT 1 FROM source s WHERE EXISTS(SELECT 1 FROM attendance_event_revisions e
          WHERE e.session_id=s.id AND e.session_revision>s.revision AND e.recorded_at<=?)
          OR EXISTS(SELECT 1 FROM attendance_reversals r WHERE r.session_id=s.id AND r.recorded_at<=?) LIMIT 1''',
        [
          for (final e in batch) ...[e.key, e.value.revision],
          through,
          through,
        ],
      );
      if (discrepancies.isNotEmpty) return null;
    }
    final duration = sessions.values.fold<int>(
      0,
      (sum, item) => sum + item.net,
    );
    return duration > 0 ? duration : null;
  }

  Future<int> _analyticsActiveOn(
    DatabaseExecutor db,
    CalendarDate day,
    int end,
    String? employee,
    String? job,
  ) async {
    var after = '';
    var active = 0;
    while (true) {
      final page = await db.rawQuery(
        '''SELECT e.id FROM employees e WHERE e.id>? ${employee == null ? '' : 'AND e.id=?'}
        AND EXISTS(SELECT 1 FROM employee_revisions h WHERE h.employee_id=e.id AND h.recorded_at<?)
        ORDER BY e.id LIMIT 100''',
        [after, ?employee, end],
      );
      if (page.isEmpty) return active;
      final roster = await EmployeeService.effectiveBatchOn(
        db,
        [for (final row in page) (row['id'] as String, day)],
        throughRevision: 0x1fffffffffffff,
        recordedBy: end - 1,
      );
      active += roster
          .where(
            (e) =>
                e?.eligible == true &&
                (job == null || e?.recordedSnapshot.job == job),
          )
          .length;
      if (page.length < 100) return active;
      after = page.last['id'] as String;
    }
  }

  String _analyticsFilter(
    String? employee,
    String? job,
    PayrollSource? source,
  ) =>
      '${employee == null ? '' : ' AND s.employee_id=?'}'
      '${job == null ? '' : " AND json_extract(s.snapshot,'\$.job')=?"}'
      '${source == null ? '' : ' AND p.source=?'}';

  Future<void> _analyticsAccess(
    DatabaseExecutor db,
    CalendarDate first,
    CalendarDate last,
  ) async {
    if (access.usesLocalOwnerGrant) {
      throw const AppError('storeProfileSensitiveNeedsPin');
    }
    if (!financeSupported ||
        (await db.query(
              'store_feature_policy',
              columns: ['employee_analytics_enabled'],
              where: 'id=1',
            )).single['employee_analytics_enabled'] !=
            1) {
      throw const AppError('employeeAnalyticsDisabled');
    }
    final range = workDaysBetween(first, last);
    if (range < 0 || range > 366) invalidPayroll();
  }
}
