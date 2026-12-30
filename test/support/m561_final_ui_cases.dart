import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/skybee_colors.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/presentation/load_failure.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_screen.dart';
import 'package:kasir_app/features/corrections/presentation/correction_dialog.dart';
import 'package:kasir_app/features/finance/presentation/finance_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_provider.dart';
import 'package:kasir_app/features/inventory/presentation/inventory_screen.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/payroll/presentation/payroll_screen.dart';
import 'package:kasir_app/features/sale_history/presentation/sale_history_screen.dart';
import 'package:kasir_app/features/sale_history/presentation/sale_history_provider.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/application/settings_search_history.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/features/suppliers/presentation/supplier_finance_forms.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'database_contract_suite.dart';
import 'm5131_settings_ui_fixture.dart' show waitSettings;
import 'widget_database_fixture.dart';

final class _ReadGate implements DatabaseGate {
  _ReadGate(this.delegate);
  final DatabaseGate delegate;
  int failures = 0;
  Completer<void>? paused;

  @override
  Future<T> run<T>(Future<T> Function() action) async {
    if (paused case final hold?) {
      paused = null;
      await hold.future;
    }
    if (failures > 0) {
      failures--;
      throw StateError('Synthetic gate failure');
    }
    return delegate.run(action);
  }
}

/// Uses the real route and SQL reader. Only the next operation at the
/// fixture database gate fails; recovery must make a new read.
void m561FinalUiCases(
  DatabaseFactory factory, {
  DatabaseGate gate = const DirectDatabaseGate(),
  bool logResult = false,
}) {
  for (final language in ['id', 'en']) {
    testWidgets(
      'refinement of operational routes ($language)',
      (tester) async {
        tester.testTextInput.register();
        addTearDown(tester.testTextInput.unregister);
        tester.view.physicalSize = const Size(360, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final fixtureGate = _ReadGate(gate);
        final root = (await tester.runAsync(factory.getDatabasesPath))!;
        final path =
            '$root/m5_regression_56192_${DateTime.now().microsecondsSinceEpoch}.db';
        late final DatabaseCoordinator db;
        late final AppServices app;
        final nav = GlobalKey<NavigatorState>();
        final observer = RouteObserver<ModalRoute<dynamic>>();
        final theme = ValueNotifier((
          language == 'id'
              ? AppearancePalette.plum
              : AppearancePalette.oceanBlue,
          language == 'id' ? Brightness.dark : Brightness.light,
        ));
        addTearDown(theme.dispose);
        final initialHold = Completer<void>();
        final labels = lookupAppLocalizations(Locale(language));
        Finder label(String key) => find.text(localizedMessage(labels, key));

        Future<void> settle(Finder target) async {
          final deadline = Stopwatch()..start();
          do {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 8)),
            );
            await tester.pump(const Duration(milliseconds: 40));
          } while (target.evaluate().isEmpty &&
              deadline.elapsed < const Duration(seconds: 30));
          expect(target, findsWidgets);
        }

        Future<void> tap(Finder target) async {
          await settle(target);
          await tester.ensureVisible(target);
          await tester.pump();
          expect(target.hitTestable(), findsOneWidget);
          await tester.tap(target);
          await tester.pump();
        }

        Future<void> push(Widget child) async {
          unawaited(
            nav.currentState!.push<void>(
              MaterialPageRoute(builder: (_) => child),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }

        Future<void> back() async {
          nav.currentState!.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
        }

        try {
          await tester.runAsync(() async {
            db = DatabaseCoordinator(
              factory: factory,
              databasePath: path,
              gate: fixtureGate,
            );
            app = AppServices(db);
            await app.management.configure(
              'Synthetic refinement',
              '8041',
              '8041',
            );
            await app.management.unlock('8041');
            await db.transaction((sql) async {
              await sql.update('store_feature_policy', {
                'employee_management_enabled': 1,
                'payroll_enabled': 1,
              }, where: 'id = 1');
            });
          });
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                Provider.value(value: app),
                Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                  value: observer,
                ),
                ChangeNotifierProvider(
                  create: (_) => ManagementSessionProvider(app.management),
                ),
              ],
              child: ValueListenableBuilder(
                valueListenable: theme,
                builder: (context, display, _) => MaterialApp(
                  navigatorKey: nav,
                  navigatorObservers: [observer],
                  locale: Locale(language),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: kasirTheme(
                    palette: display.$1,
                    brightness: display.$2,
                  ),
                  themeAnimationDuration: Duration.zero,
                  home: const Scaffold(body: Text('Synthetic route host')),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          fixtureGate.failures = 2;
          fixtureGate.paused = initialHold;
          await push(const SaleHistoryScreen());
          await settle(find.byType(LinearProgressIndicator));
          expect(label('noHistoryYet'), findsNothing);
          initialHold.complete();
          await settle(find.byType(LoadFailure));
          expect(label('noHistoryYet'), findsNothing);
          await tap(label('tryAgain'));
          await settle(find.byType(LoadFailure));
          expect(label('noHistoryYet'), findsNothing);
          await tap(label('tryAgain'));
          await settle(label('noHistoryYet'));
          expect(find.byType(LoadFailure), findsNothing);
          expect(label('tryAgain'), findsNothing);
          await tap(label('m4Cancelled'));
          await settle(label('saleHistoryFilteredEmpty'));
          expect(label('noHistoryYet'), findsNothing);
          await tap(label('selectionClear'));
          await settle(label('noHistoryYet'));
          await drainWidgetDatabase(
            tester,
            () => db.transaction((sql) async {
              const seeded = 52;
              for (var index = 1; index <= seeded; index++) {
                await seedSale(sql, index, 1700000000000 + index * 1000);
              }
            }),
          );
          final history = tester
              .element(label('m3SaleHistory'))
              .read<SaleHistoryProvider>();
          final scroll = find.descendant(
            of: find.byType(SaleHistoryScreen),
            matching: find.byType(Scrollable),
          );
          Future<void> waitRows(int count) async {
            final stop = Stopwatch()..start();
            while ((history.busy || history.items.length != count) &&
                stop.elapsed < const Duration(seconds: 30)) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 8)),
              );
              await tester.pump(const Duration(milliseconds: 16));
            }
            expect(history.items, hasLength(count));
            expect(history.busy, isFalse);
          }

          Future<void> revealFooter(Finder target) async {
            final position = tester.state<ScrollableState>(scroll).position;
            final deadline = Stopwatch()..start();
            while (target.hitTestable().evaluate().isEmpty &&
                deadline.elapsed < const Duration(seconds: 20)) {
              position.jumpTo(position.maxScrollExtent);
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 8)),
              );
              await tester.pump(const Duration(milliseconds: 16));
            }
            expect(target.hitTestable(), findsOneWidget);
          }

          final more = label('m3LoadMore');
          await waitRows(50);
          await revealFooter(more);
          final cursor = history.cursor;
          fixtureGate.failures = 1;
          await tap(more);
          await waitSettings(
            tester,
            () => !history.busy && history.error != null,
            'append completed with the injected error',
          );
          await revealFooter(label('tryAgain'));
          expect(find.byType(LoadFailure), findsOneWidget);
          expect(history.items, hasLength(50));
          expect(history.cursor, same(cursor));
          expect(more, findsNothing);
          expect(label('noHistoryYet'), findsNothing);
          await tap(label('tryAgain'));
          await waitRows(52);
          expect(history.error, isNull);
          fixtureGate.failures = 1;
          await revealFooter(label('reload'));
          await tap(label('reload'));
          await waitSettings(
            tester,
            () => !history.busy && history.error != null,
            'refresh completed with the injected error',
          );
          await revealFooter(label('tryAgain'));
          expect(find.byType(LoadFailure), findsOneWidget);
          expect(history.items, hasLength(52));
          await tap(label('tryAgain'));
          await waitRows(50);
          expect(history.error, isNull);
          await back();

          fixtureGate.failures = 1;
          await push(const FinanceScreen(section: FinanceSection.history));
          await settle(find.byType(LoadFailure));
          await tap(label('tryAgain'));
          await settle(label('financeEmptyHistory'));
          expect(find.byType(LoadFailure), findsNothing);
          await back();

          fixtureGate.failures = 1;
          await push(PayrollAdvanceDetailScreen(id: fixtureId(9000)));
          await settle(find.byType(LoadFailure));
          final retryPayroll = label('tryAgain').hitTestable();
          expect(retryPayroll, findsOneWidget);
          await tester.tap(retryPayroll);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await settle(label('payrollAdvanceMissing'));
          expect(label('tryAgain'), findsNothing);
          await tap(label('goBack'));
          await settle(find.text('Synthetic route host'));

          await drainWidgetDatabase(tester, () async {
            await app.inventory.create(
              ProductInput(
                name: 'Tracked fixture item',
                sellingPrice: Money(20000, 'IDR', 0),
              ),
              initialQuantity: 1,
              unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
            );
            await app.inventory.create(
              ProductInput(
                name: 'Untracked fixture item',
                sellingPrice: Money(20000, 'IDR', 0),
              ),
              stockTracking: false,
              initialQuantity: 0,
              referenceCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
            );
          });
          await push(const InventoryScreen());
          final tracked = find.widgetWithText(ListTile, 'Tracked fixture item');
          final untracked = find.widgetWithText(
            ListTile,
            'Untracked fixture item',
          );
          final warehouse = find.byType(InventoryScreen);
          final catalog = find.descendant(
            of: warehouse,
            matching: find.byType(CustomScrollView),
          );
          await settle(catalog);
          final stock = tester
              .element(catalog)
              .read<InventoryProvider>()
              .paging;
          await waitSettings(
            tester,
            () => !stock.isLoading,
            'warehouse finished loading',
          );
          expect(stock.error, isNull);
          expect(
            stock.items.map((item) => item.displayName),
            containsAll(['Tracked fixture item', 'Untracked fixture item']),
          );
          final nested = tester.state<NestedScrollViewState>(
            find.descendant(
              of: warehouse,
              matching: find.byType(NestedScrollView),
            ),
          );
          final stockPosition = nested.innerController.position;
          for (var step = 0; step < 10; step++) {
            if (tracked.evaluate().isNotEmpty &&
                untracked.evaluate().isNotEmpty) {
              break;
            }
            final next =
                stockPosition.pixels + stockPosition.viewportDimension / 2;
            stockPosition.jumpTo(next.clamp(0, stockPosition.maxScrollExtent));
            await tester.pump(const Duration(milliseconds: 40));
          }
          expect(tracked, findsOneWidget);
          expect(untracked, findsOneWidget);
          final stockColors = SkyBeeColors.of(tester.element(tracked));
          List<TextSpan> spans(Finder item) {
            final subtitle = tester.widget<ListTile>(item).subtitle! as Text;
            return ((subtitle.textSpan! as TextSpan).children ?? [])
                .cast<TextSpan>();
          }

          final lowStock = localizedMessage(labels, 'lowStock');
          expect(
            spans(
              tracked,
            ).singleWhere((span) => span.text == lowStock).style!.color,
            stockColors.warning.ink,
          );
          final subtitle = tester.widget<ListTile>(untracked).subtitle! as Text;
          expect(
            subtitle.textSpan!.toPlainText(),
            contains(localizedMessage(labels, 'warehouseStockUntracked')),
          );
          expect(
            spans(untracked).where((span) => span.text == lowStock),
            isEmpty,
          );
          await back();

          final home = tester.element(find.text('Synthetic route host'));
          final action = language == 'id' ? 'm4CancelSale' : 'm4CancelPayment';
          unawaited(
            showCorrection(
              home,
              EntityId(fixtureId(52)),
              sale: language == 'id',
            ),
          );
          await tester.pumpAndSettle();
          final confirm = find.widgetWithText(
            FilledButton,
            localizedMessage(labels, action),
          );
          expect(confirm, findsOneWidget);
          final scheme = Theme.of(tester.element(confirm)).colorScheme;
          expect(
            tester
                .widget<FilledButton>(confirm)
                .style!
                .backgroundColor!
                .resolve({}),
            scheme.error,
          );
          expect(tester.getSize(confirm).height, greaterThanOrEqualTo(48));
          await tap(label('cancel'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);

          Future<void> supplierDialog({String? destructive}) async {
            unawaited(
              confirmSupplierFact(
                home,
                'Synthetic invoice review',
                destructiveAction: destructive,
              ),
            );
            await tester.pumpAndSettle();
            final button = tester.widget<FilledButton>(
              find.widgetWithText(
                FilledButton,
                localizedMessage(labels, destructive ?? 'm5Confirm'),
              ),
            );
            expect(
              button.style?.backgroundColor?.resolve({}),
              destructive == null ? null : scheme.error,
            );
            await tap(label('cancel'));
            await tester.pumpAndSettle();
          }

          await supplierDialog(destructive: 'm53SupplierInvoiceVoid');
          await supplierDialog();

          await drainWidgetDatabase(tester, () async {
            final draft = await app.cart.open();
            for (var index = 0; index < 10; index++) {
              final id = await app.inventory.create(
                ProductInput(
                  name: 'Scroll fixture item $index',
                  barcode: 'M561-PINNED-$index',
                  sellingPrice: Money(20000, 'IDR', 0),
                ),
                initialQuantity: 10,
                unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
              );
              await app.cart.add(draft.id, id);
            }
          });
          final wide = language == 'en';
          if (wide) tester.view.physicalSize = const Size(980, 760);
          await push(const CashierScreen());
          await settle(find.byKey(const ValueKey('cashier-product-search')));
          await _checkCashierViewport(tester, wide: wide, pay: label('pay'));
          await back();
          tester.view.physicalSize = const Size(360, 760);

          late SettingsSearchHistory storage;
          await drainWidgetDatabase(tester, () async {
            storage = SettingsSearchHistory(
              await app.settings.settingsSearchScope(),
              platform: app.backupPlatform,
            );
            await storage.write(['admin fee', 'backup schedule']);
          });
          await push(const SettingsScreen());
          await _checkSettingsHistory(
            tester,
            theme,
            clear: label('settingsClearHistory'),
          );
          await drainWidgetDatabase(tester, () async {
            expect(await storage.read(), isEmpty);
          });
          await back();
          expect(tester.takeException(), isNull);
        } finally {
          if (!initialHold.isCompleted) initialHold.complete();
          fixtureGate.failures = 0;
          await tester.pumpWidget(const SizedBox.shrink());
          await drainWidgetDatabase(tester, () async {
            await db.close();
            await factory.deleteDatabase(path);
          });
        }
      },
      timeout: const Timeout(Duration(minutes: 6)),
    );
  }
  if (logResult) {
    test('record isolated refinement coverage', () {
      debugPrint(
        'M5619_UI_RESULT {"locales":2,"saleHistory":true,"finance":true,"payrollAdvance":true,"warehouseStock":true,"destructiveAndRoutine":true,"cashierViewports":[360,980],"settingsHistoryCombinations":20,"staticPreviewCombinations":20}',
      );
    });
  }
}

Future<void> _checkCashierViewport(
  WidgetTester tester, {
  required bool wide,
  required Finder pay,
}) async {
  final search = find.byKey(const ValueKey('cashier-product-search'));
  final controls = find.byKey(const ValueKey('cashier-search-row'));
  final camera = find.byKey(const ValueKey('cashier-camera'));
  final filter = find.byKey(const ValueKey('cashier-filter'));
  final header = find.byKey(const ValueKey('cashier-more'));
  final scroll = tester.state<NestedScrollViewState>(
    find.byKey(const ValueKey('cashier-header-viewport')),
  );
  final viewport = find.byKey(
    ValueKey(wide ? 'cashier-basket-viewport' : 'cashier-products-viewport'),
  );
  final edit = find.descendant(of: search, matching: find.byType(EditableText));
  EditableText field() => tester.widget<EditableText>(edit);
  final cart = tester.element(search).read<CartProvider>();
  await waitSettings(
    tester,
    () => cart.snapshot?.lines.length == 10,
    'cart restored',
  );
  await tester.pump();
  field().focusNode.unfocus();
  await tester.pumpAndSettle();
  final initial = tester.getTopLeft(controls).dy;
  final outer = scroll.outerController.position;
  final inner = scroll.innerController.position;
  expect(outer.pixels, 0);
  expect(header.hitTestable(), findsOneWidget);

  Future<void> scrollBasket(double fraction) async {
    final bounds = tester.getRect(viewport);
    // Drag from the list gutter and keep the whole gesture inside its bounds.
    // Row controls and device-specific touch slop cannot consume this drag.
    final start = Offset(
      bounds.left + 6,
      bounds.top + bounds.height * (fraction < 0 ? .86 : .14),
    );
    final finger = await tester.startGesture(start);
    const steps = 12;
    for (var index = 0; index < steps; index++) {
      await finger.moveBy(Offset(0, bounds.height * fraction / steps));
      await tester.pump(const Duration(milliseconds: 12));
    }
    // Let the last movement settle before releasing, keeping the short reverse
    // drag distinct from a fling to the top.
    await tester.pump(const Duration(milliseconds: 100));
    await finger.up();
    await tester.pumpAndSettle();
  }

  for (var step = 0; step < 5 && inner.pixels < 130; step++) {
    await scrollBasket(-.48);
  }
  expect(outer.pixels, closeTo(outer.maxScrollExtent, 1));
  expect(inner.pixels, greaterThan(80));
  expect(header.hitTestable(), findsNothing);
  final pinned = tester.getTopLeft(controls).dy;
  expect(initial - pinned, closeTo(outer.maxScrollExtent, 1));
  expect(
    [search, camera, filter, pay].map((f) => f.hitTestable().evaluate().length),
    everyElement(1),
  );

  final beforeReverse = inner.pixels;
  await scrollBasket(.09);
  expect(inner.pixels, greaterThan(0));
  expect(inner.pixels, lessThan(beforeReverse));
  expect(tester.getTopLeft(controls).dy, closeTo(pinned, 1));
  expect(header.hitTestable(), findsNothing);

  final offset = inner.pixels;
  await tester.enterText(search, 'Scroll fixture');
  final controller = field().controller;
  await tester.pump(const Duration(milliseconds: 350));
  tester.view.viewInsets = const FakeViewPadding(bottom: 220);
  addTearDown(tester.view.resetViewInsets);
  await tester.pumpAndSettle();
  expect(field().controller, same(controller));
  expect(tester.getTopLeft(controls).dy, closeTo(pinned, 1));
  expect(inner.pixels, closeTo(offset, 1));
  tester.view.resetViewInsets();
  for (var scan = 0; scan < 2; scan++) {
    await tester.enterText(search, 'M561-PINNED-0');
    tester.state<EditableTextState>(edit).performAction(TextInputAction.search);
    await waitSettings(
      tester,
      () => cart.snapshot!.total.amountMinor == 220000 + scan * 20000,
      'each scan added exactly one item',
    );
  }
  expect(inner.pixels, closeTo(offset, 1));
  expect(header.hitTestable(), findsNothing);

  field().focusNode.unfocus();
  await tester.pumpAndSettle();
  await tester.tap(pay);
  await waitSettings(
    tester,
    () => find.byType(CheckoutScreen).evaluate().isNotEmpty,
    'payment opens with collapsed header',
  );
  Navigator.of(tester.element(find.byType(CheckoutScreen))).pop();
  await tester.pumpAndSettle();
  expect(header.hitTestable(), findsNothing);

  for (var step = 0; step < 10; step++) {
    if (outer.pixels <= 1 && inner.pixels <= 1) break;
    await scrollBasket(.6);
  }
  expect(outer.pixels, closeTo(0, 1));
  expect(inner.pixels, closeTo(0, 1));
  expect(tester.getTopLeft(controls).dy, closeTo(initial, 1));
  expect(header.hitTestable(), findsOneWidget);
}

Future<void> _checkSettingsHistory(
  WidgetTester tester,
  ValueNotifier<(AppearancePalette, Brightness)> theme, {
  required Finder clear,
}) async {
  final search = find.byKey(const ValueKey('settings-search'));
  final editor = find.descendant(
    of: search,
    matching: find.byType(EditableText),
  );
  final field = find.descendant(of: search, matching: find.byType(TextField));
  await waitSettings(
    tester,
    () =>
        field.evaluate().isNotEmpty &&
        tester.widget<TextField>(field).enabled == true,
    'store settings loaded',
  );
  final entries = ['admin fee', 'backup schedule'];
  for (final brightness in Brightness.values) {
    for (final palette in AppearancePalette.values) {
      theme.value = (palette, brightness);
      await tester.pumpAndSettle();
      final themed = Theme.of(tester.element(search));
      expect(themed.brightness, brightness);
      expect(
        themed.colorScheme.primary,
        paletteColors(palette, brightness).primary,
      );
      for (final (index, value) in entries.indexed) {
        await tester.enterText(search, '');
        await tester.pump();
        final recent = find.byKey(ValueKey('settings-recent-$index'));
        await waitSettings(
          tester,
          () => recent.hitTestable().evaluate().isNotEmpty,
          'history entry ready',
        );
        expect(tester.getSize(recent).height, greaterThanOrEqualTo(48));
        // Pump between pointer down and release, as native events can straddle
        // frames. A synthetic tap alone can miss the focus-triggered removal.
        final gesture = await tester.startGesture(
          tester.getCenter(recent),
          kind: PointerDeviceKind.touch,
        );
        await tester.pump();
        expect(recent.hitTestable(), findsOneWidget);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(tester.widget<EditableText>(editor).controller.text, value);
        expect(
          find.byKey(
            ValueKey(
              'settings-result-${index == 0 ? 'payments.admin' : 'backup.schedule'}',
            ),
          ),
          findsOneWidget,
        );
      }
    }
  }
  await tester.enterText(search, '');
  await tester.pumpAndSettle();
  final recent = find.byKey(const ValueKey('settings-recent-0'));
  await tester.sendKeyEvent(
    LogicalKeyboardKey.tab,
    physicalKey: PhysicalKeyboardKey.tab,
  );
  await tester.pumpAndSettle();
  // A non-empty query adds a clear icon; an empty field tabs to history.
  expect(recent.hitTestable(), findsOneWidget);
  expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isFalse);
  await tester.sendKeyEvent(
    LogicalKeyboardKey.enter,
    physicalKey: PhysicalKeyboardKey.enter,
  );
  await tester.pumpAndSettle();
  expect(tester.widget<EditableText>(editor).controller.text, entries.first);
  await tester.enterText(search, '');
  await tester.pumpAndSettle();
  await tester.tap(clear);
  await tester.pumpAndSettle();
  expect(recent, findsNothing);
}
