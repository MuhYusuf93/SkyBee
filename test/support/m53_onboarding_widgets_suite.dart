import 'pin_keypad.dart';
import 'm5164_talkback_checkpoint.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/money/money_field.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/presentation/deep_cashier_search_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/cashier/presentation/receipt_view.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_screen.dart';
import 'package:kasir_app/features/inventory/presentation/product_form.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/management/presentation/local_owner_pin_screen.dart';
import 'package:kasir_app/features/management/presentation/pin_screen.dart';
import 'package:kasir_app/features/management/presentation/security_settings_screen.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/onboarding/presentation/onboarding_controller.dart';
import 'package:kasir_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:kasir_app/features/printer/presentation/printer_settings_screen.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison.dart';
import 'package:kasir_app/features/settings/presentation/store_profile_simulation.dart';
import 'package:kasir_app/l10n/localization.dart';

/// Native callbacks/test keyboard exercise the actual wizard and SQL services;
/// no user database, printer transport or OS enrollment is changed.
void m53OnboardingWidgetsSuite(DatabaseFactory factory) {
  late Directory directory;
  late DatabaseCoordinator db;
  late AppServices app;
  var serial = 0;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('kasir_m53_setup_ui_');
    db = DatabaseCoordinator(
      factory: factory,
      databasePath:
          '${directory.path}/m5_regression_${DateTime.now().microsecondsSinceEpoch}_${serial++}.db',
    );
    app = AppServices(db);
  });
  Future<void> drain(WidgetTester tester, bool Function() ready) async {
    final watch = Stopwatch()..start();
    do {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    } while (!ready() && watch.elapsed < const Duration(seconds: 45));
    expectSync(ready(), isTrue);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> io(WidgetTester tester, Future<void> Function() action) async {
    var done = false;
    Object? failure;
    // A cashier read may already own the queue in the fake async zone. Pump
    // while waiting for real SQL; runAsync alone cannot drain those callbacks.
    // SQL assertions use expectSync: native IO can finish during a guarded pump.
    action().then<void>(
      (_) {
        done = true;
      },
      onError: (Object e) {
        failure = e;
        done = true;
      },
    );
    await drain(tester, () => done);
    if (failure != null) throw failure!;
  }

  OnboardingController controller(WidgetTester tester) =>
      (tester.state(find.byType(OnboardingScreen)) as dynamic).state
          as OnboardingController;
  Future<void> ready(WidgetTester tester, int step) => drain(
    tester,
    () =>
        find.byType(OnboardingScreen).evaluate().isNotEmpty &&
        controller(tester).progress != null &&
        !controller(tester).busy &&
        controller(tester).step == step,
  );
  Future<void> tap(WidgetTester tester, String key) async {
    final found = find.byKey(ValueKey(key));
    await tester.ensureVisible(found);
    await tester.tap(found);
    await tester.pump();
  }

  Future<void> next(WidgetTester tester, int step) async {
    await tap(tester, 'setup-next');
    await ready(tester, step);
  }

  Future<void> pin(WidgetTester tester, int index, String value) async {
    final editor = find.descendant(
      of: find.byKey(ValueKey('setup-pin-$index')),
      matching: pinEditor,
    );
    await tester.ensureVisible(editor);
    await enterPin(tester, editor, value);
    await tester.pump();
  }

  Future<void> legacyDraft(WidgetTester tester) => io(tester, () async {
    await app.onboarding.load();
    // This is the row left by a wizard opened before the V59 migration.
    await db.transaction(
      (sql) => sql.update('onboarding_progress', {
        'adaptive_setup': 0,
      }, where: 'id=1'),
    );
  });

  Future<void> cleanup(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await io(tester, () async {
      await db.close();
      await factory.deleteDatabase(db.databasePath);
      await directory.delete();
    });
  }

  testWidgets('M572 C resumes the address and reviews single-owner choices', (
    tester,
  ) async {
    tester.testTextInput.register();
    try {
      await tester.pumpWidget(KasirApp(services: app));
      await ready(tester, 1);
      final setup = tester.element(find.byType(OnboardingScreen));
      Finder label(String key) => find.text(tr(setup, key));
      expectSync(
        tester
            .widget<ListTile>(
              find.widgetWithText(ListTile, tr(setup, 'm572SetupNew')),
            )
            .selected,
        isTrue,
      );
      final name = find.byType(TextField).first;
      await tester.enterText(name, 'PUBLIC REVIEW');
      final postal = find.descendant(
        of: find.byKey(const ValueKey('store-address-postal')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(postal);
      await tester.enterText(postal, '10');
      await tester.pump(const Duration(milliseconds: 400));
      await drain(tester, () => controller(tester).showSaved);
      await tester.pump(const Duration(seconds: 4));
      expectSync(label('m572SetupSaved'), findsNothing);
      await tester.ensureVisible(label('m572SetupExisting'));
      await tester.tap(label('m572SetupExisting'));
      await tester.pump();
      expectSync(find.byType(TextField), findsNothing);
      expectSync(find.byKey(const ValueKey('setup-next')), findsNothing);
      expectSync(label('m572SetupChooseMode'), findsNothing);
      await tester.tap(label('m572SetupNew'));
      await tester.pump();
      expectSync(tester.widget<TextField>(postal).controller!.text, '10');
      final clear = find.byTooltip(tr(setup, 'clear'));
      await tester.ensureVisible(clear);
      await tester.pump();
      await tester.tap(clear);
      await tester.pump();
      expectSync(tester.widget<TextField>(postal).controller!.text, isEmpty);
      final address = find.descendant(
        of: find.byKey(const ValueKey('store-address-detail')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(address);
      await tester.enterText(address, 'PUBLIC ADDRESS');
      await next(tester, 2);
      final compare = find.byType(StoreModeComparisonButton);
      await tester.ensureVisible(compare);
      await talkBackCheckpoint(tester, 'preset', tr(setup, 'm572ModeCompare'));
      final language = Localizations.localeOf(
        tester.element(compare),
      ).languageCode;
      final messenger = tester.binding.defaultBinaryMessenger;
      final previousPlatform = debugDefaultTargetPlatformOverride;
      MethodCall? document;
      messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
        document = call;
        return true;
      });
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      try {
        await tester.tap(compare);
        await drain(tester, () => document != null);
        expectSync(document!.method, 'openStoreModePdf');
        expectSync(
          document!.arguments['name'],
          'skybee-store-modes-$language.pdf',
        );
        expectSync(document!.arguments['bytes'], isA<Uint8List>());
        expectSync(controller(tester).step, 2);
      } finally {
        debugDefaultTargetPlatformOverride = previousPlatform;
        messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
      }
      final simulation = label('storeProfileSimulation');
      await tester.ensureVisible(simulation);
      await tester.tap(simulation);
      await tester.pumpAndSettle();
      expectSync(find.byType(StoreProfileSimulation), findsOneWidget);
      Navigator.of(tester.element(find.byType(StoreProfileSimulation))).pop();
      await tester.pumpAndSettle();
      final skip = label('storeProfileUseWithoutPin');
      await tester.ensureVisible(skip);
      await tester.tap(skip);
      await ready(tester, 4);
      expectSync(label('m53SetupSecurity'), findsOneWidget);
      expectSync(label('m572SetupPinDeferred'), findsOneWidget);
      expectSync(find.text('PUBLIC ADDRESS'), findsOneWidget);
      expectSync(label('m53SetupPinsReady'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(KasirApp(services: app));
      await ready(tester, 4);
      expectSync(find.text('PUBLIC REVIEW'), findsOneWidget);
      expectSync(find.text('PUBLIC ADDRESS'), findsOneWidget);
      await tap(tester, 'setup-next');
      await drain(
        tester,
        () => find.byType(CashierScreen).evaluate().isNotEmpty,
      );
      await io(tester, () async {
        expectSync(await app.management.localOwnerMode, isTrue);
        expectSync(await app.onboarding.needed, isFalse);
      });
    } finally {
      await cleanup(tester);
    }
  });

  testWidgets(
    'M53 wizard six steps persist language and complete without printer or management grant',
    (tester) async {
      tester.testTextInput.register();
      await legacyDraft(tester);
      await tester.pumpWidget(KasirApp(services: app));
      await ready(tester, 1);
      await tester.enterText(find.byType(TextField).at(0), 'PUBLIC WIZARD');
      final setup = tester.element(find.byType(OnboardingScreen));
      final detail = find.byKey(const ValueKey('store-address-detail'));
      final address = detail.evaluate().isNotEmpty
          ? find.descendant(of: detail, matching: find.byType(TextField))
          : find.byType(TextField).at(1);
      await tester.ensureVisible(address);
      await tester.enterText(address, 'PUBLIC ADDRESS');
      final contact = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == tr(setup, 'm53SetupContact'),
      );
      await tester.ensureVisible(contact);
      await tester.enterText(contact, '081234567890');
      await tap(tester, 'setup-language-en');
      await drain(tester, () => !controller(tester).busy);
      expectSync(find.text('PUBLIC WIZARD'), findsOneWidget);
      expectSync(find.text('PUBLIC ADDRESS'), findsOneWidget);
      await tap(tester, 'setup-language-id');
      await drain(tester, () => !controller(tester).busy);
      expectSync(find.text('PUBLIC WIZARD'), findsOneWidget);
      await next(tester, 3);
      await tap(tester, 'setup-back');
      await ready(tester, 1);
      await next(tester, 3);
      await pin(tester, 0, '0001');
      await pin(tester, 1, '0001');
      await drain(
        tester,
        () =>
            find
                .byKey(const ValueKey('setup-recovery-code'))
                .evaluate()
                .isNotEmpty &&
            !controller(tester).busy,
      );
      await io(tester, () async {
        expectSync(await app.management.isConfigured, isFalse);
      });
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expectSync(
        find.byKey(const ValueKey('setup-recovery-code')),
        findsNothing,
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expectSync(
        find.byKey(const ValueKey('setup-recovery-code')),
        findsNothing,
      );
      final context = tester.element(find.byType(OnboardingScreen));
      await tester.tap(find.text(tr(context, 'm53SetupShowRecovery')));
      await tester.pump();
      await tap(tester, 'setup-recovery-ack');
      await ready(tester, 4);
      await next(tester, 5);
      await next(tester, 6);
      await tap(tester, 'setup-open-printer');
      await drain(
        tester,
        () => find.byType(PrinterSettingsScreen).evaluate().isNotEmpty,
      );
      await drain(tester, () => find.byType(BackButton).evaluate().isNotEmpty);
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await ready(tester, 6);
      await next(tester, 7);
      expectSync(find.text('PUBLIC WIZARD'), findsOneWidget);
      await tap(tester, 'setup-next');
      await drain(
        tester,
        () =>
            find.byType(CashierScreen).evaluate().isNotEmpty &&
            find.byType(OnboardingScreen).evaluate().isEmpty,
      );
      await io(tester, () async {
        expectSync(await app.onboarding.needed, isFalse);
        expectSync(app.management.isUnlocked, isFalse);
        final row = (await db.read(
          (sql) => sql.query('store_settings'),
        )).single;
        expectSync(row['name'], 'PUBLIC WIZARD');
        expectSync(row['contact_number'], '+6281234567890');
        expectSync(row['ui_language'], 'id');
        expectSync(
          await db.read((sql) => sql.query('printer_profiles')),
          isEmpty,
        );
        expectSync((await app.settings.featurePolicy()).cost, isFalse);
      });
      expectSync(tester.takeException(), isNull);
      await cleanup(tester);
    },
  );
  testWidgets(
    'M57 wizard resumes an older operating-model draft with the one-person default',
    (tester) async {
      tester.testTextInput.register();
      await legacyDraft(tester);
      await io(tester, () async {
        var progress = await app.onboarding.load();
        progress = await app.onboarding.save(
          progress.draft.copyWith(
            name: 'PUBLIC SEPARATE',
            taskPattern: 3,
            selfManaged: false,
          ),
          step: 3,
          revision: progress.revision,
        );
        final pins = await app.management.prepareOnboardingPins(
          revision: progress.revision,
          ownerPin: '0001',
          confirmation: '0001',
          warehousePin: '0002',
          warehouseConfirmation: '0002',
        );
        await app.management.acknowledgeOnboardingRecovery(pins.proof);
      });
      await tester.pumpWidget(KasirApp(services: AppServices(db)));
      await ready(tester, 3);
      expectSync(controller(tester).draft.name, 'PUBLIC SEPARATE');
      expectSync(controller(tester).draft.taskPattern, 1);
      expectSync(controller(tester).progress!.pinsReady, isFalse);
      expectSync(find.byKey(const ValueKey('setup-pin-2')), findsNothing);
      await io(tester, () async {
        expectSync(
          await db.read((sql) => sql.query('onboarding_credentials')),
          isEmpty,
        );
      });
      await pin(tester, 0, '0001');
      await pin(tester, 1, '0001');
      await drain(
        tester,
        () =>
            find
                .byKey(const ValueKey('setup-recovery-code'))
                .evaluate()
                .isNotEmpty &&
            !controller(tester).busy,
      );
      await tap(tester, 'setup-recovery-ack');
      await ready(tester, 4);
      expectSync(
        find.byKey(const ValueKey('setup-stock-mode')),
        findsOneWidget,
      );
      expectSync(controller(tester).draft.stockMode.name, 'all');
      await next(tester, 5);
      await next(tester, 6);
      await next(tester, 7);
      await tap(tester, 'setup-next');
      await drain(
        tester,
        () =>
            find.byType(CashierScreen).evaluate().isNotEmpty &&
            find.byType(OnboardingScreen).evaluate().isEmpty,
      );
      await io(tester, () async {
        expectSync((await app.settings.featurePolicy()).taskPattern, 1);
        expectSync(
          await db.read((sql) => sql.query('warehouse_credentials')),
          isEmpty,
        );
        expectSync(await app.onboarding.needed, isFalse);
      });
      expectSync(tester.takeException(), isNull);
      await cleanup(tester);
    },
  );
  testWidgets('M572 security route refreshes after owner PIN enrollment', (
    tester,
  ) async {
    try {
      await tester.pumpWidget(KasirApp(services: app));
      await ready(tester, 1);
      await tester.enterText(find.byType(TextField).first, 'PUBLIC SECURITY');
      await next(tester, 2);
      final wizard = tester.element(find.byType(OnboardingScreen));
      final skip = find.text(tr(wizard, 'storeProfileUseWithoutPin'));
      await tester.ensureVisible(skip);
      await tester.tap(skip);
      await ready(tester, 4);
      await tap(tester, 'setup-next');
      await drain(
        tester,
        () => find.byType(CashierScreen).evaluate().isNotEmpty,
      );
      await io(tester, app.management.enterLocalOwner);
      final nav = Navigator.of(tester.element(find.byType(CashierScreen)));
      nav.push<void>(
        MaterialPageRoute(builder: (_) => const SecuritySettingsScreen()),
      );
      await drain(
        tester,
        () => find.byType(SecuritySettingsScreen).evaluate().isNotEmpty,
      );
      final settings = tester.element(find.byType(SecuritySettingsScreen));
      final enroll = find.widgetWithText(
        ListTile,
        tr(settings, 'storeProfileSetupPin'),
      );
      await drain(
        tester,
        () =>
            enroll.evaluate().isNotEmpty &&
            tester.widget<ListTile>(enroll).onTap != null,
      );
      await tester.ensureVisible(enroll);
      await tester.pump();
      await talkBackCheckpoint(
        tester,
        'management',
        RegExp(RegExp.escape(tr(settings, 'storeProfileSetupPin'))),
      );
      await tester.tap(enroll.hitTestable());
      final setup = find.byType(LocalOwnerPinScreen);
      await drain(tester, () => setup.evaluate().isNotEmpty);
      final editors = find.descendant(of: setup, matching: pinEditor);
      await enterPin(tester, editors.first, '7777');
      await enterPin(tester, editors.last, '7777');
      final prepare = find.widgetWithText(
        FilledButton,
        tr(settings, 'continueAction'),
      );
      await tester.ensureVisible(prepare);
      await tester.pump();
      await tester.tap(prepare);
      final acknowledge = find.byType(CheckboxListTile);
      await drain(tester, () => acknowledge.evaluate().isNotEmpty);
      await tester.ensureVisible(acknowledge);
      await tester.pump();
      await tester.tap(acknowledge);
      await tester.pump();
      final save = find.widgetWithText(FilledButton, tr(settings, 'save'));
      await tester.ensureVisible(save);
      await tester.pump();
      await tester.tap(save);
      final locked = find.text(tr(settings, 'enterPinAgain'));
      await drain(
        tester,
        () =>
            setup.evaluate().isEmpty &&
            locked.hitTestable().evaluate().length == 1,
      );
      expectSync(app.management.isUnlocked, isFalse);
      await tester.tap(locked.hitTestable());
      await drain(tester, () => find.byType(PinScreen).evaluate().isNotEmpty);
      await enterPin(tester, pinEditor, '7777');
      final configured = find.text(
        tr(settings, 'managementOwnerStartWithoutPin'),
      );
      await drain(tester, () => configured.evaluate().isNotEmpty);
      expectSync(enroll, findsNothing);
      expectSync(find.byType(SecuritySettingsScreen), findsOneWidget);
      expectSync(app.management.isUnlocked, isTrue);
    } finally {
      await cleanup(tester);
    }
  });

  testWidgets(
    'M582 Simple owner first product and cash sale through the actual routes',
    (tester) async {
      tester.testTextInput.register();
      try {
        final coldStart = Stopwatch()..start();
        await tester.pumpWidget(KasirApp(services: app));
        await ready(tester, 1);
        final coldStartup = coldStart.elapsedMilliseconds;
        final stopwatch = Stopwatch()..start();
        final wizard = tester.element(find.byType(OnboardingScreen));
        final setup = tr(wizard, 'storeProfileUseWithoutPin');
        await tester.enterText(find.byType(TextField).first, 'PUBLIC TIMING');
        await next(tester, 2);
        final finish = find.text(setup);
        await tester.ensureVisible(finish);
        await tester.tap(finish);
        await tester.pump();
        await ready(tester, 4);
        await tap(tester, 'setup-next');
        await drain(
          tester,
          () =>
              find.byType(CashierScreen).evaluate().isNotEmpty &&
              find.byType(OnboardingScreen).evaluate().isEmpty,
        );
        final setupMs = stopwatch.elapsedMilliseconds;
        final cashier = tester.element(find.byType(CashierScreen));
        final add = find.text(tr(cashier, 'storeProfileFirstProduct'));
        await drain(tester, () => add.evaluate().isNotEmpty);
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pump();
        await drain(
          tester,
          () =>
              find.byType(ProductForm).evaluate().isNotEmpty &&
              find
                  .byKey(const ValueKey('product-policy-loading'))
                  .evaluate()
                  .isEmpty &&
              find.byType(MoneyField).evaluate().isNotEmpty,
        );
        final form = tester.element(find.byType(ProductForm));
        final name = find.byWidgetPredicate(
          (value) =>
              value is TextField &&
              value.decoration?.labelText == tr(form, 'productName'),
        );
        await tester.enterText(name, 'Roti Uji');
        final retail = find.descendant(
          of: find.byType(MoneyField).first,
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(retail);
        await tester.enterText(retail, '2500');
        await tester.pump();
        await tester.tap(find.text(tr(form, 'saveProduct')));
        await tester.pump();
        await drain(
          tester,
          () =>
              find.byType(ProductForm).evaluate().isEmpty &&
              find.byType(CashierScreen).evaluate().isNotEmpty,
        );
        final search = find.descendant(
          of: find.byKey(const ValueKey('cashier-product-search')),
          matching: find.byType(TextField),
        );
        await tester.enterText(search, 'Roti Uji');
        await tester.pump(const Duration(milliseconds: 400));
        final product = find.widgetWithText(ListTile, 'Roti Uji');
        await drain(tester, () => product.hitTestable().evaluate().isNotEmpty);
        await tester.tap(product.hitTestable());
        await tester.pump();
        final pay = find.widgetWithText(FilledButton, tr(cashier, 'pay'));
        await drain(
          tester,
          () =>
              pay.evaluate().isNotEmpty &&
              tester.widget<FilledButton>(pay).onPressed != null,
        );
        await tester.ensureVisible(pay);
        await tester.tap(pay);
        await tester.pump();
        await drain(
          tester,
          () => find.byType(CheckoutScreen).evaluate().isNotEmpty,
        );
        final checkout = tester.element(find.byType(CheckoutScreen));
        final exact = find.text(tr(checkout, 'm51ExactCash'));
        await drain(tester, () => exact.evaluate().isNotEmpty);
        await tester.ensureVisible(exact);
        await talkBackCheckpoint(
          tester,
          'tender',
          tr(checkout, 'm51ExactCash'),
        );
        await tester.tap(exact);
        await tester.pump();
        final confirm = find.byKey(const ValueKey('checkout-confirm'));
        await drain(
          tester,
          () =>
              confirm.evaluate().isNotEmpty &&
              tester.widget<FilledButton>(confirm).onPressed != null,
        );
        await tester.tap(confirm);
        await tester.pump();
        await drain(
          tester,
          () => find.byType(ReceiptView).evaluate().isNotEmpty,
        );
        final receiptContext = tester.element(find.byType(ReceiptView));
        final confirmation = tr(receiptContext, 'm3SaleSaved');
        if (const bool.fromEnvironment('KASIR_M5164_TALKBACK')) {
          await tester.ensureVisible(find.text(confirmation));
        }
        await talkBackCheckpoint(
          tester,
          'sale-confirmation',
          RegExp(RegExp.escape(confirmation)),
        );
        final checkoutMs = stopwatch.elapsedMilliseconds;
        await io(tester, () async {
          final rows = await db.read((sql) => sql.query('sale_transactions'));
          expectSync(rows, hasLength(1));
          expectSync(rows.single['total_rupiah'], 2500);
          expectSync(
            await db.read((sql) => sql.query('management_credentials')),
            isEmpty,
          );
        });
        // ignore: avoid_print
        print(
          'M582_TIMING startup_ms=$coldStartup setup_ms=$setupMs first_sale_ms=$checkoutMs',
        );
        expectSync(tester.takeException(), isNull);
      } finally {
        await cleanup(tester);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
  testWidgets(
    'M583 Deep Search consumes HID-style suffix once and accepts a fresh scan',
    (tester) async {
      const barcode = '0088123456789';
      late EntityId sku;
      tester.testTextInput.register();
      try {
        await io(tester, () async {
          await app.management.configure('PUBLIC HID', '0001', '0001');
          await app.management.unlock('0001');
          sku = await app.inventory.create(
            ProductInput(
              name: 'Kopi Uji',
              barcode: barcode,
              sellingPrice: Money(2500, 'IDR', 0),
            ),
            stockTracking: false,
            referenceCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
          );
        });
        await tester.pumpWidget(KasirApp(services: app));
        final home = find.byType(CashierScreen);
        await drain(tester, () => home.evaluate().isNotEmpty);
        final quick = find.descendant(
          of: find.byKey(const ValueKey('cashier-product-search')),
          matching: find.byType(TextField),
        );
        await drain(tester, () => quick.evaluate().isNotEmpty);
        await tester.enterText(quick, 'Kopi');
        await tester.pump(const Duration(milliseconds: 400));
        final seeAll = find.text(tr(tester.element(home), 'deepSeeAll'));
        await drain(tester, () => seeAll.hitTestable().evaluate().isNotEmpty);
        await tester.tap(seeAll.hitTestable());
        final deep = find.byType(DeepCashierSearchScreen);
        await drain(tester, () => deep.evaluate().isNotEmpty);
        final editor = find.descendant(
          of: deep,
          matching: find.byType(TextField),
        );
        final context = tester.element(deep);
        final basketLabel = RegExp.escape(tr(context, 'deepCart'));
        Finder basket(int count) => find.ancestor(
          of: find.textContaining(RegExp('^$basketLabel · $count · ')),
          matching: find.byType(TextButton),
        );
        Future<void> scan(String value) async {
          await tester.enterText(editor, value);
          await tester.testTextInput.receiveAction(TextInputAction.search);
          await tester.testTextInput.receiveAction(TextInputAction.search);
        }

        await scan(barcode);
        await drain(tester, () => basket(1).evaluate().isNotEmpty);
        await scan('Kopi Uj');
        await drain(
          tester,
          () => find.text(tr(context, 'productNotFound')).evaluate().isNotEmpty,
        );
        expectSync(basket(1), findsOneWidget);
        await scan(barcode);
        await drain(tester, () => basket(2).evaluate().isNotEmpty);
        await io(tester, () async {
          final cart = await app.cart.open();
          expectSync(cart.lines.single.product.id, sku);
          expectSync(cart.lines.single.quantity, 2);
        });
        expectSync(tester.takeException(), isNull);
      } finally {
        await cleanup(tester);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
  testWidgets(
    'M53 configured store starts Cashier without overwriting legacy identity or preferences',
    (tester) async {
      await io(tester, () async {
        await app.management.configure('PUBLIC LEGACY', '0001', '0001');
        await db.transaction(
          (sql) => sql.update('store_settings', {
            'ui_language': 'en',
          }, where: 'id=1'),
        );
      });
      await tester.pumpWidget(KasirApp(services: app));
      await drain(
        tester,
        () => find.byType(CashierScreen).evaluate().isNotEmpty,
      );
      expectSync(find.byType(OnboardingScreen), findsNothing);
      await io(tester, () async {
        expectSync(
          await db.read((sql) => sql.query('onboarding_progress')),
          isEmpty,
        );
        expectSync(
          (await db.read((sql) => sql.query('store_settings'))).single['name'],
          'PUBLIC LEGACY',
        );
        expectSync((await app.settings.featurePolicy()).wholesale, isTrue);
      });
      expectSync(tester.takeException(), isNull);
      await cleanup(tester);
    },
  );
}
