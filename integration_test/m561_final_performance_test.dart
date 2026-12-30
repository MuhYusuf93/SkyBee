import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_provider.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:provider/provider.dart';

import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Requires the isolated and paused Android runner');
  }
  testWidgets(
    'shop startup, catalog search, checkout and warehouse response',
    (tester) async {
      tester.testTextInput.register();
      addTearDown(tester.testTextInput.unregister);
      const products = 256, samples = 5;
      final factory = EncryptedFixtureFactory();
      final serial = DateTime.now().microsecondsSinceEpoch;
      final path =
          '${await factory.getDatabasesPath()}/m5_regression_56191_$serial.db';
      var db = DatabaseCoordinator(factory: factory, databasePath: path);
      late AppServices app;
      final times = <String, List<int>>{};
      final watch = Stopwatch()..start();
      void record(String key) =>
          (times[key] ??= []).add(watch.elapsedMicroseconds);
      final input = find.byKey(const ValueKey('cashier-product-search'));

      Future<void> waitUntil(bool Function() ready, String phase) async {
        final deadline = Stopwatch()..start();
        while (!ready() && deadline.elapsed < const Duration(seconds: 60)) {
          await Future<void>.delayed(const Duration(milliseconds: 8));
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(ready(), isTrue, reason: phase);
      }

      try {
        app = AppServices(db);
        await app.management.configure(
          'Synthetic response probe',
          '8041',
          '8041',
        );
        await app.management.unlock('8041');
        await app.settings.setLanguage('en');
        await db.transaction(
          (sql) => sql.update('store_feature_policy', {
            'onboarding_completed': 1,
          }, where: 'id=1'),
        );
        final ids = [
          for (var index = 0; index < products; index++)
            await app.inventory.create(
              ProductInput(
                name: 'Probe item ${index.toString().padLeft(3, '0')}',
                barcode: 'PROBE-561-$index',
                sellingPrice: Money(20000, 'IDR', 0),
              ),
              initialQuantity: 10,
              unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
            ),
        ];
        debugPrint('M5619_TIMING_READY $products');
        for (var index = 0; index < samples; index++) {
          await db.close();
          watch.reset();
          db = DatabaseCoordinator(factory: factory, databasePath: path);
          app = AppServices(db);
          await tester.pumpWidget(KasirApp(services: app));
          await waitUntil(
            () =>
                input.evaluate().isNotEmpty &&
                tester.element(input).read<CartProvider>().snapshot != null,
            'cashier and draft ready',
          );
          record('coldConnectionAndCashierUs');
          watch.reset();
          final list = await app.search.page(
            'Probe item 1',
            indexedFirst: true,
          );
          expect(list.items, isNotEmpty);
          expect(list.items.first.name, startsWith('Probe item 1'));
          record('catalogSearchUs');
          final byCode = await app.search.scan('PROBE-561-$index');
          expect(byCode.id, ids[index]);
          final draft = await app.cart.open();
          final basket = await app.cart.add(draft.id, ids[index]);
          watch.reset();
          expect(
            (await app.checkout.submit(
              basket.id,
              basket.revision,
              const CheckoutInput(),
            )).total.amountMinor,
            20000,
          );
          record('checkoutUs');
          await app.cart.next(basket.id);

          final context = tester.element(input);
          expect(
            await context.read<ManagementSessionProvider>().unlock('8041'),
            isTrue,
          );
          // The benchmark starts the warehouse route without a soft keyboard.
          // This keeps TV and phone viewport comparisons independent of IME.
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pump();
          watch.reset();
          Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const InventoryScreen()),
          );
          final warehouse = find.byType(InventoryScreen);
          final catalog = find.descendant(
            of: warehouse,
            matching: find.byType(CustomScrollView),
          );
          final rows = find.descendant(
            of: find.byType(InventoryScreen),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  (widget.data?.startsWith('Probe item ') ?? false),
            ),
          );
          await waitUntil(
            () => catalog.evaluate().isNotEmpty,
            'warehouse mounted',
          );
          final inventory = tester.element(catalog).read<InventoryProvider>();
          await waitUntil(
            () => !inventory.paging.isLoading,
            'warehouse read finished',
          );
          expect(inventory.paging.error, isNull);
          expect(inventory.paging.items, isNotEmpty);
          final nested = tester.state<NestedScrollViewState>(
            find.descendant(
              of: warehouse,
              matching: find.byType(NestedScrollView),
            ),
          );
          if (rows.evaluate().isEmpty) {
            // The TV viewport can lay out only the controls at the top.
            // Bring the first existing product rows into the lazy viewport.
            final listPosition = nested.innerController.position;
            for (var step = 0; rows.evaluate().isEmpty && step < 6; step++) {
              final next =
                  listPosition.pixels + listPosition.viewportDimension / 2;
              listPosition.jumpTo(next.clamp(0, listPosition.maxScrollExtent));
              await tester.pump(const Duration(milliseconds: 16));
            }
            debugPrint('M5619_CATALOG_REVEALED $index');
          }
          await waitUntil(
            () => rows.evaluate().isNotEmpty,
            'warehouse rows laid out',
          );
          record('warehouseFirstRowsUs');
          await tester.pumpAndSettle();
          final inner = Scrollable.of(tester.element(rows.first)).position;
          double offset() => nested.outerController.offset + inner.pixels;
          final before = offset();
          final viewport = tester.getRect(find.byType(InventoryScreen));
          watch.reset();
          await tester.dragFrom(
            Offset(viewport.center.dx, viewport.top + viewport.height * .73),
            const Offset(0, -240),
          );
          await tester.pump(const Duration(milliseconds: 16));
          record('warehouseDragUs');
          expect(offset(), greaterThan(before));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
        debugPrint(
          'M5619_PERF_RESULT ${jsonEncode({'products': products, 'samplesPerSeries': samples, 'timings': times})}',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
