import 'dart:io';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/application/warehouse_deep_search.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/app_version.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/backup/domain/backup_manifest.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/inventory/application/warehouse_query.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/reports/domain/operational_report.dart';
import 'database_contract_suite.dart' show fixtureId, productRow;

void m53WarehouseSuite(DatabaseFactory factory) {
  late Directory root;
  var serial = 0;
  late Map<String, Object?> credential;
  late DatabaseCoordinator db;
  late AppServices app;
  late DateTime now;
  String nextPath() =>
      '${root.path}/m5_regression_${DateTime.now().microsecondsSinceEpoch}_${serial++}.db';
  setUpAll(() async {
    root = await Directory.systemTemp.createTemp('kasir_m53_warehouse_');
    final seed = DatabaseCoordinator(
      factory: factory,
      databasePath: nextPath(),
    );
    try {
      await AppServices(
        seed,
      ).management.configure('PUBLIC WAREHOUSE', '0001', '0001');
      credential = Map.of(
        (await seed.read((sql) => sql.query('management_credentials'))).single,
      );
    } finally {
      await seed.close();
      await factory.deleteDatabase(seed.databasePath);
    }
  });
  setUp(() async {
    now = DateTime.utc(2026, 10, 28, 10);
    db = DatabaseCoordinator(factory: factory, databasePath: nextPath());
    app = AppServices(db, clock: StoreClock(now: () => now));
    await db.transaction(
      (sql) => sql.insert('management_credentials', credential),
    );
    await app.management.unlock('0001');
  });
  tearDown(() async {
    await db.close();
    await factory.deleteDatabase(db.databasePath);
  });
  tearDownAll(() async => root.delete());
  test(
    'M584 management writes in paired V94 and V95 fixtures',
    () async {
      // Same service and filesystem. Alternate the first schema on every pair
      // to avoid assigning the first operation systematically to V94.
      final prior = DatabaseCoordinator(
        factory: factory,
        databasePath: nextPath(),
        schemaVersion: 94,
      );
      try {
        final legacy = AppServices(prior, clock: StoreClock(now: () => now));
        await prior.transaction(
          (sql) => sql.insert('management_credentials', credential),
        );
        await legacy.management.unlock('0001');
        for (var i = -1; i < 30; i++) {
          for (final target in i.isEven ? [legacy, app] : [app, legacy]) {
            final inv = target.inventory;
            ProductInput input(int price) => ProductInput(
              name: 'Gula $i',
              sku: 'GULA${i + 2}',
              sellingPrice: Rupiah(price),
            );
            final timer = Stopwatch()..start();
            final id = await inv.create(input(4000));
            final create = timer.elapsedMicroseconds;
            final detail = await inv.detail(id);
            now = now.add(const Duration(milliseconds: 10));
            timer.reset();
            await inv.edit(id, input(4100), detail.revision);
            final edit = timer.elapsedMicroseconds;
            final changed = await inv.detail(id);
            if (target == app) {
              expect(
                changed.row['last_warehouse_managed_at'],
                now.millisecondsSinceEpoch,
              );
            }
            now = now.add(const Duration(milliseconds: 10));
            timer.reset();
            await inv.edit(id, input(4100), changed.revision);
            final noop = timer.elapsedMicroseconds;
            expect(
              (await inv.detail(id)).row['last_warehouse_managed_at'],
              changed.row['last_warehouse_managed_at'],
            );
            timer.reset();
            await inv.receive(
              id,
              1,
              CostAmount.fromRupiah(Rupiah(1000)),
              operationKey: 'paired-${i + 2}',
            );
            final receipt = timer.elapsedMicroseconds;
            if (target == app) {
              expect(
                (await inv.detail(id)).row['last_warehouse_managed_at'],
                now.millisecondsSinceEpoch,
              );
            }
            if (i >= 0) {
              // ignore: avoid_print
              print(
                'M584_WRITES ${target.database.schemaVersion} $i $create $edit $noop $receipt',
              );
            }
          }
        }
      } finally {
        await prior.close();
        await factory.deleteDatabase(prior.databasePath);
      }
    },
    skip: !const bool.fromEnvironment('M584_WRITE_PROBE'),
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'M584 last managed writes are transactional, deliberate and retry safe',
    () async {
      final inv = app.inventory;
      ProductInput input([List<String> aliases = const []]) => ProductInput(
        name: 'Sabun',
        sku: 'SOAP95',
        sellingPrice: Rupiah(3500),
        aliases: aliases,
      );
      final id = await inv.create(input());
      Future<Object?> stamp() async =>
          (await inv.detail(id)).row['last_warehouse_managed_at'];
      final created = await stamp();
      expect(created, now.millisecondsSinceEpoch);
      void tick() => now = now.add(const Duration(seconds: 2));
      tick();
      await inv.edit(id, input(), (await inv.detail(id)).revision);
      expect(await stamp(), created);
      await inv.edit(
        id,
        input(['Sabun mandi']),
        (await inv.detail(id)).revision,
      );
      final alias = await stamp();
      expect(alias, now.millisecondsSinceEpoch);
      tick();
      await inv.edit(
        id,
        input(['Sabun mandi', 'sabun mandi']),
        (await inv.detail(id)).revision,
      );
      expect(await stamp(), alias);
      await expectLater(
        inv.edit(
          id,
          input(),
          (await inv.detail(id)).revision,
          commitPhoto: (_, _) async => throw StateError('synthetic rollback'),
        ),
        throwsStateError,
      );
      expect(await stamp(), alias);
      final archived = await inv.archive(id, (await inv.detail(id)).revision);
      tick();
      await inv.undo(archived);
      expect(await stamp(), now.millisecondsSinceEpoch);
      tick();
      Future<EntityId> post() => inv.receive(
        id,
        3,
        CostAmount.fromRupiah(Rupiah(1000)),
        operationKey: 'managed-receive',
      );
      final receipt = await post();
      final received = await stamp();
      expect(received, now.millisecondsSinceEpoch);
      tick();
      expect(await post(), receipt);
      expect(await stamp(), received);
      await inv.adjust(
        id,
        2,
        operationKey: 'managed-correction',
        reason: 'Public count',
      );
      expect(await stamp(), now.millisecondsSinceEpoch);
    },
  );

  test(
    'M584 full candidate order, unknown dates, directions and Deep keyset',
    () async {
      final inv = app.inventory;
      await db.transaction((sql) async {
        for (var i = 1; i <= 35; i++) {
          await sql.insert('products', {
            ...productRow(i, 'Sabun ${i.toString().padLeft(2, '0')}'),
            'last_warehouse_managed_at': i <= 3 ? null : i ~/ 2,
            'updated_at': 1000 - i,
          });
        }
        await sql.insert('products', {
          ...productRow(36, 'Kopi'),
          'last_warehouse_managed_at': 5000,
        });
        await sql.insert('products', {
          ...productRow(37, 'Kopi lain', barcode: 's'),
        });
      });
      Future<List<String>> suggest(String q) async => (await inv.warehousePage(
        WarehouseFilter(namePrefix: q),
        null,
        adaptiveSearch: true,
        suggestions: true,
        rankLiveSuggestions: true,
        pageSize: 3,
      )).items.map((p) => p.id.value).toList();
      expect(await suggest('s'), [37, 34, 35].map(fixtureId));
      expect(await suggest('sa'), [1, 2, 3].map(fixtureId));
      expect(await suggest('s'), [37, 34, 35].map(fixtureId));
      for (final desc in [true, false]) {
        final filter = WarehouseFilter(
          namePrefix: 'sa',
          sort: WarehouseSort.modified,
          descending: desc,
        );
        final ids = <String>[];
        WarehouseCursor? cursor;
        do {
          final page = await inv.warehousePage(
            filter,
            cursor,
            pageSize: 4,
            adaptiveSearch: true,
          );
          ids.addAll(page.items.map((p) => p.id.value));
          cursor = page.nextCursor;
        } while (cursor != null && ids.length < 40);
        final known = List.generate(32, (i) => i + 4);
        expect(
          ids,
          [
            ...desc ? known.reversed : known,
            ...desc ? [3, 2, 1] : [1, 2, 3],
          ].map(fixtureId),
        );
        final grouped = await inv.browseProductGroups(
          filter: filter,
          pageSize: 4,
        );
        expect(grouped.items.map((p) => p.id.value), ids.take(4));
        final next = await inv.browseProductGroups(
          filter: filter,
          pageSize: 4,
          after: grouped.nextCursor,
        );
        expect(next.items.map((p) => p.id.value), ids.skip(4).take(4));
        final request = DeepSearchRequest(query: 'sa');
        final deep = await inv.deepPage(request, filter);
        final tail = await inv.deepPage(
          request,
          filter,
          after: deep.nextCursor,
        );
        expect([...deep.items, ...tail.items].map((p) => p.id.value), ids);
        expect(tail.hasMore, isFalse);
        final query = warehouseQuery(
          filter,
          null,
          '2026-10-28',
          12,
          adaptiveSearch: true,
        );
        expect(query.sql, isNot(contains('cashier_product_popularity')));
        final plan = await db.read(
          (sql) =>
              sql.rawQuery('EXPLAIN QUERY PLAN ${query.sql}', query.arguments),
        );
        // Keep EXPLAIN output in the acceptance log even on success.
        // ignore: avoid_print
        print(
          'M584_MANAGED_PLAN ${plan.map((row) => row['detail']).join('|')}',
        );
      }
    },
  );

  test(
    'M54 warehouse sorts compose with filters and subtract partial returns',
    () async {
      final shelf = await app.inventory.saveMaster(
        MasterKind.shelf,
        'PUBLIC SORT',
      );
      Future<EntityId> create(String name, String sku, {bool onShelf = true}) =>
          app.inventory.create(
            ProductInput(
              name: name,
              sku: sku,
              shelfId: onShelf ? shelf : null,
              sellingPrice: Money(12000, 'IDR', 0),
            ),
            initialQuantity: 20,
            unitCost: CostAmount.fromMoney(Money(3000, 'IDR', 0)),
          );
      final alpha = await create('PUBLIC ALPHA', 'SORT-A');
      final alphaTie = await create('PUBLIC ALPHA', 'SORT-B');
      now = now.add(const Duration(minutes: 1));
      final zulu = await create('PUBLIC ZULU', 'SORT-Z');
      await create('PUBLIC OFF SHELF', 'SORT-O', onShelf: false);

      WarehouseFilter filter(WarehouseSort sort, {bool descending = false}) =>
          WarehouseFilter(shelfId: shelf, sort: sort, descending: descending);
      Future<List<EntityId>> scan(WarehouseFilter filter) async {
        WarehouseCursor? cursor;
        final ids = <EntityId>[];
        do {
          final page = await app.inventory.warehousePage(
            filter,
            cursor,
            pageSize: 1,
          );
          ids.addAll(page.items.map((e) => e.id));
          cursor = page.nextCursor;
        } while (cursor != null && ids.length < 5);
        expect(cursor, isNull);
        return ids;
      }

      final alphaOrder = [alpha, alphaTie]
        ..sort((a, b) => a.value.compareTo(b.value));
      for (final sort in [WarehouseSort.name, WarehouseSort.modified]) {
        expect(await scan(filter(sort)), [...alphaOrder, zulu]);
        expect(await scan(filter(sort, descending: true)), [
          zulu,
          ...alphaOrder.reversed,
        ]);
      }
      final byPopularity = filter(WarehouseSort.popularity, descending: true);
      final first = await app.inventory.warehousePage(
        byPopularity,
        null,
        pageSize: 1,
      );
      expect(first.nextCursor, isNotNull);

      Future<SaleReceipt> sell(EntityId product, int quantity) async {
        var draft = await app.cart.open();
        if (draft.completedId != null) draft = await app.cart.next(draft.id);
        draft = await app.cart.add(draft.id, product);
        if (quantity > 1) {
          draft = await app.cart.quantity(draft.id, product, quantity);
        }
        return app.checkout.submit(
          draft.id,
          draft.revision,
          const CheckoutInput(),
        );
      }

      final managedSort = filter(WarehouseSort.modified, descending: true);
      final originalOrder = await scan(managedSort);
      Future<List<EntityId>> liveOrder() async =>
          (await app.inventory.warehousePage(
            WarehouseFilter(namePrefix: 'p', shelfId: shelf),
            null,
            adaptiveSearch: true,
            suggestions: true,
            rankLiveSuggestions: true,
          )).items.map((p) => p.id).toList();
      final liveBefore = await liveOrder();
      expect(liveBefore.first, zulu);
      Future<Object?> managementTime(EntityId id) async =>
          (await app.inventory.detail(id)).row['last_warehouse_managed_at'];
      final alphaTime = await managementTime(alpha);
      final zuluTime = await managementTime(zulu);
      expect(alphaTime, isA<int>());
      Future<void> verifyUnchanged() async {
        expect(await scan(managedSort), originalOrder);
        expect(await liveOrder(), liveBefore);
        expect(await managementTime(alpha), alphaTime);
        expect(await managementTime(zulu), zuluTime);
      }

      now = now.add(const Duration(minutes: 1));
      final sold = await sell(alpha, 4);
      await verifyUnchanged();
      await sell(zulu, 2);
      expect((await scan(byPopularity)).first, alpha);
      await expectLater(
        app.inventory.warehousePage(
          byPopularity,
          first.nextCursor,
          pageSize: 1,
        ),
        throwsA(isA<AppError>()),
      );

      final source = await app.saleReturns.lookup(sold.number);
      Future<void> returnUnits(int quantity, String key) async {
        final quote = await app.saleReturns.preview(sold.id, [
          SaleReturnSelection(
            source.items.single.id,
            quantity,
            SaleReturnCondition.good,
          ),
        ]);
        await app.saleReturns.post(
          quote,
          operationKey: key,
          reason: 'PUBLIC SORT RETURN',
        );
      }

      now = now.add(const Duration(minutes: 1));
      await returnUnits(3, 'public-popularity-partial');
      await verifyUnchanged();
      expect(await scan(byPopularity), [zulu, alpha, alphaTie]);
      final score = await db.read(
        (sql) => sql.query(
          'cashier_product_popularity',
          where: 'product_id=?',
          whereArgs: [alpha.value],
        ),
      );
      expect((score.single['receipts'], score.single['net_quantity']), (1, 1));
      await returnUnits(1, 'public-popularity-full');
      expect((await scan(byPopularity)).first, zulu);
      expect(await scan(filter(WarehouseSort.popularity)), [
        ...alphaOrder,
        zulu,
      ]);
      final completed = await app.cart.open();
      final active = await app.cart.next(completed.id);
      expect(
        (await app.search.favorites(active.id)).map((product) => product.id),
        [zulu],
      );
      expect(
        await db.read(
          (sql) => sql.query(
            'cashier_product_popularity',
            where: 'product_id=?',
            whereArgs: [alpha.value],
          ),
        ),
        isEmpty,
      );
    },
  );

  test(
    'M54 supplier associations share one stock and retain receipt provenance',
    () async {
      Future<EntityId> supplier(String name) =>
          app.inventory.saveMaster(MasterKind.supplier, name);
      final alpha = await supplier('PUBLIC ALPHA');
      final beta = await supplier('PUBLIC BETA');
      final source = await supplier('PUBLIC RECEIPT SOURCE');
      ProductInput input({
        EntityId? primary,
        List<EntityId>? links,
        String? sku,
      }) => ProductInput(
        name: 'PUBLIC ONE STOCK',
        sku: sku,
        sellingPrice: Money(12000, 'IDR', 0),
        masterSupplierId: primary,
        supplierIds: links,
      );
      final id = await app.inventory.create(
        input(primary: alpha, links: [alpha, beta, beta]),
        initialQuantity: 0,
      );
      final receipt = await app.inventory.receive(
        id,
        7,
        CostAmount.fromMoney(Money(3000, 'IDR', 0)),
        supplierId: source,
        operationKey: 'public-related-supplier-receipt',
      );
      for (final linked in [alpha, beta]) {
        final page = await app.inventory.warehousePage(
          WarehouseFilter(supplierId: linked),
          null,
          pageSize: 1,
        );
        expect(page.items.single.id, id);
        expect(page.items.single.quantity, 7);
        expect(page.hasMore, isFalse);
      }
      expect(
        (await app.inventory.warehousePage(
          WarehouseFilter(supplierId: source),
          null,
        )).items,
        isEmpty,
      );
      for (final filter in [null, alpha, beta]) {
        final report = await app.operationalReports.load(
          OperationalScope(
            supplierId: filter,
            grouping: PotentialGrouping.supplier,
          ),
        );
        expect(report.rows.single.amounts['product_count'], BigInt.one);
        expect(
          report.rows.single.amounts['potential_minor'],
          BigInt.from(84000),
        );
      }
      var product = await app.inventory.detail(id);
      expect(product.supplierLinks.map((s) => s.id), [alpha, beta]);
      await app.inventory.archiveMaster(MasterKind.supplier, beta);
      await app.inventory.edit(
        id,
        input(primary: alpha, links: [alpha, beta], sku: product.sku),
        product.revision,
      );
      product = await app.inventory.detail(id);
      expect(
        product.supplierLinks.singleWhere((s) => s.id == beta).isDeleted,
        isTrue,
      );
      await app.inventory.edit(
        id,
        input(links: [alpha], sku: product.sku),
        product.revision,
      );
      product = await app.inventory.detail(id);
      expect(product.supplierLinks.single.id, alpha);
      expect(product.valueMicros, 21000 * CostAmount.scale);
      await expectLater(
        app.inventory.edit(
          id,
          input(links: [alpha, beta], sku: product.sku),
          product.revision,
        ),
        throwsA(isA<AppError>()),
      );
      expect((await app.inventory.detail(id)).revision, product.revision);
      final savedReceipt = (await db.read(
        (sql) => sql.query(
          'stock_receipts',
          where: 'id=?',
          whereArgs: [receipt.value],
        ),
      )).single;
      expect(savedReceipt['supplier_id'], source.value);
    },
  );

  test(
    'M54 v45 to v46 backfills primary association without changing legacy rows',
    () async {
      final location = nextPath();
      final legacy = DatabaseCoordinator(
        factory: factory,
        databasePath: location,
        schemaVersion: 45,
      );
      final migrated = DatabaseCoordinator(
        factory: factory,
        databasePath: location,
        schemaVersion: 46,
      );
      try {
        await legacy.transaction(
          (sql) => sql.insert('management_credentials', credential),
        );
        final oldApp = AppServices(legacy);
        await oldApp.management.unlock('0001');
        final supplier = await oldApp.inventory.saveMaster(
          MasterKind.supplier,
          'PUBLIC LEGACY PRIMARY',
        );
        final id = await oldApp.inventory.create(
          ProductInput(
            name: 'PUBLIC LEGACY PRODUCT',
            sellingPrice: Money(12000, 'IDR', 0),
            masterSupplierId: supplier,
          ),
        );
        final before = await legacy.read((sql) => sql.query('products'));
        await legacy.close();
        expect(await migrated.read((sql) => sql.query('products')), before);
        expect(await migrated.read((sql) => sql.query('product_suppliers')), [
          {'product_id': id.value, 'supplier_id': supplier.value},
        ]);
        expect(
          await migrated.read(
            (sql) => sql.rawQuery('PRAGMA foreign_key_check'),
          ),
          isEmpty,
        );
      } finally {
        await legacy.close();
        await migrated.close();
        await factory.deleteDatabase(location);
      }
    },
  );
  test(
    'M53 warehouse staged backup preserves archived master links and rejects forged dangling/oversized relations',
    () async {
      final supplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'PUBLIC BACKUP MASTER',
      );
      final product = await app.inventory.create(
        ProductInput(
          name: 'PUBLIC BACKUP LINK',
          sellingPrice: Money(12000, 'IDR', 0),
          masterSupplierId: supplier,
        ),
      );
      await app.inventory.archiveMaster(MasterKind.supplier, supplier);
      final manifest = BackupManifest({
        'format': 1,
        'cipher': 'SQLCipher',
        'archiveCipher': 'Tink-AES256-GCM-HKDF-64KiB',
        'id': 'public-fixture',
        'storeId': 'public-store',
        'originId': 'public-origin',
        'schema': Schema.version,
        'productPhotos': 'excluded',
        'createdAt': 1,
        'currency': 'IDR',
        'currencyScale': 0,
        'timeZone': 'Asia/Jakarta',
        'appVersion': appVersion,
        'files': {
          'database.db': {'bytes': 1, 'sha256': '0' * 64},
        },
      });
      await db.read((sql) async {
        await BackupValidation.validate(sql, manifest);
        await sql.delete(
          'product_suppliers',
          where: 'product_id=?',
          whereArgs: [product.value],
        );
        await expectLater(
          BackupValidation.validate(sql, manifest),
          throwsA(isA<FormatException>()),
        );
        await sql.insert('product_suppliers', {
          'product_id': product.value,
          'supplier_id': supplier.value,
        });
        // Disposable forged archive only: imported files cannot be trusted to
        // retain FK enforcement. No active application database uses this path.
        await sql.execute('PRAGMA foreign_keys=OFF');
        try {
          for (final forged in [fixtureId(999999), 'x' * 20000, 17]) {
            await sql.update('products', {'master_supplier_id': forged});
            await expectLater(
              BackupValidation.validate(sql, manifest),
              throwsA(isA<FormatException>()),
            );
          }
        } finally {
          await sql.update('products', {'master_supplier_id': supplier.value});
          await sql.execute('PRAGMA foreign_keys=ON');
        }
        await BackupValidation.validate(sql, manifest);
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
    },
  );
  Future<void> seedCatalogue() => db.transaction((sql) async {
    for (final id in [101, 102]) {
      await sql.insert('categories', {
        'id': fixtureId(id),
        'name': 'PUBLIC CAT $id',
        'created_at': 1,
        'normalized_name': 'public cat $id',
      });
      await sql.insert('suppliers', {
        'id': fixtureId(id + 100),
        'name': 'PUBLIC SUP $id',
        'created_at': 1,
        'normalized_name': 'public sup $id',
      });
      await sql.insert('shelves', {
        'id': fixtureId(id + 200),
        'name': 'PUBLIC SHELF $id',
        'created_at': 1,
        'normalized_name': 'public shelf $id',
      });
    }
    for (var id = 1; id <= 9; id++) {
      final untracked = id == 4 || id == 5;
      await sql.insert('products', {
        ...productRow(id, 'PUBLIC WARE $id'),
        'created_at': id == 1 ? 1 : 100,
        'stock_quantity': untracked || id == 8
            ? 999
            : id == 2
            ? 0
            : 10,
        'stock_tracking_enabled': untracked ? 0 : 1,
        'reference_cost_micros': untracked ? 1000000 : null,
        'expiry_enabled': 1,
        'category_id': fixtureId(id == 9 ? 102 : 101),
        'master_supplier_id': fixtureId(id == 9 ? 202 : 201),
        'shelf_id': fixtureId(id == 9 ? 302 : 301),
        'reference_expiry_date': id == 4 ? '2026-10-28' : null,
        'is_deleted': id == 7 ? 1 : 0,
      });
      if (untracked || id == 2 || id == 6) continue;
      await sql.insert('stock_batches', {
        'id': fixtureId(1000 + id),
        'product_id': fixtureId(id),
        'received_quantity': id == 8 ? 999 : 10,
        'remaining_quantity': id == 3
            ? 0
            : id == 1
            ? 4
            : id == 8
            ? 999
            : 10,
        'expiry_date': id == 1 || id == 3 ? '2026-10-28' : '2026-11-30',
        'received_at': 1,
      });
      if (id == 1) {
        await sql.insert('stock_batches', {
          'id': fixtureId(1100),
          'product_id': fixtureId(id),
          'received_quantity': 5,
          'remaining_quantity': 5,
          'expiry_date': '2026-11-30',
          'received_at': 1,
        });
      }
    }
  });
  test(
    'M53 warehouse ranks and filters before keyset limit, excludes sentinel stockout and keeps mixed stock saleable',
    () async {
      await seedCatalogue();
      final filter = WarehouseFilter();
      var page = await app.inventory.warehousePage(filter, null, pageSize: 2);
      final ids = <int>[];
      while (true) {
        ids.addAll(page.items.map((p) => int.parse(p.name.split(' ').last)));
        if (!page.hasMore) break;
        page = await app.inventory.warehousePage(
          filter,
          page.nextCursor,
          pageSize: 2,
        );
      }
      expect(ids, [4, 1, 2, 9, 8, 6, 5, 3]);
      final expired = (await app.inventory.warehousePage(
        WarehouseFilter(stock: WarehouseStockFilter.expired),
        null,
      )).items;
      expect(expired.map((p) => p.id.value), [fixtureId(4), fixtureId(1)]);
      expect(expired.first.expired, 0);
      expect(expired.first.referenceExpired, isTrue);
      expect(expired.first.saleable, 0);
      expect(expired.last.expired, 4);
      expect(
        expired.last.saleable,
        5,
      ); // Not physical10 minus expired4: one is unallocated.
      expect((await app.inventory.detail(EntityId(fixtureId(1)))).saleable, 5);
      expect((await app.inventory.detail(EntityId(fixtureId(6)))).saleable, 0);
      final empty = (await app.inventory.warehousePage(
        WarehouseFilter(stock: WarehouseStockFilter.empty),
        null,
      )).items;
      expect(empty.map((p) => p.id.value), [fixtureId(2)]);
      final combined = WarehouseFilter(
        namePrefix: 'PUBLIC WARE',
        categoryId: EntityId(fixtureId(102)),
        shelfId: EntityId(fixtureId(302)),
        supplierId: EntityId(fixtureId(202)),
      );
      expect(
        (await app.inventory.warehousePage(
          combined,
          null,
          pageSize: 1,
        )).items.single.id.value,
        fixtureId(9),
      );
      expect(
        (await app.inventory.warehousePage(
          combined.copyWith(stock: WarehouseStockFilter.expired),
          null,
        )).items,
        isEmpty,
      );
      expect(
        (await app.inventory.warehousePage(
          WarehouseFilter(isDeleted: true),
          null,
        )).items.single.id.value,
        fixtureId(7),
      );
      final query = warehouseQuery(filter, null, '2026-10-28', 2);
      expect(query.sql.toUpperCase(), isNot(contains('OFFSET')));
      final plans = await db.read(
        (sql) =>
            sql.rawQuery('EXPLAIN QUERY PLAN ${query.sql}', query.arguments),
      );
      expect(
        plans.map((r) => r['detail']).join(' '),
        contains('stock_batches_fefo'),
      );
    },
  );
  test(
    'M53 warehouse cursors bind filter/day/timezone/catalogue epoch and deny locked access',
    () async {
      await seedCatalogue();
      final filter = WarehouseFilter();
      final cursor = (await app.inventory.warehousePage(
        filter,
        null,
        pageSize: 1,
      )).nextCursor!;
      Future<void> changed(WarehouseFilter next, WarehouseCursor after) async {
        await expectLater(
          app.inventory.warehousePage(next, after, pageSize: 1),
          throwsA(isA<AppError>()),
        );
      }

      await changed(WarehouseFilter(namePrefix: 'OTHER'), cursor);
      now = now.add(const Duration(days: 1));
      await changed(filter, cursor);
      now = now.subtract(const Duration(days: 1));
      await db.transaction(
        (sql) => sql.update('store_settings', {'time_zone': 'Asia/Makassar'}),
      );
      await changed(filter, cursor);
      await db.transaction(
        (sql) => sql.update('store_settings', {'time_zone': 'Asia/Jakarta'}),
      );
      final fresh = (await app.inventory.warehousePage(
        filter,
        null,
        pageSize: 1,
      )).nextCursor!;
      await db.transaction(
        (sql) => sql.update(
          'products',
          {'created_at': 200},
          where: 'id=?',
          whereArgs: [fixtureId(9)],
        ),
      );
      await changed(filter, fresh);
      app.management.lock();
      expect(
        () => app.inventory.warehousePage(filter, null),
        throwsA(isA<AppError>()),
      );
    },
  );
  test(
    'M53 warehouse master supplier differs from receipt supplier and archived lookup never offers duplicate creation',
    () async {
      final master = await app.inventory.saveMaster(
        MasterKind.supplier,
        'PUBLIC MASTER',
      );
      final receiptSupplier = await app.inventory.saveMaster(
        MasterKind.supplier,
        'PUBLIC RECEIPT',
      );
      ProductInput input() => ProductInput(
        name: 'PUBLIC LINK',
        barcode: '000001',
        sellingPrice: Money(12000, 'IDR', 0),
        masterSupplierId: master,
      );
      final id = await app.inventory.create(
        input(),
        initialQuantity: 1,
        unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
      );
      await app.inventory.receive(
        id,
        1,
        CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        operationKey: 'public-receipt-supplier',
        supplierId: receiptSupplier,
      );
      expect(
        (await app.inventory.detail(id)).row['master_supplier_id'],
        master.value,
      );
      expect(
        (await app.inventory.warehousePage(
          WarehouseFilter(supplierId: master),
          null,
        )).items.single.id,
        id,
      );
      expect(
        (await app.inventory.warehousePage(
          WarehouseFilter(supplierId: receiptSupplier),
          null,
        )).items,
        isEmpty,
      );
      await app.inventory.archiveMaster(MasterKind.supplier, master);
      final old = await app.inventory.detail(id);
      await app.inventory.edit(id, input(), old.revision);
      await app.inventory.adjust(
        id,
        0,
        operationKey: 'public-clear-before-archive',
        reason: 'PUBLIC COUNT',
      );
      await app.inventory.archive(
        id,
        (await app.inventory.detail(id)).revision,
      );
      expect((await app.inventory.lookupCode('000001'))!.isDeleted, isTrue);
      await expectLater(
        app.inventory.create(
          ProductInput(
            name: 'PUBLIC NEW',
            sellingPrice: Money(12000, 'IDR', 0),
            masterSupplierId: master,
          ),
        ),
        throwsA(isA<AppError>()),
      );
    },
  );
  test(
    'M53 warehouse populated25 migration never infers master supplier from old receipts and preserves ons',
    () async {
      final path = nextPath();
      var old = DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        schemaVersion: 25,
      );
      try {
        await old.transaction((sql) async {
          await sql.insert('products', {
            ...productRow(1, 'PUBLIC OLD ONS'),
            'size_ons_milli': 1250,
          });
          await sql.insert('suppliers', {
            'id': fixtureId(101),
            'name': 'PUBLIC OLD',
            'created_at': 1,
            'normalized_name': 'public old',
          });
          await sql.insert('stock_receipts', {
            'id': fixtureId(102),
            'operation_key': 'public-old-receipt',
            'supplier_id': fixtureId(101),
            'created_at': 1,
          });
        });
        final before = await old.read(
          (sql) async => {
            for (final t in [
              'products',
              'suppliers',
              'stock_receipts',
              'management_credentials',
              'store_settings',
            ])
              t: await sql.query(t, orderBy: 'id COLLATE BINARY'),
          },
        );
        await old.close();
        old = DatabaseCoordinator(factory: factory, databasePath: path);
        await old.read((sql) async {
          for (final entry in before.entries) {
            final rows = await sql.query(
              entry.key,
              orderBy: 'id COLLATE BINARY',
            );
            expect(rows.length, entry.value.length);
            for (var i = 0; i < rows.length; i++) {
              expect({
                for (final key in entry.value[i].keys) key: rows[i][key],
              }, entry.value[i]);
            }
          }
          expect(
            (await sql.query('products')).single['master_supplier_id'],
            isNull,
          );
          expect((await sql.query('products')).single['size_ons_milli'], 1250);
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        });
      } finally {
        await old.close();
        await factory.deleteDatabase(path);
      }
    },
  );
}
