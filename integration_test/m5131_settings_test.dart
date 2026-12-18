import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/settings/application/settings_search_history.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5131_settings_ui_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets(
    'Settings search, performance and portable settings preservation',
    (tester) async {
      tester.testTextInput.register();
      debugPrint('M5131_NATIVE_STAGE fixture startup');
      final nonce = DateTime.now().microsecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      final parent = Directory(await databaseFactory.getDatabasesPath());
      final root = await parent.createTemp('m5131_settings_');
      DatabaseCoordinator open(String name) {
        final path = '${root.path}/$name.db';
        return DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'm5131-$name',
            platform: platform,
          ),
        );
      }

      final source = AppServices(open('source'), backupPlatform: platform);
      try {
        final before = (await tester.runAsync(() async {
          debugPrint('M5131_NATIVE_STAGE configure SQLCipher store');
          await source.management.configure(
            'SYNTHETIC SETTINGS SEARCH',
            '0001',
            '0001',
          );
          debugPrint('M5131_NATIVE_STAGE authenticate fixture owner');
          await source.management.unlock('0001');
          return source.database.read((db) => db.query('store_settings'));
        }))!;
        debugPrint('M5131_NATIVE_STAGE mount Settings UI');
        final measurements = await exerciseSettingsUi(
          tester,
          source,
          recordPerformance: true,
        );
        await source.management.unlock('0001');
        expect(
          await source.database.read((db) => db.query('store_settings')),
          before,
        );
        await source.database.read(DatabaseValidation.integrity);

        final recovery = BackupService.newRecoveryCode();
        await platform.saveSecret(BackupMode.safe.keyName, recovery);
        final scope = await source.settings.settingsSearchScope();
        expect(
          await SettingsSearchHistory(scope, platform: platform).read(),
          contains('admin fee'),
        );
        for (final mode in BackupMode.values) {
          debugPrint('M5131_NATIVE_STAGE backup ${mode.name}');
          if (mode == BackupMode.simple) {
            await source.backups.selectMode(mode, acknowledged: true);
          }
          final archive = await source.backups.create();
          final target = AppServices(open(mode.name), backupPlatform: platform);
          BackupInspection? inspection;
          try {
            await target.management.configure(
              'SYNTHETIC RESTORE',
              '0009',
              '0009',
            );
            await target.management.unlock('0009');
            inspection = await target.backups.inspect(
              archive.file,
              mode == BackupMode.safe ? recovery : '',
            );
            await target.management.reauthenticate('0009', 'restore');
            await target.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
            final restored = AppServices(
              target.database,
              backupPlatform: platform,
            );
            await restored.management.unlock('0001');
            expect(
              await restored.database.read((db) => db.query('store_settings')),
              before,
            );
            await restored.database.read(DatabaseValidation.integrity);
            final targetScope = await restored.settings.settingsSearchScope();
            expect(targetScope, isNot(scope));
            expect(
              await SettingsSearchHistory(
                targetScope,
                platform: platform,
              ).read(),
              isEmpty,
            );
          } finally {
            await inspection?.dispose();
            await target.database.close();
          }
        }
        debugPrint(
          'M5131_SETTINGS_RESULT ${jsonEncode({...measurements, 'safe': true, 'simple': true, 'historyLocal': true, 'mode': kProfileMode ? 'profile' : 'debug'})}',
        );
      } finally {
        await source.database.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 14)),
  );
}
