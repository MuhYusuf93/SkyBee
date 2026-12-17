import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_export.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/pricing/application/pricing_restore_validation.dart';
import 'package:kasir_app/features/pricing/domain/pricing_sale_facts.dart';
import 'package:kasir_app/features/printer/application/receipt_layout.dart';
import 'package:kasir_app/features/printer/application/receipt_pdf.dart';
import 'package:kasir_app/features/printer/application/receipt_snapshots.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:kasir_app/features/inventory/application/stocktake_validation.dart';
import 'package:sqflite/sqflite.dart';

Future<Map<String, Object?>> m511UnitsFixture(
  Directory root,
  DatabaseCoordinator Function(String path, int version) coordinator, {
  KasirPlatform platform = const KasirPlatform(),
  bool measureScans = false,
  bool verifyReceiptRendering = false,
  bool legacyArchiveOnly = false,
  Future<Map<String, Object?>> Function(
    AppServices source,
    EntityId product, {
    required bool legacy,
  })?
  verifyBackup,
}) async {
  final fixture = await root.createTemp('m511_units_');
  final path = '${fixture.path}/fixture.db';
  var database = coordinator(path, 67);
  CostAmount cost(int value) => CostAmount.fromRupiah(Rupiah(value));
  const cartonCode = '00009876';
  const packCode = '00001234';
  const baseCode = '00003210';
  final scanTimes = <String, Object?>{};
  Future<void> sample(
    AppServices app,
    String name,
    String code,
    int units,
  ) async {
    if (!measureScans) return;
    var cart = await app.cart.open();
    final measured = <int>[];
    for (var attempt = 0; attempt <= 20; attempt++) {
      final timer = Stopwatch()..start();
      final match = await app.search.scan(code);
      cart = await app.cart.add(
        cart.id,
        match.id,
        selectedUnit: match.scannedUnit,
      );
      timer.stop();
      expect(cart.lines.single.quantity, units * (attempt + 1));
      if (attempt > 0) measured.add(timer.elapsedMicroseconds);
    }
    await app.cart.remove(cart.id);
    measured.sort();
    scanTimes[name] = [
      measured.length,
      (measured[9] + measured[10]) ~/ 2,
      measured[18],
      measured.last,
    ];
  }

  try {
    var app = AppServices(database, backupPlatform: platform);
    await app.management.configure('SYNTHETIC MULTI UNIT', '0001', '0001');
    await app.management.unlock('0001');
    final legacy = await app.inventory.create(
      ProductInput(
        name: 'Legacy Case',
        sku: 'LEGACY',
        barcode: '00123',
        sellingPrice: Rupiah(3000),
        packLabel: 'Old Box',
        packSize: 12,
      ),
      initialPurchase: StockPurchase(
        StockInput(
          2,
          unit: StockInputUnit.pack,
          packLabel: 'Old Box',
          packSize: 12,
        ),
        cost(12000),
      ),
    );
    final plain = await app.inventory.create(
      ProductInput(name: 'Plain', sku: 'PLAIN', sellingPrice: Rupiah(3000)),
      initialQuantity: 0,
    );
    final old = await app.inventory.detail(legacy);
    final historical = await database.read(
      (db) => db.rawQuery('''SELECT id,
      product_id,quantity,total_cost_micros,pack_size_snapshot,pack_label_snapshot
      FROM stock_receipt_items'''),
    );
    final legacyBackup = await verifyBackup?.call(app, legacy, legacy: true);
    if (legacyArchiveOnly) {
      expect(legacyBackup, isNotNull);
      return {'schema': 68, 'v67ArchiveModes': legacyBackup};
    }
    await sample(app, 'v67Base', '00123', 1);
    await database.close();
    database = coordinator(path, 68);
    app = AppServices(database, backupPlatform: platform);
    await app.management.unlock('0001');
    final migrated = await app.inventory.detail(legacy);
    expect(migrated.row, containsPair('stock_quantity', old.quantity));
    expect(migrated.valueMicros, old.valueMicros);
    expect(migrated.barcode, '00123');
    final unit = migrated.units.single;
    expect(unit.id, legacy);
    expect(
      (unit.label, unit.factor, unit.purchase, unit.sale),
      ('Old Box', 12, true, false),
    );
    expect(unit.barcode, isNull);
    expect(unit.priceMinor, isNull);
    expect((await app.inventory.detail(plain)).units, isEmpty);
    await sample(app, 'v68LegacyBase', '00123', 1);
    expect(
      await database.read(
        (db) => db.rawQuery('''SELECT id,
      product_id,quantity,total_cost_micros,pack_size_snapshot,pack_label_snapshot
      FROM stock_receipt_items'''),
      ),
      historical,
    );

    ProductInput water({List<ProductUnitInput> units = const []}) =>
        ProductInput(
          name: 'Fixture Water',
          sku: 'WATER',
          barcode: baseCode,
          baseUnit: 'Bottle',
          sellingPrice: Rupiah(3000),
          expiryEnabled: true,
          units: units,
        );
    final waterId = await app.inventory.create(
      water(
        units: [
          ProductUnitInput(
            label: 'Carton',
            alias: 'Dus',
            factor: 24,
            price: Rupiah(60000),
            barcode: cartonCode,
          ),
          ProductUnitInput(
            label: 'Pack',
            factor: 6,
            barcode: packCode,
            price: Rupiah(16000),
          ),
        ],
      ),
      initialParts: [
        StockAcquisitionPart(
          StockInput(
            5,
            unit: StockInputUnit.pack,
            packSize: 24,
            packLabel: 'Carton',
          ),
          cost(24000),
          requireConfigured: true,
        ),
        StockAcquisitionPart(
          StockInput(
            3,
            unit: StockInputUnit.pack,
            packSize: 6,
            packLabel: 'Pack',
          ),
          cost(6000),
          requireConfigured: true,
        ),
        StockAcquisitionPart(StockInput(7), cost(1000)),
      ],
    );
    final detail = await app.inventory.detail(waterId);
    expect(detail.baseUnit, 'Bottle');
    expect(detail.units.length, 2);
    expect(detail.quantity, 145);
    expect(detail.valueMicros, 145000000000);
    final query = await app.search.page(
      'fixture water dus',
      order: ProductSearchOrder.adaptive,
    );
    expect(query.items.single.id, waterId);
    final firstPaint = await app.search.page(
      'fixture water dus',
      order: ProductSearchOrder.adaptive,
      indexedFirst: true,
    );
    expect(firstPaint.items.single.id, waterId);
    final filtered = await app.search.page(
      '',
      order: ProductSearchOrder.adaptive,
      filter: ProductSelectionFilter(
        packagingName: 'carton',
        packagingUse: UnitSelectionUse.sale,
        currencyCode: 'IDR',
        minimumPriceMinor: 59000,
        maximumPriceMinor: 61000,
        pricePerPackaging: true,
      ),
    );
    expect(filtered.items.single.id, waterId);
    expect((await app.inventory.lookupCode(cartonCode))!.id, waterId);
    expect((await app.inventory.lookupCode(baseCode))!.id, waterId);
    await sample(app, 'v68Base', baseCode, 1);
    await sample(app, 'v68Pack', packCode, 6);
    await expectLater(
      app.inventory.create(
        ProductInput(
          name: 'Collision',
          sku: cartonCode,
          sellingPrice: Rupiah(3000),
        ),
        initialQuantity: 0,
      ),
      throwsA(isA<AppError>()),
    );

    var draft = await app.inventory.createReceiptDraft();
    draft = await app.inventory.scanReceiptDraft(
      draft.id,
      draft.revision,
      cartonCode,
    );
    draft = await app.inventory.scanReceiptDraft(
      draft.id,
      draft.revision,
      packCode,
    );
    draft = await app.inventory.scanReceiptDraft(
      draft.id,
      draft.revision,
      baseCode,
    );
    expect(draft.lines.map((line) => line.input.quantityBase), [24, 6, 1]);
    final quantities = [10, 2, 5], costs = [48000, 13000, 2300];
    final expiry = CalendarDate('2099-11-15');
    for (var i = 0; i < quantities.length; i++) {
      final line = draft.lines[i];
      draft = await app.inventory.updateReceiptDraftLine(
        draft.id,
        draft.revision,
        line.id,
        input: line.input.withCount(quantities[i]),
        cost: cost(costs[i]),
        expiry: i == 0 ? expiry : null,
      );
    }
    expect(draft.totalMicros, BigInt.from(517500000000));
    expect((await app.inventory.detail(waterId)).quantity, 145);
    final receipt = await app.inventory.confirmReceiptDraft(
      draft.id,
      draft.revision,
    );
    expect(
      await app.inventory.confirmReceiptDraft(draft.id, draft.revision),
      receipt,
    );
    final received = await app.inventory.detail(waterId);
    expect(received.quantity, 402);
    expect(received.valueMicros, 662500000000);
    final carton = detail.units.singleWhere(
      (unit) => unit.barcode == cartonCode,
    );
    final baseScan = await app.search.scan(baseCode);
    expect(baseScan.scannedUnit, isNull);
    final cartonScan = await app.search.scan(cartonCode);
    final packScan = await app.search.scan(packCode);
    expect(cartonScan.scannedUnit!.id, carton.id);
    var cart = await app.cart.open();
    cart = await app.cart.add(
      cart.id,
      waterId,
      selectedUnit: cartonScan.scannedUnit,
    );
    cart = await app.cart.add(
      cart.id,
      waterId,
      selectedUnit: packScan.scannedUnit,
    );
    cart = await app.cart.add(
      cart.id,
      waterId,
      selectedUnit: packScan.scannedUnit,
    );
    cart = await app.cart.add(cart.id, waterId, units: 3);
    expect(cart.lines.single.quantity, 39);
    expect(cart.lines.single.baseCount, 3);
    expect(cart.total.amountMinor, 101000);
    expect(
      (await app.cart.open()).lines.single.unitSelections.map(
        (part) => part.count,
      ),
      unorderedEquals([1, 2]),
    );
    final sale = await app.checkout.submit(
      cart.id,
      cart.revision,
      const CheckoutInput(),
    );
    expect(
      (await app.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      )).id,
      sale.id,
    );
    expect((await app.inventory.detail(waterId)).quantity, 363);
    final census = await app.inventory.create(
      ProductInput(
        name: 'Census',
        sellingPrice: Rupiah(3000),
        units: const [
          ProductUnitInput(label: 'Case', factor: 24),
          ProductUnitInput(label: 'Pack', factor: 6),
        ],
      ),
      initialQuantity: 145,
      unitCost: cost(1500),
    );
    final censusUnits = (await app.inventory.detail(census)).units;
    var stocktake = await app.inventory.createStocktake();
    stocktake = await app.inventory.includeStocktakeProduct(
      stocktake.id,
      stocktake.revision,
      census,
    );
    final observation = (await app.inventory.stocktakeObservations(
      stocktake.lines.single.id,
    )).items.single;
    final components = [
      StockInput.configured(
        5,
        censusUnits.singleWhere((unit) => unit.factor == 24),
      ),
      StockInput.configured(
        2,
        censusUnits.singleWhere((unit) => unit.factor == 6),
      ),
      StockInput(8),
    ];
    stocktake = await app.inventory.setStocktakeCount(
      stocktake.id,
      stocktake.revision,
      observation.id,
      null,
      components: components,
    );
    expect(stocktake.lines.single.delta, -5);
    expect((await app.inventory.detail(census)).quantity, 145);
    stocktake = await app.inventory.confirmStocktake(
      stocktake.id,
      stocktake.revision,
      reason: 'Fixture count',
    );
    expect(stocktake.lines.single.finalQuantity, 140);
    expect((await app.inventory.detail(census)).quantity, 140);
    await app.inventory.edit(
      waterId,
      water(
        units: [
          ProductUnitInput(
            id: carton.id,
            label: 'Carton',
            factor: 20,
            barcode: cartonCode,
            active: false,
          ),
        ],
      ),
      received.revision,
    );
    final inactive = (await app.inventory.detail(
      waterId,
    )).units.singleWhere((unit) => unit.id == carton.id);
    expect(inactive.factor, 20);
    expect(inactive.revision, carton.revision + 1);
    expect(inactive.active, false);
    final returnedFrom = await app.saleReturns.lookup(sale.number);
    final returnedItem = returnedFrom.items.single;
    expect(
      returnedItem.unitChoices
          .singleWhere((unit) => unit.id == carton.id)
          .factor,
      24,
    );
    final packageReturn = await app.saleReturns.preview(sale.id, [
      SaleReturnSelection(
        returnedItem.id,
        24,
        SaleReturnCondition.good,
        unitId: carton.id,
      ),
    ]);
    expect(packageReturn.net.amountMinor, 60000);
    final returnedPack = await app.saleReturns.post(
      packageReturn,
      operationKey: 'm511-return-carton',
      reason: 'Fixture carton',
    );
    expect(
      (await app.saleReturns.post(
        packageReturn,
        operationKey: 'm511-return-carton',
        reason: 'Fixture carton',
      )).id,
      returnedPack.id,
    );
    final remainingReturn = await app.saleReturns.preview(sale.id, [
      SaleReturnSelection(returnedItem.id, 15, SaleReturnCondition.good),
    ]);
    expect(remainingReturn.net.amountMinor, 41000);
    await app.saleReturns.post(
      remainingReturn,
      operationKey: 'm511-return-remaining',
      reason: 'Fixture pieces',
    );
    expect((await app.inventory.detail(waterId)).quantity, 402);
    final followup = await app.inventory.createReceiptDraft();
    await expectLater(
      app.inventory.scanReceiptDraft(
        followup.id,
        followup.revision,
        cartonCode,
      ),
      throwsA(
        isA<AppError>().having(
          (error) => error.message,
          'code',
          'm511UnitUnavailable',
        ),
      ),
    );
    await database.read((db) async {
      expect(await db.getVersion(), 68);
      await DatabaseValidation.integrity(db);
      await StocktakeValidation.validate(db);
      await BackupValidation.validateWeb(db);
      final posted = await db.query(
        'stock_receipt_items',
        where: 'stock_receipt_id=? AND product_unit_id=?',
        whereArgs: [receipt.value, carton.id.value],
      );
      expect(posted.single['pack_size_snapshot'], 24);
      expect(posted.single['product_unit_revision'], carton.revision);
      final row = (await db.query(
        'sale_transaction_items',
        where: 'sale_transaction_id=?',
        whereArgs: [sale.id.value],
      )).single;
      final facts = row['adaptive_price_json'] as String;
      expect(
        PricingRestoreValidation.validatePosted({
          ...row,
          'pricing_currency': 'IDR',
          'pricing_scale': 0,
        }),
        true,
      );
      expect(
        adaptiveReceiptUnits(facts),
        unorderedEquals(['1 Carton × 24', '2 Pack × 6', '3 Bottle']),
      );
      expect(adaptiveReturnShare(facts, 0, 39), 101000);
    });
    if (verifyReceiptRendering) {
      const counts = ['1 Carton × 24', '2 Pack × 6', '3 Bottle'];
      final digital = await app.digitalReceipts.document(
        sale.id,
        history: true,
        language: 'en',
      );
      expect(digital.text.split('\n'), containsAll(counts));
      final pdf = await renderReceiptPdf(digital.layout);
      expect(String.fromCharCodes(pdf.take(8)), '%PDF-1.4');
      final receipt = await database.read(
        (db) => ReceiptSnapshots.read(db, sale, legacy: false),
      );
      final thermal = ReceiptLayout.sale(receipt, const PrinterProfile());
      expect(thermal.lines.map((line) => line.text), containsAll(counts));
      var printedTiles = 0;
      await for (final tile in thermal.tiles()) {
        try {
          expect(tile.width, 384);
          expect(tile.height, lessThanOrEqualTo(ReceiptLayout.rasterRows));
          printedTiles++;
        } finally {
          tile.dispose();
        }
      }
      expect(printedTiles, greaterThan(0));
    }
    final export = await app.catalogExport.create(
      CatalogData.products,
      CatalogFileFormat.csv,
      'id',
    );
    final sheet = CatalogMapping.decode(export.bytes).sheets.single;
    expect(sheet.rows.first.at(0)?.value, CatalogMapping.unitsMarker);
    expect(
      CatalogMapping.official(CatalogData.products, sheet.rows.first),
      true,
    );
    final index =
        CatalogData.products.mappingFields.indexOf(CatalogField.multipleUnits) +
        1;
    final transferred = sheet.rows
        .where((row) => row.at(index)?.value.contains(cartonCode) ?? false)
        .single;
    expect(transferred.at(index)!.value, contains(packCode));
    final backup = await verifyBackup?.call(app, waterId, legacy: false);
    return {
      'schema': 68,
      'legacyQuantity': migrated.quantity,
      'receivedBase': 257,
      'receiptMinor': 517500,
      'endingBase': received.quantity,
      'saleBase': 39,
      'saleMinor': 101000,
      'countedBase': 140,
      if (scanTimes.isNotEmpty) 'serviceScanMicros': scanTimes,
      'archiveModes': ?backup,
      'v67ArchiveModes': ?legacyBackup,
    };
  } finally {
    await database.close();
    await fixture.delete(recursive: true);
  }
}
