import 'dart:async';
import 'dart:convert';
import 'dart:ffi';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/application/product_search_service.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';

/// Measurements after the matched UI loop. These service timings exclude
/// render/debounce and never replace the visible Quick/Deep measurements.
Future<void> additionalSearchEvidence(
  AppServices app,
  EntityId soap,
  EntityId oil,
) async {
  final db = app.database;
  void emit(Map<String, Object> data) =>
      debugPrint('M584_EXTRA ${jsonEncode(data)}');
  await app.management.unlock('8417');
  await app.search.favoriteSelection((await app.cart.open()).id);
  for (final q in ['s', 'z', 'sa', 'sabun', 'xabun']) {
    final request = DeepSearchRequest(query: q);
    final w = Stopwatch()..start();
    final page = await app.search.deepPage(request);
    final pageUs = w.elapsedMicroseconds;
    expect(page.items, isNotEmpty);
    if (q.endsWith('abun')) expect(page.items.first.id, soap);
    final facetTimes = <int>[];
    for (final facet in CatalogFacet.values) {
      await app.search.deepFacet(request, facet);
      facetTimes.add(w.elapsedMicroseconds);
    }
    emit({
      'abi': Abi.current().toString(),
      'q': q,
      'pageUs': pageUs,
      'facetCumulativeUs': facetTimes,
    });
  }
  await app.management.unlock('8417');
  for (final q in ['s', 'z', 'sa', 'xabun']) {
    for (var i = 0; i < 6; i++) {
      for (final popular
          in (q.length == 1
              ? (i.isEven ? [true, false] : [false, true])
              : [false])) {
        final w = Stopwatch()..start();
        final page = await app.inventory.warehousePage(
          WarehouseFilter(namePrefix: q),
          null,
          adaptiveSearch: true,
          suggestions: true,
          rankLiveSuggestions: popular,
          pageSize: 16,
        );
        expect(page.items, isNotEmpty);
        emit({
          'warehouse': q,
          'sample': i,
          'rank': popular,
          'us': w.elapsedMicroseconds,
          'rows': page.items.length,
        });
      }
    }
  }
  // Populate ledger facts only in this disposable database. The search cache
  // must include all 30 days, with no fake clock or artificial refresh delay.
  final now = DateTime.now().millisecondsSinceEpoch;
  String key(int i) =>
      '58410000-0000-4000-8000-${i.toString().padLeft(12, '0')}';
  for (var start = 0; start < 3000; start += 100) {
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (var i = start; i < start + 100; i++) {
        final at = now - 1000 - i * 850000;
        final draft = key(i + 10000), sale = key(i);
        batch.insert('cart_drafts', {
          'id': draft,
          'created_at': at,
          'updated_at': at,
        });
        batch.insert('sale_transactions', {
          'id': sale,
          'draft_id': draft,
          'checkout_key': 'm584-$i',
          'created_at': at,
          'total_rupiah': 3500,
          'cost_micros': 1000000000,
        });
        batch.update(
          'cart_drafts',
          {'state': 'completed', 'completed_sale_transaction_id': sale},
          where: 'id=?',
          whereArgs: [draft],
        );
        batch.insert('sale_transaction_items', {
          'id': key(i + 20000),
          'sale_transaction_id': sale,
          'product_id': i % 5 == 0 ? soap.value : oil.value,
          'product_name_snapshot': i % 5 == 0 ? 'Sabun' : 'Minyak Sania',
          'sku_snapshot': 'BENCH',
          'quantity': 1,
          'unit_price_rupiah': 3500,
          'total_rupiah': 3500,
          'cost_micros': 1000000000,
        });
      }
      await batch.apply(noResult: true);
    });
  }
  final sw = Stopwatch()..start();
  final started = Completer<void>();
  var cleared = 0, built = 0;
  final service = ProductSearchService(
    db,
    app.search.store,
    testStage: (name) async {
      if (name == 'popularity-cleared') {
        cleared = sw.elapsedMicroseconds;
        started.complete();
      }
      if (name == 'popularity-built') built = sw.elapsedMicroseconds;
    },
  );
  final refresh = service.refreshPopularityWhenIdle();
  await started.future.timeout(const Duration(seconds: 20));
  final issued = sw.elapsedMicroseconds;
  final scan = app.search.scan('00584001');
  final query = service.page('s', order: ProductSearchOrder.adaptive);
  await refresh;
  final finished = sw.elapsedMicroseconds;
  expect((await scan).id, soap);
  final scanned = sw.elapsedMicroseconds;
  expect((await query).items.first.id, oil);
  final ranked = sw.elapsedMicroseconds;
  final count = await db.read(
    (sql) async =>
        (await sql.rawQuery(
              'SELECT sum(receipts) AS n FROM cashier_product_popularity',
            )).single['n']
            as int,
  );
  emit({
    'history': count,
    'clearedUs': cleared,
    'issuedUs': issued,
    'builtUs': built,
    'finishedUs': finished,
    'scannedUs': scanned,
    'rankedUs': ranked,
  });
  expect(count, greaterThanOrEqualTo(3000));
  expect(issued, lessThan(built));
}
