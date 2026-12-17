import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_export.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

const _selection = 'm511-synthetic-web-flow';
const _carton = '000511024';
const _pack = '000511006';
const _base = '000511001';
const _phrase = 'synthetic restore fixture only';
const _store = 'SYNTHETIC M511 WEB';

/// Standalone browser fixture. The restore reloads the page using a separate
/// IndexedDB namespace and the new slot is checked after startup.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M511_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: _selection),
  );
  final path = WorkspaceBackup.activeDatabase(_selection);
  final database = DatabaseCoordinator(factory: factory, databasePath: path);
  final app = AppServices(database);
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.11 Web fixture'))));
  try {
    await WorkspaceBackup.verifyActiveDatabase(factory, _selection);
    if (WorkspaceBackup.hasSelection(_selection)) {
      await app.management.unlock('0001');
      final product = (await app.inventory.lookupCode(_carton))!;
      _check(
        product.quantity == 115 && product.units.length == 2,
        'restored SKU',
      );
      final facts = await database.read((db) async {
        await DatabaseValidation.integrity(db);
        final receipt = await db.query(
          'stock_receipt_items',
          where: 'product_unit_id IS NOT NULL',
        );
        final sale = (await db.query('sale_transaction_items')).single;
        return {
          'restoredQuantity': product.quantity,
          'receiptBaseQuantity': receipt.single['quantity'],
          'saleBaseQuantity': sale['quantity'],
          'saleUnits': product.units.length,
        };
      });
      _check(facts['receiptBaseQuantity'] == 24, 'restored receipt');
      _check(facts['saleBaseQuantity'] == 33, 'restored sale');
      debugPrint('M511_WEB_RESTORED ${jsonEncode(facts)}');
      return;
    }

    await app.management.configure(_store, '0001', '0001');
    await app.management.unlock('0001');
    CostAmount cost(int amount) => CostAmount.fromRupiah(Rupiah(amount));
    final product = await app.inventory.create(
      ProductInput(
        name: 'Synthetic Web Water',
        baseUnit: 'Bottle',
        sku: 'WEB-WATER',
        barcode: _base,
        sellingPrice: Rupiah(3000),
        units: [
          ProductUnitInput(
            label: 'Carton',
            factor: 24,
            barcode: _carton,
            price: Rupiah(60000),
          ),
          ProductUnitInput(
            label: 'Pack',
            factor: 6,
            barcode: _pack,
            price: Rupiah(16000),
          ),
        ],
      ),
      initialQuantity: 124,
      unitCost: cost(1000),
    );
    var receipt = await app.inventory.createReceiptDraft();
    receipt = await app.inventory.scanReceiptDraft(
      receipt.id,
      receipt.revision,
      _carton,
    );
    final line = receipt.lines.single;
    _check(line.input.quantityBase == 24, 'receipt unit');
    receipt = await app.inventory.updateReceiptDraftLine(
      receipt.id,
      receipt.revision,
      line.id,
      input: line.input,
      cost: cost(24000),
    );
    await app.inventory.confirmReceiptDraft(receipt.id, receipt.revision);
    var cart = await app.cart.open();
    for (final code in [_carton, _pack, _base, _base, _base]) {
      final match = await app.search.scan(code);
      cart = await app.cart.add(
        cart.id,
        match.id,
        selectedUnit: match.scannedUnit,
      );
    }
    _check(
      cart.lines.single.quantity == 33 && cart.total.amountMinor == 85000,
      'mixed cart',
    );
    final sale = await app.checkout.submit(
      cart.id,
      cart.revision,
      const CheckoutInput(),
    );
    _check(sale.total.amountMinor == 85000, 'mixed checkout');
    _check(
      (await app.inventory.detail(product)).quantity == 115,
      'physical stock',
    );

    final target = DatabaseCoordinator(
      factory: factory,
      databasePath: 'm511-catalog-target.db',
    );
    try {
      final other = AppServices(target);
      await other.management.configure(
        'SYNTHETIC M511 WEB TARGET',
        '0002',
        '0002',
      );
      await other.management.unlock('0002');
      final file = await app.catalogExport.create(
        CatalogData.products,
        CatalogFileFormat.csv,
        'en',
      );
      final sheet = CatalogMapping.decode(file.bytes).sheets.single;
      final header = sheet.rows.first;
      final plan = await other.inventory.previewCatalog(
        data: CatalogData.products,
        sheet: sheet,
        header: header,
        mapping: CatalogMapping.suggest(
          CatalogData.products,
          header,
          sheet.rows.skip(1),
        ),
        options: const CatalogImportOptions(confirmEmptyStock: true),
        delimited: true,
      );
      _check(await other.inventory.postCatalog(plan) == 1, 'catalog import');
      final copied = (await other.inventory.lookupCode(_carton))!;
      _check(
        copied.quantity == 0 &&
            copied.units.length == 2 &&
            copied.baseUnit == 'Bottle',
        'catalog round trip',
      );
    } finally {
      await target.close();
    }

    final backup = WorkspaceBackup(
      factory,
      app.management,
      selectionKey: _selection,
    );
    final archive = await backup.create(_phrase);
    await app.management.reauthenticate('0001', 'restore');
    debugPrint(
      'M511_WEB_FLOW ${jsonEncode({'saleTotal': sale.total.amountMinor, 'receiptBaseQuantity': 24, 'saleBaseQuantity': 33, 'csvRoundTrip': true})}',
    );
    await backup.restore(
      archive.bytes,
      _phrase,
      confirm: (store) async => store == _store,
    );
  } catch (error, stack) {
    debugPrint('M511_WEB_FAILED $error\n$stack');
    rethrow;
  } finally {
    await database.close();
  }
}

void _check(bool ok, String fact) {
  if (!ok) throw StateError(fact);
}
