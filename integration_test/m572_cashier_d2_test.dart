import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/printer/application/printer_settings_service.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m572_cashier_suite.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated cashier fixture required');
  }
  final namespace = 'test-m51-$nonce';
  final platform = KasirPlatform(fixtureNamespace: namespace);
  Future<Directory> root() async =>
      Directory('${await getDatabasesPath()}/m572-d2-$nonce');

  Future<AppServices> open(String name, {int version = Schema.version}) async {
    final folder = Directory('${(await root()).path}/$name');
    await folder.create(recursive: true);
    final path = '${folder.path}/cashier.db';
    return AppServices(
      DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        schemaVersion: version,
        encryption: EncryptedDatabase(path, keyName: name, platform: platform),
      ),
      backupPlatform: platform,
    );
  }

  Future<void> configure(AppServices app) async {
    await app.management.configure('Synthetic D.2 cashier', '0001', '0001');
    await app.management.unlock('0001');
  }

  m572FavoriteSuite(sampleFrames: true);
  m572CashierMenuSuite(
    () async {
      final app = await open('routes');
      await configure(app);
      return app;
    },
    (app) => app.database.close(),
    authorize: (app) => app.management.unlock('0001'),
  );

  testWidgets(
    'D-01 encrypted existing-store migration and backup compatibility',
    (tester) async {
      await tester.runAsync(() async {
        var app = await open('upgrade', version: 63);
        try {
          await configure(app);
          final profile = await app.settings.storeProfile();
          final customized = profile.values.ui.copyWith(
            debts: true,
            returns: false,
            favorites: false,
            credit: false,
            qris: false,
          );
          await app.settings.saveStoreUiPreferences(
            customized,
            expectedRevision: profile.revision,
          );
          final code = 'ab' * 32;
          final archive = await app.backups.create(code: code);
          expectSync(archive.manifest.schema, 63);
          await app.database.close();
          app = await open('upgrade');
          await app.management.unlock('0001');

          Future<void> verify(AppServices subject) async {
            final actual = (await subject.settings.storeProfile()).values.ui;
            expectSync(actual.flags, customized.flags);
            expectSync(actual.checkoutFlags, customized.checkoutFlags);
            await subject.database.read((db) async {
              await EncryptedDatabase.requireCipher(db);
              await DatabaseValidation.integrity(db);
              expectSync(await db.getVersion(), 64);
            });
          }

          await verify(app);
          expectSync(
            (await app.cashierPrinters.selectedConnection()).state,
            PrinterConnectionState.unregistered,
          );
          final currentArchive = await app.backups.create(code: code);
          expectSync(currentArchive.manifest.schema, 64);
          for (final source in [archive, currentArchive]) {
            final restored = await open('restore-${source.manifest.schema}');
            try {
              await restored.onboarding.load(forWizard: true);
              final preview = await restored.backups.inspectBeforeSetup(
                source.file,
                code,
              );
              try {
                await restored.backups.restoreBeforeSetup(
                  preview,
                  confirmed: true,
                );
              } finally {
                await preview.dispose();
              }
              await restored.management.unlock('0001');
              await verify(restored);
            } finally {
              await restored.database.close();
            }
          }
        } finally {
          await app.database.close();
        }
      });
    },
  );

  unawaited(
    binding.allTestsPassed.future.then((passed) async {
      final databaseRoot = Directory(await getDatabasesPath());
      try {
        final keys = Directory('${databaseRoot.parent.path}/no_backup');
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
        '${databaseRoot.parent.path}/cache/m572-d2-$nonce.json',
      ).writeAsString(
        jsonEncode({
          'result': passed ? 'PASS' : 'FAIL',
          'suite': 'D.2',
          'checks': binding.results.map(
            (name, outcome) =>
                MapEntry(name, outcome == 'success' ? 'PASS' : 'FAIL'),
          ),
        }),
        flush: true,
      );
    }),
  );
}
