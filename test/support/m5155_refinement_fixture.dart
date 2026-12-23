import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/investor_schema.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:sqflite/sqflite.dart';

import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';
import 'm5155_investor_fixture.dart';
import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';

const refinementWarehousePin = '0002';

typedef InvestorRefinement = ({
  String first,
  String second,
  String manual,
  int historicalMs,
});

Future<void> rejectInvestor(
  Future<Object?> Function() action, {
  String? key,
}) async {
  try {
    await action();
  } on AppError catch (error) {
    if (key != null) verifyInvestor(key, error.message);
    return;
  }
  throw StateError('Expected investor action to be rejected');
}

Future<InvestorRefinement> exerciseInvestorRefinement(
  AppServices app,
  void Function(DateTime) clock,
  String bank,
) async {
  final finance = app.finance;
  clock(DateTime.utc(2026, 12, 25, 4));
  Future<void> activate(bool enabled) async => finance.saveInvestorPolicy(
    await finance.investorWrite(),
    enabled,
    await manualProof(app),
  );
  await activate(true);
  Future<String> register(String name, InvestorRole role) async {
    final write = await finance.investorWrite();
    await finance.saveInvestorProfile(
      write,
      await manualProof(app),
      name: name,
      roles: {role},
      joined: investorDay(24),
    );
    return write.id;
  }

  final first = await register(
    'Synthetic Archived A',
    InvestorRole.capitalPartner,
  );
  final second = await register(
    'Synthetic Active B',
    InvestorRole.managingPartner,
  );
  final third = await register('Synthetic Active C', InvestorRole.owner);
  final lender = await register('Synthetic Lender', InvestorRole.lender);
  final agreement = await finance.investorWrite();
  await finance.confirmInvestorAgreement(
    agreement,
    await manualProof(app),
    kind: InvestorAgreementKind.profit,
    day: investorDay(25),
    points: {first: 2500, second: 7500},
    evidence: 'Synthetic historical agreement',
  );
  verifyInvestor((
    unpaid: false,
    applicableAgreement: true,
  ), await finance.investorProfileRights(first));
  clock(DateTime.utc(2026, 12, 28, 4));
  await finance.saveInvestorProfile(
    await finance.investorWrite(),
    await manualProof(app),
    participant: first,
    profileRevision: 1,
    name: 'Synthetic Archived A',
    roles: {InvestorRole.capitalPartner},
    joined: investorDay(24),
    archived: true,
  );

  InvestorDecision request(
    int firstDay,
    int lastDay, {
    Map<String, int>? manual,
  }) => InvestorDecision(
    period: investorPeriod(firstDay, lastDay),
    day: investorDay(28),
    basis: InvestorBasis.external,
    method: manual == null
        ? InvestorAllocationMethod.profit
        : InvestorAllocationMethod.manual,
    approved: financeMoney(3000000),
    retained: financeMoney(0),
    source: 'Synthetic approval $firstDay-$lastDay',
    evidence: 'Synthetic signed basis',
    agreement: manual == null ? agreement.id : null,
    manual: manual ?? const {},
  );
  await rejectInvestor(
    () => finance.previewInvestorDecision(request(28, 28)),
    key: 'investorHistoricalUnsupported',
  );
  for (final id in [first, lender]) {
    await rejectInvestor(
      () => finance.previewInvestorDecision(
        request(25, 26, manual: {id: 3000000}),
      ),
      key: 'investorHistoricalUnsupported',
    );
  }
  final before = await finance.businessReport(
    BusinessReport.overview,
    investorPeriod(24, 28),
  );
  final watch = Stopwatch()..start();
  final historical = await finance.previewInvestorDecision(request(25, 26));
  verifyInvestor(750000, historical.allocations[first]);
  verifyInvestor('2026-12-28', historical.historicalChanges[first]);
  await rejectInvestor(
    () async => finance.determineInvestorDistribution(
      historical,
      await manualProof(app),
    ),
    key: 'investorHistoricalUnsupported',
  );
  await finance.determineInvestorDistribution(
    historical,
    await manualProof(app),
    acknowledgeHistoricalRights: true,
  );
  final elapsed = watch.elapsedMilliseconds;
  verifyInvestor((
    unpaid: true,
    applicableAgreement: true,
  ), await finance.investorProfileRights(first));
  verifyInvestor(
    false,
    (await finance.previewInvestorDecision(request(25, 26))).available,
  );
  final after = await finance.businessReport(
    BusinessReport.overview,
    investorPeriod(24, 28),
  );
  for (final metric in [
    BusinessMetric.funds,
    BusinessMetric.sales,
    BusinessMetric.cost,
    BusinessMetric.result,
  ]) {
    verifyInvestor(businessValue(before, metric), businessValue(after, metric));
  }
  await activate(false);
  await rejectInvestor(
    () => finance.previewInvestorDecision(
      request(27, 27, manual: {second: 3000000}),
    ),
    key: 'investorUnavailable',
  );
  Future<void> pay(int amount) async => finance.postInvestorMovement(
    await finance.investorWrite(),
    await manualProof(app),
    kind: InvestorMovement.payment,
    participant: first,
    account: bank,
    amount: financeMoney(amount),
    day: investorDay(28),
    evidence: 'Synthetic payout',
    decision: historical.write.id,
  );
  await rejectInvestor(() => pay(750001));
  await pay(250000);
  Future<InvestorReportSnapshot> individual() => finance.investorReport(
    InvestorReport.individual,
    investorPeriod(24, 28),
    participant: first,
  );
  verifyInvestor(BigInt.from(500000), (await individual()).amounts['unpaid']);
  await pay(500000);
  verifyInvestor(BigInt.zero, (await individual()).amounts['unpaid']);
  verifyInvestor((
    unpaid: false,
    applicableAgreement: true,
  ), await finance.investorProfileRights(first));
  verifyInvestor(
    1,
    (await finance.investorParticipants(
      archived: true,
    )).rows.single['archived'],
  );
  await activate(true);
  final manual = await finance.previewInvestorDecision(
    request(27, 27, manual: {second: 2000000, third: 1000000}),
  );
  await finance.determineInvestorDistribution(manual, await manualProof(app));
  final report = await finance.investorReport(
    InvestorReport.distributions,
    investorPeriod(24, 28),
    archived: true,
  );
  verifyInvestor(BigInt.from(6000000), report.amounts['determined']);
  final details = await finance.investorReportPage(report);
  if (details.rows.isEmpty ||
      details.rows.any((row) => row['name'] != 'Synthetic Archived A')) {
    throw StateError(
      'Archived detail filter did not isolate the archived participant',
    );
  }
  final summary = await finance.investorReport(
    InvestorReport.summary,
    investorPeriod(24, 28),
    archived: true,
  );
  final shares = (await finance.investorSummaryShares(
    summary,
  ))[InvestorAgreementKind.profit]!;
  verifyInvestor(2, shares.length);
  verifyInvestor(
    2500,
    shares.singleWhere((share) => share.id == first).basisPoints,
  );
  verifyInvestor(
    7500,
    shares.singleWhere((share) => share.id == second).basisPoints,
  );
  final nextAgreement = await finance.investorWrite();
  await finance.confirmInvestorAgreement(
    nextAgreement,
    await manualProof(app),
    kind: InvestorAgreementKind.profit,
    day: investorDay(28),
    points: {second: 10000},
    evidence: 'Synthetic subsequent agreement',
  );
  verifyInvestor((
    unpaid: false,
    applicableAgreement: false,
  ), await finance.investorProfileRights(first));
  verifyInvestor(
    BigInt.from(750000),
    (await individual()).amounts['determined'],
  );
  return (
    first: first,
    second: second,
    manual: manual.write.id,
    historicalMs: elapsed,
  );
}

Future<void> swapRefinementAmounts(Transaction db, String decision) async {
  const trigger = 'finance_investor_allocations_no_update';
  final definition = investorSchema.singleWhere(
    (sql) => sql.startsWith('CREATE TRIGGER $trigger '),
  );
  await db.execute('DROP TRIGGER $trigger');
  await db.execute(
    'UPDATE finance_investor_allocations SET amount=3000000-amount WHERE decision=?',
    [decision],
  );
  await db.execute(definition);
  verifyInvestor(0, (await db.rawQuery('PRAGMA foreign_key_check')).length);
}

Future<void> verifyInvestorNonOwner(
  AppServices app,
  InvestorRefinement fixture,
  String drawer,
) async {
  final finance = app.finance;
  await enableManual(app, cashier: 1);
  await app.management.reauthenticate(correctionPin, 'security');
  await app.management.setTaskPattern(
    3,
    warehousePin: refinementWarehousePin,
    confirmation: refinementWarehousePin,
  );
  await app.management.unlock(correctionPin);
  final write = await finance.investorWrite();
  final proof = await manualProof(app);
  final snapshot = await finance.investorReport(
    InvestorReport.summary,
    investorPeriod(24, 28),
  );
  app.management.lock();
  final income = manualInput(ManualFinanceKind.income, drawer, amount: 10000);
  await finance.postManual(
    income,
    generation: app.database.generation,
    cashier: true,
  );
  await app.database.read((db) async {
    final posted = (await db.query(
      'finance_manual_transactions',
      where: 'id=?',
      whereArgs: [income.operation],
    )).single;
    verifyInvestor('cashier', posted['actor']);
  });
  final facts = await businessFacts(app);
  for (final warehouse in [false, true]) {
    if (warehouse) {
      await app.management.unlock(
        refinementWarehousePin,
        role: ManagementRole.warehouse,
      );
    }
    verifyInvestor(1, await finance.cashierManualFlags());
    await rejectInvestor(() => finance.investorParticipants());
    await rejectInvestor(
      () => finance.requireInvestorReport(snapshot, exporting: true),
    );
    await rejectInvestor(
      () async => finance.saveInvestorPolicy(write, false, proof),
    );
    await rejectInvestor(
      () => finance.investorReport(
        InvestorReport.individual,
        investorPeriod(24, 28),
        participant: fixture.first,
      ),
    );
  }
  verifyInvestor(facts, await businessFacts(app));
  app.management.lock();
  await app.management.unlock(correctionPin);
}

Future<void> verifyInvestorDrawer(
  AppServices app,
  String drawer,
  String participant,
) async {
  final finance = app.finance;
  final cash = app.cashDrawer;
  final currency = CurrencyPolicy.forCode('IDR');
  final pieces = CashPieces(currency, {10000: 1});
  final reportPeriod = investorPeriod(24, 28);
  final businessBefore = await finance.businessReport(
    BusinessReport.overview,
    reportPeriod,
  );
  Future<void> move(
    InvestorWrite write,
    InvestorMovement kind, {
    String? session,
  }) async => finance.postInvestorMovement(
    write,
    await manualProof(app),
    kind: kind,
    participant: participant,
    account: drawer,
    amount: financeMoney(10000),
    day: investorDay(28),
    evidence: 'Synthetic drawer payment',
    session: session,
    pieces: session == null ? null : pieces,
  );
  Future<int> eventCount() => app.database.read(
    (db) async =>
        (await db.rawQuery(
              'SELECT count(*) FROM cash_drawer_events',
            )).single.values.single
            as int,
  );
  final count = await eventCount();
  final baseline = (await finance.summary()).balance[drawer]!;
  verifyInvestor(false, (await finance.investorFundsOptions()).drawerTracking);
  final off = await finance.investorWrite();
  await move(off, InvestorMovement.additional);
  verifyInvestor(count, await eventCount());
  await app.database.read((db) async {
    final posting = (await db.query(
      'finance_manual_postings',
      where: 'id=?',
      whereArgs: [off.id],
    )).single;
    verifyInvestor(null, posting['drawer_event']);
  });
  verifyInvestor(
    baseline + financeMicros(10000),
    (await finance.summary()).balance[drawer],
  );
  final context = await cash.context();
  await app.management.reauthenticate(correctionPin, 'security');
  await cash.configure(CashDrawerMode.audit, context.storePolicy.revision);
  await cash.open(
    operationKey: correctionId(),
    opening: CashPieces(currency, {10000: 50}),
    expected: await cash.context(),
    reason: '',
  );
  final session = (await cash.context()).session!.id.value;
  final before = await eventCount();
  await rejectInvestor(
    () async =>
        move(await finance.investorWrite(), InvestorMovement.additional),
  );
  for (final kind in [
    InvestorMovement.additional,
    InvestorMovement.capitalReturn,
  ]) {
    final write = await finance.investorWrite();
    await move(write, kind, session: session);
    await move(write, kind, session: session);
    await app.database.read((db) async {
      final row = (await db.rawQuery(
        '''
        SELECT e.session_id,e.source_id,e.cash_in_minor,e.cash_out_minor
        FROM finance_manual_postings p JOIN cash_drawer_events e ON e.id=p.drawer_event
        WHERE p.id=?
        ''',
        [write.id],
      )).single;
      verifyInvestor(write.id, row['source_id']);
      verifyInvestor(session, row['session_id']);
      verifyInvestor(
        kind == InvestorMovement.additional ? 10000 : 0,
        row['cash_in_minor'],
      );
      verifyInvestor(
        kind == InvestorMovement.capitalReturn ? 10000 : 0,
        row['cash_out_minor'],
      );
      verifyInvestor(
        1,
        (await db.query(
          'finance_journal_entries',
          where: 'source_id=?',
          whereArgs: [write.id],
        )).length,
      );
    });
  }
  verifyInvestor(before + 2, await eventCount());
  verifyInvestor(
    500000,
    (await cash.context()).session!.balance.pieces.total.amountMinor,
  );
  verifyInvestor(
    baseline + financeMicros(10000),
    (await finance.summary()).balance[drawer],
  );
  final businessAfter = await finance.businessReport(
    BusinessReport.overview,
    reportPeriod,
  );
  for (final metric in [
    BusinessMetric.sales,
    BusinessMetric.cost,
    BusinessMetric.result,
  ]) {
    verifyInvestor(
      businessValue(businessBefore, metric),
      businessValue(businessAfter, metric),
    );
  }
}
