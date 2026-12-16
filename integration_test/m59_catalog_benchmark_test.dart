import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';

import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  if (const bool.fromEnvironment('KASIR_M59_CHECKOUT_OVERLAP')) {
    _overlap();
    return;
  }

  test(
    'M59 measure catalog stages and event-loop latency on Android SQLCipher',
    () async {
      final factory = EncryptedFixtureFactory();
      final directory = await Directory(
        await factory.getDatabasesPath(),
      ).createTemp('m59_bench_');
      final leases = <int>[];
      final database = DatabaseCoordinator(
        factory: factory,
        databasePath: '${directory.path}/m5_regression_591.db',
        onLeaseTiming: (_, held) => leases.add(held.inMicroseconds),
      );
      final app = AppServices(database);
      try {
        await app.management.configure('SYNTHETIC BENCHMARK', '0001', '0001');
        await app.management.unlock('0001');
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(
            enforced: true,
            stockMode: StockMode.off,
            cost: false,
          ),
        );
        for (final rows in [1000, 10000, 50000]) {
          final csv = StringBuffer('Name,SKU,Selling price\n');
          for (var i = 0; i < rows; i++) {
            csv.writeln('Synthetic item $rows/$i,M59-$rows-$i,1000');
          }
          final bytes = Uint8List.fromList(utf8.encode(csv.toString()));
          const tick = Duration(milliseconds: 20);
          final elapsed = Stopwatch()..start();
          var lastTick = 0;
          var maxGap = 0;
          // A timer on the calling isolate captures scheduler stalls during
          // decode, mapping, preview and commit without implying frame timing.
          final probe = Timer.periodic(tick, (_) {
            final now = elapsed.elapsedMicroseconds;
            maxGap = max(maxGap, now - lastTick);
            lastTick = now;
          });
          try {
            final sheet = (await compute(
              CatalogMapping.decode,
              bytes,
            )).sheets.single;
            final decoded = elapsed.elapsedMicroseconds;
            final header = sheet.rows.first;
            leases.clear();
            final plan = await app.inventory.previewCatalog(
              data: CatalogData.products,
              sheet: sheet,
              header: header,
              delimited: true,
              mapping: CatalogMapping.suggest(
                CatalogData.products,
                header,
                sheet.rows.skip(1),
              ),
              options: const CatalogImportOptions(),
            );
            final previewed = elapsed.elapsedMicroseconds;
            final previewLease = leases.reduce(max);
            leases.clear();
            final posted = await app.inventory.postCatalog(plan);
            elapsed.stop();
            final committed = elapsed.elapsedMicroseconds;
            maxGap = max(maxGap, committed - lastTick);
            expect(plan.total, rows);
            expect(posted, 100);
            debugPrint(
              jsonEncode({
                'sourceRows': rows,
                'bytes': bytes.length,
                'postedRows': posted,
                'decodeMs': decoded / 1000,
                'previewMs': (previewed - decoded) / 1000,
                'maxPreviewLeaseMs': previewLease / 1000,
                'commitMs': (committed - previewed) / 1000,
                'maxCommitLeaseMs': leases.reduce(max) / 1000,
                'maxEventLoopGapMs': maxGap / 1000,
                'maxRssProcess': ProcessInfo.maxRss,
              }),
            );
          } finally {
            probe.cancel();
          }
        }
      } finally {
        await database.close();
        await factory.deleteDatabase(database.databasePath);
        await directory.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}

/// One comparable 100-row preview per mode. Start checkout while the import
/// holds its first transaction and verify its persisted amount and resume.
void _overlap() {
  testWidgets(
    'M59 compare catalog database ownership and concurrent checkout',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('M59 synthetic checkout'))),
      );
      await tester.runAsync(() async {
        final factory = EncryptedFixtureFactory();
        final directory = await Directory(
          await factory.getDatabasesPath(),
        ).createTemp('m59_overlap_');
        final leases = <int>[];
        final database = DatabaseCoordinator(
          factory: factory,
          databasePath: '${directory.path}/m5_regression_592.db',
          onLeaseTiming: (_, held) => leases.add(held.inMicroseconds),
        );
        final app = AppServices(database);
        try {
          await app.management.configure('SYNTHETIC OVERLAP', '0001', '0001');
          await app.management.unlock('0001');
          await app.settings.saveFeaturePolicy(
            const StoreFeaturePolicy(
              enforced: true,
              stockMode: StockMode.off,
              cost: false,
            ),
          );
          final product = await app.inventory.create(
            ProductInput(
              name: 'Checkout fixture',
              sku: 'M59-SALE',
              sellingPrice: Rupiah(5000),
            ),
            stockTracking: false,
          );
          var cart = await app.cart.open();
          for (final legacy in [true, false]) {
            final inventory = legacy
                ? InventoryService(
                    database,
                    app.management,
                    catalogCommitRows: 100,
                  )
                : app.inventory;
            final mode = legacy ? 'single' : 'bounded';
            cart = await app.cart.add(cart.id, product);
            final csv = StringBuffer('Name,SKU,Selling price\n');
            for (var index = 0; index < 1000; index++) {
              csv.writeln('Synthetic $mode $index,M59-$mode-$index,1000');
            }
            final sheet = CatalogMapping.decode(
              Uint8List.fromList(utf8.encode(csv.toString())),
            ).sheets.single;
            final header = sheet.rows.first;
            final mapping = CatalogMapping.suggest(
              CatalogData.products,
              header,
              sheet.rows.skip(1),
            );
            Future<CatalogImportPlan> preview() => inventory.previewCatalog(
              data: CatalogData.products,
              sheet: sheet,
              header: header,
              mapping: mapping,
              delimited: true,
              options: const CatalogImportOptions(),
            );
            final plan = await preview();
            var posts = 0;
            Future<void>? checkout;
            final elapsed = Stopwatch()..start();
            var searchMs = 0.0, checkoutMs = 0.0;
            var revisionChanged = false;
            leases.clear();
            try {
              await inventory.postCatalog(
                plan,
                committed: (count) => posts += count,
                progress: (_) {
                  checkout ??= () async {
                    final busy = Stopwatch()..start();
                    final found = await app.inventory.lookupCode('M59-SALE');
                    expect(found?.id, product);
                    searchMs = busy.elapsedMicroseconds / 1000;
                    final sale = await app.checkout.submit(
                      cart.id,
                      cart.revision,
                      const CheckoutInput(),
                    );
                    expect(sale.total.amountMinor, 5000);
                    checkoutMs = busy.elapsedMicroseconds / 1000;
                  }();
                },
              );
            } on AppError catch (error) {
              expect(error.message, 'm59ReviewAgain');
              revisionChanged = true;
            }
            expect(checkout, isNotNull);
            await checkout;
            final maxLease = leases.reduce(max) / 1000;
            expect(revisionChanged, !legacy);
            expect(posts, legacy ? 100 : inInclusiveRange(2, 4));
            debugPrint(
              jsonEncode({
                'mode': mode,
                'rowsPosted': posts,
                'maxLeaseMs': maxLease,
                'exactCodeMs': searchMs,
                'checkoutMs': checkoutMs,
                'elapsedMs': elapsed.elapsedMicroseconds / 1000,
                'processPeakRss': ProcessInfo.maxRss,
              }),
            );
            final resumed = await preview();
            expect(resumed.alreadyPosted, posts);
            expect(resumed.count(CatalogDisposition.add), 100 - posts);
            if (legacy) cart = await app.cart.next(cart.id);
          }
        } finally {
          await database.close();
          await factory.deleteDatabase(database.databasePath);
          await directory.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
