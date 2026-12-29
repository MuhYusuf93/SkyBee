import 'package:timezone/timezone.dart' as tz;

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/time/store_clock.dart';

enum WorkMode { free, fixed, shift }

enum WorkBreak { none, fixed, actual }

enum AttendanceAction { arrive, breakStart, breakEnd, leave }

enum AttendanceState { working, resting, closed, reversed }

enum AttendanceMethod { pin, card, ownerAccount, manual }

enum WorkAssignmentKind { pattern, extra, override, holiday }

enum WorkDecision { draft, pending, approved, rejected, cancelled }

enum LeaveCategory { permission, sick, leave, fieldWork, holiday }

enum LeavePortion { full, morning, afternoon }

typedef WorkInterval = ({int start, int end});

/// Split the elapsed scheduled shift spans in half, excluding gaps between
/// shifts. Fixed deductions have no scheduled time of day and cannot define
/// an excused interval. A night shift uses instants on its original work day.
List<WorkInterval> leaveIntervals(
  List<WorkOccurrence> shifts,
  LeavePortion portion,
) {
  final spans = shifts
      .map((shift) => (start: shift.start, end: shift.end))
      .toList();
  if (portion == LeavePortion.full) return spans;
  var remaining =
      spans.fold(0, (sum, span) => sum + span.end - span.start) ~/ 2;
  final result = <WorkInterval>[];
  for (final span in spans) {
    final length = span.end - span.start;
    final firstHalf = remaining.clamp(0, length);
    if (portion == LeavePortion.morning && firstHalf > 0) {
      result.add((start: span.start, end: span.start + firstHalf));
    }
    if (portion == LeavePortion.afternoon && firstHalf < length) {
      result.add((start: span.start + firstHalf, end: span.end));
    }
    remaining -= firstHalf;
  }
  return result;
}

/// Keep the uncovered pieces of each shift; touching edges do not overlap.
List<WorkInterval> subtractWorkIntervals(
  List<WorkInterval> spans,
  Iterable<WorkInterval> stops,
) {
  var remaining = spans;
  for (final stop in stops) {
    remaining = [
      for (final current in remaining)
        if (current.start >= stop.end || stop.start >= current.end)
          current
        else ...[
          if (current.start < stop.start)
            (start: current.start, end: stop.start),
          if (stop.end < current.end) (start: stop.end, end: current.end),
        ],
    ];
  }
  return remaining;
}

final attendanceCardToken = RegExp(r'^SB-A[0-9a-f]{40}$');

enum ShiftSwapSource { owner, employee, unknown }

final class AttendanceFlags {
  static const attendance = 1;
  static const schedule = 2;
  static const shift = 4;
  static const breaks = 8;
  static const leave = 16;
  static const overtime = 32;
  static const all = 63;

  static bool valid(int flags) =>
      flags >= 0 &&
      flags <= all &&
      (flags & shift == 0 || flags & schedule != 0);
}

final class WorkShift {
  const WorkShift({
    required this.label,
    required this.startMinute,
    required this.endMinute,
    this.color = 0xff36726e,
    this.breakMode = WorkBreak.none,
    this.breakMinutes = 0,
    this.lateGrace = 0,
    this.earlyGrace = 0,
    this.overtime = false,
    this.archived = false,
  });

  WorkShift.fromRow(Map<String, Object?> row)
    : label = row['label'] as String,
      startMinute = row['start_minute'] as int,
      endMinute = row['end_minute'] as int,
      color = row['color'] as int,
      breakMode = WorkBreak.values.byName(row['break_mode'] as String),
      breakMinutes = row['break_minutes'] as int,
      lateGrace = row['late_grace'] as int,
      earlyGrace = row['early_grace'] as int,
      overtime = row['overtime'] == 1,
      archived = row['archived'] == 1;

  final String label;
  final int startMinute, endMinute, color, breakMinutes, lateGrace, earlyGrace;
  final WorkBreak breakMode;
  final bool overtime, archived;
  bool get crossesMidnight => endMinute < startMinute;

  void validate() {
    if (label.trim().isEmpty ||
        label.trim().length > 80 ||
        startMinute < 0 ||
        startMinute >= 1440 ||
        endMinute < 0 ||
        endMinute >= 1440 ||
        startMinute == endMinute ||
        color < 0 ||
        color > 0xffffffff ||
        lateGrace < 0 ||
        lateGrace > 720 ||
        earlyGrace < 0 ||
        earlyGrace > 720 ||
        breakMinutes < 0 ||
        (breakMode == WorkBreak.fixed
            ? breakMinutes > (endMinute - startMinute) % 1440
            : breakMinutes != 0)) {
      throw const AppError('attendanceInvalidShift');
    }
  }

  ({int start, int end}) interval(
    StoreClock clock,
    CalendarDate day,
    String zone,
  ) {
    final start = workMinute(clock, day, zone, startMinute);
    final end = workMinute(
      clock,
      crossesMidnight ? moveWorkDay(day, 1) : day,
      zone,
      endMinute,
    );
    if (start >= end) throw const AppError('attendanceInvalidShift');
    return (start: start, end: end);
  }

  Map<String, Object> get columns => {
    'label': label.trim(),
    'start_minute': startMinute,
    'end_minute': endMinute,
    'color': color,
    'break_mode': breakMode.name,
    'break_minutes': breakMinutes,
    'late_grace': lateGrace,
    'early_grace': earlyGrace,
    'overtime': overtime ? 1 : 0,
    'archived': archived ? 1 : 0,
  };
}

CalendarDate moveWorkDay(CalendarDate day, int days) => CalendarDate(
  DateTime.parse(
    '${day.iso}T00:00:00Z',
  ).add(Duration(days: days)).toIso8601String().split('T').first,
);

int workDaysBetween(CalendarDate first, CalendarDate last) => DateTime.parse(
  '${last.iso}T00:00:00Z',
).difference(DateTime.parse('${first.iso}T00:00:00Z')).inDays;

int workWeekdayBit(CalendarDate day) =>
    1 << (DateTime.parse('${day.iso}T00:00:00Z').weekday - 1);

int workOffset(int instant, String zone) =>
    tz.TZDateTime.fromMillisecondsSinceEpoch(
      tz.getLocation(zone),
      instant,
    ).timeZoneOffset.inMinutes;

/// Validate gaps and repeated local minutes before converting a plan to UTC.
int workMinute(StoreClock clock, CalendarDate day, String zone, int minute) {
  if (minute < 0 || minute >= 1440) {
    throw const AppError('attendanceInvalidTime');
  }
  try {
    final instant = clock.localMinute(day, zone, minute ~/ 60, minute % 60);
    final milliseconds = instant.milliseconds;
    final offset = workOffset(milliseconds, zone);
    for (final direction in [-1, 1]) {
      final neighboring = workOffset(milliseconds + direction * 86400000, zone);
      if (neighboring == offset) continue;
      final other = milliseconds + (offset - neighboring) * 60000;
      if (workOffset(other, zone) == neighboring) {
        throw const AppError('attendanceInvalidTime');
      }
    }
    return milliseconds;
  } on FormatException {
    throw const AppError('attendanceInvalidTime');
  }
}

typedef WorkOccurrence = ({
  String id,
  int revision,
  CalendarDate day,
  WorkShift shift,
  int start,
  int end,
});

typedef AttendanceEvent = ({AttendanceAction action, int at, bool clockAlert});

typedef AttendanceTotals = ({
  AttendanceState state,
  int first,
  int last,
  int? presence,
  int? breakTime,
  int? net,
  int? late,
  int? early,
  int? lateBeyondGrace,
  int? earlyBeyondGrace,
  int? overtimeCandidate,
  bool anomaly,
});

int _positive(int value) => value < 0 ? 0 : value;

/// Replays the selected event revisions. The same rules run on an authenticated
/// staged database so a damaged projection cannot acquire operational state.
AttendanceTotals replayAttendance(
  Iterable<AttendanceEvent> events, {
  required WorkBreak breakMode,
  int breakMinutes = 0,
  int? scheduledStart,
  int? scheduledEnd,
  int lateGrace = 0,
  int earlyGrace = 0,
  bool overtime = false,
}) {
  AttendanceState? state;
  int? first, last, breakStart;
  var breakTime = 0;
  var outsideBreak = 0;
  var anomaly = false;
  for (final event in events) {
    if (last != null && event.at <= last) {
      throw const AppError('attendanceEventOrder');
    }
    final next = switch ((state, event.action)) {
      (null, AttendanceAction.arrive) => AttendanceState.working,
      (AttendanceState.working, AttendanceAction.breakStart)
          when breakMode == WorkBreak.actual =>
        AttendanceState.resting,
      (AttendanceState.resting, AttendanceAction.breakEnd) =>
        AttendanceState.working,
      (AttendanceState.working, AttendanceAction.leave) =>
        AttendanceState.closed,
      _ => throw const AppError('attendanceEventState'),
    };
    if (next == AttendanceState.resting) breakStart = event.at;
    if (event.action == AttendanceAction.breakEnd) {
      final start = breakStart!;
      breakTime += event.at - start;
      if (scheduledEnd != null) {
        outsideBreak += _positive(
          event.at - (start > scheduledEnd ? start : scheduledEnd),
        );
        final before = event.at < scheduledStart! ? event.at : scheduledStart;
        outsideBreak += _positive(before - start);
      }
    }
    state = next;
    first ??= event.at;
    last = event.at;
    anomaly |= event.clockAlert;
  }
  if (state == null) throw const AppError('attendanceEventState');
  final elapsed = last! - first!;
  anomaly |= elapsed > const Duration(hours: 24).inMilliseconds;
  final closed = state == AttendanceState.closed;
  if (closed && breakMode == WorkBreak.fixed) {
    final fixed = breakMinutes * 60000;
    anomaly |= fixed > elapsed;
    breakTime = fixed > elapsed ? elapsed : fixed;
  }
  final late = scheduledStart == null
      ? null
      : _positive(first - scheduledStart);
  final early = closed && scheduledEnd != null
      ? _positive(scheduledEnd - last)
      : null;
  final before = scheduledStart == null
      ? 0
      : _positive((last < scheduledStart ? last : scheduledStart) - first);
  final after = scheduledEnd == null
      ? 0
      : _positive(last - (first > scheduledEnd ? first : scheduledEnd));
  final outside = before + after;
  // Fixed breaks have no actual interval. Allocate once, conservatively, to
  // scheduled time first and then any remaining time outside the schedule.
  final deduction = breakMode == WorkBreak.fixed
      ? _positive(breakTime - (elapsed - outside))
      : outsideBreak;
  return (
    state: state,
    first: first,
    last: last,
    presence: closed ? elapsed : null,
    breakTime: closed ? breakTime : null,
    net: closed ? elapsed - breakTime : null,
    late: late,
    early: early,
    lateBeyondGrace: late == null ? null : _positive(late - lateGrace * 60000),
    earlyBeyondGrace: early == null
        ? null
        : _positive(early - earlyGrace * 60000),
    overtimeCandidate: overtime && closed && scheduledEnd != null
        ? _positive(outside - deduction)
        : null,
    anomaly: anomaly,
  );
}

bool validWorkDecision(WorkDecision? before, WorkDecision after) =>
    switch (before) {
      null => after == WorkDecision.draft || after == WorkDecision.pending,
      WorkDecision.draft =>
        after == WorkDecision.pending || after == WorkDecision.cancelled,
      WorkDecision.pending =>
        after == WorkDecision.approved ||
            after == WorkDecision.rejected ||
            after == WorkDecision.cancelled,
      WorkDecision.approved =>
        after == WorkDecision.approved || after == WorkDecision.cancelled,
      _ => false,
    };
