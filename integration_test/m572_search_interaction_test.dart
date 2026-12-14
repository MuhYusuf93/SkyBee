import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m572_search_suite.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated cashier search fixture required');
  }
  final namespace = 'test-m51-$nonce';
  final platform = KasirPlatform(fixtureNamespace: namespace);
  Future<Directory> root() async =>
      Directory('${await getDatabasesPath()}/m572-d3-$nonce');
  var sequence = 0;
  final measurements = <String, Object?>{};

  m572SearchSuite(
    () async {
      final folder = await root();
      await folder.create(recursive: true);
      final name = 'search-${sequence++}';
      final path = '${folder.path}/$name.db';
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          encryption: EncryptedDatabase(
            path,
            keyName: name,
            platform: platform,
          ),
        ),
        backupPlatform: platform,
      );
      await app.management.configure('Synthetic D.3 store', '0001', '0001');
      return app;
    },
    (app) async {
      try {
        await app.database.read((db) async {
          await EncryptedDatabase.requireCipher(db);
          await DatabaseValidation.integrity(db);
          if (await db.getVersion() != 64) {
            throw StateError('Unexpected schema');
          }
        });
      } finally {
        await app.database.close();
      }
    },
    report: measurements.addAll,
  );

  unawaited(
    binding.allTestsPassed.future.then((passed) async {
      final databases = Directory(await getDatabasesPath());
      try {
        final keys = Directory('${databases.parent.path}/no_backup');
        if (await keys.exists()) {
          await for (final entity in keys.list(followLinks: false)) {
            final name = entity.uri.pathSegments.last;
            if (entity is File && name.startsWith('secret-$namespace-')) {
              await const KasirPlatform().removeSecret(name.substring(7));
            }
          }
        }
        final directory = await root();
        if (await directory.exists()) await directory.delete(recursive: true);
      } on Object {
        passed = false;
      }
      await File(
        '${databases.parent.path}/cache/m572-d3-$nonce.json',
      ).writeAsString(
        jsonEncode({
          'result': passed ? 'PASS' : 'FAIL',
          'checks': binding.results.map(
            (name, outcome) =>
                MapEntry(name, outcome == 'success' ? 'PASS' : 'FAIL'),
          ),
          'measurements': measurements,
        }),
        flush: true,
      );
    }),
  );
}
