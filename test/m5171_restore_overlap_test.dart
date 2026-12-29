import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_restore_validation.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m517_employee_suite.dart' show employeeFeature;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'archive replay allows touching sessions and rejects a real overlap',
    () async {
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      int timestamp(int hour, [int minute = 0]) =>
          DateTime.utc(2026, 12, 28, hour, minute).millisecondsSinceEpoch;
      var now = DateTime.utc(2026, 12, 28);
      final app = AppServices(db, clock: StoreClock(now: () => now));
      await app.management.configure(
        'Synthetic restore overlap',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      await app.attendance.configure(
        await app.attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.free,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final worker = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic worker'),
      );
      now = DateTime.utc(2026, 12, 29);
      final first = await app.attendance.recordManualInterval(
        employee: worker.id,
        start: timestamp(1),
        end: timestamp(2),
        operationKey: ids.next().value,
        reason: 'Synthetic first session',
      );
      await app.attendance.recordManualInterval(
        employee: worker.id,
        start: timestamp(2),
        end: timestamp(3),
        operationKey: ids.next().value,
        reason: 'Synthetic second session',
      );
      await db.read(AttendanceRestoreValidation.validate);

      // Keep the event and projection internally consistent so the archive must
      // be rejected specifically for the overlap between sessions.
      final overlapping = timestamp(2, 30);
      await db.transaction((sql) async {
        final triggers = <String>[];
        for (final name in [
          'attendance_event_revisions_no_update',
          'attendance_sessions_immutable',
        ]) {
          final entry = (await sql.rawQuery(
            'SELECT sql FROM sqlite_master WHERE type=? AND name=?',
            ['trigger', name],
          )).single;
          triggers.add(entry['sql'] as String);
          await sql.execute('DROP TRIGGER $name');
        }
        await sql.update(
          'attendance_event_revisions',
          {'actual_at': overlapping},
          where: "session_id=? AND action='leave'",
          whereArgs: [first.sessionId],
        );
        await sql.update(
          'attendance_sessions',
          {'last_at': overlapping},
          where: 'id=?',
          whereArgs: [first.sessionId],
        );
        for (final trigger in triggers) {
          await sql.execute(trigger);
        }
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
      await expectLater(
        db.read(AttendanceRestoreValidation.validate),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'code',
            'backupAttendanceHistoryInvalid',
          ),
        ),
      );
      await app.attendance.reverseSession(
        first.sessionId,
        2,
        ids.next().value,
        'Synthetic acknowledged reversal',
      );
      await db.read(AttendanceRestoreValidation.validate);
    },
  );
}
