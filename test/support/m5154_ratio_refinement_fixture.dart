import 'package:flutter_test/flutter_test.dart'
    show Matcher, StringDescription, contains, equals, isNull;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/business_analytics_text.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';
import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';
import 'm5154_analytics_fixture.dart';

/// The Chromium entrypoint runs outside a flutter_test test zone.
void _check(Object? actual, Object? expected) {
  final matcher = expected is Matcher ? expected : equals(expected);
  final state = <Object?, Object?>{};
  if (!matcher.matches(actual, state)) {
    final description = matcher.describe(StringDescription());
    throw StateError('Expected $description, got $actual');
  }
}

Future<
  ({
    AnalyticsSnapshot expense,
    AnalyticsSnapshot fee,
    AnalyticsSnapshot profit,
    AnalyticsSnapshot credit,
    String before,
    Map<String, int> timings,
  })
>
exerciseRatioRefinement(AppServices app, void Function(DateTime) time) async {
  final seed = await seedBusinessReports(app, time);
  await enableFixtureAnalytics(app);
  final finance = app.finance;
  final generation = app.database.generation;
  Future<AnalyticsSnapshot> snapshot(
    AnalyticsView view,
    int first, [
    int? last,
  ]) => finance.analytics(
    view,
    date: AnalyticsDate.custom,
    custom: analyticsFixturePeriod(first, last),
  );
  void day(int day) => time(DateTime.utc(2026, 12, day, 2));
  Future<void> expense(int amount, {String? category, String? operation}) =>
      finance.postManual(
        manualInput(
          ManualFinanceKind.expense,
          seed.bank,
          amount: amount,
          category: category,
          operation: operation,
        ),
        generation: generation,
      );
  Future<String> category(String name) async {
    await finance.saveManualCategory(
      generation: generation,
      kind: ManualFinanceKind.expense,
      name: name,
      archived: false,
    );
    return (await finance.manualCategories()).singleWhere(
          (r) => r['name'] == name,
        )['id']
        as String;
  }

  day(24);
  final priorOnly = await category('Only prior category');
  final signed = await category('Signed category');
  final reversed = correctionId();
  await expense(20000, category: priorOnly);
  await expense(30000, category: signed, operation: reversed);
  day(25);
  final currentOnly = await category('Only current category');
  await expense(125000);
  await expense(40000, category: currentOnly);
  await finance.reverseManual(
    id: reversed,
    operation: correctionId(),
    reason: 'Synthetic signed expense',
    generation: generation,
    proof: await manualProof(app),
  );

  final tax = TaxSettings(app.paymentSettings);
  final config = await tax.load()
    ..enabled = true
    ..pkp = PkpStatus.pkp
    ..fallback = 'fixture-tax'
    ..admin = 'outside'
    ..inclusive = false;
  config.rules.add(
    const TaxRule('fixture-tax', 'Synthetic tax', TaxKind.custom, 1000),
  );
  await tax.confirm(config, {}, (await tax.preview(config, {})).proof);
  final taxed = await app.inventory.create(
    ProductInput(
      name: 'Synthetic taxable goods',
      sellingPrice: financeMoney(100000),
    ),
    initialQuantity: 4,
    unitCost: CostAmount.fromMoney(financeMoney(50000)),
  );
  Future<SaleReceipt> creditSale({required bool mixed}) async {
    final cart = await financeCart(app, taxed);
    _check(cart.total.amountMinor, 110000);
    return app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        mode: mixed ? PaymentMode.partial : PaymentMode.debt,
        cash: mixed,
        paid: mixed ? financeMoney(55000) : null,
        tender: mixed ? financeMoney(55000) : null,
        tenderRaw: mixed ? '55000' : '',
        taxReview: cart.tax!.review,
        customer: CustomerChoice(id: seed.member),
      ),
    );
  }

  final sold = await creditSale(mixed: false);
  day(26);
  final mixed = await creditSale(mixed: true);
  await app.receivables.record(
    await app.receivables.preview(seed.member, financeMoney(20000)),
    cash: drawerCash,
  );
  day(27);
  final returned = (await app.saleReturns.lookup(mixed.number)).items.single;
  await app.saleReturns.post(
    await app.saleReturns.preview(mixed.id, [
      SaleReturnSelection(returned.id, 1, SaleReturnCondition.good),
    ]),
    operationKey: correctionId(),
    reason: 'Synthetic taxable sale return',
  );
  day(28);
  await app.corrections.cancelSale(
    sold.id,
    operationKey: correctionId(),
    reason: 'Synthetic taxable sale void',
    goodsReturned: true,
    moneyHandled: true,
    cash: drawerCash,
  );
  final disabled = await tax.load()
    ..enabled = false;
  await tax.confirm(disabled, {}, (await tax.preview(disabled, {})).proof);

  final product = await app.inventory.create(
    ProductInput(
      name: 'Provider receipt goods',
      sellingPrice: financeMoney(1000000),
    ),
    initialQuantity: 3,
    unitCost: CostAmount.fromMoney(financeMoney(500000)),
  );
  final payment = (await app.checkout.paymentMethods()).singleWhere(
    (m) => m.id == 'qris',
  );
  Future<void> submit(FinanceSettlementRequest payout) async {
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
  }

  final payoutIds = <String>[];
  for (final (date, fee) in <(int, int?)>[(28, 7000), (29, 0), (30, null)]) {
    day(date);
    final cart = await financeCart(app, product);
    final sale = await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        cash: true,
        tender: financeMoney(0),
        tenderRaw: '0',
        nonCash: NonCashTender(
          NonCashMethod.forKind(payment.kind),
          financeMoney(1000000),
          instrumentId: payment.id,
          instrumentRevision: payment.revision,
        ).confirm(cart.id, cart.revision, 1000000, 1000000, 0),
      ),
    );
    final lot = (await finance.pendingReceipts(
      seed.provider,
    )).rows.singleWhere((row) => row['entry_id'] == 'sale:${sale.id.value}');
    final id = correctionId();
    payoutIds.add(id);
    final bankBefore = (await finance.summary()).balance[seed.bank]!;
    await submit(
      FinanceSettlementRequest(
        id: id,
        provider: seed.provider,
        revision: 1,
        destination: seed.bank,
        at: app.management.clock.milliseconds,
        zone: 'Asia/Jakarta',
        declared: 1000000,
        net: 1000000 - (fee ?? 0),
        mdr: fee,
        evidence: 'Synthetic attributed payout',
        allocations: [
          (
            entry: lot['entry_id'] as String,
            leg: lot['leg'] as String,
            amount: 1000000,
            remaining: 1000000,
          ),
        ],
      ),
    );
    final bankAfter = (await finance.summary()).balance[seed.bank]!;
    _check(bankAfter - bankBefore, financeMicros(1000000 - (fee ?? 0)));
  }
  day(31);
  await submit(
    FinanceSettlementRequest.reverse(
      id: correctionId(),
      original: payoutIds.first,
      evidence: 'Synthetic payout reversal',
    ),
  );
  time(DateTime.utc(2027, 1, 2, 2));
  final before = await businessFacts(app);
  final stopwatch = Stopwatch()..start();
  final credit = await snapshot(AnalyticsView.cash, 25);
  final timings = {'creditMs': stopwatch.elapsedMilliseconds};
  _check(credit.creditShare, (
    credit: financeMicros(110000),
    gross: financeMicros(110000),
    state: AnalyticsCreditState.supported,
  ));
  _check(credit.row(BusinessMetric.sales)?.micros, financeMicros(100000));
  final mixedData = await snapshot(AnalyticsView.cash, 26);
  _check(
    analyticsShare(mixedData.creditShare?.credit, mixedData.creditShare?.gross),
    BigInt.from(5000),
  );
  _check(mixedData.extra['collections'], financeMicros(20000));
  _check(
    (await snapshot(AnalyticsView.cash, 27)).creditShare?.state,
    AnalyticsCreditState.returns,
  );
  _check(
    (await snapshot(AnalyticsView.cash, 28)).creditShare?.state,
    AnalyticsCreditState.unsupported,
  );
  _check(
    (await snapshot(AnalyticsView.cash, 23, 25)).creditShare?.state,
    AnalyticsCreditState.cutover,
  );
  _check(
    (await snapshot(AnalyticsView.cash, 31)).creditShare?.state,
    AnalyticsCreditState.basis,
  );
  stopwatch.reset();
  final fee = await snapshot(AnalyticsView.obligations, 28, 30);
  timings['providerMs'] = stopwatch.elapsedMilliseconds;
  final provider = fee.providers.single;
  _check(provider.supportedFeeBasis, financeMicros(2000000));
  _check(provider.supportedFees, financeMicros(7000));
  _check(provider.excludedPayouts, 1);
  _check(
    analyticsShare(provider.supportedFees, provider.supportedFeeBasis),
    BigInt.from(35),
  );
  final originalCutoff = (await snapshot(
    AnalyticsView.obligations,
    28,
  )).providers.single;
  _check(originalCutoff.supportedFeeBasis, financeMicros(1000000));
  _check(originalCutoff.supportedFees, financeMicros(7000));
  _check(provider.received, financeMicros(2000000));
  final zero = (await snapshot(AnalyticsView.obligations, 29)).providers.single;
  _check(
    analyticsShare(zero.supportedFees, zero.supportedFeeBasis),
    BigInt.zero,
  );
  final unknown = (await snapshot(
    AnalyticsView.obligations,
    30,
  )).providers.single;
  _check(
    analyticsShare(unknown.supportedFees, unknown.supportedFeeBasis),
    isNull,
  );
  final afterReversal = (await snapshot(
    AnalyticsView.obligations,
    28,
    31,
  )).providers.single;
  _check(afterReversal.supportedFeeBasis, financeMicros(1000000));
  _check(afterReversal.supportedFees, BigInt.zero);

  stopwatch.reset();
  final expenses = await snapshot(AnalyticsView.expenses, 25);
  timings['expenseMs'] = stopwatch.elapsedMilliseconds;
  final groups = expenses.groupComparisons.toList();
  final common = groups.singleWhere(
    (item) => item.group.seed == 'interestExpense',
  );
  _check(common.group.account, seed.bank);
  _check(common.current?.micros, financeMicros(125000));
  _check(common.prior?.micros, financeMicros(100000));
  _check(common.change.absolute, financeMicros(25000));
  _check(common.change.basisPoints, BigInt.from(2500));
  final priorGroup = groups.singleWhere(
    (item) => item.group.category == priorOnly,
  );
  _check(priorGroup.current?.micros, BigInt.zero);
  _check(priorGroup.change.basisPoints, BigInt.from(-10000));
  _check(
    groups
        .singleWhere((item) => item.group.category == currentOnly)
        .change
        .state,
    AnalyticsChangeState.zeroBase,
  );
  final reversal = groups.singleWhere((item) => item.group.category == signed);
  _check(reversal.prior?.micros, BigInt.zero);
  _check(reversal.change.basisPoints, isNull);
  final signedChange = analyticsChange((
    metric: BusinessMetric.expense,
    micros: financeMicros(-30000),
    count: 1,
    state: BusinessValueState.recorded,
  ), common.prior);
  _check(signedChange.state, AnalyticsChangeState.signed);
  _check(signedChange.absolute, financeMicros(-130000));
  _check(signedChange.basisPoints, isNull);
  _check(
    (await finance.businessDetails(
      expenses.current,
      BusinessMetric.expense,
      group: common.currentGroup!,
    )).rows.single.micros,
    financeMicros(125000),
  );
  final inGap = await snapshot(AnalyticsView.expenses, 25, 26);
  _check(
    inGap.groupComparisons.first.change.state,
    AnalyticsChangeState.incomplete,
  );
  final profit = await finance.analytics(
    AnalyticsView.profitability,
    date: AnalyticsDate.custom,
    custom: analyticsFixturePeriod(25),
    grouping: AnalyticsGrouping.category,
    rank: AnalyticsRank.quantity,
    search: '=synthetic',
    unit: 'pcs',
  );
  _check(profit.row(BusinessMetric.sales)?.micros, financeMicros(100000));
  _check(await businessFacts(app), before);
  return (
    expense: expenses,
    fee: fee,
    profit: profit,
    credit: credit,
    before: before,
    timings: timings,
  );
}

void verifyRatioExportModel(
  AppServices app,
  AnalyticsSnapshot snapshot,
  String csv,
) {
  final text = AnalyticsText(
    AppLocalizationsId(),
    app.management.clock,
    snapshot,
  );
  switch (snapshot.view) {
    case AnalyticsView.cash:
      _check(
        csv,
        contains(
          '"basis_points","creditShare","Porsi kredit dari bruto transaksi penjualan","recorded"',
        ),
      );
      _check(
        csv,
        contains(
          '"ratio_denominator","creditShare","Bruto transaksi penjualan yang didukung","recorded","110000000000"',
        ),
      );
      _check(text.creditRows.first.display, '100,00%');
    case AnalyticsView.obligations:
      _check(csv, contains('QRIS · Basis pencairan terkonfirmasi dalam rasio'));
      _check(csv, contains('2000000000000'));
      _check(
        text
            .providerRows(snapshot.providers.single)
            .any((r) => r.display == '0,35%'),
        true,
      );
    case AnalyticsView.expenses:
      _check(csv, contains('"group_prior"'));
      _check(csv, contains('"group_change"'));
      _check(csv, contains('"25000000000"'));
      _check(csv, contains('"2500"'));
      _check(text.groupComparisonsWithPercent(), true);
    case AnalyticsView.profitability:
      _check(csv, contains('"whole_period_unfiltered"'));
      _check(csv, contains('"profit_grouping","Pengelompokan tampilan"'));
      _check(csv, contains('"\'=synthetic"'));
      _check(csv, contains('"profit_base_unit"'));
    default:
      throw ArgumentError('Unsupported refinement export');
  }
}

extension on AnalyticsText {
  bool groupComparisonsWithPercent() => snapshot.groupComparisons
      .expand(groupRows)
      .any((row) => row.display.contains('+25,00%'));
}
