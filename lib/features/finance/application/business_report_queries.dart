part of 'finance_service.dart';

const _fundKinds = "'drawer','reserve','bank','wallet'";
const _actualFund = 'a.kind IN($_fundKinds)';
const _cashRole =
    '''CASE
  WHEN NOT ($_actualFund) OR a.kind IS NULL THEN NULL
  WHEN e.kind IN('sale','collection','paymentReversal','refund','supplierPayment',
    'supplierPaymentReversal','supplierRefund','supplierRefundReversal',
    'income','expense','settlement','settlementReversal','taxSettlement','taxSettlementReversal',
    'receiptFunding','receiptFundingReversal')
    OR e.kind='cashCorrection' AND origin.kind IN('sale','collection',
      'paymentReversal','refund','supplierPayment','supplierPaymentReversal',
      'supplierRefund','supplierRefundReversal') THEN 'operating'
  WHEN e.kind='asset' THEN 'investing'
  WHEN e.kind IN('loan','principal','capital','withdrawal',
    'investorCapital','investorCapitalReturn','investorPayment') THEN 'financing'
  WHEN e.kind='transfer' AND src.kind IN($_fundKinds)
    AND dst.kind IN($_fundKinds) THEN 'transfer'
  WHEN e.kind='transfer' THEN 'boundaryTransfer'
  ELSE 'adjustment' END''';

const _journalJoins = '''JOIN finance_journal_lines l ON l.entry_id=e.id
  LEFT JOIN finance_accounts a ON a.id=l.account_id
  LEFT JOIN finance_entries origin ON e.kind='cashCorrection' AND origin.id=e.related_id
  LEFT JOIN finance_manual_transactions m ON e.id='manual:'||e.source_id AND m.id=e.source_id
  LEFT JOIN finance_accounts src ON src.id=m.account_id
  LEFT JOIN finance_accounts dst ON e.kind='transfer' AND dst.id=m.destination_id
  LEFT JOIN finance_settlements ps ON e.kind IN('settlement','settlementReversal')
    AND e.id='settlement:'||ps.id AND ps.id=e.source_id
  LEFT JOIN finance_accounts paid ON paid.id=ps.destination_id''';
const _journalFrom = 'FROM finance_journal_entries e $_journalJoins';

const _activityAccount =
    'COALESCE(l.account_id,m.account_id,ps.destination_id)';

const _category =
    'CASE WHEN md.id IS NULL THEN m.category_id ELSE md.category_id END';
const _categoryName =
    'CASE WHEN md.id IS NULL THEN m.category_name ELSE md.category_name END';
const _categorySeed =
    'CASE WHEN md.id IS NULL THEN m.category_seed ELSE md.category_seed END';
const _manualStatus = '''CASE WHEN m.reverses IS NOT NULL THEN 'reversal'
  WHEN replacement.id IS NOT NULL OR md.id IS NOT NULL THEN 'corrected'
  WHEN reversed.id IS NOT NULL THEN 'reversed'
  ELSE 'active' END''';

String _manualHistory(int end) =>
    '''LEFT JOIN finance_manual_metadata md
    ON md.transaction_id=m.id AND md.revision=(SELECT MAX(h.revision)
      FROM finance_manual_metadata h WHERE h.transaction_id=m.id AND h.recorded_at<$end)
  LEFT JOIN finance_manual_transactions reversed ON reversed.reverses=m.id AND reversed.effective_at<$end
  LEFT JOIN finance_manual_transactions replacement ON replacement.replaces=m.id AND replacement.effective_at<$end''';

final _splitSum =
    '${exactSqlSum('minor', 'minor')},${exactSqlSum('residual', 'residual')}';

BigInt _reportSum(Map<String, Object?> row, {String prefix = ''}) =>
    readExactSqlSum(row, '${prefix}minor') * _unit +
    readExactSqlSum(row, '${prefix}residual');

/// An unknown instrument fee stays unresolved until a confirmed allocation
/// covers its principal, or the related refund fee has an observed value.
Future<int> _unknownReportFees(DatabaseExecutor db, int start, int end) async =>
    (await db.rawQuery(
          '''SELECT count(*) AS n FROM finance_entries e
      WHERE e.source_at>=CAST(?1 AS INTEGER) AND e.source_at<CAST(?2 AS INTEGER) AND e.coverage&$financeUnknownFee<>0
      AND (e.kind IN('sale','collection') AND EXISTS(
        SELECT 1 FROM payment_events p
        WHERE p.payment_id=CASE WHEN e.kind='sale' THEN e.related_id ELSE e.source_id END
          AND p.fee_status='unknown' AND p.amount_minor>coalesce((
            SELECT sum(a.amount) FROM finance_settlement_allocations a
            JOIN finance_settlements s ON s.id=a.payout_id
            WHERE a.entry_id=e.id AND a.leg='instrument:'||p.ordinal AND s.reverses IS NULL
              AND s.mdr IS NOT NULL AND s.net+coalesce(s.mdr,0)+coalesce(s.other_fee,0)+s.prior_refund+s.prior_fee=s.declared
              AND s.source_at<CAST(?2 AS INTEGER) AND s.recorded_at<CAST(?2 AS INTEGER)
              AND NOT EXISTS(SELECT 1 FROM finance_settlements x WHERE x.reverses=s.id
                AND x.source_at<CAST(?2 AS INTEGER) AND x.recorded_at<CAST(?2 AS INTEGER))),0))
      OR e.kind='refund' AND (SELECT o.amount_minor FROM refund_fee_observations o
        JOIN audit_log a ON a.id=o.audit_id WHERE o.refund_id=e.source_id AND a.created_at<CAST(?2 AS INTEGER)
        ORDER BY o.revision DESC LIMIT 1) IS NULL)''',
          [start, end],
        )).single['n']
        as int;

/// Waste is explicit disposal in the immutable operation kind. Counted losses
/// use confirmed cause allocations. Sales quarantine and supplier returns
/// have different source kinds and retain their own posting semantics.
Future<({BigInt known, int classified, int unknown, int unclassified})>
_stockLossOn(DatabaseExecutor db, int start, int end) async {
  final row = (await db.rawQuery(
    '''
    WITH history AS MATERIALIZED (
      SELECT h.* FROM finance_entries e JOIN stock_history h ON e.source_id=h.id
      WHERE e.kind='stock' AND e.source_at>=? AND e.source_at<?
        AND h.kind IN('waste','adjustment')
    ), losses AS (
      SELECT CASE WHEN cost_complete=1 THEN -value_delta_micros END AS loss
      FROM history h WHERE kind='waste' AND quantity_delta<0 AND NOT EXISTS(
        SELECT 1 FROM finance_stock_causes_effective c WHERE c.operation_id=h.inventory_operation_id)
      UNION ALL
      SELECT c.value_micros FROM finance_stock_causes_effective c
      WHERE c.cause NOT IN('found','unclassified') AND EXISTS(
        SELECT 1 FROM history h WHERE h.inventory_operation_id=c.operation_id)
    ) SELECT ${exactSqlSum('known', 'loss')}, count(loss) AS known_count,
      count(*) AS classified, count(*)-count(loss) AS unknown,
      (SELECT count(DISTINCT h.inventory_operation_id) FROM history h
        WHERE h.quantity_delta<>0 AND (h.kind='adjustment' AND NOT EXISTS(
          SELECT 1 FROM finance_stock_causes_effective c WHERE c.operation_id=h.inventory_operation_id)
          OR EXISTS(SELECT 1 FROM finance_stock_causes_effective c
            WHERE c.operation_id=h.inventory_operation_id AND c.cause='unclassified'))) AS unclassified
      FROM losses
    ''',
    [start, end],
  )).single;
  return (
    known: readExactSqlSum(row, 'known'),
    classified: row['known_count'] as int,
    unknown: row['unknown'] as int,
    unclassified: row['unclassified'] as int,
  );
}

/// A posted supplier invoice establishes the document's creditor. Direct
/// funding consumes only recognized inventory value, leaving any remainder
/// and unknown cost discoverable independently of actual fund movements.
Future<List<Map<String, Object?>>> _receiptCoverageOn(
  DatabaseExecutor db,
  int start,
  int end, {
  (int, String)? after,
  bool page = false,
}) => db.rawQuery(
  '''
    WITH receipts AS (
      SELECT r.id,r.created_at AS at,MAX(h.cost_complete=0) AS unknown,
        ${exactSqlSum('value', 'h.value_delta_micros')}
      FROM finance_entries e JOIN stock_history h ON h.id=e.source_id
      JOIN inventory_operations o ON o.id=h.inventory_operation_id AND o.kind='receipt'
      JOIN stock_receipts r ON r.id=h.stock_receipt_id
      WHERE e.kind='stock' AND e.source_at>=CAST(?1 AS INTEGER) AND e.source_at<CAST(?2 AS INTEGER)
        ${after == null ? '' : 'AND (r.created_at,r.id COLLATE BINARY)<(CAST(?3 AS INTEGER),?4)'}
        AND NOT EXISTS(SELECT 1 FROM inventory_operations x
          WHERE x.reverses_operation_id=o.id AND x.created_at<CAST(?2 AS INTEGER))
        AND NOT EXISTS(SELECT 1 FROM supplier_invoices i JOIN finance_entries j ON j.id='supplierInvoice:'||i.id
          WHERE i.receipt_id=r.id AND j.source_at<CAST(?2 AS INTEGER) AND NOT EXISTS(
            SELECT 1 FROM finance_entries v WHERE v.kind='supplierVoid'
              AND v.related_id=i.id AND v.source_at<CAST(?2 AS INTEGER)))
      GROUP BY r.id
    ) SELECT r.*,${exactSqlSum('funded', 'CASE WHEN f.reverses IS NULL THEN f.amount ELSE -f.amount END')}
      FROM receipts r LEFT JOIN finance_receipt_funding f ON f.receipt_id=r.id
        AND f.recorded_at<CAST(?2 AS INTEGER) GROUP BY r.id
        ${page ? 'ORDER BY r.at DESC,r.id COLLATE BINARY DESC LIMIT 80' : ''}
    ''',
  [
    start,
    end,
    if (after != null) ...[after.$1, after.$2],
  ],
);

BigInt? _receiptFundingGap(Map<String, Object?> row) => row['unknown'] != 0
    ? null
    : readExactSqlSum(row, 'value') - readExactSqlSum(row, 'funded') * _unit;

Future<int> _unresolvedReceiptsOn(
  DatabaseExecutor db,
  int start,
  int end,
) async => (await _receiptCoverageOn(
  db,
  start,
  end,
)).where((row) => _receiptFundingGap(row) != BigInt.zero).length;

Future<List<Map<String, Object?>>> _receiptFundingDetailsOn(
  DatabaseExecutor db,
  int start,
  int end,
  int limit,
  BusinessDetailCursor? after,
) async {
  final results = <Map<String, Object?>>[];
  var cursor = after == null ? null : (after.at, after.id);
  while (results.length < limit) {
    final page = await _receiptCoverageOn(
      db,
      start,
      end,
      after: cursor,
      page: true,
    );
    for (final row in page) {
      final gap = _receiptFundingGap(row);
      if (gap == BigInt.zero) continue;
      results.add({
        ...row,
        'source': row['id'],
        'kind': 'receiptFunding',
        'leg': 'unresolved',
        'status': 'active',
        'micros': gap,
      });
      if (results.length == limit) break;
    }
    if (page.length < 80) break;
    cursor = (page.last['at'] as int, page.last['id'] as String);
  }
  return results;
}

String? _metricKey(BusinessMetric metric) => switch (metric) {
  BusinessMetric.administration => 'admin',
  BusinessMetric.income => 'otherIncome',
  BusinessMetric.expense => 'operatingExpense',
  BusinessMetric.fee => 'providerCost',
  BusinessMetric.loan => 'loanPrincipal',
  BusinessMetric.receivable ||
  BusinessMetric.supplierPayable ||
  BusinessMetric.supplierCredit ||
  BusinessMetric.refundPayable ||
  BusinessMetric.investorDistributionPayable ||
  BusinessMetric.providerClearing ||
  BusinessMetric.businessAsset ||
  BusinessMetric.tax ||
  BusinessMetric.inventory ||
  BusinessMetric.unassigned => metric.name,
  _ => null,
};

bool _creditNormal(BusinessMetric metric) => const {
  BusinessMetric.administration,
  BusinessMetric.income,
  BusinessMetric.supplierPayable,
  BusinessMetric.refundPayable,
  BusinessMetric.investorDistributionPayable,
  BusinessMetric.providerClearing,
  BusinessMetric.loan,
  BusinessMetric.tax,
}.contains(metric);

const _cashMetrics = [
  BusinessMetric.operating,
  BusinessMetric.investing,
  BusinessMetric.financing,
  BusinessMetric.transfer,
  BusinessMetric.boundaryTransfer,
  BusinessMetric.adjustment,
];

// Cash-correction lines reclassify the original unassigned leg, while a
// withheld unknown-instrument refund can later be assigned to its provider.
const _unassigned = '''l.account_key='unassigned' AND e.kind<>'cashCorrection'
  AND NOT EXISTS(SELECT 1 FROM finance_cash_corrections c
    WHERE c.origin_id=l.entry_id AND c.origin_leg=l.leg)''';

const _status = '''CASE WHEN m.id IS NOT NULL THEN $_manualStatus
  WHEN e.kind IN('saleReversal','paymentReversal','settlementReversal','taxSettlementReversal','receiptFundingReversal',
    'supplierPaymentReversal','supplierVoid','supplierCreditReversal',
    'supplierAllocationReversal','supplierRefundReversal') THEN 'reversal'
  ELSE 'active' END''';

List<Object> _filterArgs(BusinessFilter filter) => [
  ?filter.account,
  ?filter.category,
  ?filter.kind,
  ?filter.status,
];

String _filterSql(BusinessFilter filter) =>
    '''
  ${filter.account == null ? '' : 'AND ($_activityAccount)=?'}
  ${filter.category == null ? '' : 'AND ($_category)=?'}
  ${filter.kind == null ? '' : 'AND e.kind=?'}
  ${filter.status == null ? '' : 'AND ($_status)=?'}''';

Future<List<BusinessGroup>> _incomeGroups(
  DatabaseExecutor db,
  int from,
  int end,
  BusinessFilter filter,
) async {
  final rows = await db.rawQuery(
    '''WITH facts AS (
      SELECT l.account_key,$_activityAccount AS account_id,$_category AS category,
        $_categoryName AS name,$_categorySeed AS seed,l.minor,l.residual
      $_journalFrom ${_manualHistory(end)}
      WHERE e.source_at>=? AND e.source_at<?
        AND l.account_key IN('otherIncome','operatingExpense','providerCost','admin')
        ${_filterSql(filter)}
    ) SELECT account_key,account_id,category,name,seed,COUNT(*) AS n,$_splitSum
      FROM facts GROUP BY account_key,account_id,category,name,seed
      ORDER BY account_key,name,category,account_id''',
    [from, end, ..._filterArgs(filter)],
  );
  return [
    for (final row in rows)
      (
        metric: switch (row['account_key']) {
          'otherIncome' => BusinessMetric.income,
          'operatingExpense' => BusinessMetric.expense,
          'admin' => BusinessMetric.administration,
          _ => BusinessMetric.fee,
        },
        category: row['category'] as String?,
        name: row['name'] as String?,
        seed: row['seed'] as String?,
        account: row['account_id'] as String?,
        count: row['n'] as int,
        micros:
            _reportSum(row) *
            BigInt.from(
              const {'otherIncome', 'admin'}.contains(row['account_key'])
                  ? -1
                  : 1,
            ),
      ),
  ];
}

Future<List<Map<String, Object?>>> _reportPositions(
  DatabaseExecutor db,
  int start,
  int end,
) => db.rawQuery(
  '''WITH facts AS (
    SELECT l.account_key,a.kind,e.kind AS origin_kind,e.source_at,
      CASE WHEN l.account_key='unassigned' THEN ($_unassigned) ELSE 1 END AS visible,
      e.coverage,l.minor,l.residual,
      CASE WHEN e.source_at<? THEN 'opening'
        WHEN e.kind='opening' THEN 'openingAdjustment'
        WHEN l.minor<0 OR l.residual<0 THEN 'decrease'
        ELSE 'increase' END AS segment,
      $_cashRole AS role
    $_journalFrom
    WHERE e.source_at<? AND (l.account_id IS NOT NULL OR l.account_key IN(
      'unassigned','receivable','supplierPayable','supplierCredit','refundPayable',
      'loanPrincipal','businessAsset','inventory','providerClearing','tax','$investorPayable'))
  ) SELECT account_key,kind,segment,role,COUNT(*) AS n,
    MAX(coverage&1) AS cost_unknown,MAX(coverage&2) AS tax_unknown,$_splitSum
    FROM facts WHERE visible GROUP BY account_key,kind,segment,role''',
  [start, end],
);

Future<List<Map<String, Object?>>> _reportCashTotals(
  DatabaseExecutor db,
  int start,
  int end,
) => db.rawQuery(
  '''WITH cash AS (
    SELECT $_cashRole AS role,l.minor,l.residual $_journalFrom
    WHERE e.source_at>=? AND e.source_at<? AND e.kind<>'opening' AND ($_actualFund)
  ) SELECT role,COUNT(*) AS n,$_splitSum,
    ${exactSqlSum('inflow_minor', 'CASE WHEN minor>0 THEN minor END')},
    ${exactSqlSum('inflow_residual', 'CASE WHEN residual>0 THEN residual END')}
    FROM cash GROUP BY role''',
  [start, end],
);

const _payoutObservations = '''WITH report_payouts AS (
  SELECT * FROM finance_settlements WHERE source_at<? AND recorded_at<?
), report_reviews AS (
  SELECT r.* FROM finance_settlement_reviews r JOIN report_payouts p ON p.id=r.original_id
  WHERE r.recorded_at<? AND (r.followup_id IS NULL OR EXISTS(
    SELECT 1 FROM report_payouts f WHERE f.id=r.followup_id))
)''';

Future<List<Map<String, Object?>>> _reportObservations(
  DatabaseExecutor db,
  int start,
  int end,
) => db.rawQuery(
  '''$_payoutObservations, differences AS ($financeSettlementReportDifferences),
    facts(metric,minor,residual) AS (
      SELECT 'supportedDifference',open_gap,0 FROM differences WHERE open_gap>0
      UNION ALL SELECT 'unsupportedGross',unsupported_gross,0 FROM differences
        WHERE unsupported_gross>0 AND reversed_by IS NULL
      UNION ALL SELECT 'observed',0,0 FROM finance_reconciliations
        WHERE source_at>=? AND source_at<? AND recorded_at<?
    ) SELECT metric,COUNT(*) AS n,$_splitSum FROM facts GROUP BY metric''',
  [end, end, end, start, end, end],
);

const _salesDetail = {
  BusinessMetric.operationalSales,
  BusinessMetric.sales,
  BusinessMetric.knownSales,
  BusinessMetric.unknownSales,
  BusinessMetric.cost,
  BusinessMetric.writeDown,
};

const _periodDetail = {
  BusinessMetric.administration,
  BusinessMetric.income,
  BusinessMetric.expense,
  BusinessMetric.fee,
  BusinessMetric.payout,
  BusinessMetric.netMovement,
  ..._cashMetrics,
};

extension BusinessReportDetails on FinanceService {
  /// Every page is checked against the original authorized workspace revision.
  /// A concurrent write requires a fresh report rather than mixed revisions.
  Future<({List<BusinessDetail> rows, BusinessDetailCursor? next})>
  businessDetails(
    BusinessReportSnapshot snapshot,
    BusinessMetric metric, {
    BusinessDetailCursor? after,
    String? account,
    BusinessGroup? group,
    bool exporting = false,
  }) => _read((db) async {
    await _requireBusinessSnapshotOn(db, snapshot, exporting: exporting);
    if (!businessDrillMetrics.contains(metric) ||
        !snapshot.rows.any((r) => r.metric == metric) ||
        account != null && !snapshot.accounts.containsKey(account) ||
        group != null &&
            (account != null ||
                group.metric != metric ||
                snapshot.report != BusinessReport.income ||
                !snapshot.groups.contains(group))) {
      throw _invalid;
    }
    final limit = exporting ? 251 : 26;
    final start = snapshot.start, end = snapshot.end;
    List<Map<String, Object?>> data;
    if (_salesDetail.contains(metric)) {
      data = await businessSalesDetailsOn(
        db,
        ReportFilter(
          start: UtcInstant(
            DateTime.fromMillisecondsSinceEpoch(start, isUtc: true),
          ),
          end: UtcInstant(
            DateTime.fromMillisecondsSinceEpoch(end, isUtc: true),
          ),
        ),
        postedFinance: metric != BusinessMetric.operationalSales,
        component: metric.name,
        limit: limit,
        after: after == null ? null : (after.at, after.id),
      );
      data = [
        for (final row in data)
          {
            'at': row['at'],
            'id': row['event_id'],
            'leg': metric.name,
            'source': row['event_id'],
            'related': row['related_id'],
            'kind': switch (row['kind']) {
              0 => 'sale',
              1 => 'saleReversal',
              _ => 'saleReturn',
            },
            'status': row['kind'] == 0 ? 'active' : 'reversal',
            'micros': row['amount'] == null
                ? null
                : metric == BusinessMetric.cost ||
                      metric == BusinessMetric.writeDown
                ? BigInt.from(row['amount'] as int)
                : BigInt.from(row['amount'] as int) * _unit,
          },
      ];
    } else if (metric == BusinessMetric.stockLoss ||
        metric == BusinessMetric.unclassifiedStock) {
      data = await _stockReportDetails(db, metric, start, end, limit, after);
    } else if (metric == BusinessMetric.unresolvedReceiptFunding) {
      data = await _receiptFundingDetailsOn(db, start, end, limit, after);
    } else if (const {
      BusinessMetric.supportedDifference,
      BusinessMetric.unsupportedGross,
      BusinessMetric.observed,
    }.contains(metric)) {
      data = await _observationDetails(db, metric, start, end, limit, after);
    } else {
      final predicate = switch (metric) {
        BusinessMetric.funds => '($_actualFund)',
        BusinessMetric.pending => "a.kind='pending'",
        BusinessMetric.payout =>
          "e.kind IN('settlement','settlementReversal') AND l.leg='funds'",
        BusinessMetric.netMovement =>
          "($_cashRole)<>'transfer' AND e.kind<>'opening'",
        BusinessMetric.unassigned => '($_unassigned)',
        _ when _cashMetrics.contains(metric) =>
          "($_cashRole)='${metric.name}' AND e.kind<>'opening'",
        _ => "l.account_key='${_metricKey(metric)}'",
      };
      final sign = _creditNormal(metric) ? -BigInt.one : BigInt.one;
      // Use the same as-of category and status predicates as the grouped view.
      final filter = snapshot.filter;
      final dimensions = [
        if (group != null) ...[
          (_activityAccount, group.account),
          (_category, group.category),
          (_categoryName, group.name),
          (_categorySeed, group.seed),
        ],
      ];
      // The Android SQLCipher adapter rejects NULL in raw-query bind lists.
      // These expressions are fixed SQL. Every non-null selection is bound.
      final groupPredicates = dimensions
          .map((d) => 'AND (${d.$1}) ${d.$2 == null ? 'IS NULL' : '=?'}')
          .join('\n');
      final rows = await db.rawQuery(
        '''SELECT e.source_at AS at,e.id,l.leg,e.source_id AS source,
          e.related_id AS related,e.kind,$_activityAccount AS account,
          COALESCE(a.name,src.name,paid.name) AS account_name,$_category AS category,
          $_categoryName AS category_name,$_categorySeed AS category_seed,
          $_status AS status,l.minor,l.residual
        $_journalFrom ${_manualHistory(end)}
        WHERE e.source_at<? AND ($predicate)
          ${_periodDetail.contains(metric) ? 'AND e.source_at>=?' : ''}
          ${account == null ? '' : 'AND ($_activityAccount)=?'}
          $groupPredicates
          ${metric == BusinessMetric.funds || metric == BusinessMetric.pending ? '''
            AND (${account != null ? '1' : "EXISTS(SELECT 1 FROM finance_entries o JOIN finance_lines v ON v.entry_id=o.id WHERE o.id='opening:'||a.id AND o.source_at<$end AND v.leg='position' AND v.account_id=a.id)"})''' : ''}
          ${_filterSql(filter)}
          ${after == null ? '' : 'AND (e.source_at,e.id COLLATE BINARY,l.leg COLLATE BINARY)<(?,?,?)'}
        ORDER BY e.source_at DESC,e.id COLLATE BINARY DESC,l.leg COLLATE BINARY DESC LIMIT ?''',
        [
          end,
          if (_periodDetail.contains(metric)) start,
          ?account,
          for (final dimension in dimensions) ?dimension.$2,
          ..._filterArgs(filter),
          if (after != null) ...[after.at, after.id, after.leg],
          limit,
        ],
      );
      data = [
        for (final row in rows) {...row, 'micros': _micros(row) * sign},
      ];
    }
    final results = [
      for (final row in data.take(limit - 1))
        (
          cursor: (
            at: row['at'] as int,
            id: row['id'] as String,
            leg: row['leg'] as String,
          ),
          source: row['source'] as String,
          related: row['related'] as String?,
          kind: row['kind'] as String,
          status: row['status'] as String,
          account: row['account'] as String?,
          accountName: row['account_name'] as String?,
          category: row['category'] as String?,
          categoryName: row['category_name'] as String?,
          categorySeed: row['category_seed'] as String?,
          micros: row['micros'] as BigInt?,
        ),
    ];
    return (
      rows: results,
      next: data.length == limit ? results.last.cursor : null,
    );
  });
}

Future<List<Map<String, Object?>>> _stockReportDetails(
  DatabaseExecutor db,
  BusinessMetric metric,
  int start,
  int end,
  int limit,
  BusinessDetailCursor? after,
) async {
  final losses = metric == BusinessMetric.stockLoss;
  final rows = await db.rawQuery(
    '''
    WITH history AS MATERIALIZED (
      SELECT h.*,e.source_at AS at FROM finance_entries e JOIN stock_history h ON h.id=e.source_id
      WHERE e.kind='stock' AND e.source_at>=? AND e.source_at<? AND h.kind IN('adjustment','waste')
    ), detail AS (${losses ? '''
      SELECT h.id,h.at,h.product_id,'waste' AS leg,
        CASE WHEN h.cost_complete=1 THEN -h.value_delta_micros END AS amount
      FROM history h WHERE h.kind='waste' AND h.quantity_delta<0 AND NOT EXISTS(
        SELECT 1 FROM finance_stock_causes_effective c WHERE c.operation_id=h.inventory_operation_id)
      UNION ALL SELECT c.operation_id,max(h.at),max(h.product_id),c.cause,c.value_micros
      FROM finance_stock_causes_effective c JOIN history h ON h.inventory_operation_id=c.operation_id
      WHERE c.cause NOT IN('found','unclassified') GROUP BY c.operation_id,c.cause
      ''' : '''
      SELECT h.inventory_operation_id AS id,max(h.at) AS at,max(h.product_id) AS product_id,
        'unclassified' AS leg,NULL AS amount
      FROM history h WHERE h.quantity_delta<>0 AND h.inventory_operation_id IS NOT NULL
        AND (h.kind='adjustment' AND NOT EXISTS(SELECT 1 FROM finance_stock_causes_effective c
          WHERE c.operation_id=h.inventory_operation_id) OR EXISTS(SELECT 1 FROM finance_stock_causes_effective c
          WHERE c.operation_id=h.inventory_operation_id AND c.cause='unclassified'))
      GROUP BY h.inventory_operation_id
      '''}) SELECT d.*,p.name AS name FROM detail d JOIN products p ON p.id=d.product_id
      ${after == null ? '' : 'WHERE (d.at,d.id COLLATE BINARY,d.leg COLLATE BINARY)<(?,?,?)'}
      ORDER BY d.at DESC,d.id COLLATE BINARY DESC,d.leg COLLATE BINARY DESC LIMIT ?''',
    [
      start,
      end,
      if (after != null) ...[after.at, after.id, after.leg],
      limit,
    ],
  );
  return [
    for (final row in rows)
      {
        ...row,
        'source': row['id'],
        'related': row['product_id'],
        'kind': 'stock',
        'status': 'active',
        'category_name': row['name'],
        'micros': row['amount'] == null
            ? null
            : BigInt.from(row['amount'] as int),
      },
  ];
}

Future<List<Map<String, Object?>>> _observationDetails(
  DatabaseExecutor db,
  BusinessMetric metric,
  int start,
  int end,
  int limit,
  BusinessDetailCursor? after,
) async {
  final observed = metric == BusinessMetric.observed;
  final column = metric == BusinessMetric.supportedDifference
      ? 'open_gap'
      : 'unsupported_gross';
  final rows = await db.rawQuery(
    '''${observed ? '' : '$_payoutObservations, differences AS ($financeSettlementReportDifferences)'}
      SELECT x.source_at AS at,x.id,x.id AS source,
      '${metric.name}' AS leg,'${observed ? 'observation' : 'difference'}' AS kind,
      'active' AS status,a.id AS account,a.name AS account_name,
      ${observed ? 'x.actual' : 'x.$column'} AS amount
      FROM ${observed ? 'finance_reconciliations' : 'differences'} x
      JOIN finance_accounts a ON a.id=x.${observed ? 'account_id' : 'provider_id'}
      WHERE ${observed ? 'x.source_at>=? AND x.source_at<? AND x.recorded_at<?' : "x.$column>0 AND x.reversed_by IS NULL"}
      ${after == null ? '' : 'AND (x.source_at,x.id COLLATE BINARY)<(?,?)'}
      ORDER BY x.source_at DESC,x.id COLLATE BINARY DESC LIMIT ?''',
    [
      if (observed) ...[start, end, end] else ...[end, end, end],
      if (after != null) ...[after.at, after.id],
      limit,
    ],
  );
  return [
    for (final row in rows)
      {...row, 'micros': BigInt.from(row['amount'] as int) * _unit},
  ];
}
