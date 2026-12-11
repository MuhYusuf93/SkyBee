import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/core/money/money_field.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_screen.dart';
import 'package:kasir_app/features/cashier/presentation/deep_cashier_search_screen.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/cashier/presentation/cash_pad.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'support/database_contract_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late DatabaseCoordinator db;
  late AppServices services;
  late CartSnapshot snapshot;
  late Map<String, Object?> preferences;
  setUp(() async {
    db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    services = AppServices(db);
    await db.transaction((dbTxn) async {
      await dbTxn.insert('products', {
        ...productRow(1, 'Original user product'),
        'stock_quantity': 5,
        'inventory_value_micros': 0,
      });
      await dbTxn.insert('stock_batches', {
        'id': fixtureId(100),
        'product_id': fixtureId(1),
        'received_quantity': 5,
        'remaining_quantity': 5,
        'received_at': 1,
      });
    });
    final draft = await services.cart.open();
    snapshot = await services.cart.add(draft.id, EntityId(fixtureId(1)));
    preferences = await services.settings.preferences();
  });
  // SQLite replies arrive in real time, but continuations and frames also
  // need the widget clock. An animated loading indicator cannot be settled
  // until that work has finished.
  Future<void> waitFor(
    WidgetTester tester,
    bool Function() ready,
    String operation,
  ) async {
    final elapsed = Stopwatch()..start();
    while (!ready() && elapsed.elapsed < const Duration(seconds: 12)) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(ready(), isTrue, reason: operation);
  }

  void layoutTest(String description, WidgetTesterCallback body) {
    testWidgets(description, (tester) async {
      try {
        await body(tester);
      } finally {
        await tester.pumpWidget(const SizedBox());
        // Drain the coordinator before testWidgets destroys its FakeAsync
        // zone, even if a layout assertion or an earlier frame failed.
        var closed = false;
        Object? closeError;
        db.close().then<void>(
          (_) => closed = true,
          onError: (Object error, StackTrace _) {
            closeError = error;
            closed = true;
          },
        );
        await waitFor(tester, () => closed, 'Close layout fixture database');
        if (closeError != null) throw closeError!;
      }
    });
  }

  Widget app(
    Widget child,
    String language, {
    RouteObserver<ModalRoute<dynamic>>? observer,
  }) => MultiProvider(
    providers: [
      Provider<AppServices>.value(value: services),
      if (observer != null)
        Provider<RouteObserver<ModalRoute<dynamic>>>.value(value: observer),
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(services.settings, {
          ...preferences,
          'ui_language': language,
        }),
      ),
    ],
    child: MaterialApp(
      theme: kasirTheme(),
      navigatorObservers: [?observer],
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: child,
    ),
  );
  for (final language in ['id', 'en']) {
    layoutTest(
      'checkout $language 320x568 text2x keyboard conditional fields and live money',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.view.viewInsets = const FakeViewPadding(bottom: 160);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.view.resetViewInsets);
        final cart = CartProvider(services.cart)..snapshot = snapshot;
        addTearDown(cart.dispose);
        await tester.runAsync(() async {
          await tester.pumpWidget(app(CheckoutScreen(cart: cart), language));
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        await tester.pumpAndSettle();
        expect(
          find.byType(TextField),
          findsNothing,
        ); // Paid full has no customer/cash fields.
        final form = tester
            .element(find.byType(CheckoutScreen))
            .read<CartProvider?>();
        expect(
          form,
          isNull,
        ); // Cart exists inside the payment flow, not at app root.
        final state = tester
            .element(find.byType(CashPad))
            .read<CheckoutProvider>();
        await tester.runAsync(() async {
          for (final digit in ['1', '0', '0', '0']) {
            await state.key(digit);
          }
        });
        await tester.pumpAndSettle();
        expect(state.tender!.amountMinor, 1000);
        expect(find.byType(MoneyField), findsNothing);
        await tester.runAsync(() async {
          await tester.pumpWidget(
            app(CheckoutScreen(cart: cart), language == 'id' ? 'en' : 'id'),
          );
          await Future<void>.delayed(const Duration(milliseconds: 80));
        });
        await tester.pumpAndSettle();
        expect(state.tender!.amountMinor, 1000);
        expect(find.byKey(const ValueKey('cash-tender')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  layoutTest('Cashier Layers and Back preserve search focus and draft', (
    tester,
  ) async {
    final group = fixtureId(200);
    final found = EntityId(fixtureId(2));
    final standalone = EntityId(fixtureId(4));
    await tester.runAsync(
      () => db.transaction((sql) async {
        await sql.insert('product_groups', {
          'id': group,
          'name': 'Fixture tea group',
        });
        await sql.insert('products', {
          ...productRow(2, 'Fixture tea 400 g'),
          'product_group_id': group,
          'size_milli': 400000,
          'size_unit': 'g',
          'stock_tracking_enabled': 0,
          'stock_quantity': 999,
          'reference_cost_micros': 1000000,
        });
        await sql.insert('products', {
          ...productRow(3, 'Fixture tea 800 g'),
          'product_group_id': group,
          'size_milli': 800000,
          'size_unit': 'g',
          'stock_tracking_enabled': 0,
          'stock_quantity': 999,
          'reference_cost_micros': 1000000,
        });
        await sql.insert('products', {
          ...productRow(4, 'Standalone fixture tea 400 g'),
          'stock_tracking_enabled': 0,
          'stock_quantity': 999,
          'reference_cost_micros': 1000000,
        });
      }),
    );
    await tester.pumpWidget(
      app(const CashierScreen(), 'en', observer: RouteObserver()),
    );
    final input = find.descendant(
      of: find.byKey(const ValueKey('cashier-product-search')),
      matching: find.byType(TextField),
    );
    await waitFor(tester, () => input.evaluate().isNotEmpty, 'Open cashier');
    await tester.enterText(input, 'fixture tea 400 g');
    await tester.pump(const Duration(milliseconds: 350));
    final groupedRow = find.byKey(ValueKey(found));
    final standaloneRow = find.byKey(ValueKey(standalone));
    final layer = find.descendant(
      of: groupedRow,
      matching: find.byTooltip('View product group'),
    );
    await waitFor(
      tester,
      () => layer.hitTestable().evaluate().isNotEmpty,
      'Find group action on matching Quick suggestion',
    );
    expect(standaloneRow, findsOneWidget);
    expect(
      find.descendant(
        of: standaloneRow,
        matching: find.byTooltip('View product group'),
      ),
      findsNothing,
    );

    final inputFocus = tester.widget<TextField>(input).focusNode!;
    expect(inputFocus.hasFocus, isTrue);
    await tester.tap(layer);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Group search'), findsOneWidget);
    expect(inputFocus.hasFocus, isFalse);
    final sibling = find.textContaining('Fixture tea 800 g');
    await waitFor(
      tester,
      () => sibling.evaluate().isNotEmpty,
      'Show 800 g alternative without filtering by the original 400 g query',
    );
    final scopedInput = find.descendant(
      of: find.byType(DeepCashierSearchScreen),
      matching: find.byType(TextField),
    );
    await tester.enterText(scopedInput, 'different scoped query');
    expect(
      tester.widget<TextField>(scopedInput).controller!.text,
      'different scoped query',
    );
    await tester.pump(const Duration(milliseconds: 320));
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await waitFor(
      tester,
      () => input.hitTestable().evaluate().isNotEmpty && inputFocus.hasFocus,
      'Restore cashier input focus after Back',
    );
    expect(
      tester.widget<TextField>(input).controller!.text,
      'fixture tea 400 g',
    );
    final cart = tester.element(input).read<CartProvider>();
    expect(cart.snapshot?.id, snapshot.id);
    expect(cart.snapshot?.revision, snapshot.revision);
    expect(
      cart.snapshot?.lines.single.product.id,
      snapshot.lines.single.product.id,
    );
    expect(cart.snapshot?.lines.single.quantity, 1);
  });

  for (final size in [
    const Size(320, 568),
    const Size(1024, 768),
    const Size(568, 320),
  ]) {
    layoutTest(
      'cashier adaptive $size text2x keyboard total reachable and no overflow',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.view.viewInsets = const FakeViewPadding(bottom: 120);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpWidget(app(const CashierScreen(), 'en'));
        await waitFor(
          tester,
          () => find.text('Pay').evaluate().isNotEmpty,
          'Load cashier draft and recovery before asserting layout',
        );
        await tester.pumpAndSettle();
        expect(find.text('Pay').hitTestable(), findsOneWidget);
        final exception = tester.takeException();
        if (exception is FlutterError) {
          // ignore: avoid_print
          print(
            exception.diagnostics.map((node) => node.toStringDeep()).join('\n'),
          );
        }
        expect(exception, isNull);
      },
    );
  }
}
