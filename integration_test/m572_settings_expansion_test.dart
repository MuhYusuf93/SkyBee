import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m572_settings_expansion_suite.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated settings fixture required');
  }
  final namespace = 'test-m51-$nonce';
  final platform = KasirPlatform(fixtureNamespace: namespace);

  m572SettingsExpansionSuite(
    () async {
      final root = Directory('${await getDatabasesPath()}/m572-d1-$nonce');
      await root.create();
      final path = '${root.path}/settings.db';
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          encryption: EncryptedDatabase(
            path,
            keyName: 'settings',
            platform: platform,
          ),
        ),
        backupPlatform: platform,
      );
      await app.management.configure('Synthetic D07 store', '0001', '0001');
      await app.management.unlock('0001');
      return app;
    },
    (app) async {
      await app.database.close();
      final path = app.database.databasePath;
      await File(path).parent.delete(recursive: true);
      final secrets = Directory(
        '${Directory(await getDatabasesPath()).parent.path}/no_backup',
      );
      if (await secrets.exists()) {
        await for (final entry in secrets.list(followLinks: false)) {
          final name = entry.uri.pathSegments.last;
          if (entry is File && name.startsWith('secret-$namespace-')) {
            await const KasirPlatform().removeSecret(name.substring(7));
          }
        }
      }
    },
  );
  unawaited(
    binding.allTestsPassed.future.then((passed) async {
      final data = Directory(await getDatabasesPath()).parent;
      await File('${data.path}/cache/m572-d1-$nonce.json').writeAsString(
        jsonEncode({'result': passed ? 'PASS' : 'FAIL', 'suite': 'D-07'}),
        flush: true,
      );
    }),
  );
}
