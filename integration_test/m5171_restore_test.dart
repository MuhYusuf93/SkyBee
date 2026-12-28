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
import '../test/support/m517_refinement_suite.dart'
    show appendEmployeeFixtureRevision;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('An isolated Android fixture is required.');
  }
  test(
    'A34 A39 A47 A48 encrypted archives upgrade, restore and reject corrupted attendance',
    () async {
      final token = DateTime.now().millisecondsSinceEpoch;
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$token');
      final root = await Directory(
        await databaseFactory.getDatabasesPath(),
      ).createTemp('m5171_backup_');
      final coordinators = <DatabaseCoordinator>[];
      final archives = <File>[];
      final clock = StoreClock(
        now: () => DateTime.utc(2026, 12, 20, 10),
        elapsedMilliseconds: () => 0,
      );
      const ids = IdGenerator();
      final recovery = BackupService.newRecoveryCode();
      Future<AppServices> open(String name, int schema) async {
        final path = '${root.path}/$name.db';
        final db = DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: schema,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            keyName: 'm5171-$token-$name',
            platform: platform,
          ),
        );
        coordinators.add(db);
        final app = AppServices(db, clock: clock, backupPlatform: platform);
        await app.management.configure(
          'Synthetic attendance $name',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        return app;
      }

      Future<void> restore(
        AppServices target,
        File file,
        String phrase,
        String label,
      ) async {
        final inspection = await target.backups.inspect(file, phrase);
        await target.management.reauthenticate('0001', 'restore');
        await target.backups.restore(inspection, confirmReplaceAndDrafts: true);
        await target.management.unlock('0001');
        await target.database.read((db) async {
          expect(await db.getVersion(), 87);
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await db.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
        });
        debugPrint('M5171_ARCHIVE $label');
      }

      try {
        final legacy = await open('legacy', 85);
        await employeeFeature(legacy, true);
        final worker = await legacy.employees.create(
          ids.next(),
          const EmployeeInput(
            name: 'Synthetic archived worker',
            startsOn: '2026-12-01',
            job: 'Dispatch',
          ),
        );
        await appendEmployeeFixtureRevision(legacy, worker, 'edited', {
          'starts_on': '2026-11-25',
          'effective_on': '2026-11-25',
          'job': 'Stock',
        });
        final prior = await legacy.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        archives.add(prior.file);
        final recipient = await open('recipient', 87);
        await restore(recipient, prior.file, recovery, 'V85 safe');
        expect((await recipient.attendance.configuration()).flags, 0);
        expect(
          (await recipient.employees.snapshot(worker.id, 2))?.job,
          'Stock',
        );
        expect(
          (await recipient.employees.effectiveAt(
            worker.id,
            CalendarDate('2026-11-26'),
          ))?.eligible,
          true,
        );
        await legacy.backups.selectMode(BackupMode.simple, acknowledged: true);
        final legacySimple = await legacy.backups.create();
        archives.add(legacySimple.file);
        await restore(recipient, legacySimple.file, '', 'V85 simple');
        expect((await recipient.attendance.configuration()).flags, 0);
        expect(
          (await recipient.employees.snapshot(worker.id, 2))?.job,
          'Stock',
        );
        final historical = await recipient.employees.effectiveAt(
          worker.id,
          CalendarDate('2026-11-26'),
        );
        // The legacy date correction extends eligibility. It does not apply
        // the later attribute edit to dates before the recorded revision.
        expect(historical?.eligible, true);
        expect(historical?.recordedSnapshot.job, 'Dispatch');
        await recipient.attendance.configure(
          await recipient.attendance.configuration(),
          flags: AttendanceFlags.all,
          mode: WorkMode.fixed,
          cardPin: true,
          cashierFlags: 0,
        );
        final event = await recipient.attendance.recordManual(
          employee: worker.id,
          action: AttendanceAction.arrive,
          operationKey: ids.next().value,
          actualAt: DateTime.utc(2026, 12, 18, 1).millisecondsSinceEpoch,
          reason: 'Synthetic actual arrival',
        );
        await recipient.attendance.recordManual(
          employee: worker.id,
          action: AttendanceAction.leave,
          operationKey: ids.next().value,
          actualAt: DateTime.utc(2026, 12, 18, 10).millisecondsSinceEpoch,
          reason: 'Synthetic actual departure',
        );
        final history = await recipient.attendance.attendanceHistory(
          event.sessionId,
        );
        final plannedDay = CalendarDate('2026-12-20');
        final template = await recipient.attendance.saveShift(
          const WorkShift(
            label: 'Synthetic scheduled overtime',
            startMinute: 480,
            endMinute: 900,
            overtime: true,
          ),
        );
        await recipient.attendance.assign([
          (
            employee: worker.id,
            shiftId: template,
            shiftRevision: 1,
            start: plannedDay,
            end: plannedDay,
            weekdays: workWeekdayBit(plannedDay),
            kind: WorkAssignmentKind.extra,
          ),
        ], reason: 'Synthetic scheduled overtime');
        final scheduled = await recipient.attendance.recordManualInterval(
          employee: worker.id,
          start: DateTime.utc(2026, 12, 20, 1).millisecondsSinceEpoch,
          end: DateTime.utc(2026, 12, 20, 10).millisecondsSinceEpoch,
          operationKey: ids.next().value,
          reason: 'Synthetic scheduled work',
        );
        final overtime = await recipient.attendance.requestOvertime(
          employee: worker.id,
          day: plannedDay,
          sessionId: scheduled.sessionId,
          operation: ids.next().value,
          reason: 'Synthetic link',
        );
        await recipient.attendance.decideOvertime(
          overtime,
          1,
          WorkDecision.approved,
          ids.next().value,
          'Synthetic approval',
          minutes: 90,
        );
        await recipient.attendance.correctEvent(
          sessionId: scheduled.sessionId,
          expectedRevision: 2,
          eventNo: 2,
          actualAt: DateTime.utc(2026, 12, 20, 9, 45).millisecondsSinceEpoch,
          operationKey: ids.next().value,
          reason: 'Synthetic recorded correction',
        );
        final currentSafe = await recipient.backups.create(
          mode: BackupMode.safe,
          code: recovery,
        );
        archives.add(currentSafe.file);
        final mirror = await open('mirror', 87);
        await restore(mirror, currentSafe.file, recovery, 'V87 safe');
        expect(
          await mirror.attendance.attendanceHistory(event.sessionId),
          history,
        );
        await recipient.backups.selectMode(
          BackupMode.simple,
          acknowledged: true,
        );
        final current = await recipient.backups.create();
        archives.add(current.file);
        await restore(mirror, current.file, '', 'V87 simple');
        expect(
          await mirror.attendance.attendanceHistory(event.sessionId),
          history,
        );
        final valid = (await mirror.attendance.report(
          CalendarDate('2026-12-18'),
          CalendarDate('2026-12-18'),
        )).rows.single;
        expect(valid.totals.net, 9 * 3600000);
        final revised = (await mirror.attendance.report(
          plannedDay,
          plannedDay,
        )).rows.single;
        expect(revised.approvedOvertime, 90);
        expect(revised.approvalNeedsReview, isTrue);
        expect(revised.totals.overtimeCandidate, 105 * 60000);
        await recipient.database.transaction((db) async {
          final trigger =
              (await db.rawQuery(
                    "SELECT sql FROM sqlite_master WHERE name='work_overtime_revisions_no_update'",
                  )).single['sql']
                  as String;
          await db.execute('DROP TRIGGER work_overtime_revisions_no_update');
          await db.update(
            'work_overtime_revisions',
            {'candidate_ms': 36000000},
            where: 'id=?',
            whereArgs: [overtime],
          );
          await db.execute(trigger);
          expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
          expect(
            (await db.rawQuery('PRAGMA quick_check')).single.values.single,
            'ok',
          );
        });
        final invalid = await recipient.backups.create();
        archives.add(invalid.file);
        final generation = mirror.database.generation;
        await expectLater(
          mirror.backups.inspect(invalid.file, ''),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'message',
              'backupAttendanceHistoryInvalid',
            ),
          ),
        );
        expect(mirror.database.generation, generation);
        expect(
          await mirror.attendance.attendanceHistory(event.sessionId),
          history,
        );
        debugPrint(
          'M5171_RESTORE_RESULT {"v85Safe":true,"v85Simple":true,"v87Safe":true,"v87Simple":true,"forgedOvertimeRejected":true,"staleApprovalRestored":true,"recipientUnchanged":true}',
        );
      } finally {
        for (final db in coordinators) {
          await db.close();
        }
        for (final archive in archives) {
          if (await archive.exists()) await archive.delete();
        }
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
