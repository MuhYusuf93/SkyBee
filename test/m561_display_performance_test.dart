import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/widget_database_fixture.dart';

/// Comparative desktop probe. Timing is host wall time in the widget harness,
/// including SQL and pump scheduling. It does not impose device FPS thresholds.
void main() {
  sqfliteFfiInit();
  testWidgets(
    'measure cashier startup, lookup, checkout, warehouse scrolling and theme',
    (tester) async {
      final directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('m561_display_perf_'),
      ))!;
      late final DatabaseCoordinator db;
      late final AppServices app;
      const sampleCount = 5;
      final startup = <int>[],
          lookups = <int>[],
          sales = <int>[],
          display = <int>[],
          scroll = <int>[];
      final watch = Stopwatch();

      Future<void> until(bool Function() ready) async {
        final deadline = Stopwatch()..start();
        while (!ready() && deadline.elapsed < const Duration(seconds: 25)) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 8)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(ready(), isTrue);
      }

      try {
        final ids = (await tester.runAsync(() async {
          db = DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: '${directory.path}/m5_regression_561.db',
          );
          app = AppServices(db);
          await app.management.configure(
            'Synthetic display timing',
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
          return [
            for (var index = 0; index < 48; index++)
              await app.inventory.create(
                ProductInput(
                  name: 'Sample item ${index.toString().padLeft(2, '0')}',
                  barcode: 'M561-$index',
                  sellingPrice: Money(20000, 'IDR', 0),
                ),
                initialQuantity: 25,
                unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
              ),
          ];
        }))!;
        debugPrint('M561 timing fixture ready');
        final input = find.byKey(const ValueKey('cashier-product-search'));
        for (var i = 0; i < sampleCount; i++) {
          watch
            ..reset()
            ..start();
          await tester.pumpWidget(KasirApp(services: app));
          await until(
            () =>
                input.evaluate().isNotEmpty &&
                tester.element(input).read<CartProvider>().snapshot != null,
          );
          startup.add(watch.elapsedMicroseconds);
          final context = tester.element(input);
          final controller = context.read<AppearanceController>();
          final starting = Theme.of(context).brightness;
          final theme = starting == Brightness.dark
              ? AppearanceTheme.light
              : AppearanceTheme.dark;
          watch.reset();
          controller.preferences = controller.preferences.copyWith(
            theme: theme,
          );
          controller.refreshClock();
          for (var frame = 0; frame < 4; frame++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          display.add(watch.elapsedMicroseconds);
          expect(Theme.of(tester.element(input)).brightness, isNot(starting));
          await drainWidgetDatabase(tester, () async {
            watch.reset();
            final product = await app.search.scan('M561-$i');
            lookups.add(watch.elapsedMicroseconds);
            expectSync(product.id, ids[i]);
            final draft = await app.cart.open();
            final basket = await app.cart.add(draft.id, ids[i]);
            watch.reset();
            final receipt = await app.checkout.submit(
              basket.id,
              basket.revision,
              const CheckoutInput(),
            );
            sales.add(watch.elapsedMicroseconds);
            expectSync(receipt.total.amountMinor, 20000);
            await app.cart.next(basket.id);
          });
          if (i + 1 < sampleCount) {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          }
        }

        final context = tester.element(input);
        final session = context.read<ManagementSessionProvider>();
        var allowed = false;
        session.unlock('8041').then((value) => allowed = value);
        await until(() => allowed);
        Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const InventoryScreen()),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await until(
          () => find
              .byWidgetPredicate(
                (widget) =>
                    widget is Text &&
                    (widget.data?.startsWith('Sample item') ?? false),
              )
              .evaluate()
              .isNotEmpty,
        );
        final list = find
            .descendant(
              of: find.byType(InventoryScreen),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              ),
            )
            .hitTestable()
            .last;
        for (var i = 0; i < sampleCount; i++) {
          watch.reset();
          await tester.drag(list, Offset(0, i.isEven ? -240 : 240));
          await tester.pump(const Duration(milliseconds: 400));
          scroll.add(watch.elapsedMicroseconds);
        }
        expect(tester.takeException(), isNull);
        debugPrint(
          'M561_HOST_TIMINGS ${jsonEncode({'startupUs': startup, 'searchUs': lookups, 'checkoutUs': sales, 'themeUs': display, 'scrollUs': scroll})}',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await drainWidgetDatabase(tester, () async {
          await db.close();
          await databaseFactoryFfi.deleteDatabase(db.databasePath);
          await directory.delete();
        });
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
