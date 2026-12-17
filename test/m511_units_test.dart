import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_export.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/pricing/domain/adaptive_pricing_engine.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m511_units_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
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
    );
  });
}
