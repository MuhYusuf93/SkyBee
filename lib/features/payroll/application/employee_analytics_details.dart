part of 'payroll_service.dart';

enum EmployeeAnalyticsReportKind {
  summary,
  payroll,
  attendance,
  reconciliation,
}

typedef EmployeeAnalyticsDetail = ({
  String date,
  String name,
  String? employee,
  String? job,
  String type,
  String? note,
  List<({String label, BigInt amount})> amounts,
  List<String> statuses,
  String? slip,
  String? advance,
  String? journal,
});

extension EmployeeAnalyticsDetails on PayrollService {
  /// The view and detailed export use the exact query and store revision of
  /// the summary. Refuse an oversized report explicitly before showing a page.
  Future<List<EmployeeAnalyticsDetail>> employeeAnalyticsDetails(
    EmployeeAnalyticsQuery query,
    EmployeeAnalytics data,
    EmployeeAnalyticsReportKind kind,
    PayrollGrant grant,
  ) => _owner(
    (db) async {
      await _analyticsAccess(db, query.first, query.last);
      if (database.revision != data.revision) {
        throw const AppError('payrollChanged');
      }
      final zone = data.zone;
      final start = access.clock.dayStart(query.first, zone).milliseconds;
      final end = access.clock
          .dayStart(query.last, zone, nextDay: true)
          .milliseconds;
      switch (kind) {
        case EmployeeAnalyticsReportKind.summary:
          return const [];
        case EmployeeAnalyticsReportKind.payroll:
          return _analyticsSlipDetailsOn(db, query, start, end);
        case EmployeeAnalyticsReportKind.attendance:
          if (query.source == PayrollSource.manual) return const [];
          final days = await attendance.payrollCalendarDetailsOn(
            db,
            query.first,
            query.last,
            query.employee,
            through: data.attendanceThrough,
            limit: 800,
          );
          return [
            for (final day in days)
              if (query.job == null || day.job == query.job)
                (
                  date: day.day.iso,
                  name: day.name,
                  employee: day.employee,
                  job: day.job,
                  type: 'employeeAnalyticsAttendanceTab',
                  note: day.shifts
                      .map((shift) => shift.shift.label)
                      .join(' · '),
                  amounts: [
                    if (day.assessableMilliseconds case final duration?)
                      (
                        label: 'employeeAnalyticsScheduledMinutes',
                        amount: BigInt.from(duration ~/ 60000),
                      ),
                    if (day.actualMilliseconds case final duration?)
                      (
                        label: 'payrollWorkMinutes',
                        amount: BigInt.from(duration ~/ 60000),
                      ),
                  ],
                  statuses: day.statuses,
                  slip: null,
                  advance: null,
                  journal: null,
                ),
          ];
        case EmployeeAnalyticsReportKind.reconciliation:
          return _analyticsReconciliationOn(db, query, start, end, zone);
      }
    },
    allowDisabled: true,
    expected: grant,
  );

  Future<List<EmployeeAnalyticsDetail>> _analyticsSlipDetailsOn(
    DatabaseExecutor db,
    EmployeeAnalyticsQuery query,
    int start,
    int end,
  ) async {
    final predicate = _analyticsFilter(query.employee, query.job, query.source);
    final amounts = await db.rawQuery(
      '''
      WITH span(first_day,last_day,start_at,end_at) AS (VALUES (?,?,CAST(? AS INTEGER),CAST(? AS INTEGER))), work AS (
        SELECT s.*,p.last_day,json_extract(s.snapshot,'\$.job') AS job,
          json_extract(s.snapshot,'\$.name') AS name,
          coalesce((SELECT sum(CASE e.kind WHEN 'payment' THEN e.amount ELSE -e.amount END)
            FROM payroll_events e WHERE e.slip_id=s.id AND e.day<=span.last_day
              AND e.recorded_at<span.end_at AND e.kind IN('payment','paymentReversal')),0) AS paid
        FROM payroll_periods p JOIN payroll_slips s ON s.period_id=p.id CROSS JOIN span
        WHERE p.last_day BETWEEN span.first_day AND span.last_day AND s.recorded_at<span.end_at
          AND s.state IN('finalized','adjusted') $predicate AND NOT EXISTS(
            SELECT 1 FROM payroll_slips n WHERE n.id=s.id AND n.revision>s.revision AND n.recorded_at<span.end_at)
      ), recognized AS (
        SELECT s.employee_id,json_extract(s.snapshot,'\$.name') AS name,
          json_extract(s.snapshot,'\$.job') AS job,s.id,f.id AS journal_id,
          f.effective_at,f.time_zone,l.minor
        FROM finance_payroll_posts f JOIN finance_payroll_legs l ON l.post_id=f.id
        JOIN payroll_slips s ON s.id=f.slip_id AND s.revision=f.slip_revision
        JOIN payroll_periods p ON p.id=s.period_id CROSS JOIN span
        WHERE f.effective_at>=span.start_at AND f.effective_at<span.end_at
          AND l.account_key='operatingExpense' $predicate
      )
      SELECT 'slip' AS type,employee_id,name,job,id,last_day AS period,gross,deductions,net,paid,
        snapshot,NULL AS journal_id,NULL AS recognized_at,NULL AS zone,NULL AS minor FROM work
      UNION ALL SELECT 'recognized',employee_id,name,job,id,NULL,NULL,NULL,NULL,NULL,NULL,
        journal_id,effective_at,time_zone,minor FROM recognized
      ORDER BY type,name,employee_id,job,period,id,journal_id LIMIT 801''',
      [
        query.first.iso,
        query.last.iso,
        start,
        end,
        ?query.employee,
        ?query.job,
        ?query.source?.name,
        ?query.employee,
        ?query.job,
        ?query.source?.name,
      ],
    );
    if (amounts.length > 800) throw const AppError('m59FileLimit');
    final byEmployee = <(String, String?, String?), BigInt>{};
    final byJob = <String?, BigInt>{};
    for (final row in amounts.where((row) => row['type'] == 'recognized')) {
      final job = row['job'] as String?;
      final key = (row['employee_id'] as String, row['name'] as String?, job);
      final amount = BigInt.from(row['minor'] as int);
      byEmployee.update(key, (sum) => sum + amount, ifAbsent: () => amount);
      byJob.update(job, (sum) => sum + amount, ifAbsent: () => amount);
    }
    final range = '${query.first.iso} / ${query.last.iso}';
    return [
      for (final row in byJob.entries)
        (
          date: range,
          name: '',
          employee: null,
          job: row.key,
          type: 'employeeAnalyticsLaborByJob',
          note: null,
          amounts: [(label: 'employeeAnalyticsLabor', amount: row.value)],
          statuses: const [],
          slip: null,
          advance: null,
          journal: null,
        ),
      for (final row in byEmployee.entries)
        (
          date: range,
          name: row.key.$2 ?? '',
          employee: row.key.$1,
          job: row.key.$3,
          type: 'employeeAnalyticsLaborByEmployee',
          note: null,
          amounts: [(label: 'employeeAnalyticsLabor', amount: row.value)],
          statuses: const [],
          slip: null,
          advance: null,
          journal: null,
        ),
      for (final row in amounts) _analyticsSlipDetail(row),
    ];
  }

  EmployeeAnalyticsDetail _analyticsSlipDetail(Map<String, Object?> row) {
    final name = row['name'] as String? ?? '';
    final job = row['job'] as String?;
    final id = row['id'] as String;
    if (row['type'] == 'recognized') {
      return (
        date: access.clock
            .dateAt(row['recognized_at'] as int, row['zone'] as String)
            .iso,
        name: name,
        employee: row['employee_id'] as String,
        job: job,
        type: 'employeeAnalyticsLabor',
        note: null,
        amounts: [
          (
            label: 'employeeAnalyticsLabor',
            amount: BigInt.from(row['minor'] as int),
          ),
        ],
        statuses: const [],
        slip: id,
        advance: null,
        journal: 'payroll:${row['journal_id']}',
      );
    }
    final paid = row['paid'] as int, net = row['net'] as int;
    final status = paid > net
        ? 'overpaid'
        : paid == net
        ? 'paid'
        : paid > 0
        ? 'partial'
        : 'unpaid';
    final snapshot =
        jsonDecode(row['snapshot'] as String) as Map<String, Object?>;
    return (
      date: row['period'] as String,
      name: name,
      employee: row['employee_id'] as String,
      job: job,
      type: 'employeeAnalyticsPayrollReport',
      note: null,
      amounts: [
        (label: 'payrollGross', amount: BigInt.from(row['gross'] as int)),
        (
          label: 'payrollDeductions',
          amount: BigInt.from(row['deductions'] as int),
        ),
        (label: 'payrollNet', amount: BigInt.from(net)),
        (label: 'employeeAnalyticsPaidAsOf', amount: BigInt.from(paid)),
        for (final item in snapshot['lines'] as List)
          if (!(item['source'] as String).startsWith('advance:'))
            (
              label: item['label'] as String,
              amount: BigInt.from(item['amount'] as int),
            ),
      ],
      statuses: ['payrollState_$status'],
      slip: id,
      advance: null,
      journal: null,
    );
  }

  Future<List<EmployeeAnalyticsDetail>> _analyticsReconciliationOn(
    DatabaseExecutor db,
    EmployeeAnalyticsQuery query,
    int start,
    int end,
    String zone,
  ) async {
    final filter = _analyticsFilter(query.employee, query.job, query.source);
    final noteRows = await db.rawQuery(
      '''
      WITH span(first_day,last_day,start_at,end_at) AS (VALUES (?,?,CAST(? AS INTEGER),CAST(? AS INTEGER)))
      SELECT e.kind AS type,e.day,e.id AS event,s.id AS slip,e.advance_id AS advance,
        json_extract(s.snapshot,'\$.name') AS name,json_extract(s.snapshot,'\$.job') AS job,
        e.amount,e.reference AS note,NULL AS at,NULL AS zone,NULL AS journal
      FROM payroll_events e JOIN payroll_slips s ON s.id=e.slip_id AND s.revision=e.slip_revision
      JOIN payroll_periods p ON p.id=s.period_id CROSS JOIN span
      WHERE e.day BETWEEN span.first_day AND span.last_day AND e.recorded_at<span.end_at $filter
      UNION ALL SELECT 'allocationCorrection',k.day,k.audit_id,s.id,e.advance_id,json_extract(s.snapshot,'\$.name'),
        json_extract(s.snapshot,'\$.job'),k.amount-k.previous_amount,NULL,NULL,NULL,NULL
      FROM payroll_allocation_corrections k JOIN payroll_events e ON e.id=k.allocation_id
      JOIN payroll_slips s ON s.id=k.slip_id AND s.revision=k.slip_revision JOIN payroll_periods p ON p.id=s.period_id
      CROSS JOIN span WHERE k.day BETWEEN span.first_day AND span.last_day AND s.recorded_at<span.end_at $filter
      ${query.job != null || query.source != null ? '' : '''UNION ALL
      SELECT 'advance',a.day,a.id,NULL,a.id,e.name,NULL,a.amount,a.reference,NULL,NULL,NULL
      FROM payroll_advances a JOIN employees e ON e.id=a.employee_id CROSS JOIN span
      WHERE a.day BETWEEN span.first_day AND span.last_day AND a.recorded_at<span.end_at
        ${query.employee == null ? '' : 'AND a.employee_id=?'}'''}
      UNION ALL SELECT 'expenseLink',NULL,r.id,s.id,NULL,json_extract(s.snapshot,'\$.name'),
        json_extract(s.snapshot,'\$.job'),r.matched_minor,r.reason,r.recorded_at,?, 'manual:'||r.manual_id
      FROM finance_payroll_legacy_reviews r JOIN payroll_slips s ON s.id=r.slip_id AND s.revision=r.slip_revision
      JOIN payroll_periods p ON p.id=s.period_id CROSS JOIN span
      WHERE r.recorded_at>=span.start_at AND r.recorded_at<span.end_at $filter
      UNION ALL SELECT 'expenseRelease',NULL,x.id,s.id,NULL,json_extract(s.snapshot,'\$.name'),
        json_extract(s.snapshot,'\$.job'),r.matched_minor,x.reason,x.recorded_at,?, 'manual:'||r.manual_id
      FROM finance_payroll_legacy_review_reversals x JOIN finance_payroll_legacy_reviews r ON r.id=x.review_id
      JOIN payroll_slips s ON s.id=r.slip_id AND s.revision=r.slip_revision JOIN payroll_periods p ON p.id=s.period_id
      CROSS JOIN span WHERE x.recorded_at>=span.start_at AND x.recorded_at<span.end_at $filter
      ORDER BY day,at,type,event LIMIT 801''',
      [
        query.first.iso,
        query.last.iso,
        start,
        end,
        ?query.employee,
        ?query.job,
        ?query.source?.name,
        ?query.employee,
        ?query.job,
        ?query.source?.name,
        if (query.job == null && query.source == null) ?query.employee,
        zone,
        ?query.employee,
        ?query.job,
        ?query.source?.name,
        zone,
        ?query.employee,
        ?query.job,
        ?query.source?.name,
      ],
    );
    if (noteRows.length > 800) throw const AppError('m59FileLimit');
    return [
      for (final row in noteRows)
        (
          date:
              row['day'] as String? ??
              access.clock.dateAt(row['at'] as int, row['zone'] as String).iso,
          name: row['name'] as String? ?? '',
          employee: null,
          job: row['job'] as String?,
          type: _analyticsMovementLabel(row['type'] as String),
          note: row['note'] as String?,
          amounts: [
            (label: 'payrollAmount', amount: BigInt.from(row['amount'] as int)),
          ],
          statuses: const [],
          slip: row['slip'] as String?,
          advance: row['advance'] as String?,
          journal: row['journal'] as String?,
        ),
    ];
  }

  String _analyticsMovementLabel(String type) => switch (type) {
    'advance' => 'employeeAnalyticsAdvanceDisbursed',
    'allocation' => 'payrollAllocated',
    'allocationReversal' => 'employeeAnalyticsAllocationReversal',
    'allocationCorrection' => 'employeeAnalyticsAllocationCorrection',
    'payment' => 'payrollEvent_payment',
    'paymentReversal' => 'payrollEvent_paymentReversal',
    'expenseLink' => 'payrollFinanceLinkActive',
    'expenseRelease' => 'payrollFinanceLinkReleased',
    _ => throw const AppError('payrollInvalid'),
  };
}
