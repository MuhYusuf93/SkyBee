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
    'R02 applies calendar policy on the next work date across zones',
    () async {
      var now = DateTime.utc(2026, 1, 10);
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      await app.management.configure(
        'Synthetic policy history',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await employeeFeature(app, true);

      final attendance = app.attendance;
      Future<void> configure(WorkMode mode, int flags) async =>
          attendance.configure(
            await attendance.configuration(),
            flags: flags,
            mode: mode,
            cardPin: true,
            cashierFlags: 0,
          );
      await configure(WorkMode.free, AttendanceFlags.all);
      const ids = IdGenerator();
      final employee = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic night worker'),
      );
      final shift = await attendance.saveShift(
        const WorkShift(label: 'Night', startMinute: 1320, endMinute: 360),
      );
      CalendarDate day(int date) => CalendarDate('2026-01-$date');
      await attendance.assign([
        (
          employee: employee.id,
          shiftId: shift,
          shiftRevision: 1,
          start: day(10),
          end: null,
          weekdays: 127,
          kind: WorkAssignmentKind.pattern,
        ),
      ], reason: 'Synthetic night pattern');

      Future<void> punch(AttendanceAction action) async =>
          attendance.recordManual(
            employee: employee.id,
            action: action,
            operationKey: ids.next().value,
            actualAt: now.millisecondsSinceEpoch,
            reason: 'Synthetic night punch',
          );
      now = DateTime.utc(2026, 1, 12, 16, 30);
      await punch(AttendanceAction.arrive);
      now = DateTime.utc(2026, 1, 12, 16, 45);
      await configure(WorkMode.free, AttendanceFlags.attendance);
      await configure(WorkMode.fixed, AttendanceFlags.all);
      await app.settings.save(
        name: 'Synthetic policy history',
        zone: 'Asia/Makassar',
      );
      now = DateTime.utc(2026, 1, 12, 17, 30);
      await punch(AttendanceAction.leave);

      final storedSession = await app.database.read(
        (db) async => (await db.query(
          'attendance_sessions',
          columns: ['work_day', 'mode', 'zone', 'state'],
        )).single,
      );
      expect(storedSession, {
        'work_day': '2026-01-12',
        'mode': 'free',
        'zone': 'Asia/Jakarta',
        'state': 'closed',
      });
      final policies = await app.database.read(
        (db) => db.query('attendance_day_policies', orderBy: 'id'),
      );
      expect(policies.last['effective_day'], '2026-01-13');
      expect(policies.last['zone'], 'Asia/Makassar');
      expect(policies.last['flags'], AttendanceFlags.all);

      now = DateTime.utc(2026, 1, 15);
      expect(
        (await attendance.dayOverview(day(11))).rows.single.statuses,
        isNot(contains('attendanceAbsent')),
      );
      expect(
        (await attendance.dayOverview(day(13))).rows.single.statuses,
        contains('attendanceAbsent'),
      );
      await app.database.read(AttendanceRestoreValidation.validate);

      // Keep the same SQLite schema and foreign keys. The business validator
      // must independently reject a policy revision that rewrites an old date.
      await expectLater(
        app.database.transaction((db) async {
          await db.insert('attendance_day_policies', {
            'effective_day': '2026-01-11',
            'recorded_at': now.millisecondsSinceEpoch,
            'zone': 'Asia/Makassar',
            'flags': AttendanceFlags.all,
            'mode': 'fixed',
          });
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(await db.rawQuery('PRAGMA quick_check'), [
            {'quick_check': 'ok'},
          ]);
          await AttendanceRestoreValidation.validate(db);
        }),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'restore error',
            'backupAttendanceHistoryInvalid',
          ),
        ),
      );
      await app.database.read(AttendanceRestoreValidation.validate);
    },
  );
}
