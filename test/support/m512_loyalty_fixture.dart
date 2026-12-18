import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/application/loyalty_admin.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_platform/kasir_platform.dart';

Future<Map<String, Object?>> m512Fixture(
  Directory parent,
  DatabaseCoordinator Function(String path, int schema) coordinator, {
  KasirPlatform platform = const KasirPlatform(),
  Future<void> Function(AppServices source, EntityId sale)? verifyArchive,
  Future<void> Function(AppServices source, EntityId sale)? verifyLegacyArchive,
}) async {
  final root = await parent.createTemp('m512_loyalty_');
  final path = '${root.path}/m512_fixture.db';
  var now = DateTime.utc(2026, 5, 17, 8);
  final clock = StoreClock(now: () => now);
  final legacy = coordinator(path, 68);
  DatabaseCoordinator db = legacy;
  try {
    final legacyApp = AppServices(
      legacy,
      clock: clock,
      backupPlatform: platform,
    );
    await legacyApp.management.configure('SYNTHETIC LOYALTY', '0001', '0001');
    await legacyApp.management.unlock('0001');
    Future<EntityId> addMember(
      AppServices app,
      String name,
      String phone,
    ) async => (await app.members.create(
      MemberInput(name: name, phone: phone),
      requestId: const IdGenerator().next(),
    )).id;
    final member = await addMember(
      legacyApp,
      'Synthetic loyalty',
      '081230000011',
    );
    final other = await addMember(legacyApp, 'Synthetic other', '081230000012');
    final sku = await legacyApp.inventory.create(
      ProductInput(name: 'Loyalty fixture SKU', sellingPrice: Rupiah(10000)),
      initialQuantity: 120,
      unitCost: CostAmount.fromRupiah(Rupiah(3000)),
    );
    await legacyApp.pricing.saveCategory('Reseller', 2000, 0);
    final category = (await legacyApp.pricing.categories()).items.single;
    await legacyApp.pricing.assignCategory(other, null, category.id);
    final initial = await legacyApp.cart.open();
    var legacyCart = await legacyApp.cart.add(initial.id, sku, units: 5);
    final legacySale = await legacyApp.checkout.submit(
      legacyCart.id,
      legacyCart.revision,
      const CheckoutInput(),
    );
    legacyCart = await legacyApp.cart.next(legacyCart.id);
    legacyCart = await legacyApp.cart.add(legacyCart.id, sku, units: 15);
    await verifyLegacyArchive?.call(legacyApp, legacySale.id);

    final legacyRows = await legacy.read(
      (sql) async => {
        for (final name in [
          'sale_transactions',
          'sale_transaction_items',
          'payments',
          'payment_allocations',
          'customers',
          'cart_drafts',
          'cart_draft_items',
          'pricing_categories',
          'products',
          'product_units',
        ])
          name: await sql.query(name),
      },
    );
    await legacy.close();
    db = coordinator(path, 69);
    final app = AppServices(db, clock: clock, backupPlatform: platform);
    await app.management.unlock('0001');
    await db.read((sql) async {
      await DatabaseValidation.integrity(sql);
      for (final entry in legacyRows.entries) {
        final after = await sql.query(entry.key);
        expect(
          after.map(
            (row) => {
              for (final key in entry.value.firstOrNull?.keys ?? <String>[])
                key: row[key],
            },
          ),
          unorderedEquals(entry.value),
          reason: entry.key,
        );
      }
    });
    expect((await app.loyalty.read()).points.enabled, false);
    expect((await app.loyalty.read()).tiers.enabled, false);
    expect((await app.checkout.receipt(legacySale.id)).loyaltyEarned, 0);
    expect(
      (await app.loyalty.profile(other)).member!.mode,
      LoyaltyCategoryMode.manual,
    );
    var draft = await app.cart.open();
    expect(draft.id, legacyCart.id);
    expect(draft.total.amountMinor, 150000);

    Future<Map<String, int>> sample(int expected) async {
      final times = <int>[];
      for (var i = 0; i < 13; i++) {
        final watch = Stopwatch()..start();
        final result = await app.cart.read(draft.id);
        if (i > 0) times.add(watch.elapsedMicroseconds);
        expect(result.total.amountMinor, expected);
      }
      times.sort();
      return {'medianUs': times[5], 'p95Us': times.last};
    }

    final off = await sample(150000);
    const points = PointRules(enabled: true, expiryMonths: 3);
    final tiers = TierRules(
      enabled: true,
      levels: [
        const LoyaltyTier('base', 'Basic'),
        LoyaltyTier(
          'gold',
          'Gold',
          spent: 140000,
          sales: 1,
          days: 1,
          multiplier: 150,
          category: category.id,
        ),
      ],
    );
    await app.loyalty.save(0, points, tiers);
    await app.management.reauthenticate('0001', LoyaltyAdmin.adjustmentPurpose);
    await app.loyalty.adjust(
      member,
      'fixture:initial',
      0,
      350,
      'Synthetic opening balance',
    );
    draft = await app.cart.selectMember(draft.id, CustomerChoice(id: member));
    expect(draft.loyalty?.member?.tier?.tier?.id, 'base');
    final on = await sample(150000);
    draft = await app.cart.redeem(draft.id, draft.revision, 100);
    expect(draft.total.amountMinor, 140000);
    final linked = CheckoutInput(
      memberIntent: true,
      customer: CustomerChoice(id: member),
    );
    final watch = Stopwatch()..start();
    final paid = await app.checkout.submit(draft.id, draft.revision, linked);
    final submitUs = watch.elapsedMicroseconds;
    expect(paid.total.amountMinor, 140000);
    expect(paid.loyaltyDiscount, 10000);
    expect(paid.loyaltyEarned, 14);
    expect(
      (await app.checkout.submit(draft.id, draft.revision, linked)).id,
      paid.id,
    );
    expect((await app.loyalty.profile(member)).member!.balance, 264);
    expect((await app.loyalty.profile(member)).member!.tier!.tier!.id, 'gold');
    final text = (await app.digitalReceipts.document(
      paid.id,
      history: false,
      language: 'en',
    )).text;
    expect(text, contains('Points discount (100)'));
    expect(text, contains('Points earned 14'));

    draft = await app.cart.next(draft.id);
    expect(draft.input.customer.id, isNull);
    expect(draft.loyalty?.requested, 0);
    draft = await app.cart.selectMember(draft.id, CustomerChoice(id: member));
    draft = await app.cart.add(draft.id, sku, units: 15);
    final debt = await app.checkout.submit(
      draft.id,
      draft.revision,
      CheckoutInput(
        mode: PaymentMode.debt,
        memberIntent: true,
        customer: linked.customer,
      ),
    );
    expect(debt.loyaltyEarned, 22);
    expect(debt.loyaltyPending, true);
    expect((await app.loyalty.profile(member)).pending, 22);
    final partial = await app.receivables.preview(member, Rupiah(60000));
    await app.receivables.record(partial);
    expect((await app.loyalty.profile(member)).member!.balance, 264);
    now = now.add(const Duration(days: 1));
    await app.loyalty.save(
      1,
      const PointRules(enabled: false, value: 200),
      tiers,
    );
    final last = await app.receivables.preview(member, Rupiah(90000));
    final settlement = Stopwatch()..start();
    final settled = await app.receivables.record(last);
    final settleUs = settlement.elapsedMicroseconds;
    expect(await app.receivables.record(last), settled);
    expect((await app.loyalty.profile(member)).member!.balance, 286);
    expect((await app.loyalty.profile(member)).pending, 0);

    final sold = (await app.saleReturns.lookup(paid.number)).items.single.id;
    final quote = await app.saleReturns.preview(paid.id, [
      SaleReturnSelection(sold, 6, SaleReturnCondition.good),
    ]);
    final returned = await app.saleReturns.post(
      quote,
      operationKey: 'fixture:partial-return',
      reason: 'Synthetic return',
    );
    expect(
      await app.saleReturns.post(
        quote,
        operationKey: 'fixture:partial-return',
        reason: 'Synthetic return',
      ),
      isA<SaleReturnReceipt>().having(
        (receipt) => receipt.id,
        'id',
        returned.id,
      ),
    );
    expect(quote.net.amountMinor, 56003);
    expect((await app.loyalty.profile(member)).member!.balance, 322);
    final remainder = await app.saleReturns.preview(paid.id, [
      SaleReturnSelection(sold, 9, SaleReturnCondition.good),
    ]);
    expect(
      quote.net.amountMinor + remainder.net.amountMinor,
      paid.total.amountMinor,
    );
    await app.saleReturns.post(
      remainder,
      operationKey: 'fixture:final-return',
      reason: 'Synthetic return',
    );
    expect((await app.loyalty.profile(member)).member!.balance, 372);

    final advanced = await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.advanced,
    );
    await app.settings.applyStoreProfile(advanced);
    final modern = await app.cart.next(draft.id);
    draft = await app.cart.selectMember(modern.id, CustomerChoice(id: other));
    await app.pricing.savePromotion(
      AdaptivePromotion(
        const IdGenerator().next().value,
        1,
        'Synthetic promotion',
        AdaptivePromoKind.price,
        value: 9000,
        skus: {sku.value},
      ),
      active: true,
    );
    draft = await app.cart.add(draft.id, sku);
    expect(draft.total.amountMinor, 8000);
    draft = await app.cart.priceChoice(draft.id, sku, CartPriceChoice.general);
    expect(draft.total.amountMinor, 9000);
    draft = await app.cart.priceChoice(draft.id, sku, CartPriceChoice.retail);
    expect(draft.total.amountMinor, 10000);
    await app.loyalty.pricingMode(
      other,
      LoyaltyCategoryMode.manual,
      LoyaltyCategoryMode.none,
    );
    draft = await app.cart.priceChoice(
      draft.id,
      sku,
      CartPriceChoice.automatic,
    );
    expect(draft.total.amountMinor, 9000);
    now = DateTime.utc(2026, 9, 1);
    expect((await app.loyalty.profile(member)).member!.balance, 350);

    await db.read((sql) async {
      await DatabaseValidation.integrity(sql);
      await BackupValidation.validateWeb(sql);
    });
    await verifyArchive?.call(app, paid.id);
    app.management.lock();
    await expectLater(
      app.loyalty.read(),
      throwsA(
        isA<AppError>().having(
          (e) => e.message,
          'key',
          'managementSessionLockedEnterPinAgain',
        ),
      ),
    );
    return {
      'schema': 69,
      'sourceSchema': 68,
      'off': off,
      'on': on,
      'samplesPerMode': 12,
      'submitUs': submitUs,
      'settlementUs': settleUs,
      'baseSale': 150000,
      'netSale': 140000,
    };
  } finally {
    await db.close();
    await root.delete(recursive: true);
  }
}
