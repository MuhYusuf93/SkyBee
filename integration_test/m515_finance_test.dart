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
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m513_payment_perf.dart';
import '../test/support/m515_finance_fixture.dart';

void main() => register73();

void register73({int restoreSchema = 73}) {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained finance fixture required');
  }

  testWidgets(
    'M515 SQLCipher migration, journal and archive',
    (tester) async {
      await tester.runAsync(() async {
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final parent = Directory(await databaseFactory.getDatabasesPath());
        DatabaseCoordinator open(
          String path,
          int schema, {
          PaymentPerfTiming? timing,
        }) => DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          onLeaseTiming: timing,
          encryption: EncryptedDatabase(
            path,
            keyName: 'm515-$nonce-${File(path).uri.pathSegments.last}',
            platform: platform,
          ),
        );

        if (const bool.fromEnvironment('KASIR_M515_PERF')) {
          final perf = await m513PaymentPerf(
            parent,
            (path, version, timing) => open(path, version, timing: timing),
            platform,
            taxBenchmark: true,
            taxSearchBenchmark: false,
            onTaxSample: (mode, stats) {
              debugPrint(
                "M510_SAMPLE ${jsonEncode({'mode': mode, 'submit': stats['submit']})}",
              );
            },
            activateFinance: (app) async {
              // Map the same nonsensitive synthetic instruments used by the
              // established tax checkout benchmark.
              await app.management.unlock('0001');
              for (final (method, type) in [
                ('transfer', 'bank'),
                ('qris', 'pending'),
              ]) {
                await app.finance.saveAccount(
                  generation: app.database.generation,
                  name: method,
                  kind: type,
                );
                final summary = await app.finance.summary();
                final target = summary.accounts.singleWhere(
                  (a) => a['name'] == method,
                );
                final source = (await app.finance.mappings()).singleWhere(
                  (a) => a['id'] == method,
                );
                await app.management.reauthenticate('0001', financePurpose);
                await app.finance.map(
                  generation: summary.generation,
                  method: method,
                  methodRevision: source['revision'] as int,
                  previousEpoch: null,
                  account: target['id'] as String,
                  accountRevision: target['revision'] as int,
                  proof: app.management.claimFresh(financePurpose),
                );
              }
              final watch = Stopwatch()..start();
              final preview = await app.finance.previewOpening();
              await app.management.reauthenticate('0001', financePurpose);
              await app.finance.activate(preview, {
                for (final a in preview.accounts) a['id'] as String: 0,
              }, proof: app.management.claimFresh(financePurpose));
              debugPrint(
                'M515 cutover fixture elapsed_ms=${watch.elapsedMilliseconds}',
              );
            },
          );
          debugPrint(
            'M515_RESULT ${jsonEncode({'catalog': perf['catalog'], 'history': perf['history'], 'warm': perf['samples'], 'order': perf['order'], 'samples': 5})}',
          );
          return;
        }

        final root = await parent.createTemp('m515_finance_fixture_');
        final path = '${root.path}/source.db';
        var database = open(path, 72);
        try {
          final legacy = AppServices(database, backupPlatform: platform);
          final seed = await seedFinance(legacy);
          final safeCode = BackupService.newRecoveryCode();
          await platform.saveSecret(BackupMode.safe.keyName, safeCode);

          Future<void> roundtrip(
            AppServices source,
            String label, {
            bool simple = false,
          }) async {
            final target = open('${root.path}/$label.db', restoreSchema);
            final restore = AppServices(target, backupPlatform: platform);
            BackupInspection? inspection;
            try {
              if (simple) {
                await source.backups.selectMode(
                  BackupMode.simple,
                  acknowledged: true,
                );
              }
              final archive = await source.backups.create();
              await restore.management.configure(
                'SYNTHETIC TARGET',
                '0009',
                '0009',
              );
              await restore.management.unlock('0009');
              if (label == 'safe73') {
                final baseline = await target.read(
                  DatabaseValidation.fingerprint,
                );
                final corrupted = File('${root.path}/corrupt.kasirbackup');
                final bytes = await archive.file.readAsBytes();
                bytes[bytes.length - 1] ^= 1;
                await corrupted.writeAsBytes(bytes, flush: true);
                await expectLater(
                  restore.backups.inspect(corrupted, safeCode),
                  throwsA(anything),
                );
                expect(
                  await target.read(DatabaseValidation.fingerprint),
                  baseline,
                );
              }
              inspection = await restore.backups.inspect(
                archive.file,
                simple ? '' : safeCode,
              );
              await restore.management.reauthenticate('0009', 'restore');
              await restore.backups.restore(
                inspection,
                confirmReplaceAndDrafts: true,
              );
              final reopened = AppServices(target, backupPlatform: platform);
              await reopened.management.unlock('0001');
              final summary = await reopened.finance.summary();
              if (source.database.schemaVersion == 72) {
                expect(summary.opening, isNull);
                expect(
                  (await reopened.suppliers.invoice(seed.invoice)).remaining,
                  1000000,
                );
              } else {
                expect(summary.opening, isNotNull);
                final original = await source.finance.summary();
                final expected = {...original.balance};
                if (restoreSchema >= 74) {
                  // V74 compensates the V73 Campuran cash leg when physical tracking was off.
                  // The restore must retain the original facts and expose the correction.
                  final drawer =
                      original.accounts.singleWhere(
                            (row) => row['kind'] == 'drawer',
                          )['id']
                          as String;
                  final correction = financeMicros(72000);
                  expected[drawer] =
                      (expected[drawer] ?? BigInt.zero) + correction;
                  expected['unassigned'] = expected['unassigned']! - correction;
                  final before =
                      (await source.database.read(
                            DatabaseValidation.fingerprint,
                          ))['tables']
                          as Map;
                  final restored =
                      (await target.read(
                            DatabaseValidation.fingerprint,
                          ))['tables']
                          as Map;
                  for (final table in [
                    'entries',
                    'lines',
                    'accounts',
                    'mappings',
                    'opening',
                  ]) {
                    expect(
                      restored['finance_$table'],
                      before['finance_$table'],
                      reason: table,
                    );
                  }
                }
                expect(summary.balance, expected);
              }
              await target.read(DatabaseValidation.integrity);
            } finally {
              await inspection?.dispose();
              await target.close();
            }
          }

          await roundtrip(legacy, 'safe72');
          final before = await database.read(DatabaseValidation.fingerprint);
          await database.close();
          database = open(path, 73);
          final migration = Stopwatch()..start();
          await database.read(DatabaseValidation.integrity);
          migration.stop();
          final after = await database.read(DatabaseValidation.fingerprint);
          final original = before['tables'] as Map;
          final migrated = after['tables'] as Map;
          expect({
            for (final key in original.keys) key: migrated[key],
          }, original);

          final app = AppServices(database, backupPlatform: platform);
          final facts = await exerciseFinance(app, seed, full: false);
          await roundtrip(app, 'safe73');
          await roundtrip(app, 'simple73', simple: true);
          debugPrint(
            'M515_RESULT ${jsonEncode({
              ...facts,
              'schema': 73,
              'restoreSchema': restoreSchema,
              'tables': original.length,
              'migrationMs': migration.elapsedMilliseconds,
              'archives': ['safe72', 'safe73', 'simple73'],
              'corruptArchivePreservedTarget': true,
            })}',
          );
        } finally {
          await database.close();
          await root.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
