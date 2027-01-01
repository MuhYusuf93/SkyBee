import 'dart:io';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'dart:convert';
import 'package:kasir_app/features/inventory/application/warehouse_query.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/data/repositories/query_support.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/repositories/adaptive_product_query.dart';
import 'support/database_contract_suite.dart' show fixtureId, productRow;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'M584 warehouse scope, shortlist and verified top K on 10002 rows',
    () async {
      final dir = await Directory.systemTemp.createTemp('m584_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/m5_regression_12345678_1.db',
      );
      try {
        await db.transaction((sql) async {
          for (int start = 0; start < 10002; start += 500) {
            final b = sql.batch();
            for (int i = start; i < start + 500 && i < 10002; i++) {
              final name = i == 0
                  ? 'Sabun'
                  : i == 1
                  ? 'Minyak Sania'
                  : i == 2
                  ? 'Zaitun'
                  : '${['Sirup', 'Sereal', 'Deterjen', 'Kopi', 'Air', 'Beras', 'Teh', 'Roti', 'Gula', 'Pasta'][i % 10]} Display $i';
              final row = productRow(
                100 + i,
                name,
                barcode: '584${i.toString().padLeft(8, '0')}',
              );
              b.insert('products', row);
              if (i > 2 && i % 13 == 0) {
                b.insert('product_aliases', {
                  'product_id': row['id'],
                  'normalized_alias': 'market choice $i',
                });
              }
            }
            await b.apply(noResult: true);
          }
        });
        await db.read((sql) async {
          for (final q in ['sabun', 'xabun', 's', 'z', 'sa']) {
            final match = AdaptiveProductQuery(
              q,
              groupMetadata: true,
              groupAliases: true,
              unitContext: UnitSearchContext.purchase,
            );
            final typo = match.typoCandidates(
              'eligible',
              100,
              unrestrictedActive: true,
            );
            final ids = match.activeWordIds(
              typoTable: typo == null ? null : 'search_typos',
            )!;
            final seeds = SqlQuery(
              "${typo == null ? '' : 'WITH search_typos AS (${typo.sql}) '}${ids.sql}",
              [...?typo?.arguments, ...ids.arguments],
            );
            final filter = WarehouseFilter(
              namePrefix: q,
              sort: WarehouseSort.name,
              descending: false,
            );
            SqlQuery build(bool current) => warehouseQuery(
              filter,
              null,
              '2027-01-02',
              12,
              adaptiveSearch: true,
              suggestions: true,
              managedSuggestions: q.length == 1,
              groupMetadata: true,
              groupAliases: true,
              includeUnits: true,
              typoLimit: 100,
              hasManagedTime: current,
            );
            List<Map<String, Object?>>? original;
            for (final entry in {
              'full': build(false),
              'short': ?typo,
              'ids': seeds,
              'current': build(true),
            }.entries) {
              final stmt = entry.value;
              final plan = await sql.rawQuery(
                'EXPLAIN QUERY PLAN ${stmt.sql}',
                stmt.arguments,
              );
              final timer = Stopwatch()..start();
              final rows = await sql.rawQuery(stmt.sql, stmt.arguments);
              final us = timer.elapsedMicroseconds;
              if (entry.key == 'full') original = rows;
              if (entry.key == 'current') {
                expect(rows, original);
                if (q.endsWith('abun')) {
                  // Ensure one source even when a row qualifies both ways.
                  expect(stmt.sql, contains('MAX(can_correct)'));
                }
                if (q.endsWith('abun')) expect(rows, hasLength(1));
              }
              debugPrint(
                'M584_PROFILE ${jsonEncode({'q': q, 'path': entry.key, 'us': us, 'count': rows.length, 'plan': plan.map((r) => r['detail']).toList()})}',
                wrapWidth: null,
              );
            }
          }
        });
      } finally {
        await db.close();
        await databaseFactoryFfi.deleteDatabase(db.databasePath);
        await dir.delete();
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
  test(
    'M584 complete warehouse ordering agrees with scoped full scorer',
    () async {
      final dir = await Directory.systemTemp.createTemp('m584_diff_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/m5_regression_12345678_2.db',
      );
      try {
        await db.transaction((sql) async {
          await sql.update('store_feature_policy', {
            'packaging_visible': 1,
            'product_groups_enabled': 1,
          });
          await sql.insert('categories', {
            'id': fixtureId(501),
            'name': 'Mandi',
            'normalized_name': 'mandi',
            'created_at': 1,
          });
          await sql.insert('product_groups', {
            'id': fixtureId(502),
            'name': 'Parfum',
          });
          await sql.insert('product_group_variants', {
            'id': fixtureId(503),
            'group_id': fixtureId(502),
            'label': 'Melati',
            'normalized_label': 'melati',
          });
          for (var i = 1; i <= 96; i++) {
            final name = i <= 6
                ? [
                    'Sabun',
                    'Kotak',
                    'Biru',
                    'Putih',
                    'Busa',
                    'Sari Anggur Bali Usaha Nasional',
                  ][i - 1]
                : i == 7
                ? 'Sabun-susu'
                : i == 8
                ? 'Téh'
                : i == 9
                ? 'Sa bun'
                : 'Sabun mandi $i';
            await sql.insert('products', {
              ...productRow(
                i,
                name,
                barcode: i == 2
                    ? 'xabun'
                    : i == 6
                    ? '0000123'
                    : null,
              ),
              if (i == 3) 'sku': 'MERAH',
              if (i == 4) 'category_id': fixtureId(501),
              if (i == 5) ...{
                'product_group_id': fixtureId(502),
                'product_group_variant_id': fixtureId(503),
              },
              'last_warehouse_managed_at': i % 3 == 0 ? null : i ~/ 2,
              'is_deleted': i % 11 == 0 ? 1 : 0,
            });
          }
          await sql.insert('product_units', {
            'id': fixtureId(504),
            'product_id': fixtureId(3),
            'label': 'Paket',
            'alias': 'balut',
            'factor': 4,
            'barcode': 'SATU',
            'purchase_enabled': 1,
            'sale_enabled': 0,
          });
          await sql.insert('product_aliases', {
            'product_id': fixtureId(4),
            'normalized_alias': 'bersih',
          });
          Future<void> compare(
            WarehouseFilter filter, {
            int limit = 100,
            int page = 100,
            bool fast = false,
          }) async {
            SqlQuery make(bool current) => warehouseQuery(
              filter,
              null,
              '2027-01-02',
              page,
              adaptiveSearch: true,
              suggestions: true,
              managedSuggestions: filter.namePrefix.length == 1,
              groupMetadata: true,
              groupAliases: true,
              includeUnits: true,
              typoLimit: limit,
              hasManagedTime: current,
            );
            final a = make(false), b = make(true);
            expect(
              b.sql.contains('seeds CROSS JOIN'),
              fast,
              reason: filter.rawQuery,
            );
            final expected = await sql.rawQuery(a.sql, a.arguments);
            final actual = await sql.rawQuery(b.sql, b.arguments);
            expect(
              actual,
              expected,
              reason: '${filter.rawQuery} budget=$limit',
            );
            if (fast &&
                [
                  'MERAH',
                  'SATU',
                  'paket',
                  'balut',
                  'parfum',
                  'melati',
                  'bersih',
                  'mandi',
                  'xabun',
                ].contains(filter.rawQuery)) {
              expect(actual, isNotEmpty, reason: filter.rawQuery);
            }
            if (filter.rawQuery == 'xabun' && fast) {
              expect(actual.first['id'], fixtureId(2));
            }
            if (filter.rawQuery == 'sabun' && fast) {
              expect(actual.length, greaterThan(12));
            }
          }

          for (final q in [
            's',
            'sa',
            'sab',
            'téh',
            '0000123',
            'sabun paket',
            'sabun mandi',
            'SBP1${fixtureId(1)}',
            'abcdefghijklmnopqrs',
          ]) {
            await compare(WarehouseFilter(namePrefix: q));
          }
          for (final q in [
            'sabun',
            'sabu',
            'aabun',
            'wabun',
            'dabun',
            'xabun',
            'zabun',
            'eabun',
            'qabun',
            'sbaun',
            'sabbun',
            'sabn',
            'jabun',
            'mabun',
            'xabn',
            'xqbun',
            'sabunsusu',
            'MERAH',
            'SATU',
            'paket',
            'balut',
            'parfum',
            'melati',
            'bersih',
            'mandi',
            'abcdefghijklmnopqr',
          ]) {
            for (final n in [3, 100]) {
              await compare(
                WarehouseFilter(namePrefix: q),
                limit: n,
                fast: true,
              );
            }
          }
          for (final f in [
            WarehouseFilter(namePrefix: 'sabun', isDeleted: true),
            WarehouseFilter(
              namePrefix: 'sabun',
              categoryId: EntityId(fixtureId(501)),
            ),
            WarehouseFilter(
              namePrefix: 'sabun',
              shelfId: EntityId(fixtureId(501)),
            ),
            WarehouseFilter(
              namePrefix: 'sabun',
              supplierId: EntityId(fixtureId(501)),
            ),
            WarehouseFilter(
              namePrefix: 'sabun',
              selection: ProductSelectionFilter(
                categoryId: EntityId(fixtureId(501)),
              ),
            ),
            for (final stock in WarehouseStockFilter.values.skip(1))
              WarehouseFilter(namePrefix: 'sabun', stock: stock),
          ]) {
            await compare(f);
          }
          await compare(WarehouseFilter(namePrefix: 'sabun'), limit: 0);
          await compare(
            WarehouseFilter(namePrefix: 'xabun'),
            page: 12,
            fast: true,
          );
        });
      } finally {
        await db.close();
        await databaseFactoryFfi.deleteDatabase(db.databasePath);
        await dir.delete();
      }
    },
  );
}
