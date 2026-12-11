import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/application/warehouse_deep_search.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:sqflite/sqflite.dart';

/// Shared host and SQLCipher assertions use only disposable namespaced files.
void m582StoreProfileSuite(
  DatabaseFactory factory,
  Future<String> Function() newPath,
) {
  test('M582 templates expose the specified identity and required fields', () {
    const presets = StoreProfileTemplate.values;
    final profiles = presets.map(StoreProfileValues.defaults).toList();
    expect(profiles.map((p) => p.features.length), [1, 8, 9, 10]);
    expect(profiles.map((p) => p.groups), [false, true, true, true]);
    expect(profiles.map((p) => p.variants), [false, true, true, true]);
    expect(profiles.map((p) => p.multipleSizes), [false, true, true, true]);
    expect(profiles.map((p) => p.wholesale), [false, true, true, true]);
    expect(profiles.map((p) => p.packaging), [false, true, true, true]);
    expect(profiles.map((p) => p.barcode), [false, true, true, true]);
    expect(profiles.map((p) => p.expiry), [false, false, true, true]);
    expect(profiles.map((p) => p.warranty), [false, false, false, true]);
    expect(profiles.map((p) => p.ui.flags), [3, 7, 63, 63]);
    expect(profiles.map((p) => p.ui.checkoutFlags), [15, 15, 15, 15]);
    expect(profiles.map((p) => p.ui.mandatoryMember), everyElement(isFalse));
    expect(profiles.first.identity, MemberIdentityMode.uniqueName);
    expect(
      profiles.skip(1).map((p) => p.identity),
      everyElement(MemberIdentityMode.requiredPhone),
    );
  });

  test(
    'M582 product creation enforces applied requirements atomically',
    () async {
      final path = await newPath();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      try {
        final app = AppServices(db);
        await app.management.configure(
          'Synthetic requirements',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        final advanced = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.advanced,
        );
        await app.settings.applyStoreProfile(advanced);
        final input = ProductInput(
          name: 'Fixture item',
          sellingPrice: Rupiah(7000),
        );
        Matcher reason(String key) =>
            isA<AppError>().having((e) => e.message, 'reason', key);
        await expectLater(
          app.inventory.create(input),
          throwsA(reason('m53InitialQuantityRequired')),
        );
        await expectLater(
          app.inventory.create(input, initialQuantity: 0),
          throwsA(reason('purchasePriceIsRequiredForInitialStock')),
        );
        expect(await db.read((sql) => sql.query('products')), isEmpty);
        final id = await app.inventory.create(
          input,
          initialQuantity: 0,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        final item = await app.inventory.detail(id);
        expect(item.quantity, 0);
        expect(
          await db.read((sql) => sql.query('stock_receipt_items')),
          isEmpty,
        );
        await app.inventory.edit(
          id,
          ProductInput(name: 'Renamed fixture', sellingPrice: Rupiah(7000)),
          item.revision,
        );
        expect((await app.inventory.detail(id)).name, 'Renamed fixture');
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
  );

  test(
    'M582 preset revision, member identity and backup facts stay consistent',
    () async {
      final path = await newPath();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      try {
        final app = AppServices(db);
        await app.management.configure(
          'Synthetic profile store',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        expect(app.management.isUnlocked, isTrue);
        final stock = await app.settings.featurePolicy();
        final migrated = await app.settings.storeProfile();
        expect(migrated.origin, isNull);
        expect(migrated.status, StoreProfileStatus.migrated);
        await expectLater(
          app.settings.previewStoreProfile(reset: true),
          throwsA(isA<AppError>()),
        );

        final simple = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.simple,
        );
        expect((await app.settings.storeProfile()).revision, migrated.revision);
        await app.settings.applyStoreProfile(simple);
        final simpleSku = await app.inventory.create(
          ProductInput(
            name: 'Synthetic Simple product',
            sellingPrice: Rupiah(6000),
          ),
          stockTracking: false,
        );
        final disabled = isA<AppError>().having(
          (e) => e.message,
          'reason',
          'storeProfileFeatureDisabled',
        );
        await expectLater(app.inventory.createStocktake(), throwsA(disabled));
        await expectLater(
          app.promotions.save(
            product: simpleSku,
            name: 'Public promotion',
            minimum: 2,
            basisPoints: 100,
            active: true,
          ),
          throwsA(disabled),
        );
        await expectLater(
          app.settings.applyStoreProfile(simple),
          throwsA(isA<AppError>()),
        );
        final retained = await app.settings.featurePolicy();
        expect(retained.stockMode, stock.stockMode);
        expect(retained.enforced, stock.enforced);
        expect(retained.taskPattern, stock.taskPattern);

        final one = await app.members.create(
          const MemberInput(name: 'Public Customer', phone: ''),
        );
        expect(one.phone, isNull);
        expect(one.needsReview, isFalse);
        await expectLater(
          app.members.create(
            const MemberInput(name: 'public  customer', phone: '081234567890'),
          ),
          throwsA(
            isA<AppError>().having(
              (e) => e.message,
              'reason',
              'storeProfileMemberNameUsed',
            ),
          ),
        );
        final growing = await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.growing,
        );
        expect(growing.impact.memberIdentityConflicts, 1);
        await app.settings.applyStoreProfile(growing);
        final legacy = await app.members.ownerDetail(one.id);
        expect(legacy.needsReview, isTrue);
        expect(legacy.restrictedCredit, isFalse);
        expect(
          (await app.members.update(
            one.id,
            legacy.revision,
            const MemberInput(
              name: 'Public Customer',
              phone: '',
              address: 'Synthetic address',
            ),
          )).id,
          one.id,
        );
        final two = await app.members.create(
          const MemberInput(name: 'Public Customer', phone: '081234567890'),
        );
        expect(two.id, isNot(one.id));

        final current = await app.settings.storeProfile();
        final customized = await app.settings.previewStoreProfile(
          changes: current.values.copyWith(groups: false),
        );
        await app.settings.applyStoreProfile(customized);
        expect(
          (await app.settings.storeProfile()).status,
          StoreProfileStatus.customized,
        );
        final reset = await app.settings.previewStoreProfile(reset: true);
        await app.settings.applyStoreProfile(reset);
        expect((await app.settings.storeProfile()).values.groups, isTrue);

        final sku = await app.inventory.create(
          ProductInput(name: 'Fixture SKU', sellingPrice: Rupiah(4500)),
          stockTracking: false,
        );
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, sku);
        final receipt = await app.checkout.submit(
          draft.id,
          draft.revision,
          CheckoutInput(
            mode: PaymentMode.debt,
            customer: CustomerChoice(id: one.id),
          ),
        );
        expect(receipt.customerName, one.name);
        expect(receipt.customerPhone, isNull);
        await db.transaction((sql) async {
          if ((await sql.query('m5_store')).isEmpty) {
            await sql.insert('m5_store', {
              'id': 1,
              'store_id': const IdGenerator().next().value,
            });
          }
        });
        await db.read((sql) async {
          final rows = await sql.query(
            'customers',
            orderBy: 'identity_optional_phone DESC',
          );
          expect(rows.first['phone_e164'], isNull);
          expect(rows.first['identity_optional_phone'], 1);
          expect(rows.last['phone_e164'], '+6281234567890');
          await BackupValidation.validateWeb(sql);
        });
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
  );
  test('M582 downgrade preserves obligations and gates new activity', () async {
    final path = await newPath();
    final db = DatabaseCoordinator(factory: factory, databasePath: path);
    try {
      final app = AppServices(
        db,
        clock: StoreClock(
          now: () => DateTime.utc(2026, 10, 29, 12),
          elapsedMilliseconds: () => 0,
        ),
      );
      await app.management.configure('Synthetic downgrade', '0001', '0001');
      await app.management.unlock('0001');
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.advanced,
        ),
      );
      final supplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'Fixture supplier',
      );
      await app.suppliers.saveTerms(supplier, 0, allowsCredit: true);
      final unitCost = CostAmount.fromRupiah(Rupiah(1000));
      final product = await app.inventory.create(
        ProductInput(name: 'Fixture product', sellingPrice: Rupiah(5000)),
        initialQuantity: 0,
        unitCost: unitCost,
      );
      final receipt = await app.inventory.receive(
        product,
        5,
        unitCost,
        supplierId: supplier,
        operationKey: 'fixture-receipt',
      );
      final laterReceipt = await app.inventory.receive(
        product,
        2,
        unitCost,
        supplierId: supplier,
        operationKey: 'fixture-later-receipt',
      );
      final day = CalendarDate('2026-10-29');
      final terms = SupplierInvoiceInput(
        invoiceDate: day,
        terms: SupplierInvoiceTerms.credit,
        dueDate: day,
      );
      final invoice = await app.suppliers.createInvoice(
        receipt,
        terms,
        operationKey: 'fixture-invoice',
      );
      final promotion = await app.promotions.save(
        product: product,
        name: 'Fixture promotion',
        minimum: 2,
        basisPoints: 100,
        active: true,
      );
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product);
      await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
      final sales = await db.read((sql) => sql.query('sale_transaction_items'));
      final stock = await app.inventory.detail(product);
      expect(stock.quantity, 6);
      final activePromotion = (await app.promotions.page()).items.single;
      final promotionRevision = activePromotion['revision'] as int;

      var count = await app.inventory.createStocktake();
      count = await app.inventory.includeStocktakeProduct(
        count.id,
        count.revision,
        product,
      );
      final batches = (await app.inventory.stocktakeObservations(
        count.lines.single.id,
      )).items;
      expect(batches, hasLength(2));
      for (final batch in batches) {
        count = await app.inventory.setStocktakeCount(
          count.id,
          count.revision,
          batch.id,
          StockInput(batch.baselineQuantity),
        );
      }
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.simple,
        ),
      );

      final disabled = isA<AppError>().having(
        (error) => error.message,
        'reason',
        'storeProfileFeatureDisabled',
      );
      await expectLater(app.inventory.createStocktake(), throwsA(disabled));
      await expectLater(
        app.suppliers.createInvoice(
          laterReceipt,
          terms,
          operationKey: 'fixture-blocked-invoice',
        ),
        throwsA(disabled),
      );
      await expectLater(
        app.promotions.save(
          id: promotion,
          product: product,
          name: 'Fixture promotion',
          minimum: 2,
          basisPoints: 200,
          active: true,
          expectedRevision: promotionRevision,
        ),
        throwsA(disabled),
      );
      expect((await app.inventory.detail(product)).row, stock.row);
      expect((await app.suppliers.invoice(invoice.id)).remaining, 5000);
      final retry = await app.suppliers.createInvoice(
        receipt,
        terms,
        operationKey: 'fixture-invoice',
      );
      expect(retry.id, invoice.id);
      await app.suppliers.payInvoice(
        invoice.id,
        invoice.revision,
        SupplierPaymentInput(
          amount: Rupiah(5000),
          date: day,
          source: SupplierPaymentSource.bank,
        ),
        operationKey: 'fixture-settlement',
      );
      expect((await app.suppliers.invoice(invoice.id)).remaining, 0);
      count = await app.inventory.confirmStocktake(
        count.id,
        count.revision,
        reason: 'Fixture physical count',
      );
      expect(count.status, 'posted');
      expect((await app.promotions.page()).items.single, activePromotion);
      await app.promotions.archive(promotion, promotionRevision);
      expect((await app.promotions.page()).items, isEmpty);

      final finalStock = await app.inventory.detail(product);
      expect(finalStock.quantity, stock.quantity);
      expect(finalStock.valueMicros, stock.valueMicros);
      await db.read((sql) async {
        expect(await sql.query('sale_transaction_items'), sales);
        expect(await sql.query('supplier_invoices'), hasLength(1));
        expect(await sql.query('supplier_payments'), hasLength(1));
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
    } finally {
      await db.close();
      await factory.deleteDatabase(path);
    }
  });
  test(
    'M582 expiry and reservation overlap across cashier and warehouse',
    () async {
      final path = await newPath();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      try {
        var now = DateTime.utc(2026, 10, 29, 12);
        final app = AppServices(
          db,
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
        );
        await app.management.configure(
          'Synthetic availability',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        final supplier = await app.inventory.saveMaster(
          MasterKind.supplier,
          'Fixture availability supplier',
        );
        final cost = CostAmount.fromRupiah(Rupiah(1500));
        final product = await app.inventory.create(
          ProductInput(
            name: 'Fixture availability tea',
            barcode: '008530006',
            sellingPrice: Rupiah(5000),
            expiryEnabled: true,
          ),
          initialQuantity: 0,
        );
        final receipt = await app.inventory.receive(
          product,
          3,
          cost,
          supplierId: supplier,
          expiry: CalendarDate('2026-10-30'),
          operationKey: 'expiry-receipt',
        );
        await app.inventory.receive(
          product,
          1,
          cost,
          supplierId: supplier,
          expiry: CalendarDate('2026-11-05'),
          operationKey: 'fresh-receipt',
        );
        final source = (await app.inventory.supplierReturnSources(
          receipt,
        )).items.single;
        final draft = await app.inventory.createSupplierReturnDraft(receipt);
        final held = await app.inventory.addSupplierReturnLine(
          draft.id,
          draft.revision,
          EntityId(source['receipt_item_id'] as String),
          quantity: 2,
        );
        expect((await app.search.scan('008530006')).saleable, 2);
        now = DateTime.utc(2026, 10, 30, 12);

        final request = DeepSearchRequest(query: 'Fixture availability tea');
        final quick = (await app.search.page(request.query)).items.single;
        final global = (await app.search.deepPage(request)).items.single;
        for (final item in [quick, global]) {
          expect(item.id, product);
          expect(item.physicalStock, 4);
          expect(item.expiredStock, 3);
          expect(item.reservedStock, 2);
          expect(item.saleable, 1);
          expect(item.canSell(2), isFalse);
        }
        final warehouse = (await app.inventory.deepPage(
          request,
          WarehouseFilter(stock: WarehouseStockFilter.expired),
        )).items.single;
        expect(warehouse.id, product);
        expect(warehouse.quantity, 4);
        expect(warehouse.expired, 3);
        expect(warehouse.held, 2);
        expect(warehouse.saleable, 1);

        var cart = await app.cart.open();
        cart = await app.cart.add(cart.id, product);
        await expectLater(
          app.cart.quantity(cart.id, product, 2),
          throwsA(
            isA<AppError>().having(
              (error) => error.message,
              'reason',
              'insufficientSaleableStock',
            ),
          ),
        );
        final sale = await app.checkout.submit(
          cart.id,
          cart.revision,
          const CheckoutInput(),
        );
        expect(sale.total.amountMinor, 5000);
        final after = await app.inventory.detail(product);
        expect(after.quantity, 3);
        expect(after.saleable, 0);
        expect(after.held, 2);
        expect(
          (await app.inventory.supplierReturnDraft(
            held.id,
          )).lines.single.reserved,
          isTrue,
        );
        await db.read((sql) async {
          final line = (await sql.query('sale_transaction_items')).single;
          expect(line['cost_micros'], cost.micros);
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        });
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
  );

  test(
    'M582 explicit local owner onboarding creates no credentials or fresh proof',
    () async {
      final path = await newPath();
      final db = DatabaseCoordinator(factory: factory, databasePath: path);
      try {
        final app = AppServices(db);
        final draft = await app.onboarding.load(forWizard: true);
        expect(draft.adaptiveSetup, isTrue);
        final staged = await app.onboarding.save(
          draft.draft.copyWith(
            name: 'Synthetic local store',
            profileTemplate: StoreProfileTemplate.simple,
            stockMode: StockMode.off,
          ),
          step: 2,
          revision: draft.revision,
        );
        expect((await app.onboarding.load(forWizard: true)).step, 2);
        await app.onboarding.finishWithoutPin(staged.revision);
        expect(await app.onboarding.needed, isFalse);
        expect(await app.management.localOwnerMode, isTrue);
        expect(await app.management.isConfigured, isFalse);
        expect(app.management.isUnlocked, isFalse);
        await expectLater(
          app.management.configure('Other', '0001', '0001'),
          throwsA(isA<AppError>()),
        );
        await app.management.enterLocalOwner();
        expect(app.management.role, ManagementRole.owner);
        await app.management.authorizeCurrent();
        expect(
          () => app.management.requireFresh('storeReset'),
          throwsA(isA<AppError>()),
        );
        await expectLater(
          app.management.reauthenticate('0001', 'security'),
          throwsA(isA<AppError>()),
        );
        expect(await app.management.localOwnerMode, isTrue);
        await app.management.enterLocalOwner();
        final preparation = await app.management.prepareLocalOwnerPin(
          '0001',
          '0001',
        );
        expect(await app.management.isConfigured, isFalse);
        app.management.discardLocalOwnerPin(preparation.proof);
        await expectLater(
          app.management.finishLocalOwnerPin(preparation.proof),
          throwsA(isA<AppError>()),
        );
        final retry = await app.management.prepareLocalOwnerPin('0001', '0001');
        await app.management.finishLocalOwnerPin(retry.proof);
        expect(await app.management.localOwnerMode, isFalse);
        expect(await app.management.isConfigured, isTrue);
        expect(app.management.isUnlocked, isFalse);
        await app.management.unlock('0001');
        await app.management.authorizeCurrent();
        expect(
          (await app.settings.storeProfile()).origin,
          StoreProfileTemplate.simple,
        );
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
  );
}
