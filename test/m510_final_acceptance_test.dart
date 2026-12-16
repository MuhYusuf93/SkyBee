import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_screen.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/pricing/presentation/adaptive_promotions_screen.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/locale_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory fixture;
  late DatabaseCoordinator db;
  late AppServices app;

  Future<void> closeFixture() async {
    await db.close();
    await fixture.delete(recursive: true);
  }

  var fixtureClosed = true;
  setUp(() async {
    fixture = await Directory.systemTemp.createTemp('kasir_m510_final_');
    db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${fixture.path}/acceptance.db',
    );
    fixtureClosed = false;
    app = AppServices(db);
    await app.management.configure('SYNTHETIC ACCEPTANCE', '0001', '0001');
    await app.management.unlock('0001');
  });
  // Own file handles outside the widget's fake async zone.
  tearDown(() async {
    if (!fixtureClosed) await closeFixture();
  });
  Future<void> enablePricing() async => app.settings.applyStoreProfile(
    await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.advanced,
    ),
  );

  Future<void> rendered(WidgetTester tester, Finder item) async {
    final clock = Stopwatch()..start();
    while (item.evaluate().isEmpty &&
        clock.elapsed < const Duration(seconds: 8)) {
      await tester.pump(const Duration(milliseconds: 25));
      await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
    }
    expect(
      item,
      findsOneWidget,
      reason: item.evaluate().isEmpty
          ? tester
                .widgetList<Text>(find.byType(Text))
                .map((text) => text.data)
                .join(' | ')
          : null,
    );
  }

  testWidgets(
    'M510 gift CTA adds only eligible stock on explicit cashier tap',
    (tester) async {
      final setup = await tester.runAsync(() async {
        await enablePricing();
        Future<EntityId> product(String name, int quantity) =>
            app.inventory.create(
              ProductInput(name: name, sellingPrice: Rupiah(10000)),
              initialQuantity: quantity,
              unitCost: CostAmount.fromRupiah(Rupiah(1000)),
            );
        final item = await product('Trigger synthetic', 5);
        final available = await product('Eligible synthetic', 1);
        final unavailable = await product('Out of stock synthetic', 0);
        for (final (gift, label) in [
          (available, 'Eligible promo'),
          (unavailable, 'Unavailable promo'),
        ]) {
          await app.pricing.savePromotion(
            AdaptivePromotion(
              const IdGenerator().next().value,
              1,
              label,
              AdaptivePromoKind.buyGet,
              components: {item.value: 2},
              giftSku: gift.value,
              giftUnits: 1,
            ),
            active: true,
          );
        }
        final cart = await app.cart.open();
        final trigger = await app.cart.add(cart.id, item, units: 2);
        expect(trigger.lines.single.quantity, 2);
        expect(trigger.total.amountMinor, 20000);
        expect(trigger.giftSuggestions.single.sku, available.value);
        await expectLater(
          app.cart.add(cart.id, unavailable),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'code',
              'insufficientSaleableStock',
            ),
          ),
        );
        return (
          item: item,
          eligible: available,
          unavailable: unavailable,
          draft: cart.id,
          settings: await app.settings.preferences(),
        );
      });
      final data = setup!;
      final observer = RouteObserver<ModalRoute<dynamic>>();
      try {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: app),
              Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                value: observer,
              ),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
              ChangeNotifierProvider(
                create: (_) => LocaleProvider(app.settings, data.settings),
              ),
            ],
            child: MaterialApp(
              navigatorObservers: [observer],
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const CashierScreen(),
            ),
          ),
        );
        final gift = find.widgetWithIcon(TextButton, Icons.card_giftcard);
        await rendered(tester, gift);
        expect(find.textContaining('Eligible synthetic'), findsOneWidget);
        expect(find.textContaining('Out of stock synthetic'), findsNothing);
        final newRow = find.byKey(ValueKey('cart-row-${data.eligible.value}'));
        expect(newRow, findsNothing);
        await tester.ensureVisible(gift);
        await tester.tap(gift);
        await rendered(tester, newRow);
        await tester.runAsync(() async {
          final current = await app.cart.read(data.draft);
          expect(
            current.lines
                .map((line) => (line.product.id, line.quantity))
                .toSet(),
            {(data.item, 2), (data.eligible, 1)},
          );
          expect(current.total.amountMinor, 20000);
          expect(current.giftSuggestions, isEmpty);
          expect((await app.inventory.detail(data.eligible)).quantity, 1);
          expect((await app.inventory.detail(data.unavailable)).quantity, 0);
        });
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.runAsync(closeFixture);
        fixtureClosed = true;
      }
    },
  );

  test(
    'M510 cost completeness and confirmation survive checkout and cost changes',
    () async {
      ProductInput input(String name) =>
          ProductInput(name: name, sellingPrice: Rupiah(10000));
      Future<EntityId> create(String name, int? cost) => app.inventory.create(
        input(name),
        stockTracking: false,
        referenceCost: cost == null
            ? null
            : CostAmount.fromRupiah(Rupiah(cost)),
        confirmedFree: cost == 0,
      );
      await app.settings.saveFeaturePolicy(
        const StoreFeaturePolicy(
          enforced: true,
          stockMode: StockMode.partial,
          cost: false,
        ),
      );
      final unknown = await create('Unknown cost synthetic', null);
      await enablePricing();
      final free = await create('Zero cost synthetic', 0);
      final loss = await create('Loss synthetic', 8000);
      final campaign = AdaptivePromotion(
        const IdGenerator().next().value,
        1,
        'Synthetic fixed price',
        AdaptivePromoKind.price,
        value: 6000,
        skus: {unknown.value, free.value, loss.value},
      );
      await app.pricing.savePromotion(campaign, active: true);
      final sim = await app.pricing.simulate(campaign, {
        unknown.value: 1,
        free.value: 1,
      });
      expect(sim.knownLines, 1);
      expect(sim.costMicros, BigInt.zero);
      expect(sim.complete, false);
      expect(sim.equivalentVolume(100), isNull);
      var cart = await app.cart.open();
      for (final id in [unknown, free]) {
        cart = await app.cart.add(cart.id, id);
      }
      final sale = await app.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
      expect(sale.total.amountMinor, 12000);
      await db.read((sql) async {
        final lines = await sql.query(
          'sale_transaction_items',
          where: 'sale_transaction_id=?',
          whereArgs: [sale.id.value],
        );
        final byProduct = {for (final line in lines) line['product_id']: line};
        expect(byProduct[unknown.value]!['cost_complete'], 0);
        expect(byProduct[free.value]!['cost_complete'], 1);
        for (final row in lines) {
          final facts = jsonDecode(row['adaptive_price_json'] as String) as Map;
          expect(facts['costWarningReviewed'], isFalse);
          expect((facts['allocations'] as List).single['settled'], 6000);
        }
      });
      cart = await app.cart.next(cart.id);
      cart = await app.cart.add(cart.id, loss);

      Future<String> challenge([String? old]) async {
        try {
          await app.checkout.submit(
            cart.id,
            cart.revision,
            CheckoutInput(adaptiveWarning: old),
          );
          fail('Expected a fresh cost warning');
        } on AppError catch (error) {
          expect(error.message, 'm510BelowCost');
          return error.arguments['challenge']! as String;
        }
      }

      final old = await challenge();
      await app.inventory.edit(
        loss,
        input('Loss synthetic'),
        (await app.inventory.detail(loss)).revision,
        referenceCost: CostAmount.fromRupiah(Rupiah(9000)),
      );
      final renewed = await challenge(old);
      expect(renewed, isNot(old));
      final approved = await app.checkout.submit(
        cart.id,
        cart.revision,
        CheckoutInput(adaptiveWarning: renewed),
      );
      expect(approved.total.amountMinor, 6000);
      await db.read((sql) async {
        final lines = await sql.query(
          'sale_transaction_items',
          where: 'sale_transaction_id=?',
          whereArgs: [approved.id.value],
        );
        final facts =
            jsonDecode(lines.single['adaptive_price_json'] as String) as Map;
        expect(facts['costWarningReviewed'], isTrue);
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
      expect((await app.reports.reconcile()).consistent, isTrue);
    },
  );

  testWidgets('M510 simulation renders margins and equivalent basket volume', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await enablePricing();
      final product = await app.inventory.create(
        ProductInput(name: 'Simulation SKU', sellingPrice: Rupiah(10000)),
        stockTracking: false,
        referenceCost: CostAmount.fromRupiah(Rupiah(6000)),
      );
      await app.pricing.savePromotion(
        AdaptivePromotion(
          const IdGenerator().next().value,
          1,
          'Simulation rule',
          AdaptivePromoKind.price,
          value: 8500,
          skus: {product.value},
        ),
        active: true,
      );
    });
    try {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AppServices>.value(value: app),
            ChangeNotifierProvider(
              create: (_) => ManagementSessionProvider(app.management),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const AdaptivePromotionsScreen(),
          ),
        ),
      );
      final rule = find.text('Simulation rule');
      await rendered(tester, rule);
      await tester.tap(rule);
      await tester.pumpAndSettle();
      final simulate = find.widgetWithText(FilledButton, 'Simulate promotion');
      await tester.scrollUntilVisible(
        simulate,
        230,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(simulate.hitTestable(), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(simulate);
      });
      final volume = find.text(
        'Equivalent baskets for the profit of 100 normal baskets · 160',
      );
      final clock = Stopwatch()..start();
      while (volume.evaluate().isEmpty &&
          clock.elapsed < const Duration(seconds: 8)) {
        await tester.pump(const Duration(milliseconds: 50));
        final scrollable = find.byType(Scrollable).first;
        await tester.drag(scrollable, const Offset(0, -240));
        await tester.runAsync(
          () async => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
      }
      expect(volume, findsOneWidget);
      expect(find.textContaining('4000.000000 (40%)'), findsOneWidget);
      expect(find.textContaining('2500.000000 (29%)'), findsOneWidget);
      await tester.runAsync(() async {
        expect((await app.pricing.promotions()).items.single.rule.version, 1);
        expect(await db.read((sql) => sql.query('sale_transactions')), isEmpty);
      });
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.runAsync(closeFixture);
      fixtureClosed = true;
    }
  });
}
