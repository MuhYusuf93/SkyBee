import 'package:flutter/foundation.dart';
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
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';

import 'm517_employee_suite.dart' show employeeFeature;

Matcher _appError(String code) =>
    throwsA(isA<AppError>().having((e) => e.message, 'message', code));

void m5171Suite(DatabaseFactory factory, Future<String> Function() path) {
  test(
    'A01 A03 A04 A06 A07 A09 A15 A18 A19 A21 A28 A29 A42 isolated attendance and immutable corrections',
    () async {
      var local = DateTime.utc(2026, 12, 15, 1);
      final app = AppServices(
        DatabaseCoordinator(factory: factory, databasePath: await path()),
        clock: StoreClock(now: () => local, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      final attendance = app.attendance;
      await app.management.configure('Synthetic attendance', '0001', '0001');
      await app.management.unlock('0001');
      expect((await attendance.configuration()).flags, 0);
      expect(await attendance.shortcutVisible(), false);
      await employeeFeature(app, true);
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.attendance | AttendanceFlags.breaks,
        mode: WorkMode.free,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final worker = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic worker'),
      );
      final card = await attendance.setCredential(
        worker.id,
        pin: '248613',
        rotateCard: true,
      );
      expect(card, startsWith('SB-A'));
      expect(card!.contains(worker.name), false);
      final credentials = await app.database.read(
        (db) => db.query('attendance_credentials'),
      );
      expect(
        credentials.single['verifier'],
        isA<Uint8List>().having((v) => v.length, 'length', 32),
      );
      app.management.lock();
      await expectLater(
        attendance.recordSelf(
          identity: card,
          pin: '111111',
          action: AttendanceAction.arrive,
          operationKey: ids.next().value,
        ),
        _appError('attendanceCredentialInvalid'),
      );
      await expectLater(
        attendance.recordSelf(
          identity: card,
          pin: '248613',
          action: AttendanceAction.leave,
          operationKey: ids.next().value,
        ),
        _appError('attendanceEventState'),
      );
      final key = ids.next().value;
      final arrived = await attendance.recordSelf(
        identity: card,
        pin: '248613',
        action: AttendanceAction.arrive,
        operationKey: key,
      );
      expect(arrived.state, AttendanceState.working);
      expect(app.management.isUnlocked, false);
      final duplicate = await attendance.recordSelf(
        identity: card,
        pin: '248613',
        action: AttendanceAction.arrive,
        operationKey: key,
      );
      expect(duplicate.sessionId, arrived.sessionId);
      await expectLater(
        attendance.recordSelf(
          identity: worker.code,
          pin: '248613',
          action: AttendanceAction.arrive,
          operationKey: ids.next().value,
        ),
        _appError('attendanceEventState'),
      );
      await app.management.unlock('0001');
      await expectLater(
        attendance.configure(
          await attendance.configuration(),
          flags: 0,
          mode: WorkMode.free,
          cardPin: true,
          cashierFlags: 0,
        ),
        _appError('attendanceFinishOpenSessions'),
      );
      Future<AttendanceResult> manual(AttendanceAction action, int hour) =>
          attendance.recordManual(
            employee: worker.id,
            action: action,
            operationKey: ids.next().value,
            actualAt: DateTime.utc(2026, 12, 15, hour).millisecondsSinceEpoch,
            reason: 'Synthetic manual event',
          );
      local = DateTime.utc(2026, 12, 15, 5);
      await manual(AttendanceAction.breakStart, 5);
      local = DateTime.utc(2026, 12, 15, 6);
      await expectLater(
        manual(AttendanceAction.leave, 6),
        _appError('attendanceEventState'),
      );
      await manual(AttendanceAction.breakEnd, 6);
      local = DateTime.utc(2026, 12, 15, 10);
      await manual(AttendanceAction.leave, 10);
      final day = CalendarDate('2026-12-15');
      final dashboard = await attendance.dayOverview(
        day,
        employeeId: worker.id,
      );
      expect(dashboard.rows.single.employee, worker.id);
      expect(
        dashboard.rows.single.first,
        DateTime.utc(2026, 12, 15, 1).millisecondsSinceEpoch,
      );
      expect(dashboard.rows.single.last, local.millisecondsSinceEpoch);
      expect(dashboard.next, isNull);
      expect(
        (await attendance.dayOverview(day, employeeId: ids.next().value)).rows,
        isEmpty,
      );
      final report = (await attendance.report(day, day)).rows.single;
      expect(report.totals.presence, 9 * 3600000);
      expect(report.totals.breakTime, 3600000);
      expect(report.totals.net, 8 * 3600000);
      expect(report.outsideSchedule, false);
      app.management.lock();
      final correction = ids.next().value;
      Future<void> amend() => attendance.correctEvent(
        sessionId: report.id,
        expectedRevision: report.revision,
        eventNo: 1,
        actualAt: DateTime.utc(2026, 12, 15, 0, 45).millisecondsSinceEpoch,
        operationKey: correction,
        reason: 'Synthetic review correction',
      );
      await expectLater(
        amend(),
        _appError('managementSessionLockedEnterPinAgain'),
      );
      await app.management.unlock('0001');
      await amend();
      await amend();
      final history = await attendance.attendanceHistory(report.id);
      expect(history.map((r) => r['version']), [1, 2, 1, 1, 1]);
      expect(
        (await attendance.report(day, day)).rows.single.totals.net,
        8 * 3600000 + 900000,
      );
      final keyForGap = ids.next().value;
      Future<AttendanceResult> recordGap() => attendance.recordManualInterval(
        employee: worker.id,
        start: DateTime.utc(2026, 12, 15, 0).millisecondsSinceEpoch,
        end: DateTime.utc(2026, 12, 15, 0, 45).millisecondsSinceEpoch,
        operationKey: keyForGap,
        reason: 'Synthetic earlier interval',
      );
      final gap = await recordGap();
      expect((await recordGap()).sessionId, gap.sessionId);
      final rows = (await attendance.report(day, day)).rows;
      expect(rows.length, 2);
      final recordedGap = rows.singleWhere((row) => row.id == gap.sessionId);
      final beforeOverlap = await attendance.attendanceHistory(gap.sessionId);
      await expectLater(
        attendance.correctEvent(
          sessionId: gap.sessionId,
          expectedRevision: recordedGap.revision,
          eventNo: 2,
          actualAt: DateTime.utc(2026, 12, 15, 0, 46).millisecondsSinceEpoch,
          operationKey: ids.next().value,
          reason: 'Synthetic conflicting departure',
        ),
        _appError('attendanceSessionOverlap'),
      );
      expect(await attendance.attendanceHistory(gap.sessionId), beforeOverlap);
      await app.database.read(AttendanceRestoreValidation.validate);
    },
    timeout: const Timeout(Duration(minutes: 7)),
  );

  test(
    'A11 A24 A25 A26 A37 A41 A43 A44 A45 A46 A48 planning, approval and eligibility conflict',
    () async {
      var local = DateTime.utc(2026, 12, 14, 12);
      final app = AppServices(
        DatabaseCoordinator(factory: factory, databasePath: await path()),
        clock: StoreClock(now: () => local, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      await app.management.configure('Synthetic overnight', '0001', '0001');
      await app.management.unlock('0001');
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.custom,
        ),
      );
      final attendance = app.attendance;
      expect((await attendance.configuration()).flags, AttendanceFlags.all);
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.shift,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final worker = await app.employees.create(
        ids.next(),
        const EmployeeInput(
          name: 'Synthetic night worker',
          job: 'Inventory',
          startsOn: '2026-12-01',
        ),
      );
      final day = CalendarDate('2026-12-15'), next = moveWorkDay(day, 1);
      final shift = await attendance.saveShift(
        const WorkShift(
          label: 'Night',
          startMinute: 1320,
          endMinute: 360,
          overtime: true,
        ),
      );
      await attendance.assign([
        (
          employee: worker.id,
          shiftId: shift,
          shiftRevision: 1,
          start: day,
          end: day,
          weekdays: workWeekdayBit(day),
          kind: WorkAssignmentKind.extra,
        ),
      ], reason: 'Synthetic planned shift');
      final future = CalendarDate('2027-01-01');
      await attendance.assign([
        (
          employee: worker.id,
          shiftId: shift,
          shiftRevision: 1,
          start: future,
          end: null,
          weekdays: 127,
          kind: WorkAssignmentKind.pattern,
        ),
      ], reason: 'Synthetic prospective pattern');
      expect((await attendance.schedule(worker.id, future)).length, 1);
      final leaveType = await attendance.saveLeaveType(
        label: 'Synthetic leave',
        category: LeaveCategory.leave,
        paid: true,
        limited: true,
      );
      await attendance.setLeaveQuota(
        worker.id,
        leaveType,
        2026,
        6,
        'Synthetic quota',
      );
      final leave = await attendance.requestLeave(
        employee: worker.id,
        type: leaveType,
        start: day,
        end: day,
        portion: LeavePortion.morning,
        operation: ids.next().value,
        reason: 'Synthetic leave request',
      );
      final leaveOperation = ids.next().value;
      await attendance.decideLeave(
        leave,
        1,
        WorkDecision.approved,
        leaveOperation,
        'Approved synthetic leave',
      );
      await attendance.decideLeave(
        leave,
        1,
        WorkDecision.approved,
        leaveOperation,
        'Approved synthetic leave',
      );
      expect(await attendance.leaveQuota(worker.id, leaveType, 2026), (
        allowance: 6,
        used: 1,
      ));
      Future<AttendanceResult> manual(AttendanceAction action) =>
          attendance.recordManual(
            employee: worker.id,
            action: action,
            operationKey: ids.next().value,
            actualAt: local.millisecondsSinceEpoch,
            reason: 'Synthetic device clock',
          );
      local = DateTime.utc(2026, 12, 15, 15);
      await manual(AttendanceAction.arrive);
      final open = (await attendance.report(day, day)).rows.single;
      expect(open.day, day);
      expect(open.totals.state, AttendanceState.working);
      expect(open.totals.net, isNull);
      expect(open.conflict, true);
      await attendance.decideLeave(
        leave,
        2,
        WorkDecision.cancelled,
        ids.next().value,
        'Synthetic cancellation',
      );
      local = DateTime.utc(2026, 12, 16, 0);
      final ended = await app.employees.lifecycle(
        worker.id,
        worker.revision,
        status: EmploymentStatus.ended,
        reason: 'Synthetic end',
        date: next.iso,
      );
      await manual(AttendanceAction.leave);
      final closed = (await attendance.report(day, day)).rows.single;
      expect(closed.totals.presence, 9 * 3600000);
      expect(closed.totals.overtimeCandidate, 3600000);
      expect(closed.conflict, true);
      await expectLater(
        manual(AttendanceAction.arrive),
        _appError('attendanceEmployeeIneligible'),
      );
      local = DateTime.utc(2026, 12, 18, 0);
      await app.employees.lifecycle(
        worker.id,
        ended.revision,
        status: EmploymentStatus.ended,
        reason: 'Synthetic end correction',
        date: '2026-12-17',
      );
      final updated = (await attendance.report(day, day)).rows.single;
      expect(updated.conflict, false);
      expect(updated.day, day);
      expect(updated.totals.presence, closed.totals.presence);
      final overtime = await attendance.requestOvertime(
        employee: worker.id,
        day: day,
        sessionId: closed.id,
        operation: ids.next().value,
        reason: 'Synthetic overtime request',
      );
      await attendance.decideOvertime(
        overtime,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic approval',
        minutes: 45,
      );
      expect(
        (await attendance.report(day, day)).rows.single.approvedOvertime,
        45,
      );
      final selection = await attendance.reportWithAdministration(
        day,
        day,
        employee: worker.id,
        limit: 50,
      );
      expect(selection.sessions.single.id, closed.id);
      expect(selection.administrative.map((row) => row.decision).toSet(), {
        WorkDecision.cancelled,
        WorkDecision.approved,
      });
      expect(
        selection.administrative
            .singleWhere((row) => row.kind == 'overtime')
            .approved,
        45,
      );
      expect(attendanceAggregate(selection.sessions).present, 1);
      final splitWorker = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic second night worker'),
      );
      final splitDay = CalendarDate('2026-12-21');
      final cutoff = moveWorkDay(splitDay, 1);
      final earlier = await attendance.saveShift(
        const WorkShift(label: 'Evening', startMinute: 1080, endMinute: 1200),
      );
      await attendance.assign([
        for (final template in [earlier, shift])
          (
            employee: splitWorker.id,
            shiftId: template,
            shiftRevision: 1,
            start: splitDay,
            end: splitDay,
            weekdays: workWeekdayBit(splitDay),
            kind: WorkAssignmentKind.extra,
          ),
      ], reason: 'Synthetic split before employment cutoff');
      local = DateTime.utc(2026, 12, 21, 14);
      final evening = await attendance.recordManualInterval(
        employee: splitWorker.id,
        start: DateTime.utc(2026, 12, 21, 11).millisecondsSinceEpoch,
        end: DateTime.utc(2026, 12, 21, 13).millisecondsSinceEpoch,
        operationKey: ids.next().value,
        reason: 'Synthetic completed evening shift',
      );
      local = DateTime.utc(2026, 12, 21, 15);
      final nightArrival = await attendance.recordManual(
        employee: splitWorker.id,
        action: AttendanceAction.arrive,
        operationKey: ids.next().value,
        actualAt: local.millisecondsSinceEpoch,
        reason: 'Synthetic night shift started while eligible',
      );
      local = DateTime.utc(2026, 12, 22);
      await app.employees.lifecycle(
        splitWorker.id,
        splitWorker.revision,
        status: EmploymentStatus.ended,
        date: cutoff.iso,
        reason: 'Synthetic first ineligible day',
      );
      final nightDeparture = await attendance.recordManual(
        employee: splitWorker.id,
        action: AttendanceAction.leave,
        operationKey: ids.next().value,
        actualAt: DateTime.utc(2026, 12, 21, 23).millisecondsSinceEpoch,
        reason: 'Synthetic night shift close with eligibility conflict',
      );
      expect(nightDeparture.sessionId, nightArrival.sessionId);
      final split = (await attendance.report(splitDay, splitDay)).rows;
      expect(split, hasLength(2));
      final firstShift = split.singleWhere(
        (row) => row.id == evening.sessionId,
      );
      final overnight = split.singleWhere(
        (row) => row.id == nightArrival.sessionId,
      );
      expect(firstShift.totals.net, 2 * 3600000);
      expect(firstShift.conflict, isFalse);
      expect(overnight.day, splitDay);
      expect(overnight.totals.net, 8 * 3600000);
      expect(overnight.conflict, isTrue);
      expect(overnight.approvedOvertime, isNull);
      await app.database.read(AttendanceRestoreValidation.validate);
      await app.database.transaction(
        (db) => db.execute(
          "UPDATE attendance_sessions SET last_at=last_at+1000,revision=revision+1",
        ),
      );
      await expectLater(
        app.database.read(AttendanceRestoreValidation.validate),
        throwsFormatException,
      );
      debugPrint(
        'M5171_SCENARIOS {"conflict":true,"invalidArchiveHistoryRejected":true}',
      );
    },
    timeout: const Timeout(Duration(minutes: 7)),
  );
}
