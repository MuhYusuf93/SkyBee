import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/inventory/domain/purchase_cost_hint.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/inventory/presentation/product_form.dart';
import 'package:kasir_app/features/inventory/presentation/receipt_line_editor.dart';
import 'package:kasir_app/features/onboarding/presentation/onboarding_restore_screen.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/reports/domain/grouped_profit.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_app/features/reports/domain/report_profit.dart';
import 'package:kasir_app/features/reports/presentation/report_profit_value.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

void m573PurchaseProfitSuite(DatabaseFactory factory) {
  const sqlFixtureTimeout = Timeout(Duration(minutes: 3));
  late Directory directory;
  late DatabaseCoordinator db;
  late AppServices app;
  late DateTime now;
  final day1 = CalendarDate('2026-12-12');
  final day2 = CalendarDate('2026-12-13');
  final day3 = CalendarDate('2026-12-14');
  Money money(int minor) => Money(minor, 'IDR', 0);
  CostAmount cost(int minor) => CostAmount.fromMoney(money(minor));
  BigInt micros(int minor) =>
      BigInt.from(minor) * BigInt.from(CostAmount.scale);

  AppServices services(DatabaseCoordinator database) => AppServices(
    database,
    clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
  );

  setUp(() async {
    now = DateTime.utc(2026, 12, 12, 6);
    // Android can reclaim cache on the low-space test handset while SQLite
    // still has its file open. Use a unique directory in the fixture DB root.
    final parent = Platform.isAndroid
        ? await Directory(
            await factory.getDatabasesPath(),
          ).create(recursive: true)
        : Directory.systemTemp;
    directory = await parent.createTemp('kasir_m573_');
    db = DatabaseCoordinator(
      factory: factory,
      databasePath: '${directory.path}/m5_regression_573.db',
    );
    app = services(db);
    await app.management.configure('SYNTHETIC M573', '0001', '0001');
    await app.management.unlock('0001');
    await app.settings.saveFeaturePolicy(
      const StoreFeaturePolicy(
        enforced: true,
        stockMode: StockMode.partial,
        cost: false,
      ),
    );
  });

  tearDown(() async {
    await db.close();
    await factory.deleteDatabase(db.databasePath);
    await directory.delete(recursive: true);
  });

  ProductInput product(String name, int price, {EntityId? category}) =>
      ProductInput(
        name: name,
        sellingPrice: money(price),
        categoryId: category,
      );

  Future<EntityId> stocked(
    String name,
    int price,
    int? buy, {
    EntityId? category,
    EntityId? supplier,
  }) async {
    final id = await app.inventory.create(
      product(name, price, category: category),
      initialQuantity: 0,
    );
    await app.inventory.receive(
      id,
      4,
      buy == null ? null : cost(buy),
      confirmedFree: buy == 0,
      supplierId: supplier,
      operationKey: 'receive-$name',
    );
    return id;
  }

  Future<void> waitFor(WidgetTester tester, bool Function() ready) async {
    final watch = Stopwatch()..start();
    while (!ready() && watch.elapsed < const Duration(seconds: 25)) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(ready(), isTrue);
  }

  for (final (language, blank) in [('id', true), ('en', false)]) {
    testWidgets(
      'M573 $language product form stores optional cost with ${blank ? 'blank' : 'zero'} initial stock',
      (tester) async {
        await tester.runAsync(() async {
          await app.settings.setLanguage(language);
          await app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(
              template: StoreProfileTemplate.growing,
            ),
          );
        });
        tester.testTextInput.register();
        await tester.pumpWidget(KasirApp(services: app));
        final home = find.byType(CashierScreen);
        await waitFor(tester, () => home.evaluate().isNotEmpty);
        final nav = Navigator.of(tester.element(home));
        nav.push<void>(MaterialPageRoute(builder: (_) => const ProductForm()));
        await tester.pump(const Duration(milliseconds: 400));
        final screen = find.byType(ProductForm);
        await waitFor(
          tester,
          () =>
              screen.evaluate().isNotEmpty &&
              find
                  .byKey(const ValueKey('product-policy-loading'))
                  .evaluate()
                  .isEmpty,
        );
        final context = tester.element(screen);
        Finder field(String key) => find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              {
                tr(context, key),
                '${tr(context, key)} (IDR)',
              }.contains(widget.decoration?.labelText),
        );
        Future<void> enter(String key, String value) async {
          final target = field(key);
          final scroll = find
              .descendant(of: screen, matching: find.byType(ListView))
              .first;
          await tester.scrollUntilVisible(
            target,
            120,
            scrollable: find
                .descendant(of: scroll, matching: find.byType(Scrollable))
                .first,
          );
          await tester.enterText(target, value);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pump();
        }

        await enter('productName', 'SYNTHETIC optional form');
        await enter('sellingPrice', '3500');
        await enter('purchasePricePerUnit', '2800');
        if (blank) {
          expect(
            tester.widget<TextField>(field('initialQuantity')).controller!.text,
            isEmpty,
          );
        } else {
          await enter('initialQuantity', '0');
        }
        await tester.tap(
          find
              .widgetWithText(FilledButton, tr(context, 'saveProduct'))
              .hitTestable(),
        );
        await tester.pump(const Duration(milliseconds: 400));
        await waitFor(tester, () => screen.evaluate().isEmpty);
        late InventoryProduct created;
        await tester.runAsync(() async {
          final products = await db.read((sql) => sql.query('products'));
          final id = EntityId(products.single['id'] as String);
          expect(
            (await app.inventory.purchaseCostHint(
              id,
            )).forInput(piecesPerInput: 1)?.amountMinor,
            2800,
          );
          expect(await db.read((sql) => sql.query('stock_receipts')), isEmpty);
          created = await app.inventory.detail(id);
        });
        nav.push<bool>(
          MaterialPageRoute(
            builder: (_) => ReceiptLineEditor(
              product: created,
              onSave: (line) async {
                await app.inventory.receiveInput(
                  line.productId,
                  line.stock,
                  line.cost,
                  expectedRevision: line.expectedRevision,
                  expectedStockRevision: line.expectedStockRevision,
                  operationKey: line.operationKey,
                  confirmedFree: line.confirmedFree,
                );
              },
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        final editor = find.byType(ReceiptLineEditor);
        final save = find.byKey(const ValueKey('receipt-line-save'));
        await waitFor(
          tester,
          () =>
              save.evaluate().isNotEmpty &&
              tester.widget<FilledButton>(save).onPressed != null,
        );
        final receiptContext = tester.element(editor);
        Finder receiptField(String key) => find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              {
                tr(receiptContext, key),
                '${tr(receiptContext, key)} (IDR)',
              }.contains(widget.decoration?.labelText),
        );
        final amount = receiptField('purchasePricePerUnit');
        final value = tester.widget<TextField>(amount).controller!.text;
        expect(value.replaceAll(RegExp(r'\D'), ''), '2800');
        expect(
          find.text(tr(receiptContext, 'm53ReceiptReferenceHint')),
          findsOneWidget,
        );
        await tester.enterText(receiptField('unitQuantity'), '2');
        if (blank) await tester.enterText(amount, '2900');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        await tester.ensureVisible(save);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(save.hitTestable());
        await waitFor(tester, () => editor.evaluate().isEmpty);
        await tester.runAsync(() async {
          final received = await app.inventory.detail(created.id);
          expect(received.quantity, 2);
          expect(received.valueMicros, cost(blank ? 5800 : 5600).micros);
        });
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'M573 $language restore source labels and profit details at 320px text2',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        Widget surface(Widget home) => Provider.value(
          value: app,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale(language),
            theme: language == 'en' ? ThemeData.dark() : ThemeData.light(),
            home: home,
          ),
        );
        for (final fromDrive in [true, false]) {
          await tester.pumpWidget(
            surface(
              OnboardingRestoreScreen(
                key: ValueKey(fromDrive),
                fromDrive: fromDrive,
                onRestored: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();
          final expected = switch ((language, fromDrive)) {
            ('id', true) => 'Pulihkan dari Google Drive',
            ('id', false) => 'Pulihkan dari file backup',
            ('en', true) => 'Restore from Google Drive',
            _ => 'Restore from a backup file',
          };
          expect(find.widgetWithText(AppBar, expected), findsOneWidget);
          expect(
            find.text(
              language == 'id' ? 'Pulihkan cadangan web' : 'Restore web backup',
            ),
            findsNothing,
          );
          final context = tester.element(find.byType(OnboardingRestoreScreen));
          final select = find.widgetWithText(
            OutlinedButton,
            tr(
              context,
              fromDrive ? 'm572LoadSelectedArchive' : 'm5ChooseArchive',
            ),
          );
          expect(
            tester.widget<OutlinedButton>(select).onPressed == null,
            fromDrive,
          );
        }
        final coverage = ReportCostCoverage(
          hasActivity: true,
          knownLines: 3,
          unknownLines: 1,
          knownSalesMinor: 450000,
          unknownSalesMinor: 50000,
          knownCostMicros: 385000000000,
          knownActivityMinor: BigInt.from(450000),
          activityMinor: BigInt.from(500000),
        );
        await tester.pumpWidget(
          surface(
            Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ReportProfitValue(
                    coverage: coverage,
                    totalProfitMicros: null,
                    currency: CurrencyPolicy.forCode('IDR'),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final status = find.textContaining(
          language == 'id' ? 'Laba kotor parsial' : 'Partial gross profit',
        );
        final percent = find.text(
          language == 'id' ? 'HPP diketahui 90%' : 'COGS known for 90%',
        );
        expect(status, findsOneWidget);
        expect(percent, findsOneWidget);
        await tester.tap(percent);
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            language == 'id' ? 'HPP yang diketahui' : 'Known COGS',
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  test(
    'M573 reference keeps exact input basis after reopen and preset changes',
    () async {
      Future<void> preset(StoreProfileTemplate template) async =>
          app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(template: template),
          );
      await preset(StoreProfileTemplate.growing);
      final optional = await app.inventory.create(
        product('SYNTHETIC optional', 3500),
        initialQuantity: 0,
        unitCost: cost(2800),
      );
      final omitted = await app.inventory.create(
        product('SYNTHETIC omitted', 3500),
        initialQuantity: 0,
      );
      final pack = await app.inventory.create(
        product('SYNTHETIC pack', 3500),
        initialPurchase: StockPurchase(
          StockInput(
            0,
            unit: StockInputUnit.pack,
            packSize: 24,
            packLabel: 'carton',
          ),
          cost(10000),
        ),
      );
      await preset(StoreProfileTemplate.advanced);
      await expectLater(
        app.inventory.create(
          product('SYNTHETIC missing required', 3500),
          initialQuantity: 0,
        ),
        throwsA(isA<AppError>()),
      );
      final required = await app.inventory.create(
        product('SYNTHETIC required', 3500),
        initialQuantity: 0,
        unitCost: cost(2800),
      );
      await expectLater(
        app.inventory.create(
          product('SYNTHETIC free', 3500),
          initialQuantity: 0,
          unitCost: cost(0),
        ),
        throwsA(anything),
      );
      final free = await app.inventory.create(
        product('SYNTHETIC free', 3500),
        initialQuantity: 0,
        unitCost: cost(0),
        confirmedFree: true,
      );
      await app.inventory.createProductGroup(
        draftId: const IdGenerator().next(),
        name: 'SYNTHETIC group',
        attributeLabel: 'Flavour',
        products: [
          GroupedProductInput(
            product('SYNTHETIC grouped', 3500),
            choice: const ProductGroupChoice(variant: 'Plain'),
            initialQuantity: 0,
            unitCost: cost(2700),
          ),
        ],
      );
      final grouped = EntityId(
        (await db.read(
              (sql) => sql.query(
                'products',
                columns: ['id'],
                where: 'name=?',
                whereArgs: ['SYNTHETIC grouped'],
              ),
            )).single['id']
            as String,
      );
      await preset(StoreProfileTemplate.simple);
      for (final table in [
        'stock_receipts',
        'stock_batches',
        'stock_history',
        'inventory_operations',
      ]) {
        expect(
          await db.read((sql) => sql.query(table)),
          isEmpty,
          reason: table,
        );
      }
      await db.close();
      db = DatabaseCoordinator(factory: factory, databasePath: db.databasePath);
      app = services(db);
      await app.management.unlock('0001');
      for (final (id, expected) in [
        (optional, 2800),
        (required, 2800),
        (grouped, 2700),
        (free, 0),
      ]) {
        final saved = await app.inventory.detail(id);
        expect(saved.quantity, 0);
        expect(saved.valueMicros, 0);
        expect(saved.referenceCostMicros, isNull);
        final hint = await app.inventory.purchaseCostHint(id);
        expect(hint.source, PurchaseHintSource.reference);
        expect(hint.receiptItemId, isNull);
        expect(hint.forInput(piecesPerInput: 1)?.amountMinor, expected);
      }
      expect(
        (await app.inventory.purchaseCostHint(omitted)).source,
        PurchaseHintSource.unknown,
      );
      final hint = await app.inventory.purchaseCostHint(pack);
      expect(hint.originalPackLabel, 'carton');
      expect(hint.forInput(piecesPerInput: 1), isNull);
      expect(hint.forInput(piecesPerInput: 28), isNull);
      expect(hint.forInput(piecesPerInput: 24)?.amountMinor, 10000);
      expect(hint.forInput(piecesPerInput: 12)?.amountMinor, 5000);
      await app.inventory.receive(
        optional,
        2,
        cost(2900),
        operationKey: 'override',
      );
      final suggested = (await app.inventory.purchaseCostHint(
        required,
      )).forInput(piecesPerInput: 1)!;
      await app.inventory.receive(
        required,
        2,
        CostAmount.fromMoney(suggested),
        operationKey: 'accept',
      );
      expect(
        (await app.inventory.detail(optional)).valueMicros,
        cost(5800).micros,
      );
      expect(
        (await app.inventory.detail(required)).valueMicros,
        cost(5600).micros,
      );
      expect(
        (await app.inventory.purchaseCostHint(optional)).source,
        PurchaseHintSource.lastPurchase,
      );
      expect((await app.reports.reconcile()).consistent, isTrue);
    },
    timeout: sqlFixtureTimeout,
  );

  test(
    'M573 mixed Rp500000 basket shares a 90 percent basis across period, groups and export',
    () async {
      final category = await app.inventory.saveMaster(
        MasterKind.category,
        'SYNTHETIC GROUP',
      );
      final supplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'SYNTHETIC SUPPLIER',
      );
      final a = await stocked(
        'Indomie',
        100000,
        80000,
        category: category,
        supplier: supplier,
      );
      final b = await stocked(
        'Sugar',
        200000,
        170000,
        category: category,
        supplier: supplier,
      );
      final c = await stocked(
        'Coffee',
        50000,
        null,
        category: category,
        supplier: supplier,
      );
      final d = await stocked('Rice', 150000, 135000, category: category);
      var cart = await app.cart.open();
      for (final id in [a, b, c, d]) {
        cart = await app.cart.add(cart.id, id);
      }
      final sold = await app.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
      final snapshots = await db.read(
        (sql) => sql.query('sale_transaction_items', orderBy: 'id'),
      );
      expect(
        snapshots.singleWhere(
          (line) => line['product_id'] == c.value,
        )['cost_micros'],
        0,
      );
      final filter = await app.reports.period(day1, day1);
      final summary = await app.reports.summary(filter);
      expect(summary.salesMinor, 500000);
      expect(summary.costMicros, isNull);
      expect(summary.grossProfitMicros, isNull);
      expect(summary.incompleteSaleEvents, 1);
      void matches(ReportCostCoverage coverage) {
        expect(coverage.status, ReportProfitStatus.partial);
        expect(coverage.knownSalesMinor, 450000);
        expect(coverage.unknownSalesMinor, 50000);
        expect(coverage.knownCostMicros, cost(385000).micros);
        expect(coverage.partialProfitMicros, micros(65000));
        expect(coverage.coverageTenths, 900);
      }

      matches(summary.coverage);
      for (final period in ReportProfitPeriod.values) {
        matches(
          (await app.reports.profit(filter, period, 0)).buckets.single.coverage,
        );
      }
      final categories = await app.reports.groupedProfit((
        filter: filter,
        grouping: ProfitGrouping.category,
        search: '',
      ));
      matches(categories.items.single.coverage);
      final suppliers = await app.reports.groupedProfit((
        filter: filter,
        grouping: ProfitGrouping.supplier,
        search: '',
      ));
      expect(
        suppliers.items.singleWhere((row) => row.id.isEmpty).coverage.status,
        ReportProfitStatus.complete,
      );
      final attributed = suppliers.items.singleWhere(
        (row) => row.id == supplier.value,
      );
      expect(attributed.coverage.partialProfitMicros, micros(50000));
      expect(attributed.coverage.coverageTenths, 857);
      final products = await app.reports.groupedProfit((
        filter: filter,
        grouping: ProfitGrouping.product,
        search: 'coffee',
      ));
      expect(products.items.single.coverage.status, ReportProfitStatus.unknown);
      expect(products.items.single.coverage.knownCostMicros, isNull);
      final old = await app.inventory.detail(c);
      await app.inventory.reconcileValuation(
        c,
        old.stockRevision,
        confirmedQuantity: 3,
        total: cost(90000),
        operationKey: 'reconcile',
        reason: 'SYNTHETIC invoice',
      );
      final changed = await app.inventory.detail(a);
      await app.inventory.edit(
        a,
        product('Indomie', 110000, category: category),
        changed.revision,
      );
      matches((await app.reports.summary(filter)).coverage);
      expect(
        await db.read(
          (sql) => sql.query('sale_transaction_items', orderBy: 'id'),
        ),
        snapshots,
      );

      for (final xlsx in [false, true]) {
        final exported = await app.reportExport.create(
          filter,
          xlsx: xlsx,
          language: 'id',
          profitPeriod: ReportProfitPeriod.day,
          control: ReportExportControl(),
        );
        try {
          if (xlsx) {
            final archive = ZipDecoder().decodeBytes(
              await exported.file.readAsBytes(),
            );
            final book = utf8.decode(
              archive.findFile('xl/workbook.xml')!.content,
            );
            expect(book, contains('Laba per barang'));
            expect(book, contains('Laba per kategori'));
            expect(book, contains('Laba per supplier'));
            for (final sheet in [1, 2, 8]) {
              final xml = utf8.decode(
                archive.findFile('xl/worksheets/sheet$sheet.xml')!.content,
              );
              expect(xml, contains('<v>65000.000000</v>'));
              expect(xml, contains('<v>90.0</v>'));
              expect(xml, contains('Laba kotor parsial'));
            }
          } else {
            final csv = await exported.file.readAsString();
            expect(csv, contains('"partial_profit_micros","65000000000"'));
            expect(csv, contains('"coverage_percent","90.0"'));
            expect(csv, contains('"gross_profit","","millionth_minor"'));
            expect(csv, contains('"profit_by_supplier"'));
          }
        } finally {
          await exported.dispose();
        }
      }
      final source = await app.saleReturns.lookup(sold.number);
      final coffee = source.items.singleWhere(
        (line) => line.net.amountMinor == 50000,
      );
      now = now.add(const Duration(days: 1));
      final quote = await app.saleReturns.preview(sold.id, [
        SaleReturnSelection(coffee.id, 1, SaleReturnCondition.good),
      ]);
      await app.saleReturns.post(
        quote,
        operationKey: 'partial-return',
        reason: 'SYNTHETIC return',
      );
      final returnFilter = await app.reports.period(day2, day2);
      final onlyReturn = await app.reports.summary(returnFilter);
      expect(onlyReturn.salesMinor, -50000);
      expect(onlyReturn.coverage.status, ReportProfitStatus.unknown);
      expect(onlyReturn.coverage.coverageTenths, 0);
      final includingReturn = await app.reports.summary(
        await app.reports.period(day1, day2),
      );
      expect(includingReturn.salesMinor, 450000);
      expect(includingReturn.coverage.unknownSalesMinor, 0);
      expect(includingReturn.coverage.partialProfitMicros, micros(65000));
      expect(includingReturn.coverage.coverageTenths, 818);
      expect(
        (await app.reports.summary(
          await app.reports.period(day3, day3),
        )).coverage.status,
        ReportProfitStatus.noActivity,
      );
      expect((await app.reports.reconcile()).consistent, isTrue);
    },
    timeout: sqlFixtureTimeout,
  );

  test(
    'M573 reversal activity stays nonempty and sub-100 coverage never rounds to 100',
    () async {
      final free = await stocked('SYNTHETIC zero cost', 100000, 0);
      final unknown = await stocked('SYNTHETIC near complete', 1, null);
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, free);
      cart = await app.cart.add(cart.id, unknown);
      final sold = await app.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
      final firstDay = await app.reports.summary(
        await app.reports.period(day1, day1),
      );
      expect(firstDay.coverage.knownCostMicros, 0);
      expect(firstDay.coverage.coverageTenths, 999);
      now = now.add(const Duration(days: 1));
      await app.corrections.cancelSale(
        sold.id,
        operationKey: 'reverse',
        reason: 'SYNTHETIC reversal',
        goodsReturned: true,
        moneyHandled: true,
      );
      final reversed = await app.reports.summary(
        await app.reports.period(day2, day2),
      );
      expect(reversed.coverage.partialProfitMicros, micros(-100000));
      final offset = await app.reports.summary(
        await app.reports.period(day1, day2),
      );
      expect(offset.salesMinor, 0);
      expect(offset.coverage.status, ReportProfitStatus.partial);
      expect(offset.coverage.partialProfitMicros, BigInt.zero);
      expect(offset.coverage.activityMinor, BigInt.from(200002));
      expect(offset.coverage.coverageTenths, 999);
      final silent = ReportCostCoverage(
        hasActivity: true,
        knownLines: 1,
        unknownLines: 1,
        knownSalesMinor: 0,
        unknownSalesMinor: 0,
        knownCostMicros: 0,
        knownActivityMinor: BigInt.zero,
        activityMinor: BigInt.zero,
      );
      expect(silent.status, ReportProfitStatus.partial);
      expect(silent.coverageTenths, isNull);
      expect((await app.reports.reconcile()).consistent, isTrue);
    },
    timeout: sqlFixtureTimeout,
  );

  test(
    'M573 resolves discounts, line rounding, unknown free revenue and known zero profit',
    () async {
      final known = await stocked('SYNTHETIC discounted', 2500, 800);
      final unknown = await stocked('SYNTHETIC zero revenue', 2000, null);
      await app.promotions.save(
        product: known,
        name: 'SYNTHETIC discount',
        minimum: 2,
        basisPoints: 7350,
        active: true,
      );
      await app.promotions.save(
        product: unknown,
        name: 'SYNTHETIC free promotion',
        minimum: 1,
        basisPoints: 10000,
        active: true,
      );
      final policy = await app.cashRounding.save(
        await app.cashRounding.forOwner(),
        500,
      );
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, known);
      cart = await app.cart.quantity(cart.id, known, 2);
      cart = await app.cart.add(cart.id, unknown);
      expect(cart.total.amountMinor, 1325);
      final sale = await app.checkout.submit(
        cart.id,
        cart.revision,
        CheckoutInput(
          cash: true,
          tender: money(1000),
          tenderRaw: '1000',
          roundingRevision: policy.revision,
          roundingMinor: 325,
        ),
      );
      expect(sale.total.amountMinor, 1000);
      final partial = await app.reports.summary(
        await app.reports.period(day1, day1),
      );
      expect(partial.coverage.status, ReportProfitStatus.partial);
      expect(partial.coverage.knownSalesMinor, 1000);
      expect(partial.coverage.unknownSalesMinor, 0);
      expect(partial.coverage.coverageTenths, 1000);
      expect(partial.coverage.partialProfitMicros, micros(-600));
      expect(partial.grossProfitMicros, isNull);

      now = now.add(const Duration(days: 1));
      final even = await stocked('SYNTHETIC break even', 2000, 1000);
      await app.promotions.save(
        product: even,
        name: 'SYNTHETIC break even promotion',
        minimum: 1,
        basisPoints: 5000,
        active: true,
      );
      cart = await app.cart.next(cart.id);
      cart = await app.cart.add(cart.id, even);
      await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
      final complete = await app.reports.summary(
        await app.reports.period(day2, day2),
      );
      expect(complete.coverage.status, ReportProfitStatus.complete);
      expect(complete.grossProfitMicros, BigInt.zero);
      expect(complete.coverage.partialProfitMicros, isNull);

      now = now.add(const Duration(days: 1));
      cart = await app.cart.next(cart.id);
      cart = await app.cart.add(cart.id, unknown);
      await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
      final free = await app.reports.summary(
        await app.reports.period(day3, day3),
      );
      expect(free.salesMinor, 0);
      expect(free.coverage.status, ReportProfitStatus.unknown);
      expect(free.coverage.coverageTenths, isNull);
      expect(free.grossProfitMicros, isNull);
      expect((await app.reports.reconcile()).consistent, isTrue);
    },
    timeout: sqlFixtureTimeout,
  );

  test(
    'M573 additive 64 to 65 upgrade preserves previous table fingerprints',
    () async {
      final path = '${directory.path}/m5_regression_573_64.db';
      final legacy = DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        schemaVersion: 64,
      );
      final upgraded = DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        schemaVersion: 65,
      );
      try {
        final old = services(legacy);
        await old.management.configure('SYNTHETIC M573 legacy', '0001', '0001');
        await old.management.unlock('0001');
        final id = await old.inventory.create(
          product('SYNTHETIC old', 3500),
          initialQuantity: 2,
          unitCost: cost(2800),
        );
        var cart = await old.cart.open();
        cart = await old.cart.add(cart.id, id);
        await old.checkout.submit(
          cart.id,
          cart.revision,
          const CheckoutInput(),
        );
        final before =
            (await legacy.read(DatabaseValidation.fingerprint))['tables']
                as Map;
        await legacy.close();
        await upgraded.read((sql) async {
          await DatabaseValidation.integrity(sql);
          final proof = await DatabaseValidation.fingerprint(sql);
          expect(proof['version'], 65);
          final tables = Map.of(proof['tables'] as Map);
          tables.remove('product_purchase_references');
          expect(tables, before);
          expect(await sql.query('product_purchase_references'), isEmpty);
        });
      } finally {
        await legacy.close();
        await upgraded.close();
        await factory.deleteDatabase(path);
      }
    },
    timeout: sqlFixtureTimeout,
  );
}
