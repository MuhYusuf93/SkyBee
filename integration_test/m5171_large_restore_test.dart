import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m517_employee_suite.dart' show employeeFeature;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('An isolated Android fixture is required.');
  }
  test(
    'R24 stage and promote a large encrypted attendance archive',
    () async {
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m5171-scale-');
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().millisecondsSinceEpoch}',
      );
      final timer = Stopwatch()..start();
      final stages = <String, int>{};
      var now = DateTime.utc(2024, 1, 1);
      AppServices make(String name) {
        final path = '${root.path}/$name.db';
        return AppServices(
          DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              path,
              keyName: 'm5171-scale-${root.path.hashCode}-$name',
              platform: platform,
            ),
          ),
          clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
          backupPlatform: platform,
        );
      }

      final donor = make('donor'), recipient = make('recipient');
      var peakRss = ProcessInfo.currentRss;
      void measure(String name) {
        stages[name] = timer.elapsedMilliseconds;
        final usage = ProcessInfo.currentRss;
        if (usage > peakRss) peakRss = usage;
        debugPrint('M5171_SCALE_STAGE $name ${stages[name]}');
        debugPrint('M5171_SCALE_RSS $name $usage');
      }

      const ids = IdGenerator();
      try {
        measure('fixtureSetupStart');
        await donor.management.configure(
          'Synthetic scale archive',
          '0001',
          '0001',
        );
        await donor.management.unlock('0001');
        await employeeFeature(donor, true);
        await donor.attendance.configure(
          await donor.attendance.configuration(),
          flags: AttendanceFlags.all,
          mode: WorkMode.fixed,
          cardPin: true,
          cashierFlags: 0,
        );
        final people = <Employee>[];
        for (var index = 0; index < 100; index++) {
          people.add(
            await donor.employees.create(
              ids.next(),
              EmployeeInput(name: 'Synthetic worker $index'),
            ),
          );
        }
        final shift = await donor.attendance.saveShift(
          const WorkShift(
            label: 'Synthetic early',
            startMinute: 480,
            endMinute: 960,
          ),
        );
        final monday = CalendarDate('2024-01-01');
        await donor.attendance.assign([
          for (final employee in people.take(25))
            (
              employee: employee.id,
              shiftId: shift,
              shiftRevision: 1,
              start: monday,
              end: null,
              weekdays: 31,
              kind: WorkAssignmentKind.pattern,
            ),
        ], reason: 'Synthetic five-day schedule');
        measure('fixtureSessionsStart');
        await donor.database.transaction((db) async {
          await db.execute('''
          WITH RECURSIVE dates(day) AS (SELECT '2024-01-01' UNION ALL
            SELECT date(day,'+1 day') FROM dates WHERE day<'2026-12-31'),
          facts AS (SELECT e.*,day,CAST(strftime('%s',day)*1000 AS INTEGER) AS midnight
            FROM dates CROSS JOIN employees e WHERE strftime('%w',day) NOT IN ('0','6'))
          INSERT INTO attendance_sessions(id,employee_id,work_day,zone,period,recorded_revision,period_revision,
            recorded_status,mode,break_mode,break_minutes,late_grace,early_grace,overtime,first_at,last_at,state,revision)
          SELECT id||day,id,day,'Asia/Jakarta',period,revision,revision,'active','free','none',0,0,0,0,
            midnight+3600000,midnight+32400000,'closed',2 FROM facts
        ''');
          await db.execute('''
          INSERT INTO attendance_event_revisions(session_id,event_no,version,session_revision,operation_key,action,
            actual_at,recorded_at,offset_minutes,method,actor,reason,clock_alert)
          SELECT s.id,v.n,1,v.n,s.id||v.n,CASE WHEN v.n=1 THEN 'arrive' ELSE 'leave' END,
            CASE WHEN v.n=1 THEN s.first_at ELSE s.last_at END,s.last_at,420,'manual','owner','Synthetic batch event',0
          FROM attendance_sessions s CROSS JOIN (SELECT 1 AS n UNION ALL SELECT 2) v
        ''');
        });
        now = DateTime.utc(2026, 12, 31, 12);
        measure('fixtureAdministrationStart');
        final leaveType = await donor.attendance.saveLeaveType(
          label: 'Synthetic leave',
          category: LeaveCategory.leave,
          paid: true,
          limited: false,
        );
        for (final (index, employee) in people.indexed) {
          for (var day = 1; day <= 3; day++) {
            final date = CalendarDate('2026-12-0$day');
            final leave = await donor.attendance.requestLeave(
              employee: employee.id,
              type: leaveType,
              start: date,
              end: date,
              portion: index.isEven ? LeavePortion.morning : LeavePortion.full,
              operation: ids.next().value,
              reason: 'Synthetic leave',
            );
            await donor.attendance.decideLeave(
              leave,
              1,
              WorkDecision.approved,
              ids.next().value,
              'Synthetic approval',
            );
          }
        }
        Future<List<Object?>> counts(AppServices app) => app.database.read(
          (db) async => (await db.rawQuery('''
        SELECT (SELECT count(*) FROM employees) AS people,
          (SELECT count(*) FROM attendance_sessions) AS sessions,
          (SELECT count(*) FROM attendance_event_revisions) AS events,
          (SELECT count(*) FROM work_leave_revisions WHERE state='approved') AS approvals
      ''')).single.values.toList(),
        );
        final expected = await counts(donor);
        expect(expected, [100, 78400, 156800, 300]);
        measure('monthlyReportStart');
        final from = CalendarDate('2026-12-01'),
            to = CalendarDate('2026-12-31');
        Future<List<Object?>> report(AppServices app) async {
          final result = await app.attendance.reportWithAdministration(
            from,
            to,
            limit: 10000,
            includeDays: true,
          );
          return [
            result.sessions.length,
            result.administrative.length,
            result.days.length,
            attendanceAggregate(result.sessions),
          ];
        }

        final expectedReport = await report(donor);
        final databaseBytes = await File(donor.database.databasePath).length();
        measure('backupStart');
        debugPrint('M5171_SCALE_SOURCE_BYTES $databaseBytes');
        final recovery = BackupService.newRecoveryCode();
        final backup = BackupService(
          donor.database,
          donor.management,
          platform: platform,
          testStage: (stage) async => measure('backup:$stage'),
        );
        final archive = await backup.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        final size = await archive.file.length();
        measure('backupComplete');
        debugPrint('M5171_SCALE_ARCHIVE_BYTES $size');
        await recipient.management.configure(
          'Synthetic scale recipient',
          '0001',
          '0001',
        );
        await recipient.management.unlock('0001');
        final receiver = BackupService(
          recipient.database,
          recipient.management,
          platform: platform,
          testStage: (stage) async => measure('restore:$stage'),
        );
        final before = recipient.database.generation;
        measure('inspectStart');
        final inspection = await receiver.inspect(archive.file, recovery);
        measure('inspect');
        expect(recipient.database.generation, before);
        await recipient.management.reauthenticate('0001', 'restore');
        await receiver.restore(inspection, confirmReplaceAndDrafts: true);
        measure('restore');
        expect(recipient.database.generation, greaterThan(before));
        await recipient.management.unlock('0001');
        expect(await counts(recipient), expected);
        expect(await report(recipient), expectedReport);
        measure('verified');
        debugPrint(
          'M5171_SCALE_RESULT ${jsonEncode({'pass': true, 'counts': expected, 'archiveBytes': size, 'databaseBytes': databaseBytes, 'checkpointsRssBytesMax': peakRss, 'backupMs': stages['backupComplete']! - stages['backupStart']!, 'inspectMs': stages['inspect']! - stages['inspectStart']!, 'verifiedElapsedMs': stages['verified']})}',
        );
      } finally {
        await donor.database.close();
        await recipient.database.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 50)),
  );
}
