import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/database/database_coordinator.dart';
import '../../cashier/application/cashier_store.dart';
import '../../cashier/domain/cashier_models.dart';
import '../../inventory/domain/stock_rules.dart';
import '../../management/application/management_service.dart';
import '../domain/pricing_models.dart';
import 'pricing_read.dart';

typedef PricingCategoryEntry = ({
  String id,
  String name,
  int basisPoints,
  int position,
  int revision,
  bool archived,
});
typedef PricingCategoryCursor = ({int position, String name, String id});
typedef PricingPromotionEntry = ({
  AdaptivePromotion rule,
  bool enabled,
  bool archived,
});
typedef PricingPromotionCursor = ({String name, String id});

/// Owner-only configuration. Updates use observed revisions and append new
/// promotion versions. The active version and its lookup scopes move together.
final class PricingAdmin {
  const PricingAdmin(this.database, this.access, this.cashier);
  final DatabaseCoordinator database;
  final ManagementService access;
  final CashierStore cashier;

  Future<T> _read<T>(Future<T> Function(DatabaseExecutor) work) =>
      database.read((db) async {
        await access.authorize(db);
        final result = await work(db);
        await access.authorize(db);
        return result;
      });

  Future<T> _edit<T>(
    String action,
    String entity,
    Future<T> Function(DatabaseExecutor) work,
  ) => database.transaction((db) async {
    await access.authorize(db);
    final result = await work(db);
    await access.audit(db, action, entityId: entity);
    await access.authorize(db);
    return result;
  });

  Future<Page<PricingCategoryEntry, PricingCategoryCursor>> categories({
    PricingCategoryCursor? after,
    bool archived = false,
  }) => _read((db) async {
    final rows = await db.query(
      'pricing_categories',
      where:
          'archived=? ${after == null ? '' : 'AND (position,normalized_name,id)>(?,?,?)'}',
      whereArgs: [
        archived ? 1 : 0,
        if (after != null) ...[after.position, after.name, after.id],
      ],
      orderBy: 'position,normalized_name COLLATE BINARY,id COLLATE BINARY',
      limit: 51,
    );
    final page = rows.take(50).toList();
    return Page(
      items: page.map(_category).toList(),
      nextCursor: rows.length < 51
          ? null
          : (
              position: page.last['position'] as int,
              name: page.last['normalized_name'] as String,
              id: page.last['id'] as String,
            ),
    );
  });

  PricingCategoryEntry _category(Map<String, Object?> row) => (
    id: row['id'] as String,
    name: row['name'] as String,
    basisPoints: row['basis_points'] as int,
    position: row['position'] as int,
    revision: row['revision'] as int,
    archived: row['archived'] == 1,
  );

  Future<void> saveCategory(
    String name,
    int basisPoints,
    int position, {
    PricingCategoryEntry? existing,
    bool archived = false,
  }) {
    final id = existing?.id ?? CashierStore.ids.next().value;
    return _edit('pricing_category_saved', id, (db) async {
      final normalized = normalizeName(name);
      if (normalized.isEmpty ||
          name.runes.length > 100 ||
          basisPoints < 0 ||
          basisPoints > 10000 ||
          position < 0 ||
          position > 1000000) {
        throw const AppError('m52PromoInvalid');
      }
      if (!archived &&
          (await db.query(
            'pricing_categories',
            columns: ['id'],
            where: 'archived=0 AND normalized_name=? AND id<>?',
            whereArgs: [normalized, id],
            limit: 1,
          )).isNotEmpty) {
        throw const AppError('m510CategoryConflict');
      }
      final values = {
        'name': name.trim(),
        'normalized_name': normalized,
        'basis_points': basisPoints,
        'position': position,
        'revision': (existing?.revision ?? 0) + 1,
        'archived': archived ? 1 : 0,
      };
      if (existing == null) {
        await db.insert('pricing_categories', {'id': id, ...values});
      } else {
        _changed(
          await db.update(
            'pricing_categories',
            values,
            where: 'id=? AND revision=?',
            whereArgs: [id, existing.revision],
          ),
        );
      }
    });
  }

  Future<PricingCategoryEntry?> memberCategory(EntityId member) =>
      _read((db) async {
        final rows = await db.rawQuery(
          '''SELECT p.* FROM pricing_categories p
      JOIN customers c ON c.pricing_category_id=p.id WHERE c.id=?''',
          [member.value],
        );
        return rows.isEmpty ? null : _category(rows.single);
      });

  Future<void> assignCategory(
    EntityId member,
    String? observed,
    String? category,
  ) => _edit('member_pricing_category_changed', member.value, (db) async {
    if (category != null) {
      await _requireIds(db, 'pricing_categories', [category], 'archived');
    }
    _changed(
      await db.rawUpdate(
        '''UPDATE customers
        SET pricing_category_id=?, revision=revision+1 WHERE id=? AND is_deleted=0
        AND pricing_category_id IS ?''',
        [category, member.value, observed],
      ),
    );
  });

  Future<List<Map<String, Object?>>> overrides(String category) => _read(
    (db) => db.rawQuery(
      '''SELECT r.*,COALESCE(p.name,c.name,r.scope_id) AS label
      FROM pricing_category_rules r
      LEFT JOIN products p ON r.scope='sku' AND p.id=r.scope_id
      LEFT JOIN categories c ON r.scope='category' AND c.id=r.scope_id
      WHERE r.pricing_category_id=? ORDER BY r.scope,r.scope_id LIMIT 101''',
      [category],
    ),
  );

  Future<void> saveOverride(
    PricingCategoryEntry category,
    String scope,
    String id,
    CategoryPrice? rule,
  ) => _edit('pricing_category_rule_saved', category.id, (db) async {
    if (scope != 'sku' && scope != 'category') {
      throw const AppError('m52PromoInvalid');
    }
    if (rule != null) {
      await _requireIds(db, scope == 'sku' ? 'products' : 'categories', [
        id,
      ], 'is_deleted');
      if (rule.minimumUnits != null &&
              (database.schemaVersion < 69 ||
                  scope != 'sku' ||
                  rule.minimumUnits! < 1 ||
                  rule.minimumUnits! > 1000000) ||
          rule.value < 0 ||
          rule.value > Money.maxAmountMinor ||
          (scope == 'category' && rule.kind != CategoryPriceKind.excluded) ||
          (rule.kind == CategoryPriceKind.percent && rule.value > 10000) ||
          (rule.kind == CategoryPriceKind.excluded && rule.value != 0)) {
        throw const AppError('m52PromoInvalid');
      }
    }
    _changed(
      await db.rawUpdate(
        '''UPDATE pricing_categories SET revision=revision+1
        WHERE id=? AND revision=? AND archived=0''',
        [category.id, category.revision],
      ),
    );
    await db.delete(
      'pricing_category_rules',
      where: 'pricing_category_id=? AND scope=? AND scope_id=?',
      whereArgs: [category.id, scope, id],
    );
    if (rule != null) {
      final count = Sqflite.firstIntValue(
        await db.rawQuery(
          '''SELECT count(*)
          FROM pricing_category_rules WHERE pricing_category_id=?''',
          [category.id],
        ),
      )!;
      if (count >= 100) throw const AppError('m510PricingTooComplex');
      await db.insert('pricing_category_rules', {
        'pricing_category_id': category.id,
        'scope': scope,
        'scope_id': id,
        'kind': rule.kind.name,
        'value': rule.value,
        if (database.schemaVersion >= 69) 'minimum_units': rule.minimumUnits,
      });
    }
  });

  Future<List<PricingTier>> tiers(EntityId product) => _read(
    (db) async =>
        (await db.query(
              'pricing_wholesale_tiers',
              where: 'product_id=?',
              whereArgs: [product.value],
              orderBy: 'minimum',
            ))
            .map(
              (row) => PricingTier(row['minimum'] as int, row['price'] as int),
            )
            .toList(),
  );

  Future<void> saveTiers(
    EntityId product,
    int observedRevision,
    List<PricingTier> tiers,
  ) => _edit('pricing_tiers_saved', product.value, (db) async {
    if (tiers.length > 20 ||
        tiers.map((tier) => tier.minimum).toSet().length != tiers.length ||
        tiers.any(
          (tier) =>
              tier.minimum < 1 ||
              tier.minimum > 9007199254740991 ||
              tier.price < 0 ||
              tier.price > Money.maxAmountMinor,
        )) {
      throw const AppError('m52PromoInvalid');
    }
    _changed(
      await db.rawUpdate(
        '''UPDATE products SET revision=revision+1
        WHERE id=? AND revision=? AND is_deleted=0''',
        [product.value, observedRevision],
      ),
    );
    await db.delete(
      'pricing_wholesale_tiers',
      where: 'product_id=?',
      whereArgs: [product.value],
    );
    for (final tier in tiers) {
      await db.insert('pricing_wholesale_tiers', {
        'product_id': product.value,
        'minimum': tier.minimum,
        'price': tier.price,
      });
    }
  });

  Future<Page<PricingPromotionEntry, PricingPromotionCursor>> promotions({
    PricingPromotionCursor? after,
    bool archived = false,
  }) => _read((db) async {
    final rows = await db.rawQuery(
      '''SELECT p.*,v.definition FROM pricing_promotions p
      JOIN pricing_promotion_versions v ON p.id=v.id AND p.version=v.version
      WHERE p.archived=? ${after == null ? '' : 'AND (p.normalized_name,p.id)>(?,?)'}
      ORDER BY p.normalized_name COLLATE BINARY,p.id COLLATE BINARY LIMIT 51''',
      [
        archived ? 1 : 0,
        if (after != null) ...[after.name, after.id],
      ],
    );
    final page = rows.take(50).toList();
    return Page(
      items: [
        for (final row in page)
          (
            rule: _decode(row),
            enabled: row['active'] == 1,
            archived: row['archived'] == 1,
          ),
      ],
      nextCursor: rows.length < 51
          ? null
          : (
              name: page.last['normalized_name'] as String,
              id: page.last['id'] as String,
            ),
    );
  });

  AdaptivePromotion _decode(Map<String, Object?> row) =>
      AdaptivePromotion.fromJson(
        jsonDecode(row['definition'] as String) as Map<String, dynamic>,
      );

  Future<void> savePromotion(
    AdaptivePromotion rule, {
    required bool active,
    bool archive = false,
  }) => _edit('adaptive_promotion_saved', rule.id, (db) async {
    rule.validate();
    EntityId(rule.id);
    final old = (await db.query(
      'pricing_promotions',
      where: 'id=?',
      whereArgs: [rule.id],
    )).firstOrNull;
    if (old == null ? rule.version != 1 : old['version'] != rule.version - 1) {
      throw const AppError('productChangedReloadBeforeSaving');
    }
    if (active && !archive) {
      await _requireIds(db, 'products', {
        ...rule.skus,
        ...rule.recipe.keys,
      }, 'is_deleted');
      await _requireIds(db, 'categories', rule.categories, 'is_deleted');
      await _requireIds(db, 'product_groups', rule.groups, 'archived');
      await _requireIds(db, 'pricing_categories', rule.customers, 'archived');
      if (rule.package) {
        await _checkOverlap(db, rule);
      }
    }
    final values = {
      'version': rule.version,
      'name': rule.name.trim(),
      'normalized_name': normalizeName(rule.name),
      'active': active && !archive ? 1 : 0,
      'archived': archive ? 1 : 0,
    };
    if (old == null) {
      await db.insert('pricing_promotions', {'id': rule.id, ...values});
    } else {
      _changed(
        await db.update(
          'pricing_promotions',
          values,
          where: 'id=? AND version=?',
          whereArgs: [rule.id, rule.version - 1],
        ),
      );
    }
    await db.insert('pricing_promotion_versions', {
      'id': rule.id,
      'version': rule.version,
      'definition': jsonEncode(rule.toJson()),
      'created_at': access.clock.milliseconds,
    });
    await db.delete(
      'pricing_promotion_scopes',
      where: 'promotion_id=?',
      whereArgs: [rule.id],
    );
    final scopes = {
      'sku': {...rule.skus, ...rule.recipe.keys},
      'group': rule.groups,
      'category': rule.categories,
    };
    if (scopes.values.every((ids) => ids.isEmpty)) scopes['all'] = {''};
    for (final entry in scopes.entries) {
      for (final id in entry.value) {
        await db.insert('pricing_promotion_scopes', {
          'scope': entry.key,
          'scope_id': id,
          'promotion_id': rule.id,
        });
      }
    }
  });

  /// Reject oversized connected groups at publication. The quote also limits
  /// repetition work since actual basket quantities are only known at checkout.
  Future<void> _checkOverlap(
    DatabaseExecutor db,
    AdaptivePromotion proposed,
  ) async {
    final seen = {proposed.id};
    final visited = <String>{};
    var frontier = proposed.recipe.keys.toSet();
    while (frontier.isNotEmpty) {
      final values = frontier.toList();
      visited.addAll(values);
      frontier = {};
      final marks = List.filled(values.length, '?').join(',');
      final rows = await db.rawQuery(
        '''SELECT DISTINCT v.definition
        FROM pricing_promotion_scopes s
        JOIN pricing_promotions p ON p.id=s.promotion_id AND p.active=1
        JOIN pricing_promotion_versions v ON v.id=p.id AND v.version=p.version
        WHERE s.scope='sku' AND s.scope_id IN ($marks)
        AND json_extract(v.definition,?) IN ('buyGet','bundle')''',
        [...values, r'$.kind'],
      );
      for (final row in rows) {
        final rule = _decode(row);
        if (seen.add(rule.id)) {
          frontier.addAll(
            rule.recipe.keys.where((sku) => !visited.contains(sku)),
          );
        }
        if (seen.length > 24) throw const AppError('m510PricingTooComplex');
      }
    }
  }

  Future<void> _requireIds(
    DatabaseExecutor db,
    String table,
    Iterable<String> ids,
    String archived,
  ) async {
    if (ids.isEmpty) return;
    final args = ids.toSet().toList();
    final marks = List.filled(args.length, '?').join(',');
    final live = await db.query(
      table,
      columns: ['id'],
      where: '$archived=0 AND id IN ($marks)',
      whereArgs: args,
    );
    if (live.length != args.length) throw const AppError('m52PromoInvalid');
  }

  void _changed(int rows) {
    if (rows != 1) throw const AppError('productChangedReloadBeforeSaving');
  }

  Future<Map<String, String>> labels(AdaptivePromotion rule) =>
      _read((db) async {
        final result = <String, String>{};
        for (final (table, ids) in [
          ('products', {...rule.skus, ...rule.recipe.keys}),
          ('categories', rule.categories),
          ('product_groups', rule.groups),
          ('pricing_categories', rule.customers),
        ]) {
          if (ids.isEmpty) continue;
          final rows = await db.query(
            table,
            columns: ['id', 'name'],
            where: 'id IN (${List.filled(ids.length, '?').join(',')})',
            whereArgs: ids.toList(),
          );
          for (final row in rows) {
            result[row['id'] as String] = row['name'] as String;
          }
        }
        return result;
      });

  Future<int> scheduledExample(PricingSchedule schedule) => _read((db) async {
    schedule.validate();
    final zone = (await cashier.settings(db))['time_zone'] as String;
    final clock = access.clock;
    final date = schedule.start == null
        ? clock.today(zone)
        : CalendarDate(schedule.start!);
    final minute = schedule.fromMinute ?? 0;
    final calendar = DateTime.parse('${date.iso}T00:00:00Z');
    final location = tz.getLocation(zone);
    for (var offset = 0; offset < 7; offset++) {
      final candidate = tz.TZDateTime(
        location,
        calendar.year,
        calendar.month,
        calendar.day + offset,
        minute ~/ 60,
        minute % 60,
      );
      if (schedule.includes(candidate)) return candidate.millisecondsSinceEpoch;
    }
    throw const AppError('m52PromoInvalid');
  });

  /// Read-only simulation shares the quote path and obtains the same cost
  /// facts as checkout. Unavailable fixtures can be simulated hypothetically.
  Future<PricingSimulation> simulate(
    AdaptivePromotion rule,
    Map<String, int> basket, {
    String? category,
    int? at,
  }) => _read((db) async {
    rule.validate();
    if (basket.isEmpty ||
        basket.length > 100 ||
        basket.values.any((n) => n < 1)) {
      throw const AppError('m52PromoInvalid');
    }
    final instant = at ?? access.clock.milliseconds;
    final settings = await cashier.settings(db);
    final date = access.clock
        .dateAt(instant, settings['time_zone'] as String)
        .iso;
    final products = await cashier.publicProductPage(
      db,
      basket.keys.map(EntityId.new).toList(),
      today: date,
      schema: database.schemaVersion,
    );
    if (products.length != basket.length) {
      throw const AppError('m52PromoInvalid');
    }
    final lines = [
      for (final p in products)
        CartLine(
          CashierProduct({
            ...p.row,
            'reference_expired': 0,
          }, basket[p.id.value]!),
          basket[p.id.value]!,
          p.price,
        ),
    ];
    final quote = (await const PricingRead().quoteOn(
      db,
      access.clock,
      lines,
      null,
      preview: rule,
      simulateCategory: category,
      at: instant,
    ))!;
    final productRows = await db.query(
      'products',
      columns: [
        'id',
        'stock_tracking_enabled',
        'cost_complete',
        'stock_quantity',
        'inventory_value_micros',
        'reference_cost_micros',
      ],
      where: 'id IN (${List.filled(basket.length, '?').join(',')})',
      whereArgs: basket.keys.toList(),
    );
    var cost = BigInt.zero;
    var known = 0;
    var knownNormal = 0;
    var knownNet = 0;
    for (final row in productRows) {
      final id = row['id'] as String;
      final units = basket[id]!;
      if (row['cost_complete'] == 0) continue;
      if (row['stock_tracking_enabled'] == 0) {
        final unitCost = row['reference_cost_micros'] as int?;
        if (unitCost == null) continue;
        cost += BigInt.from(unitCost) * BigInt.from(units);
      } else {
        final stock = row['stock_quantity'] as int;
        if (stock == 0) continue;
        final value = row['inventory_value_micros'] as int;
        cost += units <= stock
            ? BigInt.from(
                removalCost(quantity: stock, valueMicros: value, remove: units),
              )
            : BigInt.from(value) * BigInt.from(units) ~/ BigInt.from(stock);
      }
      known++;
      knownNormal += quote.lines[id]!.normal;
      knownNet += quote.lines[id]!.net;
    }
    return PricingSimulation(quote, known, cost, knownNormal, knownNet);
  });
}

final class PricingSimulation {
  const PricingSimulation(
    this.quote,
    this.knownLines,
    this.costMicros,
    this.knownNormal,
    this.knownNet,
  );
  final PricingQuote quote;
  final int knownLines, knownNormal, knownNet;
  final BigInt costMicros;
  bool get complete => knownLines == quote.lines.length;
  BigInt get normalProfit =>
      BigInt.from(knownNormal) * BigInt.from(1000000) - costMicros;
  BigInt get promoProfit =>
      BigInt.from(knownNet) * BigInt.from(1000000) - costMicros;

  /// Number of comparable baskets, with ceiling at a whole basket.
  BigInt? equivalentVolume(int originalBaskets) {
    if (!complete ||
        promoProfit <= BigInt.zero ||
        normalProfit <= BigInt.zero) {
      return null;
    }
    return (BigInt.from(originalBaskets) * normalProfit +
            promoProfit -
            BigInt.one) ~/
        promoProfit;
  }
}
