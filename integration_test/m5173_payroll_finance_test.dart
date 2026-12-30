import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/demo/skybee_upgrade_audit.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import 'support/m5172_fixture.dart';
import 'support/m5173_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android fixture required');
  }
  const legacy = bool.fromEnvironment('KASIR_M5173_LEGACY');
  test(
    'Payroll Finance migration, Safe restore and cashier regression',
    () async {
      final token = DateTime.now().millisecondsSinceEpoch;
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m5173_finance_');
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$token');
      final clock = StoreClock(
        now: () => DateTime.utc(2026, 12, 30, 11),
        elapsedMilliseconds: () => 0,
      );
      final opened = <AppServices>[];
      final archives = <File>[];
      AppServices open(String name, [int schema = Schema.version]) {
        final path = '${root.path}/$name.db';
        final app = AppServices(
          DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            schemaVersion: schema,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              path,
              keyName: 'm5173-$token-$name',
              platform: platform,
            ),
          ),
          clock: clock,
          backupPlatform: platform,
        );
        opened.add(app);
        return app;
      }

      Future<void> ready(AppServices app) async {
        await app.management.configure(
          'Synthetic SQLCipher workspace',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
      }

      try {
        final recovery = BackupService.newRecoveryCode();
        final old = open('donor', 90);
        await ready(old);
        final original = await seedPayrollFixture(old);
        if (legacy) {
          archives.add((await old.backups.create(code: recovery)).file);
        }
        final originalFacts = await old.database.read(
          SkybeeUpgradeAudit.capture,
        );
        await old.database.close();
        final donor = open('donor');
        final verified = await donor.database.read(
          (db) => SkybeeUpgradeAudit.verify(db, originalFacts),
        );
        expect(verified['allExistingFactsMatch'], true);
        await donor.management.unlock('0001');
        await assertPayrollFixture(
          donor,
          original.slip,
          original.draft,
          original.unpaid,
          original.reversed,
        );
        expect(await donor.payroll.financeStatus(), (
          financeOpen: false,
          cutover: null,
        ));
        expect(
          await donor.database.read((db) => db.query('finance_payroll_posts')),
          isEmpty,
        );
        final data = legacy
            ? null
            : await seedPayrollJournal(
                donor,
                nativeBoundaryFacts: true,
                exerciseReconciliation: true,
              );
        if (!legacy) {
          archives.add((await donor.backups.create(code: recovery)).file);
        }
        var recipient = open('recipient');
        await ready(recipient);
        final staleGrant = recipient.payroll.grant;
        final inspection = await recipient.backups.inspect(
          archives.first,
          recovery,
        );
        await recipient.management.reauthenticate('0001', 'restore');
        await recipient.backups.restore(
          inspection,
          confirmReplaceAndDrafts: true,
        );
        await expectLater(
          recipient.payroll.recheck(staleGrant),
          throwsA(isA<AppError>()),
        );
        await recipient.database.close();
        recipient = open('recipient');
        await recipient.management.unlock('0001');
        if (data == null) {
          await assertPayrollFixture(
            recipient,
            original.slip,
            original.draft,
            original.unpaid,
            original.reversed,
          );
          expect(
            await recipient.database.read(
              (db) => db.query('finance_payroll_posts'),
            ),
            isEmpty,
          );
        } else {
          await assertPayrollJournal(recipient, data);
          await assertHistoricalExpenseChain(recipient);
          expect(await payrollBoundaryFactsPresent(recipient), isTrue);
          await corruptHistoricalExpenseChronology(donor);
          archives.add((await donor.backups.create(code: recovery)).file);
          final generation = recipient.database.generation;
          const archiveError = 'backupFinanceInvalid';
          await expectLater(
            recipient.backups.inspect(archives.last, recovery),
            throwsA(
              isA<FormatException>().having(
                (error) => error.message,
                'message',
                archiveError,
              ),
            ),
          );
          expect(recipient.database.generation, generation);
          await assertHistoricalExpenseChain(recipient);
          await corruptHistoricalExpenseChronology(donor, undo: true);
          await corruptPayrollJournal(donor, data.correction);
          archives.add((await donor.backups.create(code: recovery)).file);
          await expectLater(
            recipient.backups.inspect(archives.last, recovery),
            throwsA(
              isA<FormatException>().having(
                (error) => error.message,
                'message',
                'backupFinanceInvalid',
              ),
            ),
          );
          expect(recipient.database.generation, generation);
          await assertPayrollJournal(recipient, data);
        }
        await checkPayrollCashier(recipient);
        debugPrint(
          'M5173_RESULT {"v90Migration":true,"legacyArchive":$legacy,"safeRestore":true,"wrongLegRejected":${!legacy},"relinkChronologyRejected":${!legacy},"relinkReopened":${!legacy},"cashier":true,"reopened":true,"drawerInvestor":${!legacy},"staleGrantRejected":true}',
        );
      } finally {
        for (final app in opened) {
          await app.database.close();
        }
        for (final file in archives) {
          if (await file.exists()) await file.delete();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 14)),
  );
}
