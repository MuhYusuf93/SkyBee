import 'dart:convert';

import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/cashier/domain/tender_draft.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stocktake_draft.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';
import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';

void _equal(Object? actual, Object? expected, String fact) {
  if (actual != expected) {
    throw StateError('$fact: expected $expected, got $actual');
  }
}

BigInt _micros(int amount) => BigInt.from(amount) * BigInt.from(1000000);

typedef StoreOracleIds = ({
  EntityId product,
  EntityId sale,
  EntityId invoice,
  String drawer,
  String bank,
});

/// Posts one complete store scenario through public services. The verifier
/// also runs against a restored database with the same immutable references.
Future<StoreOracleIds> postStoreOracle(
  AppServices app,
  void Function(DateTime) time,
) async {
  time(DateTime.utc(2026, 12, 23, 12));
  await app.management.configure(
    'Synthetic store oracle',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final drawer = await correctionAccount(app, 'Synthetic cash', 'drawer');
  final bank = await correctionAccount(app, 'Synthetic bank', 'bank');
  await correctionMap(app, drawer);
  await correctionMap(app, bank, method: 'transfer');
  await correctionActivate(app, {drawer: 0, bank: 0});
  await app.finance.saveBusinessReportPolicy(
    7,
    expected: await app.finance.businessReportPolicy(),
    generation: app.database.generation,
    proof: await manualProof(app),
  );
  time(DateTime.utc(2026, 12, 24, 2));

  final supplier = await app.inventory.saveMaster(
    MasterKind.supplier,
    'Synthetic supplier',
  );
  await app.suppliers.saveTerms(supplier, 0, allowsCredit: true);
  final product = await app.inventory.create(
    ProductInput(name: 'Synthetic 10k item', sellingPrice: financeMoney(10000)),
  );
  final receipt = await app.inventory.receive(
    product,
    10,
    CostAmount.fromMoney(financeMoney(6000)),
    supplierId: supplier,
    operationKey: correctionId(),
  );
  final invoice = await app.suppliers.createInvoice(
    receipt,
    SupplierInvoiceInput(
      invoiceDate: businessDay,
      dueDate: CalendarDate('2027-01-24'),
      terms: SupplierInvoiceTerms.credit,
    ),
    operationKey: correctionId(),
  );
  final member = (await app.members.create(
    const MemberInput(name: 'Synthetic debtor', phone: '081230000041'),
    requestId: EntityId(correctionId()),
  )).id;

  final currency = CurrencyPolicy.forCode('IDR');
  final register = await app.cashDrawer.open(
    expected: await app.cashDrawer.context(),
    operationKey: correctionId(),
    opening: CashPieces(currency, {}),
    reason: 'Synthetic opening',
    acceptPending: true,
  );
  final cart = await financeCart(app, product, quantity: 4);
  final transfer = (await app.checkout.paymentMethods()).singleWhere(
    (m) => m.id == 'transfer',
  );
  final tender = TenderDraft(currency)..replaceCounts({1000: 15});
  final input = CheckoutInput(
    mode: PaymentMode.partial,
    cash: true,
    tender: financeMoney(15000),
    tenderRaw: tender.raw,
    tenderDetails: tender.snapshot,
    drawerSessionId: register,
    nonCash: NonCashTender(
      NonCashMethod.transfer,
      financeMoney(5000),
      instrumentId: transfer.id,
      instrumentRevision: transfer.revision,
    ).confirm(cart.id, cart.revision, 40000, 40000, 0),
    customer: CustomerChoice(id: member),
    taxReview: cart.tax?.review,
  );
  final sale = await app.checkout.submit(cart.id, cart.revision, input);
  _equal(sale.total.amountMinor, 40000, 'original sale');
  _equal(sale.paid.amountMinor, 20000, 'original receipts');
  _equal(sale.outstanding, 20000, 'original credit');
  _equal(
    (await app.checkout.submit(cart.id, cart.revision, input)).id,
    sale.id,
    'checkout retry',
  );
  final repayment = await app.receivables.preview(member, financeMoney(8000));
  final cash = CashPaymentIntent(
    source: CashPaymentSource.drawer,
    sessionId: register,
    incoming: CashPieces(currency, {1000: 8}),
  );
  final payment = await app.receivables.record(repayment, cash: cash);
  _equal(
    await app.receivables.record(repayment, cash: cash),
    payment,
    'repayment retry',
  );
  final sold = (await app.saleReturns.lookup(sale.number)).items.single;
  final quote = await app.saleReturns.preview(sale.id, [
    SaleReturnSelection(sold.id, 1, SaleReturnCondition.good),
  ]);
  final returnKey = correctionId();
  Future<SaleReturnReceipt> postReturn() => app.saleReturns.post(
    quote,
    operationKey: returnKey,
    reason: 'Synthetic good return',
  );
  final returned = await postReturn();
  _equal(returned.net.amountMinor, 10000, 'return proceeds');
  _equal(returned.debtReduction.amountMinor, 10000, 'debt-first return');
  _equal(returned.refundDue.amountMinor, 0, 'refund obligation');
  _equal((await postReturn()).id, returned.id, 'return retry');
  final batch = (await app.inventory.batches(product)).items.first;
  final wasteKey = correctionId();
  for (var retry = 0; retry < 2; retry++) {
    await app.inventory.waste(
      batch.id,
      1,
      operationKey: wasteKey,
      reason: 'Synthetic damage',
      cause: StocktakeCause.damaged,
    );
  }
  return (
    product: product,
    sale: sale.id,
    invoice: invoice.id,
    drawer: drawer,
    bank: bank,
  );
}

Future<void> verifyStoreOracle(AppServices app, StoreOracleIds ids) async {
  final stock = await app.inventory.detail(ids.product);
  _equal(stock.quantity, 6, 'on-hand units');
  _equal(stock.valueMicros, 36000000000, 'on-hand inventory value');
  _equal(
    (await app.checkout.receipt(ids.sale)).outstanding,
    2000,
    'open credit',
  );
  _equal(
    (await app.suppliers.invoice(ids.invoice)).remaining,
    60000,
    'supplier payable',
  );

  const expected = {
    BusinessMetric.sales: 30000,
    BusinessMetric.cost: 18000,
    BusinessMetric.gross: 12000,
    BusinessMetric.stockLoss: 6000,
    BusinessMetric.result: 6000,
    BusinessMetric.receivable: 2000,
    BusinessMetric.supplierPayable: 60000,
  };
  final report = await app.finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  for (final entry in expected.entries) {
    _equal(
      businessValue(report, entry.key),
      _micros(entry.value),
      entry.key.name,
    );
  }
  final balances = (await app.finance.summary()).balance;
  _equal(balances[ids.drawer], _micros(23000), 'cash receipts');
  _equal(balances[ids.bank], _micros(5000), 'noncash receipts');
  await app.database.read((db) async {
    _equal(
      (await db.rawQuery('PRAGMA quick_check')).single.values.single,
      'ok',
      'database integrity',
    );
    _equal(
      (await db.rawQuery('PRAGMA foreign_key_check')).length,
      0,
      'foreign keys',
    );
    _equal(
      (await db.rawQuery(
        'SELECT count(*) AS n FROM sale_transactions',
      )).single['n'],
      1,
      'single checkout',
    );
    _equal(
      (await db.rawQuery(
        'SELECT entry_id FROM finance_journal_lines GROUP BY entry_id HAVING sum(minor)<>0 OR sum(residual)<>0',
      )).length,
      0,
      'balanced journal entries',
    );
  });
  final filter = ReportFilter(
    start: UtcInstant(DateTime.utc(2026, 12, 23, 17)),
    end: UtcInstant(DateTime.utc(2026, 12, 24, 17)),
  );
  final summary = await app.reports.summary(filter);
  _equal(summary.salesMinor, 30000, 'operational net sales');
  _equal(summary.costMicros, 18000000000, 'operational cost');
  _equal(summary.grossProfitMicros, _micros(12000), 'operational gross profit');
  _equal(summary.checkoutPaymentsMinor, 20000, 'operational checkout receipts');
  _equal(summary.repaymentsMinor, 8000, 'operational repayments');

  final exporter = BusinessReportExporter(app.finance, app.reportGate);
  for (final format in BusinessReportFormat.values) {
    final artifact = await exporter.prepare(
      report,
      format,
      AppLocalizationsEn(),
      ReportExportControl(),
    );
    try {
      final bytes = artifact.browserCsv ?? await artifact.file.readAsBytes();
      if (format == BusinessReportFormat.pdf) {
        _equal(ascii.decode(bytes.take(5).toList()), '%PDF-', 'PDF signature');
      } else {
        final csv = utf8.decode(bytes);
        for (final entry in expected.entries) {
          final rows = csv
              .split('\n')
              .where(
                (line) =>
                    line.startsWith('"period_total","${entry.key.name}",') ||
                    line.startsWith('"as_of_total","${entry.key.name}",'),
              );
          _equal(rows.length, 1, 'CSV metric ${entry.key.name}');
          _equal(
            rows.single.contains(',"${_micros(entry.value)}",'),
            true,
            'CSV amount ${entry.key.name}',
          );
        }
      }
    } finally {
      await artifact.dispose();
    }
  }
}
