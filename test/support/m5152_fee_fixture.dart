import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/cashier/application/sale_refund_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';

import 'm5151_manual_fixture.dart';
import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';

/// Replay real refund-source and revised clearing scenarios on each SQL driver.
Future<int> exerciseSettlementFees(AppServices app) async {
  final db = app.database;
  final finance = app.finance;
  final generation = db.generation;
  await app.management.configure(
    'Synthetic batch',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final provider = await correctionAccount(app, 'Provider', 'pending');
  final bank = await correctionAccount(app, 'Bank', 'bank');
  await correctionMap(app, provider, method: 'qris');
  await correctionActivate(app, {provider: 0, bank: 0});
  await finance.saveSettlementFlags(
    127,
    expected: await finance.settlementFlags(),
    generation: generation,
    proof: await manualProof(app),
  );
  await finance.saveSettlementProvider(
    provider,
    bank,
    revision: 0,
    generation: generation,
    proof: await manualProof(app),
  );
  final item = await app.inventory.create(
    ProductInput(name: 'Synthetic item', sellingPrice: financeMoney(250000)),
    initialQuantity: 46,
    unitCost: CostAmount.fromMoney(financeMoney(50000)),
  );
  final method = (await app.checkout.paymentMethods()).singleWhere(
    (m) => m.id == 'qris',
  );
  Future<SaleReceipt> checkout(int quantity) async {
    final cart = await financeCart(app, item, quantity: quantity);
    final amount = 250000 * quantity;
    final tender = NonCashTender(
      NonCashMethod.qris,
      financeMoney(amount),
      instrumentId: method.id,
      instrumentRevision: method.revision,
    ).confirm(cart.id, cart.revision, amount, amount, 0);
    return app.checkout.submit(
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

  final checkoutTiming = Stopwatch()..start();
  for (var index = 0; index < 4; index++) {
    await checkout(1);
  }
  checkoutTiming.stop();
  final at = app.management.clock.milliseconds;
  final lotRows = (await finance.pendingReceipts(provider, limit: 2)).rows;
  expect(lotRows, hasLength(2));
  final next = (await finance.pendingReceipts(provider, limit: 2)).next;
  expect(
    (await finance.pendingReceipts(provider, after: next, limit: 2)).rows,
    hasLength(2),
  );
  final lots = (await finance.pendingReceipts(provider)).rows;
  SettlementAllocation allocation(Map<String, Object?> row, int amount) => (
    entry: row['entry_id'] as String,
    leg: row['leg'] as String,
    amount: amount,
    remaining: row['remaining'] as int,
  );
  Future<String> payout(
    int gross,
    int net,
    int fee,
    List<SettlementAllocation> allocations, {
    List<SettlementDeduction> deductions = const [],
  }) async {
    final req = FinanceSettlementRequest(
      id: correctionId(),
      provider: provider,
      revision: 1,
      destination: bank,
      at: at,
      zone: 'Asia/Jakarta',
      declared: gross,
      net: net,
      mdr: fee,
      evidence: 'Synthetic batch statement',
      allocations: allocations,
      deductions: deductions,
    );
    await finance.prepareSettlement(req, generation: generation);
    await finance.submitSettlement(
      req.id,
      generation: generation,
      proof: await manualProof(app),
    );
    await finance.finishSettlement(
      req.id,
      generation: generation,
      discard: false,
    );
    return req.id;
  }

  Future<void> undo(String original) async {
    final req = FinanceSettlementRequest.reverse(
      id: correctionId(),
      original: original,
      evidence: 'Synthetic correction',
    );
    await finance.prepareSettlement(req, generation: generation);
    await finance.submitSettlement(
      req.id,
      generation: generation,
      proof: await manualProof(app),
    );
    await finance.finishSettlement(
      req.id,
      generation: generation,
      discard: false,
    );
  }

  await payout(600000, 595800, 4200, [
    allocation(lots[0], 250000),
    allocation(lots[1], 250000),
    allocation(lots[2], 100000),
  ]);
  final remaining = (await finance.pendingReceipts(provider)).rows;
  expect(
    remaining.fold(0, (sum, row) => sum + (row['remaining'] as int)),
    400000,
  );
  await payout(400000, 397200, 2800, [
    for (final row in remaining) allocation(row, row['remaining'] as int),
  ]);
  expect((await finance.summary()).balance[bank], financeMicros(993000));
  final sale = await checkout(4);
  final line = (await app.saleReturns.lookup(sale.number)).items.single;
  final preview = await app.saleReturns.preview(sale.id, [
    SaleReturnSelection(line.id, 2, SaleReturnCondition.good),
  ]);
  final returned = await app.saleReturns.post(
    preview,
    operationKey: 'synthetic-return',
    reason: 'Synthetic return',
  );
  final refund = await app.saleRefunds.settle(
    returned.id,
    SaleRefundIntent(
      SaleRefundMethod.external,
      instrument: (id: method.id, revision: method.revision),
    ),
    operationKey: 'synthetic-refund',
  );
  await app.management.reauthenticate(
    correctionPin,
    SaleRefundService.feePurpose,
  );
  await app.saleRefunds.recordFee(
    refund.id,
    financeMoney(1000),
    expectedRevision: 0,
    expectedGeneration: generation,
    operationKey: 'synthetic-refund-fee',
    reason: 'Synthetic confirmed fee',
    proof: app.management.claimFresh(SaleRefundService.feePurpose),
  );
  expect(await finance.settlementDeductionOptions(provider, at), hasLength(2));
  final lot = (await finance.pendingReceipts(provider)).rows.single;
  expect(lot['disputed'], 1);
  final progressive = finance.settlementRefinementEnabled;
  if (progressive) {
    await payout(
      400000,
      200000,
      0,
      [allocation(lot, 400000)],
      deductions: [
        (refund: refund.id.value, feeRevision: null, amount: 200000),
      ],
    );
    final outstanding = (await finance.settlementDeductionOptions(
      provider,
      at,
    )).singleWhere((row) => row['kind'] == 'refund');
    expect(outstanding['amount'], 300000);
    expect((await finance.summary()).unassignedMovement, financeMicros(300000));
    expect(
      (await finance.pendingReceipts(provider)).rows.single['disputed'],
      1,
    );
    final remainingLot = (await finance.pendingReceipts(provider)).rows.single;
    final excessive = FinanceSettlementRequest(
      id: correctionId(),
      provider: provider,
      revision: 1,
      destination: bank,
      at: at,
      zone: 'Asia/Jakarta',
      declared: 600000,
      net: 299999,
      mdr: 0,
      evidence: 'Excess withholding fixture',
      allocations: [allocation(remainingLot, 600000)],
      deductions: [
        (refund: refund.id.value, feeRevision: null, amount: 300001),
      ],
    );
    await finance.prepareSettlement(excessive, generation: generation);
    await expectLater(
      finance.submitSettlement(
        excessive.id,
        generation: generation,
        proof: await manualProof(app),
      ),
      throwsA(isA<AppError>()),
    );
    await finance.finishSettlement(
      excessive.id,
      generation: generation,
      discard: true,
    );
    Future<String> finishRefund() async => payout(
      600000,
      292000,
      7000,
      [
        allocation(
          (await finance.pendingReceipts(provider)).rows.single,
          600000,
        ),
      ],
      deductions: [
        (refund: refund.id.value, feeRevision: null, amount: 300000),
        (refund: refund.id.value, feeRevision: 1, amount: 1000),
      ],
    );
    final second = await finishRefund();
    expect((await finance.summary()).unassignedMovement, BigInt.zero);
    await undo(second);
    expect((await finance.summary()).unassignedMovement, financeMicros(300000));
    await finishRefund();
    expect(
      await db.read((sql) => sql.query('sale_return_refunds')),
      hasLength(1),
    );
  } else {
    await payout(
      1000000,
      492000,
      7000,
      [allocation(lot, 1000000)],
      deductions: [
        (refund: refund.id.value, feeRevision: null, amount: 500000),
        (refund: refund.id.value, feeRevision: 1, amount: 1000),
      ],
    );
  }
  final summary = await finance.summary();
  expect(summary.balance[bank], financeMicros(1485000));
  expect(summary.balance['providerCost'], financeMicros(15000));
  expect(summary.balance['providerClearing'], financeMicros(0));
  expect(summary.balance['unassigned'], financeMicros(0));
  expect(summary.unresolvedEvents, 0);
  expect(await finance.settlementDeductionOptions(provider, at), isEmpty);
  Future<void> fee(EntityId id, int revision, int? amount) async {
    await app.management.reauthenticate(
      correctionPin,
      SaleRefundService.feePurpose,
    );
    await app.saleRefunds.recordFee(
      id,
      amount == null ? null : financeMoney(amount),
      expectedRevision: revision,
      expectedGeneration: generation,
      operationKey: correctionId(),
      reason: 'Synthetic revision evidence',
      proof: app.management.claimFresh(SaleRefundService.feePurpose),
    );
  }

  await fee(refund.id, 1, 1500);
  expect(
    (await finance.settlementDeductionOptions(provider, at)).single['amount'],
    500,
  );
  await checkout(1);
  final later = (await finance.pendingReceipts(provider)).rows.single;
  await payout(
    250000,
    249500,
    0,
    [allocation(later, 250000)],
    deductions: [(refund: refund.id.value, feeRevision: 2, amount: 500)],
  );
  expect(
    (await finance.summary()).balance['providerCost'],
    financeMicros(15500),
  );
  expect(
    (await finance.summary()).balance['providerClearing'],
    financeMicros(0),
  );
  await fee(refund.id, 2, 1100);
  var revised = (await finance.settlementFeePositions(provider)).single;
  expect((revised['deducted'] as int) - (revised['confirmed'] as int), 400);
  expect((await finance.summary()).balance[bank], financeMicros(1734500));
  final laterReturn = await app.saleReturns.preview(sale.id, [
    SaleReturnSelection(line.id, 1, SaleReturnCondition.good),
  ]);
  final secondReturn = await app.saleReturns.post(
    laterReturn,
    operationKey: 'synthetic-return-2',
    reason: 'Synthetic second return',
  );
  final secondRefund = await app.saleRefunds.settle(
    secondReturn.id,
    SaleRefundIntent(
      SaleRefundMethod.external,
      instrument: (id: method.id, revision: method.revision),
    ),
    operationKey: 'synthetic-refund-2',
  );
  await fee(secondRefund.id, 0, 800);
  final beforeOffset = await finance.summary();
  final offsetId = correctionId();
  for (var retry = 0; retry < 2; retry++) {
    await finance.offsetProviderFee(
      id: offsetId,
      provider: provider,
      credit: refund.id.value,
      creditRevision: 3,
      payable: secondRefund.id.value,
      payableRevision: 1,
      amount: 400,
      evidence: 'Provider statement offsets credit',
      generation: generation,
      proof: await manualProof(app),
    );
  }
  final afterOffset = await finance.summary();
  expect(afterOffset.balance, beforeOffset.balance);
  revised = (await finance.settlementFeePositions(
    provider,
  )).singleWhere((row) => row['refund_id'] == refund.id.value);
  expect(revised['offset_delta'], 400);
  final secondFee = (await finance.settlementDeductionOptions(
    provider,
    at,
  )).singleWhere((row) => row['kind'] == 'observedFee');
  expect(secondFee['amount'], 400);
  await fee(refund.id, 3, 0);
  revised = (await finance.settlementFeePositions(
    provider,
  )).singleWhere((row) => row['refund_id'] == refund.id.value);
  expect(revised['confirmed'], 0);
  expect(revised['deducted'], 1500);
  expect(revised['offset_delta'], 400);
  final zeroFee = await finance.summary();
  expect(zeroFee.balance[bank], beforeOffset.balance[bank]);
  await fee(refund.id, 4, null);
  revised = (await finance.settlementFeePositions(
    provider,
  )).singleWhere((row) => row['refund_id'] == refund.id.value);
  expect(revised['confirmed'], isNull);
  expect(revised['deducted'], 1500);
  expect(revised['offset_delta'], 400);
  final withdrawn = await finance.summary();
  expect(withdrawn.balance, zeroFee.balance);
  expect(withdrawn.unresolvedEvents, 1);
  await checkout(2);
  final laterLot = (await finance.pendingReceipts(provider)).rows.single;
  final dependentPayout = await payout(
    500000,
    249600,
    0,
    [allocation(laterLot, 500000)],
    deductions: [
      (refund: secondRefund.id.value, feeRevision: null, amount: 250000),
      (refund: secondRefund.id.value, feeRevision: 1, amount: 400),
    ],
  );
  final afterRefund = await finance.summary();
  expect(afterRefund.unresolvedEvents, 0);
  expect(afterRefund.balance['unassigned'], financeMicros(0));
  expect(
    afterRefund.balance['providerCost'],
    withdrawn.balance['providerCost'],
  );
  expect(afterRefund.balance[bank], financeMicros(1984100));
  expect(await finance.settlementDeductionOptions(provider, at), isEmpty);
  if (progressive) {
    final reversal = correctionId();
    Future<void> reverseOffset(
      String id, {
      String? account,
      int revision = 5,
    }) async {
      await finance.reverseProviderFeeOffset(
        id: id,
        provider: account ?? provider,
        original: offsetId,
        creditRevision: revision,
        payableRevision: 1,
        reason: 'Correct synthetic offset',
        generation: generation,
        proof: await manualProof(app),
      );
    }

    await expectLater(
      reverseOffset(reversal),
      throwsA(
        isA<AppError>().having(
          (error) => error.message,
          'message',
          'financePayoutDependent',
        ),
      ),
    );
    await undo(dependentPayout);
    await fee(refund.id, 5, 1100);
    await expectLater(
      reverseOffset(reversal, revision: 5),
      throwsA(isA<AppError>()),
    );
    await expectLater(
      reverseOffset(reversal, account: bank, revision: 6),
      throwsA(isA<AppError>()),
    );
    final balances = (await finance.summary()).balance;
    await reverseOffset(reversal, revision: 6);
    await reverseOffset(reversal, revision: 6);
    await expectLater(
      reverseOffset(correctionId(), revision: 6),
      throwsA(isA<AppError>()),
    );
    final fees = await finance.settlementFeePositions(provider);
    final credit = fees.singleWhere(
      (row) => row['refund_id'] == refund.id.value,
    );
    expect((credit['deducted'] as int) - (credit['confirmed'] as int), 400);
    expect(credit['offset_delta'], 0);
    expect(
      (await finance.settlementFeePositions(
        provider,
        status: ProviderFeeStatus.payable,
      )).single['confirmed'],
      800,
    );
    expect(
      (await finance.providerFeeOffsets(provider)).single['reversal_reason'],
      'Correct synthetic offset',
    );
    expect((await finance.summary()).balance, balances);
    final many = await checkout(30);
    final item = (await app.saleReturns.lookup(many.number)).items.single;
    for (var index = 0; index < 30; index++) {
      final next = await app.saleReturns.preview(many.id, [
        SaleReturnSelection(item.id, 1, SaleReturnCondition.good),
      ]);
      final returned = await app.saleReturns.post(
        next,
        operationKey: correctionId(),
        reason: 'Synthetic older fee position coverage',
      );
      final entry = await app.saleRefunds.settle(
        returned.id,
        SaleRefundIntent(
          SaleRefundMethod.external,
          instrument: (id: method.id, revision: method.revision),
        ),
        operationKey: correctionId(),
      );
      await fee(entry.id, 0, 0);
    }
    final page = await finance.settlementFeePositions(provider);
    expect(page, hasLength(25));
    final secondPage = await finance.settlementFeePositions(
      provider,
      before: (
        at: page.last['source_at'] as int,
        id: page.last['refund_id'] as String,
      ),
    );
    expect(secondPage, hasLength(7));
    expect({
      for (final row in [...page, ...secondPage]) row['refund_id'],
    }, hasLength(32));
    expect(
      (await finance.settlementFeePositions(
        provider,
        status: ProviderFeeStatus.recoverable,
      )).single['refund_id'],
      refund.id.value,
    );
  }
  await db.read(FinanceValidation.validate);
  return checkoutTiming.elapsedMilliseconds;
}
