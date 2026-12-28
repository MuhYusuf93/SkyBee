import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';

void main() {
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
