import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/management/application/pin_hasher.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/inventory/domain/stock_rules.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/features/inventory/domain/change_record.dart';
import 'package:kasir_app/features/reports/domain/operational_report.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'database_contract_suite.dart';

/// Native SQLite and real 600k-round crypto. Shared synthetic verifier fixture
/// saves setup hashing, but every unlock still verifies the production KDF.
void managementInventorySuite(
  DatabaseFactory factory,
  Future<String> Function() newPath,
) {
  late DatabaseCoordinator db;
  late String databasePath;
  late ManagementService access;
  late InventoryService inventory;
  late DateTime now;
  late StoreClock clock;
  late Map<String, Object?> verifier;
  const recovery = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
  setUpAll(() async {
    const hasher = PinHasher();
    final salt = hasher.randomBytes(32);
    final timer = Stopwatch()..start();
    final hash = await hasher.derive('pin:0001', salt);
    // ignore: avoid_print
    print(
      'KDF 600000 rounds / 256 bits: ${timer.elapsedMilliseconds} ms (test target, non-release)',
    );
    verifier = {
      'id': 1,
      'pin_verifier': hash,
      'salt': salt,
      'recovery_verifier': await hasher.derive('recovery:$recovery', salt),
      'kdf_name': 'PBKDF2-HMAC-SHA256',
      'kdf_parameters': jsonEncode({
        'iterations': PinHasher.iterations,
        'bits': 256,
      }),
      'last_attempt_at': 0,
    };
  });
  setUp(() async {
    now = DateTime.utc(2026, 10, 12, 17, 0);
    clock = StoreClock(
      now: () => now,
      elapsedMilliseconds: () => now.millisecondsSinceEpoch,
    );
    databasePath = await newPath();
    db = DatabaseCoordinator(factory: factory, databasePath: databasePath);
    access = ManagementService(db, clock);
    inventory = InventoryService(db, access);
    await db.transaction(
      (dbTxn) => dbTxn.insert('management_credentials', verifier),
    );
  });
  tearDown(() async {
    await db.close();
    await factory.deleteDatabase(databasePath);
  });
  Future<void> unlock() => access.unlock('0001');
  ProductInput input({
    String name = 'Test barang',
    String? sku,
    String? barcode,
    bool expiry = false,
    EntityId? category,
  }) => ProductInput(
    name: name,
    sellingPrice: Rupiah(12000),
    sku: sku,
    barcode: barcode,
    expiryEnabled: expiry,
    categoryId: category,
    aliases: ['air', 'minum'],
  );
  Future<void> reconcile(EntityId id) async {
    await db.read((sql) async {
      final row = (await sql.query(
        'products',
        where: 'id=?',
        whereArgs: [id.value],
      )).single;
      final ledger = (await sql.rawQuery(
        'SELECT COALESCE(SUM(quantity_delta),0) qty,COALESCE(SUM(value_delta_micros),0) value FROM stock_history WHERE product_id=?',
        [id.value],
      )).single;
      final batches = (await sql.rawQuery(
        'SELECT COALESCE(SUM(remaining_quantity),0) qty FROM stock_batches WHERE product_id=?',
        [id.value],
      )).single;
      expect(ledger['qty'], row['stock_quantity']);
      expect(ledger['value'], row['inventory_value_micros']);
      expect(batches['qty'], row['stock_quantity']);
      expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    });
  }

  test(
    'M581 selected SKU creation is atomic and compares canonical sizes',
    () async {
      await unlock();
      await SettingsService(
        db,
        access,
      ).saveFeaturePolicy(const StoreFeaturePolicy(productGroups: true));
      GroupedProductInput row(
        String name,
        int size,
        String unit, {
        String? distinction,
      }) => GroupedProductInput(
        ProductInput(
          name: name,
          sellingPrice: Rupiah(12000),
          attributes: ProductAttributes(sizeMilli: size, unit: unit),
        ),
        choice: ProductGroupChoice(
          variant: 'Lavender',
          distinction: distinction,
        ),
        initialQuantity: 1,
        unitCost: CostAmount.fromRupiah(Rupiah(5000)),
      );
      await expectLater(
        inventory.createProductGroup(
          draftId: const IdGenerator().next(),
          name: 'Deterjen',
          products: [row('Kecil', 800000, 'g'), row('Ganda', 800, 'kg')],
        ),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'message',
            'm581DuplicateCombination',
          ),
        ),
      );
      for (final table in [
        'product_groups',
        'product_group_variants',
        'products',
        'stock_history',
        'stock_receipts',
      ]) {
        expect(await db.read((sql) => sql.query(table)), isEmpty);
      }
      final draftId = const IdGenerator().next();
      final id = await inventory.createProductGroup(
        draftId: draftId,
        name: 'Deterjen',
        attributeLabel: 'Aroma',
        products: [
          row('Bubuk', 800000, 'g'),
          row('Cair', 800000, 'ml'),
          row('Kemasan hemat', 800, 'kg', distinction: 'Kemasan hemat'),
        ],
      );
      final rows = await db.read((sql) => sql.query('products'));
      await expectLater(
        inventory.createProductGroup(draftId: draftId, name: 'Deterjen'),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'message',
            'm581GroupAlreadySaved',
          ),
        ),
      );
      final browser = await inventory.browseProductGroups();
      expect(browser.items.single.skuCount, 3);
      final first = await inventory.browseProductGroups(
        groupId: id,
        pageSize: 2,
      );
      expect(first.items.map((entry) => entry.name), ['Bubuk', 'Cair']);
      final next = await inventory.browseProductGroups(
        groupId: id,
        after: first.nextCursor,
        pageSize: 2,
      );
      expect(next.items.single.name, 'Kemasan hemat');
      expect(next.items.single.variant, 'Lavender');
      expect(rows, hasLength(3));
      expect(rows.map((row) => row['product_group_id']).toSet(), {id.value});
      expect(
        rows.map((row) => row['product_group_variant_id']).toSet(),
        hasLength(1),
      );
      for (final row in rows) {
        await reconcile(EntityId(row['id'] as String));
      }
    },
  );

  test(
    'M581 generated options stay drafts and identify sizes canonically',
    () async {
      final options = groupCandidateMatrix(
        defaults: GroupedProductInput(
          ProductInput(
            name: 'Deterjen',
            sellingPrice: Rupiah(12000),
            sku: 'template',
            barcode: '000123',
          ),
          initialQuantity: 42,
          unitCost: CostAmount.fromRupiah(Rupiah(5000)),
        ),
        variants: [
          ...List.generate(8, (index) => 'Varian $index'),
          ' VARIAN 0 ',
        ],
        sizes: [
          for (var size = 1; size <= 5; size++)
            ProductAttributes(sizeMilli: size * 100000, unit: 'g'),
          ProductAttributes(sizeMilli: 100, unit: 'kg'),
        ],
        capacity: 50,
      );
      expect(options, hasLength(40));
      expect(
        options.every(
          (row) =>
              row.product.sku == null &&
              row.product.barcode == null &&
              row.initialQuantity == null &&
              row.unitCost == null,
        ),
        isTrue,
      );
      expect(await db.read((sql) => sql.query('products')), isEmpty);
      await unlock();
      await SettingsService(
        db,
        access,
      ).saveFeaturePolicy(const StoreFeaturePolicy(productGroups: true));
      await inventory.createProductGroup(
        draftId: const IdGenerator().next(),
        name: 'Deterjen',
        products: [options[0], options[23]],
      );
      expect(await db.read((sql) => sql.query('products')), hasLength(2));
    },
  );

  test(
    'Bulk SKU attributes keep unselected stock and reject stale previews',
    () async {
      await unlock();
      final settings = SettingsService(db, access);
      await settings.saveFeaturePolicy(
        const StoreFeaturePolicy(
          productGroups: true,
          packaging: true,
          wholesale: true,
          warranty: true,
        ),
      );
      final category = await inventory.saveMaster(
        MasterKind.category,
        'Fixture category',
      );
      final shelf = await inventory.saveMaster(
        MasterKind.shelf,
        'Fixture shelf',
      );
      final supplier = await inventory.saveMaster(
        MasterKind.supplier,
        'Fixture supplier',
      );
      final secondary = await inventory.saveMaster(
        MasterKind.supplier,
        'Fixture alternative',
      );
      final group = await inventory.createProductGroup(
        draftId: const IdGenerator().next(),
        name: 'Fixture group',
        products: [
          GroupedProductInput(
            ProductInput(
              name: 'Selected fixture',
              sellingPrice: Rupiah(12000),
              wholesalePrice: Rupiah(10000),
              supplierIds: [secondary],
              barcode: '000001',
            ),
            choice: const ProductGroupChoice(variant: 'Selected'),
            initialQuantity: 3,
            unitCost: CostAmount.fromRupiah(Rupiah(1000)),
          ),
          GroupedProductInput(
            ProductInput(name: 'Other fixture', sellingPrice: Rupiah(12000)),
            choice: const ProductGroupChoice(variant: 'Other'),
          ),
        ],
      );
      final selected = (await inventory.lookupCode('000001'))!;
      final other = (await inventory.browseProductGroups(
        groupId: group,
      )).items.singleWhere((item) => item.id != selected.id);
      Future<GroupPricePreview> preview(GroupSkuEdit edit) =>
          inventory.previewGroupPrices(group, {selected.id}, attribute: edit);
      final stale = await preview(
        GroupSkuEdit.master(GroupSkuField.category, category),
      );
      expect(stale.lines.single.attribute?.newValue, 'Fixture category');
      expect((await inventory.detail(selected.id)).row['category_id'], isNull);
      await inventory.applyGroupPrices(
        await preview(GroupSkuEdit.master(GroupSkuField.shelf, shelf)),
      );
      await expectLater(
        inventory.applyGroupPrices(stale),
        throwsA(isA<AppError>()),
      );
      for (final edit in [
        GroupSkuEdit.master(GroupSkuField.category, category),
        GroupSkuEdit.master(GroupSkuField.supplier, supplier),
        const GroupSkuEdit.packaging('Box', 6),
        const GroupSkuEdit.warranty(12),
      ]) {
        await inventory.applyGroupPrices(await preview(edit));
      }
      final changed = await inventory.detail(selected.id);
      expect(changed.row['category_id'], category.value);
      expect(changed.row['master_supplier_id'], supplier.value);
      expect(changed.row['shelf_id'], shelf.value);
      expect(changed.row['pack_label'], 'Box');
      expect(changed.row['pack_size'], 6);
      expect(changed.row['warranty_months'], 12);
      expect(changed.row['stock_quantity'], selected.row['stock_quantity']);
      expect(changed.valueMicros, selected.valueMicros);
      final links = await db.read(
        (sql) => sql.query(
          'product_suppliers',
          columns: ['supplier_id'],
          where: 'product_id=?',
          whereArgs: [selected.id.value],
        ),
      );
      expect(
        links.map((row) => row['supplier_id']),
        unorderedEquals([supplier.value, secondary.value]),
      );
      final cleared = await inventory.previewGroupPrices(
        group,
        {selected.id},
        attribute: const GroupSkuEdit.packaging(null, null),
        clearWholesale: true,
      );
      await inventory.applyGroupPrices(cleared);
      final result = await inventory.detail(selected.id);
      expect(result.row['wholesale_price_minor'], isNull);
      expect(result.row['pack_size'], isNull);
      expect(result.row['barcode'], '000001');
      final untouched = await inventory.detail(other.id);
      expect(untouched.row['category_id'], isNull);
      expect(untouched.row['warranty_months'], isNull);
    },
  );

  test(
    'M581 bulk price approval is atomic and checkout snapshots the SKU caption',
    () async {
      await unlock();
      await SettingsService(
        db,
        access,
      ).saveFeaturePolicy(const StoreFeaturePolicy(productGroups: true));
      final category = await inventory.saveMaster(
        MasterKind.category,
        'Fixture cleaning products',
      );
      final candidate = await inventory.create(
        input(name: 'Deterjen Melati', barcode: '000444'),
      );
      final group = await inventory.createProductGroup(
        draftId: const IdGenerator().next(),
        name: 'Deterjen',
        products: [
          GroupedProductInput(
            ProductInput(
              name: 'Lavender 0.8 kg',
              barcode: '000333',
              sellingPrice: Rupiah(12000),
              categoryId: category,
              attributes: ProductAttributes(sizeMilli: 800000, unit: 'g'),
            ),
            choice: const ProductGroupChoice(variant: 'Lavender'),
            initialQuantity: 2,
            unitCost: CostAmount.fromRupiah(Rupiah(5000)),
          ),
        ],
      );
      final suggestions = await inventory.suggestGroupMembers(group);
      expect(suggestions.map((item) => item.id), contains(candidate));
      expect(
        (await inventory.detail(candidate)).row['product_group_id'],
        isNull,
      );
      final warehouse = await inventory.lookupCode('000333');
      expect(warehouse!.displayName, 'Deterjen · Lavender 0.8 kg');
      final app = AppServices(db, clock: clock);
      final exact = await app.search.scan('000333');
      expect(exact.id, warehouse.id);
      expect(exact.displayName, warehouse.displayName);
      final draft = await app.cart.open();
      final basket = await app.cart.add(draft.id, warehouse.id);
      final receipt = await app.checkout.submit(
        basket.id,
        basket.revision,
        const CheckoutInput(),
      );
      expect(
        receipt.items.single['product_name_snapshot'],
        warehouse.displayName,
      );
      await inventory.assignProductGroup(
        candidate,
        expectedProductRevision: (await inventory.detail(candidate)).revision,
        expectedGroupRevision: 1,
        groupId: group,
        choice: const ProductGroupChoice(variant: 'Melati'),
      );
      final preview = await inventory.previewGroupPrices(group, {
        warehouse.id,
        candidate,
      }, retail: Rupiah(15000));
      final rejected = preview.lines.last.product;
      await db.transaction((dbTxn) async {
        await dbTxn.execute('''
          CREATE TRIGGER fixture_bulk_price_failure
          BEFORE UPDATE OF selling_price_rupiah ON products
          WHEN NEW.id='${rejected.value}'
          BEGIN SELECT RAISE(ABORT, 'fixture second write failure'); END
        ''');
      });
      try {
        await expectLater(
          inventory.applyGroupPrices(preview),
          throwsA(isA<DatabaseException>()),
        );
        for (final line in preview.lines) {
          final product = await inventory.detail(line.product);
          expect(product.priceMinor, line.oldRetail.amountMinor);
          expect(product.revision, line.revision);
          expect(
            (await inventory.history(
              line.product,
              ChangeKind.price,
              null,
            )).items.where((entry) => entry.row['after_price_minor'] == 15000),
            isEmpty,
          );
        }
      } finally {
        await db.transaction(
          (dbTxn) => dbTxn.execute('DROP TRIGGER fixture_bulk_price_failure'),
        );
      }
      await inventory.editProductGroup(
        group,
        expectedRevision: 1,
        name: 'Deterjen Harian',
        archived: false,
      );
      await expectLater(
        inventory.applyGroupPrices(preview),
        throwsA(isA<AppError>()),
      );
      expect((await inventory.detail(warehouse.id)).priceMinor, 12000);
      expect((await inventory.detail(candidate)).priceMinor, 12000);
      final fresh = await inventory.previewGroupPrices(group, {
        warehouse.id,
      }, retail: Rupiah(15000));
      await inventory.applyGroupPrices(fresh);
      final updated = await inventory.detail(warehouse.id);
      expect(updated.priceMinor, 15000);
      expect(updated.quantity, 1);
      expect(updated.valueMicros, CostAmount.fromRupiah(Rupiah(5000)).micros);
      expect((await inventory.detail(candidate)).priceMinor, 12000);
      expect(
        (await app.checkout.receipt(
          receipt.id,
        )).items.single['product_name_snapshot'],
        'Deterjen · Lavender 0.8 kg',
      );
      await inventory.editProductGroup(
        group,
        expectedRevision: 2,
        name: 'Deterjen Harian',
        archived: true,
      );
      expect(
        (await inventory.browseProductGroups(
          archivedOnly: true,
        )).items.single.id,
        group,
      );
      expect(
        (await inventory.browseProductGroups()).items.map((entry) => entry.id),
        containsAll(<EntityId>[warehouse.id, candidate]),
      );
      expect((await app.search.scan('000333')).saleable, 1);
      expect(
        (await inventory.browseProductGroups(groupId: group)).items,
        hasLength(2),
      );
      await inventory.editProductGroup(
        group,
        expectedRevision: 3,
        name: 'Deterjen Harian',
        archived: false,
      );
      expect(
        (await inventory.browseProductGroups(archivedOnly: true)).items,
        isEmpty,
      );
      expect((await inventory.browseProductGroups()).items.single.skuCount, 2);

      const renamed = 'Deterjen Harian · Lavender 0.8 kg';
      var incoming = await inventory.createReceiptDraft();
      incoming = await inventory.scanReceiptDraft(
        incoming.id,
        incoming.revision,
        '000333',
      );
      expect(incoming.lines.single.productId, warehouse.id);
      expect(incoming.lines.single.name, renamed);
      incoming = await inventory.updateReceiptDraftLine(
        incoming.id,
        incoming.revision,
        incoming.lines.single.id,
        input: StockInput(1),
        cost: CostAmount.fromRupiah(Rupiah(7000)),
      );
      final receivingId = await inventory.confirmReceiptDraft(
        incoming.id,
        incoming.revision,
      );
      final posted = await inventory.receiptDraft(incoming.id);
      expect(posted.receiptId, receivingId);
      expect(posted.lines.single.name, renamed);

      var stocktake = await inventory.createStocktake();
      stocktake = await inventory.includeStocktakeProduct(
        stocktake.id,
        stocktake.revision,
        warehouse.id,
      );
      expect(stocktake.lines.single.name, renamed);
      expect(stocktake.lines.single.baselineQuantity, 2);
      final observations = await inventory.stocktakeObservations(
        stocktake.lines.single.id,
      );
      for (final observation in observations.items) {
        stocktake = await inventory.setStocktakeCount(
          stocktake.id,
          stocktake.revision,
          observation.id,
          StockInput(observation.baselineQuantity),
        );
      }
      final counted = await inventory.confirmStocktake(
        stocktake.id,
        stocktake.revision,
        reason: 'Verify group label and independent stock',
      );
      expect(counted.lines.single.finalQuantity, 2);
      expect(counted.lines.single.valueDelta, 0);

      await app.management.unlock('0001');
      await app.promotions.save(
        product: warehouse.id,
        name: 'Fixture grouped offer',
        minimum: 2,
        basisPoints: 1000,
        active: true,
      );
      final promotion = (await app.promotions.page()).items.single;
      expect(promotion['product_id'], warehouse.id.value);
      expect(promotion['product_name'], renamed);
      final potential = await app.operationalReports.load(
        const OperationalScope(search: '000333'),
      );
      expect(potential.rows.single.details['name'], renamed);
      final standalone = await inventory.create(input(name: 'Alat ukur'));
      final alphabetical = WarehouseFilter(
        sort: WarehouseSort.name,
        descending: false,
      );
      final firstGroupPage = await inventory.browseProductGroups(
        filter: alphabetical,
        pageSize: 1,
      );
      expect(firstGroupPage.items.single.id, standalone);
      final secondGroupPage = await inventory.browseProductGroups(
        filter: alphabetical,
        pageSize: 1,
        after: firstGroupPage.nextCursor,
      );
      expect(secondGroupPage.items.single.id, group);
      expect(secondGroupPage.items.single.skuCount, 2);
      expect(secondGroupPage.nextCursor, isNull);
      final filtered = WarehouseFilter(categoryId: category);
      await expectLater(
        inventory.browseProductGroups(
          filter: filtered,
          after: firstGroupPage.nextCursor,
        ),
        throwsA(isA<AppError>()),
      );
      expect(
        (await inventory.browseProductGroups(
          filter: filtered,
        )).items.single.skuCount,
        1,
      );
      expect(
        (await inventory.browseProductGroups(
          groupId: group,
          filter: filtered,
        )).items.single.id,
        warehouse.id,
      );
      final archivedProducts = WarehouseFilter(isDeleted: true);
      expect(
        (await inventory.browseProductGroups(filter: archivedProducts)).items,
        isEmpty,
      );
      final returnSource = await app.saleReturns.lookup(receipt.number);
      expect(returnSource.items.single.name, warehouse.displayName);
      final returnQuote = await app.saleReturns.preview(receipt.id, [
        SaleReturnSelection(
          returnSource.items.single.id,
          1,
          SaleReturnCondition.good,
        ),
      ]);
      await app.saleReturns.post(
        returnQuote,
        operationKey: 'm581-return-after-rename',
        reason: 'Verify return keeps the original SKU and value',
      );
      final afterReturn = await inventory.detail(warehouse.id);
      expect(afterReturn.quantity, 3);
      expect(
        afterReturn.valueMicros,
        CostAmount.fromRupiah(Rupiah(17000)).micros,
      );
      final printable = await db.read((db) async {
        final snapshots = await db.query(
          'print_receipts',
          where: 'sale_transaction_id=?',
          whereArgs: [receipt.id.value],
        );
        return jsonDecode(snapshots.single['snapshot_json'] as String);
      });
      expect(printable['items'].single['name'], warehouse.displayName);
    },
  );

  test(
    'M581 v57 upgrade preserves existing facts and supports attach/detach',
    () async {
      final legacyPath = await newPath();
      final legacy = DatabaseCoordinator(
        factory: factory,
        databasePath: legacyPath,
        schemaVersion: 57,
      );
      addTearDown(() async {
        await legacy.close();
        await factory.deleteDatabase(legacyPath);
      });
      final legacyApp = AppServices(legacy, clock: clock);
      final legacyAccess = legacyApp.management;
      await legacy.transaction(
        (sql) => sql.insert('management_credentials', verifier),
      );
      await legacyAccess.unlock('0001');
      final supplier = await legacyApp.inventory.saveMaster(
        MasterKind.supplier,
        'Synthetic historic supplier',
      );
      final id = await legacyApp.inventory.create(
        ProductInput(
          name: 'Synthetic historic SKU',
          sku: 'LEGACY-01',
          barcode: '0000075001',
          sellingPrice: Rupiah(12000),
          expiryEnabled: true,
          masterSupplierId: supplier,
          aliases: const ['old label'],
        ),
      );
      await legacyApp.inventory.receive(
        id,
        6,
        CostAmount.fromRupiah(Rupiah(5000)),
        operationKey: 'm58-legacy-receive',
        supplierId: supplier,
        expiry: CalendarDate('2027-10-01'),
      );
      final member = await legacyApp.members.create(
        const MemberInput(
          name: 'Synthetic historic member',
          phone: '081234567890',
        ),
      );
      var draft = await legacyApp.cart.open();
      draft = await legacyApp.cart.add(draft.id, id);
      draft = await legacyApp.cart.add(draft.id, id);
      final sale = await legacyApp.checkout.submit(
        draft.id,
        draft.revision,
        CheckoutInput(
          mode: PaymentMode.partial,
          paid: Rupiah(3000),
          customer: CustomerChoice(id: member.id),
        ),
      );
      final source = await legacyApp.saleReturns.lookup(sale.number);
      final quote = await legacyApp.saleReturns.preview(sale.id, [
        SaleReturnSelection(
          source.items.single.id,
          1,
          SaleReturnCondition.good,
        ),
      ]);
      await legacyApp.saleReturns.post(
        quote,
        operationKey: 'm58-legacy-return',
        reason: 'Synthetic historical return',
      );
      final active = await legacyApp.cart.next(draft.id);
      final retainedDraft = await legacyApp.cart.add(active.id, id);
      final facts = [
        'products',
        'stock_batches',
        'stock_history',
        'stock_receipts',
        'stock_receipt_items',
        'product_aliases',
        'product_suppliers',
        'suppliers',
        'customers',
        'sale_transactions',
        'sale_transaction_items',
        'sale_batch_allocations',
        'print_receipts',
        'payments',
        'payment_allocations',
        'sale_returns',
        'sale_return_items',
        'sale_return_batch_allocations',
        'cart_drafts',
        'cart_draft_items',
        'cashier_state',
      ];
      final before = await legacy.read(
        (sql) async => {
          for (final table in facts)
            table: await sql.query(table, orderBy: 'rowid'),
        },
      );
      expect(before['payments'], hasLength(1));
      expect(before['sale_returns'], hasLength(1));
      expect(before['sale_return_batch_allocations'], hasLength(1));
      expect(before['cart_draft_items'], isNotEmpty);
      expect(before['product_suppliers'], isNotEmpty);
      await legacy.close();
      final migrated = DatabaseCoordinator(
        factory: factory,
        databasePath: legacyPath,
      );
      addTearDown(() async {
        await migrated.close();
      });
      final after = await migrated.read(
        (sql) async => {
          for (final table in facts)
            table: await sql.query(table, orderBy: 'rowid'),
        },
      );
      final oldSku = before['products']!.single;
      final newSku = after['products']!.single;
      expect(newSku['product_group_id'], isNull);
      expect({for (final field in oldSku.keys) field: newSku[field]}, oldSku);
      for (final table in facts.skip(1)) {
        final oldRows = before[table]!;
        final newRows = after[table]!;
        expect(newRows, hasLength(oldRows.length), reason: table);
        for (var i = 0; i < oldRows.length; i++) {
          expect(
            {for (final field in oldRows[i].keys) field: newRows[i][field]},
            oldRows[i],
            reason: table,
          );
        }
      }
      final migratedApp = AppServices(migrated, clock: clock);
      expect((await migratedApp.cart.open()).id, retainedDraft.id);
      expect((await migratedApp.checkout.receipt(sale.id)).outstanding, 9000);
      expect(await migratedApp.management.localOwnerMode, isFalse);
      final currentAccess = ManagementService(migrated, clock);
      final current = InventoryService(migrated, currentAccess);
      await currentAccess.unlock('0001');
      final settings = SettingsService(migrated, currentAccess);
      expect((await settings.featurePolicy()).productGroups, isFalse);
      expect(
        (await settings.storeProfile()).status,
        StoreProfileStatus.migrated,
      );

      await settings.saveFeaturePolicy(
        const StoreFeaturePolicy(productGroups: true),
      );
      final group = await current.createProductGroup(
        draftId: const IdGenerator().next(),
        name: 'Barang lama',
      );
      await current.assignProductGroup(
        id,
        groupId: group,
        expectedGroupRevision: 1,
        expectedProductRevision: oldSku['revision'] as int,
        choice: const ProductGroupChoice(variant: 'Biasa'),
      );
      final attached = await migrated.read(
        (sql) async => (await sql.query('products')).single,
      );
      expect(attached['product_group_id'], group.value);
      expect(attached['product_group_variant_id'], isNotNull);
      await current.assignProductGroup(
        id,
        expectedProductRevision: attached['revision'] as int,
      );
      await migrated.read((sql) async {
        final detached = (await sql.query('products')).single;
        expect(detached['id'], id.value);
        expect(detached['sku'], oldSku['sku']);
        expect(detached['product_group_id'], isNull);
        expect(detached['product_group_variant_id'], isNull);
        expect(detached['stock_quantity'], oldSku['stock_quantity']);
        expect(
          detached['inventory_value_micros'],
          oldSku['inventory_value_micros'],
        );
        expect(await sql.rawQuery('PRAGMA quick_check'), [
          {'quick_check': 'ok'},
        ]);
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
    },
  );

  for (final (target, occupiedTable) in [
    (58, 'product_groups'),
    (60, 'product_group_aliases'),
  ]) {
    test(
      'M581 migration failure in V$target rolls back and permits retry',
      () async {
        final path = await newPath();
        DatabaseCoordinator open(int version) => DatabaseCoordinator(
          factory: factory,
          databasePath: path,
          schemaVersion: version,
        );
        var database = open(57);
        try {
          await database.transaction((sql) async {
            await sql.insert('products', productRow(801, 'Synthetic V57 SKU'));
            // Fail after the upgrade begins, either in the V58 group DDL or
            // after V59 has already prepared the profile and member policy.
            await sql.execute(
              'CREATE TABLE $occupiedTable(fixture_conflict INTEGER)',
            );
          });
          final before = await database.read((sql) => sql.query('products'));
          await database.close();

          database = open(Schema.version);
          await expectLater(
            database.read((sql) => sql.getVersion()),
            throwsA(anything),
          );
          await database.close();

          database = open(57);
          await database.read((sql) async {
            expect(await sql.getVersion(), 57);
            final columns = await sql.rawQuery(
              'PRAGMA table_info(store_feature_policy)',
            );
            final fields = columns.map((row) => row['name']);
            expect(fields, isNot(contains('product_groups_enabled')));
            expect(fields, isNot(contains('management_mode')));
            expect(fields, isNot(contains('member_identity_mode')));
            expect(await sql.query('products'), before);
            expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          });
          await database.transaction(
            (sql) => sql.execute('DROP TABLE $occupiedTable'),
          );
          await database.close();

          database = open(Schema.version);
          await database.read((sql) async {
            expect(await sql.getVersion(), Schema.version);
            final row = (await sql.query('products')).single;
            expect(row['product_group_id'], isNull);
            expect({
              for (final field in before.single.keys) field: row[field],
            }, before.single);
            expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          });
        } finally {
          await database.close();
          await factory.deleteDatabase(path);
        }
      },
    );
  }

  test(
    'authorization is service-enforced, idle expiry and lock revoke queued writes',
    () async {
      await expectLater(inventory.create(input()), throwsA(isA<AppError>()));
      await unlock();
      await inventory.create(input());
      now = now.add(const Duration(minutes: 5));
      await expectLater(inventory.create(input()), throwsA(isA<AppError>()));
      await unlock();
      final blocked = db.exclusive((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      final pending = inventory.create(input());
      access.lock();
      await blocked;
      await expectLater(pending, throwsA(isA<AppError>()));
      expect(await db.read((sql) => sql.query('products')), hasLength(1));
    },
  );
  test(
    'session idle deadline uses monotonic time despite wall-clock changes',
    () async {
      var elapsed = 0;
      final monotonicClock = StoreClock(
        now: () => now,
        elapsedMilliseconds: () => elapsed,
      );
      final manager = ManagementService(db, monotonicClock);
      await manager.unlock('0001');
      now = now.add(const Duration(days: 400));
      expect(manager.isUnlocked, true);
      elapsed = 299999;
      expect(manager.isUnlocked, true);
      elapsed = 300000;
      expect(manager.isUnlocked, false);
    },
  );
  test(
    'leading-zero PIN and persisted progressive lockout survive reopen/clock rollback',
    () async {
      for (var i = 0; i < 3; i++) {
        await expectLater(access.unlock('9999'), throwsA(isA<AppError>()));
      }
      await expectLater(unlock(), throwsA(isA<AppError>()));
      await db.close();
      db = DatabaseCoordinator(factory: factory, databasePath: databasePath);
      access = ManagementService(db, clock);
      now = now.subtract(const Duration(days: 1));
      await expectLater(access.unlock('0001'), throwsA(isA<AppError>()));
      now = DateTime.utc(2026, 10, 12, 17, 0, 6);
      await access.unlock('0001');
      expect(access.isUnlocked, true);
      await db.read((sql) async {
        final row = (await sql.query('management_credentials')).single;
        expect(row['failed_attempts'], 0);
        expect(row.values, isNot(contains('0001')));
      });
    },
  );
  test(
    'credential creation has no default PIN, salt random, confirmation and rotation/recovery',
    () async {
      await db.transaction((dbTxn) => dbTxn.delete('management_credentials'));
      await expectLater(
        access.configure('Toko', '0001', '0002'),
        throwsA(isA<AppError>()),
      );
      expect(await access.isConfigured, false);
      final code = await access.configure('Toko', '0001', '0001');
      expect(code.length, 32);
      expect(await access.isConfigured, true);
      await expectLater(
        access.configure('Toko', '0001', '0001'),
        throwsA(isA<AppError>()),
      );
      final row = await db.read(
        (sql) async => (await sql.query('management_credentials')).single,
      );
      expect(row['salt'], isNot(verifier['salt']));
      expect(row.values, isNot(contains(code)));
      final next = await access.changePin(
        code,
        '0002',
        '0002',
        useRecovery: true,
      );
      expect(next, isNot(code));
      await expectLater(access.unlock('0001'), throwsA(isA<AppError>()));
      await access.unlock('0002');
      await expectLater(
        access.changePin(code, '0003', '0003', useRecovery: true),
        throwsA(isA<AppError>()),
      );
      final rotated = await access.changePin('0002', '0003', '0003');
      expect(rotated, isNot(next));
      await access.unlock('0003');
    },
  );
  test(
    'master CRUD, nullable relations, generated unique SKU and archived barcode collision',
    () async {
      await unlock();
      final category = await inventory.saveMaster(
        MasterKind.category,
        'Minuman',
      );
      final supplier = await inventory.saveMaster(
        MasterKind.supplier,
        'Pemasok',
        contact: '081234567890',
      );
      final first = await inventory.create(
        input(barcode: '000009', category: category),
      );
      final second = await inventory.create(input());
      expect(
        (await inventory.detail(first)).sku,
        isNot((await inventory.detail(second)).sku),
      );
      await expectLater(
        inventory.archiveMaster(MasterKind.category, category),
        throwsA(isA<AppError>()),
      );
      final supplier2 = await inventory.saveMaster(
        MasterKind.supplier,
        'Pemasok kedua',
      );
      final supplied = await inventory.create(
        input(name: 'Barang bersupplier'),
      );
      await inventory.receive(
        supplied,
        1,
        CostAmount(1),
        operationKey: 'supplier-first',
        supplierId: supplier,
      );
      await inventory.receive(
        supplied,
        2,
        CostAmount(2),
        operationKey: 'supplier-second',
        supplierId: supplier2,
      );
      await inventory.archiveMaster(MasterKind.supplier, supplier);
      await expectLater(
        inventory.receive(
          supplied,
          1,
          CostAmount(1),
          operationKey: 'supplier-archived',
          supplierId: supplier,
        ),
        throwsA(isA<AppError>()),
      );
      await db.read((sql) async {
        final receipts = await sql.query(
          'stock_receipts',
          columns: ['supplier_id'],
        );
        expect(receipts.map((row) => row['supplier_id']).toSet(), {
          supplier.value,
          supplier2.value,
        });
      });
      await inventory.archive(first, (await inventory.detail(first)).revision);
      await expectLater(
        inventory.create(input(barcode: '000009')),
        throwsA(isA<AppError>()),
      );
      await inventory.archive(
        first,
        (await inventory.detail(first)).revision,
        restore: true,
      );
      expect((await inventory.detail(first)).barcode, '000009');
      final records = await inventory.masterPage(
        MasterKind.supplier,
        '',
        null,
        isDeleted: true,
      );
      expect(records.items.single.contact, '+6281234567890');
      await expectLater(
        inventory.create(input(), initialQuantity: 1),
        throwsA(isA<AppError>()),
      );
    },
  );
  test(
    'receipts are atomic/idempotent, supplier optional; weighted value/HPP example and no repricing cost',
    () async {
      await unlock();
      final id = await inventory.create(
        input(),
        initialQuantity: 10,
        unitCost: CostAmount.fromRupiah(Rupiah(8000)),
      );
      final cost = CostAmount.fromRupiah(Rupiah(10000));
      final receipt = await inventory.receive(
        id,
        10,
        cost,
        operationKey: 'receipt',
      );
      expect(
        await inventory.receive(id, 10, cost, operationKey: 'receipt'),
        receipt,
      );
      await expectLater(
        inventory.receive(id, 11, cost, operationKey: 'receipt'),
        throwsA(isA<AppError>()),
      );
      final product = await inventory.detail(id);
      expect(product.quantity, 20);
      expect(averageCost(product.quantity, product.valueMicros!), 9000000000);
      expect(
        removalCost(quantity: 20, valueMicros: product.valueMicros!, remove: 3),
        27000000000,
      );
      await inventory.edit(
        id,
        ProductInput(
          name: 'Nieuw',
          sellingPrice: Rupiah(15000),
          sku: product.sku,
        ),
        product.revision,
      );
      expect((await inventory.detail(id)).valueMicros, 180000000000);
      await reconcile(id);
      final old = await db.read((sql) => sql.query('stock_receipts'));
      expect(old.every((row) => row['supplier_id'] == null), true);
    },
  );
  test(
    'SQL failure rolls back receipt/item/batch/value/history/audit together',
    () async {
      await unlock();
      final id = await inventory.create(input());
      await db.read(
        (sql) => sql.execute(
          "CREATE TRIGGER fail_stock_history BEFORE INSERT ON stock_history BEGIN SELECT RAISE(ABORT,'test injected failure'); END",
        ),
      );
      await expectLater(
        inventory.receive(id, 2, CostAmount(100), operationKey: 'fault'),
        throwsA(isA<DatabaseException>()),
      );
      await db.read((sql) async {
        for (final table in [
          'stock_receipts',
          'stock_receipt_items',
          'stock_batches',
          'inventory_operations',
          'stock_history',
        ]) {
          expect(await sql.query(table), isEmpty);
        }
        expect((await sql.query('products')).single['stock_quantity'], 0);
        expect(
          await sql.query('audit_log', where: "action='stock_received'"),
          isEmpty,
        );
        await sql.execute('DROP TRIGGER fail_stock_history');
      });
      await inventory.receive(id, 2, CostAmount(100), operationKey: 'fault');
      await reconcile(id);
    },
  );
  test(
    'receipt reversal exact valuation, idempotent and rejects intervening stock dependencies',
    () async {
      await unlock();
      final id = await inventory.create(
        input(),
        initialQuantity: 3,
        unitCost: CostAmount(1),
      );
      final receipt = await inventory.receive(
        id,
        4,
        CostAmount(3),
        operationKey: 'r1',
      );
      var product = await inventory.detail(id);
      await inventory.edit(
        id,
        ProductInput(
          name: 'Updated',
          sellingPrice: Rupiah(13000),
          sku: product.sku,
        ),
        product.revision,
      );
      await inventory.reverseReceipt(
        receipt,
        operationKey: 'reverse',
        reason: 'Input salah',
      );
      await inventory.reverseReceipt(
        receipt,
        operationKey: 'reverse',
        reason: 'Input salah',
      );
      product = await inventory.detail(id);
      expect(product.quantity, 3);
      expect(product.valueMicros, 3);
      await reconcile(id);
      final receipt2 = await inventory.receive(
        id,
        2,
        CostAmount(7),
        operationKey: 'r2',
      );
      await inventory.receive(id, 1, CostAmount(8), operationKey: 'r3');
      await expectLater(
        inventory.reverseReceipt(
          receipt2,
          operationKey: 'wrong',
          reason: 'Salah',
        ),
        throwsA(isA<AppError>()),
      );
      await reconcile(id);
    },
  );
  test(
    'expiry calendar, undated, FEFO and expired stock remains physical until disposal',
    () async {
      // Enter the dated batches before they expire, then advance the clock.
      // M5.2 forbids entering an already expired new batch through the service.
      now = DateTime.utc(2026, 10, 10, 17);
      await unlock();
      final id = await inventory.create(input(expiry: true));
      await inventory.receive(
        id,
        2,
        CostAmount(100),
        operationKey: 'expired',
        expiry: CalendarDate('2026-10-13'),
      );
      await inventory.receive(
        id,
        3,
        CostAmount(100),
        operationKey: 'later',
        expiry: CalendarDate('2026-10-15'),
      );
      await inventory.receive(id, 4, CostAmount(100), operationKey: 'undated');
      now = DateTime.utc(2026, 10, 12, 17);
      await unlock();
      // UTC 17:00 Oct 12 is midnight Oct 13 in Jakarta.
      var product = await inventory.detail(id);
      expect(product.expired, 2);
      expect(product.saleable, 7);
      expect(product.quantity, 9);
      expect(product.undated, 4);
      expect(product.nearExpiry, 3);
      final batches = (await inventory.batches(id)).items;
      final allocations = allocateFefo(
        batches,
        4,
        clock.today('Asia/Jakarta'),
        expiryEnabled: true,
      );
      expect(
        batches
            .firstWhere((batch) => batch.id == allocations.first.batchId)
            .expiry
            ?.iso,
        '2026-10-15',
      );
      expect(allocations.first.quantity, 3);
      await expectLater(
        Future.sync(
          () => allocateFefo(
            batches,
            8,
            clock.today('Asia/Jakarta'),
            expiryEnabled: true,
          ),
        ),
        throwsA(isA<AppError>()),
      );
      final expired = batches.firstWhere(
        (batch) => batch.expiry?.iso == '2026-10-13',
      );
      await inventory.waste(
        expired.id,
        2,
        operationKey: 'waste',
        reason: 'Kedaluwarsa',
      );
      product = await inventory.detail(id);
      expect(product.expired, 0);
      expect(product.quantity, 7);
      await reconcile(id);
    },
  );
  test(
    'physical count and waste allocate rounding residue; zero quantity has zero value',
    () async {
      await unlock();
      final id = await inventory.create(
        input(),
        initialQuantity: 3,
        unitCost: CostAmount(1),
      );
      await inventory.receive(id, 1, CostAmount(2), operationKey: 'more');
      await inventory.adjust(
        id,
        2,
        operationKey: 'count1',
        reason: 'Hitung fisik',
      );
      expect((await inventory.detail(id)).valueMicros, 2);
      await reconcile(id);
      await inventory.adjust(
        id,
        0,
        operationKey: 'count0',
        reason: 'Semua keluar',
      );
      expect((await inventory.detail(id)).valueMicros, 0);
      await reconcile(id);
      await expectLater(
        inventory.adjust(id, 2, operationKey: 'gain', reason: 'Ditemukan'),
        throwsA(isA<AppError>()),
      );
      await inventory.adjust(
        id,
        2,
        operationKey: 'gain',
        reason: 'Ditemukan',
        unitCost: CostAmount(3),
      );
      final batch = (await inventory.batches(id)).items.single;
      await inventory.waste(
        batch.id,
        2,
        operationKey: 'clear',
        reason: 'Rusak',
      );
      await reconcile(id);
      expect((await inventory.detail(id)).valueMicros, 0);
    },
  );
  test(
    'price/archive undo does not overwrite later changes and logs reversal price',
    () async {
      await unlock();
      final id = await inventory.create(input());
      var product = await inventory.detail(id);
      final undo = await inventory.edit(
        id,
        ProductInput(
          name: product.name,
          sku: product.sku,
          sellingPrice: Rupiah(15000),
        ),
        product.revision,
      );
      await inventory.undo(undo!);
      expect((await inventory.detail(id)).price, 12000);
      product = await inventory.detail(id);
      final blocked = await inventory.edit(
        id,
        ProductInput(
          name: product.name,
          sku: product.sku,
          sellingPrice: Rupiah(16000),
        ),
        product.revision,
      );
      product = await inventory.detail(id);
      await inventory.edit(
        id,
        ProductInput(
          name: 'Later',
          sku: product.sku,
          sellingPrice: Rupiah(17000),
        ),
        product.revision,
      );
      await expectLater(inventory.undo(blocked!), throwsA(isA<AppError>()));
      expect((await inventory.detail(id)).price, 17000);
      product = await inventory.detail(id);
      final token = await inventory.archive(id, product.revision);
      await inventory.undo(token);
      expect((await inventory.detail(id)).isDeleted, false);
      product = await inventory.detail(id);
      final late = await inventory.archive(id, product.revision);
      now = now.add(const Duration(seconds: 6));
      await expectLater(inventory.undo(late), throwsA(isA<AppError>()));
      expect(await db.read((sql) => sql.query('price_history')), hasLength(4));
    },
  );
  test(
    'settings validated store zone/text, unchanged opt-in and protected saves',
    () async {
      final settings = SettingsService(db, access);
      await expectLater(settings.load(), throwsA(isA<AppError>()));
      await unlock();
      await settings.save(
        name: 'Toko',
        zone: 'Asia/Makassar',
        contact: '001234',
      );
      final values = await settings.load();
      expect(values['time_zone'], 'Asia/Makassar');
      expect(values['contact_number'], '001234');
      expect(values['backup_enabled'], 0);
      await expectLater(
        settings.save(name: 'Toko', zone: 'Fake/Zone'),
        throwsA(isA<AppError>()),
      );
      access.lock();
      await expectLater(
        settings.save(name: 'X', zone: 'Asia/Jakarta'),
        throwsA(isA<AppError>()),
      );
    },
  );
  test(
    'master, batch and ledger pagination handles same sort keys and literal prefixes',
    () async {
      await unlock();
      for (var i = 0; i < 5; i++) {
        await inventory.saveMaster(MasterKind.category, 'Air');
      }
      await inventory.saveMaster(MasterKind.category, 'Air% literal');
      final first = await inventory.masterPage(
        MasterKind.category,
        'air',
        null,
        pageSize: 2,
      );
      var cursor = first.nextCursor;
      final ids = first.items.map((item) => item.id).toList();
      while (cursor != null) {
        final page = await inventory.masterPage(
          MasterKind.category,
          'air',
          cursor,
          pageSize: 2,
        );
        ids.addAll(page.items.map((item) => item.id));
        cursor = page.nextCursor;
      }
      expect(ids.toSet(), hasLength(6));
      expect(
        (await inventory.masterPage(MasterKind.category, 'air%', null)).items,
        hasLength(1),
      );
      await expectLater(
        inventory.masterPage(MasterKind.category, 'other', first.nextCursor),
        throwsA(isA<AppError>()),
      );
      final id = await inventory.create(input());
      for (var i = 0; i < 54; i++) {
        await inventory.receive(id, 1, CostAmount(1), operationKey: 'page-$i');
      }
      final batches = await inventory.batches(id);
      expect(batches.items, hasLength(50));
      expect(batches.hasMore, true);
      final rest = await inventory.batches(id, after: batches.nextCursor);
      expect(rest.items, hasLength(4));
      expect(rest.hasMore, false);
      expect({
        ...batches.items.map((batch) => batch.id),
        ...rest.items.map((batch) => batch.id),
      }, hasLength(54));
      final changes = await inventory.history(id, ChangeKind.stock, null);
      expect(changes.items, hasLength(50));
      expect(
        (await inventory.history(
          id,
          ChangeKind.stock,
          changes.nextCursor,
        )).items,
        hasLength(4),
      );
      await expectLater(
        inventory.history(id, ChangeKind.price, changes.nextCursor),
        throwsA(isA<AppError>()),
      );
      await reconcile(id);
    },
  );

  test(
    'v2 to v3 preserves sale snapshots/relations and adds defaults non-destructively',
    () async {
      await db.close();
      await factory.deleteDatabase(databasePath);
      final old = DatabaseCoordinator(
        factory: factory,
        databasePath: databasePath,
        schemaVersion: 2,
      );
      await old.transaction((dbTxn) async {
        await dbTxn.insert('products', productRow(1, 'Old', barcode: '00001'));
        await seedSale(dbTxn, 10, 100);
      });
      await old.close();
      db = DatabaseCoordinator(factory: factory, databasePath: databasePath);
      await db.read((sql) async {
        expect(await sql.getVersion(), Schema.version);
        expect((await sql.query('products')).single['stock_revision'], 0);
        expect((await sql.query('products')).single['barcode'], '00001');
        expect(await sql.query('sale_transactions'), hasLength(1));
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
    },
  );
}
