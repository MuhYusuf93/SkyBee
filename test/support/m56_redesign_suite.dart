import 'package:kasir_app/features/settings/presentation/settings_provider.dart';
import 'package:kasir_app/features/management/presentation/management_screen.dart';
import 'package:kasir_app/features/management/presentation/task_pattern_screen.dart';
import 'package:kasir_app/features/store_reset/presentation/store_reset_screen.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_screen.dart';
import 'package:kasir_app/features/cashier/presentation/receipt_view.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/features/inventory/presentation/product_form.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/reports/domain/grouped_profit.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/presentation/currency_selector.dart';
import 'package:kasir_app/features/settings/presentation/settings_screen.dart';
import 'package:kasir_app/l10n/localization.dart';

import 'widget_database_fixture.dart';

void m56RedesignSuite(DatabaseFactory factory) {
  late Directory fixture;
  late DatabaseCoordinator db;
  late AppServices app;
  var fixtureReleased = false;
  Money idr(int minor) => Money(minor, 'IDR', 0);

  setUp(() async {
    fixtureReleased = false;
    fixture = await Directory.systemTemp.createTemp('kasir_m56_redesign_');
    db = DatabaseCoordinator(
      factory: factory,
      databasePath:
          '${fixture.path}/m5_regression_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    app = AppServices(db);
    await app.management.configure('PUBLIC M56 FIXTURE', '0001', '0001');
    await app.management.unlock('0001');
  });

  Future<void> releaseFixture() async {
    if (fixtureReleased) return;
    await db.close();
    await factory.deleteDatabase(db.databasePath);
    await fixture.delete();
    fixtureReleased = true;
  }

  tearDown(releaseFixture);

  Future<void> waitFor(WidgetTester tester, bool Function() ready) async {
    final watch = Stopwatch()..start();
    while (!ready() && watch.elapsed < const Duration(seconds: 45)) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 12)),
      );
      await tester.pump(const Duration(milliseconds: 24));
    }
    expectSync(ready(), isTrue);
  }

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(finder.hitTestable());
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets(
    'M57 locked currency and direct danger keep store data intact',
    (tester) async {
      final product = (await tester.runAsync(
        () => app.inventory.create(
          ProductInput(name: 'PUBLIC CURRENCY LOCK', sellingPrice: idr(12500)),
        ),
      ))!;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppServices>.value(value: app),
            ChangeNotifierProvider(
              create: (_) => ManagementSessionProvider(app.management),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SettingsScreen(),
          ),
        ),
      );
      final context = tester.element(find.byType(SettingsScreen));
      await waitFor(
        tester,
        () => key('currency-read-only').evaluate().isNotEmpty,
      );
      expectSync(find.byType(DropdownButtonFormField<String>), findsNothing);
      await tap(tester, find.byTooltip(tr(context, 'm57CurrencyInfo')));
      expectSync(
        find.textContaining(tr(context, 'currencyConversionRequired')),
        findsOneWidget,
      );
      await tap(tester, find.text(tr(context, 'close')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        key('settings-m53ResetTitle'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(tester, key('settings-m53ResetTitle'));
      await waitFor(
        tester,
        () =>
            find.byType(StoreResetScreen).evaluate().isNotEmpty &&
            find
                .descendant(
                  of: find.byType(StoreResetScreen),
                  matching: find.byType(LinearProgressIndicator),
                )
                .evaluate()
                .isEmpty,
      );
      final delete = tester.widget<FilledButton>(key('reset-delete'));
      expectSync(delete.onPressed, isNull);

      // Opening the route must leave the coordinator and product data intact.
      // Let the route's queued access checks drain before shutting down its DB.
      List<Map<String, Object?>>? rows;
      unawaited(
        db
            .read(
              (sql) => sql.query(
                'products',
                where: 'id=?',
                whereArgs: [product.value],
              ),
            )
            .then((result) => rows = result),
      );
      await waitFor(tester, () => rows != null);
      expectSync(rows, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    },
    skip: !Platform.isAndroid,
  ); // The reset route depends on Android's protected store.

  testWidgets(
    'M57 owner coach mark reaches expanded setting and remembers completion',
    (tester) async {
      Widget mount(ManagementSessionProvider session) => MultiProvider(
        providers: [
          Provider<AppServices>.value(value: app),
          ChangeNotifierProvider.value(value: session),
        ],
        child: const MaterialApp(
          locale: Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ManagementScreen(),
        ),
      );
      final session = ManagementSessionProvider(app.management);
      try {
        final authorized = await tester.runAsync(() async {
          app.management.lock();
          await expectLater(
            app.settings.operatingModelTourSeen(),
            throwsA(anything),
          );
          await app.management.unlock('0001');
          return true;
        });
        expectSync(authorized, isTrue);
        await tester.pumpWidget(mount(session));
        final screen = tester.element(find.byType(ManagementScreen));
        final advance = find.text(tr(screen, 'm57TourNext'));
        await waitFor(tester, () => advance.evaluate().isNotEmpty);
        await tap(tester, advance);
        await tester.pumpAndSettle();
        final entry = key('settings-m53TaskPattern');
        await waitFor(tester, () => entry.evaluate().isNotEmpty);
        final settings = tester.element(find.byType(SettingsScreen));
        await tap(
          tester,
          find.descendant(
            of: find.byType(SettingsScreen),
            matching: find.text(tr(settings, 'm57TourNext')),
          ),
        );
        await waitFor(
          tester,
          () => find.byType(TaskPatternScreen).evaluate().isNotEmpty,
        );
        expectSync(find.byType(TaskPatternScreen), findsOneWidget);
        final done = find.text(tr(screen, 'm57TourDone'));
        await tap(tester, done);
        await waitFor(tester, () => done.evaluate().isEmpty);
        await tester.runAsync(() async {
          expectSync(await app.settings.operatingModelTourSeen(), isTrue);
          expectSync((await app.settings.featurePolicy()).taskPattern, 1);
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(mount(session));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump();
        expectSync(advance, findsNothing);
        await tester.pumpWidget(const SizedBox());
      } finally {
        session.dispose();
      }
    },
    skip: !Platform.isAndroid,
  ); // Exercise the real installation-local preference bridge.

  testWidgets('M56 split keypad, explicit debt, one scan and one commit', (
    tester,
  ) async {
    final member = (await tester.runAsync(() async {
      final category = await app.inventory.saveMaster(
        MasterKind.category,
        'PUBLIC CATEGORY',
      );
      final shelf = await app.inventory.saveMaster(
        MasterKind.shelf,
        'PUBLIC RACK',
      );
      await app.inventory.create(
        ProductInput(
          name: 'PUBLIC ITEM',
          sellingPrice: idr(90000),
          categoryId: category,
          shelfId: shelf,
          sku: 'PUBLIC-SCAN-001',
        ),
        initialQuantity: 7,
        unitCost: CostAmount.fromMoney(idr(1000)),
      );
      final member = await app.members.create(
        const MemberInput(name: 'PUBLIC MEMBER', phone: '081234567890'),
      );
      app.management.lock();
      return member;
    }))!;
    tester.testTextInput.register();
    await tester.pumpWidget(KasirApp(services: app));
    final input = find.descendant(
      of: key('cashier-product-search'),
      matching: find.byType(TextField),
    );
    await waitFor(tester, () => input.evaluate().isNotEmpty);
    final cart = tester.element(input).read<CartProvider>();
    await waitFor(tester, () => cart.snapshot != null && !cart.busy);
    tester.widget<TextField>(input).focusNode!.unfocus();
    await tester.pump();
    for (final action in ['cashier-camera', 'cashier-filter']) {
      final button = tester.widget<IconButton>(key(action));
      final shape = button.style!.shape!.resolve({}) as RoundedRectangleBorder;
      expectSync(shape.borderRadius, BorderRadius.circular(12));
    }
    final favorites = find.text(
      tr(tester.element(input), 'm54CashierFavorites'),
    );
    expectSync(favorites, findsOneWidget);
    expectSync(
      find.ancestor(of: favorites, matching: find.byType(OutlinedButton)),
      findsNothing,
    );
    await tester.enterText(input, 'PUBLIC-SCAN-001');
    await drainWidgetDatabase(
      tester,
      () => tester.testTextInput.receiveAction(TextInputAction.search),
    );
    await waitFor(
      tester,
      () =>
          cart.snapshot?.lines.singleOrNull?.quantity == 1 &&
          tester.widget<TextField>(input).controller!.text.isEmpty,
    );
    expectSync(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
    final product = cart.snapshot!.lines.single.product.id;
    final line = key('cart-row-${product.value}');
    expectSync(
      find.ancestor(of: line, matching: find.byType(Card)),
      findsOneWidget,
    );
    expectSync(
      find.descendant(of: line, matching: find.byIcon(Icons.info_outline)),
      findsOneWidget,
    );

    await tap(tester, key('cashier-more'));
    expectSync(key('cashier-menu-sale-returns'), findsOneWidget);
    expectSync(find.byIcon(Icons.print_outlined).hitTestable(), findsNothing);
    await tap(tester, key('cashier-more-close'));
    await waitFor(tester, () => key('cashier-more-close').evaluate().isEmpty);
    final local = tester.element(input);
    final pay = find.widgetWithText(FilledButton, tr(local, 'pay'));
    await waitFor(tester, () => pay.hitTestable().evaluate().isNotEmpty);
    await tap(tester, pay);
    await waitFor(
      tester,
      () =>
          find.byType(CheckoutScreen).evaluate().isNotEmpty &&
          key('checkout-confirm').evaluate().isNotEmpty,
    );
    final confirm = key('checkout-confirm');
    final state = tester.element(confirm).read<CheckoutProvider>();
    await waitFor(
      tester,
      () =>
          state.drawerReady && state.roundingReady && state.amounts.isNotEmpty,
    );
    await tap(tester, find.text(tr(tester.element(confirm), 'm51QuickCash')));
    final addNote = key('cash-denomination-50000');
    await tap(tester, addNote);
    await tap(tester, addNote);
    expectSync(state.tender?.amountMinor, 100000);
    final minus = key('cash-minus-50000');
    await tap(tester, minus);
    await tap(tester, minus);
    expectSync(state.tender?.amountMinor, 0);
    expectSync(tester.widget<IconButton>(minus).onPressed, isNull);
    await tap(tester, find.text(tr(tester.element(confirm), 'm51Numpad')));
    await tap(tester, key('checkout-method-null'));
    final split = find.text(tr(tester.element(confirm), 'm56Split')).last;
    await waitFor(tester, () => split.evaluate().isNotEmpty);
    await tap(tester, split);
    await tap(tester, key('cash-tender'));
    await tap(tester, find.widgetWithText(OutlinedButton, '3'));
    await tap(tester, find.widgetWithText(OutlinedButton, '000'));
    expectSync(state.tender?.amountMinor, 3000);
    await tap(tester, key('checkout-external-target'));
    expectSync(tester.testTextInput.isVisible, isFalse);
    await tap(tester, find.widgetWithText(OutlinedButton, '5'));
    await tap(tester, find.widgetWithText(OutlinedButton, '000'));
    expectSync(state.nonCash?.amount.amountMinor, 5000);
    expectSync(state.tender?.amountMinor, 3000);
    state.customer(member);
    await tester.pump();
    await tap(tester, key('checkout-manual-confirmation'));
    expectSync(state.nonCashReady, isTrue);
    expectSync(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tap(tester, key('checkout-record-shortfall'));
    expectSync(state.calculation?.debt.amountMinor, 82000);
    expectSync(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tap(tester, find.widgetWithText(OutlinedButton, '0'));
    expectSync(state.allowExternalDebt, isFalse);
    expectSync(state.nonCashReady, isFalse);
    expectSync(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tap(tester, key('cash-backspace'));
    await tap(tester, key('checkout-manual-confirmation'));
    await tap(tester, key('checkout-record-shortfall'));
    final submit = tester.widget<FilledButton>(confirm).onPressed!;
    submit();
    submit();
    await waitFor(
      tester,
      () =>
          cart.snapshot?.completedId != null &&
          !state.submitting &&
          find.byType(ReceiptView).evaluate().isNotEmpty,
    );
    expectSync(tester.takeException(), isNull);
    await drainWidgetDatabase(tester, () async {
      final rows = await db.read((sql) => sql.query('sale_transactions'));
      expectSync(rows.length, 1);
      final receipt = await app.checkout.receipt(
        EntityId(rows.single['id'] as String),
      );
      expectSync(receipt.total.amountMinor, 90000);
      expectSync(receipt.paid.amountMinor, 8000);
    });
    await tester.pumpWidget(const SizedBox());
    // Close and delete this fixture while its widget-zone work can still run.
    await drainWidgetDatabase(tester, releaseFixture);
  });

  testWidgets('M56 Store & Identity repeatedly collapses and reopens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(406, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppServices>.value(value: app),
          ChangeNotifierProvider(
            create: (_) => ManagementSessionProvider(app.management),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData.dark(useMaterial3: true),
          home: const SettingsScreen(),
        ),
      ),
    );
    final context = tester.element(find.byType(SettingsScreen));
    final header = find.text(tr(context, 'settingsStoreOperations'));
    await waitFor(tester, () {
      final selector = find.byType(CurrencySelector, skipOffstage: false);
      return selector.evaluate().isNotEmpty &&
          !tester.element(selector).read<SettingsProvider>().busy;
    });
    await tester.tap(header);
    await tester.pumpAndSettle();
    final otherCurrency = find.text(tr(context, 'ringgitCurrency'));
    final nameField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == tr(context, 'storeName'),
    );
    final currency = find.descendant(
      of: find.byType(CurrencySelector),
      matching: find.byType(DropdownButtonFormField<String>),
    );
    await waitFor(
      tester,
      () =>
          nameField.evaluate().isNotEmpty &&
          tester.widget<TextField>(nameField).controller?.text ==
              'PUBLIC M56 FIXTURE',
    );

    await tester.enterText(nameField, 'PUBLIC UNSAVED NAME');
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(header);
      await tester.tap(header);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      await tester.pumpAndSettle();
      expectSync(tester.takeException(), isNull);
      expectSync(currency.hitTestable(), findsNothing);

      await tester.tap(header);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      await tester.pumpAndSettle();
      expectSync(tester.takeException(), isNull);
      expectSync(
        tester.widget<TextField>(nameField).controller?.text,
        'PUBLIC UNSAVED NAME',
      );

      await tester.tap(currency.hitTestable());
      await tester.pumpAndSettle();
      expectSync(otherCurrency.hitTestable(), findsOneWidget);
      expectSync(tester.takeException(), isNull);
      Navigator.of(tester.element(currency)).pop();
      await tester.pumpAndSettle();
      expectSync(tester.takeException(), isNull);
    }
    String? savedName;
    unawaited(app.settings.storeName().then((value) => savedName = value));
    await waitFor(tester, () => savedName != null);
    expectSync(savedName, 'PUBLIC M56 FIXTURE');
    await tester.pumpWidget(const SizedBox());
  });

  test(
    'M56 grouped gross profit preserves dates, cost and receipt supplier attribution',
    () async {
      final category = await app.inventory.saveMaster(
        MasterKind.category,
        'PUBLIC DRINKS',
      );
      final primary = await app.inventory.saveMaster(
        MasterKind.supplier,
        'PUBLIC PRIMARY',
      );
      final actual = await app.inventory.saveMaster(
        MasterKind.supplier,
        'PUBLIC SOURCE',
      );
      final product = await app.inventory.create(
        ProductInput(
          name: 'PUBLIC WATER',
          sellingPrice: idr(90000),
          categoryId: category,
          masterSupplierId: primary,
          supplierIds: [primary, actual],
        ),
        initialQuantity: 0,
      );
      await app.inventory.receive(
        product,
        2,
        CostAmount.fromMoney(idr(1000)),
        operationKey: 'public-m56-receipt',
        supplierId: actual,
      );
      final cart = await app.cart.open();
      final filled = await app.cart.add(cart.id, product);
      await app.checkout.submit(filled.id, filled.revision, CheckoutInput());
      final report = await app.reports.currentMonth();
      Future<GroupProfitPage> page(
        ProfitGrouping grouping, {
        String search = '',
        ReportFilter? filter,
      }) => app.reports.groupedProfit((
        filter: filter ?? report,
        grouping: grouping,
        search: search,
      ));
      expect(
        (await page(ProfitGrouping.product)).items.single.grossProfitMicros,
        BigInt.from(89000) * BigInt.from(CostAmount.scale),
      );
      expect(
        (await page(ProfitGrouping.category, search: 'drinks')).items.single.id,
        category.value,
      );
      expect(
        (await page(ProfitGrouping.supplier)).items.single.id,
        actual.value,
      );
      expect(
        (await page(ProfitGrouping.supplier, search: 'primary')).items,
        isEmpty,
      );
      final day = app.reports.access.clock
          .today(await app.reports.timeZone())
          .iso;
      final included = await app.reports.period(
        CalendarDate(day),
        CalendarDate(day),
      );
      final excluded = ReportFilter(
        start: UtcInstant.fromMilliseconds(included.start.milliseconds - 1),
        end: included.start,
      );
      expect(
        (await page(ProfitGrouping.product, filter: included)).items,
        hasLength(1),
      );
      expect(
        (await page(ProfitGrouping.product, filter: excluded)).items,
        isEmpty,
      );
    },
  );

  group('M56 product form', () {
    setUp(() async {
      final baseline = await app.settings.featurePolicy();
      await app.settings.saveFeaturePolicy(
        StoreFeaturePolicy(enforced: true, revision: baseline.revision),
      );
    });
    testWidgets(
      'M56 reverting product tracking leaves the form pristine',
      (tester) async {
        await tester.pumpWidget(KasirApp(services: app));
        final input = key('cashier-product-search');
        await waitFor(tester, () => input.evaluate().isNotEmpty);
        final context = tester.element(input);
        final nav = Navigator.of(context);
        final saved = tr(context, 'saveProduct');
        final tracking = tr(context, 'm53TrackThisProduct');
        nav.push<void>(MaterialPageRoute(builder: (_) => const ProductForm()));
        await tester.pump(const Duration(milliseconds: 400));
        final toggle = find.widgetWithText(CheckboxListTile, tracking);
        await waitFor(tester, () => toggle.evaluate().isNotEmpty);
        expectSync(
          find.widgetWithText(FilledButton, saved).hitTestable(),
          findsOneWidget,
        );
        await tap(tester, toggle);
        expectSync(tester.widget<CheckboxListTile>(toggle).value, isFalse);
        await tap(tester, toggle);
        expectSync(tester.widget<CheckboxListTile>(toggle).value, isTrue);
        unawaited(nav.maybePop());
        await waitFor(
          tester,
          () => find.byType(ProductForm).evaluate().isEmpty,
        );
        expectSync(find.byType(AlertDialog), findsNothing);
        var drained = false;
        unawaited(db.read((_) async {}).then((_) => drained = true));
        await waitFor(tester, () => drained);
        await tester.pumpWidget(const SizedBox());
      },
      skip: !Platform.isAndroid,
    );
  });

  test(
    'M56 stock and expiry filters operate before keyset pagination',
    () async {
      final cost = CostAmount.fromMoney(idr(1000));
      for (var index = 0; index < 3; index++) {
        await app.inventory.create(
          ProductInput(
            name: 'PUBLIC LOW ${index + 1}',
            sellingPrice: idr(90000),
            minStock: 4,
          ),
          initialQuantity: 1,
          unitCost: cost,
        );
      }
      final near = await app.inventory.create(
        ProductInput(
          name: 'PUBLIC EXPIRY',
          sellingPrice: idr(90000),
          expiryEnabled: true,
        ),
        initialQuantity: 0,
      );
      final time = app.management.clock.now.add(const Duration(days: 2));
      final day = app.management.clock.dateAt(
        time.millisecondsSinceEpoch,
        'Asia/Jakarta',
      );
      await app.inventory.receive(
        near,
        3,
        cost,
        operationKey: 'public-m56-near',
        expiry: day,
      );
      final low = WarehouseFilter(
        stock: WarehouseStockFilter.low,
        namePrefix: 'public low',
      );
      final first = await app.inventory.warehousePage(low, null, pageSize: 2);
      final next = await app.inventory.warehousePage(
        low,
        first.nextCursor!,
        pageSize: 2,
      );
      expect(
        [...first.items, ...next.items].map((item) => item.id).toSet(),
        hasLength(3),
      );
      final expiry = await app.inventory.warehousePage(
        WarehouseFilter(stock: WarehouseStockFilter.approachingExpiry),
        null,
      );
      expect(expiry.items.single.id, near);
      expect(expiry.items.single.nearExpiry, 3);
    },
  );
}
