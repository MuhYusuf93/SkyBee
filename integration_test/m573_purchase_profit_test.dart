import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/purchase_cost_hint.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m573_purchase_profit_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M573 requires retained fixture background pause');
  }
  m573PurchaseProfitSuite(EncryptedFixtureFactory());
  test(
    'M573 Backup Aman A2 and portable Sederhana B2 restore the exact reference',
    () async {
      final nonce = DateTime.now().microsecondsSinceEpoch;
      final root = Directory('${await getDatabasesPath()}/m573_backup_$nonce');
      final keys = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      final opened = <AppServices>[];
      const pin = '0001';
      AppServices open(String workspace, {int schema = Schema.version}) {
        final dir = Directory('${root.path}/$workspace')
          ..createSync(recursive: true);
        final path = '${dir.path}/store.db';
        final app = AppServices(
          DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            schemaVersion: schema,
            encryption: EncryptedDatabase(
              path,
              keyName: workspace,
              platform: keys,
            ),
          ),
          backupPlatform: keys,
        );
        opened.add(app);
        return app;
      }

      try {
        final source = open('source');
        await source.management.configure('SYNTHETIC portable', pin, pin);
        await source.management.unlock(pin);
        final id = await source.inventory.create(
          ProductInput(name: 'SYNTHETIC carton', sellingPrice: Rupiah(3500)),
          initialPurchase: StockPurchase(
            StockInput(
              0,
              unit: StockInputUnit.pack,
              packSize: 24,
              packLabel: 'carton',
            ),
            CostAmount.fromRupiah(Rupiah(10000)),
          ),
        );
        final code = BackupService.newRecoveryCode();
        await keys.saveSecret(BackupMode.safe.keyName, code);
        for (final mode in [BackupMode.safe, BackupMode.simple]) {
          if (mode == BackupMode.simple) {
            await source.backups.selectMode(mode, acknowledged: true);
          }
          final archive = await source.backups.create();
          final target = open(mode.name);
          final requiresCode = mode == BackupMode.safe;
          expect(
            await BackupEnvelope.peek(archive.file),
            requiresCode
                ? BackupEnvelope.safeV2
                : BackupEnvelope.portableSimple,
          );
          if (requiresCode) {
            await expectLater(
              target.backups.inspectBeforeSetup(archive.file, '00' * 32),
              throwsA(
                isA<PlatformException>().having(
                  (error) => error.code,
                  'native authentication rejection',
                  'platform_io_failed',
                ),
              ),
            );
            expect(
              await target.database.read((sql) => sql.query('products')),
              isEmpty,
            );
          }
          final inspection = await target.backups.inspectBeforeSetup(
            archive.file,
            requiresCode ? code : '',
          );
          try {
            await target.backups.restoreBeforeSetup(
              inspection,
              confirmed: true,
            );
          } finally {
            await inspection.dispose();
          }
          await target.management.unlock(pin);
          await target.database.read(DatabaseValidation.integrity);
          expect(target.database.schemaVersion, 65);
          final product = await target.inventory.detail(id);
          final hint = await target.inventory.purchaseCostHint(id);
          expect(product.quantity, 0);
          expect(product.valueMicros, 0);
          expect(hint.source, PurchaseHintSource.reference);
          expect(hint.forInput(piecesPerInput: 24)?.amountMinor, 10000);
          expect(hint.forInput(piecesPerInput: 1), isNull);
          expect(
            await target.database.read((sql) => sql.query('stock_receipts')),
            isEmpty,
          );
        }

        final legacy = open('legacy', schema: 64);
        await legacy.management.configure('SYNTHETIC legacy', pin, pin);
        await legacy.management.unlock(pin);
        final legacyId = await legacy.inventory.create(
          ProductInput(
            name: 'SYNTHETIC legacy stock',
            sellingPrice: Rupiah(3500),
          ),
          initialQuantity: 2,
          unitCost: CostAmount.fromRupiah(Rupiah(2800)),
        );
        await legacy.backups.selectMode(BackupMode.safe);
        final archive = await legacy.backups.create();
        expect(archive.manifest.schema, 64);
        final restored = open('legacy-target');
        final inspection = await restored.backups.inspectBeforeSetup(
          archive.file,
          code,
        );
        try {
          await restored.backups.restoreBeforeSetup(
            inspection,
            confirmed: true,
          );
        } finally {
          await inspection.dispose();
        }
        await restored.management.unlock(pin);
        await restored.database.read(DatabaseValidation.integrity);
        expect(
          (await restored.inventory.detail(legacyId)).valueMicros,
          5600 * CostAmount.scale,
        );
        expect(
          await restored.database.read(
            (sql) => sql.query('product_purchase_references'),
          ),
          isEmpty,
        );
      } finally {
        for (final app in opened.reversed) {
          await app.database.close();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
