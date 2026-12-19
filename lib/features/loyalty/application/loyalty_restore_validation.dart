import '../../tax/application/tax_revenue.dart';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../cashier/application/cashier_store.dart';
import '../../cashier/domain/sale_unit_returns.dart';
import '../../pricing/domain/pricing_sale_facts.dart';
import '../domain/loyalty_models.dart';

/// Validate cached balances and contractual links before a restored database
/// can replace the live workspace. Historical expiry is checked from its lot.
abstract final class LoyaltyRestoreValidation {
  static const invalid = FormatException('backupLoyaltyInvalid');

  static Future<void> validate(DatabaseExecutor db) async {
    final versions = await db.query('loyalty_programs', orderBy: 'revision');
    var expected = 1;
    for (final row in versions) {
      try {
        if (row['revision'] != expected++) throw invalid;
        final program = LoyaltyProgram.fromJson(
          row['revision'] as int,
          jsonDecode(row['definition'] as String) as Map<String, dynamic>,
        );
        program.points.validate();
        program.tiers.validate();
      } catch (_) {
        throw invalid;
      }
    }
    for (final query in [
      '''SELECT 1 FROM loyalty_accounts a WHERE a.balance<>COALESCE(
        (SELECT SUM(e.points) FROM loyalty_ledger e WHERE e.member_id=a.member_id),0)
        OR MAX(0,a.balance)<>COALESCE((SELECT SUM(l.remaining) FROM loyalty_lots l
          WHERE l.member_id=a.member_id AND l.remaining>0),0) LIMIT 1''',
      '''SELECT 1 FROM loyalty_ledger e
        LEFT JOIN loyalty_accounts a ON a.member_id=e.member_id
        LEFT JOIN loyalty_lots l ON l.id=e.lot_id
        LEFT JOIN loyalty_lots source ON source.id=e.source_lot_id
        LEFT JOIN loyalty_sales s ON s.sale_transaction_id=e.sale_transaction_id
        WHERE a.member_id IS NULL OR (l.id IS NOT NULL AND l.member_id<>e.member_id)
          OR (s.sale_transaction_id IS NOT NULL AND s.member_id<>e.member_id)
          OR (e.kind IN ('earn','restore') AND (e.points<=0 OR e.lot_delta<0 OR e.lot_delta>e.points))
          OR (e.kind='restore' AND (source.member_id IS NOT e.member_id OR
            (l.id IS NOT NULL AND l.expires_at IS NOT source.expires_at)))
          OR (e.kind IN ('expiry','redeem') AND
            (e.points>=0 OR e.lot_delta<>e.points OR e.lot_id IS NULL))
          OR (e.kind='reverse' AND (e.points>=0 OR e.lot_delta NOT IN (0,e.points)))
          OR (e.kind='offset' AND (e.points<>0 OR e.offset_points<=0 OR e.lot_delta<>0 OR e.lot_id IS NULL))
          OR (e.kind<>'offset' AND e.offset_points<>0)
          OR (e.kind='adjust' AND (e.points=0 OR e.actor<>'owner' OR LENGTH(TRIM(COALESCE(e.reason,'')))=0))
          OR (e.kind IN ('earn','redeem','restore','reverse','offset') AND s.sale_transaction_id IS NULL)
        LIMIT 1''',
      '''SELECT 1 FROM loyalty_ledger e WHERE e.kind='restore'
        GROUP BY e.sale_transaction_id,e.source_lot_id HAVING SUM(e.points)>
        COALESCE((SELECT -SUM(r.points) FROM loyalty_ledger r WHERE r.kind='redeem'
          AND r.sale_transaction_id=e.sale_transaction_id AND r.lot_id=e.source_lot_id),0)
        LIMIT 1''',
      '''SELECT 1 FROM loyalty_lots l WHERE l.remaining<>
        COALESCE((SELECT SUM(e.lot_delta) FROM loyalty_ledger e WHERE e.lot_id=l.id),0)
        OR COALESCE((SELECT SUM(e.offset_points+CASE WHEN e.kind='expiry' THEN e.points ELSE 0 END)
          FROM loyalty_ledger e WHERE e.lot_id=l.id),0)>0
        OR EXISTS(SELECT 1 FROM loyalty_ledger e WHERE e.lot_id=l.id AND e.kind='expiry'
          AND (l.expires_at IS NULL OR e.created_at<l.expires_at))
        LIMIT 1''',
      r'''SELECT 1 FROM loyalty_programs p,json_each(p.definition,'$.tiers.levels') j
        WHERE json_extract(j.value,'$.category') IS NOT NULL AND NOT EXISTS(
          SELECT 1 FROM pricing_categories c WHERE c.id=json_extract(j.value,'$.category')) LIMIT 1''',
      '''SELECT 1 FROM loyalty_sales l JOIN sale_transactions s ON s.id=l.sale_transaction_id
        LEFT JOIN loyalty_sale_progress p ON p.sale_transaction_id=l.sale_transaction_id
        WHERE s.customer_id IS NOT l.member_id OR p.sale_transaction_id IS NULL
        OR p.restored>l.redeemed OR p.awarded>l.initial_points
        OR l.redeemed<>COALESCE((SELECT -SUM(e.points) FROM loyalty_ledger e
          WHERE e.sale_transaction_id=l.sale_transaction_id AND e.kind='redeem'),0)
        OR p.restored<>COALESCE((SELECT SUM(e.points) FROM loyalty_ledger e
          WHERE e.sale_transaction_id=l.sale_transaction_id AND e.kind='restore'),0)
        OR p.awarded<>COALESCE((SELECT SUM(CASE WHEN e.kind='offset' THEN -e.offset_points ELSE e.points END)
          FROM loyalty_ledger e WHERE e.sale_transaction_id=l.sale_transaction_id
          AND e.kind IN ('earn','reverse','offset')),0)
        LIMIT 1''',
    ]) {
      if ((await db.rawQuery(query)).isNotEmpty) throw invalid;
    }

    String? after;
    final taxRevenue = await TaxRevenue.onDatabase(db);
    while (true) {
      final rows = await db.rawQuery(
        '''SELECT l.*,(SELECT COALESCE(SUM(${taxRevenue.sold}),0) FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id) AS total_rupiah,v.definition,
        s.outstanding,EXISTS(SELECT 1 FROM sale_transaction_reversals r
          WHERE r.sale_transaction_id=s.id) AS cancelled,p.awarded,p.restored
        FROM loyalty_sales l JOIN (${CashierStore.saleBalancesSqlFor(69)}) s
          ON s.id=l.sale_transaction_id
        JOIN loyalty_programs v ON v.revision=l.revision
        JOIN loyalty_sale_progress p ON p.sale_transaction_id=s.id
        WHERE l.sale_transaction_id>? ORDER BY l.sale_transaction_id LIMIT 100''',
        [after ?? ''],
      );
      for (final row in rows) {
        await _sale(db, row);
      }
      if (rows.length < 100) break;
      after = rows.last['sale_transaction_id'] as String;
    }
  }

  static Future<void> _sale(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final sale = row['sale_transaction_id'] as String;
    final rule = LoyaltyProgram.fromJson(
      row['revision'] as int,
      jsonDecode(row['definition'] as String) as Map<String, dynamic>,
    ).points;
    final total = row['total_rupiah'] as int;
    final step = row['earn_step'] as int, rate = row['earn_rate'] as int;
    final multiplier = row['multiplier'] as int,
        redeemed = row['redeemed'] as int;
    if (step != (rule.enabled ? rule.step : 0) ||
        rate != (rule.enabled ? rule.earn : 0) ||
        earnedPoints(total, step, rate, multiplier) != row['initial_points'] ||
        BigInt.from(redeemed) * BigInt.from(rule.value) !=
            BigInt.from(row['discount_minor'] as int)) {
      throw invalid;
    }
    final allocations = await db.rawQuery(
      r'''SELECT
      json_extract(a.value,'$.loyaltyStart') AS start,
      COALESCE(json_extract(a.value,'$.loyaltyDiscount'),0) AS discount,
      COALESCE(json_extract(a.value,'$.loyaltyPoints'),0) AS points
      FROM sale_transaction_items i,json_each(i.adaptive_price_json,'$.allocations') a
      WHERE i.sale_transaction_id=? ORDER BY start''',
      [sale],
    );
    var index = 0;
    var discount = BigInt.zero;
    for (final part in allocations) {
      final money = part['discount'] as int, points = part['points'] as int;
      if (money < 0 ||
          points < 0 ||
          (points > 0 && (part['start'] != index || money == 0))) {
        throw invalid;
      }
      index += points;
      discount += BigInt.from(money);
    }
    if (index != redeemed ||
        discount != BigInt.from(row['discount_minor'] as int)) {
      throw invalid;
    }
    final returns = await db.query(
      'sale_returns',
      where: 'sale_transaction_id=?',
      whereArgs: [sale],
    );
    final revenue = await TaxRevenue.onDatabase(db);
    var returned = revenue.enabled
        ? -Sqflite.firstIntValue(
            await db.rawQuery(
              "SELECT COALESCE(SUM(included),0) FROM return_taxes WHERE sale_transaction_id=? AND component<>'admin'",
              [sale],
            ),
          )!
        : 0;
    final pointRanges = <LoyaltyPointRange>[];
    for (final doc in returns) {
      final actual = <LoyaltyPointRange>[];
      final items = await db.rawQuery(
        '''SELECT i.adaptive_price_json,r.returned_before,r.quantity,r.unit_ranges_json,r.net_minor
        FROM sale_return_items r JOIN sale_transaction_items i ON i.id=r.sale_transaction_item_id
        WHERE r.sale_return_id=? ORDER BY r.sale_transaction_item_id''',
        [doc['id']],
      );
      for (final item in items) {
        returned += item['net_minor'] as int;
        final start = item['returned_before'] as int;
        final savedRanges = item['unit_ranges_json'] as String?;
        final ranges = savedRanges == null
            ? [(start: start, end: start + (item['quantity'] as int))]
            : SaleUnitReturns.decode(savedRanges);
        for (final part in ranges) {
          actual.addAll(
            adaptiveReturnPoints(
              item['adaptive_price_json'] as String?,
              part.start,
              part.end - part.start,
            ),
          );
        }
      }
      final points = actual.fold<int>(
        0,
        (n, part) => n + part.end - part.start,
      );
      if (points != doc['loyalty_points'] ||
          (actual.isEmpty ? null : SaleUnitReturns.encode(actual)) !=
              doc['loyalty_ranges']) {
        throw invalid;
      }
      pointRanges.addAll(actual);
    }
    final cancelled = row['cancelled'] == 1;
    final awarded = cancelled || row['outstanding'] != 0
        ? 0
        : earnedPoints(total - returned, step, rate, multiplier);
    final restored = cancelled
        ? redeemed
        : pointRanges.fold<int>(0, (n, part) => n + part.end - part.start);
    if (awarded != row['awarded'] || restored != row['restored']) throw invalid;
  }
}
