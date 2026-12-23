part of 'finance_service.dart';

/// A bounded calendar joins directly into the same posting ranges as the
/// reports. There are no full-report reads inside the bucket loop.
Future<List<AnalyticsTrendPoint>> _analyticsTrend(
  DatabaseExecutor db,
  StoreClock clock,
  BusinessReportSnapshot snapshot,
  List<BusinessPeriod> intervals, {
  required bool cash,
}) async {
  if (intervals.isEmpty) return const [];
  final ranges = <ReportProfitRange>[
    for (final interval in intervals)
      (
        first: interval.first,
        last: interval.last,
        start: clock.dayStart(interval.first, snapshot.zone),
        end: clock.dayStart(interval.last, snapshot.zone, nextDay: true),
      ),
  ];
  final amounts = await businessSalesBucketsOn(
    db,
    ReportFilter(start: ranges.first.start, end: ranges.last.end),
    snapshot.currency,
    postedFinance: true,
    buckets: ranges,
  );
  final cashAmounts = cash
      ? await _analyticsCash(db, [
          for (final range in ranges)
            (start: range.start.milliseconds, end: range.end.milliseconds),
        ])
      : null;
  final cutoff = snapshot.cutover!;
  final results = <AnalyticsTrendPoint>[];
  for (var index = 0; index < ranges.length; index++) {
    final sales = amounts[index];
    final range = ranges[index];
    final active = range.end.milliseconds > cutoff;
    final gap = range.start.milliseconds < cutoff;
    final cost = sales.cost;
    final gross = cost == null
        ? null
        : (sales.unknownLines > 0 ? sales.knownSales : sales.net) * _unit -
              cost;
    BusinessMetricRow row(
      BusinessMetric metric,
      BigInt? amount, {
      bool partial = false,
    }) => (
      metric: metric,
      micros: active ? amount : null,
      count: sales.count,
      state: !active || amount == null
          ? BusinessValueState.unknown
          : gap || partial
          ? BusinessValueState.partial
          : sales.count == 0
          ? BusinessValueState.empty
          : BusinessValueState.recorded,
    );
    final movement = active ? (cashAmounts?[index]) : null;
    results.add((
      period: intervals[index],
      sales: row(BusinessMetric.sales, sales.net * _unit),
      gross: row(BusinessMetric.gross, gross, partial: sales.unknownLines > 0),
      cashIn: movement?.$1,
      cashOut: movement?.$2,
      cashNet: movement == null ? null : movement.$1 - movement.$2,
      coverageTenths: ReportCostCoverage.activityTenths(
        sales.knownActivity,
        sales.activity,
      ),
    ));
  }
  return List.unmodifiable(results);
}

Future<List<(BigInt, BigInt)>> _analyticsCash(
  DatabaseExecutor db,
  List<({int start, int end})> ranges,
) async {
  final values = List.filled(ranges.length, '(?,?,?)').join(',');
  final records = await db.rawQuery(
    '''WITH spans(bucket,first_at,end_at) AS (VALUES $values),
      signed AS (
        SELECT b.bucket,$_cashRole AS role,l.minor,l.residual
        FROM spans b CROSS JOIN finance_journal_entries e
        $_journalJoins
        WHERE e.source_at>=b.first_at AND e.source_at<b.end_at AND e.kind<>'opening' AND ($_actualFund)
      ), amounts AS (
        SELECT bucket,minor<0 OR minor=0 AND residual<0 AS outgoing,minor,residual
        FROM signed WHERE role<>'transfer'
      ) SELECT bucket,outgoing,$_splitSum FROM amounts GROUP BY bucket,outgoing''',
    [
      for (var i = 0; i < ranges.length; i++) ...[
        i,
        ranges[i].start,
        ranges[i].end,
      ],
    ],
  );
  final flows = List.filled(ranges.length, (BigInt.zero, BigInt.zero));
  for (final record in records) {
    final index = record['bucket'] as int;
    final (incoming, outgoing) = flows[index];
    final amount = _reportSum(record);
    flows[index] = record['outgoing'] == 1
        ? (incoming, -amount)
        : (amount, outgoing);
  }
  return flows;
}

/// Receivable entries identify the signed source, but there is no due date
/// on an individual supported residual. No allocation policy is inferred.
Future<Map<String, BigInt?>> _analyticsPositionActivity(
  DatabaseExecutor db,
  int start,
  int end,
) async {
  final rows = await db.rawQuery(
    '''WITH amounts AS (
      SELECT CASE
        WHEN l.account_key='receivable' AND e.kind='sale' THEN 'creditSales'
        WHEN l.account_key='receivable' AND e.kind IN('collection','paymentReversal') THEN 'collections'
        WHEN l.account_key='receivable' THEN 'receivableAdjustments'
        WHEN l.account_key='supplierPayable' AND e.kind IN('supplierPayment','supplierPaymentReversal') THEN 'supplierPaid'
        ELSE NULL END AS metric,l.minor,l.residual
      FROM finance_journal_entries e JOIN finance_journal_lines l ON l.entry_id=e.id
      WHERE e.source_at>=? AND e.source_at<? AND l.account_key IN('receivable','supplierPayable')
    ) SELECT metric,$_splitSum FROM amounts WHERE metric IS NOT NULL GROUP BY metric''',
    [start, end],
  );
  return {
    for (final metric in const [
      'creditSales',
      'collections',
      'receivableAdjustments',
      'supplierPaid',
    ])
      metric: BigInt.zero,
    for (final row in rows)
      row['metric'] as String:
          _reportSum(row) *
          BigInt.from(row['metric'] == 'collections' ? -1 : 1),
  };
}

/// An invoice's later void, due-date change, payment or credit reversal has
/// no effect on the earlier cutoff. Residuals group by real due date only.
Future<Map<AnalyticsAging, BigInt>> _supplierAnalyticsAging(
  DatabaseExecutor db,
  BusinessReportSnapshot snapshot,
) async {
  final rows = await db.rawQuery(
    '''WITH bounds(end_at,last_day,code,scale) AS (VALUES(?,?,?,?)), open_bills AS (
      SELECT COALESCE((SELECT d.due_date FROM supplier_due_amendments d
        WHERE d.invoice_id=i.id AND d.created_at<b.end_at ORDER BY d.invoice_revision DESC LIMIT 1),i.due_date) AS due,
        i.total_minor - COALESCE((SELECT SUM(p.amount_minor) FROM supplier_payments p
          WHERE p.invoice_id=i.id AND p.created_at<b.end_at AND p.paid_date<=b.last_day
          AND NOT EXISTS(SELECT 1 FROM supplier_payment_reversals r WHERE r.payment_id=p.id AND r.created_at<b.end_at)),0)
        - COALESCE((SELECT SUM(a.amount_minor) FROM supplier_credit_allocations a
          WHERE a.invoice_id=i.id AND a.created_at<b.end_at AND a.event_date<=b.last_day
          AND NOT EXISTS(SELECT 1 FROM supplier_credit_allocation_reversals r
            WHERE r.allocation_id=a.id AND r.created_at<b.end_at AND r.event_date<=b.last_day)
          AND NOT EXISTS(SELECT 1 FROM supplier_credit_reversals r
            WHERE r.credit_id=a.credit_id AND r.created_at<b.end_at AND r.event_date<=b.last_day)),0) AS minor
      FROM bounds b CROSS JOIN supplier_invoices i
      WHERE i.terms='credit' AND i.invoice_date<=b.last_day AND i.created_at<b.end_at
        AND i.currency_code=b.code AND i.currency_scale=b.scale
        AND NOT EXISTS(SELECT 1 FROM supplier_invoice_voids v WHERE v.invoice_id=i.id AND v.created_at<b.end_at)
    ), categorized AS (
      SELECT CASE WHEN due IS NULL THEN 'missing'
        WHEN julianday(last_day)-julianday(due)<-7 THEN 'future'
        WHEN due>last_day THEN 'dueWithinWeek' WHEN due=last_day THEN 'dueToday'
        WHEN julianday(last_day)-julianday(due)<=7 THEN 'lateWeek'
        WHEN julianday(last_day)-julianday(due)<=30 THEN 'lateMonth' ELSE 'lateOlder' END AS age,
        minor,0 AS residual FROM open_bills CROSS JOIN bounds WHERE minor>0
    ) SELECT age,$_splitSum FROM categorized GROUP BY age''',
    [
      snapshot.end,
      snapshot.period.last.iso,
      snapshot.currency.code,
      snapshot.currency.scale,
    ],
  );
  return Map.unmodifiable({
    for (final row in rows)
      AnalyticsAging.values.byName(row['age'] as String): _reportSum(row),
  });
}

/// Gross checkout totals and the original posted debt share one immutable
/// document. A void in the cohort removes both original amounts. Returns do
/// not persist a refund allocation to the original tender mix after collection.
Future<AnalyticsCreditShare> _analyticsCreditShare(
  DatabaseExecutor db,
  BusinessReportSnapshot snapshot,
) async {
  AnalyticsCreditShare unavailable(AnalyticsCreditState state) =>
      (credit: null, gross: null, state: state);
  if (snapshot.crossesCutover) return unavailable(AnalyticsCreditState.cutover);
  final row = (await db.rawQuery(
    '''WITH bounds(start_at,end_at,code,scale) AS (VALUES(?,?,?,?)),
    events AS (
      SELECT e.kind,s.total_rupiah AS gross,coalesce(l.minor,0) AS credit,
        e.currency_code=b.code AND e.currency_scale=b.scale AND s.currency_code=b.code
          AND s.currency_scale=b.scale AND coalesce(l.minor,0)=s.total_rupiah-coalesce(p.amount_rupiah,0)
          AND (p.id IS NULL OR p.currency_code=b.code AND p.currency_scale=b.scale)
          AND (x.payment_id IS NULL OR p.id IS NOT NULL)
          AND (t.sale_transaction_id IS NULL OR t.debt_minor=coalesce(l.minor,0))
          AND coalesce(l.residual,0)=0 AND coalesce(l.minor,0) BETWEEN 0 AND s.total_rupiah
          AND o.source_at>=b.start_at AS supported
      FROM bounds b CROSS JOIN finance_entries e
      LEFT JOIN finance_entries o ON o.id=CASE e.kind WHEN 'sale' THEN e.id ELSE 'sale:'||e.related_id END
      LEFT JOIN sale_transactions s ON s.id=o.source_id
      LEFT JOIN checkout_payment_links x ON x.sale_transaction_id=s.id
      LEFT JOIN payments p ON p.id=x.payment_id
      LEFT JOIN checkout_tenders t ON t.sale_transaction_id=s.id
      LEFT JOIN finance_lines l ON l.entry_id=o.id AND l.leg='debt' AND l.account_key='receivable'
      WHERE e.source_at>=b.start_at AND e.source_at<b.end_at AND e.kind IN('sale','saleReversal','saleReturn')
    ), signed AS (
      SELECT *,CASE kind WHEN 'sale' THEN 1 ELSE -1 END AS sign FROM events
    ) SELECT max(kind='saleReturn') AS has_return, max(coalesce(supported,0)=0) AS unsupported,
      coalesce(sum(sign*(gross/1000000)),0) AS gross_high,coalesce(sum(sign*(gross%1000000)),0) AS gross_low,
      coalesce(sum(sign*(credit/1000000)),0) AS credit_high,coalesce(sum(sign*(credit%1000000)),0) AS credit_low
    FROM signed''',
    [
      snapshot.start,
      snapshot.end,
      snapshot.currency.code,
      snapshot.currency.scale,
    ],
  )).single;
  if (row['has_return'] == 1) return unavailable(AnalyticsCreditState.returns);
  if (row['unsupported'] == 1) {
    return unavailable(AnalyticsCreditState.unsupported);
  }
  final credit = _analyticsMinor(row, 'credit') * _unit;
  final gross = _analyticsMinor(row, 'gross') * _unit;
  return (
    credit: credit,
    gross: gross,
    state: analyticsShare(credit, gross) == null
        ? AnalyticsCreditState.basis
        : AnalyticsCreditState.supported,
  );
}

BigInt _analyticsMinor(Map<String, Object?> row, String part) =>
    BigInt.from(row['${part}_high'] as int? ?? 0) * _unit +
    BigInt.from(row['${part}_low'] as int? ?? 0);

/// Payout fields preserve explicit zero independently of tender estimates
/// and refund fee observations. Reversals carry the original fee fields and
/// signed basis once visible at the cutoff. Refund fee revisions stay outside
/// this direct payout cohort because their denominator is a different event.
Future<List<AnalyticsProvider>> _analyticsProviders(
  DatabaseExecutor db,
  BusinessReportSnapshot snapshot,
) async {
  final rows = await db.rawQuery(
    '''WITH selected AS (
      SELECT s.*,s.reverses IS NULL AS outbound,coalesce(s.reverses,s.id) AS original,
        coalesce(s.mdr,0)+coalesce(s.other_fee,0) AS fee
      FROM finance_settlements s WHERE s.source_at>=? AND s.source_at<?
    ), allocations AS (
      SELECT s.id,sum(a.amount) AS allocated
      FROM selected s JOIN finance_settlement_allocations a ON a.payout_id=s.original
      GROUP BY s.id
    ), linked AS (
      SELECT s.provider_id,s.net,s.fee,a.allocated,s.recorded_at<? AS visible,
        (o.mdr IS NOT NULL OR o.other_fee IS NOT NULL) AND g.claimed<=g.supported AND
        a.allocated=s.net+s.fee+s.prior_refund+s.prior_fee AS confirmed,
        CASE WHEN s.outbound THEN 1 ELSE -1 END AS sign
      FROM selected s LEFT JOIN allocations a ON a.id=s.id
      JOIN finance_settlements o ON o.id=s.original
      LEFT JOIN finance_settlement_gross_check g ON g.id=s.original
    ), payout AS (
      SELECT provider_id,SUM(sign*(net/1000000)) AS net_high,SUM(sign*(net%1000000)) AS net_low,
        SUM(sign*(fee/1000000)) AS fee_high,SUM(sign*(fee%1000000)) AS fee_low,
        SUM(CASE WHEN visible AND confirmed THEN sign*(allocated/1000000) ELSE 0 END) AS base_high,
        SUM(CASE WHEN visible AND confirmed THEN sign*(allocated%1000000) ELSE 0 END) AS base_low,
        SUM(CASE WHEN visible AND confirmed THEN sign*(fee/1000000) ELSE 0 END) AS linked_high,
        SUM(CASE WHEN visible AND confirmed THEN sign*(fee%1000000) ELSE 0 END) AS linked_low,
        SUM(CASE WHEN visible AND NOT coalesce(confirmed,0) THEN sign ELSE 0 END) AS excluded
      FROM linked GROUP BY provider_id
    ), delay AS (
      SELECT s.provider_id,SUM(a.amount/1000000) AS weight_high,SUM(a.amount%1000000) AS weight_low,
        SUM((a.amount/1000000)*((s.source_at-r.source_at)/60000)) AS minutes_high,
        SUM((a.amount%1000000)*((s.source_at-r.source_at)/60000)) AS minutes_low
      FROM selected s JOIN finance_settlement_allocations a ON a.payout_id=s.id
      JOIN finance_pending_receipts r ON r.entry_id=a.entry_id AND r.leg=a.leg AND r.payment_id IS NOT NULL
      JOIN finance_settlement_gross_check g ON g.id=s.id AND g.claimed<=g.supported
      WHERE s.outbound AND s.source_at>=r.source_at AND NOT EXISTS(
        SELECT 1 FROM finance_settlements v WHERE v.reverses=s.id AND v.source_at<?)
      GROUP BY s.provider_id
    ) SELECT a.id,a.name,p.*,d.* FROM finance_providers f JOIN finance_accounts a ON a.id=f.account_id
      LEFT JOIN payout p ON p.provider_id=a.id LEFT JOIN delay d ON d.provider_id=a.id
      WHERE a.created_at<? ORDER BY a.normalized_name,a.id''',
    [snapshot.start, snapshot.end, snapshot.end, snapshot.end, snapshot.end],
  );
  final balances = {
    for (final balance in snapshot.balances) balance.key: balance,
  };
  return List.unmodifiable(
    rows.map((row) {
      final key = row['id'] as String;
      final balance = balances[key];
      final weight = _analyticsMinor(row, 'weight');
      final pending = balance?.closing ?? BigInt.zero;
      final delay = weight == BigInt.zero
          ? null
          : _analyticsMinor(row, 'minutes') *
                BigInt.from(10) ~/
                (weight * BigInt.from(1440));
      return (
        key: key,
        name: row['name'] as String,
        pending: pending,
        pendingKnown: balance?.closingKnown ?? false,
        received: _analyticsMinor(row, 'net') * _unit,
        fees: _analyticsMinor(row, 'fee') * _unit,
        supportedFeeBasis: _analyticsMinor(row, 'base') * _unit,
        supportedFees: _analyticsMinor(row, 'linked') * _unit,
        excludedPayouts: row['excluded'] as int? ?? 0,
        delayTenthsDays: delay,
        expectedDateUnknown: pending.isNegative ? BigInt.zero : pending,
      );
    }),
  );
}
