import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_platform/kasir_platform.dart';

Future<Map<String, Object?>> m510SaleFixture(
  DatabaseFactory factory, {
  DatabaseCoordinator Function(
    String path,
    void Function(Duration wait, Duration held) timing,
  )?
  createCoordinator,
  KasirPlatform platform = const KasirPlatform(),
  Future<void> Function(AppServices app, EntityId sale)? verifyArchive,
}) async {
  final parent = createCoordinator == null
      ? Directory.systemTemp
      : Directory(await factory.getDatabasesPath());
  final directory = await parent.createTemp('m510_pricing_');
  final path = '${directory.path}/m5_regression_510.db';
  final leases = <int>[];
  void timing(Duration _, Duration held) => leases.add(held.inMicroseconds);
  final db =
      createCoordinator?.call(path, timing) ??
      DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        onLeaseTiming: timing,
      );
  var now = DateTime.utc(2026, 12, 17, 8);
  final app = AppServices(
    db,
    clock: StoreClock(now: () => now),
    backupPlatform: platform,
  );
  final timer = Stopwatch()..start();
  Future<EntityId> create(String suffix, int cost) => app.inventory.create(
    ProductInput(name: 'Fixture pricing $suffix', sellingPrice: Rupiah(10000)),
    initialQuantity: 30,
    unitCost: CostAmount.fromRupiah(Rupiah(cost)),
  );
  try {
    await app.management.configure('SYNTHETIC M510', '0001', '0001');
    await app.management.unlock('0001');
    final config = await app.settings.storeProfile();
    expect(config.values.adaptivePricing, 0);
    final a = await create('A', 2500);
    final b = await create('B', 2500);
    final member = await app.members.create(
      const MemberInput(name: 'Synthetic reseller', phone: '081230000010'),
      requestId: const IdGenerator().next(),
    );
    await app.pricing.saveCategory('Synth reseller', 1000, 0);
    final category = (await app.pricing.categories()).items.single;
    await app.pricing.assignCategory(member.id, null, category.id);
    await app.pricing.saveTiers(a, (await app.inventory.detail(a)).revision, [
      const PricingTier(5, 8500),
      const PricingTier(10, 7500),
    ]);
    final profile = await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.advanced,
    );
    await app.settings.applyStoreProfile(profile);
    var draft = await app.cart.open();
    draft = await app.cart.add(draft.id, a, units: 5);
    expect(draft.total.amountMinor, 42500);
    draft = await app.cart.selectMember(
      draft.id,
      CustomerChoice(id: member.id),
    );
    expect(draft.adaptiveQuote?.category?.id, category.id);
    final ruleId = const IdGenerator().next().value;
    AdaptivePromotion promotion(int version, int value) => AdaptivePromotion(
      ruleId,
      version,
      'Fixture bundle',
      AdaptivePromoKind.bundle,
      value: value,
      components: {a.value: 2, b.value: 1},
      schedule: const PricingSchedule(fromMinute: 900, untilMinute: 960),
    );
    final rule = promotion(1, 20001);
    expect(
      await app.pricing.scheduledExample(rule.schedule),
      DateTime.utc(2026, 12, 17, 8).millisecondsSinceEpoch,
    );
    final sim = await app.pricing.simulate(rule, {
      a.value: 2,
      b.value: 1,
    }, category: category.id);
    expect(sim.quote.net, 20001);
    expect(sim.complete, true);
    await app.pricing.savePromotion(rule, active: true);
    draft = await app.cart.add(draft.id, b, units: 2);
    final old = draft;
    expect(draft.total.amountMinor, 49002);
    await app.pricing.savePromotion(promotion(2, 20002), active: true);
    const general = CheckoutInput();
    final input = CheckoutInput(
      memberIntent: true,
      customer: CustomerChoice(id: member.id),
    );
    await expectLater(
      app.checkout.submit(draft.id, draft.revision, input),
      throwsA(
        isA<AppError>().having((e) => e.message, 'code', 'm3PricesChanged'),
      ),
    );
    draft = await app.cart.acceptPrices(draft.id, draft.revision);
    expect(draft.revision, greaterThan(old.revision));
    expect(draft.total.amountMinor, 49004);
    now = DateTime.utc(2026, 12, 17, 9);
    await expectLater(
      app.checkout.submit(draft.id, draft.revision, input),
      throwsA(
        isA<AppError>().having((e) => e.message, 'code', 'm3PricesChanged'),
      ),
    );
    now = DateTime.utc(2026, 12, 17, 8, 59);
    await expectLater(
      app.checkout.submit(draft.id, draft.revision, general),
      throwsA(
        isA<AppError>().having((e) => e.message, 'code', 'm3PricesChanged'),
      ),
    );
    leases.clear();
    final warmReads = <int>[];
    for (var i = 0; i < 21; i++) {
      final watch = Stopwatch()..start();
      final read = await app.cart.read(draft.id);
      if (i > 0) warmReads.add(watch.elapsedMicroseconds);
      expect(read.total.amountMinor, 49004);
    }
    final priceLease = leases.fold<int>(
      0,
      (longest, value) => longest > value ? longest : value,
    );
    warmReads.sort();
    final sale = await app.checkout.submit(draft.id, draft.revision, input);
    expect(
      (await app.checkout.submit(draft.id, draft.revision, input)).id,
      sale.id,
    );
    expect(sale.total.amountMinor, 49004);
    expect((await app.inventory.detail(a)).quantity, 25);
    expect((await app.inventory.detail(b)).quantity, 28);
    final version3 = promotion(3, 24000);
    await app.pricing.savePromotion(version3, active: false, archive: true);
    final source = await app.saleReturns.lookup(sale.number);
    final item = source.items.singleWhere((p) => p.sold == 5);
    final selections = [
      SaleReturnSelection(item.id, 1, SaleReturnCondition.good),
    ];
    final quote = await app.saleReturns.preview(sale.id, selections);
    expect(quote.net.amountMinor, 6668);
    await app.saleReturns.post(
      quote,
      operationKey: const IdGenerator().next().value,
      reason: 'Fixture return',
    );
    final remainder = await app.saleReturns.preview(sale.id, [
      SaleReturnSelection(item.id, 4, SaleReturnCondition.good),
    ]);
    expect(
      remainder.net.amountMinor + quote.net.amountMinor,
      item.net.amountMinor,
    );
    await app.saleReturns.post(
      remainder,
      operationKey: const IdGenerator().next().value,
      reason: 'Fixture return',
    );
    expect((await app.inventory.detail(a)).quantity, 30);
    await db.read((sql) async {
      await BackupValidation.validateWeb(sql);
      expect(
        (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
        'ok',
      );
      expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });
    final next = await app.cart.next(draft.id);
    final ref = await create('C', 9500);
    final below = AdaptivePromotion(
      const IdGenerator().next().value,
      1,
      'Warning sale',
      AdaptivePromoKind.price,
      value: 9000,
      skus: {ref.value},
    );
    await app.pricing.savePromotion(below, active: true);
    final loss = await app.cart.add(next.id, ref);
    String? challenge;
    try {
      await app.checkout.submit(loss.id, loss.revision, const CheckoutInput());
      fail('Expected new below-cost review');
    } on AppError catch (e) {
      expect(e.message, 'm510BelowCost');
      challenge = e.arguments['challenge'] as String?;
      expect(challenge, isNotNull);
    }
    final reviewed = await app.checkout.submit(
      loss.id,
      loss.revision,
      CheckoutInput(adaptiveWarning: challenge),
    );
    expect(reviewed.total.amountMinor, 9000);
    await verifyArchive?.call(app, sale.id);
    return {
      'quoteWarmCount': warmReads.length,
      'quoteP95us': warmReads[18],
      'quoteMaxLeaseUs': priceLease,
      'archiveRestored': verifyArchive != null,
      'paid': sale.total.amountMinor,
      'refund': item.net.amountMinor,
      'schema': db.schemaVersion,
      'elapsedMs': timer.elapsedMilliseconds,
    };
  } finally {
    await db.close();
    await factory.deleteDatabase(path);
    await directory.delete(recursive: true);
  }
}
