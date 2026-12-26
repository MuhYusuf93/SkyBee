import '../../tax/application/tax_revenue.dart';
import 'dart:convert';
import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/domain/value_types.dart';
import '../../cashier/application/cashier_store.dart';
import '../../pricing/domain/pricing_models.dart';
import '../domain/loyalty_models.dart';

typedef TierStatus = ({
  LoyaltyTier? tier,
  TierActivity activity,
  int? graceUntil,
  int nextCheck,
});

/// Evaluates age in the store calendar. The cache is scoped to a member,
/// rule definition, store zone, and next boundary. Posting invalidates only
/// the affected members and records transitions in its own transaction.
abstract final class LoyaltyTiers {
  static tz.TZDateTime local(int at, String zone) => tz.TZDateTime.from(
    DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
    tz.getLocation(zone),
  );

  static tz.TZDateTime monthBoundary(tz.TZDateTime day, int months) {
    final last = tz.TZDateTime(
      day.location,
      day.year,
      day.month + months + 1,
      0,
    );
    return tz.TZDateTime(
      day.location,
      last.year,
      last.month,
      math.min(day.day, last.day),
    );
  }

  static Future<TierActivity> activity(
    DatabaseExecutor db,
    TierRules rules,
    String member,
    int at,
    String zone,
  ) async {
    final day = local(at, zone);
    final lower = switch (rules.period) {
      TierPeriod.lifetime => 0,
      TierPeriod.rolling => monthBoundary(
        day,
        -rules.months,
      ).millisecondsSinceEpoch,
      TierPeriod.calendarMonth => tz.TZDateTime(
        day.location,
        day.year,
        day.month,
      ).millisecondsSinceEpoch,
      TierPeriod.calendarYear => tz.TZDateTime(
        day.location,
        day.year,
      ).millisecondsSinceEpoch,
    };
    final start = math.max(lower, rules.history ? 0 : rules.start);
    var spent = BigInt.zero;
    var sales = 0;
    final days = <int>{};
    int? afterAt;
    String? afterId;
    var pageSize = 200;
    // Page walks an index on the member's original sale time. Compute distinct
    // days in the configured zone, including DST, only during evaluation.
    final taxRevenue = await TaxRevenue.onDatabase(db);
    while (true) {
      final rows = await db.rawQuery(
        '''SELECT s.id,s.created_at,(SELECT COALESCE(SUM(${taxRevenue.sold}),0) FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id)-COALESCE(
          (SELECT SUM(${taxRevenue.returned}) FROM sale_returns r JOIN sale_return_items i ON i.sale_return_id=r.id WHERE r.sale_transaction_id=s.id),0) AS net
          FROM (${CashierStore.debtSqlFor(69)}) s
          WHERE s.customer_id=? AND s.created_at BETWEEN ? AND ?
          AND s.outstanding=0
          AND s.currency_code=(SELECT currency_code FROM store_settings WHERE id=1)
          ${afterAt == null ? '' : 'AND (s.created_at,s.id)>(?,?)'}
          ORDER BY s.created_at,s.id LIMIT ?''',
        [
          member,
          start,
          at,
          if (afterAt != null) ...[afterAt, afterId],
          pageSize,
        ],
      );
      for (final row in rows) {
        final net = row['net'] as int;
        if (net <= 0) continue;
        spent += BigInt.from(net);
        sales++;
        final bought = local(row['created_at'] as int, zone);
        // Keep distinct civil dates even across a clock change that moves a
        // timestamp to the previous local date, without allocating strings.
        days.add(bought.year * 512 + bought.month * 32 + bought.day);
      }
      if (rows.length < pageSize) break;
      afterAt = rows.last['created_at'] as int;
      afterId = rows.last['id'] as String;
      // Most histories fit the first page. A longer history uses bounded
      // wider pages to reduce platform round trips within the same snapshot.
      pageSize = 400;
    }
    return (
      spent: pricingInteger(
        spent > BigInt.from(Money.maxAmountMinor)
            ? BigInt.from(Money.maxAmountMinor)
            : spent,
      ),
      sales: sales,
      days: days.length,
    );
  }

  static Future<TierActivity> _addCheckout(
    DatabaseExecutor db,
    Map<String, Object?> prior,
    String member,
    String sale,
    tz.TZDateTime day,
    TierRules rules,
    int net,
  ) async {
    final old = (
      spent: prior['spent'] as int,
      sales: prior['sales'] as int,
      days: prior['days'] as int,
    );
    if (net == 0) return old;
    final midnight = tz.TZDateTime(day.location, day.year, day.month, day.day);
    final floor = math.max(
      midnight.millisecondsSinceEpoch,
      rules.history ? 0 : rules.start,
    );
    final taxRevenue = await TaxRevenue.onDatabase(db);
    final visited = (await db.rawQuery(
      '''SELECT 1 FROM (${CashierStore.debtSqlFor(69)}) s
      WHERE s.customer_id=? AND s.created_at BETWEEN ? AND ?
        AND s.id<>? AND s.outstanding=0
        AND s.currency_code=(SELECT currency_code FROM store_settings WHERE id=1)
        AND (SELECT COALESCE(SUM(${taxRevenue.sold}),0) FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id)>COALESCE((SELECT SUM(${taxRevenue.returned}) FROM sale_returns r JOIN sale_return_items i ON i.sale_return_id=r.id
          WHERE r.sale_transaction_id=s.id),0)
      LIMIT 1''',
      [member, floor, day.millisecondsSinceEpoch, sale],
    )).isNotEmpty;
    final spent = BigInt.from(old.spent) + BigInt.from(net);
    final capped = spent > BigInt.from(Money.maxAmountMinor)
        ? Money.maxAmountMinor
        : spent.toInt();
    return (
      spent: capped,
      sales: old.sales + 1,
      days: old.days + (visited ? 0 : 1),
    );
  }

  static Future<TierStatus> evaluate(
    DatabaseExecutor db,
    LoyaltyProgram program,
    String member,
    int at,
    String zone, {
    bool persist = false,
    bool correction = false,
    String reason = 'period',
    String? sale,
    int? newSaleNet,
  }) async {
    final rules = program.tiers;
    final day = local(at, zone);
    final nextCheck = tz.TZDateTime(
      day.location,
      day.year,
      day.month,
      day.day + 1,
    ).millisecondsSinceEpoch;
    if (!rules.enabled) {
      return (
        tier: null,
        activity: (spent: 0, sales: 0, days: 0),
        graceUntil: null,
        nextCheck: nextCheck,
      );
    }
    final version = jsonEncode([zone, rules.toJson()]);
    final previous = (await db.query(
      'loyalty_tier_state',
      where: 'member_id=?',
      whereArgs: [member],
    )).firstOrNull;
    final sameRules = previous?['version_key'] == version;
    LoyaltyTier? find(Object? id) =>
        rules.levels.where((tier) => tier.id == id).firstOrNull;
    final old = find(previous?['tier_id']);
    final warm =
        sameRules &&
        at >= (previous!['evaluated_at'] as int) &&
        at < (previous['current_until'] as int);
    if (sale == null && warm) {
      return (
        tier: old,
        graceUntil: previous['grace_until'] as int?,
        nextCheck: previous['current_until'] as int,
        activity: (
          spent: previous['spent'] as int,
          sales: previous['sales'] as int,
          days: previous['days'] as int,
        ),
      );
    }
    // The cache already includes every prior transaction on the current
    // calendar day. A newly committed checkout can only add one positive
    // purchase. Corrections, settlement and cold evaluations rebuild it.
    final totals = newSaleNet != null && warm
        ? await _addCheckout(
            db,
            previous,
            member,
            sale!,
            day,
            rules,
            newSaleNet,
          )
        : await activity(db, rules, member, at, zone);
    var tier = rules.highest(totals);
    int? grace;
    if (!correction &&
        sameRules &&
        old != null &&
        rules.graceDays > 0 &&
        (tier == null ||
            rules.levels.indexOf(old) > rules.levels.indexOf(tier))) {
      grace = previous!['grace_until'] as int?;
      if (grace == null) {
        // A store can be closed across several boundaries. Find the first
        // calendar day on which the previously earned tier stopped qualifying.
        final prior = local(previous['evaluated_at'] as int, zone);
        var low =
            DateTime.utc(
              prior.year,
              prior.month,
              prior.day,
            ).millisecondsSinceEpoch ~/
            86400000;
        var high =
            DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
            86400000;
        while (high - low > 1) {
          final mid = (high + low) ~/ 2;
          final date = DateTime.fromMillisecondsSinceEpoch(
            mid * 86400000,
            isUtc: true,
          );
          final end =
              tz.TZDateTime(
                day.location,
                date.year,
                date.month,
                date.day + 1,
              ).millisecondsSinceEpoch -
              1;
          if (old.qualifies(await activity(db, rules, member, end, zone))) {
            low = mid;
          } else {
            high = mid;
          }
        }
        final loss = DateTime.fromMillisecondsSinceEpoch(
          high * 86400000,
          isUtc: true,
        );
        grace = tz.TZDateTime(
          day.location,
          loss.year,
          loss.month,
          loss.day + rules.graceDays,
        ).millisecondsSinceEpoch;
      }
      if (grace > at) {
        tier = old;
      } else {
        grace = null;
      }
    }
    if (persist) {
      await db.insert('loyalty_tier_state', {
        'member_id': member,
        'version_key': version,
        'tier_id': tier?.id,
        'tier_name': tier?.name,
        'grace_until': grace,
        'evaluated_at': at,
        'current_until': nextCheck,
        'spent': totals.spent,
        'sales': totals.sales,
        'days': totals.days,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (previous?['tier_id'] != tier?.id ||
          previous?['grace_until'] != grace) {
        await db.insert('loyalty_tier_history', {
          'id': CashierStore.ids.next().value,
          'member_id': member,
          'revision': program.revision,
          'from_tier': previous?['tier_id'],
          'to_tier': tier?.id,
          'from_name': previous?['tier_name'],
          'to_name': tier?.name,
          'reason': reason,
          'grace_until': grace,
          'sale_transaction_id': sale,
          'created_at': at,
        });
      }
    }
    return (
      tier: tier,
      activity: totals,
      graceUntil: grace,
      nextCheck: nextCheck,
    );
  }
}
