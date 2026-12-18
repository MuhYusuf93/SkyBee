import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/demo/skybee_additive_upgrade.dart';
import 'package:kasir_app/demo/skybee_upgrade_audit.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  for (final version in [54, 55, 56, 57, 69]) {
    test(
      'exploration preflight $version preserves all old rows and resumes prepared proof',
      () async {
        final root = await Directory.systemTemp.createTemp('skybee_additive_');
        final path = '${root.path}/fixture.db',
            report = File('${root.path}/proof.json'),
            previous = File('${root.path}/previous.json');
        var db = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
          schemaVersion: version,
        );
        Future<Database> original() => databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
        );
        try {
          final app = AppServices(db);
          await app.management.configure('Synthetic upgrade', '8041', '8041');
          await app.management.unlock('8041');
          final id = await app.inventory.create(
            ProductInput(
              name: 'Synthetic rice',
              sellingPrice: Money(20000, 'IDR', 0),
            ),
            initialQuantity: 3,
            unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
          );
          var cart = await app.cart.open();
          cart = await app.cart.add(cart.id, id);
          await app.checkout.submit(
            cart.id,
            cart.revision,
            const CheckoutInput(),
          );
          final supplier = await app.inventory.saveMaster(
            MasterKind.supplier,
            'Synthetic legacy supplier',
          );
          final legacy = await app.inventory.createReceiptDraft(
            supplierId: supplier,
          );
          final rows = await db.read(SkybeeUpgradeAudit.capture);
          await db.close();
          db = DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: path,
          );
          await expectLater(
            SkybeeAdditiveUpgrade.run(
              db,
              report,
              fixtureReadOnly: original,
              afterPrepared: () async =>
                  throw StateError('synthetic interruption'),
            ),
            throwsStateError,
          );
          expect(
            (jsonDecode(await report.readAsString()) as Map)['status'],
            'prepared',
          );
          if (version == 56) await report.rename(previous.path);
          await db.close();
          db = DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: path,
          );
          await SkybeeAdditiveUpgrade.run(
            db,
            report,
            previousReport: previous,
            fixtureReadOnly: original,
          );
          if (version == 56) {
            expect(
              (jsonDecode(await previous.readAsString()) as Map)['status'],
              'prepared',
            );
          }
          expect(
            (await db.read(
              (sql) => SkybeeUpgradeAudit.verify(sql, rows),
            ))['allExistingFactsMatch'],
            isTrue,
          );
          final proof = jsonDecode(await report.readAsString()) as Map;
          expect(proof['fromVersion'], version);
          expect(proof['toVersion'], Schema.version);
          expect(proof['foreignKeysValid'], isTrue);
          final migrated = AppServices(db);
          await migrated.management.unlock('8041');
          final existing = await migrated.inventory.receiptDraft(legacy.id);
          expect(existing.supplierLocked, isFalse);
          expect(existing.supplierId, supplier);
          expect(
            (await migrated.inventory.setReceiptDraftSupplier(
              legacy.id,
              legacy.revision,
              null,
            )).supplierId,
            isNull,
          );
          // Later legitimate business changes do not turn a completed migration
          // proof into a perpetual freeze of the shop.
          await db.transaction(
            (sql) => sql.update('store_settings', {
              'name': 'Changed after upgrade',
            }, where: 'id=1'),
          );
          await db.close();
          db = DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: path,
          );
          await SkybeeAdditiveUpgrade.run(
            db,
            report,
            fixtureReadOnly: original,
          );
          expect(
            (await db.read(
              (sql) => sql.query('store_settings'),
            )).single['name'],
            'Changed after upgrade',
          );
        } finally {
          await db.close();
          await databaseFactoryFfi.deleteDatabase(path);
          if (await report.exists()) await report.delete();
          if (await previous.exists()) await previous.delete();
          await root.delete();
        }
      },
    );
  }
  test(
    'prepared proof mismatch blocks startup without accepting changed facts',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'skybee_additive_block_',
      );
      final path = '${root.path}/fixture.db',
          report = File('${root.path}/proof.json');
      var db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: path,
        schemaVersion: 55,
      );
      try {
        final before = await db.read(SkybeeUpgradeAudit.capture);
        await report.writeAsString(
          jsonEncode({'status': 'prepared', 'before': before}),
        );
        await db.transaction(
          (sql) => sql.update('store_settings', {
            'name': 'Changed externally',
          }, where: 'id=1'),
        );
        await db.close();
        db = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
        );
        await expectLater(
          SkybeeAdditiveUpgrade.run(
            db,
            report,
            fixtureReadOnly: () => databaseFactoryFfi.openDatabase(
              path,
              options: OpenDatabaseOptions(
                readOnly: true,
                singleInstance: false,
              ),
            ),
          ),
          throwsA(isA<SkybeeUpgradeMismatch>()),
        );
        expect(
          (jsonDecode(await report.readAsString()) as Map)['status'],
          'prepared',
        );
        final original = await databaseFactoryFfi.openDatabase(
          path,
          options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
        );
        expect(await original.getVersion(), 55);
        await original.close();
      } finally {
        await db.close();
        await databaseFactoryFfi.deleteDatabase(path);
        if (await report.exists()) await report.delete();
        await root.delete();
      }
    },
  );
}
