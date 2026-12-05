import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/repositories/sqlite_reports_repository.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Generates a public fixture by exercising shared services in a new database.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'generate sanitized GitHub demo fixture',
    () async {
      final scratch = await Directory.systemTemp.createTemp('skybee-fixture-');
      final path = p.join(scratch.path, 'seed.sqlite');
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      try {
        final app = AppServices(database);
        const name = 'SkyBee Demo GitHub';
        const temporaryPin = '1111';
        await app.management.configure(name, temporaryPin, temporaryPin);
        await app.management.unlock(temporaryPin);
        await app.settings.setLanguage('id');
        await app.settings.save(name: name, zone: 'Asia/Jakarta');
        final category = await app.inventory.saveMaster(
          MasterKind.category,
          'Produk demo',
        );

        const names = [
          'Beras',
          'Gula pasir',
          'Teh melati',
          'Kopi bubuk',
          'Susu kotak',
          'Biskuit',
          'Sabun mandi',
          'Minyak goreng',
          'Mi instan',
          'Buku tulis',
          'Air mineral',
          'Tepung terigu',
        ];
        for (final (index, name) in names.indexed) {
          final price = Money(5000 + 1000 * index, 'IDR', 0);
          final product = await app.inventory.create(
            ProductInput(
              name: '$name Demo',
              sku: 'DEMO-${index + 1}',
              sellingPrice: price,
              categoryId: category,
            ),
            initialQuantity: 15 + index,
            unitCost: CostAmount.fromMoney(Money(2000 + 500 * index, 'IDR', 0)),
          );
          if (index < 6) {
            final draft = await app.cart.open();
            final cart = await app.cart.add(draft.id, product);
            await app.checkout.submit(
              cart.id,
              cart.revision,
              CheckoutInput(
                cash: true,
                tender: price,
                tenderRaw: '${price.amountMinor}',
                customer: const CustomerChoice(),
              ),
            );
            await app.cart.next(cart.id);
          }
        }
        expect(
          (await database.read(
            SqliteReportsRepository.reconcileDatabase,
          )).consistent,
          isTrue,
        );

        await database.exclusive((db) async {
          // Remove transient synthetic verifiers and rebuild SQLite pages.
          await db.execute('PRAGMA secure_delete = ON');
          await db.transaction((dbTxn) async {
            for (final table in [
              'management_credentials',
              'warehouse_credentials',
              'onboarding_credentials',
            ]) {
              await dbTxn.delete(table);
              expect(await dbTxn.query(table, limit: 1), isEmpty);
            }
          });
          await db.execute('VACUUM');
          final journal = await db.rawQuery('PRAGMA journal_mode = DELETE');
          expect(journal.single.values.single, 'delete');
          await DatabaseValidation.integrity(db);
          expect(await db.query('products'), hasLength(12));
          expect(await db.query('sale_transactions'), hasLength(6));
        });
      } finally {
        await database.close();
      }

      const output = 'build/skybee-github-fixture/skybee-demo.sqlite';
      await Directory(p.dirname(output)).create(recursive: true);
      await File(path).copy(output);
      await File(path).delete();
      await scratch.delete();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
