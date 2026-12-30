import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/employees/domain/employee.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/payroll/application/payroll_service.dart';
import 'package:kasir_app/features/payroll/domain/payroll.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';

import 'm5172_fixture.dart';

typedef PayrollJournalFixture = ({
  String slip,
  String correction,
  String advance,
});

Future<PayrollJournalFixture> seedPayrollJournal(
  AppServices app, {
  bool nativeBoundaryFacts = false,
  bool exerciseReconciliation = false,
}) async {
  String id() => const IdGenerator().next().value;
  final payroll = app.payroll;
  await app.settings.applyStoreProfile(
    await app.settings.previewStoreProfile(
      template: StoreProfileTemplate.custom,
    ),
  );
  await app.finance.saveAccount(
    generation: app.database.generation,
    name: 'Synthetic separate payroll reserve',
    kind: 'reserve',
  );
  if (nativeBoundaryFacts) {
    await app.finance.saveAccount(
      generation: app.database.generation,
      name: 'Synthetic payroll drawer',
      kind: 'drawer',
    );
  }
  final opening = await app.finance.previewOpening();
  final account = opening.accounts.singleWhere(
    (row) => row['name'] == 'Synthetic separate payroll reserve',
  );
  await app.management.reauthenticate('0001', financePurpose);
  await app.finance.activate(opening, {
    for (final row in opening.accounts)
      row['id'] as String: row['id'] == account['id']
          ? 10000000
          : row['name'] == 'Synthetic payroll drawer'
          ? 200000
          : 0,
  }, proof: app.management.claimFresh(financePurpose));
  final historical = exerciseReconciliation
      ? (await seedExactPaidPayroll(app)).slip
      : null;
  final historicalExpense = historical == null ? null : id();
  if (historicalExpense != null) {
    await app.management.reauthenticate('0001', financePurpose);
    await app.finance.saveManualPolicy(
      generation: app.database.generation,
      expected: await app.finance.manualPolicy(),
      flags: 63,
      cashierFlags: 0,
      proof: app.management.claimFresh(financePurpose),
    );
    await app.finance.postManual(
      ManualFinanceInput(
        operation: historicalExpense,
        kind: ManualFinanceKind.expense,
        account: account['id'] as String,
        category: 'seed:interestExpense',
        money: Money(25000, 'IDR', 0),
        zone: 'Asia/Jakarta',
        note: 'Synthetic already-paid expense',
      ),
      generation: app.database.generation,
    );
  }
  await app.management.reauthenticate('0001', 'payroll');
  final proof = app.management.claimFresh('payroll');
  try {
    await payroll.confirmPayrollCutover(
      await payroll.previewPayrollCutover(),
      id(),
      'Synthetic opening review',
      proof,
    );
    if (historical != null && historicalExpense != null) {
      final first = id();
      await payroll.reconcileHistoricalPayroll(
        historical.id,
        historical.revision,
        historicalExpense,
        first,
        'Synthetic first attribution',
        proof,
      );
      await payroll.releaseHistoricalPayrollExpenseLink(
        first,
        id(),
        'Synthetic correction',
        proof,
      );
      await payroll.reconcileHistoricalPayroll(
        historical.id,
        historical.revision,
        historicalExpense,
        id(),
        'Synthetic reviewed attribution',
        proof,
      );
    }
    final day = CalendarDate('2026-12-30');
    final worker = await app.employees.create(
      EntityId(id()),
      const EmployeeInput(
        name: 'Synthetic finance payee',
        startsOn: '2026-12-01',
      ),
    );
    final funds = (
      account: account['id'] as String,
      revision: account['revision'] as int,
      session: null,
      pieces: null,
    );
    final advance = await payroll.recordAdvance(
      id(),
      worker.id,
      day,
      1000000,
      kind: PayrollAdvanceKind.advance,
      method: PayrollMethod.cash,
      reason: 'Synthetic advance',
      funds: funds,
      proof: proof,
    );
    await payroll.saveRate(
      worker.id,
      worker.period,
      day,
      const PayrollRate(
        PayrollRateBasis.daily,
        3650000,
        PayrollProration.review,
      ),
      'Synthetic rate',
      expectedRevision: 0,
    );
    final deduction = await payroll.saveComponent(
      const PayrollComponent(
        'Synthetic separate liability',
        PayrollLineKind.deduction,
        PayrollBasis.fixed,
        100000,
        recurring: false,
      ),
      'Synthetic component',
      effectiveDay: day,
    );
    await payroll.classifyPayrollComponent(
      deduction,
      1,
      0,
      PayrollClassification.otherPayable,
      'Synthetic payable mapping',
      proof,
    );
    final period = await payroll.createPeriod(
      id(),
      PayrollPeriod(
        first: day,
        last: day,
        frequency: PayrollFrequency.daily,
        source: PayrollSource.manual,
      ),
    );
    final draft = await payroll.saveDraft(
      id(),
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
        components: [
          (id: deduction, amount: null, reason: 'Separate withholding'),
        ],
        advances: [(id: advance, amount: 250000)],
      ),
      operation: id(),
      expectedRevision: 0,
    );
    final slip = await payroll.finalize(draft.id, draft.revision, id(), proof);
    final batch = id();
    await payroll.preparePayrollPayments(
      period,
      batch,
      [(slip: slip.id, revision: slip.revision, amount: 3300000)],
      day,
      funds,
      PayrollMethod.cash,
      'Synthetic paid in full',
      proof,
    );
    final paid = await payroll.recordPayrollPayments(batch, proof);
    requirePayrollFixture(paid.single.error == null, 'batch write');
    requirePayrollFixture(
      (await payroll.recordPayrollPayments(batch, proof)).single.error == null,
      'batch retry',
    );
    final correction = id();
    await payroll.correctAllocation(
      slip.id,
      slip.revision,
      correction,
      advanceId: advance,
      amount: 100000,
      reason: 'Synthetic correction',
      proof: proof,
    );
    final data = (slip: slip.id, correction: correction, advance: advance);
    await assertPayrollJournal(app, data);
    if (nativeBoundaryFacts) {
      await _seedBoundaryFacts(app, opening.accounts, worker.id, day, proof);
    }
    return data;
  } finally {
    app.management.releaseClaim(proof);
  }
}

Future<void> assertHistoricalExpenseChain(AppServices app) =>
    app.database.read((db) async {
      final rows = await db.rawQuery(
        '''SELECT p.id AS prior,r.previous_review_id,p.manual_id,
    r.manual_id AS current_manual FROM finance_payroll_legacy_reviews r
    JOIN finance_payroll_legacy_reviews p ON p.id=r.previous_review_id
    JOIN finance_payroll_legacy_review_reversals x ON x.review_id=p.id
    WHERE NOT EXISTS(SELECT 1 FROM finance_payroll_legacy_review_reversals y WHERE y.review_id=r.id)''',
      );
      requirePayrollFixture(
        rows.length == 1 &&
            rows.single['manual_id'] == rows.single['current_manual'],
        'one active occurrence follows its released predecessor',
      );
    });

Future<void> corruptHistoricalExpenseChronology(
  AppServices app, {
  bool undo = false,
}) => app.database.transaction((db) async {
  const trigger = 'finance_payroll_legacy_review_reversals_no_update';
  final sql =
      (await db.query(
            'sqlite_master',
            columns: ['sql'],
            where: 'name=?',
            whereArgs: [trigger],
          )).single['sql']
          as String;
  await db.execute('DROP TRIGGER $trigger');
  await db.rawUpdate(
    'UPDATE finance_payroll_legacy_review_reversals SET recorded_at=recorded_at+?',
    [undo ? -1 : 1],
  );
  await db.execute(sql);
  requirePayrollFixture(
    (await db.rawQuery('PRAGMA quick_check')).single.values.single == 'ok' &&
        (await db.rawQuery('PRAGMA foreign_key_check')).isEmpty,
    'structurally valid archive with chronology mismatch',
  );
});

Future<void> _seedBoundaryFacts(
  AppServices app,
  List<Map<String, Object?>> accounts,
  String employee,
  CalendarDate day,
  FreshActionProof proof,
) async {
  final finance = app.finance;
  const ids = IdGenerator();
  Future<FreshActionProof> financeProof() async {
    await app.management.reauthenticate('0001', financePurpose);
    return app.management.claimFresh(financePurpose);
  }

  final drawer = accounts.singleWhere(
    (row) => row['name'] == 'Synthetic payroll drawer',
  );
  final drawerId = drawer['id'] as String;
  final mapping = (await finance.mappings()).singleWhere(
    (row) => row['id'] == 'cash',
  );
  await finance.map(
    generation: app.database.generation,
    method: 'cash',
    methodRevision: mapping['revision'] as int,
    previousEpoch: mapping['epoch'] as int?,
    account: drawerId,
    accountRevision: drawer['revision'] as int,
    proof: await financeProof(),
  );
  final drawerContext = await app.cashDrawer.context();
  await app.management.reauthenticate('0001', 'security');
  await app.cashDrawer.configure(
    CashDrawerMode.audit,
    drawerContext.storePolicy.revision,
  );
  final currency = CurrencyPolicy.forCode('IDR');
  await app.cashDrawer.open(
    operationKey: ids.next().value,
    opening: CashPieces(currency, {10000: 20}),
    expected: await app.cashDrawer.context(),
    reason: '',
  );
  final session = (await app.cashDrawer.context()).session!;
  await app.payroll.recordAdvance(
    ids.next().value,
    employee,
    day,
    10000,
    kind: PayrollAdvanceKind.advance,
    method: PayrollMethod.cash,
    reason: 'Synthetic drawer advance',
    funds: (
      account: drawerId,
      revision: drawer['revision'] as int,
      session: session.id.value,
      pieces: CashPieces(currency, {10000: 1}),
    ),
    proof: proof,
  );
  final revised = (await app.cashDrawer.context()).session!;
  await app.cashDrawer.close(
    session: revised.id,
    revision: revised.balance.revision,
    operationKey: ids.next().value,
    observed: CashPieces(currency, {10000: 19}),
    reason: '',
  );
  await app.management.reauthenticate('0001', 'security');
  await app.cashDrawer.configure(
    CashDrawerMode.off,
    (await app.cashDrawer.context()).storePolicy.revision,
  );
  await finance.saveInvestorPolicy(
    await finance.investorWrite(),
    true,
    await financeProof(),
  );
  final investor = await finance.investorWrite();
  await finance.saveInvestorProfile(
    investor,
    await financeProof(),
    name: 'Synthetic Investor',
    roles: {InvestorRole.owner},
    joined: day,
  );
  await finance.confirmInvestorAgreement(
    await finance.investorWrite(),
    await financeProof(),
    kind: InvestorAgreementKind.profit,
    day: day,
    points: {investor.id: 10000},
    evidence: 'Synthetic agreement',
  );
}

Future<bool> payrollBoundaryFactsPresent(AppServices app) =>
    app.database.read((db) async {
      final drawer = await db.rawQuery('''
      SELECT d.cash_out_minor,d.cash_in_minor
      FROM finance_payroll_posts p JOIN cash_drawer_events d ON d.id=p.drawer_event
      JOIN cash_drawer_closures c ON c.session_id=d.session_id
      WHERE p.kind='payrollAdvance'
    ''');
      return drawer.length == 1 &&
          drawer.single['cash_out_minor'] == 10000 &&
          drawer.single['cash_in_minor'] == 0 &&
          (await db.query('finance_investor_agreements')).length == 1;
    });

Future<void> assertPayrollJournal(
  AppServices app,
  PayrollJournalFixture data,
) async {
  final slip = await app.payroll.detail(data.slip);
  requirePayrollFixture(
    slip.paid == 3300000 &&
        slip.totals.gross == 3650000 &&
        slip.totals.net == 3450000 &&
        slip.outstanding == 150000,
    'journal obligation',
  );
  final facts = await app.database.read(
    (db) => db.rawQuery(
      '''SELECT l.account_key,sum(l.minor) AS amount
    FROM finance_journal_entries e JOIN finance_journal_lines l ON l.entry_id=e.id
    JOIN finance_payroll_posts p ON e.id='payroll:'||p.id
    WHERE p.kind<>'payrollOpening' AND (p.slip_id=? OR p.advance_id=?)
    GROUP BY l.account_key''',
      [data.slip, data.advance],
    ),
  );
  final balances = {for (final row in facts) row['account_key']: row['amount']};
  requirePayrollFixture(
    balances['payrollPayable'] == -150000 &&
        balances['operatingExpense'] == 3650000 &&
        balances['employeeAdvanceReceivable'] == 900000 &&
        balances['payrollOtherPayable'] == -100000,
    'canonical balances',
  );
  requirePayrollFixture(
    (await app.payroll.events(
          data.slip,
        )).where((row) => row['kind'] == 'payment').length ==
        1,
    'unique batch event',
  );
  await app.database.read(FinanceValidation.validate);
}

Future<void> corruptPayrollJournal(AppServices app, String operation) =>
    app.database.transaction((db) async {
      const trigger = 'finance_payroll_legs_no_update';
      final sql =
          (await db.query(
                'sqlite_master',
                columns: ['sql'],
                where: 'name=?',
                whereArgs: [trigger],
              )).single['sql']
              as String;
      await db.execute('DROP TRIGGER $trigger');
      await db.update(
        'finance_payroll_legs',
        {'account_key': 'payrollOtherPayable'},
        where: 'post_id=? AND leg=?',
        whereArgs: [operation, 'salary'],
      );
      await db.execute(sql);
      requirePayrollFixture(
        (await db.rawQuery('PRAGMA quick_check')).single.values.single == 'ok',
        'quick check',
      );
      requirePayrollFixture(
        (await db.rawQuery('PRAGMA foreign_key_check')).isEmpty,
        'foreign keys',
      );
    });
