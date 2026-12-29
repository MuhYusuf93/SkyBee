import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/payroll/application/payroll_export.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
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
  const refinement = bool.fromEnvironment('KASIR_M5172_REFINEMENT');
  const legacy = bool.fromEnvironment('KASIR_M5172_LEGACY_ARCHIVE');
  test(
    'Migrate payroll and stage valid and inconsistent authenticated Safe archives',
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
        final old = open('donor', refinement ? 89 : 88);
        await provision(
          old,
          refinement ? 'Synthetic V89 store' : 'Synthetic V88 store',
        );
        final oldFixture = refinement ? await seedPayrollFixture(old) : null;
        final recovery = BackupService.newRecoveryCode();
        final legacyArchive = legacy
            ? await old.backups.create(code: recovery)
            : null;
        if (refinement) debugPrint('M5172_SAFE_STAGE donor_ready');
        if (legacyArchive != null) archives.add(legacyArchive.file);
        final prior = await old.database.read(
          (db) => db.query('store_settings'),
        );
        await old.database.close();
        final donor = open('donor', Schema.version);
        await donor.management.unlock('0001');
        expect(await donor.payroll.enabled(), refinement);
        expect(
          await donor.database.read((db) => db.query('store_settings')),
          prior,
        );
        final data = oldFixture ?? await seedPayrollFixture(donor);
        final corrected = refinement && !legacy;
        if (corrected) {
          await correctFixtureAdvance(donor, data.slip);
          final draft = await donor.payroll.detail(data.draft);
          final saved = await donor.payroll.saveDraft(
            draft.id,
            draft.period,
            draft.employee,
            draft.employmentPeriod,
            PayrollInput(
              days: draft.input.days,
              components: draft.input.components,
              unitsConfirmed: true,
            ),
            operation: const IdGenerator().next().value,
            expectedRevision: draft.revision,
          );
          expect(saved.snapshot['contract'], 2);
        }
        await assertPayrollFixture(
          donor,
          data.slip,
          data.draft,
          data.unpaid,
          data.reversed,
          correction: corrected,
        );
        final pdf = await payrollPdf(
          await donor.payroll.detail(data.slip),
          language: 'id',
          issuedOn: '2026-12-30',
        );
        expect(pdf.length, greaterThan(900));
        var recipient = open('recipient', Schema.version);
        await provision(recipient, 'Synthetic recipient');
        final valid =
            legacyArchive ?? await donor.backups.create(code: recovery);
        if (legacyArchive == null) archives.add(valid.file);
        if (refinement) debugPrint('M5172_SAFE_STAGE valid_archive_ready');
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
        if (refinement) debugPrint('M5172_SAFE_STAGE valid_promoted');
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
          correction: corrected,
        );
        if (refinement) {
          expect(
            (await recipient.payroll.detail(data.draft)).snapshot['contract'],
            corrected ? 2 : isNull,
          );
        }
        expect(
          await recipient.employees
              .detail(data.employee)
              .then((row) => row.archived),
          true,
        );
        if (refinement) {
          await omitFixtureComponent(donor, data.draft);
        } else {
          await corruptPayrollFixture(donor, data.slip);
        }
        final invalid = await donor.backups.create(code: recovery);
        archives.add(invalid.file);
        final generation = recipient.database.generation;
        final settingsBefore = await recipient.database.read(
          (db) => db.query('store_settings'),
        );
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
        expect(
          await recipient.database.read((db) => db.query('store_settings')),
          settingsBefore,
        );
        if (refinement) debugPrint('M5172_SAFE_STAGE omission_rejected');
        await assertPayrollFixture(
          recipient,
          data.slip,
          data.draft,
          data.unpaid,
          data.reversed,
          correction: corrected,
        );
        final cashier = refinement
            ? await checkPayrollCashier(recipient)
            : null;
        if (refinement) {
          expect(
            (await recipient.database.read(
              (db) => db.rawQuery('PRAGMA user_version'),
            )).single.values.single,
            90,
          );
          debugPrint(
            'M5172_REFINEMENT_RESULT {"legacyV89Archive":$legacy,"migratedV89":true,"safeRestore":true,"allocationCorrection":$corrected,"omissionRejected":true,"recipientIntact":true,"cashier":${cashier != null}}',
          );
        }
        debugPrint(
          'M5172_RESULT {"v88Upgrade":${!refinement},"v89Upgrade":$refinement,"safeArchive":true,"safeRestore":true,"invalidRejected":true,"recipientIntact":true,"pdf":true,"xlsx":true,"reopened":true,"oldGrantRevoked":true}',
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
