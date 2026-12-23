import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';
import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';

BusinessPeriod analyticsFixturePeriod(int first, [int? last]) => (
  first: analyticsCalendar(DateTime.utc(2026, 12, first)),
  last: analyticsCalendar(DateTime.utc(2026, 12, last ?? first)),
);

Future<void> enableFixtureAnalytics(AppServices app) async {
  await app.alerts.configure(enabled: false);
  final finance = app.finance;
  await finance.saveAnalyticsPolicy(
    15,
    expected: await finance.analyticsPolicy(),
    generation: app.database.generation,
    proof: await manualProof(app),
  );
}

Future<AnalyticsSnapshot> analyticsFixtureDay(
  AppServices app,
  AnalyticsView view,
  int day,
) => app.finance.analytics(
  view,
  date: AnalyticsDate.custom,
  custom: analyticsFixturePeriod(day),
);

Future<void> seedAnalyticsSale(
  AppServices app,
  String name,
  int price,
  int? cost,
) async {
  final item = await app.inventory.create(
    ProductInput(name: name, sellingPrice: financeMoney(price)),
    stockTracking: cost != null,
    initialQuantity: cost == null ? 0 : 1,
    unitCost: cost == null ? null : CostAmount.fromMoney(financeMoney(cost)),
    confirmedFree: cost == 0,
  );
  final cart = await financeCart(app, item);
  await app.checkout.submit(
    cart.id,
    cart.revision,
    CheckoutInput(
      mode: PaymentMode.paid,
      cash: true,
      tender: financeMoney(price),
      tenderRaw: '$price',
    ),
  );
}

Future<void> seedAnalyticsComparison(
  AppServices app,
  void Function(DateTime) time,
  String account,
) async {
  for (final (day, price, cost, expenses) in [
    (25, 10000000, 7200000, 1100000),
    (26, 12000000, 9000000, 1500000),
  ]) {
    time(DateTime.utc(2026, 12, day, 2));
    await seedAnalyticsSale(app, 'Comparison $day', price, cost);
    await app.finance.postManual(
      manualInput(ManualFinanceKind.expense, account, amount: expenses),
      generation: app.database.generation,
    );
  }
  time(DateTime.utc(2026, 12, 27, 2));
}

Future<void> seedAnalyticsSupplier(
  AppServices app,
  void Function(DateTime) time,
) async {
  time(DateTime.utc(2026, 12, 27, 3));
  final supplier = await app.inventory.saveMaster(
    MasterKind.supplier,
    'Aging fixture supplier',
  );
  await app.suppliers.saveTerms(supplier, 0, allowsCredit: true);
  final stock = await app.inventory.create(
    ProductInput(name: 'Aging fixture item', sellingPrice: financeMoney(10000)),
    initialQuantity: 0,
  );
  final receipt = await app.inventory.receive(
    stock,
    10,
    CostAmount.fromMoney(financeMoney(9000)),
    supplierId: supplier,
    operationKey: correctionId(),
  );
  final invoice = await app.suppliers.createInvoice(
    receipt,
    SupplierInvoiceInput(
      invoiceDate: analyticsFixturePeriod(27).first,
      dueDate: analyticsFixturePeriod(30).first,
      terms: SupplierInvoiceTerms.credit,
    ),
    operationKey: correctionId(),
  );
  time(DateTime.utc(2026, 12, 28, 3));
  await app.suppliers.payInvoice(
    invoice.id,
    invoice.revision,
    SupplierPaymentInput(
      amount: financeMoney(30000),
      date: analyticsFixturePeriod(28).first,
      source: SupplierPaymentSource.bank,
    ),
    operationKey: correctionId(),
  );
  time(DateTime.utc(2027, 2, 2, 3));
}

Future<({AnalyticsSnapshot data, Map<String, Object?> results})>
verifyAnalyticsCore(AppServices app, void Function(DateTime) time) async {
  final seeded = await seedBusinessReports(app, time);
  await enableFixtureAnalytics(app);
  await seedAnalyticsComparison(app, time, seeded.bank);
  final before = await businessFacts(app);
  final duration = Stopwatch()..start();
  final snapshot = await analyticsFixtureDay(app, AnalyticsView.overview, 26);
  final overviewMs = duration.elapsedMilliseconds;
  void same(Object? actual, Object? expected) {
    if (actual != expected) {
      throw StateError('Expected fixture value $expected, observed $actual');
    }
  }

  same(snapshot.row(BusinessMetric.sales)?.micros, financeMicros(12000000));
  same(snapshot.row(BusinessMetric.gross)?.micros, financeMicros(3000000));
  same(snapshot.row(BusinessMetric.result)?.micros, financeMicros(1500000));
  same(snapshot.change(BusinessMetric.sales).basisPoints, BigInt.from(2000));
  same(snapshot.change(BusinessMetric.gross).basisPoints, BigInt.from(714));
  same(snapshot.change(BusinessMetric.expense).basisPoints, BigInt.from(3636));
  same(snapshot.costChange.basisPoints, BigInt.from(3636));
  same(snapshot.change(BusinessMetric.result).basisPoints, BigInt.from(-1176));
  same(snapshot.marginChange, BigInt.from(-300));
  same(snapshot.insights.first, AnalyticsInsight.risingSalesFallingResult);
  final trend = await app.finance.analytics(
    AnalyticsView.overview,
    date: AnalyticsDate.custom,
    custom: analyticsFixturePeriod(25, 26),
  );
  same(trend.trend.length, 2);
  same(
    trend.trend.fold<BigInt>(
      BigInt.zero,
      (total, point) => total + point.sales.micros!,
    ),
    financeMicros(22000000),
  );
  final cash = await analyticsFixtureDay(app, AnalyticsView.cash, 24);
  same(cash.row(BusinessMetric.operating)?.micros, financeMicros(613000));
  same(cash.row(BusinessMetric.netMovement)?.micros, financeMicros(763000));
  same(cash.extra['cashNet'], financeMicros(763000));
  same(cash.row(BusinessMetric.funds)?.micros, financeMicros(2263000));
  final obligations = await analyticsFixtureDay(
    app,
    AnalyticsView.obligations,
    24,
  );
  same(
    obligations.row(BusinessMetric.receivable)?.micros,
    financeMicros(300000),
  );
  same(obligations.row(BusinessMetric.pending)?.micros, BigInt.zero);
  same(obligations.providers.single.received, financeMicros(393000));
  same(
    analyticsPercent(
      obligations.providers.single.supportedFees,
      obligations.providers.single.supportedFeeBasis,
    ),
    BigInt.from(175),
  );
  final profit = await analyticsFixtureDay(
    app,
    AnalyticsView.profitability,
    26,
  );
  same(profit.profit?.rows.single.gross, financeMicros(3000000));
  final expenses = await analyticsFixtureDay(app, AnalyticsView.expenses, 26);
  same(expenses.current.groups.single.micros, financeMicros(1500000));
  same(await businessFacts(app), before);
  return (
    data: snapshot,
    results: {
      'overviewMs': overviewMs,
      'allViewsMs': duration.elapsedMilliseconds,
      'salesMicros': snapshot.row(BusinessMetric.sales)!.micros.toString(),
      'resultMicros': snapshot.row(BusinessMetric.result)!.micros.toString(),
      'marginChangeBasisPoints': snapshot.marginChange!.toInt(),
      'readOnly': true,
    },
  );
}
