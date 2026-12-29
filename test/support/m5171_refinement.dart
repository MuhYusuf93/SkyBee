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
import 'package:sqflite/sqflite.dart';

import 'm517_employee_suite.dart' show employeeFeature;

void m5171Refinement(DatabaseFactory factory, Future<String> Function() path) {
  late DateTime now;
  late AppServices app;
  late AttendanceService attendance;
  late Employee worker;
  const ids = IdGenerator();
  final january = CalendarDate('2026-01-10');

  void scenario(String name, Future<void> Function() body) =>
      test(name, body, timeout: const Timeout(Duration(minutes: 6)));

  Future<void> mode(WorkMode mode) async => attendance.configure(
    await attendance.configuration(),
    flags: AttendanceFlags.all,
    mode: mode,
    cardPin: true,
    cashierFlags: 0,
  );

  setUp(() async {
    now = DateTime.utc(2026, 1, 10, 0);
    app = AppServices(
      DatabaseCoordinator(factory: factory, databasePath: await path()),
      clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
    );
    addTearDown(app.database.close);
    await app.management.configure('Synthetic closure fixture', '0001', '0001');
    await app.management.unlock('0001');
    await employeeFeature(app, true);
    attendance = app.attendance;
    await mode(WorkMode.fixed);
    worker = await app.employees.create(
      ids.next(),
      const EmployeeInput(name: 'Synthetic worker'),
    );
    final shift = await attendance.saveShift(
      const WorkShift(
        label: 'Synthetic 08–16',
        startMinute: 480,
        endMinute: 960,
        overtime: true,
      ),
    );
    await attendance.assign([
      (
        employee: worker.id,
        shiftId: shift,
        shiftRevision: 1,
        start: january,
        end: null,
        weekdays: 127,
        kind: WorkAssignmentKind.pattern,
      ),
    ], reason: 'Synthetic open pattern');
  });

  scenario('R01 historical absence survives a later mode change', () async {
    now = DateTime.utc(2026, 2, 1);
    expect(
      (await attendance.dayOverview(january)).rows.single.statuses,
      contains('attendanceAbsent'),
    );
    await mode(WorkMode.free);
    expect(
      (await attendance.dayOverview(january)).rows.single.statuses,
      contains('attendanceAbsent'),
    );
  });

  scenario('R04 old open-ended plans do not transfer to rehire', () async {
    now = DateTime.utc(2026, 8, 2);
    final ended = await app.employees.lifecycle(
      worker.id,
      worker.revision,
      status: EmploymentStatus.ended,
      date: '2026-03-01',
      reason: 'Synthetic departure',
    );
    await app.employees.lifecycle(
      worker.id,
      ended.revision,
      status: EmploymentStatus.active,
      date: '2026-08-01',
      reason: 'Synthetic rehire',
    );
    expect(await attendance.schedule(worker.id, january), hasLength(1));
    expect(
      await attendance.schedule(worker.id, CalendarDate('2026-08-02')),
      isEmpty,
    );
  });

  scenario('R07 approved morning leave excuses its interval only', () async {
    final type = await attendance.saveLeaveType(
      label: 'Synthetic leave',
      category: LeaveCategory.leave,
      paid: true,
      limited: false,
    );
    final leave = await attendance.requestLeave(
      employee: worker.id,
      type: type,
      start: january,
      end: january,
      portion: LeavePortion.morning,
      operation: ids.next().value,
      reason: 'Synthetic leave',
    );
    await attendance.decideLeave(
      leave,
      1,
      WorkDecision.approved,
      ids.next().value,
      'Synthetic approval',
    );
    now = DateTime.utc(2026, 1, 10, 10);
    expect(
      (await attendance.dayOverview(january)).rows.single.statuses,
      contains('attendancePartialAbsent'),
    );
    await attendance.recordManualInterval(
      employee: worker.id,
      start: DateTime.utc(2026, 1, 10, 5).millisecondsSinceEpoch,
      end: DateTime.utc(2026, 1, 10, 9).millisecondsSinceEpoch,
      operationKey: ids.next().value,
      reason: 'Synthetic afternoon attendance',
    );
    final selection = await attendance.reportWithAdministration(
      january,
      january,
      limit: 20,
      includeDays: true,
    );
    expect(selection.sessions.single.conflict, isFalse);
    expect(selection.sessions.single.totals.presence, 4 * 3600000);
    expect(
      selection.days.single.statuses,
      containsAll(['attendancePresent', 'attendanceCategory_leave']),
    );
    expect(
      selection.days.single.statuses,
      isNot(contains('attendancePartialAbsent')),
    );
    expect(
      attendanceLeaveDays(selection.administrative.single, january, january),
      .5,
    );
    await app.database.read(AttendanceRestoreValidation.validate);
  });

  scenario(
    'R21 context requires verification and rejects revoked credentials',
    () async {
      const pin = '246810';
      await attendance.setCredential(worker.id, pin: pin);
      final grant = await attendance.verifyQuick(
        identity: worker.code,
        pin: pin,
      );
      expect(grant.name, worker.name);
      expect(grant.actions, [AttendanceAction.arrive]);
      await attendance.setCredential(worker.id, revokePin: true);
      await expectLater(
        attendance.commitQuick(
          grant,
          AttendanceAction.arrive,
          ids.next().value,
        ),
        throwsA(isA<AppError>()),
      );
      await attendance.setCredential(worker.id, pin: pin);
      final renewed = await attendance.verifyQuick(
        identity: worker.code,
        pin: pin,
      );
      await attendance.commitQuick(
        renewed,
        AttendanceAction.arrive,
        ids.next().value,
      );
      await expectLater(
        attendance.commitQuick(
          renewed,
          AttendanceAction.arrive,
          ids.next().value,
        ),
        throwsA(isA<AppError>()),
      );
      final working = await attendance.verifyQuick(
        identity: worker.code,
        pin: pin,
      );
      expect(working.actions, [AttendanceAction.leave]);
    },
  );

  Future<String> closedSession() async {
    for (final (action, hour) in [
      (AttendanceAction.arrive, 1),
      (AttendanceAction.leave, 11),
    ]) {
      now = DateTime.utc(2026, 1, 10, hour);
      await attendance.recordManual(
        employee: worker.id,
        action: action,
        operationKey: ids.next().value,
        actualAt: now.millisecondsSinceEpoch,
        reason: 'Synthetic event',
      );
    }
    final row = (await attendance.report(january, january)).rows.single;
    expect(row.totals.overtimeCandidate, 7200000);
    return row.id;
  }

  scenario(
    'R10 a duration-only manual request cannot duplicate an approved session',
    () async {
      final session = await closedSession();
      final approved = await attendance.requestOvertime(
        employee: worker.id,
        day: january,
        sessionId: session,
        operation: ids.next().value,
        reason: 'Synthetic session request',
      );
      await attendance.decideOvertime(
        approved,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic approval',
        minutes: 90,
      );
      final reported = (await attendance.report(january, january)).rows.single;
      expect(reported.totals.overtimeCandidate, 7200000);
      expect(reported.approvedOvertime, 90);
      final manual = await attendance.requestOvertime(
        employee: worker.id,
        day: january,
        manualMinutes: 120,
        operation: ids.next().value,
        reason: 'Synthetic duplicate',
      );
      await expectLater(
        attendance.decideOvertime(
          manual,
          1,
          WorkDecision.approved,
          ids.next().value,
          'Synthetic duplicate approval',
          minutes: 120,
        ),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'code',
            'attendanceOvertimeOverlap',
          ),
        ),
      );
      now = DateTime.utc(2026, 1, 10, 16);
      final separate = await attendance.requestOvertime(
        employee: worker.id,
        day: january,
        manualInterval: (
          start: DateTime.utc(2026, 1, 10, 13).millisecondsSinceEpoch,
          end: DateTime.utc(2026, 1, 10, 15).millisecondsSinceEpoch,
        ),
        operation: ids.next().value,
        reason: 'Synthetic separate activity',
      );
      await attendance.decideOvertime(
        separate,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic separate approval',
        minutes: 90,
      );
      await app.database.read(AttendanceRestoreValidation.validate);
    },
  );

  scenario(
    'R13 archive replay detects a forged session-linked duration',
    () async {
      final session = await closedSession();
      final id = await attendance.requestOvertime(
        employee: worker.id,
        day: january,
        sessionId: session,
        operation: ids.next().value,
        reason: 'Synthetic overtime',
      );
      await app.database.transaction((db) async {
        await db.execute('DROP TRIGGER work_overtime_revisions_no_update');
        await db.update(
          'work_overtime_revisions',
          {'candidate_ms': 36000000},
          where: 'id=?',
          whereArgs: [id],
        );
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        expect(
          (await db.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
      });
      await expectLater(
        app.database.read(AttendanceRestoreValidation.validate),
        throwsFormatException,
      );
    },
  );

  test(
    'R19 bounded template and request pages expose records beyond 100 rows',
    () async {
      for (var index = 0; index < 52; index++) {
        await attendance.saveShift(
          WorkShift(
            label: 'Synthetic template $index',
            startMinute: 60,
            endMinute: 120,
          ),
        );
      }
      final firstPage = await attendance.shifts();
      expect(firstPage, hasLength(50));
      final nextPage = await attendance.shifts(
        after: firstPage.last['id'] as String,
      );
      expect(nextPage, hasLength(3));
      expect(await attendance.shifts(search: 'template 51'), hasLength(1));

      now = DateTime.utc(2026, 5, 1);
      for (var index = 0; index < 102; index++) {
        final id = await attendance.requestOvertime(
          employee: worker.id,
          day: moveWorkDay(january, index),
          manualMinutes: 30,
          operation: ids.next().value,
          reason: 'Synthetic request',
        );
        if (index < 101) {
          await attendance.decideOvertime(
            id,
            1,
            WorkDecision.rejected,
            ids.next().value,
            'Synthetic rejection',
          );
        }
      }
      final seen = <String>{};
      ({int priority, String id})? cursor;
      for (final size in [50, 50, 2]) {
        final page = await attendance.requests(overtime: true, after: cursor);
        expect(page, hasLength(size));
        if (cursor == null) expect(page.first['state'], 'pending');
        for (final item in page) {
          expect(seen.add(item['id'] as String), isTrue);
        }
        cursor = (
          id: page.last['id'] as String,
          priority: page.last['priority'] as int,
        );
      }
      final pending = (await attendance.requests(
        overtime: true,
        decision: WorkDecision.pending,
      )).single;
      await attendance.decideOvertime(
        pending['id'] as String,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic review',
        minutes: 15,
      );
      expect(
        await attendance.requests(
          overtime: true,
          decision: WorkDecision.pending,
        ),
        isEmpty,
      );
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
