import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m515_correction_fixture.dart' show correctionPin;
import 'support/m515_finance_fixture.dart'
    show financeCart, financeMicros, financeMoney;
import 'support/m5151_manual_fixture.dart'
    show enableManual, manualInput, manualProof;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('P13 payroll reduces recorded Investor profit exactly once', () async {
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
    const ids = IdGenerator();
    String id() => ids.next().value;
    final december = CalendarDate('2026-12-31');
    final january = CalendarDate('2027-01-05');
    final window = (first: december, last: december);

    await app.management.configure(
      'Synthetic profit allocation',
      correctionPin,
      correctionPin,
    );
    await app.management.unlock(correctionPin);
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.custom,
      ),
    );
    await finance.saveAccount(
      generation: database.generation,
      name: 'Synthetic bank',
      kind: 'bank',
    );
    final opening = await finance.previewOpening();
    final account = opening.accounts.singleWhere(
      (row) => row['kind'] == 'bank',
    );
    final bank = account['id'] as String;
    await finance.activate(opening, {
      for (final row in opening.accounts)
        row['id'] as String: row['id'] == bank ? 25000000 : 0,
    }, proof: await manualProof(app));
    await enableManual(app);
    await finance.saveInvestorPolicy(
      await finance.investorWrite(),
      true,
      await manualProof(app),
    );
    Future<String> person(String name, InvestorRole role) async {
      final command = await finance.investorWrite();
      await finance.saveInvestorProfile(
        command,
        await manualProof(app),
        name: name,
        roles: {role},
        joined: CalendarDate('2026-12-01'),
      );
      return command.id;
    }

    final owner = await person('Synthetic Owner', InvestorRole.owner);
    final investor = await person(
      'Synthetic Investor',
      InvestorRole.capitalPartner,
    );
    final agreement = await finance.investorWrite();
    await finance.confirmInvestorAgreement(
      agreement,
      await manualProof(app),
      kind: InvestorAgreementKind.profit,
      day: CalendarDate('2026-12-01'),
      points: {owner: 7000, investor: 3000},
      evidence: 'Synthetic agreement',
    );
    await app.management.reauthenticate(correctionPin, 'payroll');
    final cutoverProof = app.management.claimFresh('payroll');
    await payroll.confirmPayrollCutover(
      await payroll.previewPayrollCutover(),
      id(),
      'Synthetic opening',
      cutoverProof,
    );
    app.management.releaseClaim(cutoverProof);

    now = DateTime.utc(2026, 12, 31, 11);
    final product = await app.inventory.create(
      ProductInput(
        name: 'Synthetic sale',
        sellingPrice: financeMoney(100000000),
      ),
      initialQuantity: 1,
      unitCost: CostAmount.fromMoney(financeMoney(60000000)),
    );
    final cart = await financeCart(app, product);
    await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        mode: PaymentMode.paid,
        cash: true,
        tender: financeMoney(100000000),
        tenderRaw: '100000000',
        customer: const CustomerChoice(),
      ),
    );
    await finance.postManual(
      manualInput(ManualFinanceKind.expense, bank, amount: 5000000),
      generation: database.generation,
    );
    final employee = await app.employees.create(
      ids.next(),
      const EmployeeInput(
        name: 'Synthetic payee',
        startsOn: '2026-12-01',
        job: 'Synthetic sales role',
      ),
    );
    await payroll.saveRate(
      employee.id,
      employee.period,
      december,
      const PayrollRate(
        PayrollRateBasis.daily,
        15000000,
        PayrollProration.review,
      ),
      'Synthetic rate',
      expectedRevision: 0,
    );
    final period = await payroll.createPeriod(
      id(),
      PayrollPeriod(
        first: december,
        last: december,
        frequency: PayrollFrequency.daily,
        source: PayrollSource.manual,
      ),
    );
    final draft = await payroll.saveDraft(
      id(),
      period,
      employee.id,
      employee.period,
      PayrollInput(
        unitsConfirmed: true,
        days: [
          (
            day: december,
            units: const PayrollUnits(dayThousandths: 1000),
            reason: 'Worked',
          ),
        ],
      ),
      operation: id(),
      expectedRevision: 0,
    );
    await app.management.reauthenticate(correctionPin, 'payroll');
    final finalizeProof = app.management.claimFresh('payroll');
    final slip = await payroll.finalize(
      draft.id,
      draft.revision,
      id(),
      finalizeProof,
    );
    app.management.releaseClaim(finalizeProof);
    Future<void> expectProfit() async {
      final rows = (await finance.businessReport(
        BusinessReport.profit,
        window,
      )).rows;
      BigInt? value(BusinessMetric metric) =>
          rows.singleWhere((row) => row.metric == metric).micros;
      expect(value(BusinessMetric.sales), financeMicros(100000000));
      expect(value(BusinessMetric.cost), financeMicros(60000000));
      expect(value(BusinessMetric.expense), financeMicros(20000000));
      expect(value(BusinessMetric.result), financeMicros(20000000));
      expect(await finance.payrollCostRatios(window), (sales: 150, gross: 375));
      final classified = await finance.businessReport(
        BusinessReport.income,
        window,
        filter: (
          account: null,
          category: 'payroll:labor',
          kind: 'expense',
          status: null,
        ),
      );
      expect(classified.groups.single.micros, financeMicros(15000000));
      expect(classified.groups.single.seed, 'payrollLabor');
      final detail = await finance.businessDetails(
        classified,
        BusinessMetric.expense,
        group: classified.groups.single,
      );
      expect(detail.rows.single.kind, 'payrollAccrual');
    }

    await expectProfit();
    now = DateTime.utc(2027, 1, 5, 11);
    await app.employees.edit(
      employee.id,
      employee.revision,
      EmployeeInput(
        name: employee.name,
        code: employee.code,
        startsOn: employee.startsOn,
        effectiveOn: january.iso,
        job: 'Synthetic inventory role',
        reason: 'Synthetic role transfer',
      ),
    );
    final historical = await payroll.employeeAnalytics(
      december,
      december,
      job: 'Synthetic sales role',
    );
    final changed = await payroll.employeeAnalytics(
      december,
      december,
      job: 'Synthetic inventory role',
    );
    expect(historical.recordedLabor, BigInt.from(15000000));
    expect(historical.activeEmployees, 1);
    expect(changed.recordedLabor, BigInt.zero);
    final newYear = CalendarDate('2027-01-01');
    final comparison = await payroll.employeeAnalytics(newYear, newYear);
    expect(comparison.previousLabor, BigInt.from(15000000));
    expect(comparison.recordedLabor, BigInt.zero);
    expect(await finance.payrollCostRatios((first: newYear, last: newYear)), (
      sales: null,
      gross: null,
    ));
    final choice = await finance.previewInvestorDecision(
      InvestorDecision(
        period: window,
        day: january,
        basis: InvestorBasis.recorded,
        method: InvestorAllocationMethod.profit,
        approved: financeMoney(20000000),
        retained: financeMoney(0),
        agreement: agreement.id,
        source: 'December result',
        evidence: 'Synthetic determination',
      ),
    );
    expect(choice.suggestedMinor, 20000000);
    expect(choice.allocations[investor], 6000000);
    await finance.determineInvestorDistribution(choice, await manualProof(app));
    final saved = await database.read(
      (db) => db.query('finance_investor_decisions'),
    );
    await app.management.reauthenticate(correctionPin, 'payroll');
    final paymentProof = app.management.claimFresh('payroll');
    await payroll.pay(
      slip.id,
      slip.revision,
      id(),
      january,
      15000000,
      method: PayrollMethod.transfer,
      funds: (
        account: bank,
        revision: account['revision'] as int,
        session: null,
        pieces: null,
      ),
      proof: paymentProof,
    );
    app.management.releaseClaim(paymentProof);
    await expectProfit();
    expect(
      await database.read((db) => db.query('finance_investor_decisions')),
      saved,
    );
    await database.read(FinanceValidation.validate);
  });
}
