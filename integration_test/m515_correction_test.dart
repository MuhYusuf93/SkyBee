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
import '../test/support/m515_correction_fixture.dart';
import '../test/support/m515_finance_fixture.dart';
import '../test/support/m515_missing_posting.dart';

void main() => register74();

void register74({int restoreSchema = 74}) {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained finance fixture required');
  }
  testWidgets(
    'M515 correction native acceptance',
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
            keyName: 'm515c-$nonce-${File(path).uri.pathSegments.last}',
            platform: platform,
          ),
        );
        if (const bool.fromEnvironment('KASIR_M515_CORRECTION_PERF')) {
          final perf = await m513PaymentPerf(
            parent,
            (path, version, timing) => open(path, version, timing: timing),
            platform,
            financeBenchmarkSchema: 74,
            taxBenchmark: true,
            taxSearchBenchmark: false,
            activateFinance: (app) async {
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
              'M510_SAMPLE ${jsonEncode({'mode': mode, 'submit': stats['submit']})}',
            ),
          );
          debugPrint(
            'M515C_RESULT ${jsonEncode({'catalog': perf['catalog'], 'history': perf['history'], 'warm': perf['samples'], 'samples': 5})}',
          );
          return;
        }

        final root = await parent.createTemp('m515_correction_');
        var db = open('${root.path}/source.db', 73);
        final target = open('${root.path}/target.db', restoreSchema);
        try {
          final donor = AppServices(db, backupPlatform: platform);
          final seed = await seedV73(donor);
          final code = BackupService.newRecoveryCode();
          await platform.saveSecret(BackupMode.safe.keyName, code);
          final old = await donor.backups.create();
          await db.close();
          db = open('${root.path}/source.db', 74);
          final app = AppServices(db, backupPlatform: platform);
          await app.management.unlock(correctionPin);
          expect(
            (await app.finance.summary()).balance[seed.first],
            financeMicros(600000),
          );
          expect(
            await db.read((sql) => sql.query('finance_cash_corrections')),
            hasLength(1),
          );
          final targetApp = AppServices(target, backupPlatform: platform);
          await targetApp.management.configure(
            'SYNTHETIC TARGET',
            '0009',
            '0009',
          );
          await targetApp.management.unlock('0009');
          final oldInspection = await targetApp.backups.inspect(old.file, code);
          try {
            await targetApp.management.reauthenticate('0009', 'restore');
            await targetApp.backups.restore(
              oldInspection,
              confirmReplaceAndDrafts: true,
            );
          } finally {
            await oldInspection.dispose();
          }
          await targetApp.management.unlock(correctionPin);
          expect(
            (await targetApp.finance.summary()).balance[seed.first],
            financeMicros(600000),
          );
          await exerciseV74Cash(app, seed.product, seed.second);
          await app.management.reauthenticate(correctionPin, financePurpose);
          final bank = correctionId();
          await app.finance.saveAccount(
            generation: db.generation,
            name: 'Public Bank B',
            kind: 'bank',
            opening: (operation: bank, minor: 2000000),
            proof: app.management.claimFresh(financePurpose),
          );
          final candidate = await app.backups.create();
          final currentInspection = await targetApp.backups.inspect(
            candidate.file,
            code,
          );
          try {
            await targetApp.management.reauthenticate(correctionPin, 'restore');
            await targetApp.backups.restore(
              currentInspection,
              confirmReplaceAndDrafts: true,
            );
          } finally {
            await currentInspection.dispose();
          }
          await targetApp.management.unlock(correctionPin);
          expect(
            (await targetApp.finance.summary()).balance[bank],
            financeMicros(2000000),
          );

          final victim = await correctionSale(app, seed.product);
          final id = 'sale:${victim.id.value}';
          await db.transaction((sql) => removeFinancePosting(sql, id));
          final corrupt = await app.backups.create();
          final before = await target.read(DatabaseValidation.fingerprint);
          await expectLater(
            targetApp.backups.inspect(corrupt.file, code),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'reason',
                'backupFinanceInvalid',
              ),
            ),
          );
          expect(await target.read(DatabaseValidation.fingerprint), before);
          debugPrint(
            'M515C_RESULT ${jsonEncode({
              'schema': 74,
              'restoreSchema': restoreSchema,
              'cashCorrectionMinor': 100000,
              'newBankMinor': 2000000,
              'archivesRestored': ['safe73', 'safe74'],
              'missingPostingRejected': true,
              'targetPreserved': true,
            })}',
          );
        } finally {
          await db.close();
          await target.close();
          await root.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
