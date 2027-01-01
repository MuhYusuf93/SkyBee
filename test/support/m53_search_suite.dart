import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/data/repositories/adaptive_product_query.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/backup/domain/backup_manifest.dart';
import 'package:kasir_app/features/cashier/application/cashier_store.dart';
import 'package:kasir_app/features/cashier/application/cart_service.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/application/product_popularity_store.dart';
import 'package:kasir_app/features/cashier/application/product_search_queries.dart';
import 'package:kasir_app/features/cashier/application/product_search_service.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/cashier/presentation/product_search_provider.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'database_contract_suite.dart' show fixtureId, productRow, seedSale;

/// Only newly owned, numeric-named fixtures are opened. Search aggregates are
/// checked against SQL facts, never injected into an operational store.
void m53SearchSuite(DatabaseFactory factory) {
  late Directory directory;
  late DatabaseCoordinator db;
  late CashierStore store;
  late ProductSearchService search;
  late DateTime now;
  var serial = 0;
  var leaseCount = 0;
  Matcher stale() =>
      isA<AppError>().having((e) => e.message, 'key', 'm3DraftChanged');
  List<String> ids(ProductSearchPage page) =>
      page.items.map((p) => p.id.value).toList();
  setUp(() async {
    leaseCount = 0;
    directory = await Directory.systemTemp.createTemp('kasir_m53_search_');
    db = DatabaseCoordinator(
      factory: factory,
      onLeaseBreakdown: (_) => leaseCount++,
      databasePath:
          '${directory.path}/m5_regression_${DateTime.now().microsecondsSinceEpoch}_${serial++}.db',
    );
    now = DateTime.utc(2026, 10, 27, 10);
    store = CashierStore(StoreClock(now: () => now));
    search = ProductSearchService(db, store);
  });
  tearDown(() async {
    await db.read((sql) async {
      expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      expect(
        (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
        'ok',
      );
    });
    await db.close();
    await factory.deleteDatabase(db.databasePath);
    await directory.delete();
  });
  Future<void> product(
    int number,
    String name, {
    int stock = 999,
    bool tracked = true,
    bool expiry = false,
    String? reference,
    String? batchExpiry,
    int? batchQuantity,
    bool batch = true,
    String? barcode,
  }) => db.transaction((sql) async {
    await sql.insert('products', {
      ...productRow(number, name, barcode: barcode),
      'stock_quantity': stock,
      'stock_tracking_enabled': tracked ? 1 : 0,
      if (!tracked) 'reference_cost_micros': 0,
      'expiry_enabled': expiry ? 1 : 0,
      'reference_expiry_date': reference,
    });
    if (batch && tracked && stock > 0) {
      await sql.insert('stock_batches', {
        'id': fixtureId(10000 + number),
        'product_id': fixtureId(number),
        'received_quantity': stock,
        'remaining_quantity': batchQuantity ?? stock,
        'received_at': 1,
        'expiry_date': batchExpiry,
      });
    }
  });
  Future<void> fact(int number, int product, int quantity, {DateTime? at}) =>
      db.transaction((sql) async {
        final stamp = (at ?? now).millisecondsSinceEpoch;
        await seedSale(sql, 20000 + number, stamp);
        await sql.insert('sale_transaction_items', {
          'id': fixtureId(30000 + number),
          'sale_transaction_id': fixtureId(20000 + number),
          'product_id': fixtureId(product),
          'product_name_snapshot': 'PUBLIC SEARCH',
          'sku_snapshot': 'PUBLIC',
          'quantity': quantity,
          'unit_price_rupiah': 0,
          'total_rupiah': 0,
          'cost_micros': 0,
        });
      }, inventoryChanged: true);
  Future<void> reverse(int number) => db.transaction(
    (sql) => sql.insert('sale_transaction_reversals', {
      'id': fixtureId(40000 + number),
      'sale_transaction_id': fixtureId(20000 + number),
      'operation_key': 'public-search-reversal-$number',
      'created_at': now.millisecondsSinceEpoch,
      'reason': 'PUBLIC SEARCH FIXTURE',
    }),
    inventoryChanged: true,
  );

  test(
    'adaptive preview miss ranks in one lease and keeps its cursor',
    () async {
      await product(1, 'Orbit Citrus Sparkling Drink');
      await product(2, 'Citrus Orbit Sparkling Beverage');
      await product(3, 'Orbit Citrus Sparkling Water', stock: 0);
      const query = 'Orbit Citrus Sparkling';
      const order = ProductSearchOrder.adaptive;
      final full = await search.page(
        query,
        order: order,
        pageSize: 1,
        includeTypos: false,
      );
      final before = leaseCount;
      final miss = await search.page(
        query,
        order: order,
        pageSize: 1,
        indexedFirst: true,
        includeTypos: false,
        continueOnIndexMiss: true,
      );
      expect(leaseCount - before, 1);
      expect(miss.isIndexedPreview, isFalse);
      expect(ids(miss), ids(full));
      expect(miss.nextCursor?.id, full.nextCursor?.id);
      final next = await search.page(
        query,
        order: order,
        after: miss.nextCursor,
      );
      expect(ids(next), [fixtureId(1), fixtureId(3)]);

      final exact = await search.page(
        'Orbit Citrus Sparkling Drink',
        order: order,
        indexedFirst: true,
        includeTypos: false,
        continueOnIndexMiss: true,
      );
      expect(exact.isIndexedPreview, isTrue);
      expect(ids(exact), [fixtureId(1)]);
      final after = leaseCount;
      await expectLater(
        search.page(
          query,
          order: order,
          indexedFirst: true,
          includeTypos: false,
          continueOnIndexMiss: true,
          isCurrent: () => false,
        ),
        throwsA(stale()),
      );
      expect(leaseCount - after, 1);
    },
  );

  test(
    'M58 adaptive search matches name variants and protects identifiers',
    () async {
      await product(1, 'Le Minerale 600 ml');
      await product(2, 'Aqua (600ml)', barcode: '000260');
      await product(3, 'Aqua 1500 ml', barcode: '000261');
      await product(4, 'Indomie Goreng');
      await product(5, 'Mie Sedaap Goreng');
      await product(6, 'Minyak Goreng Bimoli');
      await product(7, 'Gula 1 kg');
      await product(8, 'Obat 250 mg A10');
      await product(9, 'Obat 500 mg A100');
      await db.transaction(
        (sql) => sql.insert('product_aliases', {
          'product_id': fixtureId(1),
          'normalized_alias': 'air langganan',
        }),
      );
      for (final (query, expected) in [
        ('nerale', 1),
        ('lemineral', 1),
        ('minerale le', 1),
        ('le 600', 1),
        ('leminral', 1),
        ('lm', 1),
        ('air lang', 1),
        ('aqua 0,6 l', 2),
        ('600 aqua', 2),
        ('aqau 600ml', 2),
        ('ind gor', 4),
        ('gor indomi', 4),
        ('indome', 4),
        ('sedaap greng', 5),
        ('migor', 6),
        ('mol', 6),
        ('gula 1000g', 7),
        ('gula 10 ons', 7),
        ('obat 250 mg', 8),
        ('obat a10', 8),
        ('obat A100', 9),
        ('000261', 3),
      ]) {
        final page = await search.page(
          query,
          order: ProductSearchOrder.adaptive,
        );
        expect(ids(page).firstOrNull, fixtureId(expected), reason: query);
      }
      final size = await search.page(
        'aqua 0.6 l',
        order: ProductSearchOrder.adaptive,
      );
      expect(ids(size), [fixtureId(2)]);
      expect(
        ids(await search.page('000269', order: ProductSearchOrder.adaptive)),
        isEmpty,
      );
      expect(search.scan('000269'), throwsA(isA<AppError>()));
      expect((await search.scan('000260')).id.value, fixtureId(2));
      final filtered = await search.page(
        'aqua',
        order: ProductSearchOrder.adaptive,
        filter: ProductSelectionFilter(
          minimumPriceMinor: 13000,
          currencyCode: 'IDR',
        ),
      );
      expect(ids(filtered), isEmpty);
      final dirty = await db.read((sql) => sql.query('cashier_search_dirty'));
      expect(
        dirty,
        hasLength(9),
        reason: 'interactive search never drains the legacy index',
      );
    },
  );

  test('M584 bounded QWERTY matching preserves normal routes', () async {
    await product(1, 'Sabun');
    await product(2, 'Sabun Mandi');
    await product(3, 'Sabun Mandi Batang');
    await product(4, 'Kopi', barcode: '008117');
    await product(5, 'Aqua 600 ml');
    await product(6, 'Aqua 1000 ml');
    await product(7, 'Alfafalfalfalfalfa');
    await product(8, 'Alfafa Roti');
    await product(9, 'Sabun Hias');
    const order = ProductSearchOrder.adaptive;
    Future<ProductSearchPage> quick(String q, {int budget = 240}) =>
        search.page(q, order: order, typoLimit: budget);
    for (final q in ['Sabun', 'sabu', 'bun']) {
      expect(ids(await quick(q)), contains(fixtureId(1)), reason: q);
      expect((await quick(q)).similarIds, isEmpty, reason: q);
    }
    for (final q in [
      'Aabun',
      'Wabun',
      'Dabun',
      'Xabun',
      'Zabun',
      'Eabun',
      'Qabun',
      'Sbaun',
      'Sabbun',
      'Sabn',
    ]) {
      final page = await quick(q);
      expect(ids(page), contains(fixtureId(1)), reason: q);
      expect(page.similarIds, contains(EntityId(fixtureId(1))), reason: q);
    }
    for (final q in [
      'Jabun',
      'Mabun',
      'Xabn',
      'Xqbun',
      'Sábun',
      'xabun xabun',
      'xabun9',
      'xabun mandl',
    ]) {
      expect(ids(await quick(q)), isNot(contains(fixtureId(1))), reason: q);
      expect(ids(await quick(q)), isNot(contains(fixtureId(2))), reason: q);
    }
    expect(ids(await quick('sa')), contains(fixtureId(1)));
    expect(ids(await quick('s')), contains(fixtureId(1)));
    expect(ids(await quick('sá')), isNot(contains(fixtureId(1))));
    expect(ids(await quick('xabun mandi')), contains(fixtureId(2)));
    expect(ids(await quick('sabun sabun mandi')), contains(fixtureId(2)));
    expect(ids(await quick('xabun nandi')), isNot(contains(fixtureId(2))));
    expect(ids(await quick('xabun mandi', budget: 0)), isEmpty);
    expect(ids(await quick('sm')), contains(fixtureId(2)));
    expect(ids(await quick('smb')), contains(fixtureId(3)));
    expect(ids(await quick('saman')), contains(fixtureId(2)));
    expect(ids(await quick(' KPOI ')), contains(fixtureId(4)));
    expect(ids(await quick('Kpi')), isNot(contains(fixtureId(4))));
    expect(ids(await quick('aqau 600ml')), [fixtureId(5)]);
    await expectLater(search.scan('008118'), throwsA(isA<AppError>()));
    final short = await quick('ALfafa');
    expect(ids(short), contains(fixtureId(8)));
    for (final length in [8, 9, 18, 19]) {
      final word = 's${'p' * (length - 2)}k';
      await product(30 + length, word);
      expect(
        ids(await quick('w${word.substring(1)}')),
        length == 19
            ? isNot(contains(fixtureId(30 + length)))
            : contains(fixtureId(30 + length)),
        reason: 'typo length $length',
      );
    }
    await db.transaction(
      (sql) => sql.insert('product_aliases', {
        'product_id': fixtureId(9),
        'normalized_alias': 'jabun',
      }),
    );
    final alias = await quick('Jabun');
    expect(ids(alias), [fixtureId(9)]);
    expect(alias.similarIds, isEmpty);
    final deep = await search.deepPage(DeepSearchRequest(query: 'Xabun Mandi'));
    expect(deep.items.map((item) => item.id.value), contains(fixtureId(2)));
    final rejected = await search.deepPage(
      DeepSearchRequest(query: 'Xabun Nandi'),
    );
    expect(rejected.items, isEmpty);
  });

  test(
    'M584 Quick/Deep rank before LIMIT and pin the cache revision',
    () async {
      const order = ProductSearchOrder.adaptive;
      await product(1, 'Sabun');
      await product(2, 'Minyak Sania');
      await product(3, 'Soda', stock: 0);
      await product(4, 'Beras', barcode: 's');
      await product(5, 'Sirup');
      await product(6, 'Tas Biasa');
      await fact(1, 2, 4);
      await fact(2, 2, 3);
      await fact(3, 3, 99);
      await fact(4, 3, 99);
      await fact(5, 3, 99);
      await fact(6, 5, 20);
      await fact(7, 1, 250, at: now.subtract(const Duration(days: 31)));
      final request = DeepSearchRequest(query: 's');
      Future<ProductSearchPage> quick({
        ProductSearchCursor? after,
        int size = 1,
      }) => search.page(
        's',
        order: order,
        pageSize: size,
        after: after,
        indexedFirst: true,
        includeTypos: false,
      );
      final empty = await quick();
      expect(ids(empty), [fixtureId(4)]);
      expect(empty.isIndexedPreview, isFalse);
      expect(empty.nextCursor?.cacheRevision, 0);
      final emptyDeep = await search.deepPage(request, pageSize: 1);
      expect(emptyDeep.nextCursor?.cacheRevision, 0);
      await search.refreshPopularityWhenIdle();
      await expectLater(quick(after: empty.nextCursor), throwsA(stale()));
      await expectLater(
        search.deepPage(request, after: emptyDeep.nextCursor),
        throwsA(stale()),
      );
      final query = pagedProductSearchQuery(
        's',
        store.clock.today('Asia/Jakarta').iso,
        order,
        null,
        1,
        reserveStock: true,
        groupMetadata: true,
        groupAliases: true,
        includeUnits: true,
        rankByPopularity: true,
      );
      final plan = await db.read(
        (sql) =>
            sql.rawQuery('EXPLAIN QUERY PLAN ${query.sql}', query.arguments),
      );
      expect(
        plan.any(
          (step) =>
              ('${step['detail']}').contains('cashier_product_popularity_1'),
        ),
        isTrue,
        reason: 'JOIN by the product ID index',
      );
      expect(query.sql, isNot(contains('sale_transaction_items')));
      final all = <String>[];
      ProductSearchCursor? qCursor;
      do {
        final page = await quick(after: qCursor);
        all.addAll(ids(page));
        qCursor = page.nextCursor;
      } while (qCursor != null);
      expect(all, [4, 2, 5, 1, 3].map(fixtureId));
      final deepAll = <String>[];
      DeepCashierCursor? dCursor;
      do {
        final page = await search.deepPage(
          request,
          pageSize: 1,
          after: dCursor,
        );
        deepAll.addAll(page.items.map((item) => item.id.value));
        dCursor = page.nextCursor;
      } while (dCursor != null);
      expect(deepAll, all);
      expect(ids(await search.page('sa', order: order)).first, fixtureId(1));
      expect(ids(await search.page(' S ', order: order, pageSize: 1)), [
        fixtureId(2),
      ]);
      final snapshot = await quick();
      final deepSnapshot = await search.deepPage(request, pageSize: 1);
      now = now.add(const Duration(seconds: 61));
      await expectLater(quick(after: snapshot.nextCursor), throwsA(stale()));
      await expectLater(
        search.deepPage(request, after: deepSnapshot.nextCursor),
        throwsA(stale()),
      );
      expect(ids(await quick(size: 5)), [4, 1, 5, 2, 3].map(fixtureId));
      final group = EntityId(fixtureId(200));
      await db.transaction((sql) async {
        await sql.insert('product_groups', {
          'id': group.value,
          'name': 'Pilihan',
        });
        for (final id in [1, 2, 3]) {
          await sql.update(
            'products',
            {
              'product_group_id': group.value,
              'product_group_distinction': 'Pilihan $id',
              'product_group_distinction_key': 'pilihan $id',
            },
            where: 'id=?',
            whereArgs: [fixtureId(id)],
          );
        }
      });
      await search.refreshPopularityWhenIdle();
      final scoped = await search.deepPage(
        DeepSearchRequest(query: 's', groupId: group, rankingHint: 'sabun'),
      );
      expect(
        scoped.items.map((item) => item.id.value),
        [2, 1, 3].map(fixtureId),
      );
      now = now.add(const Duration(seconds: 61));
      await reverse(1);
      await reverse(2);
      await search.refreshPopularityWhenIdle();
      expect(ids(await quick(size: 5)), [4, 5, 1, 2, 3].map(fixtureId));
    },
  );

  test('M584 indexed word candidates cover every normal score', () async {
    for (final (i, separator) in [
      ' ',
      '/',
      '(',
      ')',
      '_',
      '+',
      '.',
      ',',
      '-',
    ].indexed) {
      await product(i + 1, 'Kopi${separator}Susu${separator}Alam');
    }
    await product(10, 'Lemon', barcode: 'SA');
    await product(11, 'Kopi');
    await product(12, 'Le Minerale');
    await product(13, 'Sabun');
    await db.transaction((sql) async {
      await sql.insert('product_aliases', {
        'product_id': fixtureId(11),
        'normalized_alias': 'kopi-sari',
      });
    });
    for (final q in [
      's',
      'SA',
      'su',
      'sual',
      'ksa',
      'susu',
      'usu',
      'lemin',
      'sar',
      'kopi',
      'sabun',
      'z',
    ]) {
      final score = AdaptiveProductQuery(
        q,
        groupMetadata: true,
        groupAliases: true,
        unitContext: UnitSearchContext.sale,
      ).score(typo: false);
      final all = await db.read(
        (sql) => sql.rawQuery(
          'SELECT p.id FROM products p WHERE p.is_deleted=0 AND (${score.sql}) IS NOT NULL',
          score.arguments,
        ),
      );
      final expected = all.map((row) => row['id']).toSet();
      final page = await search.page(
        q,
        order: ProductSearchOrder.adaptive,
        includeTypos: false,
      );
      expect(ids(page).toSet(), expected, reason: q);
      final deep = await search.deepPage(
        DeepSearchRequest(query: q, typoBudget: 0),
      );
      expect(
        deep.items.map((item) => item.id.value).toSet(),
        expected,
        reason: q,
      );
    }
    for (final staged in [true, false]) {
      final deep = await search.deepPage(
        DeepSearchRequest(query: 'xabun'),
        useStages: staged,
      );
      expect(deep.items.single.id.value, fixtureId(13));
    }
  });

  test('M584 reversed pairs cannot crowd short typo candidates', () async {
    for (var i = 1; i <= 12; i++) {
      await product(i, 'Beras Display $i');
      await product(i + 20, 'Gula Display $i');
    }
    await product(50, 'Sabun');
    const order = ProductSearchOrder.adaptive;
    for (final typo in ['dabun', 'sabn']) {
      expect(ids(await search.page(typo, order: order, typoLimit: 1)), [
        fixtureId(50),
      ]);
    }
    await product(51, 'Kopi');
    expect(ids(await search.page('kpoi', order: order)), [fixtureId(51)]);
  });

  test('M584 Global shortlist preserves verified alias candidates', () async {
    await product(1, 'Barang A');
    await product(2, 'Barang B');
    await db.transaction((sql) async {
      await sql.insert('product_aliases', {
        'product_id': fixtureId(2),
        'normalized_alias': 'sabun',
      });
    });
    final exact = await search.deepPage(DeepSearchRequest(query: 'sabun'));
    final near = await search.deepPage(DeepSearchRequest(query: 'wabun'));
    final far = await search.deepPage(DeepSearchRequest(query: 'jabun'));
    expect(exact.items.single.id.value, fixtureId(2));
    expect(near.items.single.id.value, fixtureId(2));
    expect(far.items, isEmpty);
  });

  test(
    'M584 Quick fallback verifies one bounded page in the same lease',
    () async {
      await product(1, 'Sabun Batang');
      await product(2, 'Sabun Mandi');
      const order = ProductSearchOrder.adaptive;
      final before = leaseCount;
      final first = await search.page(
        'xabun',
        order: order,
        includeTypos: false,
        indexedFirst: true,
        continueOnIndexMiss: true,
        fallbackToTypos: true,
        pageSize: 1,
      );
      expect(leaseCount - before, 1);
      expect(first.isIndexedPreview, isFalse);
      expect(ids(first), [fixtureId(1)]);
      expect(first.similarIds, {EntityId(fixtureId(1))});
      expect(first.nextCursor?.includesTypos, isTrue);
      expect(
        ids(await search.page('xabun', order: order, after: first.nextCursor)),
        [fixtureId(2)],
      );
      await product(3, 'Xabun Produk Baru');
      final exact = await search.page(
        'xabun',
        order: order,
        includeTypos: false,
        fallbackToTypos: true,
      );
      expect(ids(exact), [fixtureId(3)]);
      expect(exact.similarIds, isEmpty);
    },
  );

  test('M584 idle cache failure preserves read-only fallback', () async {
    const order = ProductSearchOrder.adaptive;
    await product(1, 'Sabun');
    await product(2, 'Minyak Sania');
    await fact(1, 2, 20);
    var attempts = 0;
    final paused = Completer<void>();
    final entered = Completer<void>();
    final failed = ProductSearchService(
      db,
      store,
      testStage: (stage) async {
        if (stage == 'popularity-cleared') {
          attempts++;
          if (attempts == 1) {
            entered.complete();
            await paused.future;
            throw StateError('synthetic cache refresh failure');
          }
        }
      },
    );
    final idle = failed.refreshPopularityWhenIdle();
    await entered.future;
    final foreground = failed.page('s', order: order);
    await failed.refreshPopularityWhenIdle();
    paused.complete();
    await idle;
    expect(ids(await foreground), [1, 2].map(fixtureId));
    await failed.refreshPopularityWhenIdle();
    expect(attempts, 1);
    now = now.add(const Duration(seconds: 60));
    await failed.refreshPopularityWhenIdle();
    expect(attempts, 2);
    expect(ids(await failed.page('s', order: order)), [2, 1].map(fixtureId));
  });

  test('M584 warehouse suggestions preserve manual catalog sort', () async {
    final app = AppServices(db, clock: store.clock);
    await app.management.configure('Synthetic Warehouse', '8417', '8417');
    await app.management.unlock('8417');
    await product(1, 'Sabun');
    await product(2, 'Minyak Sania');
    await product(3, 'Susu');
    await fact(1, 1, 10);
    await fact(2, 1, 3);
    await db.transaction(
      (sql) => sql.update(
        'products',
        {'last_warehouse_managed_at': 100},
        where: 'id=?',
        whereArgs: [fixtureId(3)],
      ),
    );
    await app.search.refreshPopularityWhenIdle();
    final scope = WarehouseFilter(
      namePrefix: 's',
      sort: WarehouseSort.name,
      descending: false,
    );
    final suggestions = await app.inventory.warehousePage(
      scope,
      null,
      adaptiveSearch: true,
      suggestions: true,
      rankLiveSuggestions: true,
      pageSize: 1,
    );
    expect(suggestions.items.single.id.value, fixtureId(3));
    expect(
      suggestions.items.single.row,
      isNot(contains('popularity_receipts')),
    );
    final list = await app.inventory.warehousePage(
      scope,
      null,
      adaptiveSearch: true,
    );
    expect(list.items.map((item) => item.id.value), [2, 1, 3].map(fixtureId));
    final unrelated = await app.inventory.warehousePage(
      scope,
      null,
      adaptiveSearch: true,
      suggestions: true,
    );
    expect(
      unrelated.items.map((item) => item.id.value),
      [1, 3, 2].map(fixtureId),
    );
  });

  test(
    'numeric tokens preserve punctuation, alias and typo ordering',
    () async {
      const order = ProductSearchOrder.adaptive;
      await product(1, 'Orbit Citrus Granola Pack 12', barcode: '000018');
      await product(2, 'Citrus-Granola / Pack (12)');
      await product(3, 'Original private label');
      await product(4, 'Citrus Granola Pack 120');
      await product(5, 'Sabun/12ml-cerah');
      await product(6, 'Sabun+12,cerah');
      await product(7, 'Sabun#12#cerah');
      await product(8, 'Sabun/12mlx-cerah');
      await db.transaction(
        (sql) => sql.insert('product_aliases', {
          'product_id': fixtureId(3),
          'normalized_alias': 'market-select (12)',
        }),
      );
      final partial = await search.page(
        'Citrus Granola 12',
        order: order,
        includeTypos: false,
      );
      expect(ids(partial), [fixtureId(2), fixtureId(1)]);
      final alias = await search.page(
        'Market Select 12',
        order: order,
        includeTypos: false,
      );
      expect(ids(alias), [fixtureId(3)]);
      final typo = await search.page('granloa 12', order: order);
      expect(ids(typo).toSet(), {fixtureId(1), fixtureId(2)});
      final deep = await search.deepPage(
        DeepSearchRequest(query: 'Market Select 12'),
      );
      expect(deep.items.map((item) => item.id.value), [fixtureId(3)]);
      final numeric = await search.page(
        'sabun 12',
        order: order,
        includeTypos: false,
      );
      expect(ids(numeric), unorderedEquals([fixtureId(5), fixtureId(6)]));
      expect((await search.scan('000018')).id.value, fixtureId(1));
    },
  );

  test(
    'M58 warehouse routes apply relevance or warehouse sort and scope',
    () async {
      final app = AppServices(db);
      await app.management.configure('PUBLIC WAREHOUSE SEARCH', '0001', '0001');
      await app.management.unlock('0001');
      await product(1, 'Indomie Goreng Umum', stock: 0);
      await product(2, 'Goreng Indomie', stock: 10);
      await product(3, 'Indomie Goreng Arsip', stock: 0);
      await db.transaction(
        (sql) => sql.update(
          'products',
          {'is_deleted': 1},
          where: 'id=?',
          whereArgs: [fixtureId(3)],
        ),
      );
      final scope = WarehouseFilter(namePrefix: 'goreng indomie');
      final suggestions = await app.inventory.warehousePage(
        scope,
        null,
        adaptiveSearch: true,
        suggestions: true,
      );
      expect(suggestions.items.map((p) => p.id.value), [
        fixtureId(2),
        fixtureId(1),
      ]);
      final submitted = await app.inventory.warehousePage(
        scope,
        null,
        adaptiveSearch: true,
        pageSize: 1,
      );
      expect(submitted.items.single.id.value, fixtureId(1));
      final next = await app.inventory.warehousePage(
        scope,
        submitted.nextCursor,
        adaptiveSearch: true,
      );
      expect(next.items.single.id.value, fixtureId(2));
      final archive = await app.inventory.warehousePage(
        scope.copyWith(isDeleted: true),
        null,
        adaptiveSearch: true,
      );
      expect(archive.items.single.id.value, fixtureId(3));
    },
  );

  test(
    'M58 learned alias needs repeated observations and two distinct acceptances',
    () async {
      await product(1, 'Le Minerale 600 ml');
      final cart = CartService(db, store);
      final draft = await cart.open();
      final item = (await search.page(
        'leminral',
        order: ProductSearchOrder.adaptive,
      )).items.single;
      final learner = search.aliasLearning;
      Future<void> select(Object interaction, {required bool accepted}) async {
        await cart.add(draft.id, item.id);
        await learner.afterAdd(
          'leminral',
          item,
          generation: db.generation,
          interaction: interaction,
          acceptedSuggestion: accepted,
        );
      }

      Future<List<Map<String, Object?>>> aliases() =>
          db.read((sql) => sql.query('product_aliases'));
      for (final rejected in ['jeminerale', 'leminral leminral']) {
        for (var i = 0; i < 4; i++) {
          now = now.add(const Duration(seconds: 3));
          await learner.afterAdd(
            rejected,
            item,
            generation: db.generation,
            interaction: Object(),
            acceptedSuggestion: true,
          );
        }
        expect(learner.suggested(rejected, item), isFalse);
      }
      expect(await aliases(), isEmpty);
      await select(Object(), accepted: false);
      now = now.add(const Duration(seconds: 3));
      await select(Object(), accepted: false);
      expect(learner.suggested('leminral', item), isTrue);
      final first = Object();
      now = now.add(const Duration(seconds: 3));
      await select(first, accepted: true);
      now = now.add(const Duration(seconds: 3));
      await learner.afterAdd(
        'leminral',
        item,
        generation: db.generation,
        interaction: first,
        acceptedSuggestion: true,
      );
      expect(await aliases(), isEmpty);
      await select(Object(), accepted: true);
      expect((await aliases()).single['normalized_alias'], 'leminral');
      expect(
        (await search.page(
          'leminral',
          order: ProductSearchOrder.adaptive,
          includeTypos: false,
        )).items.single.id,
        item.id,
      );
      await db.transaction((sql) => sql.delete('product_aliases'));
      expect(learner.suggested('leminral', item), isFalse);
    },
  );

  test(
    'M54 favorites are bounded, sellable and share the rolling cache',
    () async {
      final cart = await CartService(db, store).open();
      final empty = await search.favoriteSelection(cart.id);
      expect(empty.items, isEmpty);
      expect(empty.hasRankedHistory, isFalse);
      await product(12, 'PUBLIC EXHAUSTED', stock: 0);
      await fact(12, 12, 999);
      final excluded = await search.favoriteSelection(cart.id);
      expect(excluded.items, isEmpty);
      expect(excluded.hasRankedHistory, isTrue);
      for (var i = 1; i <= 10; i++) {
        await product(i, 'PUBLIC FAVORITE $i', tracked: i != 10);
        await fact(i, i, i);
      }
      await product(
        11,
        'PUBLIC EXPIRED',
        expiry: true,
        batchExpiry: '2026-10-27',
      );
      await product(13, 'PUBLIC ARCHIVE');
      await product(14, 'PUBLIC REVERSED');
      await product(15, 'PUBLIC OUTSIDE WINDOW');
      await product(
        16,
        'PUBLIC EXPIRED UNTRACKED',
        tracked: false,
        expiry: true,
        reference: '2026-10-27',
      );
      for (final i in [11, 13, 14, 16]) {
        await fact(i, i, 999);
      }
      await fact(15, 15, 999, at: now.subtract(const Duration(days: 31)));
      await reverse(14);
      await db.transaction(
        (sql) => sql.update(
          'products',
          {'is_deleted': 1},
          where: 'id=?',
          whereArgs: [fixtureId(13)],
        ),
      );

      final first = await search.favorites(cart.id);
      expect(
        first.map((p) => p.id.value),
        List.generate(8, (i) => fixtureId(10 - i)),
      );
      expect(first.first.stockTracked, isFalse);
      final window = await db.read(ProductPopularityStore.window);
      expect(
        (await search.favorites(cart.id)).map((p) => p.id),
        first.map((p) => p.id),
      );
      expect(await db.read(ProductPopularityStore.window), window);
    },
  );

  test(
    'M53 search eligibility precedes frequency; receipt count precedes units; no unmatched products',
    () async {
      await product(1, 'Baygon');
      await product(2, 'Beras C');
      await product(3, 'Beras bulk');
      await product(4, 'B exhausted', stock: 0);
      await product(5, 'B untracked', tracked: false);
      await product(
        6,
        'B reference expired',
        tracked: false,
        expiry: true,
        reference: '2026-10-27',
      );
      await product(7, 'B mixed', expiry: true, batchQuantity: 5);
      await db.transaction(
        (sql) => sql.insert('stock_batches', {
          'id': fixtureId(10007 + 10000),
          'product_id': fixtureId(7),
          'received_quantity': 994,
          'remaining_quantity': 994,
          'received_at': 1,
          'expiry_date': '2026-10-27',
        }),
      );
      await product(
        8,
        'B batch expired',
        expiry: true,
        batchExpiry: '2026-10-27',
      );
      await product(9, 'B missing batch', expiry: true, batch: false);
      await product(10, 'B tracked 999');
      await product(11, 'Unrelated');
      await fact(1, 1, 500);
      await fact(2, 2, 1);
      await fact(3, 2, 1);
      await fact(4, 3, 2);
      await fact(5, 4, 1000);
      await fact(6, 11, 9000);
      final page = await search.page('b');
      final ranked = ids(page);
      expect(ranked.take(3), [fixtureId(2), fixtureId(1), fixtureId(3)]);
      expect(ranked, isNot(contains(fixtureId(11))));
      final eligible = page.items.where((p) => p.saleable > 0).toList();
      expect(
        eligible.map((p) => p.id.value),
        containsAll([fixtureId(5), fixtureId(7), fixtureId(10)]),
      );
      expect(
        page.items.skip(eligible.length).every((p) => p.saleable == 0),
        isTrue,
      );
      expect(
        page.items.singleWhere((p) => p.id.value == fixtureId(7)).saleable,
        5,
      );
      expect(
        page.items.singleWhere((p) => p.id.value == fixtureId(10)).saleable,
        999,
      );
      final bySku = {for (final item in page.items) item.id.value: item};
      expect(bySku[fixtureId(4)]!.physicalStock, 0);
      expect(bySku[fixtureId(5)]!.physicalStock, isNull);
      expect(bySku[fixtureId(5)]!.canSell(1000), isTrue);
      expect(bySku[fixtureId(6)]!.referenceExpired, isTrue);
      expect(bySku[fixtureId(6)]!.canSell(1), isFalse);
      expect(bySku[fixtureId(7)]!.expiredStock, 994);
      expect(bySku[fixtureId(7)]!.canSell(5), isTrue);
      expect(bySku[fixtureId(7)]!.canSell(6), isFalse);
      final expired = await search.scan('TEST-8');
      expect(expired.expiredStock, 999);
      expect(expired.canSell(1), isFalse);
      final unavailable = await search.scan('TEST-9');
      expect(unavailable.expiredStock, 0);
      expect(unavailable.reservedStock, 0);
      expect(unavailable.saleable, 0);
      final cart = CartService(db, store),
          draft = await CartService(db, store).open();
      await expectLater(
        cart.add(draft.id, unavailable.id),
        throwsA(isA<AppError>()),
      );
    },
  );

  test(
    'M53 search exact unavailable code first; alias/category/compact remain and DTO excludes secrets',
    () async {
      await product(1, 'B public', barcode: '0000123', stock: 0);
      await product(2, '0000123 other');
      await product(3, 'Air Mineral');
      await db.transaction((sql) async {
        await sql.insert('categories', {
          'id': fixtureId(70000),
          'name': 'Public rack',
          'normalized_name': 'public rack',
          'created_at': 1,
        });
        await sql.update(
          'products',
          {'category_id': fixtureId(70000)},
          where: 'id=?',
          whereArgs: [fixtureId(3)],
        );
        await sql.insert('product_aliases', {
          'product_id': fixtureId(3),
          'normalized_alias': 'bening',
        });
        final batch = sql.batch();
        batch.insert('product_aliases', {
          'product_id': fixtureId(3),
          'normalized_alias': 'public rack',
        });
        for (var i = 0; i <= 300; i++) {
          batch.insert('product_aliases', {
            'product_id': fixtureId(3),
            'normalized_alias': 'zz${i.toString().padLeft(3, '0')}',
          });
        }
        await batch.commit(noResult: true);
      });
      expect(ids(await search.page('0000123')), [fixtureId(1), fixtureId(2)]);
      expect((await search.scan('0000123')).id.value, fixtureId(1));
      for (final query in ['airmin', 'BEN', 'rack', 'zz300']) {
        expect(ids(await search.page(query)), [fixtureId(3)]);
      }
      expect(
        (await db.read(
          (sql) => sql.rawQuery(
            'SELECT MIN(priority) AS priority FROM cashier_search_terms WHERE product_id=? AND term=?',
            [fixtureId(3), 'public rack'],
          ),
        )).single['priority'],
        3,
      );
      final row = (await search.page('air')).items.single.row;
      expect(
        row.keys.any(
          (key) =>
              key.contains('cost') ||
              key.contains('value_micros') ||
              key.contains('profit'),
        ),
        isFalse,
      );
      expect((await search.page('" OR 1=1 --')).items, isEmpty);
    },
  );

  test(
    'M53 search keysets cross 75 tied rows without gaps in both orders; query scope is bound',
    () async {
      await db.transaction((sql) async {
        final batch = sql.batch();
        for (var i = 1; i <= 75; i++) {
          batch.insert('products', {
            ...productRow(i, 'B same'),
            'stock_quantity': 1,
          });
        }
        await batch.commit(noResult: true);
      });
      for (final order in ProductSearchOrder.values) {
        ProductSearchCursor? cursor;
        final actual = <String>[];
        do {
          final page = await search.page('b', order: order, after: cursor);
          expect(page.items.length, lessThanOrEqualTo(16));
          actual.addAll(ids(page));
          cursor = page.nextCursor;
        } while (cursor != null);
        expect(actual, List.generate(75, (i) => fixtureId(i + 1)));
      }
      final first = await search.page('b');
      await expectLater(
        search.page('B', after: first.nextCursor),
        throwsA(stale()),
      );
      await expectLater(
        search.page(
          'b',
          order: ProductSearchOrder.relevance,
          after: first.nextCursor,
        ),
        throwsA(stale()),
      );
    },
  );

  test(
    'M53 search cursor rejects changed catalogue, sales, TTL, rollback, day and zone',
    () async {
      await product(1, 'B one');
      await product(2, 'B two');
      Future<ProductSearchCursor> cursor() async =>
          (await search.page('b', pageSize: 1)).nextCursor!;
      var old = await cursor();
      await product(3, 'B three');
      await expectLater(search.page('b', after: old), throwsA(stale()));
      old = await cursor();
      await db.maintenance((_) async {});
      await expectLater(search.page('b', after: old), throwsA(stale()));
      old = await cursor();
      await fact(1, 2, 1);
      await expectLater(search.page('b', after: old), throwsA(stale()));
      old = await cursor();
      now = now.add(const Duration(seconds: 61));
      await expectLater(search.page('b', after: old), throwsA(stale()));
      old = await cursor();
      now = now.subtract(const Duration(seconds: 1));
      await expectLater(search.page('b', after: old), throwsA(stale()));
      old = (await search.page(
        'b',
        pageSize: 1,
        order: ProductSearchOrder.relevance,
      )).nextCursor!;
      now = now.add(const Duration(days: 1));
      await expectLater(
        search.page('b', order: ProductSearchOrder.relevance, after: old),
        throwsA(stale()),
      );
      old = await cursor();
      await db.transaction(
        (sql) => sql.update('store_settings', {'time_zone': 'Asia/Makassar'}),
      );
      await expectLater(search.page('b', after: old), throwsA(stale()));
    },
  );

  test(
    'M53 search rolling 30 days includes boundary; full reversals remove original and future sales excluded',
    () async {
      await product(1, 'B old');
      await product(2, 'B boundary');
      await product(3, 'B future');
      await fact(
        1,
        1,
        500,
        at: now.subtract(const Duration(days: 30, milliseconds: 1)),
      );
      await fact(2, 2, 1, at: now.subtract(const Duration(days: 30)));
      await fact(3, 3, 800, at: now.add(const Duration(milliseconds: 1)));
      expect(ids(await search.page('b')).first, fixtureId(2));
      expect(await db.read((sql) => sql.query('cashier_product_popularity')), [
        {'product_id': fixtureId(2), 'receipts': 1, 'net_quantity': 1},
      ]);
      await reverse(2);
      await reverse(1);
      await search.page('b');
      expect(
        await db.read((sql) => sql.query('cashier_product_popularity')),
        isEmpty,
      );
      await fact(4, 1, 3);
      await search.page('b');
      final before = await db.read(ProductPopularityStore.window);
      await db.transaction(
        (sql) => sql.insert('payments', {
          'id': fixtureId(80000),
          'operation_key': 'public-payment-only',
          'kind': 'receipt',
          'amount_rupiah': 100,
          'created_at': now.millisecondsSinceEpoch,
        }),
      );
      await search.page('b');
      expect(await db.read(ProductPopularityStore.window), before);
    },
  );

  test(
    'M53 search cache fault rolls back complete previous cache and leaves facts/stock unchanged',
    () async {
      await product(1, 'B public');
      await fact(1, 1, 2);
      await search.page('b');
      await fact(2, 1, 3);
      final tables = [
        'cashier_popularity_window',
        'cashier_product_popularity',
        'products',
        'sale_transactions',
        'sale_transaction_items',
        'payments',
        'stock_batches',
      ];
      Future<List<Object?>> snapshot() => db.read(
        (sql) async => [for (final table in tables) await sql.query(table)],
      );
      final before = await snapshot();
      for (final stage in ['popularity-cleared', 'popularity-built']) {
        final failing = ProductSearchService(
          db,
          store,
          testStage: (at) async {
            if (at == stage) throw StateError('PUBLIC CACHE FAULT');
          },
        );
        await expectLater(failing.page('b'), throwsStateError);
        expect(await snapshot(), before);
      }
      await search.page('b');
      expect(
        (await db.read(
          (sql) => sql.query('cashier_product_popularity'),
        )).single['receipts'],
        2,
      );
    },
  );

  test(
    'M53 search provider refreshes same query after sale without cache self-commit loops; disposal cancels',
    () async {
      await product(1, 'B alpha');
      await product(2, 'B beta');
      final provider = ProductSearchProvider(search, delay: Duration.zero);
      var notices = 0;
      provider.addListener(() => notices++);
      Future<void> ready() async {
        final watch = Stopwatch()..start();
        do {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        } while (provider.loading &&
            watch.elapsed < const Duration(seconds: 20));
        expect(provider.loading, isFalse);
        expect(provider.error, isNull);
      }

      try {
        provider.change('b');
        await ready();
        expect(provider.results.first.id.value, fixtureId(1));
        await fact(1, 2, 1);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await ready();
        expect(provider.query, 'b');
        expect(provider.results.first.id.value, fixtureId(2));
        await reverse(1);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await ready();
        expect(provider.results.first.id.value, fixtureId(1));
        final stable = notices;
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(notices, stable);
        provider.setOrder(ProductSearchOrder.relevance);
        await ready();
        expect(provider.results.first.id.value, fixtureId(1));
      } finally {
        provider.dispose();
      }
      final stopped = notices;
      await fact(2, 1, 1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(notices, stopped);
    },
  );

  test(
    'M53 search populated22 migration preserves all old rows; migration fault rolls back schema23',
    () async {
      await db.close();
      await factory.deleteDatabase(db.databasePath);
      var legacy = await factory.openDatabase(
        db.databasePath,
        options: OpenDatabaseOptions(
          version: 22,
          onConfigure: (sql) => sql.execute('PRAGMA foreign_keys=ON'),
          onCreate: (sql, version) => Schema.migrate(sql, 0, version),
        ),
      );
      await legacy.insert('products', {
        ...productRow(1, 'PUBLIC LEGACY'),
        'stock_quantity': 999,
      });
      await seedSale(legacy, 1, 1);
      const preserved = ['products', 'sale_transactions', 'cart_drafts'];
      final columns = <String, List<String>>{};
      final before = <List<Map<String, Object?>>>[];
      for (final table in preserved) {
        columns[table] = (await legacy.rawQuery(
          'PRAGMA table_info($table)',
        )).map((row) => row['name'] as String).toList();
        before.add(await legacy.query(table, orderBy: 'id COLLATE BINARY'));
      }
      await legacy.close();
      await expectLater(
        factory.openDatabase(
          db.databasePath,
          options: OpenDatabaseOptions(
            version: 23,
            onUpgrade: (sql, old, next) async {
              await Schema.migrate(sql, old, next);
              throw StateError('PUBLIC MIGRATION FAULT');
            },
          ),
        ),
        throwsA(anything),
      );
      legacy = await factory.openDatabase(
        db.databasePath,
        options: OpenDatabaseOptions(version: 22),
      );
      expect(await legacy.getVersion(), 22);
      expect(
        await legacy.rawQuery(
          "SELECT name FROM sqlite_master WHERE name='cashier_product_popularity'",
        ),
        isEmpty,
      );
      await legacy.close();
      db = DatabaseCoordinator(factory: factory, databasePath: db.databasePath);
      expect(
        await db.read(
          (sql) async => [
            for (final table in preserved)
              await sql.query(
                table,
                columns: columns[table],
                orderBy: 'id COLLATE BINARY',
              ),
          ],
        ),
        before,
      );
      if (db.schemaVersion >= 24) {
        expect(
          (await db.read(
            (sql) => sql.query('sale_transactions'),
          )).every((r) => r['drawer_version'] == 0),
          isTrue,
        );
        expect(
          (await db.read((sql) => sql.query('cart_drafts'))).every(
            (r) =>
                r['drawer_session_id'] == null &&
                r['change_counts_json'] == null,
          ),
          isTrue,
        );
        expect(
          await db.read((sql) => sql.query('payment_cash_sources')),
          isEmpty,
        );
      }
      expect(
        await db.read(ProductPopularityStore.window),
        containsPair('cache_revision', 0),
      );
    },
  );

  test(
    'M53 search backup rejects forged complete cache and accepts stale reconstructible cache',
    () async {
      final app = AppServices(db);
      await app.management.configure('PUBLIC SEARCH BACKUP', '0001', '0001');
      await product(1, 'B public');
      final cart = CartService(db, store);
      var basket = await cart.open();
      basket = await cart.add(basket.id, EntityId(fixtureId(1)));
      await CheckoutService(
        db,
        store,
      ).submit(basket.id, basket.revision, const CheckoutInput());
      await search.page('b');
      final manifest = await db.read((sql) async {
        final settings = (await sql.query('store_settings')).single;
        final shop = await sql.query('m5_store');
        return BackupManifest({
          'format': 1,
          'cipher': 'SQLCipher',
          'archiveCipher': 'Tink-AES256-GCM-HKDF-64KiB',
          'id': 'public-search',
          'storeId': shop.isEmpty ? 'public-store' : shop.single['store_id'],
          'originId': 'public-origin',
          'schema': Schema.version,
          'productPhotos': 'excluded',
          'createdAt': 1,
          'currency': settings['currency_code'],
          'currencyScale': settings['currency_scale'],
          'timeZone': settings['time_zone'],
          'appVersion': '0.5.2+12',
          'files': {
            'database.db': {'bytes': 1, 'sha256': '0' * 64},
          },
        });
      });
      await db.read((sql) => BackupValidation.validate(sql, manifest));
      await db.transaction(
        (sql) => sql.update('cashier_product_popularity', {
          'receipts': 2,
          'net_quantity': 2,
        }),
      );
      await expectLater(
        db.read((sql) => BackupValidation.validate(sql, manifest)),
        throwsFormatException,
      );
      await db.transaction((sql) => sql.delete('cashier_product_popularity'));
      await expectLater(
        db.read((sql) => BackupValidation.validate(sql, manifest)),
        throwsFormatException,
      );
      await db.transaction(
        (sql) => sql.rawUpdate(
          'UPDATE cashier_search_versions SET sale_epoch=sale_epoch+1',
        ),
      );
      await db.read((sql) => BackupValidation.validate(sql, manifest));
      await search.page('b');
      expect(
        (await db.read(
          (sql) => sql.query('cashier_product_popularity'),
        )).single['receipts'],
        1,
      );
      await db.read((sql) => BackupValidation.validate(sql, manifest));
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'M53 search locked access and late lock publish no rows and roll cache rebuild back',
    () async {
      final app = AppServices(db);
      await app.management.configure('PUBLIC SEARCH GATE', '0001', '0001');
      await product(1, 'B protected');
      await db.transaction(
        (sql) => sql.update('cashier_lock_policy', {
          'enabled': 1,
          'pin_source': 'owner',
          'revision': 2,
          'gate_epoch': 1,
        }, where: 'id=1'),
      );
      await app.cashierLock.load();
      final guarded = CashierStore(store.clock, cashierAccess: app.cashierLock);
      final service = ProductSearchService(db, guarded);
      final locked = isA<AppError>().having(
        (e) => e.message,
        'key',
        'm53CashierLocked',
      );
      await expectLater(service.page('b'), throwsA(locked));
      await expectLater(service.scan('TEST-1'), throwsA(locked));
      await app.cashierLock.unlock('0001');
      final before = await db.read(ProductPopularityStore.window);
      final late = ProductSearchService(
        db,
        guarded,
        testStage: (stage) async {
          if (stage == 'popularity-built') app.cashierLock.lock();
        },
      );
      await expectLater(late.page('b'), throwsA(locked));
      expect(await db.read(ProductPopularityStore.window), before);
      expect(
        await db.read((sql) => sql.query('cashier_product_popularity')),
        isEmpty,
      );
      expect(app.management.isUnlocked, isFalse);
      await app.cashierLock.unlock('0001');
      expect(ids(await service.page('b')), [fixtureId(1)]);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'M58 synthetic catalogue benchmark',
    () async {
      const limit = int.fromEnvironment(
        'KASIR_M58_BENCH_LIMIT',
        defaultValue: 50000,
      );
      const minimum = int.fromEnvironment(
        'KASIR_M58_BENCH_MINIMUM',
        defaultValue: 100,
      );
      final sizes = [
        100,
        1000,
        5000,
        10000,
        25000,
        50000,
      ].where((count) => count >= minimum && count <= limit);
      expect(sizes, isNotEmpty);
      var seeded = 0;
      const deep = bool.fromEnvironment('KASIR_M583_BENCH');
      final aquaGroup = EntityId(fixtureId(100001));

      for (final count in sizes) {
        while (seeded < count) {
          final end = (seeded + 250).clamp(0, count);
          await db.transaction((sql) async {
            final batch = sql.batch();
            if (deep && seeded == 0) {
              batch.insert('product_groups', {
                'id': aquaGroup.value,
                'name': 'Aqua',
              });
            }

            for (var i = seeded + 1; i <= end; i++) {
              final name = switch (i) {
                1 => 'Aqua 600 ml',
                2 => 'Aqua 1500 ml',
                3 => 'Indomie Goreng',
                4 => 'Le Minerale 600 ml',
                _ =>
                  '${['Kopi Bubuk', 'Sabun Lemon', 'Air Mineral', 'Rice Bag'][i % 4]} varian $i',
              };
              batch.insert('products', {
                ...productRow(
                  i,
                  name,
                  barcode: i % 5 == 1 ? i.toString().padLeft(9, '0') : null,
                ),
                if (deep && i <= 2) ...{
                  'product_group_id': aquaGroup.value,
                  'size_milli': i == 1 ? 600000 : 1500000,
                  'size_unit': 'ml',
                },
                'stock_quantity': i % 7 == 0 ? 0 : 12,
                'is_deleted': i % 11 == 0 ? 1 : 0,
              });
              if (i % 9 == 0) {
                batch.insert('product_aliases', {
                  'product_id': fixtureId(i),
                  'normalized_alias': 'alias demo $i',
                });
              }
            }
            await batch.commit(noResult: true);
          });
          seeded = end;
        }
        final timings = <String, Object>{};
        for (final order in [
          ProductSearchOrder.relevance,
          ProductSearchOrder.adaptive,
        ]) {
          final cold = Stopwatch()..start();
          await search.page('aqua', order: order, includeTypos: false);
          timings['${order.name}_cold_us'] = cold.elapsedMicroseconds;
          for (final query in [
            'aqua',
            '000000001',
            'rice bag',
            'aqau',
            'aqua 600 ml',
          ]) {
            final samples = <int>[];
            for (var iteration = 0; iteration < 8; iteration++) {
              final watch = Stopwatch()..start();
              await search.page(
                query,
                order: order,
                includeTypos: query == 'aqau',
              );
              samples.add(watch.elapsedMicroseconds);
            }
            samples.sort();
            timings['${order.name}_${query.replaceAll(' ', '_')}'] = [
              samples[samples.length ~/ 2],
              samples.last,
            ];
          }
        }
        for (final query in ['aqua', '000000001']) {
          final samples = <int>[];
          for (var iteration = 0; iteration < 8; iteration++) {
            final watch = Stopwatch()..start();
            await search.page(
              query,
              order: ProductSearchOrder.adaptive,
              indexedFirst: true,
            );
            samples.add(watch.elapsedMicroseconds);
          }
          samples.sort();
          timings['indexed_$query'] = [
            samples[samples.length ~/ 2],
            samples.last,
          ];
        }
        if (deep) {
          final global = DeepSearchRequest(query: 'aqua 600 ml');
          final scoped = DeepSearchRequest(
            groupId: aquaGroup,
            rankingHint: 'aqua 600 ml',
          );
          for (final (name, operation) in <(String, Future<Object> Function())>[
            ('deep_global', () => search.deepPage(global)),
            ('deep_scoped', () => search.deepPage(scoped)),
            (
              'deep_size_facet',
              () => search.deepFacet(scoped, CatalogFacet.size),
            ),
            (
              'global_groups_facet',
              () => search.deepFacet(
                DeepSearchRequest(query: 'aqua'),
                CatalogFacet.group,
              ),
            ),
          ]) {
            final samples = <int>[];
            for (var iteration = 0; iteration < 8; iteration++) {
              final watch = Stopwatch()..start();
              await operation();
              samples.add(watch.elapsedMicroseconds);
            }
            samples.sort();
            timings[name] = [samples[samples.length ~/ 2], samples.last];
          }
        }
        // ignore: avoid_print
        print(
          'M58_BENCH $count median_upper_and_p95_us=$timings rss=${ProcessInfo.currentRss}',
        );
      }
    },
    skip: !const bool.fromEnvironment('KASIR_M58_BENCH'),
    timeout: const Timeout(Duration(minutes: 12)),
  );

  test(
    'M53 search actual SQL plans and bounded first/next/far queries on 1000 products and 2000 sales',
    () async {
      final stamp = now.millisecondsSinceEpoch;
      final seedWatch = Stopwatch()..start();
      await db.transaction((sql) async {
        for (var start = 1; start <= 1000; start += 250) {
          final batch = sql.batch();
          for (var i = start; i < start + 250; i++) {
            batch.insert('products', {
              ...productRow(i, 'B${i.toString().padLeft(4, '0')}'),
              'stock_quantity': 10,
            });
            batch.insert('stock_batches', {
              'id': fixtureId(10000 + i),
              'product_id': fixtureId(i),
              'received_quantity': 12,
              'remaining_quantity': 10,
              'received_at': 1,
            });
          }
          await batch.commit(noResult: true);
        }
        for (var start = 1; start <= 2000; start += 250) {
          final batch = sql.batch();
          for (var i = start; i < start + 250; i++) {
            final product = (i - 1) % 1000 + 1;
            batch.insert('cart_drafts', {
              'id': fixtureId(100000 + i),
              'created_at': stamp,
              'updated_at': stamp,
            });
            batch.insert('sale_transactions', {
              'id': fixtureId(20000 + i),
              'draft_id': fixtureId(100000 + i),
              'checkout_key': 'public-search-bench-$i',
              'created_at': stamp,
              'total_rupiah': 12000,
              'cost_micros': 0,
            });
            batch.insert('sale_transaction_items', {
              'id': fixtureId(30000 + i),
              'sale_transaction_id': fixtureId(20000 + i),
              'product_id': fixtureId(product),
              'product_name_snapshot': 'PUBLIC BENCH',
              'sku_snapshot': 'PUBLIC',
              'quantity': 1,
              'unit_price_rupiah': 12000,
              'total_rupiah': 12000,
              'cost_micros': 0,
            });
            batch.update(
              'cart_drafts',
              {
                'state': 'completed',
                'completed_sale_transaction_id': fixtureId(20000 + i),
              },
              where: 'id=?',
              whereArgs: [fixtureId(100000 + i)],
            );
          }
          await batch.commit(noResult: true);
        }
      });
      seedWatch.stop();
      final cold = Stopwatch()..start();
      final first = await search.page('b');
      cold.stop();
      final anchor = first.nextCursor!;
      final far = ProductSearchCursor(
        query: anchor.query,
        order: anchor.order,
        generation: anchor.generation,
        catalogueEpoch: anchor.catalogueEpoch,
        cacheRevision: anchor.cacheRevision,
        storeDay: anchor.storeDay,
        timeZone: anchor.timeZone,
        codeTier: 1,
        eligibility: 0,
        receipts: 2,
        quantity: 2,
        relevance: 2,
        name: 'b0984',
        id: EntityId(fixtureId(984)),
      );
      final samples = <String, List<int>>{};
      for (final entry in <String, ProductSearchCursor?>{
        'first': null,
        'next': anchor,
        'far': far,
      }.entries) {
        await search.page(
          'b',
          after: entry.value,
        ); // One warmup, separate from samples.
        samples[entry.key] = [];
        for (var i = 0; i < 5; i++) {
          final watch = Stopwatch()..start();
          final page = await search.page('b', after: entry.value);
          watch.stop();
          samples[entry.key]!.add(watch.elapsedMicroseconds);
          expect(page.items.length, 16);
          expect(
            page.items.first.id.value,
            fixtureId(
              entry.key == 'first'
                  ? 1
                  : entry.key == 'next'
                  ? 17
                  : 985,
            ),
          );
        }
      }
      final query = pagedProductSearchQuery(
        'b',
        anchor.storeDay,
        ProductSearchOrder.frequent,
        far,
        16,
      );
      final plans = await db.read(
        (sql) async => {
          'page': await sql.rawQuery(
            'EXPLAIN QUERY PLAN ${query.sql}',
            query.arguments,
          ),
          'aggregate': await sql.rawQuery(
            'EXPLAIN QUERY PLAN ${ProductPopularityStore.aggregateFor(db.schemaVersion)}',
            [first.windowFrom, first.windowThrough],
          ),
        },
      );
      final aggregatePlan = plans['aggregate']!
          .map((r) => r['detail'])
          .join(' ');
      expect(aggregatePlan, contains('sale_transactions_history'));
      if (db.schemaVersion >= 51) {
        expect(aggregatePlan, contains('sale_return_items'));
      }
      expect(
        plans['page']!.map((r) => r['detail']).join(' '),
        contains('cashier_search_terms'),
      );
      // Public synthetic timings include service transaction and bounded DTO SQL;
      // cold includes initial dirty-term/cache build. They are not release claims.
      // ignore: avoid_print
      print(
        'M53_SEARCH_BENCH ${Platform.operatingSystem} ${Platform.version.split(' ').first} products=1000 sales=2000 items=2000 seed_us=${seedWatch.elapsedMicroseconds} cold_us=${cold.elapsedMicroseconds} warmup=1 samples_us=$samples plans=$plans',
      );
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
