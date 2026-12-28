import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'Direct and phased schema creation have the same SQL objects through V85',
    () async {
      Future<List<Map<String, Object?>>> snapshot(List<int> phases) async {
        final sql = await databaseFactoryFfi.openDatabase(
          inMemoryDatabasePath,
          options: OpenDatabaseOptions(singleInstance: false),
        );
        try {
          await sql.execute('PRAGMA foreign_keys=ON');
          var previous = 0;
          for (final next in phases) {
            await Schema.migrate(sql, previous, next);
            previous = next;
          }
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(await sql.rawQuery('PRAGMA quick_check'), [
            {'quick_check': 'ok'},
          ]);
          return await sql.rawQuery('''
          SELECT type, name, tbl_name, sql FROM sqlite_master
          ORDER BY type COLLATE BINARY, name COLLATE BINARY''');
        } finally {
          await sql.close();
        }
      }

      expect(
        await snapshot([1, 24, 25, 26, 54, 55, 83, 84]),
        await snapshot([84]),
      );
      expect(
        await snapshot([1, 24, 25, 26, 54, 55, 83, 84, Schema.version]),
        await snapshot([Schema.version]),
      );
    },
  );

  test(
    'direct receipt service guards stale access and rolls back finalization',
    () async {
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final app = AppServices(database);
      final receiving = app.inventory.receiptDraftService;
      await app.management.configure(
        'Synthetic workflow boundary',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      final product = await app.inventory.create(
        ProductInput(
          name: 'Synthetic receipt boundary',
          sellingPrice: Money(45000, 'IDR', 0),
        ),
      );
      final created = await receiving.createReceiptDraft();
      var draft = await receiving.addReceiptDraftProduct(
        created.id,
        created.revision,
        product,
        quantity: 4,
      );
      draft = await receiving.updateReceiptDraftLine(
        draft.id,
        draft.revision,
        draft.lines.single.id,
        input: StockInput(4),
        cost: CostAmount.fromMoney(Money(12500, 'IDR', 0)),
      );
      expect(
        (await app.inventory.receiptDraft(draft.id)).revision,
        draft.revision,
      );
      await expectLater(
        receiving.confirmReceiptDraft(draft.id, created.revision),
        throwsA(isA<AppError>()),
      );
      await database.transaction(
        (db) => db.execute('''
      CREATE TEMP TRIGGER fixture_m5163_receipt_fault
      BEFORE UPDATE OF status ON receipt_drafts WHEN NEW.status='posted'
      BEGIN SELECT RAISE(ABORT, 'fixture_m5163_after_posting'); END'''),
      );
      await expectLater(
        receiving.confirmReceiptDraft(draft.id, draft.revision),
        throwsA(
          predicate(
            (Object e) => e.toString().contains('fixture_m5163_after_posting'),
          ),
        ),
      );
      expect((await app.inventory.detail(product)).quantity, 0);
      expect(await database.read((db) => db.query('stock_receipts')), isEmpty);
      expect(
        await database.read((db) => db.query('inventory_operations')),
        isEmpty,
      );

      await database.transaction(
        (db) => db.execute('DROP TRIGGER fixture_m5163_receipt_fault'),
      );
      final posted = await receiving.confirmReceiptDraft(
        draft.id,
        draft.revision,
      );
      expect(
        await app.inventory.confirmReceiptDraft(draft.id, draft.revision),
        posted,
      );
      await database.read((db) async {
        final row = (await db.query(
          'products',
          where: 'id=?',
          whereArgs: [product.value],
        )).single;
        expect(row['stock_quantity'], 4);
        final expected =
            CostAmount.fromMoney(Money(12500, 'IDR', 0)).micros * 4;
        expect(row['inventory_value_micros'], expected);
        expect(await db.query('stock_receipts'), hasLength(1));
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
      app.management.lock();
      await expectLater(
        () => receiving.receiptDraft(draft.id),
        throwsA(isA<AppError>()),
      );
      await expectLater(
        () => app.inventory.stocktakeService.createStocktake(),
        throwsA(isA<AppError>()),
      );
      await expectLater(
        () =>
            app.inventory.supplierReturnService.supplierReturnDocument(posted),
        throwsA(isA<AppError>()),
      );
    },
  );
}
