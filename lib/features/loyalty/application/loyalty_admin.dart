import '../../tax/application/tax_revenue.dart';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/database/database_coordinator.dart';
import '../../cashier/application/cashier_store.dart';
import '../../management/application/management_service.dart';
import '../domain/loyalty_models.dart';
import 'loyalty_service.dart';
import 'loyalty_tiers.dart';

typedef LoyaltyCursor = ({int at, String id});
typedef LoyaltyProfile = ({
  LoyaltyProgram program,
  LoyaltyMember? member,
  int pending,
  String zone,
  CurrencyPolicy currency,
});

/// Owner capabilities guard both query and commit. The public cashier quote
/// receives only the member selected on its existing draft.
final class LoyaltyAdmin {
  const LoyaltyAdmin(this.database, this.access, this.store);
  static const adjustmentPurpose = 'loyaltyAdjustment';
  final DatabaseCoordinator database;
  final ManagementService access;
  final CashierStore store;

  Future<LoyaltyProgram> read() => database.read((db) async {
    await access.authorize(db);
    final current = await LoyaltyService.programOn(db);
    await access.authorize(db);
    return current;
  });

  Future<void> save(
    int observed,
    PointRules points,
    TierRules tiers,
  ) => database.transaction((db) async {
    await access.authorize(db);
    points.validate();
    tiers.validate();
    final prior = await LoyaltyService.programOn(db);
    if (prior.revision != observed) throw const AppError('m3DraftChanged');
    final at = store.clock.milliseconds;
    final mappings = tiers.levels.map((tier) => tier.category).nonNulls.toSet();
    for (final id in mappings) {
      final existing = await db.query(
        'pricing_categories',
        columns: ['id'],
        where: 'id=?',
        whereArgs: [id],
      );
      if (existing.isEmpty) throw invalidLoyalty;
    }
    final configured = TierRules(
      enabled: tiers.enabled,
      period: tiers.period,
      months: tiers.months,
      graceDays: tiers.graceDays,
      history: tiers.history,
      levels: tiers.levels,
      start: prior.tiers.start == 0 && tiers.enabled ? at : prior.tiers.start,
    );
    final next = LoyaltyProgram(
      observed + 1,
      points: points,
      tiers: configured,
    );
    if (jsonEncode(next.toJson()) == jsonEncode(prior.toJson())) return;
    await db.insert('loyalty_programs', {
      'revision': next.revision,
      'definition': jsonEncode(next.toJson()),
      'created_at': at,
    });
    await access.audit(db, 'loyalty_program_saved');
    await access.authorize(db);
  });

  Future<void> pricingMode(
    EntityId member,
    LoyaltyCategoryMode observed,
    LoyaltyCategoryMode next,
  ) => database.transaction((db) async {
    await access.authorize(db);
    final changed = await db.rawUpdate(
      '''UPDATE customers
          SET loyalty_category_mode=?,revision=revision+1
          WHERE id=? AND is_deleted=0 AND loyalty_category_mode=?''',
      [next.name, member.value, observed.name],
    );
    if (changed != 1) throw const AppError('m3DraftChanged');
    await access.audit(
      db,
      'loyalty_category_mode_changed',
      entityId: member.value,
    );
    await access.authorize(db);
  });

  Future<void> adjust(
    EntityId member,
    String key,
    int observedBalance,
    int points,
    String reason,
  ) async {
    final proof = access.claimFresh(adjustmentPurpose);
    try {
      await database.transaction((db) async {
        await access.authorize(db);
        access.requireClaim(proof, adjustmentPurpose);
        final at = store.clock.milliseconds;
        final seen = (await db.query(
          'loyalty_ledger',
          columns: ['id'],
          where: "member_id=? AND kind='adjust' AND operation=?",
          whereArgs: [member.value, key],
          limit: 1,
        )).isNotEmpty;
        if (!seen &&
            await LoyaltyService.balanceOn(db, member.value, at) !=
                observedBalance) {
          throw const AppError('m3DraftChanged');
        }
        await LoyaltyService.adjustOn(
          db,
          member.value,
          key,
          points,
          at,
          reason,
        );
        if (!seen) {
          await access.audit(db, 'loyalty_adjusted', entityId: member.value);
        }
        await access.authorize(db);
        access.requireClaim(proof, adjustmentPurpose);
      });
    } finally {
      access.releaseClaim(proof);
    }
  }

  Future<LoyaltyProfile> profile(EntityId member) =>
      database.transaction((db) async {
        await access.authorize(db);
        final now = store.clock.milliseconds;
        final settings = await store.settings(db);
        final zone = settings['time_zone'] as String;
        final program = await LoyaltyService.programOn(db);
        await LoyaltyService.expireOn(db, member.value, now);
        if (program.tiers.enabled) {
          final cached = (await db.query(
            'loyalty_tier_state',
            columns: ['version_key', 'current_until'],
            where: 'member_id=?',
            whereArgs: [member.value],
          )).firstOrNull;
          if (cached?['version_key'] !=
                  jsonEncode([zone, program.tiers.toJson()]) ||
              (cached?['current_until'] as int? ?? 0) <= now) {
            await LoyaltyTiers.evaluate(
              db,
              program,
              member.value,
              now,
              zone,
              persist: true,
            );
          }
        }
        final context = await LoyaltyService.memberOn(
          db,
          program,
          member.value,
          now,
          zone,
          history: true,
        );
        final pending = await pendingOn(db, member.value);
        await access.authorize(db);
        return (
          program: program,
          member: context,
          pending: pending,
          zone: zone,
          currency: store.policy(settings),
        );
      });

  static Future<int> pendingOn(DatabaseExecutor db, String member) async {
    final taxRevenue = await TaxRevenue.onDatabase(db);
    final rows = await db.rawQuery(
      '''SELECT l.*,
      (SELECT COALESCE(SUM(${taxRevenue.sold}),0) FROM sale_transaction_items i WHERE i.sale_transaction_id=s.id)-COALESCE((SELECT SUM(${taxRevenue.returned}) FROM sale_returns r JOIN sale_return_items i ON i.sale_return_id=r.id
        WHERE r.sale_transaction_id=s.id),0) AS residual
      FROM loyalty_sales l JOIN (${CashierStore.debtSqlFor(69)}) s ON s.id=l.sale_transaction_id
      WHERE l.member_id=? AND l.earn_step>0 AND s.outstanding>0''',
      [member],
    );
    return rows.fold<int>(
      0,
      (points, row) =>
          points +
          earnedPoints(
            row['residual'] as int,
            row['earn_step'] as int,
            row['earn_rate'] as int,
            row['multiplier'] as int,
          ),
    );
  }

  Future<Page<Map<String, Object?>, LoyaltyCursor>> history(
    EntityId member, {
    LoyaltyCursor? after,
    bool tiers = false,
  }) => database.read((db) async {
    await access.authorize(db);
    final rows = await db.query(
      tiers ? 'loyalty_tier_history' : 'loyalty_ledger',
      where: 'member_id=? ${after == null ? '' : 'AND (created_at,id)<(?,?)'}',
      whereArgs: [
        member.value,
        if (after != null) ...[after.at, after.id],
      ],
      orderBy: 'created_at DESC,id COLLATE BINARY DESC',
      limit: 51,
    );
    await access.authorize(db);
    return Page(
      items: rows.take(50).toList(),
      nextCursor: rows.length < 51
          ? null
          : (at: rows[49]['created_at'] as int, id: rows[49]['id'] as String),
    );
  });
}
