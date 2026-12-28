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
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m517_employee_suite.dart' show employeeFeature;
import '../test/support/m517_refinement_suite.dart';
import '../test/support/m517_refinement_widgets.dart';
import 'support/encrypted_fixture_factory.dart';

Future<String> _path() async {
  final root = await Directory(
    await databaseFactory.getDatabasesPath(),
  ).createTemp('m517_refinement_');
  addTearDown(() => root.delete(recursive: true));
  return '${root.path}/m5_regression_517_81.db';
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.17 refinement requires an isolated Android fixture');
  }
  if (const bool.fromEnvironment('KASIR_M517_REFINEMENT_RESTORE')) {
    _restoreTests();
  } else {
    m517RefinementSuite(EncryptedFixtureFactory(), _path);
    m517RefinementWidgets(EncryptedFixtureFactory(), _path);
    test('M517 final domain and widget completion marker', () {
      debugPrint('M517_FINAL_RESULT {"domain":true,"calendarRoutes":true}');
    });
  }
}

void _restoreTests() {
  test(
    'R12 R13 R14 R18 encrypted staging accepts corrected and legacy history and rejects an invalid donor',
    () async {
      final token = DateTime.now().millisecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$token');
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m517_refinement_restore_');
      final coordinators = <DatabaseCoordinator>[];
      var day = 1;

      Future<AppServices> open(String name, int schema) async {
        final file = '${root.path}/$name.db';
        final db = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: file,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            file,
            keyName: 'm517-final-$token-$name',
            platform: platform,
          ),
        );
        coordinators.add(db);
        final app = AppServices(
          db,
          backupPlatform: platform,
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, day, 6),
            elapsedMilliseconds: () => 0,
          ),
        );
        await app.management.configure(
          'M517 synthetic archive $name',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        return app;
      }

      Future<void> restore(
        AppServices target,
        PortableBackup archive,
        String recovery,
        String label,
      ) async {
        debugPrint('M517_FINAL_ARCHIVE inspect $label');
        final candidate = await target.backups.inspect(archive.file, recovery);
        await target.management.reauthenticate('0001', 'restore');
        await target.backups.restore(candidate, confirmReplaceAndDrafts: true);
        await target.management.unlock('0001');
        await target.database.read((db) async {
          expect(await db.getVersion(), 85);
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await db.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
        });
        debugPrint('M517_FINAL_ARCHIVE verified $label');
      }

      try {
        final recipient = await open('recipient', 85);
        final legacy = await open('v84', 84);
        final recovery = BackupService.newRecoveryCode();
        final legacyBackup = await legacy.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        await restore(recipient, legacyBackup, recovery, 'V84 safe');
        expect(await recipient.employees.enabled(), isFalse);

        final donor = await open('v85', 85);
        await employeeFeature(donor, true);
        final original = await donor.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(name: 'Corrected synthetic', job: 'Stock'),
        );
        final older = await donor.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(name: 'Legacy synthetic', job: 'Stock'),
        );
        await appendEmployeeFixtureRevision(donor, older, 'edited', {
          'starts_on': '2026-11-25',
          'effective_on': '2026-11-25',
          'job': 'Legacy dispatch',
        });
        day = 8;
        final inactive = await donor.employees.lifecycle(
          original.id,
          original.revision,
          status: EmploymentStatus.inactive,
          reason: 'Synthetic inactive',
        );
        day = 9;
        final active = await donor.employees.lifecycle(
          original.id,
          inactive.revision,
          status: EmploymentStatus.active,
          reason: 'Synthetic reactivate',
        );
        day = 10;
        final edited = await donor.employees.edit(
          original.id,
          active.revision,
          EmployeeInput(
            name: original.name,
            code: 'SYNTHETIC',
            job: 'Dispatch',
            startsOn: '2026-11-25',
            reason: 'Synthetic start correction',
          ),
        );
        day = 20;
        final ended = await donor.employees.lifecycle(
          original.id,
          edited.revision,
          status: EmploymentStatus.ended,
          reason: 'Synthetic end',
        );
        day = 25;
        final adjusted = await donor.employees.lifecycle(
          original.id,
          ended.revision,
          status: EmploymentStatus.ended,
          date: '2026-12-15',
          reason: 'Synthetic end correction',
        );
        final archived = await donor.employees.lifecycle(
          original.id,
          adjusted.revision,
          status: EmploymentStatus.ended,
          archive: true,
          reason: 'Synthetic archive',
        );
        day = 27;
        await donor.employees.lifecycle(
          original.id,
          archived.revision,
          status: EmploymentStatus.active,
          reason: 'Synthetic new period',
        );
        final expected = await donor.database.read(
          (db) =>
              db.query('employee_revisions', orderBy: 'employee_id,revision'),
        );
        final safe = await donor.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        await restore(recipient, safe, recovery, 'V85 safe');
        expect(await recipient.employees.enabled(), isTrue);
        await employeeFeature(donor, false);
        await donor.backups.selectMode(BackupMode.simple, acknowledged: true);
        final simple = await donor.backups.create();
        await restore(recipient, simple, '', 'V85 simple');
        expect(await recipient.employees.enabled(), isFalse);
        await employeeFeature(recipient, true);
        expect(
          await recipient.database.read(
            (db) =>
                db.query('employee_revisions', orderBy: 'employee_id,revision'),
          ),
          expected,
        );
        expect(
          (await recipient.employees.effectiveAt(
            original.id,
            CalendarDate('2026-11-26'),
          ))?.eligible,
          isTrue,
        );
        expect(
          (await recipient.employees.effectiveAt(
            original.id,
            CalendarDate('2026-12-17'),
          ))?.status,
          EmploymentStatus.ended,
        );
        expect(
          (await recipient.employees.effectiveAt(
            original.id,
            CalendarDate('2026-12-27'),
          ))?.period,
          2,
        );
        expect(
          (await recipient.employees.snapshot(
            original.id,
            ended.revision,
          ))?.endsOn,
          '2026-12-20',
        );
        expect(
          (await recipient.employees.snapshot(older.id, 2))?.job,
          'Legacy dispatch',
        );

        await employeeFeature(donor, true);
        final latestLegacy = await donor.employees.detail(older.id);
        final prior = await donor.employees.lifecycle(
          older.id,
          latestLegacy.revision,
          status: EmploymentStatus.ended,
          reason: 'Synthetic end',
        );
        await appendEmployeeFixtureRevision(donor, prior, 'status', {
          'status': 'active',
          'ends_on': null,
        });
        final invalid = await donor.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        final generation = recipient.database.generation;
        await expectLater(
          recipient.backups.inspect(invalid.file, recovery),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'backupEmployeeHistoryInvalid',
            ),
          ),
        );
        expect(recipient.database.generation, generation);
        expect(
          await recipient.database.read(
            (db) =>
                db.query('employee_revisions', orderBy: 'employee_id,revision'),
          ),
          expected,
        );
        debugPrint(
          'M517_FINAL_RESTORE {"v84Safe":true,"v85Safe":true,"v85Simple":true,"revisions":${expected.length},"invalidRejected":true,"recipientUnchanged":true}',
        );
      } finally {
        for (final db in coordinators) {
          await db.close();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
