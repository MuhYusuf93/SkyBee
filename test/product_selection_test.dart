import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/product_selection_schema.dart';
import 'package:kasir_app/data/repositories/product_selection_queries.dart';
import 'package:kasir_app/features/cashier/application/cashier_store.dart';
import 'package:kasir_app/features/cashier/application/product_search_service.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'support/database_contract_suite.dart' show fixtureId, productRow;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory directory;
  late DatabaseCoordinator db;
  late ProductSearchService search;
  EntityId id(int value) => EntityId(fixtureId(value));
  Matcher error(String key) =>
      isA<AppError>().having((e) => e.message, 'code', key);
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('skybee_selection_');
    db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${directory.path}/m5_regression_2026112901.db',
    );
    search = ProductSearchService(
      db,
      CashierStore(StoreClock(now: () => DateTime.utc(2026, 11, 29))),
    );
    await db.transaction((sql) async {
      for (final row in [(900, 'North'), (901, 'South')]) {
        await sql.insert('suppliers', {
          'id': fixtureId(row.$1),
          'name': row.$2,
          'normalized_name': normalizeName(row.$2),
          'created_at': 1,
        });
      }
      for (final row in [(910, 'Food'), (911, 'Drink')]) {
        await sql.insert('categories', {
          'id': fixtureId(row.$1),
          'name': row.$2,
          'normalized_name': normalizeName(row.$2),
          'created_at': 1,
        });
      }
      for (var n = 1; n <= 42; n++) {
        await sql.insert('products', {
          ...productRow(
            n,
            'Rice ${n.toString().padLeft(3, '0')}',
            barcode: 'BAR-$n',
          ),
          'selling_price_rupiah': n == 42 ? 20000 : 12000,
          'category_id': fixtureId(n == 42 ? 911 : 910),
          if (n != 40 && n != 42) ...{
            'size_milli': n == 2
                ? 1000000
                : n == 3
                ? 1000
                : 1000,
            'size_unit': n == 2
                ? 'g'
                : n == 3
                ? 'l'
                : 'kg',
          },
          if (n == 42) 'size_ons_milli': 10000,
        });
        await sql.insert('product_suppliers', {
          'product_id': fixtureId(n),
          'supplier_id': fixtureId(900),
        });
      }
      await sql.insert('product_suppliers', {
        'product_id': fixtureId(1),
        'supplier_id': fixtureId(901),
      });
    });
  });
  tearDown(() async {
    await db.close();
    await databaseFactoryFfi.deleteDatabase(db.databasePath);
    await directory.delete();
  });
  test(
    'exact dimension conversion, inclusive prices, missing values and AND links before paging',
    () async {
      final filter = ProductSelectionFilter(
        supplierId: id(900),
        categoryId: id(910),
        dimension: SelectionDimension.weight,
        unit: 'g',
        minimumSizeMilli: 1000000,
        maximumSizeMilli: 1000000,
        minimumPriceMinor: 12000,
        maximumPriceMinor: 12000,
        currencyCode: 'IDR',
      );
      final found = <String>[];
      ProductSearchCursor? cursor;
      do {
        final page = await search.page(
          '',
          filter: filter,
          pageSize: 7,
          after: cursor,
        );
        found.addAll(page.items.map((p) => p.id.value));
        cursor = page.nextCursor;
      } while (cursor != null);
      expect(found, hasLength(39));
      expect(found.toSet(), hasLength(39));
      expect(found, containsAll([fixtureId(1), fixtureId(2)]));
      expect(found, isNot(contains(fixtureId(3))));
      expect(found, isNot(contains(fixtureId(40))));
      final liters = await search.page(
        'Rice',
        filter: ProductSelectionFilter(
          dimension: SelectionDimension.volume,
          unit: 'ml',
          minimumSizeMilli: 1000000,
          maximumSizeMilli: 1000000,
        ),
      );
      expect(liters.items.single.id, id(3));
      final ons = await search.page(
        'Rice 042',
        filter: ProductSelectionFilter(
          dimension: SelectionDimension.weight,
          unit: 'kg',
          minimumSizeMilli: 1000,
          maximumSizeMilli: 1000,
        ),
      );
      expect(ons.items.single.id, id(42));
    },
  );
  test(
    'filters bind cursor and do not affect exact barcode scan or the basket',
    () async {
      final before = await db.read((sql) => sql.query('cart_drafts'));
      final filter = ProductSelectionFilter(supplierId: id(900));
      final first = await search.page('Rice', filter: filter, pageSize: 5);
      expect(first.nextCursor, isNotNull);
      await expectLater(
        search.page(
          'Rice',
          filter: ProductSelectionFilter(categoryId: id(910)),
          after: first.nextCursor,
        ),
        throwsA(error('m3DraftChanged')),
      );
      final outside = await search.scan('BAR-42');
      expect(outside.id, id(42));
      expect(await db.read((sql) => sql.query('cart_drafts')), before);
    },
  );
  test(
    'archived choices fail explicitly and master changes invalidate cursors',
    () async {
      final filter = ProductSelectionFilter(supplierId: id(900));
      final first = await search.page('Rice', filter: filter, pageSize: 5);
      await db.transaction(
        (sql) => sql.update(
          'suppliers',
          {'name': 'North updated', 'normalized_name': 'north updated'},
          where: 'id=?',
          whereArgs: [fixtureId(900)],
        ),
      );
      await expectLater(
        search.page('Rice', filter: filter, after: first.nextCursor),
        throwsA(error('m3DraftChanged')),
      );
      await db.transaction(
        (sql) => sql.update(
          'suppliers',
          {'is_deleted': 1},
          where: 'id=?',
          whereArgs: [fixtureId(900)],
        ),
      );
      await expectLater(
        search.page('Rice', filter: filter),
        throwsA(error('selectionMasterUnavailable')),
      );
    },
  );
  test('bounded master lookup, stable IDs and old option cursors', () async {
    await db.transaction((sql) async {
      for (var n = 0; n < 60; n++) {
        await sql.insert('suppliers', {
          'id': fixtureId(1000 + n),
          'name': 'Vendor $n',
          'normalized_name': 'vendor ${n.toString().padLeft(3, '0')}',
          'created_at': 1,
        });
      }
    });
    final page = await search.filterMasters('supplier', 'Vendor', null);
    expect(page['items'], hasLength(25));
    expect(page['after'], isNotNull);
    final second = await search.filterMasters(
      'supplier',
      'Vendor',
      page['after'] as Map<String, dynamic>,
    );
    expect(second['items'], hasLength(25));
    expect(
      (await search.filterMasters(
        'supplier',
        '',
        null,
        selectedId: fixtureId(900),
      ))['items'][0]['name'],
      'North',
    );
    await db.transaction(
      (sql) => sql.update(
        'suppliers',
        {'is_deleted': 1},
        where: 'id=?',
        whereArgs: [fixtureId(1001)],
      ),
    );
    await expectLater(
      search.filterMasters(
        'supplier',
        'Vendor',
        page['after'] as Map<String, dynamic>,
      ),
      throwsA(error('selectionOptionsChanged')),
    );
  });
  test(
    'selection expression indexes support the actual numeric predicates',
    () async {
      final clause = selectionWhere(
        ProductSelectionFilter(
          dimension: SelectionDimension.weight,
          unit: 'g',
          minimumSizeMilli: 1000,
        ),
      );
      final plan = await db.read(
        (sql) => sql.rawQuery(
          'EXPLAIN QUERY PLAN SELECT p.id FROM products p WHERE p.is_deleted=0 AND ${clause.sql}',
          clause.arguments,
        ),
      );
      expect(
        plan.map((row) => row['detail']).join(' '),
        contains('products_selection_size'),
      );
      expect(selectionDimensionSql(), contains('size_ons_milli'));
    },
  );
  test(
    'invalid, negative, reversed and cross-dimension ranges cannot form a filter',
    () {
      expect(
        () =>
            ProductSelectionFilter(minimumPriceMinor: -1, currencyCode: 'IDR'),
        throwsA(error('selectionInvalid')),
      );
      expect(
        () => ProductSelectionFilter(
          minimumPriceMinor: 20,
          maximumPriceMinor: 10,
          currencyCode: 'IDR',
        ),
        throwsA(error('selectionRangeInvalid')),
      );
      expect(
        () => ProductSelectionFilter(
          dimension: SelectionDimension.volume,
          unit: 'kg',
        ),
        throwsA(error('selectionInvalid')),
      );
      expect(ProductSelectionFilter.parseSize('0', 'en'), 0);
      expect(ProductSelectionFilter.parseSize('1,250', 'id'), 1250);
      expect(
        () => ProductSelectionFilter.parseSize('-1', 'en'),
        throwsA(isA<AppError>()),
      );
      expect(
        ProductSelectionFilter.fromJson(ProductSelectionFilter.none.toJson()),
        ProductSelectionFilter.none,
      );
    },
  );
}
