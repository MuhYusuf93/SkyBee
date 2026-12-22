import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';

import 'm5151_manual_fixture.dart';
import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';

/// Real source operations shared by FFI and retained Android SQLCipher runs.
Future<Map<String, Object?>> exerciseSettlementAudit(
  AppServices app, {
  int extraReceipts = 104,
}) async {
  final db = app.database, finance = app.finance;
  final generation = db.generation;
  await app.management.configure(
    'Synthetic V78 audit',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final provider = await correctionAccount(app, 'Opening Provider', 'pending');
  final zero = await correctionAccount(app, 'Empty provider', 'pending');
  final unknown = await correctionAccount(app, 'Unknown provider', 'pending');
  final bank = await correctionAccount(app, 'Default bank', 'bank');
  final alternate = await correctionAccount(app, 'Actual bank', 'bank');
  final drawer = await correctionAccount(app, 'Mapped drawer', 'drawer');
  await correctionMap(app, provider, method: 'qris');
  await correctionMap(app, drawer);
  await correctionActivate(app, {
    provider: 500000,
    zero: 0,
    unknown: null,
    bank: 0,
    alternate: 0,
    drawer: 0,
  });
  expect(await finance.settlementFlags(), 0);
  for (final account in [provider, zero, unknown]) {
    await finance.saveSettlementProvider(
      account,
      bank,
      revision: 0,
      generation: generation,
      proof: await manualProof(app),
    );
  }
  expect((await finance.pendingReceipts(zero)).rows, isEmpty);
  expect((await finance.pendingReceipts(unknown)).rows, isEmpty);
  expect(
    (await finance.previewReconciliation(
      unknown,
      app.management.clock.milliseconds,
    )).recorded,
    isNull,
  );
  final now = app.management.clock.milliseconds;
  if (finance.settlementRefinementEnabled) {
    await finance.saveSettlementFlags(
      1,
      expected: 0,
      generation: generation,
      proof: await manualProof(app),
    );
    await finance.saveSettlementFlags(
      null,
      expected: 1,
      generation: generation,
      proof: await manualProof(app),
    );
    expect(await finance.settlementFlags(), 0);
    final bankPreview = await finance.previewReconciliation(bank, now);
    await expectLater(
      finance.saveReconciliation(
        correctionId(),
        bankPreview,
        actual: 0,
        proof: await manualProof(app),
      ),
      throwsA(isA<AppError>()),
    );
    await expectLater(
      finance.recordStatementEvidence(
        id: correctionId(),
        account: bank,
        at: now,
        amount: 100,
        reference: 'Unrelated observation',
        note: 'Matching disabled',
        generation: generation,
        proof: await manualProof(app),
      ),
      throwsA(isA<AppError>()),
    );
    final providers = await finance.settlementProviders();
    expect(
      providers.singleWhere(
        (row) => row['account_id'] == provider,
      )['has_obligation'],
      1,
    );
    expect(
      providers.singleWhere(
        (row) => row['account_id'] == unknown,
      )['has_obligation'],
      0,
    );
    app.management.lock();
    await expectLater(finance.settlementProviders(), throwsA(isA<AppError>()));
    await app.management.unlock(correctionPin);
  }
  SettlementAllocation allocation(Map<String, Object?> row, [int? amount]) => (
    entry: row['entry_id'] as String,
    leg: row['leg'] as String,
    amount: amount ?? row['remaining'] as int,
    remaining: row['remaining'] as int,
  );
  FinanceSettlementRequest request(
    int gross,
    int net,
    int fee,
    List<SettlementAllocation> allocations,
  ) => FinanceSettlementRequest(
    id: correctionId(),
    provider: provider,
    revision: 1,
    destination: alternate,
    at: now,
    zone: 'Asia/Jakarta',
    declared: gross,
    net: net,
    mdr: fee,
    evidence: 'Synthetic payout evidence',
    allocations: allocations,
  );
  Future<void> post(FinanceSettlementRequest operation) async {
    await finance.prepareSettlement(operation, generation: generation);
    await finance.submitSettlement(
      operation.id,
      generation: generation,
      proof: await manualProof(app),
    );
    await finance.finishSettlement(
      operation.id,
      generation: generation,
      discard: false,
    );
  }

  final lot = (await finance.pendingReceipts(provider)).rows.single;
  expect(lot['gross'], 500000);
  expect(lot['payment_id'], isNull);
  final inflated = request(1000000, 100000, 0, [allocation(lot, 100000)]);
  await finance.prepareSettlement(inflated, generation: generation);
  await expectLater(
    finance.submitSettlement(
      inflated.id,
      generation: generation,
      proof: await manualProof(app),
    ),
    throwsA(isA<AppError>()),
  );
  await finance.finishSettlement(
    inflated.id,
    generation: generation,
    discard: true,
  );
  final first = request(500000, 495000, 5000, [allocation(lot)]);
  await post(first);
  await finance.submitSettlement(
    first.id,
    generation: generation,
    proof: await manualProof(app),
  );
  final initial = await finance.summary();
  expect(initial.balance[alternate], financeMicros(495000));
  expect(initial.balance['providerCost'], financeMicros(5000));
  expect(initial.balance[provider], financeMicros(0));
  expect(initial.balance['goods'] ?? BigInt.zero, BigInt.zero);
  final defaultAccount = initial.accounts.singleWhere(
    (row) => row['id'] == bank,
  );
  await finance.archive(
    generation: generation,
    id: bank,
    revision: defaultAccount['revision'] as int,
    proof: await manualProof(app),
  );
  await post(
    FinanceSettlementRequest.reverse(
      id: correctionId(),
      original: first.id,
      evidence: 'Synthetic bookkeeping correction',
    ),
  );
  expect(
    (await finance.pendingReceipts(provider)).rows.single['remaining'],
    500000,
  );

  final product = await app.inventory.create(
    ProductInput(name: 'Synthetic item', sellingPrice: financeMoney(40000)),
    initialQuantity: 125,
    unitCost: CostAmount.fromMoney(financeMoney(10000)),
  );
  final method = (await app.checkout.paymentMethods()).singleWhere(
    (row) => row.id == 'qris',
  );
  Future<SaleReceipt> sale(int quantity, int providerPart) async {
    final cart = await financeCart(app, product, quantity: quantity);
    final total = 40000 * quantity, cash = total - providerPart;
    final tender = NonCashTender(
      NonCashMethod.qris,
      financeMoney(providerPart),
      instrumentId: method.id,
      instrumentRevision: method.revision,
    ).confirm(cart.id, cart.revision, total, total, 0);
    return app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        cash: true,
        tender: financeMoney(cash),
        tenderRaw: '$cash',
        nonCash: tender,
      ),
    );
  }

  final mixed = await sale(5, 150000);
  final detail = (await app.saleReturns.lookup(mixed.number)).items.single;
  final plan = await app.saleReturns.preview(mixed.id, [
    SaleReturnSelection(detail.id, 1, SaleReturnCondition.good),
  ]);
  final returned = await app.saleReturns.post(
    plan,
    operationKey: 'mixed-cash-return',
    reason: 'Synthetic partial return',
  );
  await app.saleRefunds.settle(
    returned.id,
    const SaleRefundIntent(SaleRefundMethod.cash),
    operationKey: 'mixed-cash-refund',
  );
  final mixedLot = (await finance.pendingReceipts(
    provider,
  )).rows.singleWhere((r) => r['entry_id'] == 'sale:${mixed.id.value}');
  expect(mixedLot['remaining'], 150000);
  expect(mixedLot['disputed'], 0);
  await post(request(150000, 149000, 1000, [allocation(mixedLot)]));
  expect((await finance.summary()).balance[drawer], financeMicros(10000));

  final receipts = extraReceipts;
  for (var index = 0; index < receipts; index++) {
    await sale(1, 40000);
  }
  final rangeTimer = Stopwatch()..start();
  final batch = await finance.previewSettlementBatch(provider, now, now);
  rangeTimer.stop();
  expect(batch.eligible, hasLength(receipts + 1));
  expect(batch.exceedsLimit, isFalse);
  expect(batch.skipped, 1);
  final gross = batch.eligible.fold<int>(
    0,
    (sum, row) => sum + (row['remaining'] as int),
  );
  expect(gross, 500000 + receipts * 40000);
  final large = request(gross, gross, 0, [
    for (final row in batch.eligible) allocation(row),
  ]);
  final commitTimer = Stopwatch()..start();
  await post(large);
  commitTimer.stop();
  expect(await finance.settlementFlags(), 0);
  expect(
    (await finance.summary()).balance[alternate],
    financeMicros(gross + 149000),
  );
  expect((await finance.pendingReceipts(provider)).rows, isEmpty);
  expect(
    (await finance.settlementDetail(first.id))['destination_id'],
    alternate,
  );
  expect(
    (await finance.settlementProviders()).singleWhere(
      (row) => row['account_id'] == provider,
    )['destination_id'],
    bank,
  );
  final paymentSettings = await app.paymentSettings.readMethods();
  await app.paymentSettings.saveCapabilities(
    custom: true,
    fees: true,
    revision: paymentSettings.revision,
  );
  await app.paymentSettings.saveMethod(
    const PaymentInstrument(
      id: '',
      kind: PaymentKind.debitCard,
      name: 'Synthetic Provider B',
    ),
    generation: generation,
  );
  final card = (await app.checkout.paymentMethods()).singleWhere(
    (m) => m.name == 'Synthetic Provider B',
  );
  await correctionMap(app, zero, method: card.id);
  final mixedProviders = await financeCart(app, product, quantity: 5);
  NonCashTender providerPart(PaymentInstrument method) => NonCashTender(
    NonCashMethod.forKind(method.kind),
    financeMoney(100000),
    instrumentId: method.id,
    instrumentRevision: method.revision,
  ).confirm(mixedProviders.id, mixedProviders.revision, 200000, 200000, 0);
  final combined = await app.checkout.submit(
    mixedProviders.id,
    mixedProviders.revision,
    CheckoutInput(
      cash: true,
      tender: financeMoney(0),
      tenderRaw: '0',
      nonCash: providerPart(method),
      additionalPayments: [providerPart(card)],
    ),
  );
  final combinedItem = (await app.saleReturns.lookup(
    combined.number,
  )).items.single;
  final returnPlan = await app.saleReturns.preview(combined.id, [
    SaleReturnSelection(combinedItem.id, 1, SaleReturnCondition.good),
  ]);
  final providerReturn = await app.saleReturns.post(
    returnPlan,
    operationKey: 'provider-b-return',
    reason: 'Synthetic provider return',
  );
  final providerRefund = await app.saleRefunds.settle(
    providerReturn.id,
    SaleRefundIntent(
      SaleRefundMethod.external,
      instrument: (id: card.id, revision: card.revision),
    ),
    operationKey: 'provider-b-refund',
  );
  final onlyA = (await finance.pendingReceipts(provider)).rows.single;
  final onlyB = (await finance.pendingReceipts(zero)).rows.single;
  expect(onlyA['disputed'], 0);
  expect(onlyB['disputed'], 1);
  expect(await finance.settlementDeductionOptions(provider, now), isEmpty);
  await post(request(100000, 100000, 0, [allocation(onlyA)]));
  await post(
    FinanceSettlementRequest(
      id: correctionId(),
      provider: zero,
      revision: 1,
      destination: alternate,
      at: now,
      zone: 'Asia/Jakarta',
      declared: 100000,
      net: 60000,
      mdr: 0,
      evidence: 'Withheld by Provider B',
      allocations: [allocation(onlyB)],
      deductions: [
        (refund: providerRefund.id.value, feeRevision: null, amount: 40000),
      ],
    ),
  );
  expect((await finance.summary()).unresolvedEvents, 0);

  // A matched existing bank receipt must be corrected through its own source.
  await sale(1, 40000);
  await enableManual(app);
  await finance.saveSettlementFlags(
    FinanceSettlementCapability.matching.bit,
    expected: 0,
    generation: generation,
    proof: await manualProof(app),
  );
  final prior = manualInput(ManualFinanceKind.income, alternate, amount: 40000);
  final manualAttempt = ManualFinanceAttempt.post(prior);
  await finance.prepareManualAttempt(manualAttempt, generation: generation);
  await finance.submitManualAttempt(prior.operation, generation: generation);
  await finance.finishManualAttempt(prior.operation, generation: generation);
  final statement = correctionId(), match = correctionId();
  await finance.recordStatementEvidence(
    id: statement,
    account: alternate,
    at: now,
    amount: 40000,
    reference: 'Receipt already posted',
    note: 'Synthetic bank statement',
    generation: generation,
    proof: await manualProof(app),
  );
  await finance.matchStatement(
    id: match,
    evidence: statement,
    entry: 'manual:${prior.operation}',
    amount: 40000,
    reason: 'This is the same occurrence',
    generation: generation,
    proof: await manualProof(app),
  );
  final pending = (await finance.pendingReceipts(provider)).rows.single;
  final protectedRequest = FinanceSettlementRequest(
    id: correctionId(),
    provider: provider,
    revision: 1,
    destination: alternate,
    at: now,
    zone: 'Asia/Jakarta',
    declared: 40000,
    net: 40000,
    mdr: 0,
    reference: 'Receipt already posted',
    evidence: 'Synthetic bank statement',
    allocations: [allocation(pending)],
  );
  await finance.prepareSettlement(protectedRequest, generation: generation);
  await expectLater(
    finance.submitSettlement(
      protectedRequest.id,
      generation: generation,
      proof: await manualProof(app),
    ),
    throwsA(
      isA<AppError>().having(
        (e) => e.message,
        'message',
        'financePayoutPriorMatched',
      ),
    ),
  );
  final reversal = ManualFinanceAttempt.reverse(
    correctionId(),
    prior.operation,
    'Correct original misclassified payout',
  );
  await finance.reopenStatementMatch(
    match,
    reason: 'Review the existing payout before correcting it',
    generation: generation,
    proof: await manualProof(app),
  );
  await expectLater(
    finance.submitSettlement(
      protectedRequest.id,
      generation: generation,
      proof: await manualProof(app),
    ),
    throwsA(
      isA<AppError>().having(
        (e) => e.message,
        'message',
        'financePayoutPriorMatched',
      ),
    ),
  );
  await finance.prepareManualAttempt(reversal, generation: generation);
  await finance.submitManualAttempt(
    reversal.id,
    generation: generation,
    proof: await manualProof(app),
  );
  await finance.finishManualAttempt(reversal.id, generation: generation);
  await post(protectedRequest);
  expect(
    (await finance.summary()).balance[alternate],
    financeMicros(gross + 349000),
  );
  expect((await finance.summary()).balance['otherIncome'], financeMicros(0));

  await finance.saveSettlementFlags(
    FinanceSettlementCapability.balance.bit,
    expected: FinanceSettlementCapability.matching.bit,
    generation: generation,
    proof: await manualProof(app),
  );
  final manual = await finance.previewReconciliation(drawer, now);
  expect(manual.recorded, financeMicros(10000));
  expect(manual.physicalActual, isNull);
  await finance.saveReconciliation(
    correctionId(),
    manual,
    actual: 5000,
    proof: await manualProof(app),
  );
  final drawerContext = await app.cashDrawer.context();
  await app.management.reauthenticate(correctionPin, 'security');
  await app.cashDrawer.configure(
    CashDrawerMode.audit,
    drawerContext.storePolicy.revision,
  );
  final currency = CurrencyPolicy.forCode('IDR');
  await app.cashDrawer.open(
    operationKey: correctionId(),
    opening: CashPieces(currency, {10000: 1}),
    expected: await app.cashDrawer.context(),
    reason: 'Synthetic opening count',
  );
  final session = (await app.cashDrawer.context()).session!;
  await app.cashDrawer.close(
    session: session.id,
    revision: session.balance.revision,
    operationKey: correctionId(),
    observed: CashPieces(currency, {5000: 1}),
    reason: 'Synthetic observed gap',
  );
  final eventCount = await db.read(
    (sql) => sql.rawQuery('SELECT COUNT(*) FROM cash_drawer_events'),
  );
  final actual = await finance.previewReconciliation(
    drawer,
    now,
    drawerSession: session.id.value,
  );
  expect(actual.physicalExpected, 10000);
  expect(actual.physicalActual, 5000);
  await finance.saveReconciliation(
    correctionId(),
    actual,
    actual: 5000,
    proof: await manualProof(app),
  );
  await expectLater(
    finance.previewReconciliation(bank, now, drawerSession: session.id.value),
    throwsA(isA<AppError>()),
  );
  expect(
    await db.read(
      (sql) => sql.rawQuery('SELECT COUNT(*) FROM cash_drawer_events'),
    ),
    eventCount,
  );
  await correctionMap(app, alternate, method: 'transfer');
  final refundedSale = await sale(3, 120000);
  final refundedLine = (await app.saleReturns.lookup(
    refundedSale.number,
  )).items.single;
  Future<void> refundTo(SaleRefundIntent intent, String key) async {
    final preview = await app.saleReturns.preview(refundedSale.id, [
      SaleReturnSelection(refundedLine.id, 1, SaleReturnCondition.good),
    ]);
    final returned = await app.saleReturns.post(
      preview,
      operationKey: '$key-return',
      reason: 'Synthetic refund provenance',
    );
    await app.saleRefunds.settle(returned.id, intent, operationKey: key);
  }

  final beforeTransfer = await finance.summary();
  await refundTo(
    const SaleRefundIntent(SaleRefundMethod.transfer),
    'proved-bank-refund',
  );
  final afterTransfer = await finance.summary();
  expect(
    afterTransfer.balance[alternate],
    beforeTransfer.balance[alternate]! - financeMicros(40000),
  );
  var remainingLot = (await finance.pendingReceipts(provider)).rows.single;
  expect(remainingLot['disputed'], 0);
  expect(remainingLot['remaining'], 120000);
  await post(request(60000, 60000, 0, [allocation(remainingLot, 60000)]));
  await refundTo(
    const SaleRefundIntent(SaleRefundMethod.external),
    'ambiguous-external-refund',
  );
  remainingLot = (await finance.pendingReceipts(provider)).rows.single;
  expect(remainingLot['remaining'], 60000);
  expect(remainingLot['disputed'], 1);
  final ambiguous = request(60000, 60000, 0, [allocation(remainingLot)]);
  await finance.prepareSettlement(ambiguous, generation: generation);
  await expectLater(
    finance.submitSettlement(
      ambiguous.id,
      generation: generation,
      proof: await manualProof(app),
    ),
    throwsA(isA<Exception>()),
  );
  await finance.finishSettlement(
    ambiguous.id,
    generation: generation,
    discard: true,
  );
  expect((await finance.summary()).unresolvedEvents, 1);
  await db.read(FinanceValidation.validate);
  return {
    'batchAllocations': batch.eligible.length,
    'rangeMicroseconds': rangeTimer.elapsedMicroseconds,
    'prepareAuthorizePostAcknowledgeMicroseconds':
        commitTimer.elapsedMicroseconds,
    'gross': gross,
    'startupOpening': true,
    'provedCashRefundDidNotBlockQris': true,
    'flagsDisabled': true,
    'archivedDefaultPreserved': true,
    'unsupportedGrossRejected': true,
    'drawerObservationOnOff': true,
    'independentProviderRefund': true,
    'matchedPriorPayoutCorrectedOnce': true,
    'bankRefundDidNotBlockProvider': true,
    'ambiguousRefundStayedDisputed': true,
  };
}
