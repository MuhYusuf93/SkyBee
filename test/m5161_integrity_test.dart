import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/cashier/domain/tender_draft.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/inventory/domain/stocktake_draft.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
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
      await _verifyStockEvidence(app);
      now = DateTime.utc(2026, 12, 27, 3);
      await _verifyPackPromoAndMemberOnSameStore(app);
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
      await _verifyAlteredCloseRejected(app);
      await _verifyReclassificationAcrossPeriods(app, (value) => now = value);
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
  test('inventory summary reports an exact integer range error', () async {
    final db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final app = AppServices(
      db,
      clock: StoreClock(now: () => DateTime.utc(2026, 12, 28, 3)),
    );
    await app.management.configure(
      'Synthetic aggregate range',
      correctionPin,
      correctionPin,
    );
    await app.management.unlock(correctionPin);
    final day = CalendarDate('2026-12-28');
    final period = await app.reports.period(day, day);
    const perProduct = 6000000000000000000;
    for (var i = 1; i <= 2; i++) {
      await app.inventory.create(
        ProductInput(
          name: 'Synthetic range SKU $i',
          sellingPrice: financeMoney(perProduct ~/ CostAmount.scale + 1),
        ),
        initialQuantity: 1,
        unitCost: CostAmount(perProduct, currencyCode: 'IDR', currencyScale: 0),
      );
      if (i == 1) {
        expect((await app.reports.summary(period)).inventoryMicros, perProduct);
      }
    }
    await expectLater(
      app.reports.summary(period),
      throwsA(
        isA<AppError>().having(
          (error) => error.message,
          'message',
          'reportAmountOutOfRange',
        ),
      ),
    );
  });
}

Future<void> _verifyReclassificationAcrossPeriods(
  AppServices app,
  void Function(DateTime) time,
) async {
  final first = CalendarDate('2026-12-28'), last = CalendarDate('2026-12-29');
  final finance = app.finance;
  final bank =
      (await finance.businessFundingOptions()).accounts.firstWhere(
            (row) => row['kind'] == 'bank',
          )['id']
          as String;
  final expense = correctionId();
  time(DateTime.utc(2026, 12, 28, 3));
  await finance.postManual(
    manualInput(
      ManualFinanceKind.expense,
      bank,
      operation: expense,
      amount: 500000,
    ),
    generation: app.database.generation,
  );
  time(DateTime.utc(2026, 12, 29, 3));
  final previous = (first: first, last: first);
  final preview = await finance.businessReport(
    BusinessReport.overview,
    previous,
  );
  final close = await finance.closeBusinessPeriod(
    preview,
    await manualProof(app),
  );
  final item = await app.inventory.create(
    ProductInput(
      name: 'Synthetic linked payment across periods',
      sellingPrice: financeMoney(600000),
    ),
  );
  final receipt = await app.inventory.receive(
    item,
    1,
    CostAmount.fromMoney(financeMoney(500000)),
    operationKey: correctionId(),
  );
  await app.inventory.recordReceiptFunding(
    receipt,
    ReceiptFundingInput(
      operation: correctionId(),
      kind: ReceiptFundingKind.priorExpense,
      amount: financeMoney(500000),
      expense: expense,
      reference: 'Synthetic linked historical expense',
    ),
    await manualProof(app),
  );
  const filterKind = 'expense';
  final filter = (
    account: bank,
    category: 'seed:interestExpense',
    kind: filterKind,
    status: null,
  );
  for (final (start, end, expected) in [
    (first, first, 500000),
    (last, last, -500000),
    (first, last, 0),
  ]) {
    final report = await finance.businessReport(BusinessReport.income, (
      first: start,
      last: end,
    ), filter: filter);
    expect(
      businessValue(report, BusinessMetric.expense),
      financeMicros(expected),
    );
  }
  final frozen = await finance.closedBusinessPeriod(
    await finance.businessReport(BusinessReport.overview, previous),
  );
  expect(frozen?.closeId, close);
  expect(businessValue(frozen!, BusinessMetric.expense), financeMicros(500000));
  await app.database.read(BackupValidation.validateWeb);
}

Future<void> _verifyAlteredCloseRejected(AppServices app) async {
  final rollback = Object();
  const trigger = 'finance_period_closes_no_update';
  await expectLater(
    app.database.transaction<void>((db) async {
      final sql =
          (await db.query(
                'sqlite_master',
                columns: ['sql'],
                where: 'name=?',
                whereArgs: [trigger],
              )).single['sql']
              as String;
      await db.execute('DROP TRIGGER $trigger');
      await db.execute(
        '''UPDATE finance_period_closes SET snapshot=json_set(snapshot,
      (SELECT '\$.rows['||j.key||'][2]' FROM json_each(snapshot,'\$.rows') j WHERE json_extract(j.value,'\$[0]')='funds'),
      '99000000000000')''',
      );
      await db.execute(sql);
      await expectLater(
        BackupValidation.validateWeb(db),
        throwsA(isA<FormatException>()),
      );
      throw rollback;
    }),
    throwsA(same(rollback)),
  );
  await app.database.read(BackupValidation.validateWeb);
  await expectLater(
    app.database.transaction<void>((db) async {
      final saved =
          (await db.query(
                'finance_period_closes',
                columns: ['snapshot'],
              )).single['snapshot']
              as String;
      final payload = jsonDecode(saved) as Map<String, dynamic>;
      final rows = payload['rows'] as List;
      for (final row in rows.cast<List>()) {
        if (const {'sales', 'gross', 'result'}.contains(row[0])) {
          row[2] = (BigInt.parse(row[2] as String) + financeMicros(100000))
              .toString();
        }
      }
      final definitions = await db.query(
        'sqlite_master',
        columns: ['name', 'sql'],
        where: 'name IN(?,?)',
        whereArgs: [trigger, 'finance_period_confirmations_no_update'],
      );
      for (final definition in definitions) {
        await db.execute("DROP TRIGGER ${definition['name']}");
      }
      await db.update('finance_period_closes', {
        'snapshot': jsonEncode(payload),
      });
      await db.update('finance_period_confirmations', {
        'metrics': jsonEncode(rows),
      });
      for (final definition in definitions) {
        await db.execute(definition['sql'] as String);
      }
      await expectLater(
        BackupValidation.validateWeb(db),
        throwsA(isA<FormatException>()),
      );
      throw rollback;
    }),
    throwsA(same(rollback)),
  );
}

Future<void> _verifyStockEvidence(AppServices app) async {
  final item = await app.inventory.create(
    ProductInput(
      name: 'Synthetic opening count correction',
      sellingPrice: financeMoney(40000),
    ),
    initialQuantity: 100,
    unitCost: CostAmount.fromMoney(financeMoney(15000)),
  );
  await app.inventory.adjust(
    item,
    95,
    operationKey: correctionId(),
    reason: 'Five fewer units',
    cause: StocktakeCause.shortage,
  );
  final ids = await app.database.read(
    (db) => db.query(
      'inventory_operations',
      where: 'product_id=?',
      whereArgs: [item.value],
      orderBy: 'stock_revision_after',
    ),
  );
  final origin = EntityId(ids.first['id'] as String),
      operation = EntityId(ids.last['id'] as String);
  final day = CalendarDate('2026-12-26');
  Future<BusinessReportSnapshot> report() => app.finance.businessReport(
    BusinessReport.overview,
    (first: day, last: day),
  );
  final before = await report();
  expect(businessValue(before, BusinessMetric.stockLoss), financeMicros(75000));
  final request = EntityId(correctionId());
  Future<void> record(EntityId id, {String? reverses}) async =>
      app.inventory.recordStockEvidence(
        operation: operation,
        request: id,
        evidence: origin,
        cause: 'shortage',
        kind: StockEvidenceKind.openingInput,
        quantity: 2,
        expectedRevision: 0,
        reason: 'Synthetic earlier opening input evidence',
        proof: await manualProof(app),
        reverses: reverses,
      );
  await record(request);
  await record(request);
  final revised = await report();
  expect(
    businessValue(revised, BusinessMetric.stockLoss),
    financeMicros(45000),
  );
  expect(
    businessValue(revised, BusinessMetric.funds),
    businessValue(before, BusinessMetric.funds),
  );
  expect((await app.inventory.detail(item)).quantity, 95);
  await record(EntityId(correctionId()), reverses: request.value);
  expect(
    businessValue(await report(), BusinessMetric.stockLoss),
    financeMicros(75000),
  );
}

Future<void> _verifyPackPromoAndMemberOnSameStore(AppServices app) async {
  final base = await app.inventory.create(
    ProductInput(
      name: 'Synthetic promoted base SKU',
      sellingPrice: financeMoney(12000),
    ),
    initialQuantity: 2,
    unitCost: CostAmount.fromMoney(financeMoney(4000)),
  );
  await app.promotions.save(
    product: base,
    name: 'Synthetic ten percent discount',
    minimum: 1,
    basisPoints: 1000,
    active: true,
  );
  final packed = await app.inventory.create(
    ProductInput(
      name: 'Synthetic pack SKU',
      sellingPrice: financeMoney(20000),
      units: [ProductUnitInput(label: 'Pack', factor: 2, barcode: '00051612')],
    ),
    initialQuantity: 2,
    unitCost: CostAmount.fromMoney(financeMoney(6000)),
  );
  await app.inventory.receive(
    packed,
    4,
    CostAmount.fromMoney(financeMoney(9000)),
    operationKey: correctionId(),
  );
  final pack = (await app.inventory.detail(packed)).units.single;
  await app.loyalty.save(
    0,
    const PointRules(enabled: true, step: 11000, allowPromo: true),
    const TierRules(),
  );
  final member = EntityId(
    (await app.database.read(
          (db) => db.query(
            'customers',
            columns: ['id'],
            where: 'name=?',
            whereArgs: ['Synthetic member'],
            limit: 1,
          ),
        )).single['id']
        as String,
  );
  final beforePoints = (await app.loyalty.profile(member)).member!.balance;
  final currency = CurrencyPolicy.forCode('IDR');
  final drawer = await app.cashDrawer.open(
    operationKey: correctionId(),
    expected: await app.cashDrawer.context(),
    opening: CashPieces(currency, {}),
    reason: 'Synthetic split sale',
    acceptPending: true,
  );
  var cart = await app.cart.open();
  if (cart.completedId != null) cart = await app.cart.next(cart.id);
  cart = await app.cart.selectMember(cart.id, CustomerChoice(id: member));
  cart = await app.cart.add(cart.id, base);
  cart = await app.cart.add(cart.id, packed, selectedUnit: pack);
  expect(cart.total.amountMinor, 50800);
  final qris = (await app.checkout.paymentMethods()).singleWhere(
    (method) => method.id == 'qris',
  );
  final tender = TenderDraft(currency)
    ..replaceCounts({20000: 1, 500: 1, 200: 1, 100: 1});
  final recorded = await app.checkout.submit(
    cart.id,
    cart.revision,
    CheckoutInput(
      cash: true,
      tender: tender.money,
      tenderRaw: tender.raw,
      tenderDetails: tender.snapshot,
      drawerSessionId: drawer,
      nonCash: NonCashTender(
        NonCashMethod.qris,
        financeMoney(30000),
        instrumentId: qris.id,
        instrumentRevision: qris.revision,
      ).confirm(cart.id, cart.revision, 50800, 50800, 0),
      taxReview: cart.tax!.review,
      memberIntent: true,
      customer: CustomerChoice(id: member),
    ),
  );
  expect(recorded.total.amountMinor, 50800);
  expect((await app.loyalty.profile(member)).member!.balance - beforePoints, 4);
  expect((await app.inventory.detail(packed)).quantity, 4);
  expect((await app.inventory.detail(packed)).valueMicros, 32000000000);
  final day = CalendarDate('2026-12-27');
  final report = await app.finance.businessReport(BusinessReport.overview, (
    first: day,
    last: day,
  ));
  expect(businessValue(report, BusinessMetric.sales), financeMicros(46182));
  expect(businessValue(report, BusinessMetric.cost), financeMicros(20000));
  expect(businessValue(report, BusinessMetric.gross), financeMicros(26182));
  final provider =
      (await app.finance.mappings()).singleWhere(
            (row) => row['id'] == 'qris',
          )['account_id']
          as String;
  final providerPeriod = (first: day, last: day);
  final unknown = await app.finance.businessReport(
    BusinessReport.income,
    providerPeriod,
    filter: (account: provider, category: null, kind: 'sale', status: 'active'),
  );
  final unknownFee = unknown.rows.singleWhere(
    (row) => row.metric == BusinessMetric.fee,
  );
  expect(unknownFee.state, BusinessValueState.unknown);
  expect(unknownFee.count, 1);
  final feeDetail = await app.finance.businessDetails(
    unknown,
    BusinessMetric.fee,
  );
  expect(feeDetail.rows.single.micros, isNull);
  expect(feeDetail.rows.single.account, provider);
  final absent = await app.finance.businessReport(
    BusinessReport.income,
    providerPeriod,
    filter: (
      account: provider,
      category: null,
      kind: 'expense',
      status: 'active',
    ),
  );
  expect(
    absent.rows.singleWhere((row) => row.metric == BusinessMetric.fee).state,
    BusinessValueState.empty,
  );
  expect(
    (await app.cashDrawer.context()).session!.balance.pieces.total.amountMinor,
    20800,
  );
  expect(
    (await app.finance.recordedTaxSources())
        .where((source) => source.sale == recorded.id.value)
        .fold(0, (sum, source) => sum + source.remaining),
    4618,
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
      amount: 500000,
    ),
    generation: app.database.generation,
  );
  final withExpense = await overview();
  final filter = (
    account: bank,
    category: 'seed:interestExpense',
    kind: 'expense',
    status: null,
  );
  final previousFiltered = await app.finance.businessReport(
    BusinessReport.income,
    (first: day, last: day),
    filter: filter,
  );
  expect(
    businessValue(previousFiltered, BusinessMetric.expense),
    financeMicros(500000),
  );
  expect(
    businessValue(withExpense, BusinessMetric.result),
    businessValue(opening, BusinessMetric.result)! - financeMicros(500000),
  );
  final item = await app.inventory.create(
    ProductInput(
      name: 'Synthetic prior funding SKU',
      sellingPrice: financeMoney(300000),
    ),
    initialQuantity: 0,
  );
  final receipt = await app.inventory.receive(
    item,
    2,
    CostAmount.fromMoney(financeMoney(250000)),
    operationKey: correctionId(),
  );
  final beforeFunding = await overview();
  Future<void> apply(int amount, {String? reverses, String? operation}) => app
      .management
      .reauthenticate(correctionPin, financePurpose)
      .then(
        (_) => app.inventory.recordReceiptFunding(
          receipt,
          ReceiptFundingInput(
            operation: operation ?? correctionId(),
            kind: ReceiptFundingKind.priorExpense,
            amount: financeMoney(amount),
            expense: expense,
            reference: 'Synthetic prior payment',
            reverses: reverses,
          ),
          app.management.claimFresh(financePurpose),
        ),
      );
  final partial = correctionId();
  await apply(200000, operation: partial);
  final partialReport = await app.finance.businessReport(
    BusinessReport.income,
    (first: day, last: day),
    filter: filter,
  );
  expect(
    businessValue(partialReport, BusinessMetric.expense),
    financeMicros(300000),
  );
  await apply(300000);
  await expectLater(apply(1), throwsA(isA<AppError>()));
  final funded = await overview();
  final netFiltered = await app.finance.businessReport(BusinessReport.income, (
    first: day,
    last: day,
  ), filter: filter);
  expect(businessValue(netFiltered, BusinessMetric.expense), BigInt.zero);
  final expenseDetails = await app.finance.businessDetails(
    netFiltered,
    BusinessMetric.expense,
  );
  expect(expenseDetails.rows.map((item) => item.kind).toSet(), {
    'expense',
    'receiptFunding',
  });
  expect(expenseDetails.rows.map((item) => item.account).toSet(), {bank});
  expect(
    businessValue(funded, BusinessMetric.result),
    businessValue(opening, BusinessMetric.result),
  );
  expect(
    businessValue(funded, BusinessMetric.funds),
    businessValue(beforeFunding, BusinessMetric.funds),
  );
  expect((await app.inventory.detail(item)).valueMicros, 500000000000);
  final reversal = correctionId();
  await apply(200000, reverses: partial, operation: reversal);
  await apply(200000, reverses: partial, operation: reversal);
  final reversed = await app.finance.businessReport(BusinessReport.income, (
    first: day,
    last: day,
  ), filter: filter);
  expect(
    businessValue(reversed, BusinessMetric.expense),
    financeMicros(200000),
  );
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
