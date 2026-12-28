import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/employee_schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m517_employee_suite.dart';
import '../test/support/m517_employee_widgets.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.17 requires the isolated Android fixture');
  }

  if (!const bool.fromEnvironment('KASIR_M517_BACKUP_ONLY')) {
    m517EmployeeSuite(EncryptedFixtureFactory());
    m517EmployeeWidgets(EncryptedFixtureFactory(), () async {
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m517_ui_');
      addTearDown(() => root.delete(recursive: true));
      return '${root.path}/m5_regression_517_1.db';
    });
  }
  test(
    'M517 authenticated V84 and V85 restores preserve employee revisions and feature policy',
    () async {
      final nonce = DateTime.now().millisecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m517_backup_');
      final coordinators = <DatabaseCoordinator>[];
      final archives = <File>[];

      AppServices open(String name, {int schema = employeeManagementVersion}) {
        final path = '${root.path}/$name.db';
        final db = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'm517-$nonce-$name',
            platform: platform,
          ),
        );
        coordinators.add(db);
        return AppServices(db, backupPlatform: platform);
      }

      Future<void> provision(AppServices app) async {
        await app.management.configure('M517 fixture store', '0001', '0001');
        await app.management.unlock('0001');
      }

      try {
        final donor = open('current');
        await provision(donor);
        final recovery = BackupService.newRecoveryCode();
        PortableBackup? old;
        if (!const bool.fromEnvironment('KASIR_M517_V85_RESTORE_ONLY')) {
          final legacy = open('legacy', schema: 84);
          await provision(legacy);
          debugPrint('M517_ARCHIVE prepare V84 safe');
          old = await legacy.backups.create(
            mode: BackupMode.safe,
            code: recovery,
          );
          archives.add(old.file);
        }
        await employeeFeature(donor, true);
        final profile = await donor.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(name: 'M517 Synthetic'),
        );
        final linked = await donor.employees.setOwnerLink(
          profile.id,
          profile.revision,
          linked: true,
          reason: 'Fixture identity',
        );
        await donor.employees.setOwnerLink(
          profile.id,
          linked.revision,
          linked: false,
          reason: 'Fixture relink',
        );
        final expected = await donor.database.read(
          (db) => db.query('employee_revisions', orderBy: 'revision'),
        );
        final safe = await donor.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        archives.add(safe.file);
        await employeeFeature(donor, false);
        await donor.backups.selectMode(BackupMode.simple, acknowledged: true);
        final simple = await donor.backups.create();
        archives.add(simple.file);
        final target = open('recipient');
        await provision(target);
        for (final (label, archive, code, enabled, revisions) in [
          if (old != null)
            ('V84 safe', old, recovery, false, <Map<String, Object?>>[]),
          ('V85 safe', safe, recovery, true, expected),
          ('V85 simple', simple, '', false, expected),
        ]) {
          debugPrint('M517_ARCHIVE restore $label');
          final candidate = await target.backups.inspect(archive.file, code);
          await target.management.reauthenticate('0001', 'restore');
          await target.backups.restore(
            candidate,
            confirmReplaceAndDrafts: true,
          );
          await target.management.unlock('0001');
          expect(await target.database.read((db) => db.getVersion()), 85);
          expect(await target.employees.enabled(), enabled);
          expect(
            await target.database.read(
              (db) => db.query('employee_revisions', orderBy: 'revision'),
            ),
            revisions,
          );
          expect(
            await target.database.read(
              (db) => db.rawQuery('PRAGMA foreign_key_check'),
            ),
            isEmpty,
          );
          debugPrint('M517_ARCHIVE verified $label');
        }
        await employeeFeature(target, true);
        expect((await target.employees.history(profile.id)).rows.length, 3);
        expect(
          (await target.employees.detail(profile.id)).ownerLinked,
          isFalse,
        );
        debugPrint(
          'M517_BACKUP_RESULT {"v84_safe":${old != null},"v85_safe":true,"v85_simple":true,"revisions":3}',
        );
      } finally {
        for (final coordinator in coordinators) {
          await coordinator.close();
        }
        for (final archive in archives) {
          if (await archive.exists()) await archive.delete();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
