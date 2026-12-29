import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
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
    'A01 A34 A41 A47 V85 upgrade preserves employment and later attendance decisions',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'skybee-attendance-migration-',
      );
      addTearDown(() => root.delete(recursive: true));
      var now = DateTime.utc(2026, 12, 2, 4);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      final baseline = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/store.db',
          schemaVersion: 85,
        ),
        clock: clock,
      );
      await baseline.management.configure(
        'Synthetic migration fixture',
        '0001',
        '0001',
      );
      await baseline.management.unlock('0001');
      await employeeFeature(baseline, true);
      final person = await baseline.employees.create(
        const IdGenerator().next(),
        const EmployeeInput(
          name: 'Synthetic staff',
          startsOn: '2026-12-01',
          job: 'Stock',
        ),
      );
      final latest = await baseline.employees.edit(
        person.id,
        person.revision,
        EmployeeInput(
          name: person.name,
          code: person.code,
          startsOn: person.startsOn,
          job: 'Dispatch',
          reason: 'Synthetic job change',
        ),
      );
      final prior = await baseline.database.read(
        (db) => db.query('employee_revisions', orderBy: 'employee_id,revision'),
      );
      final priorObjects = await baseline.database.read(
        (db) => db.rawQuery(
          "SELECT type,name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name",
        ),
      );
      await baseline.database.close();

      final candidate = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/store.db',
        ),
        clock: clock,
      );
      addTearDown(candidate.database.close);
      await candidate.management.unlock('0001');
      expect(candidate.management.isUnlocked, true);
      expect((await candidate.attendance.configuration()).flags, 0);
      final next = await candidate.database.read((db) async {
        expect(await db.getVersion(), Schema.version);
        expect(await db.query('work_shift_swaps'), isEmpty);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        expect(
          (await db.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
        expect(
          await db.query('employee_revisions', orderBy: 'employee_id,revision'),
          prior,
        );
        await AttendanceRestoreValidation.validate(db);
        return db.rawQuery(
          "SELECT type,name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name",
        );
      });
      expect(next, containsAll(priorObjects));
      final fresh = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/fresh.db',
      );
      addTearDown(fresh.close);
      expect(
        await fresh.read(
          (db) => db.rawQuery(
            "SELECT type,name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name",
          ),
        ),
        next,
      );

      now = DateTime.utc(2026, 12, 16, 1);
      final attendance = candidate.attendance;
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.fixed,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final workDay = CalendarDate('2026-12-16');
      final shift = await attendance.saveShift(
        const WorkShift(
          label: 'Synthetic V85 staff shift',
          startMinute: 480,
          endMinute: 900,
          overtime: true,
        ),
      );
      await attendance.assign([
        (
          employee: person.id,
          shiftId: shift,
          shiftRevision: 1,
          start: workDay,
          end: null,
          weekdays: 127,
          kind: WorkAssignmentKind.pattern,
        ),
      ], reason: 'Synthetic assignment after migration');
      now = DateTime.utc(2026, 12, 18, 4);
      Future<AttendanceResult> record(int day) =>
          attendance.recordManualInterval(
            employee: person.id,
            start: DateTime.utc(2026, 12, day, 1).millisecondsSinceEpoch,
            end: DateTime.utc(2026, 12, day, 9).millisecondsSinceEpoch,
            operationKey: ids.next().value,
            reason: 'Synthetic interval after migration',
          );
      final session = await record(16);
      final overtime = await attendance.requestOvertime(
        employee: person.id,
        day: workDay,
        sessionId: session.sessionId,
        operation: ids.next().value,
        reason: 'Synthetic attendance decision',
      );
      await attendance.decideOvertime(
        overtime,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic approved overtime',
        minutes: 45,
      );
      final originalEvents = await attendance.attendanceHistory(
        session.sessionId,
      );
      final originalApproval = await attendance.requests(overtime: true);
      final originalRow = (await attendance.report(
        workDay,
        workDay,
      )).rows.single;
      expect(originalRow.conflict, false);
      expect(originalRow.job, 'Dispatch');

      final november = CalendarDate('2026-11-25');
      expect(
        (await candidate.employees.effectiveAt(person.id, november))?.eligible,
        isNot(true),
      );
      final expanded = await candidate.employees.edit(
        person.id,
        latest.revision,
        EmployeeInput(
          name: latest.name,
          code: latest.code,
          startsOn: november.iso,
          job: latest.job ?? '',
          reason: 'Synthetic start date correction after approval',
        ),
      );
      expect(
        (await candidate.employees.effectiveAt(person.id, november))?.eligible,
        true,
      );
      expect(
        (await candidate.employees.effectiveAt(
          person.id,
          CalendarDate('2026-11-24'),
        ))?.eligible,
        isNot(true),
      );

      Future<Employee> end(Employee before, String date) =>
          candidate.employees.lifecycle(
            person.id,
            before.revision,
            status: EmploymentStatus.ended,
            reason: 'Synthetic end date and correction',
            date: date,
          );
      now = DateTime.utc(2026, 12, 20, 4);
      final ended = await end(expanded, '2026-12-20');
      now = DateTime.utc(2026, 12, 22, 4);
      final shortened = await end(ended, '2026-12-15');
      expect(
        (await attendance.report(workDay, workDay)).rows.single.conflict,
        true,
      );
      await expectLater(
        record(17),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'message',
            'attendanceEmployeeIneligible',
          ),
        ),
      );
      final extended = await end(shortened, '2026-12-20');
      expect(
        (await attendance.report(workDay, workDay)).rows.single.conflict,
        false,
      );
      final rehire = await candidate.employees.lifecycle(
        person.id,
        extended.revision,
        status: EmploymentStatus.active,
        reason: 'Synthetic new employment period',
        date: '2026-12-22',
      );
      expect(rehire.period, person.period + 1);
      expect(
        await attendance.schedule(person.id, CalendarDate('2026-12-22')),
        isEmpty,
      );
      final historic = (await attendance.report(workDay, workDay)).rows.single;
      expect(historic.job, originalRow.job);
      expect(historic.revision, originalRow.revision);
      expect(historic.totals.net, originalRow.totals.net);
      expect(
        await attendance.attendanceHistory(session.sessionId),
        originalEvents,
      );
      expect(await attendance.requests(overtime: true), originalApproval);
      await candidate.database.read((db) async {
        final audit = await db.query(
          'employee_revisions',
          orderBy: 'employee_id,revision',
        );
        expect(audit.take(prior.length).toList(), prior);
        await AttendanceRestoreValidation.validate(db);
      });
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'R03 R05 R22 V86–V88 preserve recorded history and unknown provenance',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'skybee-attendance-history-',
      );
      addTearDown(() => directory.delete(recursive: true));
      var now = DateTime.utc(2026, 12, 20, 0);
      final clock = StoreClock(now: () => now, elapsedMilliseconds: () => 0);
      AppServices open(int version) => AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${directory.path}/store.db',
          schemaVersion: version,
        ),
        clock: clock,
      );
      final old = open(86);
      addTearDown(old.database.close);
      await old.management.configure('Synthetic V86 migration', '0001', '0001');
      await old.management.unlock('0001');
      await employeeFeature(old, true);
      await old.attendance.configure(
        await old.attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.fixed,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final known = await old.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Recorded worker'),
      );
      final unknown = await old.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Unrecorded worker'),
      );
      final day = CalendarDate('2026-12-20');
      final shift = await old.attendance.saveShift(
        const WorkShift(
          label: 'Legacy shift',
          startMinute: 480,
          endMinute: 960,
        ),
      );
      await old.attendance.assign([
        for (final person in [known, unknown])
          (
            employee: person.id,
            shiftId: shift,
            shiftRevision: 1,
            start: day,
            end: null,
            weekdays: 127,
            kind: WorkAssignmentKind.pattern,
          ),
      ], reason: 'Synthetic legacy plans');
      now = DateTime.utc(2026, 12, 20, 10);
      final result = await old.attendance.recordManualInterval(
        employee: known.id,
        start: DateTime.utc(2026, 12, 20, 1).millisecondsSinceEpoch,
        end: DateTime.utc(2026, 12, 20, 9).millisecondsSinceEpoch,
        operationKey: ids.next().value,
        reason: 'Synthetic attendance source',
      );
      final history = await old.attendance.attendanceHistory(result.sessionId);
      await old.database.close();
      final candidate = open(87);
      addTearDown(candidate.database.close);
      await candidate.management.unlock('0001');
      expect(
        await candidate.attendance.attendanceHistory(result.sessionId),
        history,
      );
      expect(await candidate.attendance.schedule(known.id, day), hasLength(1));
      expect(await candidate.attendance.schedule(unknown.id, day), isEmpty);
      final statuses = (await candidate.attendance.dayOverview(
        day,
        employeeId: unknown.id,
      )).rows.single.statuses;
      expect(
        statuses,
        containsAll(['attendanceLegacyPolicy', 'attendanceOwnerReview']),
      );
      expect(statuses, isNot(contains('attendanceAbsent')));
      await candidate.database.read(AttendanceRestoreValidation.validate);

      final swapDay = CalendarDate('2026-12-23');
      final afternoon = await candidate.attendance.saveShift(
        const WorkShift(label: 'Afternoon', startMinute: 960, endMinute: 1080),
      );
      await candidate.attendance.assign([
        (
          employee: unknown.id,
          shiftId: afternoon,
          shiftRevision: 1,
          start: swapDay,
          end: swapDay,
          weekdays: workWeekdayBit(swapDay),
          kind: WorkAssignmentKind.override,
        ),
      ], reason: 'Synthetic source for legacy swap');
      await candidate.attendance.swap(
        known.id,
        unknown.id,
        swapDay,
        'Synthetic legacy swap',
      );
      final legacyAudit = await candidate.database.read(
        (db) =>
            db.query('audit_log', where: "action='work_shift_swap_approved'"),
      );
      expect(legacyAudit, hasLength(1));
      final assignments = await candidate.database.read(
        (db) => db.query('work_assignment_revisions', orderBy: 'id,revision'),
      );
      await candidate.database.close();
      final upgraded = open(Schema.version);
      addTearDown(upgraded.database.close);
      await upgraded.database.read((db) async {
        expect(await db.getVersion(), Schema.version);
        expect(await db.query('work_shift_swaps'), isEmpty);
        expect(
          await db.query(
            'audit_log',
            where: "action='work_shift_swap_approved'",
          ),
          legacyAudit,
        );
        expect(
          await db.query('work_assignment_revisions', orderBy: 'id,revision'),
          assignments,
        );
        await AttendanceRestoreValidation.validate(db);
      });
      await upgraded.management.unlock('0001');
      CalendarDate december(int value) => CalendarDate('2026-12-$value');
      now = DateTime.utc(2026, 12, 24);
      final inactive = await upgraded.employees.lifecycle(
        known.id,
        known.revision,
        status: EmploymentStatus.inactive,
        reason: 'Synthetic inactive period',
      );
      expect(
        await upgraded.attendance.schedule(known.id, december(24)),
        isEmpty,
      );
      now = DateTime.utc(2026, 12, 25);
      final active = await upgraded.employees.lifecycle(
        known.id,
        inactive.revision,
        status: EmploymentStatus.active,
        reason: 'Synthetic return from inactivity',
      );
      expect(active.period, known.period);
      expect(
        await upgraded.attendance.schedule(known.id, december(25)),
        hasLength(1),
      );
      now = DateTime.utc(2026, 12, 28);
      final ended = await upgraded.employees.lifecycle(
        known.id,
        active.revision,
        status: EmploymentStatus.ended,
        date: '2026-12-28',
        reason: 'Synthetic end',
      );
      now = DateTime.utc(2026, 12, 29);
      final corrected = await upgraded.employees.lifecycle(
        known.id,
        ended.revision,
        status: EmploymentStatus.ended,
        date: '2026-12-27',
        reason: 'Synthetic corrected end',
      );
      expect(
        await upgraded.attendance.schedule(known.id, december(26)),
        hasLength(1),
      );
      expect(
        await upgraded.attendance.schedule(known.id, december(27)),
        isEmpty,
      );
      now = DateTime.utc(2026, 12, 30);
      final rehired = await upgraded.employees.lifecycle(
        known.id,
        corrected.revision,
        status: EmploymentStatus.active,
        date: '2026-12-30',
        reason: 'Synthetic new period',
      );
      expect(rehired.period, known.period + 1);
      expect(
        await upgraded.attendance.schedule(known.id, december(30)),
        isEmpty,
      );
      expect(
        await upgraded.attendance.schedule(unknown.id, december(30)),
        isEmpty,
      );
      expect(
        await upgraded.attendance.attendanceHistory(result.sessionId),
        history,
      );
      await upgraded.database.read(AttendanceRestoreValidation.validate);
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
