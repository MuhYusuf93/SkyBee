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
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/payroll/application/payroll_export.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import 'support/m5172_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android integration fixture required');
  }
  test(
    'P27–P30 migrate V88 and stage valid and inconsistent authenticated Safe payroll archives',
    () async {
      final token = DateTime.now().millisecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$token');
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m5172_payroll_');
      final coordinators = <DatabaseCoordinator>[];
      final archives = <File>[];
      final clock = StoreClock(
        now: () => DateTime.utc(2026, 12, 30, 11),
        elapsedMilliseconds: () => 0,
      );
      AppServices open(String name, int schema) {
        final path = '${root.path}/$name.db';
        final db = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'm5172-$token-$name',
            platform: platform,
          ),
        );
        coordinators.add(db);
        return AppServices(db, clock: clock, backupPlatform: platform);
      }

      Future<void> provision(AppServices app, String name) async {
        await app.management.configure(name, '0001', '0001');
        await app.management.unlock('0001');
      }

      try {
        final old = open('donor', 88);
        await provision(old, 'Synthetic V88 store');
        final prior = await old.database.read(
          (db) => db.query('store_settings'),
        );
        await old.database.close();
        final donor = open('donor', Schema.version);
        await donor.management.unlock('0001');
        expect(await donor.payroll.enabled(), false);
        expect(
          await donor.database.read((db) => db.query('store_settings')),
          prior,
        );
        final data = await seedPayrollFixture(donor);
        await assertPayrollFixture(
          donor,
          data.slip,
          data.draft,
          data.unpaid,
          data.reversed,
        );
        final pdf = await payrollPdf(
          await donor.payroll.detail(data.slip),
          language: 'id',
          issuedOn: '2026-12-30',
        );
        expect(pdf.length, greaterThan(900));
        var recipient = open('recipient', Schema.version);
        await provision(recipient, 'Synthetic recipient');
        final recovery = BackupService.newRecoveryCode();
        final valid = await donor.backups.create(code: recovery);
        archives.add(valid.file);
        final inspection = await recipient.backups.inspect(
          valid.file,
          recovery,
        );
        final oldGrant = recipient.payroll.grant;
        await recipient.management.reauthenticate('0001', 'restore');
        await recipient.backups.restore(
          inspection,
          confirmReplaceAndDrafts: true,
        );
        await recipient.management.unlock('0001');
        await expectLater(
          recipient.payroll.recheck(oldGrant),
          throwsA(isA<AppError>()),
        );
        await recipient.database.close();
        recipient = open('recipient', Schema.version);
        await recipient.management.unlock('0001');
        await assertPayrollFixture(
          recipient,
          data.slip,
          data.draft,
          data.unpaid,
          data.reversed,
        );
        expect(
          await recipient.employees
              .detail(data.employee)
              .then((row) => row.archived),
          true,
        );
        await corruptPayrollFixture(donor, data.slip);
        final invalid = await donor.backups.create(code: recovery);
        archives.add(invalid.file);
        final generation = recipient.database.generation;
        await expectLater(
          recipient.backups.inspect(invalid.file, recovery),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'business error',
              'backupPayrollInvalid',
            ),
          ),
        );
        expect(recipient.database.generation, generation);
        await assertPayrollFixture(
          recipient,
          data.slip,
          data.draft,
          data.unpaid,
          data.reversed,
        );
        debugPrint(
          'M5172_RESULT {"v88Upgrade":true,"safeArchive":true,"safeRestore":true,"invalidRejected":true,"recipientIntact":true,"pdf":true,"xlsx":true,"reopened":true,"oldGrantRevoked":true}',
        );
      } finally {
        for (final db in coordinators) {
          await db.close();
        }
        for (final file in archives) {
          if (await file.exists()) await file.delete();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
