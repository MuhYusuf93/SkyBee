import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart' show financeMicros;
import 'support/m5151_manual_fixture.dart' show enableManual, manualInput;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'P02 P04 cutover separates a December obligation from January cash',
    () async {
      var now = DateTime.utc(2026, 12, 1, 11);
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(database.close);
      final app = AppServices(
        database,
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      final finance = app.finance;
      final payroll = app.payroll;
      final simple = StoreProfileValues.defaults(StoreProfileTemplate.simple);
      final custom = StoreProfileValues.defaults(StoreProfileTemplate.custom);
      await app.management.configure(
        'Synthetic cutoff',
        correctionPin,
        correctionPin,
      );
      await app.management.unlock(correctionPin);
      Future<void> profile(StoreProfileValues values) async =>
          app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(
              template: StoreProfileTemplate.custom,
              changes: values,
            ),
          );
      await profile(simple);
      expect(await payroll.enabled(), isFalse);
      expect(await payroll.employeeAnalyticsEnabled(), isFalse);
      await profile(custom.copyWith(payrollFinance: false, attendanceFlags: 0));
      expect(await payroll.enabled(), isTrue);
      expect(await payroll.financeStatus(), (
        financeOpen: false,
        cutover: null,
      ));
      expect(await payroll.employeeAnalyticsEnabled(), isTrue);
      final legacy = await app.employees.create(
        EntityId(correctionId()),
        const EmployeeInput(
          name: 'Synthetic legacy employee',
          startsOn: '2026-12-01',
        ),
      );
      await payroll.recordAdvance(
        correctionId(),
        legacy.id,
        CalendarDate('2026-12-01'),
        50000,
        kind: PayrollAdvanceKind.advance,
        method: PayrollMethod.cash,
        reason: 'Legacy advance',
      );
      expect(
        await database.read((db) => db.query('finance_payroll_posts')),
        isEmpty,
      );
      await profile(custom.copyWith(attendanceFlags: 0));
      final bank = await correctionAccount(app, 'Synthetic bank', 'bank');
      await correctionActivate(app, {bank: 4000000});
      await enableManual(app);
      final priorExpense = manualInput(
        ManualFinanceKind.expense,
        bank,
        amount: 25000,
      );
      await finance.postManual(priorExpense, generation: database.generation);
      await app.management.reauthenticate(correctionPin, 'payroll');
      final proof = app.management.claimFresh('payroll');
      final openingDay = CalendarDate('2026-12-01');
      await payroll.saveRate(
        legacy.id,
        legacy.period,
        openingDay,
        const PayrollRate(
          PayrollRateBasis.daily,
          75000,
          PayrollProration.review,
        ),
        'Synthetic legacy rate',
        expectedRevision: 0,
      );
      final legacyPeriod = await payroll.createPeriod(
        correctionId(),
        PayrollPeriod(
          first: openingDay,
          last: openingDay,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      final legacyDraft = await payroll.saveDraft(
        correctionId(),
        legacyPeriod,
        legacy.id,
        legacy.period,
        PayrollInput(
          unitsConfirmed: true,
          days: [
            (
              day: openingDay,
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Worked',
            ),
          ],
        ),
        operation: correctionId(),
        expectedRevision: 0,
      );
      final legacySlip = await payroll.finalize(
        legacyDraft.id,
        legacyDraft.revision,
        correctionId(),
        proof,
      );
      await payroll.pay(
        legacySlip.id,
        legacySlip.revision,
        correctionId(),
        openingDay,
        25000,
        method: PayrollMethod.transfer,
      );
      final stale = await payroll.previewPayrollCutover();
      await payroll.recordAdvance(
        correctionId(),
        legacy.id,
        CalendarDate('2026-12-01'),
        10000,
        kind: PayrollAdvanceKind.advance,
        method: PayrollMethod.cash,
        reason: 'Later legacy advance',
      );
      final cutover = correctionId();
      await expectLater(
        payroll.confirmPayrollCutover(
          stale,
          cutover,
          'Reviewed balances',
          proof,
        ),
        throwsA(isA<AppError>()),
      );
      final preview = await payroll.previewPayrollCutover();
      expect(
        preview.positions.map((p) => p.amount),
        unorderedEquals([10000, 50000, 50000]),
      );
      expect(preview.priorExpenses, contains(priorExpense.operation));
      await payroll.confirmPayrollCutover(
        preview,
        cutover,
        'Reviewed balances',
        proof,
      );
      await payroll.confirmPayrollCutover(
        preview,
        cutover,
        'Reviewed balances',
        proof,
      );
      expect(
        await database.read((db) => db.query('finance_payroll_posts')),
        hasLength(3),
      );
      final priorCash = (await finance.summary()).balance[bank];
      final link = correctionId();
      await payroll.reconcileHistoricalPayroll(
        legacySlip.id,
        legacySlip.revision,
        priorExpense.operation,
        link,
        'Synthetic bank statement confirms this expense',
        proof,
      );
      expect(
        (await payroll.payrollHistoricalExpenseLinks(
          legacySlip.id,
        )).single['id'],
        link,
      );
      expect((await finance.summary()).balance[bank], priorCash);
      expect(
        await database.read((db) => db.query('finance_payroll_posts')),
        hasLength(3),
      );
      await profile(custom.copyWith(payrollFinance: false, attendanceFlags: 0));
      expect((await payroll.financeStatus()).cutover, isNotNull);

      now = DateTime.utc(2026, 12, 31, 11);
      final day = CalendarDate('2026-12-31');
      final worker = await app.employees.create(
        EntityId(correctionId()),
        const EmployeeInput(
          name: 'Synthetic December worker',
          startsOn: '2026-12-01',
        ),
      );
      await payroll.saveRate(
        worker.id,
        worker.period,
        day,
        const PayrollRate(
          PayrollRateBasis.daily,
          3000000,
          PayrollProration.review,
        ),
        'Synthetic daily rate',
        expectedRevision: 0,
      );
      final period = await payroll.createPeriod(
        correctionId(),
        PayrollPeriod(
          first: day,
          last: day,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      final draft = await payroll.saveDraft(
        correctionId(),
        period,
        worker.id,
        worker.period,
        PayrollInput(
          unitsConfirmed: true,
          days: [
            (
              day: day,
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Worked',
            ),
          ],
        ),
        operation: correctionId(),
        expectedRevision: 0,
      );
      await app.management.reauthenticate(correctionPin, 'payroll');
      final settlementProof = app.management.claimFresh('payroll');
      final slip = await payroll.finalize(
        draft.id,
        draft.revision,
        correctionId(),
        settlementProof,
      );
      final december = (first: day, last: day);
      Future<BigInt?> metric(
        BusinessReport report,
        BusinessPeriod selection,
        BusinessMetric key,
      ) async => (await finance.businessReport(
        report,
        selection,
      )).rows.singleWhere((r) => r.metric == key).micros;
      expect(
        await metric(BusinessReport.profit, december, BusinessMetric.expense),
        financeMicros(3000000),
      );
      expect(
        await metric(
          BusinessReport.obligations,
          december,
          BusinessMetric.payrollPayable,
        ),
        financeMicros(3050000),
      );
      expect(
        await metric(BusinessReport.cash, december, BusinessMetric.operating),
        BigInt.zero,
      );
      now = DateTime.utc(2027, 1, 5, 11);
      final nextDay = CalendarDate('2027-01-05');
      final january = (first: nextDay, last: nextDay);
      final funds = (account: bank, revision: 1, session: null, pieces: null);
      for (final amount in [1000000, 2000000]) {
        await payroll.pay(
          slip.id,
          slip.revision,
          correctionId(),
          nextDay,
          amount,
          method: PayrollMethod.transfer,
          funds: funds,
          proof: settlementProof,
        );
        expect(
          (await payroll.detail(slip.id)).outstanding,
          amount == 1000000 ? 2000000 : 0,
        );
      }
      expect(
        await metric(BusinessReport.profit, january, BusinessMetric.expense),
        BigInt.zero,
      );
      expect(
        await metric(BusinessReport.cash, january, BusinessMetric.operating),
        financeMicros(-3000000),
      );
      expect(
        await metric(
          BusinessReport.obligations,
          january,
          BusinessMetric.payrollPayable,
        ),
        financeMicros(50000),
      );
      final earlier = CalendarDate('2026-11-30');
      final historic = await app.employees.create(
        EntityId(correctionId()),
        const EmployeeInput(
          name: 'Synthetic historical worker',
          startsOn: '2026-11-01',
        ),
      );
      await payroll.saveRate(
        historic.id,
        historic.period,
        earlier,
        const PayrollRate(
          PayrollRateBasis.daily,
          75000,
          PayrollProration.review,
        ),
        'Synthetic historical rate',
        expectedRevision: 0,
      );
      final oldPeriod = await payroll.createPeriod(
        correctionId(),
        PayrollPeriod(
          first: earlier,
          last: earlier,
          frequency: PayrollFrequency.daily,
          source: PayrollSource.manual,
        ),
      );
      final oldDraft = await payroll.saveDraft(
        correctionId(),
        oldPeriod,
        historic.id,
        historic.period,
        PayrollInput(
          unitsConfirmed: true,
          days: [
            (
              day: earlier,
              units: const PayrollUnits(dayThousandths: 1000),
              reason: 'Worked',
            ),
          ],
        ),
        operation: correctionId(),
        expectedRevision: 0,
      );
      final recognition = correctionId();
      await expectLater(
        payroll.finalize(
          oldDraft.id,
          oldDraft.revision,
          recognition,
          settlementProof,
        ),
        throwsA(
          isA<AppError>().having(
            (e) => e.message,
            'message',
            'payrollFinanceDateReview',
          ),
        ),
      );
      await payroll.finalize(
        oldDraft.id,
        oldDraft.revision,
        recognition,
        settlementProof,
        recognizeToday: true,
      );
      expect(
        await metric(BusinessReport.profit, january, BusinessMetric.expense),
        financeMicros(75000),
      );
      await database.read(FinanceValidation.validate);
    },
  );
}
