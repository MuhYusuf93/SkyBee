import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/product_search_page.dart';
import 'package:kasir_app/features/cashier/presentation/cashier_unit_picker.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_export.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/pricing/domain/adaptive_pricing_engine.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m511_units_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test('external Indonesian and English columns import a unit without JSON', () async {
    final folder = await Directory.systemTemp.createTemp('m511_flat_units_');
    final db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${folder.path}/fixture.db',
    );
    final app = AppServices(db);
    try {
      await app.management.configure('SYNTHETIC FLAT CATALOG', '0001', '0001');
      await app.management.unlock('0001');
      Future<CatalogImportPlan> preview(String csv, {bool update = false}) {
        final sheet = CatalogMapping.decode(
          Uint8List.fromList(utf8.encode(csv)),
        ).sheets.single;
        final header = sheet.rows.first;
        return app.inventory.previewCatalog(
          data: CatalogData.products,
          sheet: sheet,
          header: header,
          mapping: CatalogMapping.suggest(
            CatalogData.products,
            header,
            sheet.rows.skip(1),
          ),
          options: CatalogImportOptions(
            confirmEmptyStock: true,
            updateExisting: update,
          ),
          delimited: true,
        );
      }

      const id =
          'Nama barang,SKU,Barcode,Harga eceran,Stok terlacak,Satuan,Kemasan,Isi kemasan,Harga jual dus,Barcode dus';
      final first = await preview(
        '$id\nSusu 125 ml,000101,00000101,3000,1,Botol,Dus,24,60000,00000201',
      );
      expect(
        first.rows.single.disposition,
        CatalogDisposition.add,
        reason: first.rows.single.message,
      );
      expect(await app.inventory.postCatalog(first), 1);
      final milk = (await app.inventory.lookupCode('00000101'))!;
      expect(milk.baseUnit, 'Botol');
      expect(milk.quantity, 0);
      final original = milk.units.single;
      expect(
        (
          original.label,
          original.factor,
          original.priceMinor,
          original.barcode,
        ),
        ('Dus', 24, 60000, '00000201'),
      );
      const en =
          'Product name,SKU,GTIN,Retail price,Stock tracked,Base unit,Additional unit,Conversion factor,Pack price,Pack barcode';
      final second = await preview(
        '$en\nSpring Water,000102,00000102,3000,1,Bottle,Carton,12,32000,00000202',
      );
      expect(
        second.rows.single.disposition,
        CatalogDisposition.add,
        reason: second.rows.single.message,
      );
      expect(await app.inventory.postCatalog(second), 1);
      expect((await app.inventory.lookupCode('00000202'))!.quantity, 0);
      expect(
        (await app.search.scan('00000202')).scannedUnit?.priceMinor,
        32000,
      );
      final edited = await preview(
        '$en\nSusu 125 ml,000101,00000101,3000,1,Botol,Dus,20,,',
        update: true,
      );
      expect(
        edited.rows.single.disposition,
        CatalogDisposition.update,
        reason: edited.rows.single.message,
      );
      final duplicate = await preview(
        '$en\nDuplicate,000103,00000103,3000,1,Bottle,Carton,12,32000,00000202',
      );
      expect(duplicate.rows.single.message, 'm59Conflict');
      final invalid = await preview(
        '$en\nInvalid,000104,00000104,3000,1,Bottle,Carton,0,32000,00000204',
      );
      expect(invalid.rows.single.message, 'm511UnitInvalid');
      final legacy = await preview(
        'Name,SKU,Selling price,Stock tracked,Pack label,Units per pack\nOld carton,000105,3000,1,Old Case,6',
      );
      expect(
        legacy.rows.single.disposition,
        CatalogDisposition.add,
        reason: legacy.rows.single.message,
      );
      expect(await app.inventory.postCatalog(legacy), 1);
      final old = (await app.inventory.lookupCode('000105'))!.units.single;
      expect(
        (old.legacy, old.purchase, old.sale, old.priceMinor),
        (true, true, false, null),
      );
    } finally {
      await db.close();
      await folder.delete(recursive: true);
    }
  });
  test(
    'mixed opening stock distinguishes free and unknown cost and rolls back stale units',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'm511_opening_cost_',
      );
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/fixture.db',
      );
      final app = AppServices(db);
      try {
        await app.management.configure(
          'SYNTHETIC OPENING STOCK',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(cost: false),
        );
        final input = ProductInput(
          name: 'Synthetic Opening',
          barcode: '000901',
          sellingPrice: Rupiah(3000),
          units: const [
            ProductUnitInput(label: 'Case', factor: 12, barcode: '000902'),
          ],
        );
        final free = StockAcquisitionPart(
          StockInput(2),
          CostAmount(0),
          confirmedFree: true,
        );
        StockInput pack(int factor) => StockInput(
          1,
          unit: StockInputUnit.pack,
          packSize: factor,
          packLabel: 'Case',
        );
        await expectLater(
          app.inventory.create(
            input,
            initialParts: [
              free,
              StockAcquisitionPart(pack(10), null, requireConfigured: true),
            ],
          ),
          throwsA(
            isA<AppError>().having(
              (error) => error.message,
              'reason',
              'm511UnitChanged',
            ),
          ),
        );
        expect(await app.inventory.lookupCode('000901'), isNull);
        expect(await app.inventory.lookupCode('000902'), isNull);
        await db.read((sql) async {
          expect(await sql.query('stock_receipt_items'), isEmpty);
          expect(await sql.query('stock_history'), isEmpty);
        });
        final id = await app.inventory.create(
          input,
          initialParts: [
            free,
            StockAcquisitionPart(pack(12), null, requireConfigured: true),
          ],
        );
        final result = await app.inventory.detail(id);
        expect(
          (result.quantity, result.costComplete, result.valueMicros),
          (14, false, null),
        );
        final rows = await db.read(
          (sql) => sql.query('stock_receipt_items', orderBy: 'quantity'),
        );
        expect(
          rows.map(
            (row) => (
              row['quantity'],
              row['cost_complete'],
              row['input_unit_cost_micros'],
            ),
          ),
          [(2, 1, 0), (12, 0, 0)],
        );
        expect((await app.inventory.purchaseHistory(id, null)).items, isEmpty);
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'cashier preserves exact title ranking, retail default and unit eligibility',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'm511_search_policy_',
      );
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/fixture.db',
      );
      final app = AppServices(db);
      try {
        await app.management.configure('SYNTHETIC SEARCH', '0001', '0001');
        await app.management.unlock('0001');
        final milk = await app.inventory.create(
          ProductInput(
            name: 'Fixture Milk',
            barcode: '000361',
            aliases: ['Fixture Cream'],
            sellingPrice: Rupiah(3000),
            units: const [
              ProductUnitInput(
                label: 'Carton 24',
                factor: 24,
                barcode: '000362',
              ),
              ProductUnitInput(label: 'Case', factor: 12, barcode: '000363'),
              ProductUnitInput(
                label: 'Crate',
                factor: 36,
                barcode: '000364',
                sale: false,
              ),
              ProductUnitInput(
                label: 'Tray',
                factor: 6,
                barcode: '000365',
                active: false,
              ),
            ],
          ),
          initialQuantity: 100,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        final independent = await app.inventory.create(
          ProductInput(name: 'Fixture Milk Carton', sellingPrice: Rupiah(3000)),
          initialQuantity: 5,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        Future<List<EntityId>> quick(
          String text, {
          bool indexed = false,
        }) async => (await app.search.page(
          text,
          order: ProductSearchOrder.adaptive,
          indexedFirst: indexed,
          includeTypos: false,
        )).items.map((item) => item.id).toList();
        Future<List<EntityId>> deep(String text) async =>
            (await app.search.deepPage(
              DeepSearchRequest(query: text, typoBudget: 0),
            )).items.map((item) => item.id).toList();
        for (final indexed in [false, true]) {
          expect(await quick('fixture milk carton', indexed: indexed), [
            independent,
            milk,
          ]);
          expect(await quick('fixture milk crate', indexed: indexed), isEmpty);
          expect(await quick('fixture milk tray', indexed: indexed), isEmpty);
        }
        expect(await quick('fixture cream dus'), [milk]);
        expect(await deep('fixture milk carton'), [independent, milk]);
        final base = await app.search.scan('000361');
        final carton = await app.search.scan('000362');
        final result = (await app.search.page(
          'fixture milk carton',
          order: ProductSearchOrder.adaptive,
          indexedFirst: true,
        )).items.singleWhere((item) => item.id == milk);
        expect(base.scannedUnit, isNull);
        expect(carton.scannedUnit?.factor, 24);
        expect(
          searchedUnits(result, 'fixture milk', ProductSelectionFilter.none),
          isEmpty,
        );
        expect(
          searchedUnits(
            result,
            'fixture milk carton',
            ProductSelectionFilter.none,
          ).map((unit) => unit.factor),
          unorderedEquals([12, 24]),
        );
        for (final code in ['000364', '000365']) {
          await expectLater(app.search.scan(code), throwsA(isA<AppError>()));
        }
        final opened = await app.cart.open();
        final draft = await app.cart.add(
          opened.id,
          milk,
          selectedUnit: carton.scannedUnit,
        );
        await app.inventory.edit(
          milk,
          ProductInput(
            name: 'Fixture Milk',
            barcode: '000361',
            sellingPrice: Rupiah(3000),
            units: [
              ProductUnitInput(
                id: carton.scannedUnit!.id,
                label: 'Carton 20',
                factor: 20,
                barcode: '000362',
              ),
            ],
          ),
          (await app.inventory.detail(milk)).revision,
        );
        final held = (await app.cart.read(draft.id)).lines.single;
        expect(held.quantity, 24);
        expect(held.unitSelections.single.unit.factor, 24);
        expect(held.unitsChanged, isTrue);
        await expectLater(
          app.checkout.submit(draft.id, draft.revision, const CheckoutInput()),
          throwsA(
            isA<AppError>().having(
              (error) => error.message,
              'reason',
              'm511UnitChanged',
            ),
          ),
        );
        expect((await app.inventory.detail(milk)).quantity, 100);
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(packaging: false),
        );
        expect(await quick('fixture milk carton', indexed: true), [
          independent,
        ]);
        expect(await deep('fixture milk carton'), [independent]);
        expect((await app.search.scan('000361')).scannedUnit, isNull);
        await expectLater(app.search.scan('000362'), throwsA(isA<AppError>()));
        expect((await app.inventory.detail(milk)).units, hasLength(4));
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test('shared units copy factors and prices without copying barcodes', () {
    final defaults = ProductInput(
      name: 'Beverage',
      sellingPrice: Rupiah(3000),
      baseUnit: 'Bottle',
      units: [
        ProductUnitInput(
          label: 'Case',
          factor: 24,
          price: Rupiah(60000),
          barcode: '000123',
        ),
      ],
    );
    final matrix = groupCandidateMatrix(
      defaults: GroupedProductInput(defaults),
      variants: ['Vanilla', 'Chocolate'],
      sizes: [
        ProductAttributes(sizeMilli: 125000, unit: 'ml'),
        ProductAttributes(sizeMilli: 250000, unit: 'ml'),
      ],
      capacity: 10,
    );
    expect(matrix, hasLength(4));
    expect(
      matrix.map((input) => input.product.units.single.barcode),
      everyElement(isNull),
    );
    expect(
      matrix.map((input) => input.product.units.single.factor),
      everyElement(24),
    );
    final existing = ProductInput(
      name: 'Sample',
      sellingPrice: Rupiah(3000),
      barcode: '000090',
      units: const [
        ProductUnitInput(label: 'Case', factor: 20, barcode: '000555'),
      ],
    );
    final applied = existing.withUnitDefaults(defaults);
    expect(
      (
        applied.barcode,
        applied.units.single.barcode,
        applied.units.single.factor,
      ),
      ('000090', '000555', 24),
    );
  });
  test(
    'group unit approval protects unselected SKUs and rejects stale revisions',
    () async {
      final folder = await Directory.systemTemp.createTemp('m511_group_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/fixture.db',
      );
      try {
        final app = AppServices(db);
        await app.management.configure('SYNTHETIC GROUP', '0001', '0001');
        await app.management.unlock('0001');
        await app.settings.saveFeaturePolicy(
          const StoreFeaturePolicy(productGroups: true),
        );
        ProductInput input(
          String name,
          String code,
          String unitCode,
          int size,
        ) => ProductInput(
          name: name,
          barcode: code,
          sellingPrice: Rupiah(3000),
          attributes: ProductAttributes(sizeMilli: size * 1000, unit: 'ml'),
          units: [
            ProductUnitInput(label: 'Carton', factor: 24, barcode: unitCode),
          ],
        );
        final group = await app.inventory.createProductGroup(
          draftId: const IdGenerator().next(),
          name: 'Synthetic milk',
          products: [
            for (final (flavor, baseCode, cartonCode, size) in [
              ('Chocolate', '000101', '000201', 125),
              ('Vanilla', '000102', '000202', 125),
              ('Vanilla', '000103', '000203', 250),
            ])
              GroupedProductInput(
                input(flavor, baseCode, cartonCode, size),
                choice: ProductGroupChoice(variant: flavor),
                initialQuantity: 0,
              ),
          ],
        );
        final first = (await app.inventory.lookupCode('000101'))!;
        final second = (await app.inventory.lookupCode('000102'))!;
        Future<GroupPricePreview> preview(int factor, Set<EntityId> selected) =>
            app.inventory.previewGroupPrices(
              group,
              selected,
              attribute: GroupSkuEdit.units([
                ProductUnitInput(
                  label: 'Carton',
                  factor: factor,
                  price: Rupiah(60000),
                ),
                const ProductUnitInput(label: 'Pack', factor: 6),
              ]),
            );
        final selected = {first.id, second.id};
        final approved = await preview(40, selected);
        expect(
          approved.lines.map((line) => line.attribute?.oldValue),
          everyElement('Carton × 24'),
        );
        await app.inventory.applyGroupPrices(approved);
        final stale = await preview(35, selected);
        await app.inventory.applyGroupPrices(await preview(36, {second.id}));
        await expectLater(
          app.inventory.applyGroupPrices(stale),
          throwsA(isA<AppError>()),
        );
        final left = (await app.inventory.lookupCode('000201'))!;
        final right = (await app.inventory.lookupCode('000202'))!;
        final ignored = (await app.inventory.lookupCode('000203'))!;
        ProductUnit carton(InventoryProduct product) =>
            product.units.singleWhere((unit) => unit.label == 'Carton');
        ProductUnit pack(InventoryProduct product) =>
            product.units.singleWhere((unit) => unit.label == 'Pack');
        expect(carton(left).id, carton(first).id);
        expect(carton(right).id, carton(second).id);
        expect(
          [carton(left).factor, carton(right).factor, carton(ignored).factor],
          [40, 36, 24],
        );
        expect(ignored.units, hasLength(1));
        expect(pack(left).id, isNot(pack(right).id));
        expect([pack(left).barcode, pack(right).barcode], [null, null]);
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'V2 CSV and XLSX transfer unit definitions without transferring stock',
    () async {
      final folder = await Directory.systemTemp.createTemp('m511_transfer_');
      DatabaseCoordinator open(String name) => DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/$name.db',
      );
      final source = open('source');
      try {
        final app = AppServices(source);
        await app.management.configure('SYNTHETIC SOURCE', '0001', '0001');
        await app.management.unlock('0001');
        final original = await app.inventory.create(
          ProductInput(
            name: 'Fixture Beverage',
            sku: '000019',
            baseUnit: 'Bottle',
            sellingPrice: Rupiah(3000),
            units: [
              ProductUnitInput(
                label: 'Case',
                factor: 24,
                alias: 'Dus',
                price: Rupiah(60001),
                barcode: '00004444',
              ),
              const ProductUnitInput(
                label: 'Pack',
                factor: 6,
                barcode: '00001111',
                active: false,
                sale: false,
              ),
            ],
          ),
          initialQuantity: 24,
          unitCost: CostAmount.fromRupiah(Rupiah(1000)),
        );
        for (final (format, language) in [
          (CatalogFileFormat.csv, 'id'),
          (CatalogFileFormat.xlsx, 'en'),
        ]) {
          final target = open(format.name);
          try {
            final other = AppServices(target);
            await other.management.configure(
              'SYNTHETIC TARGET',
              '0002',
              '0002',
            );
            await other.management.unlock('0002');
            final file = await app.catalogExport.create(
              CatalogData.products,
              format,
              language,
            );
            final sheet = CatalogMapping.decode(file.bytes).sheets.last;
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
              delimited: format == CatalogFileFormat.csv,
            );
            expect(
              plan.count(CatalogDisposition.add),
              1,
              reason: plan.rows.single.message,
            );
            expect(await other.inventory.postCatalog(plan), 1);
            final copied = (await other.inventory.lookupCode('00004444'))!;
            expect(copied.id, isNot(original));
            expect(copied.quantity, 0);
            expect(copied.baseUnit, 'Bottle');
            final caseUnit = copied.units.singleWhere(
              (unit) => unit.barcode == '00004444',
            );
            expect(
              (caseUnit.label, caseUnit.factor, caseUnit.priceMinor),
              ('Case', 24, 60001),
            );
            expect(
              copied.units
                  .singleWhere((unit) => unit.barcode == '00001111')
                  .active,
              false,
            );
          } finally {
            await target.close();
          }
        }
      } finally {
        await source.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'only explicit units get the special price and tiers see base quantity',
    () {
      const engine = AdaptivePricingEngine();
      const tiers = [PricingTier(20, 2800)];
      const carton = PricingUnitChoice('carton', 1, 24, 60000);
      final time = DateTime.utc(2026, 12, 18);
      int net(
        PricingItem line, [
        List<AdaptivePromotion> promotions = const [],
      ]) => engine.quote([line], promotions, localTime: time).net;
      expect(net(const PricingItem('water', 24, 3000, tiers: tiers)), 67200);
      expect(
        net(
          const PricingItem('water', 24, 3000, tiers: tiers, choices: [carton]),
        ),
        60000,
      );
      expect(
        net(
          const PricingItem('water', 27, 3000, tiers: tiers, choices: [carton]),
        ),
        68400,
      );
      expect(
        net(
          const PricingItem(
            'water',
            3,
            50,
            choices: [PricingUnitChoice('pack', 1, 3, 100)],
          ),
        ),
        100,
      );
      final transaction = AdaptivePromotion(
        'test',
        1,
        'Synthetic',
        AdaptivePromoKind.minimum,
        minimum: 50000,
        value: 1000,
      );
      expect(
        net(
          const PricingItem('water', 24, 3000, tiers: tiers, choices: [carton]),
          [transaction],
        ),
        60000,
      );
      const promotion = AdaptivePromotion(
        'percent',
        1,
        'Synthetic',
        AdaptivePromoKind.percent,
        value: 2500,
        skus: {'water'},
      );
      const mixed = PricingItem(
        'water',
        4,
        1,
        choices: [PricingUnitChoice('pair', 1, 2, null)],
      );
      expect(net(mixed, [promotion]), 3);
      expect(
        engine
            .quote(
              [mixed],
              const [],
              localTime: time,
              category: const PricingCategory('category', 1, 'Synthetic', 2500),
            )
            .net,
        3,
      );
    },
  );
  test('V67 migration, exact inventory codes and mixed-unit receipt', () async {
    await m511UnitsFixture(
      Directory.systemTemp,
      (path, version) => DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
        schemaVersion: version,
      ),
      verifyReceiptRendering: true,
    );
  });
}
