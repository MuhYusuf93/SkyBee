import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/finance/application/investor_models.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';
import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';

void verifyInvestor(Object? expected, Object? actual) {
  if (expected != actual) {
    throw StateError('Expected $expected, observed $actual');
  }
}

Future<void> _reject(Future<void> Function() action) async {
  try {
    await action();
  } on AppError {
    return;
  }
  throw StateError('Expected investor command rejection');
}

CalendarDate investorDay(int day) =>
    CalendarDate('2026-12-${day.toString().padLeft(2, '0')}');
BusinessPeriod investorPeriod(int first, int last) =>
    (first: investorDay(first), last: investorDay(last));

Future<({String owner, String first, String second, Map<String, int> timings})>
exerciseInvestor(
  AppServices app,
  void Function(DateTime) time,
  ({String drawer, String bank, String provider, String other, EntityId member})
  store,
) async {
  final finance = app.finance, database = app.database;
  final watch = Stopwatch();
  final timings = <String, int>{};
  void day(int value) => time(DateTime.utc(2026, 12, value, 4));
  day(25);
  verifyInvestor(false, (await finance.investorPolicy()).enabled);
  final write = await finance.investorWrite();
  await finance.saveInvestorPolicy(write, true, await manualProof(app));
  verifyInvestor(true, (await finance.investorPolicy()).enabled);
  verifyInvestor(0, (await finance.investorParticipants()).rows.length);
  Future<String> person(String name, InvestorRole role, {String? email}) async {
    final command = await finance.investorWrite();
    await finance.saveInvestorProfile(
      command,
      await manualProof(app),
      name: name,
      roles: {role},
      joined: investorDay(20),
      email: email,
      note: email == null ? '' : 'Synthetic private note',
    );
    return command.id;
  }

  final owner = await person('Synthetic Owner', InvestorRole.owner);
  final first = await person(
    '=Synthetic Partner A',
    InvestorRole.capitalPartner,
  );
  final second = await person(
    'Synthetic Partner B',
    InvestorRole.managingPartner,
    email: 'synthetic-b@example.invalid',
  );
  final lender = await person('Synthetic Lender', InvestorRole.lender);
  verifyInvestor(
    first,
    (await finance.investorParticipants(
      search: 'partner a',
    )).rows.single['participant'],
  );

  final id = correctionId();
  final initialFunds = (await finance.summary()).balance[store.bank]!;
  await finance.postManual(
    manualInput(
      ManualFinanceKind.capital,
      store.bank,
      amount: 100000000,
      operation: id,
    ),
    generation: database.generation,
    proof: await manualProof(app),
  );
  final attributedBaseline = await businessFacts(app);
  for (final (participant, amount) in [
    (owner, 50000000),
    (first, 30000000),
    (second, 20000000),
  ]) {
    await finance.attributeInvestorCapital(
      await finance.investorWrite(),
      await manualProof(app),
      source: id,
      participant: participant,
      amount: financeMoney(amount),
      day: investorDay(25),
      evidence: 'Synthetic historical allocation',
    );
  }
  verifyInvestor(attributedBaseline, await businessFacts(app));
  verifyInvestor(
    initialFunds + financeMicros(100000000),
    (await finance.summary()).balance[store.bank],
  );
  await _reject(() async {
    await finance.attributeInvestorCapital(
      await finance.investorWrite(),
      await manualProof(app),
      source: id,
      participant: first,
      amount: financeMoney(1),
      day: investorDay(25),
      evidence: 'Excess',
    );
  });
  final capitalBasis = await finance.investorProposeOwnership(investorDay(25), {
    owner,
    first,
    second,
  });
  verifyInvestor(5000, capitalBasis[owner]);
  verifyInvestor(3000, capitalBasis[first]);
  verifyInvestor(2000, capitalBasis[second]);
  Future<String> agreement(
    InvestorAgreementKind kind,
    int date,
    Map<String, int> points, {
    bool capital = false,
  }) async {
    final command = await finance.investorWrite();
    await finance.confirmInvestorAgreement(
      command,
      await manualProof(app),
      kind: kind,
      day: investorDay(date),
      points: points,
      evidence: 'Synthetic agreement',
      basedOnCapital: capital,
    );
    return command.id;
  }

  await _reject(() async {
    await agreement(InvestorAgreementKind.profit, 25, {lender: 10000});
  });
  final ownership = await agreement(
    InvestorAgreementKind.ownership,
    25,
    capitalBasis,
    capital: true,
  );
  final profit = await agreement(InvestorAgreementKind.profit, 25, {
    owner: 6000,
    first: 2500,
    second: 1500,
  });
  await _reject(() async {
    await agreement(InvestorAgreementKind.ownership, 26, {owner: 9000});
  });

  Future<void> move(
    InvestorMovement kind,
    String participant,
    int minor,
    int date, {
    String? decision,
    String? reverses,
    InvestorWrite? write,
  }) async {
    await finance.postInvestorMovement(
      write ?? await finance.investorWrite(),
      await manualProof(app),
      kind: kind,
      participant: participant,
      account: store.bank,
      amount: financeMoney(minor),
      day: investorDay(date),
      evidence: 'Synthetic actual movement',
      decision: decision,
      reverses: reverses,
    );
  }

  day(26);
  final addition = await finance.investorWrite();
  await move(InvestorMovement.additional, first, 10000000, 26, write: addition);
  await move(InvestorMovement.additional, first, 10000000, 26, write: addition);
  await move(InvestorMovement.capitalReturn, first, 1000000, 26);
  verifyInvestor(
    initialFunds + financeMicros(109000000),
    (await finance.summary()).balance[store.bank],
  );
  await agreement(InvestorAgreementKind.ownership, 26, {
    owner: 4500,
    first: 3500,
    second: 2000,
  });
  verifyInvestor(
    0,
    (await finance.investorAgreements(
      investorPeriod(25, 26),
      applicableOnly: true,
    )).where((v) => v['kind'] == 'ownership').length,
  );
  verifyInvestor(
    ownership,
    (await finance.investorAgreements(
      investorPeriod(25, 25),
      applicableOnly: true,
    )).singleWhere((v) => v['kind'] == 'ownership')['id'],
  );
  verifyInvestor(
    0,
    (await finance.investorAgreements(
      investorPeriod(24, 25),
      applicableOnly: true,
    )).where((v) => v['kind'] == 'profit').length,
  );
  final old = await finance.investorReport(
    InvestorReport.individual,
    investorPeriod(24, 25),
    participant: first,
  );
  verifyInvestor(BigInt.from(30000000), old.amounts['capital']);
  final oldRows = await finance.investorReportPage(old);
  verifyInvestor(
    3000,
    oldRows.rows.singleWhere((r) => r['role'] == 'share_ownership')['bps'],
  );
  verifyInvestor(
    ownership,
    oldRows.rows.singleWhere((r) => r['role'] == 'share_ownership')['source'],
  );

  day(27);
  final before = await finance.businessReport(
    BusinessReport.overview,
    investorPeriod(24, 27),
  );
  final beforeFacts = await businessFacts(app);
  InvestorDecision request({
    BusinessPeriod? period,
    CalendarDate? date,
    InvestorAllocationMethod method = InvestorAllocationMethod.profit,
    InvestorBasis basis = InvestorBasis.external,
    String? agreed,
    Map<String, int> amounts = const {},
    String source = 'Synthetic source one',
    int approved = 10000000,
    int retained = 3000000,
  }) => InvestorDecision(
    period: period ?? investorPeriod(25, 26),
    day: date ?? investorDay(27),
    basis: basis,
    method: method,
    approved: financeMoney(approved),
    retained: financeMoney(retained),
    source: source,
    evidence: 'Synthetic external approval',
    agreement: method == InvestorAllocationMethod.manual
        ? null
        : agreed ?? profit,
    manual: amounts,
  );
  watch.start();
  await _reject(
    () => finance.previewInvestorDecision(
      request(period: investorPeriod(24, 26)),
    ),
  );
  final draft = await finance.previewInvestorDecision(request());
  timings['decisionPreviewMs'] = watch.elapsedMilliseconds;
  verifyInvestor(4200000, draft.allocations[owner]);
  verifyInvestor(1750000, draft.allocations[first]);
  verifyInvestor(1050000, draft.allocations[second]);
  verifyInvestor(beforeFacts, await businessFacts(app));
  watch.reset();
  await finance.determineInvestorDistribution(draft, await manualProof(app));
  timings['determineMs'] = watch.elapsedMilliseconds;
  await finance.determineInvestorDistribution(draft, await manualProof(app));
  verifyInvestor(
    initialFunds + financeMicros(109000000),
    (await finance.summary()).balance[store.bank],
  );
  final after = await finance.businessReport(
    BusinessReport.overview,
    investorPeriod(24, 27),
  );
  for (final metric in [
    BusinessMetric.sales,
    BusinessMetric.cost,
    BusinessMetric.result,
    BusinessMetric.expense,
  ]) {
    verifyInvestor(
      before.rows.firstWhere((r) => r.metric == metric).micros,
      after.rows.firstWhere((r) => r.metric == metric).micros,
    );
  }
  final obligation = await finance.businessReport(
    BusinessReport.obligations,
    investorPeriod(24, 27),
  );
  verifyInvestor(
    financeMicros(7000000),
    obligation.rows
        .singleWhere(
          (r) => r.metric == BusinessMetric.investorDistributionPayable,
        )
        .micros,
  );
  final overlap = await finance.previewInvestorDecision(
    request(period: investorPeriod(25, 27), source: 'Different reference'),
  );
  verifyInvestor(false, overlap.available);
  await _reject(() async {
    await finance.determineInvestorDistribution(
      overlap,
      await manualProof(app),
    );
  });
  await agreement(InvestorAgreementKind.profit, 28, {
    owner: 7000,
    first: 2000,
    second: 1000,
  });

  day(28);
  final secondDecision = await finance.previewInvestorDecision(
    request(
      period: investorPeriod(27, 27),
      date: investorDay(28),
      method: InvestorAllocationMethod.manual,
      source: 'Synthetic source two',
      approved: 3000000,
      retained: 0,
      amounts: {first: 3000000},
    ),
  );
  await finance.determineInvestorDistribution(
    secondDecision,
    await manualProof(app),
  );
  final thirdDecision = await finance.previewInvestorDecision(
    request(
      period: investorPeriod(28, 28),
      date: investorDay(28),
      method: InvestorAllocationMethod.ownership,
      agreed:
          (await finance.investorAgreements(
                investorPeriod(28, 28),
                applicableOnly: true,
              )).singleWhere((r) => r['kind'] == 'ownership')['id']
              as String,
      source: 'Synthetic source three',
      approved: 100,
      retained: 0,
    ),
  );
  verifyInvestor(45, thirdDecision.allocations[owner]);
  verifyInvestor(35, thirdDecision.allocations[first]);
  await finance.determineInvestorDistribution(
    thirdDecision,
    await manualProof(app),
  );
  await finance.reverseInvestorDecision(
    await finance.investorWrite(),
    await manualProof(app),
    thirdDecision.write.id,
    'Synthetic reversal before payment',
  );
  final payment = await finance.investorWrite();
  watch.reset();
  await move(
    InvestorMovement.payment,
    first,
    1000000,
    28,
    decision: secondDecision.write.id,
    write: payment,
  );
  timings['paymentMs'] = watch.elapsedMilliseconds;
  await _reject(() async {
    await finance.reverseInvestorDecision(
      await finance.investorWrite(),
      await manualProof(app),
      secondDecision.write.id,
      'Cannot cancel paid part',
    );
  });
  var unpaid = await finance.investorReport(
    InvestorReport.unpaid,
    investorPeriod(25, 28),
  );
  final partial = (await finance.investorReportPage(unpaid)).rows.singleWhere(
    (r) =>
        r['role'] == 'determination' && r['source'] == secondDecision.write.id,
  );
  verifyInvestor(2000000, partial['unpaid']);
  day(29);
  await finance.saveInvestorPolicy(
    await finance.investorWrite(),
    false,
    await manualProof(app),
  );
  final profile = (await finance.investorParticipants(
    search: 'partner a',
  )).rows.single;
  await finance.saveInvestorProfile(
    await finance.investorWrite(),
    await manualProof(app),
    participant: first,
    profileRevision: profile['revision'] as int,
    name: profile['name'] as String,
    roles: {InvestorRole.capitalPartner},
    joined: investorDay(20),
    archived: true,
  );
  await move(
    InvestorMovement.payment,
    first,
    2000000,
    29,
    decision: secondDecision.write.id,
  );
  await _reject(
    () => move(
      InvestorMovement.payment,
      first,
      1,
      29,
      decision: secondDecision.write.id,
    ),
  );
  await move(
    InvestorMovement.payment,
    first,
    1000000,
    29,
    decision: secondDecision.write.id,
    reverses: payment.id,
  );
  await move(
    InvestorMovement.payment,
    first,
    1000000,
    29,
    decision: secondDecision.write.id,
  );
  verifyInvestor(
    initialFunds + financeMicros(106000000),
    (await finance.summary()).balance[store.bank],
  );
  final finalFacts = await businessFacts(app);
  watch.reset();
  for (final scope in InvestorReport.values) {
    final snapshot = await finance.investorReport(
      scope,
      investorPeriod(24, 29),
      participant: scope == InvestorReport.individual ? first : null,
    );
    final page = await finance.investorReportPage(snapshot);
    if (page.rows.isEmpty) throw StateError('Empty report: ${scope.name}');
    if (scope == InvestorReport.individual) {
      verifyInvestor(BigInt.from(39000000), snapshot.amounts['capital']);
      verifyInvestor(BigInt.from(1750000), snapshot.amounts['unpaid']);
      if (page.rows.any(
        (r) =>
            r['participant'] != first ||
            r['evidence'] != null ||
            r['approved'] != null ||
            r['retained'] != null,
      )) {
        throw StateError('Individual statement has unrelated facts');
      }
    }
  }
  timings['sixReportsMs'] = watch.elapsedMilliseconds;
  verifyInvestor(finalFacts, await businessFacts(app));
  await database.read(FinanceValidation.validate);
  verifyInvestor(
    100,
    allocateInvestorAmount(100, {
      'a': 3333,
      'b': 3333,
      'c': 3334,
    }).values.reduce((a, b) => a + b),
  );
  verifyInvestor(
    34,
    allocateInvestorAmount(100, {'a': 3333, 'b': 3333, 'c': 3334})['c'],
  );
  return (owner: owner, first: first, second: second, timings: timings);
}
