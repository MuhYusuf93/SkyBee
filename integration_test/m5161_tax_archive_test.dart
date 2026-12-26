import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m515_correction_fixture.dart';
import '../test/support/m5153_business_report_fixture.dart';
import '../test/support/m515_finance_fixture.dart';
import '../test/support/m5161_refinement_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const nonce = String.fromEnvironment('SKYBEE_INTEGRITY_FIXTURE');
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^\d{10}$').hasMatch(nonce)) {
    throw StateError('Isolated tax archive fixture required');
  }
  testWidgets(
    'safe and simple restore preserve the collective journal and its children',
    (t) async {
      await t.runAsync(() async {
        final watch = Stopwatch()..start();
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final root = await Directory(
          '${await databaseFactory.getDatabasesPath()}/collective-archive-$nonce',
        ).create();
        var now = DateTime.utc(2026, 1, 1);
        AppServices open(String file) {
          final path = '${root.path}/$file.db';
          return AppServices(
            DatabaseCoordinator(
              factory: databaseFactory,
              databasePath: path,
              gate: const AndroidDatabaseGate(),
              encryption: EncryptedDatabase(
                path,
                keyName: 'collective-$nonce-$file',
                platform: platform,
              ),
            ),
            clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
            backupPlatform: platform,
          );
        }

        final source = open('source'), target = open('target');
        try {
          await exerciseTaxRefinement(source, (value) => now = value);
          final history = await source.finance.taxBatchHistory();
          expect(history, hasLength(2));
          final details = await source.finance.taxBatchDetails(
            history.first['id'] as String,
          );
          expect(details.map((row) => row['amount']), [10000, 5000]);
          await target.management.configure(
            'Synthetic collective archive target',
            correctionPin,
            correctionPin,
          );
          final code = BackupService.newRecoveryCode();
          await source.backups.selectMode(
            BackupMode.simple,
            acknowledged: true,
          );
          for (final (mode, phrase) in [
            (BackupMode.simple, ''),
            (BackupMode.safe, code),
          ]) {
            final archive = await source.backups.create(
              mode: mode,
              code: phrase,
            );
            await target.management.unlock(correctionPin);
            final inspection = await target.backups.inspect(
              archive.file,
              phrase,
            );
            await target.management.reauthenticate(correctionPin, 'restore');
            await target.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
            await target.management.unlock(correctionPin);
            expect(await target.finance.taxBatchHistory(), history);
            expect(
              await target.finance.taxBatchDetails(
                history.first['id'] as String,
              ),
              details,
            );
            expect(
              await target.finance.recordedTaxOverpayment(),
              BigInt.from(5000),
            );
            final report = await target.finance.businessReport(
              BusinessReport.overview,
              (
                first: CalendarDate('2026-01-01'),
                last: CalendarDate('2026-02-02'),
              ),
            );
            expect(
              businessValue(report, BusinessMetric.taxOverpaid),
              financeMicros(5000),
            );
          }
          debugPrint(
            'M5161_TAX_ARCHIVE_RESULT ${jsonEncode({'schema': target.database.schemaVersion, 'totalMs': watch.elapsedMilliseconds, 'safeRestore': true, 'simpleRestore': true, 'taxBatchRestored': true})}',
          );
        } finally {
          await source.database.close();
          await target.database.close();
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
