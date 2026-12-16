import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';

/// Measures normal service entry points on a synthetic catalog where most
/// campaign scopes are unrelated. Setup SQL only prepares the benchmark data.
Future<Map<String, Object?>> m510PricingStress(
  DatabaseFactory factory, {
  bool android = false,
}) async {
  final parent = android
      ? Directory(await factory.getDatabasesPath())
      : Directory.systemTemp;
  final dir = await parent.createTemp('m510_pricing_stress_');
  final path = '${dir.path}/m5_regression_510_10000.db';
  final leases = <int>[];
  final db = DatabaseCoordinator(
    factory: factory,
    databasePath: path,
    onLeaseTiming: (_, held) => leases.add(held.inMicroseconds),
  );
  final app = AppServices(db);
  const catalogSize = int.fromEnvironment(
    'KASIR_M510_CATALOG_COUNT',
    defaultValue: 10000,
  );
  if (catalogSize != 10000 && catalogSize != 50000) {
    throw ArgumentError.value(catalogSize, 'catalog count');
  }
  final otherSku = 'OTHER-${catalogSize.toString().padLeft(6, '0')}';
  final otherId =
      '51000000-0000-4000-8000-${catalogSize.toString().padLeft(12, '0')}';
  const ruleCount = 500;
  const samples = 20;
  final rssBefore = ProcessInfo.currentRss;
  try {
    await app.management.configure('SYNTHETIC PRICING STRESS', '0001', '0001');
    await app.management.unlock('0001');
    final ids = <EntityId>[];
    for (final name in ['A', 'B', 'C']) {
      ids.add(
        await app.inventory.create(
          ProductInput(
            name: 'Fixture $name',
            sku: 'STRESS-$name',
            sellingPrice: Rupiah(10000),
          ),
          stockTracking: false,
          referenceCost: CostAmount.fromRupiah(Rupiah(2500)),
        ),
      );
    }
    final seed = await db.read(
      (sql) async => (await sql.query(
        'products',
        where: 'id=?',
        whereArgs: [ids.first.value],
      )).single,
    );
    for (var offset = 0; offset < catalogSize; offset += 2000) {
      await db.transaction((sql) async {
        final columns = seed.keys.toList();
        final overrides = {
          'id': "'51000000-0000-4000-8000-' || printf('%012d', n)",
          'sku': "'OTHER-' || printf('%06d', n)",
          'name': "'Synthetic unrelated ' || n",
          'normalized_name': "'synthetic unrelated ' || n",
          'compact_name': "'syntheticunrelated' || n",
        };
        final sqlColumns = columns.map((name) => '"$name"').join(',');
        final expressions = columns
            .map((name) => overrides[name] ?? '?')
            .join(',');
        await sql.rawInsert(
          '''WITH RECURSIVE seq(n) AS (
          VALUES(?) UNION ALL SELECT n+1 FROM seq WHERE n<?
        ) INSERT INTO products($sqlColumns) SELECT $expressions FROM seq''',
          [
            offset + 1,
            offset + 2000,
            for (final name in columns)
              if (!overrides.containsKey(name)) seed[name],
          ],
        );
      });
    }
    await db.transaction((sql) async {
      final now = app.management.clock.milliseconds;
      final batch = sql.batch();
      for (var i = 1; i <= ruleCount; i++) {
        final promo =
            '51000000-0000-4000-9000-${i.toString().padLeft(12, '0')}';
        final sku = '51000000-0000-4000-8000-${i.toString().padLeft(12, '0')}';
        batch.insert('pricing_promotions', {
          'id': promo,
          'version': 1,
          'name': 'Other promo',
          'normalized_name': 'other promo',
          'active': 1,
          'archived': 0,
        });
        batch.insert('pricing_promotion_versions', {
          'id': promo,
          'version': 1,
          'created_at': now,
          'definition': jsonEncode(
            AdaptivePromotion(
              promo,
              1,
              'Other promo',
              AdaptivePromoKind.percent,
              value: 1000,
              skus: {sku},
            ).toJson(),
          ),
        });
        batch.insert('pricing_promotion_scopes', {
          'scope': 'sku',
          'scope_id': sku,
          'promotion_id': promo,
        });
      }
      await batch.commit(noResult: true);
    });
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.advanced,
      ),
    );
    for (final (first, second, net) in [
      (0, 1, 16001),
      (1, 2, 13001),
      (0, 2, 14001),
    ]) {
      await app.pricing.savePromotion(
        AdaptivePromotion(
          const IdGenerator().next().value,
          1,
          'Relevant bundle',
          AdaptivePromoKind.bundle,
          value: net,
          components: {ids[first].value: 1, ids[second].value: 1},
        ),
        active: true,
      );
    }
    final price = <int>[], scan = <int>[], checkout = <int>[];
    final overlapping = <int>[];
    var firstQuoteUs = 0;
    var sampledPeakRss = ProcessInfo.currentRss;
    leases.clear();
    final elapsed = Stopwatch()..start();
    for (var run = 0; run <= samples; run++) {
      var draft = await app.cart.open();
      for (final (index, name) in ['A', 'B', 'C'].indexed) {
        final time = Stopwatch()..start();
        final item = await app.search.scan('STRESS-$name');
        expect(item.id, ids[index]);
        draft = await app.cart.add(draft.id, item.id, units: 4);
        if (run > 0) scan.add(time.elapsedMicroseconds);
      }
      expect(draft.total.amountMinor, 86006);
      final time = Stopwatch()..start();
      final read = app.cart.read(draft.id);
      final independent = Stopwatch()..start();
      final lookup = app.search.scan(otherSku).then((item) {
        if (run > 0) overlapping.add(independent.elapsedMicroseconds);
        return item;
      });
      expect((await read).total.amountMinor, 86006);
      if (run > 0) {
        price.add(time.elapsedMicroseconds);
      } else {
        firstQuoteUs = time.elapsedMicroseconds;
      }
      expect((await lookup).id.value, otherId);
      final post = Stopwatch()..start();
      final sale = await app.checkout.submit(
        draft.id,
        draft.revision,
        const CheckoutInput(),
      );
      if (run > 0) checkout.add(post.elapsedMicroseconds);
      expect(sale.total.amountMinor, 86006);
      sampledPeakRss = math.max(sampledPeakRss, ProcessInfo.currentRss);
      await app.cart.next(draft.id);
    }
    int p95(List<int> values) {
      values.sort();
      return values[(values.length * 95 + 99) ~/ 100 - 1];
    }

    final maxLease = leases.fold<int>(0, (a, b) => a > b ? a : b);
    expect((await app.reports.reconcile()).consistent, isTrue);
    return {
      'sku': catalogSize + ids.length,
      'rules': ruleCount + 3,
      'quoteCount': price.length,
      'scanCount': scan.length,
      'quoteP95us': p95(price),
      'firstQuoteUs': firstQuoteUs,
      'scanAndAddP95us': p95(scan),
      'overlapScanP95us': p95(overlapping),
      'checkoutP95us': p95(checkout),
      'maxLeaseUs': maxLease,
      'currentRssBeforeMiB': rssBefore ~/ (1024 * 1024),
      'currentRssAfterMiB': ProcessInfo.currentRss ~/ (1024 * 1024),
      'sampledPeakRssMiB': sampledPeakRss ~/ (1024 * 1024),
      'elapsedMs': elapsed.elapsedMilliseconds,
      'sale': 86006,
    };
  } finally {
    await db.close();
    await factory.deleteDatabase(path);
    await dir.delete(recursive: true);
  }
}
