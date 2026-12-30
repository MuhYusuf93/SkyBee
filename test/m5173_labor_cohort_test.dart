import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'RF06 payroll work evidence represents exactly the posted labor cohort',
    () async {
      var now = DateTime.utc(2026, 11, 30);
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        ),
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      addTearDown(app.database.close);
      await app.management.configure(
        'Synthetic cohorts',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.custom,
        ),
      );
      await app.attendance.configure(
        await app.attendance.configuration(),
        flags: AttendanceFlags.attendance,
        mode: WorkMode.free,
        cardPin: true,
        cashierFlags: 0,
      );
      final bank = await correctionAccount(
        app,
        'Synthetic cohort bank',
        'bank',
      );
      await correctionActivate(app, {bank: 0});
      await app.management.reauthenticate(correctionPin, 'payroll');
      final proof = app.management.claimFresh('payroll');
      await app.payroll.confirmPayrollCutover(
        await app.payroll.previewPayrollCutover(),
        correctionId(),
        'Synthetic cutover',
        proof,
      );
      now = DateTime.utc(2026, 12, 1);
      final a = await app.employees.create(
        EntityId(correctionId()),
        const EmployeeInput(
          name: 'Synthetic paid cohort',
          startsOn: '2026-12-01',
          job: 'Warehouse',
        ),
      );
      final b = await app.employees.create(
        EntityId(correctionId()),
        const EmployeeInput(
          name: 'Synthetic other worker',
          startsOn: '2026-12-01',
          job: 'Cashier',
        ),
      );
      CalendarDate day(int n) =>
          CalendarDate('2026-12-${n.toString().padLeft(2, '0')}');
      await app.payroll.saveRate(
        a.id,
        a.period,
        day(1),
        const PayrollRate(
          PayrollRateBasis.hourly,
          10000,
          PayrollProration.review,
        ),
        'Synthetic rate',
        expectedRevision: 0,
      );
      now = DateTime.utc(2026, 12, 12, 9);
      for (final (worker, count, hours) in [(a, 10, 12), (b, 8, 10)]) {
        for (var n = 1; n <= count; n++) {
          await app.attendance.recordManualInterval(
            employee: worker.id,
            start: DateTime.utc(2026, 12, n, 1).millisecondsSinceEpoch,
            end: DateTime.utc(2026, 12, n, 1 + hours).millisecondsSinceEpoch,
            operationKey: correctionId(),
            reason: 'Synthetic work interval',
          );
        }
      }
      for (final (start, end) in [(1, 5), (6, 10)]) {
        final period = await app.payroll.createPeriod(
          correctionId(),
          PayrollPeriod(
            first: day(start),
            last: day(end),
            frequency: PayrollFrequency.custom,
            source: PayrollSource.attendance,
          ),
        );
        final draft = await app.payroll.saveDraft(
          correctionId(),
          period,
          a.id,
          a.period,
          const PayrollInput(),
          operation: correctionId(),
          expectedRevision: 0,
        );
        await app.payroll.finalize(
          draft.id,
          draft.revision,
          correctionId(),
          proof,
        );
      }
      final query = (
        first: day(1),
        last: day(12),
        employee: null as String?,
        employeeName: null as String?,
        job: null as String?,
        source: null as PayrollSource?,
      );
      final result = await app.payroll.employeeAnalyticsReport(
        query,
        app.finance,
        app.payroll.grant,
      );
      final (data, ratios) = result;
      expect(data.finalized, 2);
      expect(data.employees, 1);
      expect(data.laborEmployees, 1);
      expect(data.averageGross, BigInt.from(1200000));
      expect(data.averageLabor, BigInt.from(1200000));
      expect(data.workMilliseconds, 200 * 3600000);
      expect(data.laborCohortMilliseconds, 120 * 3600000);
      expect(data.laborPerHour, BigInt.from(10000));
      expect(data.scheduledDays, isNull);
      expect(ratios, (sales: null, gross: null));
      final details = await app.payroll.employeeAnalyticsDetails(
        query,
        data,
        EmployeeAnalyticsReportKind.payroll,
        app.payroll.grant,
      );
      expect(
        details
            .where((row) => row.type == 'employeeAnalyticsLaborByJob')
            .single
            .amounts
            .single
            .amount,
        BigInt.from(1200000),
      );
      expect(
        details.where((row) => row.name == 'Synthetic other worker'),
        isEmpty,
      );
      final laterRecognition = await app.payroll.employeeAnalytics(
        day(3),
        day(12),
      );
      expect(laterRecognition.recordedLabor, BigInt.from(1200000));
      expect(laterRecognition.laborPerHour, isNull);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
