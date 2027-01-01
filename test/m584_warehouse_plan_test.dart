import 'dart:io';
import 'dart:convert';
import 'package:kasir_app/features/inventory/application/warehouse_query.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/data/repositories/query_support.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/repositories/adaptive_product_query.dart';
import 'support/database_contract_suite.dart' show productRow;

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
              if (typo != null) 'short': typo,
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
}
