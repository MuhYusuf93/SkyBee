import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/attendance/application/attendance_export.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('SKYBEE_M5171_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  const scope = 'm5171-fixture-workspace';
  const phrase = 'Synthetic M5171 Browser Backup';
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: scope),
  );
  var now = DateTime.utc(2026, 12, 28, 10);
  AppServices open(String file) => AppServices(
    DatabaseCoordinator(factory: factory, databasePath: file),
    clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
  );
  final app = open(WorkspaceBackup.activeDatabase(scope));
  final donor = open('m5171-synthetic-donor.db');
  const ids = IdGenerator();
  final date = CalendarDate('2026-12-28');
  final reversedDay = moveWorkDay(date, 1);
  final rehireDay = moveWorkDay(date, 3);
  var stage = 'read restored workspace';
  try {
    if (WorkspaceBackup.hasSelection(scope)) {
      await app.management.unlock('0001');
      final selection = await app.attendance.reportWithAdministration(
        date,
        date,
        limit: 100,
        includeDays: true,
      );
      final report = selection.sessions.single;
      final leave = selection.administrative.singleWhere(
        (row) => row.kind == 'leave',
      );
      final overtime = selection.administrative.singleWhere(
        (row) => row.kind == 'overtime',
      );
      final history = await app.attendance.attendanceHistory(report.id);
      final reversed = (await app.attendance.report(
        reversedDay,
        reversedDay,
      )).rows.single;
      final source = (await app.attendance.requests(
        overtime: true,
        employee: reversed.employee,
        decision: WorkDecision.approved,
        from: reversedDay,
        to: reversedDay,
      )).single;
      final rehire = await app.employees.effectiveAt(
        reversed.employee,
        rehireDay,
      );
      final manual = await app.database.read(
        (db) => db.rawQuery(
          '''
        SELECT r.state,r.approved_minutes,i.start_at,i.end_at
        FROM work_overtime_revisions r JOIN work_overtime_intervals i ON i.id=r.id
        WHERE r.employee_id=? AND r.work_day=? AND NOT EXISTS(
          SELECT 1 FROM work_overtime_revisions n WHERE n.id=r.id AND n.revision>r.revision)
        ORDER BY i.start_at,r.state
      ''',
          [report.employee, rehireDay.iso],
        ),
      );
      final manualApprovals = manual
          .where((row) => row['state'] == 'approved')
          .toList();
      final swaps = await app.database.read(
        (db) => db.rawQuery('''
        SELECT s.request_source, e.name, a.actor_role, a.action
        FROM work_shift_swaps s
        JOIN employee_revisions e
          ON e.employee_id=s.requester_id AND e.revision=s.requester_revision
        JOIN audit_log a ON a.id=s.id
      '''),
      );
      if (report.totals.net != 8 * 3600000 ||
          leave.decision != WorkDecision.approved ||
          leave.portion != LeavePortion.morning ||
          overtime.candidate != 3600000 ||
          overtime.approved != 45 ||
          history.length != 2 ||
          !reversed.reversed ||
          !reversed.approvalNeedsReview ||
          reversed.approvedOvertime != 90 ||
          source['candidate_ms'] != 7200000 ||
          source['session_revision'] != 2 ||
          rehire?.period != 2 ||
          manual.length != 3 ||
          manual.where((row) => row['state'] == 'cancelled').length != 1 ||
          manualApprovals.length != 2 ||
          manualApprovals[0]['approved_minutes'] != 45 ||
          manualApprovals[1]['approved_minutes'] != 30 ||
          (manualApprovals[0]['end_at'] as int) >
              (manualApprovals[1]['start_at'] as int) ||
          (await app.attendance.schedule(
            reversed.employee,
            rehireDay,
          )).isNotEmpty ||
          swaps.length != 1 ||
          swaps.single['request_source'] != 'employee' ||
          swaps.single['name'] != 'Synthetic browser shift partner' ||
          swaps.single['actor_role'] != 'owner' ||
          swaps.single['action'] != 'work_shift_swap_approved' ||
          await app.database.read((db) => db.getVersion()) != Schema.version) {
        throw StateError('Attendance was not preserved');
      }
      final excel = await attendanceExport(
        selection.sessions,
        date,
        date,
        language: 'id',
        pdf: false,
        administrative: selection.administrative,
        days: selection.days,
      );
      if (ascii.decode(excel.take(2).toList()) != 'PK') {
        throw StateError('Attendance workbook could not be exported');
      }
      final pdf = await attendanceExport(
        selection.sessions,
        date,
        date,
        language: 'id',
        pdf: true,
        administrative: selection.administrative,
        days: selection.days,
      );
      if (ascii.decode(pdf.take(8).toList()) != '%PDF-1.4') {
        throw StateError('Attendance PDF could not be exported');
      }
      if (const bool.fromEnvironment('SKYBEE_M5171_CAPTURE_REPORT_PDF')) {
        final weeks = [
          for (var index = 0; index < 42; index++)
            (
              id: 'synthetic-report-${index + 1}',
              employee: report.employee,
              name: 'Synthetic staff ${index + 1}',
              job: report.job,
              day: moveWorkDay(date, index),
              zone: report.zone,
              revision: report.revision,
              totals: report.totals,
              conflict: index % 7 == 0,
              outsideSchedule: report.outsideSchedule,
              approvedOvertime: report.approvedOvertime,
              approvalNeedsReview: report.approvalNeedsReview,
              reversed: report.reversed,
            ),
        ];
        final reviewPdf = await attendanceExport(
          weeks,
          weeks.first.day,
          weeks.last.day,
          language: 'en',
          pdf: true,
          administrative: selection.administrative,
          days: selection.days,
        );
        web.document.documentElement?.setAttribute(
          'data-m5171-attendance-pdf',
          base64Encode(reviewPdf),
        );
      }
      runApp(
        const MaterialApp(
          locale: Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: Center(child: StoreModeComparisonButton())),
        ),
      );
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _result({
          'pass': true,
          'schema': Schema.version,
          'restored': true,
          'events': history.length,
          'administrativeDecisions': selection.administrative.length,
          'workbookExported': true,
          'attendancePdfExported': true,
          'correctedBusinessHistoryValidated': true,
          'forgedOvertimeRejected': true,
          'duplicatedApprovalRejected': true,
          'missingSessionRevisionRejected': true,
          'swapProvenanceRestored': true,
          'reversalAndRehireRestored': true,
          'independentManualReissueRestored': true,
        }),
      );
      return;
    }
    stage = 'provision donor';
    final setup = await donor.onboarding.load();
    const draft = OnboardingDraft(
      name: 'Synthetic attendance browser',
      profileTemplate: StoreProfileTemplate.custom,
    );
    final identity = await donor.onboarding.save(
      draft,
      step: 2,
      revision: setup.revision,
    );
    final pins = await donor.management.prepareOnboardingPins(
      revision: identity.revision,
      ownerPin: '0001',
      confirmation: '0001',
    );
    await donor.management.acknowledgeOnboardingRecovery(pins.proof);
    final confirmed = await donor.onboarding.load();
    final ready = await donor.onboarding.save(
      draft,
      step: 7,
      revision: confirmed.revision,
    );
    await donor.onboarding.finish(ready.revision);
    await donor.management.unlock('0001');
    await donor.attendance.configure(
      await donor.attendance.configuration(),
      flags: AttendanceFlags.all,
      mode: WorkMode.fixed,
      cardPin: true,
      cashierFlags: 0,
    );
    stage = 'record actual events';
    final employee = await donor.employees.create(
      ids.next(),
      const EmployeeInput(name: 'Synthetic browser employee'),
    );
    final shift = await donor.attendance.saveShift(
      const WorkShift(
        label: 'Synthetic browser shift',
        startMinute: 480,
        endMinute: 900,
        overtime: true,
      ),
    );
    await donor.attendance.assign([
      (
        employee: employee.id,
        shiftId: shift,
        shiftRevision: 1,
        start: date,
        end: date,
        weekdays: workWeekdayBit(date),
        kind: WorkAssignmentKind.extra,
      ),
    ], reason: 'Synthetic planned shift');
    for (final (action, hour) in [
      (AttendanceAction.arrive, 1),
      (AttendanceAction.leave, 9),
    ]) {
      await donor.attendance.recordManual(
        employee: employee.id,
        action: action,
        operationKey: ids.next().value,
        actualAt: DateTime.utc(2026, 12, 28, hour).millisecondsSinceEpoch,
        reason: 'Synthetic browser event',
      );
    }
    final session = (await donor.attendance.report(date, date)).rows.single;
    final overtimeId = await donor.attendance.requestOvertime(
      employee: employee.id,
      day: date,
      sessionId: session.id,
      operation: ids.next().value,
      reason: 'Synthetic session overtime',
    );
    await donor.attendance.decideOvertime(
      overtimeId,
      1,
      WorkDecision.approved,
      ids.next().value,
      'Synthetic overtime approval',
      minutes: 45,
    );
    final type = await donor.attendance.saveLeaveType(
      label: 'Synthetic browser leave',
      category: LeaveCategory.leave,
      paid: true,
      limited: false,
    );
    final leave = await donor.attendance.requestLeave(
      employee: employee.id,
      type: type,
      start: date,
      end: date,
      portion: LeavePortion.morning,
      operation: ids.next().value,
      reason: 'Synthetic browser leave',
    );
    await donor.attendance.decideLeave(
      leave,
      1,
      WorkDecision.approved,
      ids.next().value,
      'Synthetic approval',
    );
    stage = 'record shift request provenance';
    final partner = await donor.employees.create(
      ids.next(),
      const EmployeeInput(name: 'Synthetic browser shift partner'),
    );
    final swapDay = CalendarDate('2026-12-30');
    final secondShift = await donor.attendance.saveShift(
      const WorkShift(
        label: 'Synthetic browser late shift',
        startMinute: 900,
        endMinute: 1320,
      ),
    );
    await donor.attendance.assign([
      for (final (id, template) in [
        (employee.id, shift),
        (partner.id, secondShift),
      ])
        (
          employee: id,
          shiftId: template,
          shiftRevision: 1,
          start: swapDay,
          end: swapDay,
          weekdays: workWeekdayBit(swapDay),
          kind: WorkAssignmentKind.pattern,
        ),
    ], reason: 'Synthetic browser swap sources');
    await donor.attendance.swap(
      employee.id,
      partner.id,
      swapDay,
      'Synthetic browser request',
      requestedBy: ShiftSwapSource.employee,
      requestingEmployee: partner.id,
    );
    stage = 'record revised attendance before rehire';
    await donor.attendance.assign([
      (
        employee: partner.id,
        shiftId: shift,
        shiftRevision: 1,
        start: reversedDay,
        end: reversedDay,
        weekdays: workWeekdayBit(reversedDay),
        kind: WorkAssignmentKind.extra,
      ),
    ], reason: 'Synthetic reversal source shift');
    now = DateTime.utc(2026, 12, 29, 10, 30);
    final completed = await donor.attendance.recordManualInterval(
      employee: partner.id,
      start: DateTime.utc(2026, 12, 29, 1).millisecondsSinceEpoch,
      end: DateTime.utc(2026, 12, 29, 10).millisecondsSinceEpoch,
      operationKey: ids.next().value,
      reason: 'Synthetic session for historical approval',
    );
    final review = await donor.attendance.requestOvertime(
      employee: partner.id,
      day: reversedDay,
      sessionId: completed.sessionId,
      operation: ids.next().value,
      reason: 'Synthetic historical approval source',
    );
    await donor.attendance.decideOvertime(
      review,
      1,
      WorkDecision.approved,
      ids.next().value,
      'Synthetic approval before correction',
      minutes: 90,
    );
    await donor.attendance.correctEvent(
      sessionId: completed.sessionId,
      expectedRevision: 2,
      eventNo: 2,
      actualAt: DateTime.utc(2026, 12, 29, 9, 30).millisecondsSinceEpoch,
      operationKey: ids.next().value,
      reason: 'Synthetic corrected departure',
    );
    await donor.attendance.reverseSession(
      completed.sessionId,
      3,
      ids.next().value,
      'Synthetic session reversal',
    );
    now = DateTime.utc(2026, 12, 30, 10);
    final ended = await donor.employees.lifecycle(
      partner.id,
      partner.revision,
      status: EmploymentStatus.ended,
      date: '2026-12-30',
      reason: 'Synthetic end of employment',
    );
    now = DateTime.utc(2026, 12, 31, 10);
    await donor.employees.lifecycle(
      partner.id,
      ended.revision,
      status: EmploymentStatus.active,
      date: rehireDay.iso,
      reason: 'Synthetic rehire',
    );
    stage = 'record independent administrative overtime';
    Future<String> requestInterval(int start, int end) =>
        donor.attendance.requestOvertime(
          employee: employee.id,
          day: rehireDay,
          manualInterval: (
            start: DateTime.utc(2026, 12, 31, start).millisecondsSinceEpoch,
            end: DateTime.utc(2026, 12, 31, end).millisecondsSinceEpoch,
          ),
          operation: ids.next().value,
          reason: 'Synthetic independent activity',
        );
    Future<void> approveInterval(String id, int minutes) =>
        donor.attendance.decideOvertime(
          id,
          1,
          WorkDecision.approved,
          ids.next().value,
          'Synthetic separate approval',
          minutes: minutes,
        );
    final replaced = await requestInterval(1, 2);
    await approveInterval(replaced, 45);
    final cancel = ids.next().value;
    for (var attempt = 0; attempt < 2; attempt++) {
      await donor.attendance.decideOvertime(
        replaced,
        2,
        WorkDecision.cancelled,
        cancel,
        'Synthetic cancelled interval',
      );
    }
    await approveInterval(await requestInterval(1, 2), 45);
    await approveInterval(await requestInterval(3, 4), 30);
    final backup = WorkspaceBackup(
      factory,
      donor.management,
      selectionKey: scope,
    );
    final archive = await backup.create(phrase);
    const revisions = 'work_overtime_revisions';
    Future<void> requireStructure(DatabaseExecutor db) async {
      if ((await db.rawQuery('PRAGMA quick_check')).single.values.single !=
              'ok' ||
          (await db.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
        throw StateError('Archive fixture must pass SQLite integrity');
      }
    }

    Future<void> editFixture(
      String operation,
      Future<void> Function(DatabaseExecutor) edit,
    ) => donor.database.transaction((db) async {
      final name = '${revisions}_no_$operation';
      final entry = (await db.rawQuery(
        'SELECT sql FROM sqlite_master WHERE name=?',
        [name],
      )).single;
      await db.execute('DROP TRIGGER $name');
      await edit(db);
      await db.execute(entry['sql'] as String);
      await requireStructure(db);
    });

    final duplicate = ids.next().value;
    await donor.database.transaction((db) async {
      for (final row in await db.query(
        revisions,
        where: 'id=?',
        whereArgs: [overtimeId],
        orderBy: 'revision',
      )) {
        await db.insert(revisions, {
          ...row,
          'id': duplicate,
          'operation_key': ids.next().value,
        });
      }
      await requireStructure(db);
    });
    final duplicateApproval = await backup.create(phrase);
    await editFixture('delete', (db) async {
      await db.delete(revisions, where: 'id=?', whereArgs: [duplicate]);
    });
    await editFixture('update', (db) async {
      await db.update(
        revisions,
        {'session_revision': session.revision + 1},
        where: 'id=?',
        whereArgs: [overtimeId],
      );
    });
    final missingRevision = await backup.create(phrase);
    await editFixture('update', (db) async {
      await db.update(
        revisions,
        {'session_revision': session.revision, 'candidate_ms': 36000000},
        where: 'id=?',
        whereArgs: [overtimeId],
      );
    });
    final forgedDuration = await backup.create(phrase);
    await app.management.configure(
      'Synthetic workspace recipient',
      '0001',
      '0001',
    );
    await app.management.unlock('0001');
    final target = WorkspaceBackup(
      factory,
      app.management,
      selectionKey: scope,
    );
    final generation = app.database.generation;
    for (final (label, invalid) in [
      ('duplicated overtime approval', duplicateApproval),
      ('missing session revision', missingRevision),
      ('forged overtime duration', forgedDuration),
    ]) {
      stage = 'reject $label';
      await app.management.reauthenticate('0001', 'restore');
      try {
        await target.restore(invalid.bytes, phrase, confirm: (_) async => true);
        throw StateError('Invalid attendance was accepted');
      } on FormatException catch (error) {
        if (error.message != 'backupAttendanceHistoryInvalid' ||
            WorkspaceBackup.hasSelection(scope) ||
            generation != app.database.generation) {
          rethrow;
        }
      }
    }
    stage = 'promote valid attendance archive';
    await app.management.reauthenticate('0001', 'restore');
    await target.restore(archive.bytes, phrase, confirm: (_) async => true);
  } catch (error) {
    _result({'pass': false, 'stage': stage, 'error': error.toString()});
  } finally {
    await donor.database.close();
    await app.database.close();
  }
}

void _result(Map<String, Object> result) => web.document.documentElement!
    .setAttribute('data-m5171-result', jsonEncode(result));
