import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/attendance/application/attendance_restore_validation.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m517_employee_suite.dart' show employeeFeature;
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const token = String.fromEnvironment('KASIR_M5171_RESTART_TOKEN');
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^\d{13}$').hasMatch(token)) {
    throw StateError('Isolated fixture required');
  }
  test(
    'A20 A21 A34 V87 resting attendance survives SQLCipher upgrade and process restart',
    () async {
      final root = await databaseFactory.getDatabasesPath();
      final marker = File('$root/m5171-restart-$token.marker');
      final path = '$root/m5_regression_517_1_$token.db';
      final factory = EncryptedFixtureFactory();
      final continuing = await marker.exists();
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        schemaVersion: continuing ? Schema.version : 87,
      );
      final app = AppServices(
        db,
        clock: StoreClock(
          now: () => DateTime.utc(2026, 12, 28, 10),
          elapsedMilliseconds: () => 0,
        ),
      );
      const ids = IdGenerator();
      Future<AttendanceResult> event(
        String employee,
        AttendanceAction action,
        int hour,
      ) => app.attendance.recordManual(
        employee: employee,
        action: action,
        operationKey: ids.next().value,
        actualAt: DateTime.utc(2026, 12, 28, hour).millisecondsSinceEpoch,
        reason: 'Synthetic restart event',
      );
      if (!continuing) {
        await app.management.configure(
          'Synthetic resting fixture',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await employeeFeature(app, true);
        await app.attendance.configure(
          await app.attendance.configuration(),
          flags: AttendanceFlags.attendance | AttendanceFlags.breaks,
          mode: WorkMode.free,
          cardPin: true,
          cashierFlags: 0,
        );
        final worker = await app.employees.create(
          ids.next(),
          const EmployeeInput(name: 'Synthetic restart worker'),
        );
        await event(worker.id, AttendanceAction.arrive, 1);
        expect(
          (await event(worker.id, AttendanceAction.breakStart, 5)).state,
          AttendanceState.resting,
        );
        await db.read((sql) async {
          expect(await sql.getVersion(), 87);
          expect(
            await sql.rawQuery(
              "SELECT 1 FROM sqlite_master WHERE name='work_shift_swaps'",
            ),
            isEmpty,
          );
        });
        await db.close();
        await marker.writeAsString(worker.id, flush: true);
        debugPrint('M5171_RESTART_READY');
        await Future<void>.delayed(const Duration(minutes: 4));
        fail('Runner did not restart the isolated process');
      }
      try {
        await app.management.unlock('0001');
        await db.read((sql) async {
          expect(await sql.getVersion(), Schema.version);
          expect(await sql.query('work_shift_swaps'), isEmpty);
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
        });
        final worker = EntityId((await marker.readAsString()).trim()).value;
        final day = CalendarDate('2026-12-28');
        final prior = (await app.attendance.report(day, day)).rows.single;
        expect(prior.totals.state, AttendanceState.resting);
        expect(prior.totals.net, isNull);
        await event(worker, AttendanceAction.breakEnd, 6);
        await event(worker, AttendanceAction.leave, 10);
        final next = (await app.attendance.report(day, day)).rows.single;
        expect(next.id, prior.id);
        expect(next.totals.net, 8 * 3600000);
        expect((await app.attendance.attendanceHistory(next.id)).length, 4);
        await db.read(AttendanceRestoreValidation.validate);
        debugPrint(
          'M5171_RESTART_RESULT {"v87ToV88":true,"restingResumed":true,"events":4,"netHours":8}',
        );
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
        await marker.delete();
      }
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
