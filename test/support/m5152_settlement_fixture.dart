import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';

import 'm5151_manual_fixture.dart';
import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';

Future<({String provider, String bank, String entry, String leg, String prior})>
exerciseSettlement(AppServices app) async {
  final finance = app.finance;
  final db = app.database;
  final generation = db.generation;
  await app.management.configure(
    'Settlement fixture',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final provider = await correctionAccount(app, 'Provider A', 'pending');
  final bank = await correctionAccount(app, 'Bank A', 'bank');
  final unknown = await correctionAccount(app, 'Unknown bank', 'bank');
  final drawerA = await correctionAccount(app, 'Drawer A', 'drawer');
  final drawerB = await correctionAccount(app, 'Drawer B', 'drawer');
  await correctionMap(app, provider, method: 'qris');
  await correctionMap(app, bank, method: 'transfer');
  await correctionMap(app, drawerA);
  await correctionActivate(app, {
    provider: 0,
    bank: 5000000,
    unknown: null,
    drawerA: 0,
    drawerB: 20000,
  });
  await finance.saveSettlementFlags(
    127,
    expected: await finance.settlementFlags(),
    generation: generation,
    proof: await manualProof(app),
  );
  await finance.saveSettlementProvider(
    provider,
    bank,
    dueDays: 2,
    revision: 0,
    generation: generation,
    proof: await manualProof(app),
  );
  final product = await app.inventory.create(
    ProductInput(name: 'Synthetic goods', sellingPrice: financeMoney(1000000)),
    initialQuantity: 4,
    unitCost: CostAmount.fromMoney(financeMoney(300000)),
  );
  Future<void> sale(String methodId) async {
    final cart = await financeCart(app, product);
    final method = (await app.checkout.paymentMethods()).singleWhere(
      (row) => row.id == methodId,
    );
    final tender = NonCashTender(
      NonCashMethod.forKind(method.kind),
      financeMoney(1000000),
      instrumentId: method.id,
      instrumentRevision: method.revision,
    ).confirm(cart.id, cart.revision, 1000000, 1000000, 0);
    await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        cash: true,
        tender: financeMoney(0),
        tenderRaw: '0',
        nonCash: tender,
      ),
    );
  }

  await sale('qris');
  await sale('transfer');
  final before = await finance.summary();
  expect(before.balance[bank], financeMicros(6000000));
  final at = app.management.clock.milliseconds;
  final legs = (await finance.pendingReceipts(provider)).rows;
  expect(legs, hasLength(1));
  final leg = legs.single;
  final entry = leg['entry_id'] as String;
  final key = leg['leg'] as String;
  FinanceSettlementRequest request(
    int net,
    int fee,
    int principal,
    int remaining,
    String ref,
  ) => FinanceSettlementRequest(
    id: correctionId(),
    provider: provider,
    revision: 1,
    destination: bank,
    at: at,
    zone: 'Asia/Jakarta',
    declared: 1000000,
    net: net,
    mdr: fee,
    evidence: 'Synthetic payout statement',
    reference: ref,
    allocations: [
      (entry: entry, leg: key, amount: principal, remaining: remaining),
    ],
  );
  Future<void> submit(FinanceSettlementRequest request) async {
    await finance.prepareSettlement(request, generation: generation);
    expect(
      await finance.submitSettlement(
        request.id,
        generation: generation,
        proof: await manualProof(app),
      ),
      request.id,
    );
  }

  final first = request(993000, 7000, 1000000, 1000000, 'Payout A');
  await submit(first);
  expect((await finance.settlementRecovery())?.state, 'committed');
  await submit(first);
  final full = await finance.summary();
  expect(full.balance[provider], financeMicros(0));
  expect(full.balance[bank], financeMicros(6993000));
  expect(full.balance['goods'], before.balance['goods']);
  expect(full.balance['providerCost'], financeMicros(7000));
  final statement = correctionId();
  await finance.recordStatementEvidence(
    id: statement,
    account: bank,
    at: at,
    amount: 993000,
    reference: 'Statement line A',
    note: 'Deposited by provider',
    generation: generation,
    proof: await manualProof(app),
  );
  final candidates = await finance.statementCandidates(
    statement,
    from: at,
    through: at,
  );
  expect(candidates.first['id'], 'settlement:${first.id}');
  final match = correctionId();
  await finance.matchStatement(
    id: match,
    evidence: statement,
    entry: 'settlement:${first.id}',
    amount: 993000,
    reason: 'Confirmed reference',
    generation: generation,
    proof: await manualProof(app),
  );
  expect((await finance.statementEvidence(bank)).single['matched'], 993000);
  expect((await finance.summary()).balance[bank], full.balance[bank]);
  await finance.finishSettlement(
    first.id,
    generation: generation,
    discard: false,
  );
  final reverse = FinanceSettlementRequest.reverse(
    id: correctionId(),
    original: first.id,
    evidence: 'Synthetic bookkeeping correction',
  );
  await submit(reverse);
  expect(
    (await finance.statementMatches(statement)).single['status'],
    'review',
  );
  await finance.reopenStatementMatch(
    match,
    reason: 'Reviewed correction',
    generation: generation,
    proof: await manualProof(app),
  );
  expect(
    (await finance.statementMatches(statement)).single['status'],
    'reopened',
  );
  await finance.finishSettlement(
    reverse.id,
    generation: generation,
    discard: false,
  );
  expect((await finance.summary()).balance[bank], before.balance[bank]);
  final gap = request(990000, 7000, 997000, 1000000, 'Payout A');
  await submit(gap);
  expect(
    (await finance.pendingReceipts(provider)).rows.single['remaining'],
    3000,
  );
  expect((await finance.summary()).balance[bank], financeMicros(6990000));
  expect(
    (await finance.settlementHistory(
      provider,
    )).where((r) => r['id'] == gap.id).single['gap'],
    3000,
  );
  final beforeRoundingReview = await finance.summary();
  await finance.reviewSettlementDifference(
    id: correctionId(),
    original: gap.id,
    classification: 'rounding',
    reason: 'Synthetic statement rounding under review',
    expectedGap: 3000,
    generation: generation,
    proof: await manualProof(app),
  );
  expect((await finance.settlementDetail(gap.id))['open_gap'], 3000);
  expect((await finance.summary()).balance, beforeRoundingReview.balance);

  final comparison = await finance.previewReconciliation(bank, at);
  expect(comparison.recorded, financeMicros(6990000));
  expect((await finance.previewReconciliation(unknown, at)).recorded, isNull);
  await finance.saveReconciliation(
    correctionId(),
    comparison,
    actual: 6980000,
    proof: await manualProof(app),
  );
  expect((await finance.summary()).balance[bank], comparison.recorded);

  await enableManual(app, cashier: 3);
  final cash = ManualFinanceAttempt.post(
    manualInput(ManualFinanceKind.income, drawerA),
    cashier: true,
  );
  await finance.prepareManualAttempt(cash, generation: generation);
  await enableManual(app, cashier: 2);
  await correctionMap(app, drawerB);
  await expectLater(
    finance.manualRecovery(cashier: true),
    throwsA(isA<AppError>()),
  );
  final blocked = await finance.inspectBlockedCashierAttempt(
    generation: generation,
    proof: await manualProof(app),
  );
  expect(blocked?.state, ManualFinanceAttemptState.pending);
  await finance.resolveBlockedCashierAttempt(
    generation: generation,
    id: cash.id,
    expectedState: blocked!.state,
    reason: 'Drawer reassigned',
    proof: await manualProof(app),
  );
  final newCash = ManualFinanceAttempt.post(
    manualInput(ManualFinanceKind.expense, drawerB),
    cashier: true,
  );
  await finance.prepareManualAttempt(newCash, generation: generation);
  await finance.submitManualAttempt(
    newCash.id,
    generation: generation,
    cashier: true,
  );
  expect((await finance.summary()).balance[drawerA], financeMicros(0));
  expect((await finance.summary()).balance[drawerB], financeMicros(10000));
  await correctionMap(app, drawerA);
  final committed = await finance.inspectBlockedCashierAttempt(
    generation: generation,
    proof: await manualProof(app),
  );
  expect(committed?.state, ManualFinanceAttemptState.committed);
  await finance.resolveBlockedCashierAttempt(
    generation: generation,
    id: newCash.id,
    expectedState: committed!.state,
    reason: 'Retire delivered result',
    proof: await manualProof(app),
  );
  expect(await finance.manualRecovery(cashier: true), isNull);
  expect((await finance.summary()).balance[drawerB], financeMicros(10000));
  await expectLater(
    finance.submitManualAttempt(
      newCash.id,
      generation: generation,
      cashier: true,
    ),
    throwsA(isA<AppError>()),
  );

  final failed = ManualFinanceAttempt.post(
    manualInput(ManualFinanceKind.expense, drawerA, category: 'absent'),
    cashier: true,
  );
  await finance.prepareManualAttempt(failed, generation: generation);
  await expectLater(
    finance.submitManualAttempt(
      failed.id,
      generation: generation,
      cashier: true,
    ),
    throwsA(isA<AppError>()),
  );
  await correctionMap(app, drawerB);
  final failedResult = await finance.inspectBlockedCashierAttempt(
    generation: generation,
    proof: await manualProof(app),
  );
  expect(failedResult?.state, ManualFinanceAttemptState.failed);
  await finance.resolveBlockedCashierAttempt(
    generation: generation,
    id: failed.id,
    expectedState: failedResult!.state,
    reason: 'Discard failed entry',
    proof: await manualProof(app),
  );
  expect(await finance.manualRecovery(cashier: true), isNull);
  await db.read(FinanceValidation.validate);
  return (
    provider: provider,
    bank: bank,
    entry: entry,
    leg: key,
    prior: gap.id,
  );
}
