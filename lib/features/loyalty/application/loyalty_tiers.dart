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
    final days = <String>{};
    int? afterAt;
    String? afterId;
    // Page walks an index on the member's original sale time. Compute distinct
    // days in the configured zone, including DST, only during evaluation.
    while (true) {
      final rows = await db.rawQuery(
        '''SELECT s.id,s.created_at,s.total_rupiah-COALESCE(
          (SELECT SUM(r.net_minor) FROM sale_returns r WHERE r.sale_transaction_id=s.id),0) AS net
          FROM (${CashierStore.debtSqlFor(69)}) s
          WHERE s.customer_id=? AND s.created_at BETWEEN ? AND ?
          AND s.outstanding=0
          AND s.currency_code=(SELECT currency_code FROM store_settings WHERE id=1)
          ${afterAt == null ? '' : 'AND (s.created_at,s.id)>(?,?)'}
          ORDER BY s.created_at,s.id LIMIT 200''',
        [
          member,
          start,
          at,
          if (afterAt != null) ...[afterAt, afterId],
        ],
      );
      for (final row in rows) {
        final net = row['net'] as int;
        if (net <= 0) continue;
        spent += BigInt.from(net);
        sales++;
        final bought = local(row['created_at'] as int, zone);
        days.add('${bought.year}-${bought.month}-${bought.day}');
      }
      if (rows.length < 200) break;
      afterAt = rows.last['created_at'] as int;
      afterId = rows.last['id'] as String;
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
    if (!persist &&
        sameRules &&
        at >= (previous!['evaluated_at'] as int) &&
        at < (previous['current_until'] as int)) {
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
    final totals = await activity(db, rules, member, at, zone);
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
