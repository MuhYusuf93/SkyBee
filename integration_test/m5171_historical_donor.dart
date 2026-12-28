import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/app_version.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

/// Copied into a worktree at the original release commit. Only this
/// harness is added there, so the archive writer is the released service.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('An isolated Android fixture is required.');
  }
  test(
    'A47 synthesize both archive modes with the original V85 service',
    () async {
      expect(appVersion, anyOf('0.5.17+80', '0.5.17+81'));
      final version = appVersion.split('+').last;
      final token = DateTime.now().millisecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$token');
      final databases = await databaseFactory.getDatabasesPath();
      final directory = await Directory(databases).createTemp('m5171-donor-');
      final path = '${directory.path}/store.db';
      final coordinator = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        gate: const AndroidDatabaseGate(),
        encryption: EncryptedDatabase(
          path,
          keyName: 'historical-$token',
          platform: platform,
        ),
      );
      final app = AppServices(
        coordinator,
        backupPlatform: platform,
        clock: StoreClock(now: () => DateTime.utc(2026, 12, 20, 0)),
      );
      final output = Directory('$databases/m5171-historical-$version');
      if (await output.exists()) expect(await output.list().isEmpty, isTrue);
      await output.create();
      final archives = <File>[];
      try {
        await app.management.configure(
          'Synthetic historical donor $version',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        final profile = await app.settings.storeProfile();
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            changes: profile.values.copyWith(employees: true),
          ),
          preserveUnrelatedCost: true,
        );
        final worker = await app.employees.create(
          const IdGenerator().next(),
          const EmployeeInput(
            name: 'Synthetic historical employee',
            startsOn: '2026-12-01',
            job: 'Intake',
          ),
        );
        final changed = await app.employees.edit(
          worker.id,
          worker.revision,
          EmployeeInput(
            name: 'Synthetic historical employee',
            startsOn: '2026-11-25',
            job: 'Stock',
            code: worker.code,
            reason: 'Synthetic date and attribute correction',
          ),
        );
        await app.employees.setOwnerLink(
          changed.id,
          changed.revision,
          linked: true,
          reason: 'Synthetic owner link',
        );
        expect(await coordinator.read((db) => db.getVersion()), 85);
        final recovery = BackupService.newRecoveryCode();
        final safe = await app.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        archives.add(safe.file);
        await safe.file.copy('${output.path}/safe.kasirbackup');
        await File(
          '${output.path}/synthetic-recovery',
        ).writeAsString(recovery, flush: true);
        await app.backups.selectMode(BackupMode.simple, acknowledged: true);
        final simple = await app.backups.create();
        archives.add(simple.file);
        await simple.file.copy('${output.path}/simple.kasirbackup');
        await File(
          '${output.path}/synthetic-employee',
        ).writeAsString(worker.id, flush: true);
        debugPrint(
          'M5171_DONOR_RESULT {"build":$version,"schema":85,"safe":true,"simple":true}',
        );
      } finally {
        await coordinator.close();
        for (final archive in archives) {
          if (await archive.exists()) await archive.delete();
        }
        await directory.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
