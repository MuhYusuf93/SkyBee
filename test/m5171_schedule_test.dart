import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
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
    'A10 A12 A13 A37 weekly patterns, split boundaries, copy and atomic swap',
    () async {
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(
          now: () => DateTime.utc(2026, 12, 28, 3),
          elapsedMilliseconds: () => 0,
        ),
      );
      addTearDown(app.database.close);
      await app.management.configure(
        'Synthetic weekly planning',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      final plans = app.attendance;
      await plans.configure(
        await plans.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.shift,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final alice = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic staff one'),
      );
      final bob = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic staff two'),
      );
      final early = await plans.saveShift(
        const WorkShift(label: 'Early', startMinute: 480, endMinute: 720),
      );
      final midday = await plans.saveShift(
        const WorkShift(label: 'Midday', startMinute: 720, endMinute: 960),
      );
      final night = await plans.saveShift(
        const WorkShift(label: 'Night', startMinute: 1380, endMinute: 420),
      );
      final morning = await plans.saveShift(
        const WorkShift(label: 'Morning', startMinute: 360, endMinute: 480),
      );
      final monday = CalendarDate('2026-12-28'),
          tuesday = moveWorkDay(monday, 1),
          wednesday = moveWorkDay(monday, 2);
      final nextWeek = moveWorkDay(monday, 7);

      AssignmentInput assign(
        String id,
        String? shift,
        CalendarDate day,
        WorkAssignmentKind kind, {
        CalendarDate? last,
      }) => (
        employee: id,
        shiftId: shift,
        shiftRevision: shift == null ? null : 1,
        start: day,
        end: kind == WorkAssignmentKind.pattern ? last : day,
        weekdays: workWeekdayBit(day),
        kind: kind,
      );
      await plans.assign([
        assign(
          alice.id,
          early,
          monday,
          WorkAssignmentKind.pattern,
          last: nextWeek,
        ),
        assign(
          bob.id,
          midday,
          monday,
          WorkAssignmentKind.pattern,
          last: nextWeek,
        ),
        assign(alice.id, midday, tuesday, WorkAssignmentKind.extra),
        assign(alice.id, early, tuesday, WorkAssignmentKind.extra),
        assign(alice.id, night, wednesday, WorkAssignmentKind.extra),
      ], reason: 'Synthetic assignment batch');
      final split = await plans.schedule(alice.id, tuesday);
      expect(split.length, 2);
      expect(split.first.end, split.last.start);
      await expectLater(
        plans.assign([
          assign(bob.id, early, wednesday, WorkAssignmentKind.extra),
          assign(
            alice.id,
            morning,
            moveWorkDay(wednesday, 1),
            WorkAssignmentKind.extra,
          ),
        ], reason: 'Synthetic overlapping batch'),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            'attendanceScheduleOverlap',
          ),
        ),
      );
      expect(await plans.schedule(bob.id, wednesday), isEmpty);
      final operation = ids.next().value;
      for (var retry = 0; retry < 2; retry++) {
        await plans.swap(
          alice.id,
          bob.id,
          monday,
          'Synthetic approved swap',
          requestedBy: ShiftSwapSource.employee,
          requestingEmployee: bob.id,
          operation: operation,
        );
      }
      await expectLater(
        plans.swap(
          alice.id,
          bob.id,
          monday,
          'Synthetic different requester',
          requestedBy: ShiftSwapSource.unknown,
          operation: operation,
        ),
        throwsA(
          isA<AppError>().having((e) => e.message, 'code', 'attendanceChanged'),
        ),
      );
      expect(
        (await plans.schedule(alice.id, monday)).single.shift.label,
        'Midday',
      );
      expect(
        (await plans.schedule(bob.id, monday)).single.shift.label,
        'Early',
      );
      final swapAudit = await app.database.read(
        (db) => db.query(
          'audit_log',
          columns: ['actor_role', 'created_at'],
          where: 'action=?',
          whereArgs: ['work_shift_swap_approved'],
        ),
      );
      expect(swapAudit, [
        {
          'actor_role': 'owner',
          'created_at': DateTime.utc(2026, 12, 28, 3).millisecondsSinceEpoch,
        },
      ]);
      await app.database.read((db) async {
        final history = (await db.query('work_shift_swaps')).single;
        expect(history['id'], operation);
        expect(history['request_source'], 'employee');
        expect(history['requester_id'], bob.id);
        expect(history['requester_revision'], bob.revision);
        expect(
          history['first_override_id'],
          isNot(history['second_override_id']),
        );
        await AttendanceRestoreValidation.validate(db);
      });
      final swapped = await app.database.read(
        (db) => db.query(
          'work_assignment_revisions',
          columns: ['employee_id', 'shift_id', 'start_day'],
          where: 'reason=? AND kind=?',
          whereArgs: ['Synthetic approved swap', 'override'],
        ),
      );
      expect(
        swapped,
        unorderedEquals([
          {
            'employee_id': alice.id,
            'shift_id': midday,
            'start_day': monday.iso,
          },
          {'employee_id': bob.id, 'shift_id': early, 'start_day': monday.iso},
        ]),
      );
      await plans.assign([
        assign(
          alice.id,
          null,
          moveWorkDay(monday, 4),
          WorkAssignmentKind.holiday,
        ),
      ], reason: 'Synthetic day off');
      await plans.assign([
        assign(
          alice.id,
          early,
          moveWorkDay(nextWeek, 3),
          WorkAssignmentKind.pattern,
          last: moveWorkDay(nextWeek, 3),
        ),
      ], reason: 'Synthetic target-only pattern');
      final preview = await plans.copyWeekPreview(alice.id, monday, nextWeek);
      expect(preview[3].source, isEmpty);
      expect(preview[3].target, hasLength(1));
      expect(preview[1].source, hasLength(2));
      await plans.copyWeek(
        alice.id,
        monday,
        nextWeek,
        'Synthetic copy',
        expected: preview,
      );
      expect(
        (await plans.schedule(alice.id, nextWeek)).single.shift.label,
        'Midday',
      );
      expect(
        (await plans.schedule(alice.id, moveWorkDay(nextWeek, 1))).length,
        2,
      );
      expect(await plans.schedule(alice.id, moveWorkDay(nextWeek, 4)), isEmpty);
      expect(await plans.schedule(alice.id, moveWorkDay(nextWeek, 3)), isEmpty);
      await expectLater(
        plans.copyWeek(
          alice.id,
          monday,
          nextWeek,
          'Stale preview',
          expected: preview,
        ),
        throwsA(
          isA<AppError>().having((e) => e.message, 'code', 'attendanceChanged'),
        ),
      );
      await plans.swap(
        alice.id,
        bob.id,
        nextWeek,
        'Synthetic unknown source',
        requestedBy: ShiftSwapSource.unknown,
      );
      final nextOccurrence = moveWorkDay(nextWeek, 7);
      await plans.assign([
        assign(alice.id, early, nextOccurrence, WorkAssignmentKind.override),
        assign(bob.id, midday, nextOccurrence, WorkAssignmentKind.override),
      ], reason: 'Synthetic upcoming schedules');
      await plans.swap(
        alice.id,
        bob.id,
        nextOccurrence,
        'Synthetic Owner request',
      );
      await app.database.read((db) async {
        final requesters = await db.query(
          'work_shift_swaps',
          columns: ['request_source', 'requester_id'],
          where: 'work_day IN (?,?)',
          whereArgs: [nextWeek.iso, nextOccurrence.iso],
          orderBy: 'work_day',
        );
        expect(requesters, [
          {'request_source': 'unknown', 'requester_id': null},
          {'request_source': 'owner', 'requester_id': null},
        ]);
        await AttendanceRestoreValidation.validate(db);
      });
      await app.database.transaction((db) async {
        final source = (await db.query(
          'work_shift_swaps',
          columns: ['first_source_id', 'first_source_revision'],
          where: 'work_day=?',
          whereArgs: [nextOccurrence.iso],
        )).single;
        final trigger =
            (await db.rawQuery(
                  "SELECT sql FROM sqlite_master WHERE name='work_shift_swaps_no_update'",
                )).single['sql']
                as String;
        await db.execute('DROP TRIGGER work_shift_swaps_no_update');
        await db.update(
          'work_shift_swaps',
          source,
          where: 'id=?',
          whereArgs: [operation],
        );
        await db.execute(trigger);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        await expectLater(
          AttendanceRestoreValidation.validate(db),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'code',
              'backupAttendanceHistoryInvalid',
            ),
          ),
        );
      });
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
