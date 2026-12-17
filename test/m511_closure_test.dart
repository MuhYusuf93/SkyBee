import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/repositories/sqlite_reports_repository.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

CostAmount cost(int amount) => CostAmount.fromRupiah(Rupiah(amount));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'unit labels page once per eligible SKU across Global and Scoped Deep',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'm511_search_scope_',
      );
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/fixture.db',
      );
      final app = AppServices(db);
      try {
        await app.management.configure('SYNTHETIC DEEP', '0001', '0001');
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.advanced,
          ),
        );
        ProductInput input(
          String name, {
          bool sale = true,
          bool active = true,
        }) => ProductInput(
          name: name,
          sellingPrice: Rupiah(3000),
          units: [
            ProductUnitInput(
              label: 'Carton',
              factor: 24,
              sale: sale,
              active: active,
            ),
          ],
        );
        final group = await app.inventory.createProductGroup(
          draftId: const IdGenerator().next(),
          name: 'Sparkling Water',
          attributeLabel: 'Flavor',
          products: [
            for (final (name, variant) in [
              ('Lemon Water', 'Lemon'),
              ('Berry Water', 'Berry'),
            ])
              GroupedProductInput(
                input(name),
                choice: ProductGroupChoice(variant: variant),
                initialQuantity: 30,
                unitCost: cost(1000),
              ),
          ],
        );
        await app.inventory.create(
          input('Still Water'),
          initialQuantity: 30,
          unitCost: cost(1000),
        );
        await app.inventory.create(
          input('Purchase Water', sale: false),
          initialQuantity: 30,
          unitCost: cost(1000),
        );
        await app.inventory.create(
          input('Archived Unit Water', active: false),
          initialQuantity: 30,
          unitCost: cost(1000),
        );
        final global = DeepSearchRequest(query: 'carton', typoBudget: 0);
        final scoped = DeepSearchRequest(
          query: 'carton',
          groupId: group,
          typoBudget: 0,
        );
        for (final (request, names) in [
          (scoped, ['Lemon Water', 'Berry Water']),
          (global, ['Lemon Water', 'Berry Water', 'Still Water']),
        ]) {
          final first = await app.search.deepPage(request, pageSize: 1);
          expect(first.items, hasLength(1));
          expect(first.nextCursor, isNotNull);
          final second = await app.search.deepPage(
            request,
            pageSize: 1,
            after: first.nextCursor,
          );
          expect(second.items, hasLength(1));
          final found = [...first.items, ...second.items];
          if (names.length == 3) {
            expect(second.nextCursor, isNotNull);
            final end = await app.search.deepPage(
              request,
              pageSize: 1,
              after: second.nextCursor,
            );
            expect(end.nextCursor, isNull);
            found.addAll(end.items);
          } else {
            expect(second.nextCursor, isNull);
            await expectLater(
              app.search.deepPage(global, after: first.nextCursor),
              throwsA(isA<AppError>()),
            );
          }
          expect(found.map((product) => product.name), unorderedEquals(names));
          expect(found.every((product) => product.scannedUnit == null), isTrue);
        }
      } finally {
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test(
    'V67 cashier base quantity and legacy receiving survive presets on V68',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'm511_legacy_preset_',
      );
      DatabaseCoordinator open(int version) => DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/fixture.db',
        schemaVersion: version,
      );
      var db = open(67);
      try {
        var app = AppServices(db);
        await app.management.configure('SYNTHETIC LEGACY', '0001', '0001');
        await app.management.unlock('0001');
        final product = await app.inventory.create(
          ProductInput(
            name: 'Legacy Water',
            sku: 'LEGACY-WATER',
            barcode: '00006701',
            packLabel: 'Old Box',
            packSize: 12,
            sellingPrice: Rupiah(3000),
          ),
          initialQuantity: 145,
          unitCost: cost(1000),
        );
        final scanned = await app.search.scan('00006701');
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, scanned.id);
        draft = await app.cart.quantity(draft.id, product, 12);
        expect(
          (draft.lines.single.quantity, draft.total.amountMinor),
          (12, 36000),
        );
        await db.close();
        db = open(68);
        app = AppServices(db);
        await app.management.unlock('0001');
        final migrated = (await app.cart.open()).lines.single;
        expect((migrated.quantity, migrated.total.amountMinor), (12, 36000));
        expect(migrated.product.saleUnits, isEmpty);
        final old = await app.inventory.detail(product);
        expect(
          (
            old.units.single.factor,
            old.units.single.purchase,
            old.units.single.sale,
            old.units.single.priceMinor,
          ),
          (12, true, false, null),
        );
        await app.inventory.receiveInput(
          product,
          StockInput(
            2,
            unit: StockInputUnit.pack,
            packLabel: 'Old Box',
            packSize: 12,
          ),
          cost(12000),
          operationKey: 'legacy-receipt',
        );
        expect((await app.inventory.detail(product)).quantity, 169);
        await app.inventory.edit(
          product,
          ProductInput(
            name: 'Legacy Water',
            sku: 'LEGACY-WATER',
            barcode: '00006701',
            sellingPrice: Rupiah(3000),
            packLabel: 'Old Box',
            packSize: 12,
            units: [
              ProductUnitInput(
                label: 'Sale Carton',
                factor: 24,
                barcode: '00006824',
                price: Rupiah(60000),
              ),
            ],
          ),
          (await app.inventory.detail(product)).revision,
        );
        final unit = (await app.search.scan('00006824')).scannedUnit!;
        for (final template in StoreProfileTemplate.values) {
          final preview = await app.settings.previewStoreProfile(
            template: template,
          );
          await app.settings.applyStoreProfile(preview);
          final active = template != StoreProfileTemplate.simple;
          expect((await app.settings.featurePolicy()).packaging, active);
          expect((await app.search.scan('00006701')).scannedUnit, isNull);
          if (active) {
            expect(
              (await app.search.scan('00006824')).scannedUnit?.id,
              unit.id,
            );
          } else {
            await expectLater(
              app.search.scan('00006824'),
              throwsA(isA<AppError>()),
            );
          }
          final after = await app.inventory.detail(product);
          expect(after.quantity, 169);
          expect(
            after.units.singleWhere((part) => part.id == unit.id).priceMinor,
            60000,
          );
          expect(after.units.singleWhere((part) => part.legacy).factor, 12);
        }
      } finally {
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test(
    'supplier correction and return use original base quantities and receipt snapshots',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'm511_supplier_units_',
      );
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/fixture.db',
      );
      final app = AppServices(db);
      try {
        await app.management.configure('SYNTHETIC SUPPLIER', '0001', '0001');
        await app.management.unlock('0001');
        final supplier = await app.inventory.saveMaster(
          MasterKind.supplier,
          'Fixture Supplier',
        );
        ProductInput product(List<ProductUnitInput> units) => ProductInput(
          name: 'Returnable Water',
          barcode: '000511100',
          sellingPrice: Rupiah(4000),
          units: units,
        );
        final id = await app.inventory.create(
          product(const [
            ProductUnitInput(label: 'Carton', factor: 24, barcode: '000511124'),
          ]),
          initialQuantity: 0,
        );
        var receipt = await app.inventory.createReceiptDraft(
          supplierId: supplier,
        );
        receipt = await app.inventory.scanReceiptDraft(
          receipt.id,
          receipt.revision,
          '000511124',
        );
        receipt = await app.inventory.scanReceiptDraft(
          receipt.id,
          receipt.revision,
          '000511124',
        );
        final line = receipt.lines.single;
        expect(line.input.quantityBase, 48);
        receipt = await app.inventory.updateReceiptDraftLine(
          receipt.id,
          receipt.revision,
          line.id,
          input: line.input,
          cost: cost(48000),
        );
        final sourceReceipt = await app.inventory.confirmReceiptDraft(
          receipt.id,
          receipt.revision,
        );
        final before = await app.inventory.detail(id);
        final unit = before.units.single;
        final correction = (await app.inventory.receiveParts(
          id,
          [StockAcquisitionPart(StockInput.configured(1, unit), cost(48000))],
          operationKey: 'closure-correction',
          expectedRevision: before.revision,
          expectedStockRevision: before.stockRevision,
          supplierId: supplier,
        )).single;
        await app.inventory.reverseReceipt(
          correction,
          operationKey: 'closure-reverse',
          reason: 'Duplicate synthetic receipt',
        );
        expect((await app.inventory.detail(id)).quantity, 48);
        await app.inventory.edit(
          id,
          product([
            ProductUnitInput(
              id: unit.id,
              label: 'Carton',
              factor: 20,
              barcode: '000511124',
            ),
          ]),
          (await app.inventory.detail(id)).revision,
        );
        var draft = await app.inventory.createSupplierReturnDraft(
          sourceReceipt,
        );
        draft = await app.inventory.addSupplierReturnLine(
          draft.id,
          draft.revision,
          line.id,
          quantity: 24,
        );
        final returned = await app.inventory.confirmSupplierReturn(
          draft.id,
          draft.revision,
          reason: 'One original carton',
          operationKey: 'closure-return',
        );
        expect(returned.lines.single.quantity, 24);
        expect(returned.removedValue, BigInt.from(cost(48000).micros));
        final after = await app.inventory.detail(id);
        expect((after.quantity, after.valueMicros), (24, cost(48000).micros));
        final row = await db.read(
          (sql) async => (await sql.query(
            'stock_receipt_items',
            where: 'id=?',
            whereArgs: [line.id.value],
          )).single,
        );
        expect(
          (
            row['pack_size_snapshot'],
            row['input_quantity'],
            row['product_unit_id'],
          ),
          (24, 2, unit.id.value),
        );
        expect(
          (await app.inventory.confirmSupplierReturn(
            draft.id,
            draft.revision,
            reason: 'One original carton',
            operationKey: 'closure-return',
          )).id,
          returned.id,
        );
      } finally {
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test(
    'reports export mixed sales and inventory in documented base units',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'm511_report_units_',
      );
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory.path}/fixture.db',
      );
      final app = AppServices(db);
      try {
        await app.management.configure('SYNTHETIC REPORT', '0001', '0001');
        await app.management.unlock('0001');
        final id = await app.inventory.create(
          ProductInput(
            name: 'Closure Report Water',
            baseUnit: 'Bottle',
            barcode: '000511201',
            sellingPrice: Rupiah(3000),
            units: [
              ProductUnitInput(
                label: 'Carton',
                factor: 24,
                barcode: '000511224',
                price: Rupiah(60000),
              ),
            ],
          ),
          initialQuantity: 145,
          unitCost: cost(1000),
        );
        var draft = await app.cart.open();
        draft = await app.cart.add(draft.id, id, units: 3);
        draft = await app.cart.add(
          draft.id,
          id,
          selectedUnit: (await app.search.scan('000511224')).scannedUnit,
        );
        final sale = await app.checkout.submit(
          draft.id,
          draft.revision,
          const CheckoutInput(),
        );
        expect(sale.total.amountMinor, 69000);
        final filter = ReportFilter(
          start: UtcInstant.fromMilliseconds(sale.createdAt - 1),
          end: UtcInstant.fromMilliseconds(sale.createdAt + 1),
        );
        final artifact = await app.reportExport.create(
          filter,
          xlsx: false,
          control: ReportExportControl(),
        );
        try {
          final table = CatalogMapping.decode(
            await artifact.file.readAsBytes(),
          ).sheets.single.rows;
          final columns = table.first.cells.map((cell) => cell?.value).toList();
          String? value(int row, String column) =>
              table[row].at(columns.indexOf(column))?.value;
          final indexes = Iterable<int>.generate(table.length);
          final item = indexes.singleWhere(
            (n) =>
                value(n, 'section') == 'items' &&
                value(n, 'sale_id') == sale.id.value,
          );
          expect(
            [
              value(item, 'quantity'),
              value(item, 'base_unit'),
              value(item, 'amount_minor'),
              value(item, 'cost_micros'),
            ],
            ['27', 'Bottle', '69000', cost(27000).micros.toString()],
          );
          final stock = indexes.singleWhere(
            (n) =>
                value(n, 'section') == 'current_inventory' &&
                value(n, 'product_id') == id.value,
          );
          expect(
            [value(stock, 'stock_base_quantity'), value(stock, 'base_unit')],
            ['118', 'Bottle'],
          );
        } finally {
          await artifact.dispose();
        }
        expect(
          (await db.read(SqliteReportsRepository.reconcileDatabase)).consistent,
          isTrue,
        );
        app.management.lock();
        await expectLater(
          app.reportExport.create(
            filter,
            xlsx: false,
            control: ReportExportControl(),
          ),
          throwsA(isA<AppError>()),
        );
      } finally {
        await db.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
