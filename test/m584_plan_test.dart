import 'dart:io';
import 'package:kasir_app/data/repositories/query_support.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/repositories/adaptive_product_query.dart';
import 'package:kasir_app/data/repositories/deep_catalog_query.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/cashier/application/product_search_queries.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'support/database_contract_suite.dart' show productRow;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'M584 global ranking uses narrow candidate indexes and bounded verification',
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
            final d = DeepCatalogQuery(
              DeepSearchRequest(query: q),
              groupAliases: true,
              unitContext: UnitSearchContext.sale,
            );
            final m = d.matches(materializeRanking: true);
            final ids = AdaptiveProductQuery(
              q,
              groupMetadata: true,
              groupAliases: true,
              unitContext: UnitSearchContext.sale,
            ).activeWordIds()!;
            final count = (await sql.rawQuery(
              'SELECT count(*) AS n FROM (${ids.sql})',
              ids.arguments,
            )).single['n'];
            debugPrint('M584_PLAN $q candidates=$count');
            final statements = <String, SqlQuery>{
              'deep': m,
              'short': d.matches(shortlistOnly: true),
              'strong': d.matches(includeWeakMatches: false, stagedRanks: true),
              for (final kind in ['quick', 'fallback', 'index'])
                kind: pagedProductSearchQuery(
                  q,
                  '2027-01-02',
                  ProductSearchOrder.adaptive,
                  null,
                  12,
                  reserveStock: true,
                  groupMetadata: true,
                  groupAliases: true,
                  includeUnits: true,
                  typo: kind == 'fallback',
                  shortlistOnly: kind == 'fallback',
                  indexedFirst: kind == 'index',
                  rankByPopularity: q.length == 1,
                ),
            };
            for (final e in statements.entries) {
              final String s =
                  e.value.sql +
                  (e.key == 'deep' || e.key == 'strong'
                      ? ' SELECT id,deep_relevance FROM deep_matches LIMIT 25'
                      : '');
              final List<Object?> args = e.value.arguments;
              final plan = await sql.rawQuery('EXPLAIN QUERY PLAN $s', args);
              final steps = plan.map((r) => r['detail'].toString()).toList();
              if (['deep', 'strong', 'quick'].contains(e.key)) {
                expect(
                  steps.any(
                    (v) => v.contains('COVERING INDEX products_catalog'),
                  ),
                  isTrue,
                );
                expect(
                  steps.any((v) => v.contains('products_group_browse')),
                  isTrue,
                );
              }
              final rows = await sql.rawQuery(s, args);
              if (e.key == 'short') {
                expect(rows.length, {'sabun': 3, 'xabun': 2}[q] ?? 0);
              }
              if (e.key == 'deep' && q.endsWith('abun')) expect(rows.length, 1);
              if (e.key == 'strong' && q == 'xabun') expect(rows, isEmpty);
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
