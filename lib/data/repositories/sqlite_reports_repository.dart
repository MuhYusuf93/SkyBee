import '../../features/cashier/application/refund_facts.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/domain/app_error.dart';
import '../../core/domain/value_types.dart';
import '../../core/pagination/page.dart';
import '../../features/cashier/application/cashier_store.dart';
import '../../features/finance/application/business_analytics_models.dart';
import '../../features/reports/domain/report_models.dart';
import '../../features/reports/domain/report_profit.dart';
import '../../features/reports/domain/grouped_profit.dart';
import '../database/database_coordinator.dart';
import '../database/exact_sql_sum.dart';
import 'keyset_queries.dart';

// The return reverses snapshot COGS. The quarantined amount is a distinct
// write-down on that same posting date, with its own cost-completeness check.
const _unknownWriteDown = '''CASE WHEN r.cost_complete=0 THEN EXISTS(
  SELECT 1 FROM sale_return_items i
  WHERE i.sale_return_id=r.id AND i.condition='quarantine' AND i.cost_complete=0
) ELSE 0 END''';

// Header amounts include all added tax and embedded merchandise tax.
// Embedded admin tax is already excluded with its gross service charge.
const _saleTax =
    "COALESCE((SELECT SUM(added+CASE WHEN item_id IS NULL THEN 0 ELSE included END) FROM sale_taxes WHERE sale_transaction_id=s.id),0)";
const _returnTax =
    "COALESCE((SELECT SUM(added+CASE WHEN component='admin' THEN 0 ELSE included END) FROM return_taxes WHERE sale_return_id=r.id),0)";
const _soldNet =
    'i.total_rupiah-COALESCE((SELECT included FROM sale_taxes WHERE item_id=i.id),0)';
const _returnedNet =
    'i.net_minor-COALESCE((SELECT t.included FROM return_taxes t JOIN sale_taxes a USING(sale_transaction_id,component) WHERE t.sale_return_id=i.sale_return_id AND a.item_id=i.sale_transaction_item_id),0)';

// Each document's merchandise totals exclude its signed service charge.
const _adminSale =
    "COALESCE((SELECT amount_minor-rounding_minor FROM administration_charges WHERE sale_transaction_id=s.id),0)";
const _adminReturn =
    "COALESCE((SELECT amount_minor FROM administration_returns WHERE sale_return_id=r.id),0)";

/// Indexed posting ranges shared by summary, trends and grouped profit.
SqlQuery _reportProfitEvents(
  ReportFilter filter, {
  required bool costKnowledge,
  required bool saleReturns,
  List<ReportProfitRange>? buckets,
  bool includeProducts = false,
  bool includeQuantities = false,
  bool administration = false,
  bool taxes = false,
  bool postedFinance = false,
  int? journalWatermark,
}) {
  final watermark = journalWatermark == null
      ? ''
      : ' AND f.sequence<=$journalWatermark';
  String posted(String kind, String id) => postedFinance
      ? "AND EXISTS(SELECT 1 FROM finance_entries f WHERE f.id='$kind:'||$id$watermark)"
      : '';
  final customer = filter.customerId == null ? '' : 'AND s.customer_id=?';
  final ranges = [
    if (buckets == null)
      (filter.start.milliseconds, filter.end.milliseconds)
    else
      for (final bucket in buckets)
        (bucket.start.milliseconds, bucket.end.milliseconds),
  ];
  final complete = costKnowledge ? 's.cost_complete' : '1';
  final lineComplete = costKnowledge ? 'i.cost_complete' : '1';
  final merchandise = administration
      ? '(s.total_rupiah-$_adminSale-${taxes ? _saleTax : '0'})'
      : 's.total_rupiah';
  final merchandiseReturn = administration
      ? '(r.net_minor-$_adminReturn-${taxes ? _returnTax : '0'})'
      : 'r.net_minor';
  return SqlQuery(
    '''WITH buckets(bucket,start_at,end_at) AS (
      VALUES ${[for (var i = 0; i < ranges.length; i++) '($i,?,?)'].join(',')}
    ), events AS NOT MATERIALIZED (
      SELECT b.bucket,s.id AS document_id,$merchandise AS revenue,s.cost_micros AS cost,0 AS kind,$complete AS cost_complete,
        s.id AS event_id,NULL AS related_id,s.created_at AS at,
        0 AS write_down,0 AS unknown_write_down,s.currency_code,s.currency_scale
        FROM buckets b CROSS JOIN sale_transactions s WHERE s.created_at>=b.start_at AND s.created_at<b.end_at $customer ${posted('sale', 's.id')}
      UNION ALL SELECT b.bucket,s.id,-$merchandise,-s.cost_micros,1,$complete,r.id,s.id,r.created_at,0,0,s.currency_code,s.currency_scale
        FROM buckets b CROSS JOIN sale_transaction_reversals r JOIN sale_transactions s ON s.id=r.sale_transaction_id
        WHERE r.created_at>=b.start_at AND r.created_at<b.end_at $customer ${posted('saleReversal', 'r.id')}
      ${saleReturns ? '''UNION ALL SELECT b.bucket,r.id,-$merchandiseReturn,-r.cost_micros,2,r.cost_complete,
        r.id,s.id,r.created_at,r.write_down_micros,$_unknownWriteDown,s.currency_code,s.currency_scale
        FROM buckets b CROSS JOIN sale_returns r JOIN sale_transactions s ON s.id=r.sale_transaction_id
        WHERE r.created_at>=b.start_at AND r.created_at<b.end_at $customer ${posted('saleReturn', 'r.id')}''' : ''}
    ), line_events AS (
      SELECT e.bucket,i.id,e.event_id,(CASE e.kind WHEN 0 THEN 1 ELSE -1 END)*(${taxes ? _soldNet : "i.total_rupiah"}) AS revenue,
        CASE e.kind WHEN 0 THEN i.cost_micros ELSE -i.cost_micros END AS cost,
        $lineComplete AS complete,e.currency_code,e.currency_scale
        ${includeProducts ? ',i.product_id,i.quantity AS sold_quantity' : ''}
        ${includeQuantities ? ',(CASE e.kind WHEN 0 THEN i.quantity ELSE -i.quantity END) AS net_quantity,i.base_unit_snapshot AS base_unit' : ''}
      FROM events e CROSS JOIN sale_transaction_items i ON i.sale_transaction_id=e.document_id
      WHERE e.kind IN (0,1)
      ${saleReturns ? '''UNION ALL
      SELECT e.bucket,i.sale_transaction_item_id,e.event_id,-(${taxes ? _returnedNet : "i.net_minor"}),-i.cost_micros,
        i.cost_complete,e.currency_code,e.currency_scale
        ${includeProducts ? ',sold.product_id,sold.quantity' : ''}
        ${includeQuantities ? ',-i.quantity,sold.base_unit_snapshot' : ''}
      FROM events e CROSS JOIN sale_return_items i ON i.sale_return_id=e.document_id
      ${includeProducts ? 'JOIN sale_transaction_items sold ON sold.id=i.sale_transaction_item_id' : ''}
      WHERE e.kind=2''' : ''}
    )''',
    [
      for (final (start, end) in ranges) ...[start, end],
      if (filter.customerId case final id?)
        for (var branch = 0; branch < (saleReturns ? 3 : 2); branch++) id.value,
    ],
  );
}

final _lineCoverage =
    '''
  SUM(e.complete=1) AS known_lines,SUM(e.complete=0) AS unknown_lines,
  ${exactSqlSum('known_revenue', 'CASE WHEN e.complete=1 THEN e.revenue END')},
  ${exactSqlSum('unknown_revenue', 'CASE WHEN e.complete=0 THEN e.revenue END')},
  ${exactSqlSum('known_cost', 'CASE WHEN e.complete=1 THEN e.cost END')},
  ${exactSqlSum('activity', 'ABS(e.revenue)')},
  ${exactSqlSum('known_activity', 'CASE WHEN e.complete=1 THEN ABS(e.revenue) END')}''';

int _reportInt(Map<String, Object?> row, String key) =>
    checkedReportInteger(readExactSqlSum(row, key));

ReportCostCoverage _costCoverage(
  Map<String, Object?> row, {
  required bool hasActivity,
}) {
  int number(String key) => row[key] as int? ?? 0;
  final knownLines = number('known_lines');
  return ReportCostCoverage(
    hasActivity: hasActivity,
    knownLines: knownLines,
    unknownLines: number('unknown_lines'),
    knownSalesMinor: _reportInt(row, 'known_revenue'),
    unknownSalesMinor: _reportInt(row, 'unknown_revenue'),
    knownCostMicros: knownLines > 0 ? _reportInt(row, 'known_cost') : null,
    knownActivityMinor: readExactSqlSum(row, 'known_activity'),
    activityMinor: readExactSqlSum(row, 'activity'),
  );
}

bool _hasSalesActivity(Map<String, Object?> row) =>
    row['sales'] != 0 || row['returns'] != 0;

int? _headerCost(Map<String, Object?> row) =>
    row['incomplete'] == 0 && (row['unknown_lines'] ?? 0) == 0
    ? _reportInt(row, 'cost')
    : null;

int? _writeDown(Map<String, Object?> row) =>
    row['unknown_write_down'] == 0 ? _reportInt(row, 'write_down') : null;

/// Financial reports use the same signed sale snapshots as operational
/// reports. Recorded P&L requires a matching committed journal header.
typedef BusinessSalesTotals = ({
  int count,
  int knownLines,
  int unknownLines,
  BigInt net,
  BigInt knownSales,
  BigInt unknownSales,
  BigInt knownActivity,
  BigInt activity,
  BigInt? cost,
  BigInt? writeDown,
});

Future<BusinessSalesTotals> businessSalesTotalsOn(
  DatabaseExecutor db,
  ReportFilter filter,
  CurrencyPolicy currency, {
  required bool postedFinance,
  int? journalWatermark,
}) async => (await businessSalesBucketsOn(
  db,
  filter,
  currency,
  postedFinance: postedFinance,
  journalWatermark: journalWatermark,
)).single;

/// Groups the same indexed signed events used by the report, with one result
/// per requested interval, including empty intervals.
Future<List<BusinessSalesTotals>> businessSalesBucketsOn(
  DatabaseExecutor db,
  ReportFilter filter,
  CurrencyPolicy currency, {
  required bool postedFinance,
  List<ReportProfitRange>? buckets,
  int? journalWatermark,
}) async {
  final events = _reportProfitEvents(
    filter,
    costKnowledge: true,
    saleReturns: true,
    administration: true,
    taxes: true,
    postedFinance: postedFinance,
    journalWatermark: journalWatermark,
    buckets: buckets,
  );
  final headerRows = await db.rawQuery(
    '''${events.sql} SELECT bucket,COUNT(*) AS n,
      COALESCE(MAX(currency_code<>? OR currency_scale<>?),0) AS mismatch,
      COALESCE(MAX(cost_complete=0),0) AS incomplete,
      COALESCE(MAX(unknown_write_down),0) AS unknown_write_down,
      ${exactSqlSum('net', 'revenue')},${exactSqlSum('cost', 'cost')},${exactSqlSum('write_down', 'write_down')}
    FROM events GROUP BY bucket''',
    [...events.arguments, currency.code, currency.scale],
  );
  if (headerRows.any((row) => row['mismatch'] != 0)) {
    throw const AppError('reportCurrencyMismatch');
  }
  final lineRows = postedFinance
      ? await db.rawQuery('''${events.sql} SELECT bucket,
      COALESCE(SUM(complete=1),0) AS known_lines,COALESCE(SUM(complete=0),0) AS unknown_lines,
      ${exactSqlSum('known_sales', 'CASE WHEN complete=1 THEN revenue END')},
      ${exactSqlSum('unknown_sales', 'CASE WHEN complete=0 THEN revenue END')},
      ${exactSqlSum('known_cost', 'CASE WHEN complete=1 THEN cost END')},
      ${exactSqlSum('known_activity', 'CASE WHEN complete=1 THEN abs(revenue) END')},
      ${exactSqlSum('activity', 'abs(revenue)')}
      FROM line_events GROUP BY bucket''', events.arguments)
      : const <Map<String, Object?>>[];
  final headers = {for (final row in headerRows) row['bucket']: row};
  final lines = {for (final row in lineRows) row['bucket']: row};
  return [
    for (var i = 0; i < (buckets?.length ?? 1); i++)
      _businessSalesTotal(headers[i] ?? const {}, lines[i] ?? const {}),
  ];
}

BusinessSalesTotals _businessSalesTotal(
  Map<String, Object?> headers,
  Map<String, Object?> lines,
) {
  final known = lines['known_lines'] as int? ?? 0;
  final unknown = lines['unknown_lines'] as int? ?? 0;
  return (
    count: headers['n'] as int? ?? 0,
    knownLines: known,
    unknownLines: unknown,
    net: readExactSqlSum(headers, 'net'),
    knownSales: readExactSqlSum(lines, 'known_sales'),
    unknownSales: readExactSqlSum(lines, 'unknown_sales'),
    knownActivity: readExactSqlSum(lines, 'known_activity'),
    activity: readExactSqlSum(lines, 'activity'),
    cost: unknown == 0 && (headers['incomplete'] ?? 0) == 0
        ? readExactSqlSum(headers, 'cost')
        : known > 0
        ? readExactSqlSum(lines, 'known_cost')
        : null,
    writeDown: (headers['unknown_write_down'] ?? 0) == 0
        ? readExactSqlSum(headers, 'write_down')
        : null,
  );
}

/// Materialize grouped facts once per request and stream them by group key.
/// Rank comparisons use exact cross products. Keep only one page in Dart.
Future<AnalyticsProfitPage> businessProfitPageOn(
  DatabaseExecutor db,
  ReportFilter filter,
  CurrencyPolicy currency, {
  required AnalyticsGrouping grouping,
  required AnalyticsRank rank,
  String search = '',
  String? unit,
  AnalyticsProfitCursor? after,
}) async {
  final events = _reportProfitEvents(
    filter,
    costKnowledge: true,
    saleReturns: true,
    includeProducts: true,
    includeQuantities: true,
    administration: true,
    taxes: true,
    postedFinance: true,
  );
  final (key, label, join) = switch (grouping) {
    AnalyticsGrouping.product => ('p.id', 'p.name', ''),
    AnalyticsGrouping.category => (
      'c.id',
      'c.name',
      'LEFT JOIN categories c ON c.id=p.category_id',
    ),
    AnalyticsGrouping.productGroup => (
      'g.id',
      'g.name',
      'LEFT JOIN product_groups g ON g.id=p.product_group_id',
    ),
  };
  const limit = 24;
  const groups = 'temp.business_profit_rank_groups';
  await db.execute(
    '''CREATE TABLE $groups AS ${events.sql}, groups AS (
      SELECT coalesce($key,'') AS group_key,$label AS label,
        CASE WHEN count(base_unit)=count(*) AND count(DISTINCT base_unit)=1 THEN min(base_unit) END AS unit,
        ${exactSqlSum('quantity', 'net_quantity')},
        max(e.currency_code<>? OR e.currency_scale<>?) AS mismatch,
        sum(e.complete=1) AS known_lines,sum(e.complete=0) AS unknown_lines,
        ${exactSqlSum('net', 'revenue')},
        ${exactSqlSum('known_sales', 'CASE WHEN e.complete=1 THEN revenue END')},
        ${exactSqlSum('known_cost', 'CASE WHEN e.complete=1 THEN cost END')},
        ${exactSqlSum('known_activity', 'CASE WHEN e.complete=1 THEN abs(revenue) END')},
        ${exactSqlSum('activity', 'abs(revenue)')}
      FROM line_events e JOIN products p ON p.id=e.product_id $join
      GROUP BY $key,$label
    ) SELECT * FROM groups WHERE (?='' OR instr(lower(coalesce(label,'')),?)>0)
      ${rank == AnalyticsRank.quantity ? 'AND unit=?' : ''}''',
    [
      ...events.arguments,
      currency.code,
      currency.scale,
      search,
      search,
      if (rank == AnalyticsRank.quantity) unit ?? 'pcs',
    ],
  );
  final page = <(AnalyticsProfitCursor, AnalyticsProfitRow)>[];
  try {
    await db.execute(
      'CREATE UNIQUE INDEX temp.business_profit_rank_key ON business_profit_rank_groups(group_key COLLATE BINARY)',
    );
    String? scanned;
    while (true) {
      final batch = await db.rawQuery(
        '''SELECT * FROM $groups
        ${scanned == null ? '' : 'WHERE group_key COLLATE BINARY>?'}
        ORDER BY group_key COLLATE BINARY LIMIT 128''',
        [?scanned],
      );
      if (batch.isEmpty) break;
      for (final row in batch) {
        if (row['mismatch'] != 0) {
          throw const AppError('reportCurrencyMismatch');
        }
        final data = _rankedProfitRow(row);
        final (numerator, denominator) = switch (rank) {
          AnalyticsRank.sales => (data.sales, BigInt.one),
          AnalyticsRank.quantity => (data.quantity, BigInt.one),
          AnalyticsRank.gross => (data.gross, BigInt.one),
          AnalyticsRank.loss => (
            data.gross?.isNegative == true ? -data.gross! : null,
            BigInt.one,
          ),
          AnalyticsRank.margin =>
            data.knownSales > BigInt.zero
                ? (data.gross, data.knownSales)
                : (null, BigInt.one),
        };
        if (rank == AnalyticsRank.loss && numerator == null) continue;
        final cursor = (
          numerator: numerator,
          denominator: denominator,
          key: data.key,
        );
        if (after != null && _compareProfitRanks(cursor, after) <= 0) continue;
        final index = page.indexWhere(
          (other) => _compareProfitRanks(cursor, other.$1) < 0,
        );
        if (index == -1) {
          if (page.length <= limit) page.add((cursor, data));
        } else {
          page.insert(index, (cursor, data));
          if (page.length > limit + 1) page.removeLast();
        }
      }
      scanned = batch.last['group_key'] as String;
    }
  } finally {
    await db.execute('DROP TABLE $groups');
  }
  return (
    rows: List<AnalyticsProfitRow>.unmodifiable(
      page.take(limit).map((item) => item.$2),
    ),
    next: page.length > limit ? page[limit - 1].$1 : null,
  );
}

int _compareProfitRanks(AnalyticsProfitCursor a, AnalyticsProfitCursor b) {
  final left = a.numerator, right = b.numerator;
  final comparison = left == null
      ? (right == null ? 0 : 1)
      : right == null
      ? -1
      : (right * a.denominator).compareTo(left * b.denominator);
  return comparison == 0 ? a.key.compareTo(b.key) : comparison;
}

AnalyticsProfitRow _rankedProfitRow(Map<String, Object?> row) {
  final scale = BigInt.from(CostAmount.scale);
  final knownSales = readExactSqlSum(row, 'known_sales') * scale;
  final knownCost = row['known_lines'] == 0
      ? null
      : readExactSqlSum(row, 'known_cost');
  final gross = knownCost == null ? null : knownSales - knownCost;
  return (
    key: row['group_key'] as String,
    label: row['label'] as String?,
    unit: row['unit'] as String?,
    quantity: row['unit'] == null ? null : readExactSqlSum(row, 'quantity'),
    sales: readExactSqlSum(row, 'net') * scale,
    knownSales: knownSales,
    knownCost: knownCost,
    gross: gross,
    partial: row['unknown_lines'] != 0,
    coverageTenths: ReportCostCoverage.activityTenths(
      readExactSqlSum(row, 'known_activity'),
      readExactSqlSum(row, 'activity'),
    ),
    margin: gross == null ? null : analyticsPercent(gross, knownSales),
  );
}

Future<List<Map<String, Object?>>> businessSalesDetailsOn(
  DatabaseExecutor db,
  ReportFilter filter, {
  required bool postedFinance,
  required String component,
  required int limit,
  (int, String)? after,
}) {
  final events = _reportProfitEvents(
    filter,
    costKnowledge: true,
    saleReturns: true,
    administration: true,
    taxes: true,
    postedFinance: postedFinance,
  );
  final amount = switch (component) {
    'sales' || 'operationalSales' => 'p.revenue',
    'writeDown' => 'CASE WHEN p.unknown_write_down=0 THEN p.write_down END',
    'cost' =>
      '(SELECT SUM(l.cost) FROM line_events l WHERE l.event_id=p.event_id AND l.complete=1)',
    'knownSales' || 'unknownSales' =>
      '(SELECT SUM(l.revenue) FROM line_events l WHERE l.event_id=p.event_id AND l.complete=${component == 'knownSales' ? 1 : 0})',
    _ => throw ArgumentError.value(component),
  };
  return db.rawQuery(
    '''${events.sql}, page AS MATERIALIZED (
      SELECT * FROM events
      ${after == null ? '' : 'WHERE (at,event_id COLLATE BINARY)<(?,?)'}
      ORDER BY at DESC,event_id COLLATE BINARY DESC LIMIT ?
    ), components AS MATERIALIZED (
      SELECT p.at,p.event_id,p.related_id,p.kind,$amount AS amount FROM page p
    ) SELECT * FROM components ORDER BY at DESC,event_id COLLATE BINARY DESC''',
    [
      ...events.arguments,
      if (after != null) ...[after.$1, after.$2],
      limit,
    ],
  );
}

/// Summary and trends use the same signed headers and immutable line events.
SqlQuery reportSalesTotalsQuery(
  ReportFilter filter,
  CurrencyPolicy currency, {
  bool costKnowledge = false,
  bool saleReturns = false,
  bool administration = false,
  bool taxes = false,
  List<ReportProfitRange>? buckets,
}) {
  final events = _reportProfitEvents(
    filter,
    costKnowledge: costKnowledge,
    saleReturns: saleReturns,
    administration: administration,
    taxes: taxes,
    buckets: buckets,
  );
  // Summary and single-bucket trends need no temporary GROUP BY sort. Empty
  // aggregates still return one row with the ordinary zero activity counts.
  final singleBucket = buckets == null || buckets.length == 1;
  final headerBucket = singleBucket ? '0' : 'b.bucket';
  final lineBucket = singleBucket ? '0' : 'e.bucket';
  final headerSource = singleBucket
      ? 'events e'
      : 'buckets b LEFT JOIN events e ON e.bucket=b.bucket GROUP BY b.bucket';
  final lineGrouping = singleBucket ? '' : 'GROUP BY e.bucket';
  return SqlQuery(
    '''${events.sql}, headers AS (
      SELECT $headerBucket AS bucket, ${exactSqlSum('revenue', 'revenue')},
        ${exactSqlSum('cost', 'CASE WHEN cost_complete=1 THEN cost END')},
        ${exactSqlSum('write_down', 'write_down')},
        COALESCE(MAX(unknown_write_down),0) AS unknown_write_down,
        COALESCE(SUM(cost_complete=0),0) AS incomplete,
        COALESCE(SUM(kind=0),0) AS sales,COALESCE(SUM(kind<>0),0) AS returns,
        COALESCE(SUM(currency_code<>? OR currency_scale<>?),0) AS mismatch
        FROM $headerSource
    ), lines AS (
      SELECT $lineBucket AS bucket,$_lineCoverage FROM line_events e $lineGrouping
    ) SELECT h.*, l.*
      FROM headers h LEFT JOIN lines l ON l.bucket=h.bucket ORDER BY h.bucket''',
    [...events.arguments, currency.code, currency.scale],
  );
}

const _paymentOrigin = '''CASE
  WHEN EXISTS(SELECT 1 FROM checkout_payment_links l WHERE l.payment_id=COALESCE(p.reverses_payment_id,p.id)) THEN 'checkout'
  WHEN EXISTS(SELECT 1 FROM receivable_payment_links l WHERE l.payment_id=COALESCE(p.reverses_payment_id,p.id)) THEN 'repayment'
  ELSE 'unknown' END''';

/// Each branch seeks its own indexed timestamp/id and returns at most 51 rows.
/// UNION merges at most three bounded branches. Constants in the kind tie-breaker are
/// translated into < / <= timestamp bounds, not an unindexed 3-column tuple.
SqlQuery reportEventsQuery(
  ReportFilter filter,
  ReportCursor? after,
  int pageSize, {
  bool costKnowledge = false,
  bool saleReturns = false,
  bool saleRefunds = false,
  bool administration = false,
  bool taxes = false,
}) {
  validatePageSize(pageSize);
  if (filter.start.milliseconds >= filter.end.milliseconds) {
    throw ArgumentError('Invalid report period');
  }
  if (after != null && after.filter != filter) {
    throw const AppError('m4DatasetChanged');
  }
  final args = <Object?>[];
  final branches = <String>[];
  final sales = filter.section == ReportSection.sales;
  final branchCount = (sales ? saleReturns : saleRefunds) ? 3 : 2;
  for (var kind = 0; kind < branchCount; kind++) {
    final refund = !sales && kind == 2;
    final alias = sales
        ? (kind == 0 ? 's' : 'r')
        : refund
        ? 'f'
        : 'p';
    final date = '$alias.created_at', id = '$alias.id';
    final conditions = <String>['$date>=?', '$date<?'];
    final cursorEnd = after == null
        ? filter.end.milliseconds
        : after.createdAt + (kind <= after.kind ? 1 : 0);
    args.addAll([
      filter.start.milliseconds,
      cursorEnd < filter.end.milliseconds ? cursorEnd : filter.end.milliseconds,
    ]);
    if (filter.customerId != null) {
      conditions.add('${sales || refund ? 's' : 'p'}.customer_id=?');
      args.add(filter.customerId!.value);
    }
    if (!sales && !refund) {
      conditions.add("p.kind='${kind == 0 ? 'receipt' : 'reversal'}'");
    }
    if (after != null) {
      if (kind == after.upperKind) {
        conditions.add('($date,$id)<=(?,?)');
        args.addAll([after.upperCreatedAt, after.upperId]);
      } else {
        conditions.add('$date${kind < after.upperKind ? '<=' : '<'}?');
        args.add(after.upperCreatedAt);
      }
      if (kind == after.kind) {
        conditions.add('($date,$id)<(?,?)');
        args.addAll([after.createdAt, after.id]);
      } else {
        conditions.add('$date${kind < after.kind ? '<=' : '<'}?');
        args.add(after.createdAt);
      }
    }
    final from = sales
        ? (kind == 0
              ? 'sale_transactions s'
              : '${kind == 1 ? 'sale_transaction_reversals' : 'sale_returns'} r JOIN sale_transactions s ON s.id=r.sale_transaction_id')
        : refund
        ? 'sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id JOIN sale_transactions s ON s.id=r.sale_transaction_id'
        : 'payments p LEFT JOIN customers c ON c.id=p.customer_id';
    final merch = administration
        ? '(s.total_rupiah-$_adminSale-${taxes ? _saleTax : '0'})'
        : 's.total_rupiah';
    final returned = administration
        ? '(r.net_minor-$_adminReturn-${taxes ? _returnTax : '0'})'
        : 'r.net_minor';
    final saleAmount = switch (kind) {
      0 => merch,
      1 => '-$merch',
      _ => '-$returned',
    };
    final saleCost = switch (kind) {
      0 => 's.cost_micros',
      1 => '-s.cost_micros',
      _ => '-r.cost_micros',
    };
    final complete = kind == 2
        ? 'r.cost_complete'
        : costKnowledge
        ? 's.cost_complete'
        : '1';
    final columns = sales
        ? '''$id AS id,$date AS created_at,$kind AS kind,s.id AS sale_id,
      $saleAmount AS amount_minor,CASE WHEN $complete=0 THEN NULL ELSE $saleCost END AS cost_micros,
      ${kind == 2 ? 'CASE WHEN ($_unknownWriteDown)=1 THEN NULL ELSE r.write_down_micros END' : '0'} AS write_down_micros,
      s.currency_code,s.currency_scale,s.customer_name_snapshot AS customer_name,'${kind == 2 ? 'sale_return' : 'sale'}' AS origin,
      ${kind == 0 ? 'NULL' : 'r.reason'} AS reason,
      EXISTS(SELECT 1 FROM sale_transaction_reversals x WHERE x.sale_transaction_id=s.id) AS reversed'''
        : refund
        ? '''f.id,f.created_at,$kind AS kind,s.id AS sale_id,-f.amount_minor AS amount_minor,
          0 AS cost_micros,0 AS write_down_micros,s.currency_code,s.currency_scale,s.customer_name_snapshot AS customer_name,
          'sale_refund' AS origin,r.reason,0 AS reversed'''
        : '''p.id,p.created_at,$kind AS kind,NULL AS sale_id,
      ${kind == 0 ? '' : '-'}p.amount_rupiah AS amount_minor,0 AS cost_micros,0 AS write_down_micros,p.currency_code,p.currency_scale,
      c.name AS customer_name,$_paymentOrigin AS origin,p.reason,
      EXISTS(SELECT 1 FROM payments x WHERE x.reverses_payment_id=p.id) AS reversed''';
    branches.add(
      '''SELECT * FROM (SELECT $columns FROM $from WHERE ${conditions.join(' AND ')}
      ORDER BY $date DESC,$id COLLATE BINARY DESC LIMIT ?)''',
    );
    args.add(pageSize + 1);
  }
  args.add(pageSize + 1);
  return SqlQuery(
    '${branches.join(' UNION ALL ')} ORDER BY created_at DESC,kind DESC,id COLLATE BINARY DESC LIMIT ?',
    args,
  );
}

final class SqliteReportsRepository {
  const SqliteReportsRepository(this.database, {this.authorize});

  /// Each posted line contributes to exactly one group. A line sourced from
  /// multiple suppliers has no stored per-supplier revenue or COGS, so it stays
  /// unassigned along with its reversals and returns.
  static Future<GroupProfitPage> groupedProfitDatabase(
    DatabaseExecutor db,
    GroupProfitScope scope,
    CurrencyPolicy currency, {
    required int schema,
    required int revision,
    GroupProfitCursor? after,
  }) => _groupedProfitPage(
    db,
    scope,
    currency,
    revision,
    after,
    source: _groupedProfitQuery(scope, currency, schema),
  );

  static SqlQuery _groupedProfitQuery(
    GroupProfitScope scope,
    CurrencyPolicy currency,
    int schema,
  ) {
    final filter = scope.filter;
    if (filter.start.milliseconds >= filter.end.milliseconds) {
      throw const AppError('m4InvalidPeriod');
    }
    final (id, name, normalized, join) = switch (scope.grouping) {
      ProfitGrouping.product => ('p.id', 'p.name', 'p.normalized_name', ''),
      ProfitGrouping.category => (
        'c.id',
        'c.name',
        'c.normalized_name',
        'LEFT JOIN categories c ON c.id=p.category_id',
      ),
      ProfitGrouping.supplier => (
        'sup.id',
        'sup.name',
        'sup.normalized_name',
        '''LEFT JOIN suppliers sup ON sup.id=(
          SELECT CASE WHEN COUNT(DISTINCT sr.supplier_id)=1
            AND COUNT(*)=COUNT(sr.supplier_id) AND SUM(a.quantity)=e.sold_quantity
            THEN MIN(sr.supplier_id) END
          FROM sale_batch_allocations a
          JOIN stock_batches b ON b.id=a.stock_batch_id
          LEFT JOIN stock_receipt_items ri ON ri.id=b.stock_receipt_item_id
          LEFT JOIN stock_receipts sr ON sr.id=ri.stock_receipt_id
          WHERE a.sale_transaction_item_id=e.id
        )''',
      ),
    };
    final events = _reportProfitEvents(
      filter,
      costKnowledge: schema >= 17,
      saleReturns: schema >= 41,
      includeProducts: true,
      taxes: schema >= 72,
      administration: schema >= 70,
    );
    return SqlQuery(
      '''${events.sql}
      SELECT COALESCE($id,'') AS group_id,$name AS name,
        COALESCE($normalized,'') AS sort_name,${exactSqlSum('revenue', 'e.revenue')},
        MAX(e.currency_code<>? OR e.currency_scale<>?) AS mismatch,
        $_lineCoverage
      FROM line_events e JOIN products p ON p.id=e.product_id $join
      GROUP BY $id,$name,$normalized''',
      [...events.arguments, currency.code, currency.scale],
    );
  }

  static const _exportGroups = 'temp.report_profit_export_groups';

  /// Freeze one aggregate per worksheet in SQLite. Export pages seek over the
  /// grouped totals without repeating the posting-range scan on every page.
  static Future<void> exportGroupedProfitDatabase(
    DatabaseExecutor db,
    GroupProfitScope scope,
    CurrencyPolicy currency, {
    required int schema,
    required Future<void> Function(List<GroupProfitRow> rows) writePage,
  }) async {
    final query = _groupedProfitQuery(scope, currency, schema);
    await db.execute(
      'CREATE TABLE $_exportGroups AS ${query.sql}',
      query.arguments,
    );
    try {
      await db.execute(
        '''CREATE UNIQUE INDEX temp.report_profit_export_order
        ON report_profit_export_groups(sort_name COLLATE BINARY,group_id COLLATE BINARY)''',
      );
      GroupProfitCursor? cursor;
      do {
        final page = await _groupedProfitPage(db, scope, currency, 0, cursor);
        await writePage(page.items);
        cursor = page.next;
      } while (cursor != null);
    } finally {
      await db.execute('DROP TABLE $_exportGroups');
    }
  }

  static Future<GroupProfitPage> _groupedProfitPage(
    DatabaseExecutor db,
    GroupProfitScope scope,
    CurrencyPolicy currency,
    int revision,
    GroupProfitCursor? after, {
    SqlQuery? source,
  }) async {
    if (after != null && (after.scope != scope || after.revision != revision)) {
      throw const AppError('m4DatasetChanged');
    }
    const pageSize = 24;
    final rows = await db.rawQuery(
      '''SELECT * FROM ${source == null ? _exportGroups : '(${source.sql})'}
      WHERE (?='' OR instr(sort_name,?)>0)
      ${after == null ? '' : 'AND (sort_name COLLATE BINARY,group_id COLLATE BINARY)>(?,?)'}
      ORDER BY sort_name COLLATE BINARY,group_id COLLATE BINARY LIMIT ?''',
      [
        ...?source?.arguments,
        scope.search,
        scope.search,
        if (after != null) ...[after.sortName, after.id],
        pageSize + 1,
      ],
    );
    if (rows.any((row) => row['mismatch'] != 0)) {
      throw const AppError('m4InconsistentData');
    }
    final page = rows.take(pageSize);
    return GroupProfitPage(
      currency,
      List.unmodifiable(
        page.map(
          (row) => GroupProfitRow(
            row['group_id'] as String,
            row['name'] as String?,
            _reportInt(row, 'revenue'),
            row['unknown_lines'] == 0 ? _reportInt(row, 'known_cost') : null,
            _costCoverage(row, hasActivity: true),
          ),
        ),
      ),
      rows.length > pageSize
          ? (
              scope: scope,
              revision: revision,
              sortName: page.last['sort_name'] as String,
              id: page.last['group_id'] as String,
            )
          : null,
    );
  }

  final DatabaseCoordinator database;
  final Future<void> Function(DatabaseExecutor db)? authorize;

  Future<Page<ReportEntry, ReportCursor>> events(
    ReportFilter filter, {
    ReportCursor? after,
    int pageSize = 50,
  }) => database.read((db) async {
    await authorize?.call(db);
    if (after != null && after.revision != database.revision) {
      throw const AppError('m4DatasetChanged');
    }
    final q = reportEventsQuery(
      filter,
      after,
      pageSize,
      costKnowledge: database.schemaVersion >= 17,
      saleReturns: database.schemaVersion >= 41,
      administration: database.schemaVersion >= 70,
      taxes: database.schemaVersion >= 72,
      saleRefunds: database.schemaVersion >= 42,
    );
    final rows = await db.rawQuery(q.sql, q.arguments);
    await authorize?.call(db);
    final entries = rows.take(pageSize).map(ReportEntry.new).toList();
    final last = entries.lastOrNull, first = entries.firstOrNull;
    return Page(
      items: entries,
      nextCursor: rows.length > pageSize && last != null
          ? ReportCursor(
              last.createdAt,
              last.kind,
              last.id.value,
              after?.upperCreatedAt ?? first!.createdAt,
              after?.upperKind ?? first!.kind,
              after?.upperId ?? first!.id.value,
              filter,
              database.revision,
            )
          : null,
    );
  });

  /// SQL aggregates the entire range, independently of events/cache/page size.
  /// One serialized read prevents interleaved app writes between aggregates.
  Future<ReportSummary> summary(ReportFilter filter, String today) =>
      database.read((db) async {
        await authorize?.call(db);
        final result = await summaryDatabase(db, filter, today);
        await authorize?.call(db);
        return result;
      });

  /// Used in the same protected database snapshot as the exported summary.
  static Future<ReportProfitPage> profitPageDatabase(
    DatabaseExecutor db,
    ReportProfitCalendar calendar,
    CurrencyPolicy currency,
    int version,
    int page,
  ) async {
    final ranges = calendar.page(page);
    final query = reportSalesTotalsQuery(
      calendar.filter,
      currency,
      costKnowledge: version >= 17,
      saleReturns: version >= 41,
      administration: version >= 70,
      taxes: version >= 72,
      buckets: ranges,
    );
    final rows = await db.rawQuery(query.sql, query.arguments);
    if (rows.length != ranges.length ||
        rows.any((row) => row['mismatch'] != 0)) {
      throw const AppError('m4InconsistentData');
    }
    return ReportProfitPage(
      currency: currency,
      zone: calendar.zone,
      index: page,
      pages: calendar.pages,
      buckets: List.unmodifiable([
        for (var i = 0; i < ranges.length; i++)
          ReportProfitBucket(
            range: ranges[i],
            salesMinor: _reportInt(rows[i], 'revenue'),
            costMicros: _headerCost(rows[i]),
            writeDownMicros: _writeDown(rows[i]),
            coverage: _costCoverage(
              rows[i],
              hasActivity: _hasSalesActivity(rows[i]),
            ),
          ),
      ]),
    );
  }

  /// Shared frozen read for exports; never opens another coordinator lease.
  static Future<ReportSummary> summaryDatabase(
    DatabaseExecutor db,
    ReportFilter filter,
    String today,
  ) async {
    if (filter.start.milliseconds >= filter.end.milliseconds) {
      throw ArgumentError('Invalid report period');
    }
    final version =
        (await db.rawQuery('PRAGMA user_version')).single.values.single as int;
    final modern = version >= 14, costKnowledge = version >= 17;
    final settings = (await db.query('store_settings', where: 'id=1')).single;
    final currency = CurrencyPolicy.forCode(
      settings['currency_code'] as String,
    );
    final periodArgs = [
      filter.start.milliseconds,
      filter.end.milliseconds,
      if (filter.customerId != null) filter.customerId!.value,
    ];
    final salesQuery = reportSalesTotalsQuery(
      filter,
      currency,
      costKnowledge: costKnowledge,
      saleReturns: version >= 41,
      administration: version >= 70,
      taxes: version >= 72,
    );
    final sales = (await db.rawQuery(
      salesQuery.sql,
      salesQuery.arguments,
    )).single;
    final paymentCustomer = filter.customerId == null
        ? ''
        : 'AND p.customer_id=?';
    final refundCustomer = filter.customerId == null
        ? ''
        : 'AND s.customer_id=?';
    final payments = (await db.rawQuery(
      '''WITH events AS (
      SELECT CASE p.kind WHEN 'receipt' THEN p.amount_rupiah ELSE -p.amount_rupiah END AS amount,
        $_paymentOrigin AS origin,p.currency_code,p.currency_scale FROM payments p
        WHERE p.kind IN ('receipt','reversal') AND p.created_at>=? AND p.created_at<? $paymentCustomer
      ${version >= 42 ? '''UNION ALL SELECT -f.amount_minor,'sale_refund',s.currency_code,s.currency_scale
        FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
        JOIN sale_transactions s ON s.id=r.sale_transaction_id
        WHERE f.created_at>=? AND f.created_at<? $refundCustomer''' : ''})
      SELECT ${exactSqlSum('amount', 'amount')},
        ${exactSqlSum('checkout', "CASE WHEN origin='checkout' THEN amount END")},
        ${exactSqlSum('repayment', "CASE WHEN origin='repayment' THEN amount END")},
        ${exactSqlSum('unknown', "CASE WHEN origin='unknown' THEN amount END")},
        ${exactSqlSum('refunds', "CASE WHEN origin='sale_refund' THEN amount END")},
        COALESCE(SUM(currency_code<>? OR currency_scale<>?),0) AS mismatch FROM events''',
      [
        ...periodArgs,
        if (version >= 42) ...periodArgs,
        currency.code,
        currency.scale,
      ],
    )).single;
    final debt = (await db.rawQuery(
      '''WITH debts AS (${CashierStore.debtSqlFor(version)})
      SELECT ${exactSqlSum('balance', 'outstanding')},
      COALESCE(SUM(currency_code<>? OR currency_scale<>? OR outstanding<0),0) AS mismatch
      FROM debts ${filter.customerId == null ? '' : 'WHERE customer_id=?'}''',
      [
        currency.code,
        currency.scale,
        if (filter.customerId != null) filter.customerId!.value,
      ],
    )).single;
    final inventory = (await db.rawQuery(
      '''SELECT COUNT(*) AS products,
      ${exactSqlSum('quantity', modern ? 'CASE WHEN stock_tracking_enabled=1 THEN stock_quantity END' : 'stock_quantity')},
      ${exactSqlSum('value', 'inventory_value_micros')},
      ${costKnowledge ? 'COALESCE(SUM(stock_tracking_enabled=1 AND cost_complete=0),0)' : '0'} AS incomplete,
      ${modern ? 'COALESCE(SUM(stock_tracking_enabled=0),0)' : '0'} AS untracked,
      COALESCE(SUM(currency_code<>? OR currency_scale<>?),0) AS mismatch FROM products''',
      [currency.code, currency.scale],
    )).single;
    final expired = (await db.rawQuery(
      '''SELECT ${exactSqlSum('quantity', 'b.remaining_quantity')}
      FROM stock_batches b JOIN products p ON p.id=b.product_id
      WHERE p.expiry_enabled=1 AND b.expiry_date<=?''',
      [today],
    )).single;
    if ([sales, payments, debt, inventory].any((r) => r['mismatch'] != 0)) {
      throw const AppError('m4InconsistentData');
    }
    return ReportSummary(
      paymentFees: version >= 70
          ? await paymentFeeSummaryOn(
              db,
              filter,
              currency,
              refundFeesTracked: version >= 71,
            )
          : null,
      currency: currency,
      salesMinor: _reportInt(sales, 'revenue'),
      costMicros: _headerCost(sales),
      coverage: _costCoverage(sales, hasActivity: _hasSalesActivity(sales)),
      writeDownMicros: _writeDown(sales),
      incompleteSaleEvents: sales['incomplete'] as int,
      saleCount: sales['sales'] as int,
      returnCount: sales['returns'] as int,
      paymentsMinor: _reportInt(payments, 'amount'),
      checkoutPaymentsMinor: _reportInt(payments, 'checkout'),
      repaymentsMinor: _reportInt(payments, 'repayment'),
      unknownPaymentsMinor: _reportInt(payments, 'unknown'),
      refundsMinor: _reportInt(payments, 'refunds'),
      receivablesMinor: _reportInt(debt, 'balance'),
      inventoryQuantity: _reportInt(inventory, 'quantity'),
      inventoryMicros: inventory['incomplete'] == 0
          ? _reportInt(inventory, 'value')
          : null,
      incompleteInventoryProducts: inventory['incomplete'] as int,
      expiredQuantity: _reportInt(expired, 'quantity'),
      productCount: inventory['products'] as int,
      untrackedProductCount: inventory['untracked'] as int,
    );
  }

  /// Financial facts have independent posting dates. An internal payment
  /// reversal removes the collection but keeps its original estimated expense.
  static Future<PaymentFeeSummary> paymentFeeSummaryOn(
    DatabaseExecutor db,
    ReportFilter filter,
    CurrencyPolicy currency, {
    required bool refundFeesTracked,
  }) async {
    final args = [
      filter.start.milliseconds,
      filter.end.milliseconds,
      currency.code,
      if (filter.customerId != null) filter.customerId!.value,
    ];
    String applies(String date, String source) =>
        "$date>=? AND $date<? AND $source.currency_code=?${filter.customerId == null ? '' : ' AND $source.customer_id=?'}";
    final rows = await db.rawQuery(
      """
      WITH activity AS (
        SELECT e.method_id AS id,e.method_name AS name,e.amount_minor AS gross,
          COALESCE(e.fee_minor,0) AS fee,CASE WHEN e.fee_minor IS NULL THEN e.amount_minor ELSE 0 END AS unknown,
          0 AS reversed,0 AS refunded,0 AS refund_fee,0 AS unknown_refund_fee
        FROM payments p JOIN payment_events e ON e.payment_id=p.id WHERE ${applies('p.created_at', 'p')}
        UNION ALL
        SELECT e.method_id,e.method_name,0,0,0,e.amount_minor,0,0,0
        FROM payments p JOIN payment_events e ON e.payment_id=p.reverses_payment_id
        WHERE ${applies('p.created_at', 'p')}
        UNION ALL
        SELECT ${RefundFacts.methodId(refundFeesTracked)},${RefundFacts.methodName(refundFeesTracked)},
          0,0,0,0,f.amount_minor,
          ${refundFeesTracked ? 'COALESCE(o.amount_minor,0),o.amount_minor IS NULL' : '0,0'}
        FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
        JOIN sale_transactions s ON s.id=r.sale_transaction_id
        LEFT JOIN payment_refund_sources x ON x.refund_id=f.id
        LEFT JOIN payment_events e ON e.payment_id=x.payment_id AND e.ordinal=x.ordinal
        ${refundFeesTracked ? '''LEFT JOIN refund_instruments d ON d.refund_id=f.id
        LEFT JOIN refund_fee_observations o ON o.refund_id=f.id AND o.revision=(
          SELECT MAX(v.revision) FROM refund_fee_observations v WHERE v.refund_id=f.id
        )''' : ''}
        WHERE ${applies('f.created_at', 's')}
      )
      SELECT id,name,${['gross', 'fee', 'unknown', 'reversed', 'refunded', 'refund_fee', 'unknown_refund_fee'].map((column) => exactSqlSum(column, column)).join(',')}
      FROM activity
      GROUP BY id,name ORDER BY name COLLATE NOCASE,id COLLATE BINARY
    """,
      [...args, ...args, ...args],
    );
    final taxes =
        (Sqflite.firstIntValue(await db.rawQuery('PRAGMA user_version')) ??
            0) >=
        72;
    final netAdmin = taxes
        ? "($_adminSale-COALESCE((SELECT included FROM sale_taxes WHERE sale_transaction_id=s.id AND component='admin'),0))"
        : _adminSale;
    final returnedAdmin = taxes
        ? "(a.amount_minor-COALESCE((SELECT included FROM return_taxes WHERE sale_return_id=r.id AND component='admin'),0))"
        : 'a.amount_minor';
    final administration = (await db.rawQuery(
      """
      WITH charges AS (
        SELECT $netAdmin AS charged,0 AS reduced FROM sale_transactions s
        WHERE ${applies('s.created_at', 's')} AND EXISTS(SELECT 1 FROM administration_charges WHERE sale_transaction_id=s.id)
        UNION ALL
        SELECT 0,$netAdmin FROM sale_transaction_reversals r
        JOIN sale_transactions s ON s.id=r.sale_transaction_id
        WHERE ${applies('r.created_at', 's')} AND EXISTS(SELECT 1 FROM administration_charges WHERE sale_transaction_id=s.id)
        UNION ALL
        SELECT 0,$returnedAdmin FROM sale_returns r JOIN sale_transactions s ON s.id=r.sale_transaction_id
        JOIN administration_returns a ON a.sale_return_id=r.id
        WHERE ${applies('r.created_at', 's')}
      )
      SELECT ${exactSqlSum('charged', 'charged')},${exactSqlSum('reduced', 'reduced')} FROM charges
    """,
      [...args, ...args, ...args],
    )).single;
    return PaymentFeeSummary(
      _reportInt(administration, 'charged'),
      _reportInt(administration, 'reduced'),
      [
        for (final row in rows)
          PaymentMethodTotal(
            id: row['id'] as String?,
            name: row['name'] as String? ?? '',
            gross: _reportInt(row, 'gross'),
            estimatedFee: _reportInt(row, 'fee'),
            unknownGross: _reportInt(row, 'unknown'),
            refunds: _reportInt(row, 'refunded'),
            reversals: _reportInt(row, 'reversed'),
            confirmedRefundFees: _reportInt(row, 'refund_fee'),
            unknownRefundFees: _reportInt(row, 'unknown_refund_fee'),
          ),
      ],
      refundFeesTracked: refundFeesTracked,
    );
  }

  /// Whole-dataset checks diagnose drift; they never "fix" immutable records.
  Future<ReconciliationResult> reconcile() => database.read((db) async {
    await authorize?.call(db);
    final result = await reconcileDatabase(db);
    await authorize?.call(db);
    return result;
  });

  /// Also validates a private restore staging connection before promotion.
  /// This does not grant a public caller access to protected report reads.
  static Future<ReconciliationResult> reconcileDatabase(
    DatabaseExecutor db,
  ) async {
    final version =
        (await db.rawQuery('PRAGMA user_version')).single.values.single as int;
    final modern = version >= 14, costKnowledge = version >= 17;
    final queries = <String, String>{
      'm4StockCheck':
          '''SELECT COUNT(*) AS n FROM products p WHERE (${modern ? 'p.stock_tracking_enabled=1 AND ' : ''}(p.stock_quantity<>
        COALESCE((SELECT SUM(h.quantity_delta) FROM stock_history h WHERE h.product_id=p.id),0)
        OR p.stock_quantity<>COALESCE((SELECT SUM(b.remaining_quantity) FROM stock_batches b WHERE b.product_id=p.id),0)))
        ${modern ? '''OR (p.stock_tracking_enabled=0 AND (p.stock_quantity<>999 OR p.inventory_value_micros<>0
          OR (${costKnowledge ? 'p.cost_complete=1 AND ' : ''}(typeof(p.reference_cost_micros)<>'integer' OR p.reference_cost_micros<0))
          ${costKnowledge ? 'OR (p.cost_complete=0 AND p.reference_cost_micros IS NOT NULL)' : ''}
          OR EXISTS(SELECT 1 FROM stock_batches b WHERE b.product_id=p.id AND b.remaining_quantity>0)))''' : ''}''',
      'm4ValueCheck':
          '''SELECT COUNT(*) AS n FROM products p WHERE ${modern ? 'p.stock_tracking_enabled=1 AND ' : ''}p.inventory_value_micros<>
        COALESCE((SELECT SUM(h.value_delta_micros) FROM stock_history h WHERE h.product_id=p.id),0)''',
      'm4SaleCheck':
          '''SELECT COUNT(*) AS n FROM sale_transactions s WHERE
        NOT EXISTS(SELECT 1 FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id)
        OR s.total_rupiah<>(SELECT COALESCE(SUM(i.total_rupiah),0) FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id)
          + ${version >= 70 ? _adminSale : '0'}
          + ${version >= 72 ? 'COALESCE((SELECT SUM(added) FROM sale_taxes WHERE sale_transaction_id=s.id),0)' : '0'}
        OR s.cost_micros<>(SELECT COALESCE(SUM(i.cost_micros),0) FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id)''',
      'm4BatchCheck':
          '''SELECT COUNT(*) AS n FROM sale_transaction_items i WHERE ${modern ? 'i.stock_tracking_snapshot=1 AND ' : ''}i.quantity<>
        (SELECT COALESCE(SUM(a.quantity),0) FROM sale_batch_allocations a WHERE a.sale_transaction_item_id=i.id)''',
      'm4PaymentCheck':
          '''SELECT COUNT(*) AS n FROM payments p WHERE p.amount_rupiah<>
        (SELECT COALESCE(SUM(a.amount_rupiah),0) FROM payment_allocations a WHERE a.payment_id=p.id)
        OR (p.kind='reversal' AND EXISTS(SELECT 1 FROM payment_allocations a WHERE a.payment_id=p.id
          AND NOT EXISTS(SELECT 1 FROM payment_allocations o WHERE o.payment_id=p.reverses_payment_id
            AND o.sale_transaction_id=a.sale_transaction_id AND o.amount_rupiah=a.amount_rupiah)))''',
      'm4DebtCheck':
          '''WITH debts AS (${CashierStore.debtSqlFor(version)}) SELECT COUNT(*) AS n FROM debts WHERE outstanding<0 OR outstanding>total_rupiah''',
      'm4ReturnCheck':
          '''SELECT COUNT(*) AS n FROM sale_transaction_reversals r WHERE
        EXISTS(SELECT 1 FROM sale_transaction_items i WHERE i.sale_transaction_id=r.sale_transaction_id
          AND ${modern ? 'i.stock_tracking_snapshot=1 AND ' : ''}(i.quantity<>(SELECT COALESCE(SUM(h.quantity_delta),0) FROM stock_history h
            WHERE h.sale_transaction_reversal_id=r.id AND h.product_id=i.product_id)
          OR i.cost_micros<>(SELECT COALESCE(SUM(h.value_delta_micros),0) FROM stock_history h
            WHERE h.sale_transaction_reversal_id=r.id AND h.product_id=i.product_id)))''',
    };
    if (costKnowledge) {
      queries['m53CostKnowledgeCheck'] =
          """SELECT COUNT(*) AS n FROM sale_transactions s
        WHERE s.cost_complete<>(NOT EXISTS(SELECT 1 FROM sale_transaction_items i
        WHERE i.sale_transaction_id=s.id AND i.cost_complete=0))""";
      queries['m53EmptyCostCheck'] = """SELECT COUNT(*) AS n FROM products
        WHERE stock_tracking_enabled=1 AND stock_quantity=0 AND cost_complete<>1""";
    }
    final values = <String, int>{};
    for (final query in queries.entries) {
      values[query.key] = (await db.rawQuery(query.value)).single['n'] as int;
    }
    if (version >= 71) {
      values['m513RefundFactsCheck'] = 0;
      for (final query in [
        ...RefundFacts.invalidSources(true),
        ...RefundFacts.invalidV71,
      ]) {
        if ((await db.rawQuery(query)).isNotEmpty) {
          values['m513RefundFactsCheck'] = 1;
          break;
        }
      }
    }
    final fk = (await db.rawQuery('PRAGMA foreign_key_check')).length;
    values['m4RelationsCheck'] = fk;
    return ReconciliationResult(values);
  }
}
