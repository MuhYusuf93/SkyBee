import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/pricing/application/pricing_admin.dart';
import 'package:kasir_app/features/pricing/domain/adaptive_pricing_engine.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m510_pricing_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  const engine = AdaptivePricingEngine();
  final time = DateTime.utc(2026, 12, 17);
  AdaptivePromotion bundle(String id, int net, Map<String, int> recipe) =>
      AdaptivePromotion(
        id,
        1,
        id,
        AdaptivePromoKind.bundle,
        value: net,
        components: recipe,
      );

  test('normal and transaction alternatives use eligible normal subtotal', () {
    const reseller = PricingCategory(
      'R',
      1,
      'Reseller',
      1000,
      sku: {'A': CategoryPrice(CategoryPriceKind.price, 8000)},
    );
    const tiers = [PricingTier(5, 8500), PricingTier(10, 7500)];
    const product = AdaptivePromotion(
      'P',
      1,
      'Product',
      AdaptivePromoKind.percent,
      value: 1500,
      skus: {'A'},
    );
    expect(
      engine
          .quote(
            [const PricingItem('A', 5, 10000, tiers: tiers)],
            [product],
            localTime: time,
            category: reseller,
          )
          .net,
      40000,
    );
    expect(
      engine
          .quote(
            [const PricingItem('A', 10, 10000, tiers: tiers)],
            [product],
            localTime: time,
            category: reseller,
          )
          .net,
      75000,
    );
    const minimum = AdaptivePromotion(
      'T',
      1,
      'Transaction',
      AdaptivePromoKind.minimum,
      value: 20,
      minimum: 100,
    );
    const item = PricingItem('B', 10, 10);
    const amount = AdaptivePromotion(
      'P',
      1,
      'Product',
      AdaptivePromoKind.amount,
      value: 1,
      skus: {'B'},
    );
    final selected = engine.quote([item], [minimum, amount], localTime: time);
    expect(selected.net, 80);
    expect(
      selected.lines['B']!.allocations.single.source,
      AdaptivePriceSource.transaction,
    );
    const normal = PricingCategory('R', 1, 'Reseller', 500);
    expect(
      engine.quote([item], [minimum], localTime: time, category: normal).net,
      95,
    );
    final tie = engine.quote(
      [item],
      [amount],
      localTime: time,
      category: const PricingCategory('r', 1, 'Member', 1000),
    );
    expect(tie.promoSavings, 0);
    expect(
      tie.lines['B']!.allocations.single.source,
      AdaptivePriceSource.category,
    );
  });

  test('package overlap is exact against an exhaustive small oracle', () {
    final random = Random(510);
    for (var sample = 0; sample < 80; sample++) {
      final a = 1 + random.nextInt(5),
          b = 1 + random.nextInt(5),
          c = 1 + random.nextInt(5);
      final n = [
        1 + random.nextInt(19),
        1 + random.nextInt(19),
        1 + random.nextInt(19),
      ];
      final rules = [
        bundle('AB', n[0], {'A': 1, 'B': 1}),
        bundle('BC', n[1], {'B': 1, 'C': 1}),
        bundle('AC', n[2], {'A': 1, 'C': 1}),
      ];
      final items = [
        PricingItem('A', a, 10),
        PricingItem('B', b, 10),
        PricingItem('C', c, 10),
      ];
      var oracle = 10 * (a + b + c);
      for (var ab = 0; ab <= min(a, b); ab++) {
        for (var bc = 0; bc <= min(b - ab, c); bc++) {
          for (var ac = 0; ac <= min(a - ab, c - bc); ac++) {
            oracle = min(
              oracle,
              ab * n[0] +
                  bc * n[1] +
                  ac * n[2] +
                  10 * (a + b + c - 2 * (ab + bc + ac)),
            );
          }
        }
      }
      final quote = engine.quote(items, rules, localTime: time);
      final reversed = engine.quote(
        items.reversed,
        rules.reversed,
        localTime: time,
      );
      expect(quote.net, oracle);
      expect(
        quote.lines.map(
          (key, value) => MapEntry(
            key,
            value.allocations.map((part) => part.toJson()).toList(),
          ),
        ),
        reversed.lines.map(
          (key, value) => MapEntry(
            key,
            value.allocations.map((part) => part.toJson()).toList(),
          ),
        ),
      );
    }
  });

  test(
    'BOGO needs separate gift units and package residual tier is re-evaluated',
    () {
      const bogo = AdaptivePromotion(
        'G',
        1,
        'Gift',
        AdaptivePromoKind.buyGet,
        components: {'A': 2},
        giftSku: 'A',
        giftUnits: 1,
      );
      expect(
        engine
            .quote([const PricingItem('A', 2, 10000)], [bogo], localTime: time)
            .suggestions
            .single
            .units,
        1,
      );
      expect(
        engine
            .quote([const PricingItem('A', 3, 10000)], [bogo], localTime: time)
            .net,
        20000,
      );
      expect(
        engine
            .quote([const PricingItem('A', 7, 10000)], [bogo], localTime: time)
            .net,
        50000,
      );
      expect(
        engine
            .quote(
              [
                const PricingItem('A', 5, 10000, tiers: [PricingTier(5, 7500)]),
              ],
              [bogo],
              localTime: time,
            )
            .net,
        37500,
      );
    },
  );

  test('schedule treats overnight weekday and end minute consistently', () {
    const schedule = PricingSchedule(
      start: '2026-12-14',
      end: '2026-12-15',
      days: 1,
      fromMinute: 1320,
      untilMinute: 120,
    );
    expect(schedule.includes(DateTime.utc(2026, 12, 14, 21, 59)), false);
    expect(schedule.includes(DateTime.utc(2026, 12, 14, 22)), true);
    expect(schedule.includes(DateTime.utc(2026, 12, 15, 1, 59)), true);
    expect(schedule.includes(DateTime.utc(2026, 12, 15, 2)), false);
    expect(schedule.includes(DateTime.utc(2026, 12, 21, 23)), false);
  });

  test('new preset defaults and exact equivalent-volume baseline', () {
    expect(
      StoreProfileTemplate.values.map(
        (mode) => StoreProfileValues.defaults(mode).adaptivePricing,
      ),
      [0, 73, 127, 127],
    );
    expect(allocatePrice(20000, {'b': 10000, 'a': 10000, 'c': 10000}), {
      'a': 6667,
      'b': 6667,
      'c': 6666,
    });
    final quote = engine.quote(
      [const PricingItem('A', 1, 10000)],
      [
        const AdaptivePromotion(
          'P',
          1,
          '15%',
          AdaptivePromoKind.percent,
          value: 1500,
          skus: {'A'},
        ),
      ],
      localTime: time,
    );
    final simulation = PricingSimulation(
      quote,
      1,
      BigInt.from(6000000000),
      quote.normal,
      quote.net,
    );
    expect(simulation.normalProfit, BigInt.from(4000000000));
    expect(simulation.promoProfit, BigInt.from(2500000000));
    expect(simulation.equivalentVolume(100), BigInt.from(160));
    expect(
      PricingSimulation(quote, 0, BigInt.zero, 0, 0).equivalentVolume(100),
      isNull,
    );
  });

  test(
    'populated schema 65 preserves manual wholesale and legacy promotions',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'kasir_pricing_migration_',
      );
      final path = '${folder.path}/m5_regression_510.db';
      var database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
        schemaVersion: 65,
      );
      try {
        var app = AppServices(database);
        await app.management.configure('SYNTHETIC LEGACY', '0001', '0001');
        await app.management.unlock('0001');
        final sku = await app.inventory.create(
          ProductInput(
            name: 'Legacy',
            sellingPrice: Rupiah(10000),
            wholesalePrice: Rupiah(8500),
          ),
          initialQuantity: 15,
          unitCost: CostAmount.fromRupiah(Rupiah(4000)),
        );
        final promo = await app.promotions.save(
          product: sku,
          name: 'Old promo',
          minimum: 3,
          basisPoints: 500,
          active: true,
        );
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, sku, units: 3);
        expect(draft.total.amountMinor, 28500);
        draft = await app.cart.pricing(draft.id, sku, PricingMode.wholesale);
        expect(draft.total.amountMinor, 25500);
        await database.close();
        database = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
        );
        app = AppServices(database);
        final reopened = await app.cart.open();
        expect(reopened.revision, draft.revision);
        expect(reopened.total.amountMinor, 25500);
        expect(reopened.priceChanged, false);
        expect(reopened.adaptive, false);
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.simple,
          ),
        );
        final simplified = await app.cart.pricing(
          reopened.id,
          sku,
          PricingMode.retail,
        );
        expect(simplified.total.amountMinor, 30000);
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.growing,
          ),
        );
        final reactivated = await app.cart.read(simplified.id);
        expect(reactivated.lines.single.product.promotion?.id, promo.value);
        expect(reactivated.adaptiveQuote?.net, 25500);
        await database.read((sql) async {
          expect(
            (await sql.query('quantity_promotions')).single['id'],
            promo.value,
          );
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
        });
      } finally {
        await database.close();
        await databaseFactoryFfi.deleteDatabase(path);
        await folder.delete();
      }
    },
  );

  test(
    'live price, payment checks, immutable returns and restore validation',
    () async => m510SaleFixture(databaseFactoryFfi),
  );

  test(
    'category archive reprices the same draft and warehouse cannot edit',
    () async {
      final folder = await Directory.systemTemp.createTemp('kasir_price_role_');
      final path = '${folder.path}/m5_regression_510.db';
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      try {
        final app = AppServices(database);
        await app.management.configure(
          'SYNTHETIC PRICING ROLE',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.advanced,
          ),
        );
        final a = await app.inventory.create(
          ProductInput(name: 'Fixture override', sellingPrice: Rupiah(10000)),
          initialQuantity: 5,
          unitCost: CostAmount.fromRupiah(Rupiah(5000)),
        );
        await app.pricing.saveCategory('Synthetic tier', 1000, 5);
        final category = (await app.pricing.categories()).items.single;
        await app.pricing.saveOverride(
          category,
          'sku',
          a.value,
          const CategoryPrice(CategoryPriceKind.price, 8000),
        );
        final member = await app.members.create(
          const MemberInput(name: 'Synthetic customer', phone: '081230000020'),
        );
        await app.pricing.assignCategory(member.id, null, category.id);
        var basket = await app.cart.open();
        basket = await app.cart.selectMember(
          basket.id,
          CustomerChoice(id: member.id),
        );
        basket = await app.cart.add(basket.id, a);
        expect(basket.total.amountMinor, 8000);
        final liveCategory = (await app.pricing.categories()).items.single;
        await app.pricing.saveCategory(
          liveCategory.name,
          liveCategory.basisPoints,
          liveCategory.position,
          existing: liveCategory,
          archived: true,
        );
        final changed = await app.cart.read(basket.id);
        expect(changed.priceChanged, isTrue);
        expect(changed.adaptiveQuote?.net, 10000);
        expect(changed.input.customer.id, member.id);
        final reconfirmed = await app.cart.acceptPrices(
          basket.id,
          basket.revision,
          expectedQuote: changed.currentQuoteJson,
          reviewed: await app.cart.previewPrices(basket.id, basket.revision),
        );
        expect(reconfirmed.total.amountMinor, 10000);
        expect(reconfirmed.revision, greaterThan(basket.revision));
        final archived = (await app.pricing.categories(
          archived: true,
        )).items.single;
        await app.pricing.saveCategory(
          archived.name,
          archived.basisPoints,
          archived.position,
          existing: archived,
        );
        expect((await app.cart.read(basket.id)).adaptiveQuote?.net, 8000);
        await app.management.reauthenticate('0001', 'security');
        await app.management.setTaskPattern(
          3,
          warehousePin: '1234',
          confirmation: '1234',
        );
        await app.management.unlock('1234', role: ManagementRole.warehouse);
        final denied = isA<AppError>().having(
          (e) => e.message,
          'code',
          'm53OwnerRequired',
        );
        await expectLater(app.pricing.categories(), throwsA(denied));
        await expectLater(
          app.pricing.saveCategory('Unauthorized', 0, 0),
          throwsA(denied),
        );
      } finally {
        await database.close();
        await databaseFactoryFfi.deleteDatabase(path);
        await folder.delete();
      }
    },
  );

  test(
    'BOGO split payment and cash rounding reconcile across partial returns',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'kasir_pricing_split_',
      );
      final path = '${folder.path}/m5_regression_510.db';
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      try {
        final app = AppServices(database);
        await app.management.configure(
          'SYNTHETIC ADAPTIVE SPLIT',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        final stock = await app.inventory.create(
          ProductInput(name: 'BOGO split fixture', sellingPrice: Rupiah(10001)),
          initialQuantity: 12,
          unitCost: CostAmount.fromRupiah(Rupiah(4000)),
        );
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.advanced,
          ),
        );
        final policy = await app.cashRounding.save(
          await app.cashRounding.forOwner(),
          500,
        );
        await app.pricing.savePromotion(
          AdaptivePromotion(
            const IdGenerator().next().value,
            1,
            'Two plus one',
            AdaptivePromoKind.buyGet,
            components: {stock.value: 2},
            giftSku: stock.value,
            giftUnits: 1,
          ),
          active: true,
        );
        var basket = await app.cart.open();
        basket = await app.cart.add(basket.id, stock, units: 3);
        expect(basket.total.amountMinor, 20002);
        final method = NonCashTender(NonCashMethod.qris, Rupiah(10000));
        CheckoutInput save(NonCashTender external) => CheckoutInput(
          cash: true,
          tender: Rupiah(12000),
          tenderRaw: '12000',
          nonCash: external,
          roundingRevision: policy.revision,
          roundingMinor: 2,
        );
        final stale = method.confirm(
          basket.id,
          basket.revision,
          20002,
          20000,
          policy.revision,
        );
        basket = await app.cart.quantity(basket.id, stock, 4);
        await expectLater(
          app.checkout.submit(basket.id, basket.revision, save(stale)),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'code',
              'm54NonCashUnconfirmed',
            ),
          ),
        );
        expect((await app.inventory.detail(stock)).quantity, 12);
        basket = await app.cart.quantity(basket.id, stock, 3);
        final confirmed = save(
          method.confirm(
            basket.id,
            basket.revision,
            20002,
            20000,
            policy.revision,
          ),
        );
        final receipt = await app.checkout.submit(
          basket.id,
          basket.revision,
          confirmed,
        );
        expect(receipt.total.amountMinor, 20000);
        expect(receipt.cashTender!.change.amountMinor, 2000);
        expect(receipt.nonCash!.amount.amountMinor, 10000);
        expect(
          (await app.checkout.submit(basket.id, basket.revision, confirmed)).id,
          receipt.id,
        );
        expect((await app.inventory.detail(stock)).quantity, 9);
        final source = await app.saleReturns.lookup(receipt.number);
        final selection = [
          SaleReturnSelection(
            source.items.single.id,
            1,
            SaleReturnCondition.good,
          ),
        ];
        final allocation = <int>[];
        for (var i = 0; i < 3; i++) {
          final quote = await app.saleReturns.preview(receipt.id, selection);
          allocation.add(quote.net.amountMinor);
          await app.saleReturns.post(
            quote,
            operationKey: const IdGenerator().next().value,
            reason: 'Synthetic refund allocation',
          );
        }
        expect(allocation, [6667, 6667, 6666]);
        expect((await app.inventory.detail(stock)).quantity, 12);
        await expectLater(
          app.saleReturns.preview(receipt.id, selection),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'code',
              'm54ReturnQuantity',
            ),
          ),
        );
        await database.read(BackupValidation.validateWeb);
      } finally {
        await database.close();
        await databaseFactoryFfi.deleteDatabase(path);
        await folder.delete();
      }
    },
  );
}
