import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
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
  AppServices open(String file) => AppServices(
    DatabaseCoordinator(factory: factory, databasePath: file),
    clock: StoreClock(
      now: () => DateTime.utc(2026, 12, 28, 10),
      elapsedMilliseconds: () => 0,
    ),
  );
  final app = open(WorkspaceBackup.activeDatabase(scope));
  final donor = open('m5171-synthetic-donor.db');
  const ids = IdGenerator();
  final date = CalendarDate('2026-12-28');
  var stage = 'read restored workspace';
  try {
    if (WorkspaceBackup.hasSelection(scope)) {
      await app.management.unlock('0001');
      final selection = await app.attendance.reportWithAdministration(
        date,
        date,
        limit: 100,
      );
      final report = selection.sessions.single;
      final leave = selection.administrative.single;
      final history = await app.attendance.attendanceHistory(report.id);
      if (report.totals.net != 8 * 3600000 ||
          leave.decision != WorkDecision.approved ||
          leave.portion != LeavePortion.morning ||
          history.length != 2 ||
          await app.database.read((db) => db.getVersion()) != 86) {
        throw StateError('Attendance was not preserved');
      }
      final excel = await attendanceExport(
        selection.sessions,
        date,
        date,
        language: 'id',
        pdf: false,
        administrative: selection.administrative,
      );
      if (ascii.decode(excel.take(2).toList()) != 'PK') {
        throw StateError('Attendance workbook could not be exported');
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
          'schema': 86,
          'restored': true,
          'events': history.length,
          'administrativeDecisions': selection.administrative.length,
          'workbookExported': true,
          'correctedBusinessHistoryValidated': true,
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
    stage = 'record actual events';
    final employee = await donor.employees.create(
      ids.next(),
      const EmployeeInput(name: 'Synthetic browser employee'),
    );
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
    final backup = WorkspaceBackup(
      factory,
      donor.management,
      selectionKey: scope,
    );
    final archive = await backup.create(phrase);
    stage = 'reject invalid authenticated history';
    await donor.database.transaction(
      (db) => db.execute(
        'UPDATE attendance_sessions SET last_at=last_at+1000,revision=revision+1',
      ),
    );
    final invalid = await backup.create(phrase);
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
