import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m511_units_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  const legacyOnly = bool.fromEnvironment('KASIR_M511_LEGACY_ONLY');
  testWidgets(
    legacyOnly
        ? 'M511 restores a V67 archive into V68'
        : 'M511 SQLCipher V67 migration and mixed-unit receipt',
    (tester) async {
      await tester.runAsync(() async {
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final facts = await m511UnitsFixture(
          Directory(await databaseFactory.getDatabasesPath()),
          (path, version) => DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            schemaVersion: version,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              path,
              keyName: 'test-m511-source',
              platform: platform,
            ),
          ),
          platform: platform,
          measureScans: true,
          legacyArchiveOnly: legacyOnly,
          verifyBackup: (source, product, {required legacy}) =>
              _verifyBackups(source, product, platform, legacy: legacy),
        );
        debugPrint('M511_UNITS_RESULT ${jsonEncode(facts)}');
      });
    },
  );
}

Future<Map<String, Object?>> _verifyBackups(
  AppServices source,
  EntityId product,
  KasirPlatform platform, {
  required bool legacy,
}) async {
  final root = await File(
    source.database.databasePath,
  ).parent.createTemp('m511_restore_');
  final recovery = BackupService.newRecoveryCode();
  await platform.saveSecret(BackupMode.safe.keyName, recovery);
  final tables = legacy
      ? const ['products', 'stock_receipt_items', 'stock_history']
      : const [
          'product_units',
          'stock_receipt_items',
          'stocktake_observations',
          'sale_transaction_items',
          'sale_return_items',
        ];
  final original = await source.database.read(
    (db) async => {
      for (final table in tables) table: await db.query(table, orderBy: 'id'),
    },
  );
  final result = <String, Object?>{};
  try {
    for (final mode in legacy ? [BackupMode.safe] : BackupMode.values) {
      if (mode == BackupMode.simple) {
        await source.backups.selectMode(mode, acknowledged: true);
      }
      final path = '${root.path}/${mode.name}.db';
      final target = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        gate: const AndroidDatabaseGate(),
        encryption: EncryptedDatabase(
          path,
          keyName: 'test-m511-${legacy ? 'legacy-' : ''}${mode.name}',
          platform: platform,
        ),
      );
      BackupInspection? inspection;
      File? archive;
      try {
        archive = (await source.backups.create()).file;
        if (legacy) debugPrint('M511_ARCHIVE_STAGE V67 archive created');
        expect(
          await BackupEnvelope.peek(archive),
          mode == BackupMode.safe
              ? BackupEnvelope.safeV2
              : BackupEnvelope.portableSimple,
        );
        final app = AppServices(target, backupPlatform: platform);
        await app.management.configure(
          'SYNTHETIC M511 RESTORE',
          '0009',
          '0009',
        );
        await app.management.unlock('0009');
        inspection = await app.backups.inspect(
          archive,
          mode == BackupMode.safe ? recovery : '',
        );
        if (legacy) debugPrint('M511_ARCHIVE_STAGE V67 archive inspected');
        await app.management.reauthenticate('0009', 'restore');
        await app.backups.restore(inspection, confirmReplaceAndDrafts: true);
        if (legacy) debugPrint('M511_ARCHIVE_STAGE V68 restore committed');
        final restored = AppServices(target, backupPlatform: platform);
        await restored.management.unlock('0001');
        final restoredProduct = await restored.inventory.detail(product);
        expect(restoredProduct.quantity, legacy ? 24 : 402);
        if (legacy) {
          final unit = restoredProduct.units.single;
          expect((unit.id, unit.factor, unit.legacy), (product, 12, true));
        }
        await target.read((db) async {
          await DatabaseValidation.integrity(db);
          for (final table in tables) {
            expect(
              await db.query(
                table,
                columns: legacy
                    ? original[table]!.firstOrNull?.keys.toList()
                    : null,
                orderBy: 'id',
              ),
              original[table],
              reason: table,
            );
          }
        });
        result[mode.name] = true;
      } finally {
        await inspection?.dispose();
        if (archive != null && await archive.exists()) await archive.delete();
        await target.close();
      }
    }
  } finally {
    await root.delete(recursive: true);
  }
  return result;
}
