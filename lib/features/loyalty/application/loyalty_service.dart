import '../../tax/application/tax_revenue.dart';
import 'dart:convert';
import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../cashier/application/cashier_store.dart';
import '../../pricing/domain/adaptive_pricing_engine.dart';
import '../../pricing/domain/pricing_models.dart';
import '../domain/loyalty_models.dart';
import 'loyalty_tiers.dart';

final class LoyaltyMember {
  const LoyaltyMember(this.id, this.mode, this.tier, this.balance);
  final String id;
  final LoyaltyCategoryMode mode;
  final TierStatus? tier;
  final int balance;
  int get multiplier => tier?.tier?.multiplier ?? 100;
}

final class LoyaltyQuote {
  const LoyaltyQuote(
    this.program,
    this.member,
    this.requested,
    this.maximum,
    this.discount,
    this.price,
    this.blocked,
  );
  final LoyaltyProgram program;
  final LoyaltyMember? member;
  final int requested, maximum, discount;
  final PricingQuote? price;
  final bool blocked;

  Map<String, Object?> get facts => {
    'revision': program.revision,
    'member': member?.id,
    'tier': member?.tier?.tier?.id,
    'tierName': member?.tier?.tier?.name,
    'multiplier': member?.multiplier,
    'categorySource': member?.mode.name,
    'requested': requested,
    'discount': discount,
    if (requested > 0) 'blocked': blocked,
    if (requested > 0) 'balance': member?.balance,
  };
}

/// The checkout, return and settlement writers pass their own SQL transaction.
/// Quote calculations never post entries, even when they encounter expired lots.
abstract final class LoyaltyService {
  static Future<LoyaltyProgram> programOn(DatabaseExecutor db) async {
    final row = (await db.query(
      'loyalty_programs',
      orderBy: 'revision DESC',
      limit: 1,
    )).firstOrNull;
    return programFrom(row?['revision'] as int?, row?['definition'] as String?);
  }

  static LoyaltyProgram programFrom(int? revision, String? definition) =>
      revision == null || definition == null
      ? const LoyaltyProgram(0)
      : LoyaltyProgram.fromJson(
          revision,
          jsonDecode(definition) as Map<String, dynamic>,
        );

  static Future<int> balanceOn(
    DatabaseExecutor db,
    String member,
    int at,
  ) async => Sqflite.firstIntValue(
    await db.rawQuery(
      '''SELECT COALESCE((SELECT balance FROM loyalty_accounts WHERE member_id=?),0)
          - COALESCE((SELECT SUM(remaining) FROM loyalty_lots WHERE member_id=?
            AND remaining>0 AND (expires_at IS NULL)=0 AND expires_at<=?),0)''',
      [member, member, at],
    ),
  )!;

  static Future<LoyaltyMember?> memberOn(
    DatabaseExecutor db,
    LoyaltyProgram program,
    String? id,
    int at,
    String zone, {
    bool history = false,
  }) async {
    if (id == null) return null;
    final customer = (await db.query(
      'customers',
      columns: ['loyalty_category_mode'],
      where: 'id=? AND is_deleted=0',
      whereArgs: [id],
    )).firstOrNull;
    if (customer == null) return null;
    return LoyaltyMember(
      id,
      LoyaltyCategoryMode.values.byName(
        customer['loyalty_category_mode'] as String,
      ),
      program.tiers.enabled
          ? await LoyaltyTiers.evaluate(db, program, id, at, zone)
          : null,
      program.points.enabled || history ? await balanceOn(db, id, at) : 0,
    );
  }

  /// Retain each source allocation used by the margin guard and stock-unit
  /// returns. Monetary shares and whole points reconcile independently.
  static LoyaltyQuote quote(
    LoyaltyProgram program,
    LoyaltyMember? member,
    PricingQuote? price,
    int requested,
  ) {
    final rules = program.points;
    if (!rules.enabled || member == null || price == null) {
      return LoyaltyQuote(
        program,
        member,
        requested,
        0,
        0,
        price,
        requested > 0,
      );
    }
    final weights = <String, int>{
      for (final line in price.lines.values)
        if (line.item.choice != CartPriceChoice.retail && line.net > 0)
          line.item.sku: line.net,
    };
    final hasPromo = price.lines.values
        .expand((line) => line.allocations)
        .any(
          (part) =>
              part.source == AdaptivePriceSource.product ||
              part.source == AdaptivePriceSource.transaction ||
              part.source == AdaptivePriceSource.package,
        );
    final maximum = hasPromo && !rules.allowPromo
        ? 0
        : rules.maximum(priceSum(weights.values), member.balance);
    if (requested == 0 || requested < rules.minimum || requested > maximum) {
      return LoyaltyQuote(
        program,
        member,
        requested,
        maximum,
        0,
        price,
        requested > 0,
      );
    }
    final discount = priceMultiply(requested, rules.value);
    final discounts = allocatePrice(discount, weights);
    final points = allocatePrice(requested, discounts);
    final lines = <String, PricedItem>{};
    var start = 0;
    for (final entry in price.lines.entries) {
      final line = entry.value;
      final share = discounts[entry.key] ?? 0;
      if (share == 0) {
        lines[entry.key] = line;
        continue;
      }
      String key(int i) => i.toString().padLeft(4, '0');
      final shares = allocatePrice(share, {
        for (var i = 0; i < line.allocations.length; i++)
          key(i): line.allocations[i].net,
      });
      final units = allocatePrice(points[entry.key]!, shares);
      final parts = <PriceAllocation>[];
      for (var i = 0; i < line.allocations.length; i++) {
        final count = units[key(i)]!;
        parts.add(
          line.allocations[i].withRedemption(shares[key(i)]!, count, start),
        );
        start += count;
      }
      lines[entry.key] = PricedItem(line.item, line.baseline, parts);
    }
    return LoyaltyQuote(
      program,
      member,
      requested,
      maximum,
      discount,
      PricingQuote(lines, price.category, price.suggestions),
      false,
    );
  }

  static Future<int> _entry(
    Transaction db,
    String member,
    String operation,
    String kind,
    int points,
    int at, {
    String? sale,
    String? lot,
    String? sourceLot,
    int lotDelta = 0,
    int offset = 0,
    int? revision,
    String actor = 'system',
    String? reason,
  }) => db.insert('loyalty_ledger', {
    'id': CashierStore.ids.next().value,
    'member_id': member,
    'operation': operation,
    'kind': kind,
    'points': points,
    'created_at': at,
    'sale_transaction_id': sale,
    'lot_id': lot,
    'source_lot_id': sourceLot,
    'lot_delta': lotDelta,
    'offset_points': offset,
    'revision': revision,
    'actor': actor,
    'reason': reason,
  });

  static Future<void> expireOn(Transaction db, String member, int at) async {
    while (true) {
      final rows = await db.query(
        'loyalty_lots',
        where:
            'member_id=? AND remaining>0 AND (expires_at IS NULL)=0 AND expires_at<=?',
        whereArgs: [member, at],
        orderBy: 'expires_at,created_at,id',
        limit: 100,
      );
      for (final row in rows) {
        final id = row['id'] as String;
        final drop = -(row['remaining'] as int);
        await _entry(
          db,
          member,
          'expiry:$id',
          'expiry',
          drop,
          row['expires_at'] as int,
          sale: row['sale_transaction_id'] as String?,
          lot: id,
          lotDelta: drop,
        );
      }
      if (rows.length < 100) return;
    }
  }

  static Future<int> _postedBalance(DatabaseExecutor db, String member) async =>
      Sqflite.firstIntValue(
        await db.query(
          'loyalty_accounts',
          columns: ['balance'],
          where: 'member_id=?',
          whereArgs: [member],
        ),
      ) ??
      0;

  static Future<void> _credit(
    Transaction db,
    String member,
    String operation,
    String kind,
    int points,
    int at, {
    String? sale,
    int? expiry,
    String? sourceLot,
    int? revision,
    String actor = 'system',
    String? reason,
  }) async {
    if (points <= 0) return;
    final expired = expiry != null && expiry <= at;
    final balance = await _postedBalance(db, member);
    final free = expired
        ? points
        : math.max<int>(0, points + math.min<int>(0, balance));
    final String? lot;
    if (free > 0) {
      lot = CashierStore.ids.next().value;
      await db.insert('loyalty_lots', {
        'id': lot,
        'member_id': member,
        'created_at': at,
        'expires_at': expiry,
        'sale_transaction_id': kind == 'earn' ? sale : null,
        'remaining': 0,
      });
    } else {
      lot = null;
    }
    await _entry(
      db,
      member,
      operation,
      kind,
      points,
      at,
      sale: sale,
      lot: lot,
      sourceLot: sourceLot,
      lotDelta: free,
      revision: revision,
      actor: actor,
      reason: reason,
    );
    if (expired) {
      await _entry(
        db,
        member,
        'expiry:$lot',
        'expiry',
        -free,
        at,
        sale: sale,
        lot: lot,
        lotDelta: -free,
        revision: revision,
      );
    }
  }

  static Future<void> _debit(
    Transaction db,
    String member,
    String operation,
    String kind,
    int points,
    int at, {
    String? sale,
    int? revision,
    bool deficit = false,
    String actor = 'system',
    String? reason,
    bool preferOriginal = false,
  }) async {
    if (points <= 0) return;
    var remaining = points;
    // For redemption, an expired lot has already been drained in this write.
    // The boolean sort puts dated lots first, then FIFO by acquisition and ID.
    while (remaining > 0) {
      final rows = await db.rawQuery(
        '''SELECT id,remaining FROM loyalty_lots WHERE member_id=? AND remaining>0
        ORDER BY ${preferOriginal ? 'sale_transaction_id IS NOT ?,' : ''}
          (expires_at IS NULL),expires_at,created_at,id LIMIT 100''',
        [member, if (preferOriginal) sale],
      );
      if (rows.isEmpty) break;
      for (final row in rows) {
        final used = math.min(remaining, row['remaining'] as int);
        await _entry(
          db,
          member,
          operation,
          kind,
          -used,
          at,
          sale: sale,
          lot: row['id'] as String,
          lotDelta: -used,
          revision: revision,
          actor: actor,
          reason: reason,
        );
        remaining -= used;
        if (remaining == 0) break;
      }
    }
    if (remaining > 0) {
      if (!deficit) throw unavailableRedemption;
      await _entry(
        db,
        member,
        operation,
        kind,
        -remaining,
        at,
        sale: sale,
        revision: revision,
        actor: actor,
        reason: reason,
      );
    }
  }

  static Future<void> adjustOn(
    Transaction db,
    String member,
    String key,
    int points,
    int at,
    String reason,
  ) async {
    if (points == 0 ||
        points.abs() > maxLoyaltyPoints ||
        reason.trim().isEmpty ||
        reason.length > 320) {
      throw invalidLoyalty;
    }
    final customer = await db.query(
      'customers',
      columns: ['id'],
      where: 'id=? AND is_deleted=0',
      whereArgs: [member],
    );
    if (customer.isEmpty) throw invalidLoyalty;
    final prior = await db.query(
      'loyalty_ledger',
      columns: ['points', 'reason'],
      where: "member_id=? AND kind='adjust' AND operation=?",
      whereArgs: [member, key],
    );
    if (prior.isNotEmpty) {
      if (prior.fold<int>(0, (total, row) => total + (row['points'] as int)) !=
              points ||
          prior.any((row) => row['reason'] != reason.trim())) {
        throw const AppError('m4InconsistentData');
      }
      return;
    }
    final program = await programOn(db);
    await expireOn(db, member, at);
    if (points > 0) {
      await _credit(
        db,
        member,
        key,
        'adjust',
        points,
        at,
        actor: 'owner',
        reason: reason.trim(),
        revision: program.revision == 0 ? null : program.revision,
      );
    } else {
      await _debit(
        db,
        member,
        key,
        'adjust',
        -points,
        at,
        actor: 'owner',
        reason: reason.trim(),
        revision: program.revision == 0 ? null : program.revision,
      );
    }
  }

  /// Capture contractual benefits after items and payment have been posted.
  static Future<void> checkoutOn(
    Transaction db,
    LoyaltyQuote? quote,
    String sale,
    String member,
    int total,
    bool pending,
    int at,
    String zone,
  ) async {
    final program = quote?.program ?? await programOn(db);
    if (!program.points.enabled && !program.tiers.enabled) return;
    final context =
        quote?.member ??
        LoyaltyMember(
          member,
          LoyaltyCategoryMode.manual,
          program.tiers.enabled
              ? (
                  tier: program.tiers.highest((spent: 0, days: 0, sales: 0)),
                  activity: (spent: 0, days: 0, sales: 0),
                  graceUntil: null,
                  nextCheck: at,
                )
              : null,
          0,
        );
    if (context.id != member || quote?.blocked == true) {
      throw unavailableRedemption;
    }
    final rules = program.points;
    final step = rules.enabled ? rules.step : 0;
    final earn = rules.enabled ? rules.earn : 0;
    final initial = earnedPoints(total, step, earn, context.multiplier);
    final redeemed = quote?.requested ?? 0;
    await db.insert('loyalty_sales', {
      'sale_transaction_id': sale,
      'member_id': member,
      'revision': program.revision,
      'tier_name': context.tier?.tier?.name,
      'category_id': quote?.price?.category?.id,
      'category_source': context.mode.name,
      'earn_step': step,
      'earn_rate': earn,
      'multiplier': context.multiplier,
      'expiry_months': rules.expiryMonths,
      'time_zone': zone,
      'initial_points': initial,
      'initially_pending': pending ? 1 : 0,
      'redeemed': redeemed,
      'discount_minor': quote?.discount ?? 0,
    });
    if (rules.enabled) {
      await expireOn(db, member, at);
      await _debit(
        db,
        member,
        'checkout:$sale',
        'redeem',
        redeemed,
        at,
        sale: sale,
        revision: program.revision,
        actor: 'cashier',
      );
    }
    await reconcileOn(
      db,
      sale,
      'checkout:$sale',
      at,
      zone,
      reason: 'checkout',
      program: program,
    );
  }

  static Future<void> _restore(
    Transaction db,
    Map<String, Object?> sale,
    List<LoyaltyPointRange> ranges,
    String operation,
    int at,
  ) async {
    if (ranges.isEmpty) return;
    var remaining = ranges.fold<int>(
      0,
      (n, range) => n + range.end - range.start,
    );
    var offset = 0;
    final id = sale['sale_transaction_id'] as String;
    final member = sale['member_id'] as String;
    final sources = await db.rawQuery(
      '''SELECT l.id,l.expires_at,e.points FROM loyalty_ledger e
      JOIN loyalty_lots l ON l.id=e.lot_id WHERE e.sale_transaction_id=? AND e.kind='redeem'
      ORDER BY l.expires_at IS NULL,l.expires_at,l.created_at,l.id''',
      [id],
    );
    for (final source in sources) {
      final used = -(source['points'] as int);
      for (final range in ranges) {
        final count =
            (math.min<int>(offset + used, range.end) -
                    math.max<int>(offset, range.start))
                .toInt();
        if (count <= 0) continue;
        await _credit(
          db,
          member,
          operation,
          'restore',
          count,
          at,
          sale: id,
          expiry: source['expires_at'] as int?,
          sourceLot: source['id'] as String,
          revision: sale['revision'] as int,
        );
        remaining -= count;
      }
      offset += used;
      if (remaining == 0) return;
    }
    throw const AppError('m4InconsistentData');
  }

  static Future<void> _reverseEarn(
    Transaction db,
    Map<String, Object?> sale,
    String operation,
    int count,
    int at,
  ) async {
    final id = sale['sale_transaction_id'] as String;
    final member = sale['member_id'] as String;
    final revision = sale['revision'] as int;
    final expired = await db.rawQuery(
      '''SELECT l.id,-SUM(CASE WHEN e.kind='expiry' THEN e.points ELSE e.offset_points END) AS unused
      FROM loyalty_lots l JOIN loyalty_ledger e ON e.lot_id=l.id
      WHERE l.sale_transaction_id=? AND e.kind IN ('expiry','offset')
      GROUP BY l.id ORDER BY l.id''',
      [id],
    );
    var debit = count;
    for (final lot in expired) {
      final offset = math.min(debit, lot['unused'] as int);
      if (offset > 0) {
        await _entry(
          db,
          member,
          operation,
          'offset',
          0,
          at,
          sale: id,
          lot: lot['id'] as String,
          revision: revision,
          offset: offset,
        );
        debit -= offset;
      }
      if (debit == 0) break;
    }
    await _debit(
      db,
      member,
      operation,
      'reverse',
      debit,
      at,
      sale: id,
      revision: revision,
      deficit: true,
      preferOriginal: true,
    );
  }

  /// Recompute the residual contractual entitlement after the writer records
  /// the payment, cancellation or returned goods. No settlement counts as a sale.
  static Future<void> reconcileOn(
    Transaction db,
    String sale,
    String operation,
    int at,
    String zone, {
    required String reason,
    bool correction = false,
    LoyaltyProgram? program,
    List<LoyaltyPointRange> returnedRanges = const [],
    bool updateTier = true,
  }) async {
    program ??= await programOn(db);
    final snapshot = (await db.query(
      'loyalty_sales',
      where: 'sale_transaction_id=?',
      whereArgs: [sale],
    )).firstOrNull;
    if (snapshot == null && !program.tiers.enabled) return;
    final taxRevenue = await TaxRevenue.onDatabase(db);
    final saleRow = (await db.rawQuery(
      '''SELECT s.customer_id,s.outstanding,
      (SELECT COALESCE(SUM(${taxRevenue.sold}),0) FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id) AS total_rupiah,
      EXISTS (SELECT 1 FROM sale_transaction_reversals v WHERE v.sale_transaction_id=s.id) AS cancelled,
      COALESCE((SELECT SUM(${taxRevenue.returned}) FROM sale_returns r JOIN sale_return_items i ON i.sale_return_id=r.id WHERE r.sale_transaction_id=s.id),0) AS returned,
      COALESCE((SELECT SUM(r.loyalty_points) FROM sale_returns r WHERE r.sale_transaction_id=s.id),0) AS points
      FROM (${CashierStore.saleBalancesSqlFor(69)}) s WHERE s.id=?''',
      [sale],
    )).single;
    final member = saleRow['customer_id'] as String?;
    if (member == null) return;
    if (snapshot != null) {
      await expireOn(db, member, at);
      final cancelled = saleRow['cancelled'] == 1;
      final progress = (await db.query(
        'loyalty_sale_progress',
        where: 'sale_transaction_id=?',
        whereArgs: [sale],
      )).firstOrNull;
      final wasAwarded = progress?['awarded'] as int? ?? 0;
      final wasRestored = progress?['restored'] as int? ?? 0;
      final restored = cancelled
          ? snapshot['redeemed'] as int
          : saleRow['points'] as int;
      final earned = cancelled || saleRow['outstanding'] != 0
          ? 0
          : earnedPoints(
              (saleRow['total_rupiah'] as int) - (saleRow['returned'] as int),
              snapshot['earn_step'] as int,
              snapshot['earn_rate'] as int,
              snapshot['multiplier'] as int,
            );
      if (restored < wasRestored || restored > (snapshot['redeemed'] as int)) {
        throw const AppError('m4InconsistentData');
      }
      if (earned < wasAwarded) {
        await _reverseEarn(db, snapshot, operation, wasAwarded - earned, at);
      }
      final ranges = cancelled && restored > 0
          ? [(start: 0, end: restored)]
          : returnedRanges;
      final restoredNow = ranges.fold<int>(
        0,
        (n, range) => n + range.end - range.start,
      );
      if (restoredNow != restored - wasRestored) {
        throw const AppError('m4InconsistentData');
      }
      await _restore(db, snapshot, ranges, operation, at);
      if (earned > wasAwarded) {
        final months = snapshot['expiry_months'] as int;
        final first = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT MIN(created_at) FROM loyalty_ledger WHERE sale_transaction_id=? AND kind='earn'",
            [sale],
          ),
        );
        final expiry = months == 0
            ? null
            : LoyaltyTiers.monthBoundary(
                LoyaltyTiers.local(
                  first ?? at,
                  snapshot['time_zone'] as String,
                ),
                months,
              ).millisecondsSinceEpoch;
        await _credit(
          db,
          member,
          operation,
          'earn',
          earned - wasAwarded,
          at,
          sale: sale,
          expiry: expiry,
          revision: snapshot['revision'] as int,
        );
      }
      if (progress == null || earned != wasAwarded || restored != wasRestored) {
        await db.insert('loyalty_sale_progress', {
          'sale_transaction_id': sale,
          'awarded': earned,
          'restored': restored,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    if (program.tiers.enabled && updateTier) {
      // The quote sees the tier before this transaction, while the next basket
      // sees the result after this payment, return or purchase.
      await LoyaltyTiers.evaluate(
        db,
        program,
        member,
        at,
        zone,
        persist: true,
        correction: correction,
        reason: reason,
        sale: sale,
        newSaleNet: reason == 'checkout'
            ? saleRow['outstanding'] == 0
                  ? saleRow['total_rupiah'] as int
                  : 0
            : null,
      );
    }
  }
}
