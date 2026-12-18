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
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m513_refund_fix_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets(
    'M5.13 post-closure isolated SQLCipher and Backup Aman',
    (tester) async {
      await tester.runAsync(() async {
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final parent = Directory(await databaseFactory.getDatabasesPath());
        DatabaseCoordinator open(String path, int schema, String key) =>
            DatabaseCoordinator(
              factory: databaseFactory,
              databasePath: path,
              schemaVersion: schema,
              gate: const AndroidDatabaseGate(),
              encryption: EncryptedDatabase(
                path,
                keyName: key,
                platform: platform,
              ),
            );
        Future<void> roundtrip(AppServices source, EntityId refundId) async {
          final root = await parent.createTemp('m513_fix_restore_');
          final target = open(
            '${root.path}/restored.db',
            71,
            'm513-fix-target',
          );
          final app = AppServices(target, backupPlatform: platform);
          BackupInspection? inspection;
          try {
            final recovery = BackupService.newRecoveryCode();
            await platform.saveSecret(BackupMode.safe.keyName, recovery);
            final snapshot = await source.backups.create();
            await app.management.configure('SYNTHETIC RESTORE', '0009', '0009');
            await app.management.unlock('0009');
            inspection = await app.backups.inspect(snapshot.file, recovery);
            await app.management.reauthenticate('0009', 'restore');
            await app.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
            final restored = AppServices(target, backupPlatform: platform);
            await restored.management.unlock('0001');
            final fee = await restored.saleRefunds.feeDetail(refundId);
            expect(fee.revision, 2);
            expect(fee.amount?.amountMinor, 2500);
            expect(fee.receipt.instrument?.name, 'Transfer Mandiri');
            expect(fee.receipt.original?.name, 'Transfer BCA');
            expect((await restored.reports.reconcile()).consistent, isTrue);
          } finally {
            await inspection?.dispose();
            await target.close();
            await root.delete(recursive: true);
          }
        }

        final result = await m513RefundFixFixture(
          parent,
          (path, schema) => open(path, schema, 'm513-fix-source'),
          platform: platform,
          verifyRestore: roundtrip,
        );
        debugPrint(
          'M513_REFUND_FIX_RESULT ${jsonEncode({...result, 'backupRestore': true})}',
        );
      });
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
