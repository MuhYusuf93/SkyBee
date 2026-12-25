import 'package:sqflite/sqflite.dart';
import '../../../core/domain/value_types.dart' show checkedReportInteger;
import '../../../data/database/exact_sql_sum.dart';
import '../../reports/domain/report_models.dart';
import 'tax_store.dart';

/// Positive amounts at source, signed once in the projection. Receipt
/// payments, receivable collections and refund instruments are not events.
abstract final class TaxReport {
  static String _source(ReportFilter filter, List<Object?> args) {
    String branch(String kind) {
      final sale = kind == 'sale', ret = kind == 'return';
      final event = sale ? 's' : 'r', amount = ret ? 'b' : 'a';
      args.addAll([
        filter.start.milliseconds,
        filter.end.milliseconds,
        if (filter.customerId != null) filter.customerId!.value,
      ]);
      final noFacts = ret
          ? 'r.net_minor-COALESCE((SELECT amount_minor FROM administration_returns WHERE sale_return_id=r.id),0)'
          : 's.total_rupiah-COALESCE((SELECT amount_minor-rounding_minor FROM administration_charges WHERE sale_transaction_id=s.id),0)';
      return """SELECT $event.created_at AS at_ms,$event.id AS event_id,s.id AS sale_id,s.created_at AS sold_ms,
     s.currency_code AS currency,s.currency_scale AS scale,'$kind' AS direction,${sale ? 1 : -1} AS sign,
     COALESCE(a.component,'') AS component,COALESCE(a.revision,0) AS revision,
     COALESCE(json_extract(a.snapshot,'\$.rule.kind'),CASE WHEN s.tax_revision IS NULL THEN 'unknown' ELSE 'disabled' END) AS classification,
     COALESCE(json_extract(a.snapshot,'\$.rule.id'),'') AS rule_id,
     COALESCE(json_extract(a.snapshot,'\$.rule.from'),0) AS window_start,
     json_extract(a.snapshot,'\$.rule.label') AS label,json_extract(a.snapshot,'\$.rule.bps') AS bps,
     json_extract(a.snapshot,'\$.rule.n') AS numerator,json_extract(a.snapshot,'\$.rule.d') AS denominator,
     COALESCE($amount.basis-$amount.included,$noFacts) AS net,
     $amount.basis-$amount.included AS net_before_rounding,$amount.rounding AS rounding,
     COALESCE($amount.basis-$amount.included-$amount.rounding,$noFacts) AS proceeds,
     $amount.basis+$amount.added-$amount.rounding AS payable,
     $amount.dpp AS dpp,$amount.included AS included,$amount.added AS added
     FROM ${sale ? 'sale_transactions s' : '${ret ? 'sale_returns' : 'sale_transaction_reversals'} r JOIN sale_transactions s ON s.id=r.sale_transaction_id'}
     ${ret ? 'LEFT JOIN return_taxes b ON b.sale_return_id=r.id LEFT JOIN sale_taxes a ON a.sale_transaction_id=s.id AND a.component=b.component' : 'LEFT JOIN sale_taxes a ON a.sale_transaction_id=s.id'}
     WHERE $event.created_at>=? AND $event.created_at<? ${filter.customerId == null ? '' : 'AND s.customer_id=?'}""";
    }

    return "WITH events AS (${['sale', 'return', 'cancel'].map(branch).join(' UNION ALL ')}) ";
  }

  static Future<List<TaxRow>> summary(
    DatabaseExecutor db,
    ReportFilter filter,
  ) async {
    final args = <Object?>[];
    const fields = {
      'merchandise': "CASE WHEN component='admin' THEN 0 ELSE sign*net END",
      'admin': "CASE WHEN component='admin' THEN sign*net ELSE 0 END",
      'merchandise_before_rounding':
          "CASE WHEN component<>'admin' THEN sign*net_before_rounding END",
      'merchandise_rounding':
          "CASE WHEN component<>'admin' THEN sign*rounding END",
      'merchandise_proceeds':
          "CASE WHEN component<>'admin' THEN sign*proceeds ELSE 0 END",
      'admin_before_rounding':
          "CASE WHEN component='admin' THEN sign*net_before_rounding END",
      'admin_rounding': "CASE WHEN component='admin' THEN sign*rounding END",
      'admin_proceeds':
          "CASE WHEN component='admin' THEN sign*proceeds ELSE 0 END",
      'payable': 'sign*payable',
      'dpp': 'sign*dpp',
      'included': 'sign*included',
      'added': 'sign*added',
      'gross': 'CASE WHEN sign=1 THEN included+added ELSE 0 END',
      'corrections': 'CASE WHEN sign=-1 THEN included+added ELSE 0 END',
      'recorded': 'sign*(included+added)',
      'rounding': 'sign*rounding',
    };
    const group =
        'currency,scale,classification,revision,rule_id,window_start,label,bps,numerator,denominator';
    final sums = fields.entries
        .map(
          (entry) =>
              '${exactSqlSum(entry.key, entry.value)}, COUNT(${entry.value}) AS ${entry.key}_known',
        )
        .join(',');
    final rows = await db.rawQuery("""${_source(filter, args)}
    SELECT $group,$sums FROM events GROUP BY currency,scale,classification,revision,rule_id,window_start
    ORDER BY currency,classification,revision,rule_id,window_start""", args);
    return [
      for (final row in rows)
        {
          for (final key in group.split(',')) key: row[key],
          for (final key in fields.keys)
            key: row['${key}_known'] == 0
                ? null
                : checkedReportInteger(readExactSqlSum(row, key)),
        },
    ];
  }

  static Future<List<TaxRow>> page(
    DatabaseExecutor db,
    ReportFilter filter, {
    TaxRow? after,
    TaxRow? group,
  }) {
    final args = <Object?>[];
    final source = _source(filter, args);
    const fields = [
      'currency',
      'scale',
      'classification',
      'revision',
      'rule_id',
      'window_start',
    ];
    const keys = ['at_ms', 'event_id', 'direction', 'component'];
    return db.rawQuery(
      """$source SELECT * FROM events WHERE 1
     ${group == null ? '' : 'AND (${fields.join(',')})=(?,?,?,?,?,?)'}
     ${after == null ? '' : 'AND (${keys.join(',')})<(?,?,?,?)'}
     ORDER BY ${keys.join(' DESC,')} DESC LIMIT 50""",
      [
        ...args,
        if (group != null)
          for (final k in fields) group[k],
        if (after != null)
          for (final k in keys) after[k],
      ],
    );
  }

  static Map<String, Object?> csv(TaxRow r) {
    final sign = r['sign'] as int;
    String utc(String k) => DateTime.fromMillisecondsSinceEpoch(
      r[k] as int,
      isUtc: true,
    ).toIso8601String();
    return {
      'event_id': r['event_id'],
      'sale_id': r['sale_id'],
      'created_utc': utc('at_ms'),
      'original_utc': utc('sold_ms'),
      'currency': r['currency'],
      'scale': r['scale'],
      'kind': r['direction'],
      'name': r['label'],
      for (final key in [
        'classification',
        'rule_id',
        'revision',
        'window_start',
        'component',
        'bps',
        'numerator',
        'denominator',
      ])
        'tax_$key': r[key],
      for (final key in [
        'included',
        'added',
        'net',
        'dpp',
        'rounding',
        'net_before_rounding',
        'proceeds',
        'payable',
      ])
        if (r[key] case final int v) 'tax_${key}_minor': BigInt.from(sign * v),
      if (r['included'] case final int v)
        'amount_minor': BigInt.from(sign * (v + (r['added'] as int))),
    };
  }
}
