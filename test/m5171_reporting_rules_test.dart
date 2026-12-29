import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_export.dart';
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
    'R16 weekday detail and export retain differing attendance outcomes',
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
      await app.management.configure('Synthetic period report', '0001', '0001');
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      final attendance = app.attendance;
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.shift,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final person = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic report worker'),
      );
      CalendarDate date(int day) => CalendarDate('2026-01-$day');
      final shift = await attendance.saveShift(
        const WorkShift(label: 'Morning', startMinute: 480, endMinute: 960),
      );
      final nightShift = await attendance.saveShift(
        const WorkShift(label: 'Night', startMinute: 1320, endMinute: 360),
      );
      await attendance.assign([
        (
          employee: person.id,
          shiftId: shift,
          shiftRevision: 1,
          start: date(10),
          end: date(16),
          weekdays: 127,
          kind: WorkAssignmentKind.pattern,
        ),
        (
          employee: person.id,
          shiftId: nightShift,
          shiftRevision: 1,
          start: date(10),
          end: date(10),
          weekdays: workWeekdayBit(date(10)),
          kind: WorkAssignmentKind.extra,
        ),
        (
          employee: person.id,
          shiftId: null,
          shiftRevision: null,
          start: date(12),
          end: date(12),
          weekdays: workWeekdayBit(date(12)),
          kind: WorkAssignmentKind.holiday,
        ),
      ], reason: 'Synthetic reporting week');

      final leave = await attendance.saveLeaveType(
        label: 'Leave',
        category: LeaveCategory.leave,
        paid: true,
        limited: false,
      );
      final sick = await attendance.saveLeaveType(
        label: 'Sick',
        category: LeaveCategory.sick,
        paid: true,
        limited: false,
      );
      for (final (dateNumber, type, portion, approve) in [
        (13, leave, LeavePortion.morning, true),
        (14, leave, LeavePortion.full, false),
        (15, sick, LeavePortion.full, true),
      ]) {
        final request = await attendance.requestLeave(
          employee: person.id,
          type: type,
          start: date(dateNumber),
          end: date(dateNumber),
          portion: portion,
          operation: ids.next().value,
          reason: 'Synthetic request',
        );
        if (approve) {
          await attendance.decideLeave(
            request,
            1,
            WorkDecision.approved,
            ids.next().value,
            'Synthetic decision',
          );
        }
      }
      for (final (day, start, end) in [
        (10, 1, 9),
        (11, 1, 9),
        (13, 5, 9),
        (15, 1, 9),
      ]) {
        now = DateTime.utc(2026, 1, day, 10);
        await attendance.recordManualInterval(
          employee: person.id,
          start: DateTime.utc(2026, 1, day, start).millisecondsSinceEpoch,
          end: DateTime.utc(2026, 1, day, end).millisecondsSinceEpoch,
          operationKey: ids.next().value,
          reason: 'Synthetic attendance',
        );
        if (day == 10) {
          now = DateTime.utc(2026, 1, 11);
          await attendance.recordManualInterval(
            employee: person.id,
            // Local 22:00–06:00 anchors the second shift to the prior work day.
            start: DateTime.utc(2026, 1, 10, 15).millisecondsSinceEpoch,
            end: DateTime.utc(2026, 1, 10, 23).millisecondsSinceEpoch,
            operationKey: ids.next().value,
            reason: 'Synthetic scheduled night attendance',
          );
        }
        if (day == 11) {
          final row = (await attendance.report(
            date(day),
            date(day),
          )).rows.single;
          await attendance.reverseSession(
            row.id,
            row.revision,
            ids.next().value,
            'Synthetic reversal',
          );
        }
      }
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.free,
        cardPin: true,
        cashierFlags: 0,
      );
      now = DateTime.utc(2026, 1, 16, 2);
      await attendance.recordManual(
        employee: person.id,
        action: AttendanceAction.arrive,
        operationKey: ids.next().value,
        actualAt: now.millisecondsSinceEpoch,
        reason: 'Synthetic open attendance',
      );
      now = DateTime.utc(2026, 1, 17);

      final selected = await attendance.reportWithAdministration(
        date(10),
        date(16),
        includeDays: true,
        limit: 100,
      );
      final expected = {
        10: {'attendancePresent'},
        11: {'attendanceAbsent'},
        12: {'attendanceCategory_holiday'},
        13: {'attendancePresent', 'attendanceCategory_leave'},
        14: {'attendanceDecision_pending', 'attendanceAbsent'},
        15: {
          'attendancePresent',
          'attendanceCategory_sick',
          'attendanceOwnerReview',
        },
        16: {'attendancePresent', 'attendanceIncomplete'},
      };
      expect(
        {for (final row in selected.days) row.day: row.statuses.toSet()},
        {for (final item in expected.entries) date(item.key): item.value},
      );
      expect(selected.sessions.where((row) => row.reversed), hasLength(1));
      final split = selected.sessions
          .where((row) => row.day == date(10))
          .toList();
      expect(split, hasLength(2));
      final night = split.singleWhere(
        (row) => StoreClock().dateAt(row.totals.last, row.zone) == date(11),
      );
      expect(night.totals.net, const Duration(hours: 8).inMilliseconds);
      final total = attendanceAggregate(selected.sessions);
      expect(total.present, 4);
      expect(total.incomplete, 1);
      expect(total.presence, const Duration(hours: 28).inMilliseconds);
      expect(total.net, const Duration(hours: 28).inMilliseconds);

      final workbook = await attendanceExport(
        selected.sessions,
        date(10),
        date(16),
        language: 'en',
        pdf: false,
        administrative: selected.administrative,
        days: selected.days,
      );
      final sheet = utf8.decode(
        ZipDecoder()
            .decodeBytes(workbook)
            .findFile('xl/worksheets/sheet1.xml')!
            .content,
      );
      for (final value in [
        'Session reversed',
        'Holiday',
        'Pending approval',
        'Sick leave',
        'Total effective sessions',
      ]) {
        expect(sheet, contains(value));
      }
      final summary = RegExp(
        r'<row[^>]*>(?:(?!</row>).)*Total effective sessions(?:(?!</row>).)*</row>',
      ).firstMatch(sheet)!.group(0)!;
      final totals = RegExp(r'<v>([^<]+)</v>')
          .allMatches(summary)
          .map((match) => double.parse(match.group(1)!))
          .toList();
      expect(totals.first, closeTo(28 / 24, 1e-10));
      expect(totals.last, closeTo(28 / 24, 1e-10));

      final pdf = await attendanceExport(
        selected.sessions,
        date(10),
        date(16),
        language: 'en',
        pdf: true,
        administrative: selected.administrative,
        days: selected.days,
      );
      expect(ascii.decode(pdf.take(8).toList()), '%PDF-1.4');
    },
  );

  test(
    'R08 half-day tracks elapsed working spans across split and night shifts',
    () {
      final day = CalendarDate('2026-12-30');
      final clock = StoreClock();
      const zone = 'Asia/Makassar';
      const first = WorkShift(
        label: '18–20',
        startMinute: 1080,
        endMinute: 1200,
      );
      const second = WorkShift(
        label: '22–04',
        startMinute: 1320,
        endMinute: 240,
        breakMode: WorkBreak.fixed,
        breakMinutes: 30,
      );
      final occurrences = [
        for (final (index, shift) in [first, second].indexed)
          (
            id: '$index',
            revision: 1,
            day: day,
            shift: shift,
            start: shift.interval(clock, day, zone).start,
            end: shift.interval(clock, day, zone).end,
          ),
      ];
      final before = leaveIntervals(occurrences, LeavePortion.morning);
      final after = leaveIntervals(occurrences, LeavePortion.afternoon);
      expect(before.map((span) => span.end - span.start), [7200000, 7200000]);
      expect(after.single.end - after.single.start, 14400000);
      expect(
        clock.dateAt(after.single.start, zone),
        CalendarDate('2026-12-31'),
      );
      expect(clock.displayTime(after.single.start, zone), endsWith('00:00'));
      expect(subtractWorkIntervals(after, before), after);
    },
  );

  test(
    'R09 annual quotas, retries and field work stay consistent across year end',
    () async {
      var now = DateTime.utc(2026, 12, 28);
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final app = AppServices(db, clock: StoreClock(now: () => now));
      await app.management.configure('Synthetic calendar', '0001', '0001');
      await app.management.unlock('0001');
      await employeeFeature(app, true);
      final attendance = app.attendance;
      await attendance.configure(
        await attendance.configuration(),
        flags: AttendanceFlags.all,
        mode: WorkMode.shift,
        cardPin: true,
        cashierFlags: 0,
      );
      const ids = IdGenerator();
      final staff = await app.employees.create(
        ids.next(),
        const EmployeeInput(name: 'Synthetic calendar employee'),
      );
      final december = CalendarDate('2026-12-31');
      final january = CalendarDate('2027-01-01');
      final fieldDay = CalendarDate('2027-01-02');
      final template = await attendance.saveShift(
        const WorkShift(
          label: 'Synthetic shift',
          startMinute: 480,
          endMinute: 960,
        ),
      );
      await attendance.assign([
        (
          employee: staff.id,
          shiftId: template,
          shiftRevision: 1,
          start: december,
          end: fieldDay,
          weekdays: 127,
          kind: WorkAssignmentKind.pattern,
        ),
      ], reason: 'Synthetic year-end pattern');
      final leaveType = await attendance.saveLeaveType(
        label: 'Synthetic leave',
        category: LeaveCategory.leave,
        paid: true,
        limited: true,
      );
      final fieldWork = await attendance.saveLeaveType(
        label: 'Synthetic field work',
        category: LeaveCategory.fieldWork,
        paid: true,
        limited: false,
      );
      Future<String> request(
        String type,
        CalendarDate start,
        CalendarDate end,
      ) => attendance.requestLeave(
        employee: staff.id,
        type: type,
        start: start,
        end: end,
        portion: LeavePortion.full,
        operation: ids.next().value,
        reason: 'Synthetic request',
      );
      await attendance.setLeaveQuota(
        staff.id,
        leaveType,
        2026,
        2,
        'December quota',
      );
      await attendance.setLeaveQuota(
        staff.id,
        leaveType,
        2027,
        1,
        'January quota',
      );
      final leave = await request(leaveType, december, january);
      final approval = ids.next().value;
      await expectLater(
        attendance.decideLeave(
          leave,
          1,
          WorkDecision.approved,
          approval,
          'Synthetic approval',
        ),
        throwsA(isA<AppError>()),
      );
      expect((await attendance.leaveQuota(staff.id, leaveType, 2026)).used, 0);
      expect((await attendance.leaveQuota(staff.id, leaveType, 2027)).used, 0);
      await attendance.setLeaveQuota(
        staff.id,
        leaveType,
        2027,
        2,
        'January quota revision',
      );
      for (var attempt = 0; attempt < 2; attempt++) {
        await attendance.decideLeave(
          leave,
          1,
          WorkDecision.approved,
          approval,
          'Synthetic approval',
        );
      }
      for (final year in [2026, 2027]) {
        expect(await attendance.leaveQuota(staff.id, leaveType, year), (
          allowance: 2,
          used: 2,
        ));
      }
      final duty = await request(fieldWork, fieldDay, fieldDay);
      await attendance.decideLeave(
        duty,
        1,
        WorkDecision.approved,
        ids.next().value,
        'Synthetic field decision',
      );
      now = DateTime.utc(2027, 1, 3);
      final day = (await attendance.dayOverview(fieldDay)).rows.single;
      expect(day.statuses, contains('attendanceCategory_fieldWork'));
      expect(day.statuses, isNot(contains('attendanceAbsent')));
      final result = await attendance.recordManualInterval(
        employee: staff.id,
        start: DateTime.utc(2027, 1, 2, 1).millisecondsSinceEpoch,
        end: DateTime.utc(2027, 1, 2, 9).millisecondsSinceEpoch,
        operationKey: ids.next().value,
        reason: 'Synthetic field attendance',
      );
      expect(result.conflict, isFalse);
      await attendance.decideLeave(
        leave,
        2,
        WorkDecision.cancelled,
        ids.next().value,
        'Synthetic cancellation',
      );
      for (final year in [2026, 2027]) {
        expect(await attendance.leaveQuota(staff.id, leaveType, year), (
          allowance: 2,
          used: 0,
        ));
      }
      await app.database.read(AttendanceRestoreValidation.validate);
    },
  );

  test(
    'R17 administrative day totals clip a full-day request to the selected dates',
    () {
      AttendanceAdministrativeRow item(
        LeavePortion portion,
        WorkDecision decision,
        String start,
        String end,
      ) => (
        id: 'test',
        revision: 1,
        sessionId: null,
        sessionRevision: null,
        manualInterval: null,
        name: 'Synthetic employee',
        kind: 'leave',
        decision: decision,
        start: CalendarDate(start),
        end: CalendarDate(end),
        portion: portion,
        paid: true,
        candidate: null,
        approved: null,
        conflict: false,
      );
      final from = CalendarDate('2027-01-01'), to = CalendarDate('2027-01-02');
      expect(
        attendanceLeaveDays(
          item(
            LeavePortion.full,
            WorkDecision.approved,
            '2026-12-30',
            '2027-01-01',
          ),
          from,
          to,
        ),
        1,
      );
      expect(
        attendanceLeaveDays(
          item(
            LeavePortion.afternoon,
            WorkDecision.approved,
            '2027-01-02',
            '2027-01-02',
          ),
          from,
          to,
        ),
        .5,
      );
      expect(
        attendanceLeaveDays(
          item(
            LeavePortion.full,
            WorkDecision.pending,
            '2027-01-01',
            '2027-01-01',
          ),
          from,
          to,
        ),
        isNull,
      );
      expect(
        attendanceLeaveDays(
          item(
            LeavePortion.morning,
            WorkDecision.cancelled,
            '2027-01-02',
            '2027-01-02',
          ),
          from,
          to,
        ),
        isNull,
      );
    },
  );
}
