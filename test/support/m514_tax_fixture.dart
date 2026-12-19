import 'package:kasir_app/features/tax/application/tax_report.dart';
import 'dart:io';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_platform/kasir_platform.dart';

Future<Map<String, Object?>> m514Fixture(
  Directory parent,
  DatabaseCoordinator Function(String, int) open, {
  KasirPlatform platform = const KasirPlatform(),
  Future<void> Function(AppServices, SaleReceipt, bool)? archive,
}) async {
  final root = await parent.createTemp('m514_tax_');
  final path = '${root.path}/tax.db';
  var database = open(path, 71);
  Money money(int n) => Money(n, 'IDR', 0);
  try {
    final old = AppServices(database, backupPlatform: platform);
    await old.management.configure('SYNTHETIC TAX', '0001', '0001');
    await old.management.unlock('0001');
    Future<EntityId> sku(String name, int price) => old.inventory.create(
      ProductInput(name: name, sellingPrice: money(price)),
      initialQuantity: 25,
      unitCost: CostAmount.fromMoney(money(30000)),
    );
    final inc = await sku('Embedded', 111000),
        ex = await sku('Added', 100005),
        zero = await sku('Outside', 50000);
    var cart = await old.cart.open();
    cart = await old.cart.add(cart.id, inc);
    final legacy = await old.checkout.submit(
      cart.id,
      cart.revision,
      const CheckoutInput(),
    );
    await archive?.call(old, legacy, true);
    await database.close();
    database = open(path, 72);
    final app = AppServices(database, backupPlatform: platform);
    await app.management.unlock('0001');
    final owner = TaxSettings(app.paymentSettings);
    expect((await app.checkout.receipt(legacy.id)).taxes, isEmpty);
    expect((await app.checkout.receipt(legacy.id)).total.amountMinor, 111000);
    for (final preset in StoreProfileTemplate.values) {
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(template: preset),
      );
      expect((await owner.load()).enabled, isFalse);
    }
    final p = await owner.load();
    p.rules.add(
      const TaxRule(
        'standard',
        'PPN',
        TaxKind.ppn,
        1200,
        from: 1738368000000,
        numerator: 11,
        denominator: 12,
      ),
    );
    p
      ..enabled = true
      ..pkp = PkpStatus.nonPkp
      ..fallback = 'standard'
      ..admin = 'outside';
    await expectLater(owner.preview(p, {}), throwsA(invalidTax));
    p.pkp = PkpStatus.pkp;
    final edits = {
      'product:${ex.value}': (rule: 'standard', inclusive: false),
      'product:${zero.value}': (rule: 'outside', inclusive: null),
    };
    final review = await owner.preview(p, edits);
    expect(review.affected, 3);
    await owner.confirm(p, edits, review.proof);
    await expectLater(
      owner.confirm(p, edits, review.proof),
      throwsA(invalidTax),
    );
    cart = await app.cart.next(cart.id);
    for (final id in [inc, ex, ex, ex, zero]) {
      cart = await app.cart.add(cart.id, id);
    }
    expect(cart.tax!.embeddedMerchandise, 11000);
    expect(cart.tax!.added, 33002);
    expect(cart.total.amountMinor, 494017);
    await expectLater(
      app.checkout.submit(cart.id, cart.revision, const CheckoutInput()),
      throwsA(anything),
    );
    final input = CheckoutInput(taxReview: cart.tax!.review);
    final sale = await app.checkout.submit(cart.id, cart.revision, input);
    expect(
      (await app.checkout.submit(cart.id, cart.revision, input)).id,
      sale.id,
    );
    expect(sale.total.amountMinor, 494017);
    expect(sale.taxes.length, 3);
    final off = await owner.load()
      ..enabled = false;
    await owner.confirm(off, {}, (await owner.preview(off, {})).proof);
    final items = (await app.saleReturns.lookup(sale.number)).items;
    final sold = items.singleWhere((x) => x.sold == 3);
    var returned = 0;
    for (var i = 0; i < 3; i++) {
      final quote = await app.saleReturns.preview(sale.id, [
        SaleReturnSelection(sold.id, 1, SaleReturnCondition.good),
      ]);
      returned += quote.net.amountMinor;
      await app.saleReturns.post(
        quote,
        operationKey: 'm514-return-$i',
        reason: 'Fixture',
      );
    }
    expect(returned, 333017);
    expect((await app.checkout.receipt(sale.id)).taxes, sale.taxes);
    final filter = await app.reports.currentMonth();
    final summary = await app.reports.summary(filter);
    expect(summary.salesMinor, 261000);
    final facts = await database.read((db) => TaxReport.summary(db, filter));
    expect(
      facts.singleWhere((r) => r['classification'] == 'ppn')['recorded'],
      11000,
    );
    expect(
      facts.singleWhere((r) => r['classification'] == 'unknown')['recorded'],
      isNull,
    );
    final events = await database.read((db) => TaxReport.page(db, filter));
    expect(events.length, 7);
    final receipt = (await app.digitalReceipts.document(
      sale.id,
      history: true,
      language: 'en',
    )).text;
    expect(receipt, contains('PPN'));
    await database.read(DatabaseValidation.integrity);
    await database.read(BackupValidation.validateWeb);
    await archive?.call(app, sale, false);
    app.management.lock();
    await expectLater(owner.load(), throwsA(anything));
    return {
      'version': 72,
      'total': sale.total.amountMinor,
      'included': 11000,
      'added': 33002,
      'returned': returned,
    };
  } finally {
    await database.close();
    await root.delete(recursive: true);
  }
}
