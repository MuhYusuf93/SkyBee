import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/time/store_clock.dart';
import '../../../core/domain/app_error.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../loyalty/application/loyalty_service.dart';
import '../../loyalty/domain/loyalty_models.dart';
import '../../settings/domain/store_profile.dart';
import '../domain/adaptive_pricing_engine.dart';
import '../domain/adaptive_pricing_features.dart';
import '../domain/pricing_models.dart';

/// Reads only scopes present in the basket, within the caller's DB snapshot.
final class PricingRead {
  const PricingRead();
  static const engine = AdaptivePricingEngine();

  /// A customer can alter price only with an active category and its parent
  /// feature enabled. Cashier checkout and draft input share this eligibility.
  static Future<Map<String, Object?>?> memberCategoryOn(
    DatabaseExecutor db,
    String? member,
  ) async {
    if (member == null) return null;
    final rows = await db.rawQuery(
      '''SELECT p.* FROM customers c
         JOIN pricing_categories p ON p.id=c.pricing_category_id
         JOIN store_feature_policy f ON f.id=1
         WHERE c.id=? AND c.is_deleted=0 AND p.archived=0
           AND (f.adaptive_pricing_flags & ?)<>0''',
      [member, AdaptivePricingFeature.categories.bit],
    );
    return rows.firstOrNull;
  }

  Future<PricingQuote?> quoteOn(
    DatabaseExecutor db,
    StoreClock clock,
    List<CartLine> lines,
    String? customerId, {
    AdaptivePromotion? preview,
    String? simulateCategory,
    int? at,
    String? timeZone,
    bool forceQuote = false,
    LoyaltyMember? loyaltyMember,
    Map<String, Object?>? policyOn,
  }) async {
    final policy =
        policyOn ??
        (await db.query(
          'store_feature_policy',
          columns: [
            'adaptive_pricing_flags',
            'wholesale_visible',
            'profile_features',
          ],
          where: 'id=1',
        )).single;
    final flags = policy['adaptive_pricing_flags'] as int;
    final legacyMixed = flags == 0 && preview == null;
    if (flags == 0 &&
        preview == null &&
        !forceQuote &&
        !lines.any(
          (line) =>
              line.unitSelections.isNotEmpty ||
              line.priceChoice != CartPriceChoice.automatic,
        )) {
      return null;
    }
    if (lines.isEmpty) return const PricingQuote({}, null, []);
    final legacyPromo =
        (policy['profile_features'] as int) &
            (1 << StoreProfileFeature.promotions.index) !=
        0;
    final productPromo =
        legacyPromo && AdaptivePricingFeature.productPromotions.enabled(flags);
    final now = at ?? clock.milliseconds;
    final zone =
        timeZone ??
        (await db.query(
              'store_settings',
              columns: ['time_zone'],
              where: 'id=1',
            )).single['time_zone']
            as String;
    final localTime = tz.TZDateTime.from(
      DateTime.fromMillisecondsSinceEpoch(now, isUtc: true),
      tz.getLocation(zone),
    );
    final ids = lines.map((line) => line.product.id.value).toList();
    final marks = _marks(ids);
    final tiers = <String, List<PricingTier>>{};
    if (legacyMixed) {
      for (final line in lines.where(
        (line) => line.pricingMode == PricingMode.wholesale,
      )) {
        final price = line.product.wholesalePrice;
        if (price == null) throw const AppError('m31WholesaleUnavailable');
        tiers[line.product.id.value] = [PricingTier(1, price.amountMinor)];
      }
    }
    if (policy['wholesale_visible'] == 1 &&
        AdaptivePricingFeature.wholesale.enabled(flags)) {
      for (final row in await db.query(
        'pricing_wholesale_tiers',
        where: 'product_id IN ($marks)',
        whereArgs: ids,
        orderBy: 'product_id,minimum',
      )) {
        tiers
            .putIfAbsent(row['product_id'] as String, () => [])
            .add(PricingTier(row['minimum'] as int, row['price'] as int));
      }
      for (final line in lines) {
        final id = line.product.id.value;
        final price = line.product.wholesalePrice;
        if (!tiers.containsKey(id) && price != null) {
          tiers[id] = [PricingTier(1, price.amountMinor)];
        }
      }
    }

    PricingCategory? category;
    if (AdaptivePricingFeature.categories.enabled(flags) &&
        (customerId != null || simulateCategory != null)) {
      final effective = simulateCategory ?? loyaltyMember?.tier?.tier?.category;
      final mode = loyaltyMember?.mode ?? LoyaltyCategoryMode.manual;
      final row = simulateCategory == null && mode == LoyaltyCategoryMode.manual
          ? await memberCategoryOn(db, customerId)
          : effective == null ||
                (simulateCategory == null && mode == LoyaltyCategoryMode.none)
          ? null
          : (await db.query(
              'pricing_categories',
              where: 'id=? AND archived=0',
              whereArgs: [effective],
            )).firstOrNull;
      if (row != null) {
        final catalogCategories = _scope(lines, 'category_id');
        final rules = AdaptivePricingFeature.specialPrices.enabled(flags)
            ? await db.rawQuery(
                '''SELECT * FROM pricing_category_rules
              WHERE pricing_category_id=? AND ((scope='sku' AND scope_id IN ($marks))
              OR (scope='category' AND scope_id IN (${_marks(catalogCategories)})))''',
                [row['id'], ...ids, ...catalogCategories],
              )
            : const <Map<String, Object?>>[];
        category = PricingCategory(
          row['id'] as String,
          row['revision'] as int,
          row['name'] as String,
          row['basis_points'] as int,
          sku: {
            for (final rule in rules.where((r) => r['scope'] == 'sku'))
              rule['scope_id'] as String: CategoryPrice(
                CategoryPriceKind.values.byName(rule['kind'] as String),
                rule['value'] as int,
                minimumUnits: rule['minimum_units'] as int?,
              ),
          },
          excludedCategories: {
            for (final rule in rules.where((r) => r['scope'] == 'category'))
              rule['scope_id'] as String,
          },
        );
      }
    }

    final promotions = <AdaptivePromotion>[
      if (legacyPromo || legacyMixed)
        for (final line in lines)
          if (line.product.promotion case final promo?
              when !legacyMixed || line.pricingMode == PricingMode.retail)
            AdaptivePromotion(
              promo.id,
              promo.revision,
              promo.name,
              AdaptivePromoKind.percent,
              value: promo.basisPoints,
              minimum: promo.minimum,
              skus: {line.product.id.value},
            ),
    ];
    if (productPromo || preview != null) {
      final groups = _scope(lines, 'product_group_id');
      final categories = _scope(lines, 'category_id');
      final rows = await db.rawQuery(
        '''
        SELECT DISTINCT v.definition FROM pricing_promotion_scopes s
        JOIN pricing_promotions p ON p.id=s.promotion_id AND p.active=1 AND p.archived=0
        JOIN pricing_promotion_versions v ON v.id=p.id AND v.version=p.version
        WHERE (s.scope='sku' AND s.scope_id IN ($marks))
          OR (s.scope='group' AND s.scope_id IN (${_marks(groups)}))
          OR (s.scope='category' AND s.scope_id IN (${_marks(categories)}))
          OR (s.scope='all' AND s.scope_id='')
      ''',
        [...ids, ...groups, ...categories],
      );
      for (final row in rows) {
        final rule = AdaptivePromotion.fromJson(
          jsonDecode(row['definition'] as String) as Map<String, dynamic>,
        );
        if (rule.id == preview?.id || !productPromo) continue;
        if (rule.package &&
            !AdaptivePricingFeature.packagePromotions.enabled(flags)) {
          continue;
        }
        if (rule.kind == AdaptivePromoKind.minimum &&
            !AdaptivePricingFeature.transactionPromotions.enabled(flags)) {
          continue;
        }
        if (!AdaptivePricingFeature.scheduling.enabled(flags) &&
            jsonEncode(rule.schedule.toJson()) !=
                jsonEncode(const PricingSchedule().toJson())) {
          continue;
        }
        promotions.add(rule);
      }
    }
    final items = [
      for (final line in lines)
        PricingItem(
          line.product.id.value,
          line.quantity,
          line.product.price.amountMinor,
          group: line.product.row['product_group_id'] as String?,
          category: line.product.row['category_id'] as String?,
          saleable: !line.unavailable,
          choice: line.priceChoice,
          legacyWholesale:
              legacyMixed &&
                  line.pricingMode == PricingMode.wholesale &&
                  line.priceChoice == CartPriceChoice.automatic
              ? line.product.wholesalePrice?.amountMinor
              : null,
          tiers: tiers[line.product.id.value] ?? const [],
          choices: [
            for (final part in line.unitSelections)
              PricingUnitChoice(
                part.unit.id.value,
                part.count,
                part.unit.factor,
                part.unit.priceMinor,
              ),
          ],
        ),
    ];
    return engine.quote(
      items,
      [...promotions, ?preview],
      localTime: localTime,
      category: category,
    );
  }

  static List<String> _scope(List<CartLine> lines, String column) => lines
      .map((line) => line.product.row[column] as String?)
      .nonNulls
      .toSet()
      .toList();
  static String _marks(List<String> ids) =>
      ids.isEmpty ? 'NULL' : List.filled(ids.length, '?').join(',');
}

/// Stable commercial facts used as a checkout comparison. A wall-clock tick
/// does not invalidate payments unless it changes the commercial facts.
Map<String, Object?> quoteFacts(PricingQuote quote, String? customerId) => {
  'customer': customerId,
  'category': quote.category?.id,
  'categoryLabel': quote.category?.name,
  'categoryVersion': quote.category?.revision,
  'lines': {
    for (final entry in quote.lines.entries)
      entry.key: {
        'gross': entry.value.gross,
        'net': entry.value.net,
        'normal': entry.value.normal,
        'baseline': entry.value.baseline.toJson(),
        if (entry.value.item.choice != CartPriceChoice.automatic)
          'priceChoice': entry.value.item.choice.name,
        'allocations': entry.value.allocations
            .map((part) => part.toJson())
            .toList(),
      },
  },
};
