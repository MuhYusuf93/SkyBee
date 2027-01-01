import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/warehouse_filter.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

/// Local Chromium smoke test. Each run uses a separate synthetic origin/DB.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M584_WEB_FIXTURE')) {
    throw StateError('Isolated browser fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: 'm584-search-test'),
  );
  final db = DatabaseCoordinator(
    factory: factory,
    databasePath: 'm584-${DateTime.now().microsecondsSinceEpoch}.db',
  );
  final app = AppServices(db);
  var stage = 'setup';
  Map<String, Object?> result;
  try {
    await app.management.configure('Synthetic search', '8417', '8417');
    await app.management.unlock('8417');
    Future<EntityId> product(String name, String barcode) =>
        app.inventory.create(
          ProductInput(
            name: name,
            barcode: barcode,
            sellingPrice: Rupiah(2500),
          ),
          initialQuantity: 8,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
    final soap = await product('Sabun', '00058401');
    final oil = await product('Minyak Sania', '00058402');
    final draft = await app.cart.open();
    final sale = await app.cart.add(draft.id, oil);
    await app.checkout.submit(
      sale.id,
      sale.revision,
      CheckoutInput(
        cash: true,
        tender: sale.total,
        tenderRaw: '${sale.total.amountMinor}',
      ),
    );
    await app.cart.next(draft.id);
    stage = 'cache';
    await app.search.refreshPopularityWhenIdle();
    Future<List<EntityId>> quick(String q) async => (await app.search.page(
      q,
      order: ProductSearchOrder.adaptive,
      indexedFirst: true,
      continueOnIndexMiss: true,
      includeTypos: false,
      fallbackToTypos: true,
    )).items.map((item) => item.id).toList();
    if ((await quick('s')).first != oil || (await quick('sa')).first != soap) {
      throw StateError('Incorrect one-letter/ordinary ordering');
    }
    stage = 'deep';
    final page = await app.search.deepPage(
      DeepSearchRequest(query: 's'),
      pageSize: 1,
    );
    final next = await app.search.deepPage(
      DeepSearchRequest(query: 's'),
      pageSize: 1,
      after: page.nextCursor,
    );
    if (page.items.single.id != oil || next.items.single.id != soap) {
      throw StateError('Incorrect Deep order or cursor');
    }
    stage = 'warehouse';
    final warehouse = await app.inventory.warehousePage(
      WarehouseFilter(namePrefix: 'Xabun'),
      null,
      adaptiveSearch: true,
    );
    if (warehouse.items.single.id != soap ||
        (await quick('Jabun')).isNotEmpty ||
        (await quick('Xabun')).single != soap ||
        (await app.search.scan('00058401')).id != soap) {
      throw StateError('Incorrect typo or exact-code handling');
    }
    stage = 'managed';
    await app.inventory.receive(
      soap,
      1,
      CostAmount.fromRupiah(Rupiah(1000)),
      operationKey: 'public-web-managed',
    );
    final ordered = await app.inventory.warehousePage(
      WarehouseFilter(sort: WarehouseSort.modified),
      null,
    );
    if (ordered.items.first.id != soap || ordered.items.last.id != oil) {
      throw StateError('Incorrect warehouse management order');
    }
    stage = 'settings';
    final settings = SettingsSearchIndex();
    bool available(SettingEntry entry) =>
        entry.available((schema: db.schemaVersion, web: true));
    if (!settings
            .search('font szie', available)
            .any((entry) => entry.id == 'devices.font') ||
        settings
            .search('fpnt szie', available)
            .any((entry) => entry.id == 'devices.font')) {
      throw StateError('Incorrect Settings correction budget');
    }
    result = {'pass': true, 'schema': db.schemaVersion, 'stage': 'complete'};
  } on Object catch (error) {
    result = {
      'pass': false,
      'stage': stage,
      'error': error.runtimeType.toString(),
    };
  } finally {
    await db.close();
  }
  final report = web.document.createElement('pre');
  report.id = 'm584-result';
  report.textContent = jsonEncode(result);
  web.document.body!.append(report);
  debugPrint('M584_WEB_RESULT ${jsonEncode(result)}');
}
