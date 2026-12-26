import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/app_version.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/application/cashier_search_trace.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/cashier/presentation/deep_cashier_search_screen.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/catalog/presentation/live_product_overlay.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/l10n/app_localizations.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

String _id(int n) => '51620000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

List<int> _statistics(List<int> values) {
  final sorted = [...values]..sort();
  int percentile(int p) => sorted[(sorted.length * p / 100).ceil() - 1];
  return [sorted.length, percentile(50), percentile(95), sorted.last];
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !CashierSearchTrace.enabled) {
    throw StateError('Isolated SQLCipher search trace fixture required');
  }
  testWidgets(
    'equivalent V84 checkout and active Global search distributions',
    (tester) async {
      const measured = 20;
      const catalogSize = 10000;
      const detailed = bool.fromEnvironment('KASIR_M5163_MEASURE');
      const leaseSample = #m5162LeaseSample;
      final series = <String, List<int>>{};
      void record(String key, int value) => (series[key] ??= []).add(value);
      final root = await Directory(
        await getDatabasesPath(),
      ).createTemp('m5162_perf_');
      final path = '${root.path}/fixture.db';
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      final db = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        encryption: EncryptedDatabase(
          path,
          platform: platform,
          keyName: 'm5162-perf',
        ),
        gate: AndroidDatabaseGate(platform),
        onLeaseTiming: (wait, held) {
          final sample = Zone.current[leaseSample] as List<int>?;
          if (sample != null) {
            sample[0] += wait.inMicroseconds;
            sample[1] += held.inMicroseconds;
          }
        },
        onLeaseBreakdown: detailed
            ? (timing) {
                final sample = Zone.current[leaseSample] as List<int>?;
                if (sample != null) {
                  sample[2] += timing.processWait.inMicroseconds;
                  sample[3] += timing.gateWait.inMicroseconds;
                  if (timing.queuedAhead > sample[4]) {
                    sample[4] = timing.queuedAhead;
                  }
                }
              }
            : null,
      );
      final app = AppServices(db, backupPlatform: platform);
      final cart = CartProvider(app.cart);
      final observer = RouteObserver<ModalRoute<dynamic>>();
      final nav = GlobalKey<NavigatorState>();
      final global = DeepSearchRequest(query: 'kopi');
      try {
        await app.management.configure(
          'Synthetic performance store',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.growing,
          ),
        );
        const barcode = '00489191';
        final sku = await app.inventory.create(
          ProductInput(
            name: 'Synthetic sale SKU',
            barcode: barcode,
            sellingPrice: Rupiah(10000),
          ),
          initialQuantity: 30,
          unitCost: CostAmount.fromRupiah(Rupiah(4000)),
        );
        await app.pricing.savePromotion(
          AdaptivePromotion(
            const IdGenerator().next().value,
            1,
            'Synthetic 10 percent',
            AdaptivePromoKind.percent,
            value: 1000,
            skus: {sku.value},
          ),
          active: true,
        );
        final group = EntityId(_id(catalogSize + 1));
        await db.transaction(
          (sql) =>
              sql.insert('product_groups', {'id': group.value, 'name': 'Aqua'}),
        );
        for (var offset = 0; offset < catalogSize; offset += 400) {
          await db.transaction((sql) async {
            final batch = sql.batch();
            for (var i = offset + 1; i <= offset + 400; i++) {
              final name = switch (i) {
                1 => 'Aqua 600 ml',
                2 => 'Aqua 1500 ml',
                3 => 'Kopi Bubuk 600 ml',
                _ =>
                  '${['Kopi Bubuk', 'Sabun Lemon', 'Air Mineral', 'Rice Bag'][i % 4]} varian $i',
              };
              batch.insert('products', {
                'id': _id(i),
                'name': name,
                'sku': 'SYNTH-$i',
                'normalized_name': normalizeName(name),
                'compact_name': normalizeName(name).replaceAll(' ', ''),
                'selling_price_rupiah': 10000,
                'created_at': 1,
                'updated_at': 1,
                'stock_quantity': 12,
                if (i <= 2) ...{
                  'product_group_id': group.value,
                  'size_milli': i == 1 ? 600000 : 1500000,
                  'size_unit': 'ml',
                },
              });
            }
            await batch.commit(noResult: true);
          });
        }
        expect(await cart.open(), isTrue);
        await tester.pumpWidget(
          Provider<AppServices>.value(
            value: app,
            child: Provider<RouteObserver<ModalRoute<dynamic>>>.value(
              value: observer,
              child: MaterialApp(
                navigatorKey: nav,
                navigatorObservers: [observer],
                locale: const Locale('en'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: const Scaffold(
                  body: Text('Synthetic performance fixture'),
                ),
              ),
            ),
          ),
        );

        Future<T> overlap<T>(
          String label,
          Future<T> Function() operation, {
          required bool sample,
        }) async {
          final active = Completer<void>();
          CashierSearchTrace.onPhase = (phase) {
            if (phase == 'deep.sql.start' && !active.isCompleted) {
              active.complete();
            }
          };
          final pending = app.search.deepPage(global);
          try {
            await Future.any([
              active.future,
              pending.then((_) {
                if (!active.isCompleted) {
                  throw StateError('Global SQL did not overlap');
                }
              }),
            ]);
            final lease = List<int>.filled(5, 0);
            final watch = Stopwatch()..start();
            final result = await runZoned(
              operation,
              zoneValues: {leaseSample: lease},
            );
            if (sample) {
              record(label, watch.elapsedMicroseconds);
              if (label == 'checkout') {
                record('checkoutQueue', lease[0]);
                record('checkoutExecution', lease[1]);
                if (detailed) {
                  record('checkoutProcessWait', lease[2]);
                  record('checkoutFileGateWait', lease[3]);
                  record('checkoutMaxQueuedAhead', lease[4]);
                }
              }
            }
            expect((await pending).items, isNotEmpty);
            return result;
          } finally {
            CashierSearchTrace.onPhase = null;
          }
        }

        for (var i = -2; i < measured; i++) {
          final sample = i >= 0;
          await overlap('barcode', () async {
            final exact = await app.search.scan(barcode);
            expect(exact.id, sku);
            expect(await cart.add(exact.id), isTrue);
          }, sample: sample);
          await overlap('quick', () async {
            final result = await app.search.page(
              'aqua',
              order: ProductSearchOrder.adaptive,
              indexedFirst: true,
              includeTypos: false,
            );
            expect(result.items.any((item) => item.id.value == _id(1)), isTrue);
          }, sample: sample);
          await overlap('scoped', () async {
            final result = await app.search.deepPage(
              DeepSearchRequest(groupId: group, rankingHint: 'aqua 600 ml'),
            );
            expect(result.items.map((item) => item.id.value), [_id(1), _id(2)]);
          }, sample: sample);
          final payment = CheckoutProvider(cart, app.cart, app.checkout);
          try {
            await payment.exact();
            final sale = await overlap(
              'checkout',
              payment.submit,
              sample: sample,
            );
            expect(sale?.total.amountMinor, 9000, reason: payment.error);
            expect(sale?.cashTender?.received.amountMinor, 9000);
          } finally {
            payment.dispose();
          }
          expect(await cart.next(), isTrue);
          final route = MaterialPageRoute<void>(
            builder: (_) => DeepCashierSearchScreen(global: global, cart: cart),
          );
          final timer = Stopwatch()..start();
          unawaited(nav.currentState!.push(route));
          final skeleton = find.byType(ProductSearchSkeleton);
          final result = find.textContaining('Kopi Bubuk');
          int? feedback;
          while (timer.elapsed < const Duration(seconds: 8)) {
            await tester.pump();
            if (skeleton.evaluate().isNotEmpty) {
              feedback ??= timer.elapsedMicroseconds;
            }
            if (result.evaluate().isNotEmpty) break;
            await Future<void>.delayed(const Duration(milliseconds: 8));
          }
          expect(result, findsWidgets);
          if (sample && feedback != null) record('feedback', feedback);
          nav.currentState!.pop();
          await tester.pumpAndSettle();
        }
        await db.read((sql) async {
          expect(await sql.query('sale_transactions'), hasLength(measured + 2));
          await DatabaseValidation.integrity(sql);
        });
        expect((await app.inventory.detail(sku)).quantity, 8);
        debugPrint(
          'M5162_PERF_RESULT ${jsonEncode({'sourceBuild': appVersion, 'schema': db.schemaVersion, 'catalog': catalogSize + 1, 'activeGlobal': 'kopi', 'warmups': 2, 'columns': 'n,p50us,p95us,maxus', for (final metric in series.entries) metric.key: _statistics(metric.value)})}',
        );
        if (detailed) {
          for (final metric in series.entries) {
            debugPrint(
              'M5163_PERF_RAW ${metric.key} ${jsonEncode(metric.value)}',
            );
          }
        }
        if (const bool.fromEnvironment('KASIR_M5163_RECEIVING')) {
          await app.management.unlock('0001');
          for (var i = -2; i < measured; i++) {
            var draft = await app.inventory.createReceiptDraft();
            draft = await app.inventory.addReceiptDraftProduct(
              draft.id,
              draft.revision,
              sku,
            );
            draft = await app.inventory.updateReceiptDraftLine(
              draft.id,
              draft.revision,
              draft.lines.single.id,
              input: StockInput(1),
              cost: CostAmount.fromRupiah(Rupiah(4000)),
            );
            final id = await overlap(
              'receiving',
              () => app.inventory.confirmReceiptDraft(draft.id, draft.revision),
              sample: i >= 0,
            );
            expect((await app.inventory.receiptDraft(draft.id)).receiptId, id);
          }
          final received = await app.inventory.detail(sku);
          expect(received.quantity, 30);
          expect(
            received.valueMicros,
            CostAmount.fromRupiah(Rupiah(4000)).micros * 30,
          );
          await db.read(DatabaseValidation.integrity);
          debugPrint(
            'M5163_RECEIVING ${jsonEncode({'catalog': catalogSize + 1, 'warmups': 2, 'samplesUs': series['receiving'], 'quantity': received.quantity, 'valueMicros': received.valueMicros})}',
          );
        }
      } finally {
        CashierSearchTrace.onPhase = null;
        await tester.pumpWidget(const SizedBox.shrink());
        cart.dispose();
        await db.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
