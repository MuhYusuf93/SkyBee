import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/cashier/domain/tender_draft.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5161_integrity_fixture.dart';
import 'support/m5153_business_report_fixture.dart';
import 'support/m515_finance_fixture.dart';
import 'support/m515_correction_fixture.dart';
import 'support/m5151_manual_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'exact amounts, stock loss, tax and frozen reporting reconcile',
    () async {
      var now = DateTime.utc(2026, 12, 23);
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(db.close);
      final app = AppServices(
        db,
        clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
      );
      await exerciseBusinessIntegrity(app, (value) => now = value);
      final latest = await app.finance.businessReport(
        BusinessReport.overview,
        businessPeriod,
      );
      expect(
        businessValue(latest, BusinessMetric.sales),
        financeMicros(1100000),
      );
      expect(businessValue(latest, BusinessMetric.cost), financeMicros(660000));
      expect(
        businessValue(latest, BusinessMetric.gross),
        financeMicros(440000),
      );
      expect(
        businessValue(latest, BusinessMetric.result),
        financeMicros(283000),
      );
      final split = await db.read(
        (sql) => sql.query(
          'finance_receipt_funding',
          columns: ['amount', 'account_id'],
          orderBy: 'amount',
        ),
      );
      expect(split.map((row) => row['amount']), [40000, 60000]);
      expect(split.map((row) => row['account_id']).toSet(), hasLength(2));
      const trigger = 'finance_stock_causes_no_update';
      final rollback = Object();
      await expectLater(
        db.transaction<void>((sql) async {
          final definition =
              (await sql.query(
                    'sqlite_master',
                    columns: ['sql'],
                    where: 'name=?',
                    whereArgs: [trigger],
                  )).single['sql']
                  as String;
          // Keep the archive schema and aggregate cost valid while swapping
          // cost between two differently sized cause allocations.
          await sql.execute('DROP TRIGGER $trigger');
          await sql.execute(
            '''UPDATE finance_stock_causes
            SET value_micros=CASE cause WHEN 'damaged' THEN 30000000000 ELSE 45000000000 END''',
          );
          await sql.execute(definition);
          await expectLater(
            BackupValidation.validateWeb(sql),
            throwsA(isA<FormatException>()),
          );
          throw rollback;
        }),
        throwsA(same(rollback)),
      );
      await db.read(BackupValidation.validateWeb);
      now = DateTime.utc(2026, 12, 26, 3);
      await _verifyReturnsAndReports(app);
      await _verifySupplierCreditOnSameStore(app);
      await _verifyPreviouslyPaidAndCapital(app);
      const reviewTrigger = 'finance_stock_cause_reviews_no_update';
      await expectLater(
        db.transaction<void>((sql) async {
          final definition =
              (await sql.query(
                    'sqlite_master',
                    columns: ['sql'],
                    where: 'name=?',
                    whereArgs: [reviewTrigger],
                  )).single['sql']
                  as String;
          await sql.execute('DROP TRIGGER $reviewTrigger');
          // This value satisfies the table check but contradicts the original
          // confirmed shortage. Logical restore validation must reject it.
          await sql.execute(
            "UPDATE finance_stock_cause_reviews SET cause='found' WHERE revision=2",
          );
          await sql.execute(definition);
          await expectLater(
            BackupValidation.validateWeb(sql),
            throwsA(isA<FormatException>()),
          );
          throw rollback;
        }),
        throwsA(same(rollback)),
      );
      await db.read(BackupValidation.validateWeb);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}

Future<void> _verifyPreviouslyPaidAndCapital(AppServices app) async {
  final day = CalendarDate('2026-12-26');
  Future<BusinessReportSnapshot> overview() => app.finance.businessReport(
    BusinessReport.overview,
    (first: day, last: day),
  );
  final bank =
      (await app.database.read(
            (db) => db.query(
              'finance_accounts',
              columns: ['id'],
              where: "kind='bank'",
              limit: 1,
            ),
          )).single['id']
          as String;
  final opening = await overview();
  final expense = correctionId();
  await app.finance.postManual(
    manualInput(
      ManualFinanceKind.expense,
      bank,
      operation: expense,
      amount: 12000,
    ),
    generation: app.database.generation,
  );
  final withExpense = await overview();
  expect(
    businessValue(withExpense, BusinessMetric.result),
    businessValue(opening, BusinessMetric.result)! - financeMicros(12000),
  );
  final item = await app.inventory.create(
    ProductInput(
      name: 'Synthetic prior funding SKU',
      sellingPrice: financeMoney(20000),
    ),
    initialQuantity: 0,
  );
  final receipt = await app.inventory.receive(
    item,
    2,
    CostAmount.fromMoney(financeMoney(10000)),
    operationKey: correctionId(),
  );
  final beforeFunding = await overview();
  for (final input in [
    ReceiptFundingInput(
      operation: correctionId(),
      kind: ReceiptFundingKind.priorExpense,
      amount: financeMoney(12000),
      expense: expense,
      reference: 'Synthetic prior payment',
    ),
    ReceiptFundingInput(
      operation: correctionId(),
      kind: ReceiptFundingKind.capital,
      amount: financeMoney(8000),
      reference: 'Synthetic contribution in goods',
    ),
  ]) {
    await app.inventory.recordReceiptFunding(
      receipt,
      input,
      await manualProof(app),
    );
  }
  final funded = await overview();
  expect(
    businessValue(funded, BusinessMetric.result),
    businessValue(opening, BusinessMetric.result),
  );
  expect(
    businessValue(funded, BusinessMetric.funds),
    businessValue(beforeFunding, BusinessMetric.funds),
  );
  expect((await app.inventory.detail(item)).valueMicros, 20000000000);
}

Future<void> _verifySupplierCreditOnSameStore(AppServices app) async {
  final day = CalendarDate('2026-12-26');
  final supplier = await app.inventory.saveMaster(
    MasterKind.supplier,
    'Synthetic credit supplier',
  );
  await app.suppliers.saveTerms(supplier, 0, allowsCredit: true);
  final product = await app.inventory.create(
    ProductInput(
      name: 'Synthetic supplier credit SKU',
      sellingPrice: financeMoney(20000),
    ),
    initialQuantity: 0,
  );
  var draft = await app.inventory.createReceiptDraft(supplierId: supplier);
  draft = await app.inventory.addReceiptDraftProduct(
    draft.id,
    draft.revision,
    product,
  );
  draft = await app.inventory.updateReceiptDraftLine(
    draft.id,
    draft.revision,
    draft.lines.single.id,
    input: StockInput(10),
    cost: CostAmount.fromMoney(financeMoney(10000)),
  );
  Future<BusinessReportSnapshot> overview() => app.finance.businessReport(
    BusinessReport.overview,
    (first: day, last: day),
  );
  final opening = await overview();
  final billing = SupplierInvoiceInput(
    invoiceDate: day,
    terms: SupplierInvoiceTerms.credit,
    dueDate: day,
  );
  final payment = SupplierPaymentInput(
    amount: financeMoney(40000),
    date: day,
    source: SupplierPaymentSource.bank,
  );
  final receipt = await app.inventory.confirmReceiptDraft(
    draft.id,
    draft.revision,
    billing: billing,
    initialPayment: payment,
  );
  expect(
    await app.inventory.confirmReceiptDraft(
      draft.id,
      draft.revision,
      billing: billing,
      initialPayment: payment,
    ),
    receipt,
  );
  final invoice = (await app.suppliers.invoiceForReceipt(receipt))!;
  expect(invoice.total, 100000);
  expect(invoice.paid, 40000);
  final partial = await overview();
  expect(
    businessValue(partial, BusinessMetric.supplierPayable),
    financeMicros(60000),
  );
  await app.suppliers.payInvoice(
    invoice.id,
    invoice.revision,
    SupplierPaymentInput(
      amount: financeMoney(60000),
      date: day,
      source: SupplierPaymentSource.bank,
    ),
    operationKey: correctionId(),
  );
  final settled = await overview();
  expect(businessValue(settled, BusinessMetric.supplierPayable), BigInt.zero);
  expect(
    businessValue(settled, BusinessMetric.result),
    businessValue(opening, BusinessMetric.result),
  );
  final inventory = await app.inventory.detail(product);
  expect(inventory.quantity, 10);
  expect(inventory.valueMicros, 100000000000);
}

/// Use the same store and opening facts as the receipt, tax and stock review
/// fixture. Each later sale invoices Rp200,000 and returns one Rp100,000 unit.
Future<void> _verifyReturnsAndReports(AppServices app) async {
  final product = await app.inventory.create(
    ProductInput(
      name: 'Synthetic debt-return SKU',
      sellingPrice: financeMoney(100000),
    ),
    initialQuantity: 8,
    unitCost: CostAmount.fromMoney(financeMoney(60000)),
  );
  final day = CalendarDate('2026-12-26');
  Future<BusinessReportSnapshot> overview() => app.finance.businessReport(
    BusinessReport.overview,
    (first: day, last: day),
  );
  final drawer = app.cashDrawer;
  final denom = CurrencyPolicy.forCode('IDR');
  final session = await drawer.open(
    expected: await drawer.context(),
    operationKey: correctionId(),
    opening: CashPieces(denom, {1000: 100}),
    reason: 'Synthetic refund float',
    acceptPending: true,
  );
  for (final (paid, condition, debt, due) in [
    (50000, SaleReturnCondition.good, 50000, 0),
    (170000, SaleReturnCondition.quarantine, 0, 70000),
  ]) {
    var cart = await app.cart.open();
    if (cart.completedId != null) cart = await app.cart.next(cart.id);
    cart = await app.cart.add(cart.id, product);
    cart = await app.cart.quantity(cart.id, product, 2);
    final tender = TenderDraft(denom)..replaceCounts({1000: paid ~/ 1000});
    final sold = await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        mode: PaymentMode.partial,
        cash: true,
        tender: financeMoney(paid),
        tenderRaw: tender.raw,
        tenderDetails: tender.snapshot,
        drawerSessionId: session,
        customer: CustomerChoice(
          name: 'Synthetic customer $paid',
          phone: '0812300$paid',
        ),
        taxReview: cart.tax!.review,
      ),
    );
    final source = await app.saleReturns.lookup(sold.code!.qr);
    final preview = await app.saleReturns.preview(sold.id, [
      SaleReturnSelection(source.items.single.id, 1, condition),
    ]);
    expect(preview.net.amountMinor, 100000);
    expect(preview.refundDue.amountMinor, due);
    final saleBalance =
        (await drawer.context()).session!.balance.pieces.total.amountMinor;
    final input = await app.saleReturns.post(
      preview,
      operationKey: correctionId(),
      reason: 'Synthetic debt-first return',
    );
    expect((await app.checkout.receipt(sold.id)).outstanding, debt);
    expect(
      (await drawer.context()).session!.balance.pieces.total.amountMinor,
      saleBalance,
    );
    if (due == 0) continue;
    final withObligation = await overview();
    expect(
      businessValue(withObligation, BusinessMetric.refundPayable),
      financeMicros(due),
    );
    final refund = await app.saleRefunds.settle(
      input.id,
      SaleRefundIntent(
        SaleRefundMethod.cash,
        session: session,
        outgoing: CashPieces(denom, {1000: 70}),
      ),
      operationKey: correctionId(),
    );
    expect(refund.amount.amountMinor, due);
    final settled = await overview();
    expect(businessValue(settled, BusinessMetric.refundPayable), BigInt.zero);
    expect(
      businessValue(settled, BusinessMetric.result),
      businessValue(withObligation, BusinessMetric.result),
    );
    expect(
      (await drawer.context()).session!.balance.pieces.total.amountMinor,
      saleBalance - due,
    );
  }
  expect((await app.inventory.detail(product)).quantity, 5);
  expect(
    (await drawer.context()).session!.balance.pieces.total.amountMinor,
    250000,
  );
  final result = await overview();
  expect(
    result.rows.where((row) => row.metric == BusinessMetric.stockLoss),
    isEmpty,
  );
  expect(businessValue(result, BusinessMetric.writeDown), financeMicros(60000));
  expect(
    businessValue(result, BusinessMetric.receivable),
    financeMicros(350000),
  );
}
