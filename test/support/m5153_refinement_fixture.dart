import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cashier/application/sale_refund_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/business_report_text.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';

import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';
import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';

final refinementDay = CalendarDate('2026-12-25');
final refinementPeriod = (first: refinementDay, last: refinementDay);

void checkReport(Object? actual, Object? expected, String label) {
  if (actual != expected) {
    throw StateError('$label expected $expected, got $actual');
  }
}

/// Keeps the mixed-balance day distinct from the later provider and category
/// facts. Both portions use production write paths.
Future<({String bank, String drawer, String zero})> seedReportRefinement(
  AppServices app,
  void Function(DateTime) time, {
  bool paginate = false,
}) async {
  time(DateTime.utc(2026, 12, 23, 12));
  final finance = app.finance;
  final generation = app.database.generation;
  await app.management.configure(
    'SYNTHETIC REPORT REFINEMENT',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final bank = await correctionAccount(app, 'Fixture bank', 'bank');
  final drawer = await correctionAccount(app, 'Unknown drawer', 'drawer');
  final zero = await correctionAccount(app, 'Zero wallet', 'wallet');
  final provider = await correctionAccount(app, 'Fixture provider', 'pending');
  await correctionMap(app, drawer);
  await correctionMap(app, provider, method: 'qris');
  await correctionActivate(app, {
    bank: 1000000,
    drawer: null,
    zero: 0,
    provider: 50000,
  });
  final product = await correctionProduct(app);
  time(DateTime.utc(2026, 12, 23, 17, 1));
  await correctionSale(app, product);
  final simple = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  final shown = BusinessReportText(
    AppLocalizationsId(),
    app.management.clock,
    simple,
  );
  checkReport(simple.flags, 0, 'Simple options');
  checkReport(shown.shownBalances.length, 3, 'Simple overview breakdown');
  checkReport(
    businessValue(simple, BusinessMetric.pending),
    financeMicros(50000),
    'Separate pending',
  );
  final policy = await finance.businessReportPolicy();
  await finance.saveBusinessReportPolicy(
    7,
    expected: policy,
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
  await finance.saveSettlementFlags(
    127,
    expected: await finance.settlementFlags(),
    generation: generation,
    proof: await manualProof(app),
  );
  await enableManual(app);
  time(DateTime.utc(2026, 12, 24, 17, 1));
  final cart = await financeCart(app, product);
  final method = (await app.checkout.paymentMethods()).singleWhere(
    (m) => m.id == 'qris',
  );
  final sale = await app.checkout.submit(
    cart.id,
    cart.revision,
    CheckoutInput(
      cash: true,
      tender: financeMoney(0),
      tenderRaw: '0',
      nonCash: NonCashTender(
        NonCashMethod.forKind(method.kind),
        financeMoney(100000),
        instrumentId: method.id,
        instrumentRevision: method.revision,
      ).confirm(cart.id, cart.revision, 100000, 100000, 0),
    ),
  );
  final lot = (await finance.pendingReceipts(
    provider,
  )).rows.singleWhere((r) => r['entry_id'] == 'sale:${sale.id.value}');
  final payout = FinanceSettlementRequest(
    id: correctionId(),
    provider: provider,
    revision: 1,
    destination: bank,
    at: app.management.clock.milliseconds,
    zone: 'Asia/Jakarta',
    declared: 100000,
    net: 93000,
    mdr: 7000,
    evidence: 'Synthetic statement',
    allocations: [
      (
        entry: lot['entry_id'] as String,
        leg: lot['leg'] as String,
        amount: 100000,
        remaining: 100000,
      ),
    ],
  );
  await finance.prepareSettlement(payout, generation: generation);
  await finance.submitSettlement(
    payout.id,
    generation: generation,
    proof: await manualProof(app),
  );
  await finance.finishSettlement(
    payout.id,
    generation: generation,
    discard: false,
  );
  final item = (await app.saleReturns.lookup(sale.number)).items.single;
  final preview = await app.saleReturns.preview(sale.id, [
    SaleReturnSelection(item.id, 1, SaleReturnCondition.good),
  ]);
  final returned = await app.saleReturns.post(
    preview,
    operationKey: correctionId(),
    reason: 'Synthetic return',
  );
  final refund = await app.saleRefunds.settle(
    returned.id,
    SaleRefundIntent(
      SaleRefundMethod.external,
      instrument: (id: method.id, revision: method.revision),
    ),
    operationKey: correctionId(),
  );
  for (final (revision, amount) in [(0, 3000), (1, 2000)]) {
    await app.management.reauthenticate(
      correctionPin,
      SaleRefundService.feePurpose,
    );
    await app.saleRefunds.recordFee(
      refund.id,
      financeMoney(amount),
      expectedRevision: revision,
      expectedGeneration: generation,
      operationKey: correctionId(),
      reason: 'Synthetic fee revision',
      proof: app.management.claimFresh(SaleRefundService.feePurpose),
    );
  }
  if (paginate) {
    await finance.saveManualCategory(
      generation: generation,
      kind: ManualFinanceKind.income,
      name: 'Historic category',
      archived: false,
    );
    final category = (await finance.manualCategories()).singleWhere(
      (r) => r['name'] == 'Historic category',
    );
    final id = category['id'] as String;
    final original = correctionId();
    for (var i = 0; i < 26; i++) {
      await finance.postManual(
        manualInput(
          ManualFinanceKind.income,
          bank,
          category: id,
          operation: i == 0 ? original : null,
          amount: 1000,
        ),
        generation: generation,
      );
    }
    await finance.saveManualCategory(
      generation: generation,
      kind: ManualFinanceKind.income,
      id: id,
      name: 'Renamed category',
      archived: false,
      revision: category['revision'] as int,
    );
    await finance.postManual(
      manualInput(ManualFinanceKind.income, bank, category: id, amount: 9000),
      generation: generation,
    );
    await finance.reverseManual(
      id: original,
      operation: correctionId(),
      reason: 'Synthetic reversal',
      generation: generation,
      proof: await manualProof(app),
    );
  }
  return (bank: bank, drawer: drawer, zero: zero);
}

Future<void> verifyRefinement(
  AppServices app,
  ({String bank, String drawer, String zero}) ids,
) async {
  final finance = app.finance;
  final income = await finance.businessReport(
    BusinessReport.income,
    refinementPeriod,
  );
  final groups = income.groups.where((g) => g.metric == BusinessMetric.fee);
  checkReport(groups.length, 2, 'Provider fee groups');
  final unfiltered = await finance.businessDetails(income, BusinessMetric.fee);
  BigInt sum(Iterable<BusinessDetail> rows) =>
      rows.fold(BigInt.zero, (a, b) => a + b.micros!);
  checkReport(
    sum(unfiltered.rows),
    financeMicros(9000),
    'Unfiltered fee detail',
  );
  for (final g in groups) {
    final details = await finance.businessDetails(income, g.metric, group: g);
    checkReport(details.rows.length, g.count, 'Exact group count');
    checkReport(sum(details.rows), g.micros, 'Exact group subtotal');
    checkReport(
      details.rows.every(
        (r) => r.account == g.account && r.category == g.category,
      ),
      true,
      'Exact group keys',
    );
    checkReport(
      g.micros,
      financeMicros(g.account == ids.bank ? 7000 : 2000),
      'Bank or unassigned fee',
    );
    if (g.account == null) {
      checkReport(
        details.rows.any((r) => r.micros == financeMicros(-1000)),
        true,
        'Signed refund fee revision',
      );
    }
  }
  final historical = income.groups
      .where((g) => g.name == 'Historic category')
      .firstOrNull;
  if (historical != null) {
    final first = await finance.businessDetails(
      income,
      historical.metric,
      group: historical,
    );
    final next = await finance.businessDetails(
      income,
      historical.metric,
      group: historical,
      after: first.next!,
    );
    final detail = [...first.rows, ...next.rows];
    checkReport(first.rows.length, 25, 'Keyset first page');
    checkReport(
      detail.map((r) => r.cursor).toSet().length,
      27,
      'Distinct historical keys',
    );
    checkReport(
      detail.every((r) => r.categoryName == historical.name),
      true,
      'Historic name boundary',
    );
    checkReport(
      sum(detail),
      financeMicros(25000),
      'Signed historical subtotal',
    );
  }
  for (final report in [
    BusinessReport.overview,
    BusinessReport.cash,
    BusinessReport.position,
  ]) {
    final snapshot = await finance.businessReport(report, businessPeriod);
    final text = BusinessReportText(
      AppLocalizationsId(),
      app.management.clock,
      snapshot,
    );
    final row = snapshot.rows.singleWhere(
      (r) => r.metric == BusinessMetric.funds,
    );
    checkReport(row.micros, financeMicros(1000000), 'Known closing subtotal');
    checkReport(row.state, BusinessValueState.partial, 'Funds coverage');
    final drawer = text.shownBalances.singleWhere((b) => b.key == ids.drawer);
    checkReport(
      text
          .balanceComponents(drawer)
          .singleWhere((c) => c.field == 'closing')
          .micros,
      null,
      'Unknown drawer closing',
    );
    checkReport(
      text
          .balanceComponents(drawer)
          .singleWhere((c) => c.field == 'net_movement')
          .micros,
      financeMicros(100000),
      'Drawer period movement',
    );
    final wallet = text.shownBalances.singleWhere((b) => b.key == ids.zero);
    checkReport(
      text
          .balanceComponents(wallet)
          .singleWhere((c) => c.field == 'closing')
          .micros,
      BigInt.zero,
      'Explicit zero',
    );
    if (report == BusinessReport.cash) {
      final aggregate = text.aggregateFunds!;
      checkReport(
        text
            .balanceComponents(aggregate)
            .singleWhere((c) => c.field == 'opening')
            .state,
        BusinessValueState.partial,
        'Partial opening state',
      );
      checkReport(
        aggregate.opening,
        financeMicros(1000000),
        'Known opening subtotal',
      );
      checkReport(
        aggregate.closing,
        financeMicros(1000000),
        'Aggregate known closing subtotal',
      );
      checkReport(
        aggregate.inflow - aggregate.outflow,
        financeMicros(100000),
        'Cash period movement',
      );
      final detail = await finance.businessDetails(
        snapshot,
        BusinessMetric.netMovement,
      );
      checkReport(
        sum(detail.rows),
        financeMicros(100000),
        'Cash period movement drill-down',
      );
    }
  }
}
