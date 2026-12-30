part of 'payroll_service.dart';

/// Work-period figures and money movement use separate dates. A missing
/// attendance source leaves attendance metrics unavailable.
typedef EmployeeAnalytics = ({
  String currency,
  int scale,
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
  bool laborPartial,
  int workedDays,
  int? workMilliseconds,
  int? scheduledDays,
  int? presentScheduled,
  int late,
  int lateMilliseconds,
  int early,
  int incomplete,
  int conflicts,
  int approvedOvertime,
  int pendingOvertime,
  List<({String category, int halfDays})> approvedLeave,
  List<Map<String, Object?>> components,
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
    (db) async {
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
      final activeEmployees = source == null
          ? await _analyticsActiveOn(db, last, end, employee, job)
          : null;
      final priorDay = DateTime.parse(
        '${first.iso}T00:00:00Z',
      ).subtract(Duration(days: workDaysBetween(first, last) + 1));
      final priorStart = priorDay.year < 1
          ? start
          : access.clock
                .dayStart(
                  CalendarDate(priorDay.toIso8601String().substring(0, 10)),
                  zone,
                )
                .milliseconds;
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
      BigInt? labor, previousLabor;
      if (found.isNotEmpty) {
        final cutoff = found.single['effective_at'] as int;
        final result = (await db.rawQuery(
          '''WITH span(start_at,prior_at,end_at) AS (VALUES (CAST(? AS INTEGER),CAST(? AS INTEGER),CAST(? AS INTEGER)))
        SELECT ${exactSqlSum('labor', 'CASE WHEN f.effective_at>=span.start_at THEN l.minor END')},
          ${exactSqlSum('prior', 'CASE WHEN f.effective_at<span.start_at THEN l.minor END')}
        FROM finance_payroll_posts f JOIN finance_payroll_legs l ON l.post_id=f.id
        JOIN payroll_slips s ON s.id=f.slip_id AND s.revision=f.slip_revision
        JOIN payroll_periods p ON p.id=s.period_id
        CROSS JOIN span
        WHERE f.effective_at>=span.prior_at AND f.effective_at<span.end_at
          AND l.account_key='operatingExpense' $predicate''',
          [start, priorStart, end, ?employee, ?job, ?source?.name],
        )).single;
        labor = readExactSqlSum(result, 'labor');
        if (cutoff <= priorStart && start != priorStart) {
          previousLabor = readExactSqlSum(result, 'prior');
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
       FROM items GROUP BY label,kind ORDER BY kind,label LIMIT 80''',
        [...arguments.take(2), end, ...arguments.skip(2), end],
      );
      final workingDays = <(String, String)>{};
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
          AND NOT EXISTS(SELECT 1 FROM attendance_reversals r WHERE r.session_id=s.id AND r.recorded_at<?)
        ORDER BY s.work_day,s.employee_id,s.id LIMIT 80''',
          [
            first.iso,
            last.iso,
            ?employee,
            ?job,
            if (cursor != null) ...[cursor.$1, cursor.$2, cursor.$3],
            end,
          ],
        );
        if (page.isEmpty) break;
        visited += page.length;
        if (visited > 20000) throw const AppError('m59FileLimit');
        final marks = List.filled(page.length, '?').join(',');
        final events = await db.rawQuery(
          '''SELECT e.* FROM attendance_event_revisions e
        WHERE e.session_id IN ($marks) AND e.recorded_at<? AND NOT EXISTS(
          SELECT 1 FROM attendance_event_revisions n WHERE n.session_id=e.session_id
          AND n.event_no=e.event_no AND n.version>e.version AND n.recorded_at<?)
        ORDER BY e.session_id,e.event_no''',
          [for (final session in page) session['id'], end, end],
        );
        final grouped = <String, List<Map<String, Object?>>>{};
        for (final event in events) {
          grouped
              .putIfAbsent(event['session_id'] as String, () => [])
              .add(event);
        }
        for (final session in page) {
          final history = grouped[session['id']];
          if (history == null) continue;
          final totals = attendanceTotals(session, history);
          if (totals.anomaly) {
            conflicts++;
            continue;
          }
          final lateness = totals.lateBeyondGrace ?? 0;
          if (lateness > 0) {
            late++;
            lateMilliseconds += lateness;
          }
          if ((totals.earlyBeyondGrace ?? 0) > 0) early++;
          if (totals.net case final int hours) {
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
      int? scheduled, present;
      final calendarMayApply = (await db.rawQuery(
        '''SELECT 1 FROM attendance_day_policies
      WHERE effective_day<=? AND mode<>'free' AND flags & ?<>0 LIMIT 1''',
        [last.iso, AttendanceFlags.attendance],
      )).isNotEmpty;
      if (source != PayrollSource.manual &&
          calendarMayApply &&
          end >= access.clock.milliseconds) {
        try {
          final calendar = await attendance.payrollCalendarCountsOn(
            db,
            first,
            last,
            employee: employee,
            job: job,
          );
          if (calendar.scheduled > 0) {
            scheduled = calendar.scheduled;
            present = calendar.present;
          }
        } on AppError catch (error) {
          if (error.message != 'm59FileLimit') rethrow;
        }
      }
      return (
        currency: settings['currency_code'] as String,
        scale: settings['currency_scale'] as int,
        employees: aggregates['employees'] as int,
        activeEmployees: activeEmployees,
        finalized: aggregates['finalized'] as int,
        drafts: aggregates['drafts'] as int,
        gross: readExactSqlSum(aggregates, 'gross'),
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
        laborPartial:
            found.isNotEmpty && (found.single['effective_at'] as int) > start,
        workedDays: workingDays.length,
        workMilliseconds: complete == 0 ? null : worked,
        scheduledDays: scheduled,
        presentScheduled: present,
        late: late,
        lateMilliseconds: lateMilliseconds,
        early: early,
        incomplete: incomplete,
        conflicts: conflicts,
        approvedOvertime: overtime.approved,
        pendingOvertime: overtime.pending,
        approvedLeave: leave,
        components: components,
      );
    },
    allowDisabled: true,
    expected: expected,
  );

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
