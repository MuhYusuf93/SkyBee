import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/reports/application/inline_worksheet.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';

import 'support/encrypted_fixture_factory.dart';
import 'support/m5172_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android fixture required');
  }
  test(
    'Historical schedule analytics and detail on ARM32',
    () async {
      const workers = 20, days = 10;
      final root = await databaseFactory.getDatabasesPath();
      final filename =
          '$root/m5_regression_517_3_2_${DateTime.now().millisecondsSinceEpoch}.db';
      final factory = EncryptedFixtureFactory();
      var now = DateTime.utc(2026, 11, 30);
      var leaseCount = 0, held = 0;
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: filename,
        onLeaseBreakdown: (sample) {
          leaseCount++;
          held += sample.held.inMicroseconds;
        },
      );
      final app = AppServices(
        db,
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      final timer = Stopwatch()..start();
      try {
        const ids = IdGenerator();
        await app.management.configure(
          'Synthetic historical attendance',
          '0001',
          '0001',
        );
        await app.management.unlock('0001');
        await app.settings.applyStoreProfile(
          await app.settings.previewStoreProfile(
            template: StoreProfileTemplate.custom,
          ),
        );
        await app.attendance.configure(
          await app.attendance.configuration(),
          flags: AttendanceFlags.all,
          mode: WorkMode.fixed,
          cardPin: true,
          cashierFlags: 0,
        );
        CalendarDate day(int index) =>
            CalendarDate('2026-12-${index.toString().padLeft(2, '0')}');
        final first = day(1), last = day(days);
        final shift = await app.attendance.saveShift(
          const WorkShift(
            label: 'Synthetic full shift',
            startMinute: 480,
            endMinute: 960,
          ),
        );
        final people = <Employee>[];
        now = DateTime.utc(2026, 12, 1);
        for (var i = 0; i < workers; i++) {
          people.add(
            await app.employees.create(
              ids.next(),
              EmployeeInput(name: 'Synthetic worker $i', startsOn: first.iso),
            ),
          );
        }
        await app.attendance.assign([
          for (final worker in people)
            (
              employee: worker.id,
              shiftId: shift,
              shiftRevision: 1,
              start: first,
              end: last,
              weekdays: 127,
              kind: WorkAssignmentKind.pattern,
            ),
        ], reason: 'Synthetic historical schedule');
        for (var i = 1; i <= days; i++) {
          now = DateTime.utc(2026, 12, i, 11);
          for (final worker in people) {
            await app.attendance.recordManualInterval(
              employee: worker.id,
              start: DateTime.utc(2026, 12, i, 1).millisecondsSinceEpoch,
              end: DateTime.utc(2026, 12, i, 9).millisecondsSinceEpoch,
              operationKey: ids.next().value,
              reason: 'Synthetic recorded work interval',
            );
          }
        }
        now = DateTime.utc(2026, 12, 15, 11);
        final elapsedSetup = timer.elapsedMicroseconds;
        leaseCount = 0;
        held = 0;
        final summary = <int>[],
            detail = <int>[],
            filter = <int>[],
            worksheet = <int>[];
        final query = (
          first: first,
          last: last,
          employee: null as String?,
          employeeName: null as String?,
          job: null as String?,
          source: null,
        );
        for (var i = 0; i < 7; i++) {
          timer.reset();
          final (result, _) = await app.payroll.employeeAnalyticsReport(
            query,
            app.finance,
            app.payroll.grant,
          );
          summary.add(timer.elapsedMicroseconds);
          expect(
            (result.scheduledDays, result.presentScheduled, result.workedDays),
            (workers * days, workers * days, workers * days),
          );
          timer.reset();
          final details = await app.payroll.employeeAnalyticsDetails(
            query,
            result,
            EmployeeAnalyticsReportKind.attendance,
            app.payroll.grant,
          );
          detail.add(timer.elapsedMicroseconds);
          expect(details, hasLength(workers * days));
          timer.reset();
          expect(
            inlineWorksheet('Attendance', [
              for (final row in details)
                [
                  row.date,
                  row.name,
                  for (final amount in row.amounts) amount.amount.toInt(),
                ],
            ]),
            isNotEmpty,
          );
          worksheet.add(timer.elapsedMicroseconds);
          timer.reset();
          final selected = await app.payroll.employeeAnalytics(
            first,
            last,
            employee: people.first.id,
          );
          filter.add(timer.elapsedMicroseconds);
          expect(selected.scheduledDays, days);
        }
        final stats = {
          'employees': workers,
          'days': days,
          'sessions': workers * days,
          'setupUs': elapsedSetup,
          'summaryUs': summary,
          'detailUs': detail,
          'employeeFilterUs': filter,
          'xlsxEncodingUs': worksheet,
          'leaseCount': leaseCount,
          'leaseUs': held,
          'rssBytes': ProcessInfo.currentRss,
          'cashier': await checkPayrollCashier(app),
        };
        debugPrint('M5173_REFINEMENT_BENCH ${jsonEncode(stats)}');
      } finally {
        await db.close();
        await factory.deleteDatabase(filename);
      }
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
