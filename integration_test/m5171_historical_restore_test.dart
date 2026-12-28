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
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('An isolated Android fixture is required.');
  }
  test(
    'A47 restore both portable archive modes directly from the original +80/+81 writers',
    () async {
      final databases = await databaseFactory.getDatabasesPath();
      final directory = await Directory(
        databases,
      ).createTemp('m5171-receiver-');
      final path = '${directory.path}/store.db';
      final token = DateTime.now().millisecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$token');
      final coordinator = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        gate: const AndroidDatabaseGate(),
        encryption: EncryptedDatabase(
          path,
          keyName: 'historical-receiver-$token',
          platform: platform,
        ),
      );
      final app = AppServices(
        coordinator,
        backupPlatform: platform,
        clock: StoreClock(now: () => DateTime.utc(2026, 12, 20, 0)),
      );
      try {
        await app.management.configure(
          'Synthetic V87 historical receiver',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        for (final build in [80, 81]) {
          final source = '$databases/m5171-historical-$build';
          final id = await File('$source/synthetic-employee').readAsString();
          for (final kind in ['safe', 'simple']) {
            final code = kind == 'safe'
                ? await File('$source/synthetic-recovery').readAsString()
                : '';
            final inspection = await app.backups.inspect(
              File('$source/$kind.kasirbackup'),
              code,
            );
            await app.management.reauthenticate('0001', 'restore');
            await app.backups.restore(
              inspection,
              confirmReplaceAndDrafts: true,
            );
            await app.management.unlock('0001');
            expect((await app.attendance.configuration()).flags, 0);
            expect((await app.employees.snapshot(id, 1))?.job, 'Intake');
            expect((await app.employees.snapshot(id, 2))?.job, 'Stock');
            expect(
              (await app.employees.effectiveAt(
                id,
                CalendarDate('2026-11-26'),
              ))?.eligible,
              isTrue,
            );
            expect(
              (await app.employees.effectiveAt(
                id,
                CalendarDate('2026-12-20'),
              ))?.ownerLinked,
              isTrue,
            );
            await coordinator.read((db) async {
              expect(await db.getVersion(), 87);
              expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
              expect(
                (await db.rawQuery('PRAGMA quick_check')).single.values.single,
                'ok',
              );
            });
            debugPrint('M5171_HISTORICAL_ARCHIVE $build $kind');
          }
        }
        debugPrint(
          'M5171_HISTORICAL_RESULT {"v80Safe":true,"v80Simple":true,"v81Safe":true,"v81Simple":true,"schema":87}',
        );
      } finally {
        await coordinator.close();
        await directory.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 16)),
  );
}
