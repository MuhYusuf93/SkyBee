import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m513_payment_perf.dart';
import '../test/support/m5151_manual_fixture.dart';
import '../test/support/m515_correction_fixture.dart';
import 'm514_tax_test.dart' as tax;
import 'm515_finance_test.dart' as foundation;
import 'm515_correction_test.dart' as correction;
import 'm5151_finance_ui_test.dart' as finance_ui;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained finance fixture required');
  }

  if (const bool.fromEnvironment('KASIR_M5151_DV_CATCHUP')) {
    tax.register72(restoreSchema: manualFinanceVersion);
    foundation.register73(restoreSchema: manualFinanceVersion);
    correction.register74(restoreSchema: manualFinanceVersion);
  }

  if (const bool.fromEnvironment('KASIR_M5151_DV_FOLLOWUP')) {
    foundation.register73(restoreSchema: manualFinanceVersion);
    finance_ui.main();
    return;
  }

  testWidgets(
    'M5.15.1 native manual finance, physical drawer, staged restore and migration',
    (tester) async {
      await tester.runAsync(() async {
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final parent = Directory(await databaseFactory.getDatabasesPath());
        final root = await parent.createTemp('m5151_');
        final clock = StoreClock(now: () => DateTime.utc(2026, 12, 21, 5));
        DatabaseCoordinator open(
          String path,
          int version, {
          PaymentPerfTiming? timing,
        }) => DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: version,
          gate: const AndroidDatabaseGate(),
          onLeaseTiming: timing,
          encryption: EncryptedDatabase(
            path,
            keyName: 'm5151-$nonce-${File(path).uri.pathSegments.last}',
            platform: platform,
          ),
        );
        final current = open('${root.path}/current.db', 75);
        final drawer = open('${root.path}/drawer.db', 75);
        var residual = open('${root.path}/residual.db', 73);
        final recipient = open('${root.path}/recipient.db', 75);
        Map<String, Object?>? performance;
        try {
          final source = AppServices(
            current,
            clock: clock,
            backupPlatform: platform,
          );
          if (const bool.fromEnvironment('KASIR_M5151_ARCHIVE_VERSION_ONLY')) {
            await source.management.configure(
              'SYNTHETIC ARCHIVE VERSION',
              correctionPin,
              correctionPin,
            );
            await source.management.unlock(correctionPin);
            final bank = await correctionAccount(source, 'Bank', 'bank');
            await correctionActivate(source, {bank: 0});
            await enableManual(source);
            await source.finance.postManual(
              manualInput(ManualFinanceKind.income, bank),
              generation: current.generation,
            );
            final secret = BackupService.newRecoveryCode();
            await platform.saveSecret(BackupMode.safe.keyName, secret);
            final archive = await source.backups.create();
            final inspection = await source.backups.inspect(
              archive.file,
              secret,
            );
            try {
              expect(inspection.manifest.values['appVersion'], '0.5.15+63');
              expect(
                inspection.manifest.values['schema'],
                manualFinanceVersion,
              );
              debugPrint(
                'M5151_ARCHIVE_VERSION ${jsonEncode({'schema': manualFinanceVersion, 'appVersion': inspection.manifest.values['appVersion'], 'manualArchiveInspected': true})}',
              );
            } finally {
              await inspection.dispose();
            }
            return;
          }
          await exerciseManualFinance(source);
          await exerciseManualDrawer(
            AppServices(drawer, clock: clock, backupPlatform: platform),
          );
          final accounts = await seedArchivedResidual(
            AppServices(residual, clock: clock, backupPlatform: platform),
          );
          await residual.close();
          residual = open('${root.path}/residual.db', 74);
          final old =
              (await residual.read(DatabaseValidation.fingerprint))['tables']
                  as Map;
          await residual.close();
          residual = open('${root.path}/residual.db', 75);
          final newTables =
              (await residual.read(DatabaseValidation.fingerprint))['tables']
                  as Map;
          expect({for (final key in old.keys) key: newTables[key]}, old);
          await exerciseArchivedResidual(
            AppServices(residual, clock: clock, backupPlatform: platform),
            accounts,
          );

          final target = AppServices(
            recipient,
            clock: clock,
            backupPlatform: platform,
          );
          await target.management.configure(
            'SYNTHETIC RECIPIENT',
            correctionPin,
            correctionPin,
          );
          await target.management.unlock(correctionPin);
          final secret = BackupService.newRecoveryCode();
          await platform.saveSecret(BackupMode.safe.keyName, secret);
          await source.management.unlock(correctionPin);
          final archive = await source.backups.create();
          final inspection = await target.backups.inspect(archive.file, secret);
          try {
            await target.management.reauthenticate(correctionPin, 'restore');
            await target.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
          } finally {
            await inspection.dispose();
          }
          await target.management.unlock(correctionPin);
          expect((await target.finance.manualCategories()).length, 17);
          final before = await recipient.read(DatabaseValidation.fingerprint);
          await current.transaction((db) async {
            final sql =
                (await db.rawQuery(
                      "SELECT sql FROM sqlite_master WHERE name='finance_manual_lines_no_update'",
                    )).single.values.single
                    as String;
            await db.execute('DROP TRIGGER finance_manual_lines_no_update');
            await db.rawUpdate(
              "UPDATE finance_manual_lines SET minor=minor*2 WHERE id=(SELECT id FROM finance_manual_transactions ORDER BY sequence LIMIT 1)",
            );
            await db.execute(sql);
          });
          await source.management.unlock(correctionPin);
          final damaged = await source.backups.create();
          await expectLater(
            target.backups.inspect(damaged.file, secret),
            throwsA(isA<FormatException>()),
          );
          expect(await recipient.read(DatabaseValidation.fingerprint), before);

          if (const bool.fromEnvironment('KASIR_M5151_PERF')) {
            final perf = await m513PaymentPerf(
              parent,
              (path, version, timing) => open(path, version, timing: timing),
              platform,
              financeBenchmarkSchema: manualFinanceVersion,
              taxBenchmark: true,
              taxSearchBenchmark: false,
              activateFinance: (app) async {
                await app.management.unlock(correctionPin);
                final drawer = await correctionAccount(
                  app,
                  'Perf drawer',
                  'drawer',
                );
                final bank = await correctionAccount(app, 'Perf bank', 'bank');
                final pending = await correctionAccount(
                  app,
                  'Perf pending',
                  'pending',
                );
                await correctionMap(app, drawer);
                await correctionMap(app, bank, method: 'transfer');
                await correctionMap(app, pending, method: 'qris');
                await correctionActivate(app, {drawer: 0, bank: 0, pending: 0});
              },
              onTaxSample: (mode, stats) => debugPrint(
                'M510_SAMPLE ${jsonEncode({'mode': mode, 'scan': stats['scan'], 'quote': stats['quote'], 'submit': stats['submit']})}',
              ),
            );
            performance = {
              'catalog': perf['catalog'],
              'history': perf['history'],
              'warm': perf['samples'],
            };
          }

          debugPrint(
            'M5151_RESULT ${jsonEncode({'schema': 75, 'manualKinds': ManualFinanceKind.values.length, 'physicalDrawer': true, 'migrationPreservedTables': old.length, 'archivedResidualMinor': 100000, 'safeArchiveRestored': true, 'wrongBalancedPostingRejected': true, 'recipientPreserved': true, 'performance': performance, 'samples': performance == null ? 0 : 5})}',
          );
        } finally {
          await current.close();
          await drawer.close();
          await residual.close();
          await recipient.close();
          await root.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 25)),
  );
}
