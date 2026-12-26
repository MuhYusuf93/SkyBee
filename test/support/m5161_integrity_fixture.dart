import 'dart:convert';

import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/exact_sql_sum.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/finance/application/business_report_export.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/inventory/domain/stocktake_draft.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';
import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';
import 'm5155_investor_fixture.dart';

Future<String> exerciseBusinessIntegrity(
  AppServices app,
  void Function(DateTime) time, {
  void Function(String)? checkpoint,
}) async {
  checkpoint?.call('finance opening and canonical sale fixture');
  final store = await seedBusinessReports(app, time);
  final db = app.database, finance = app.finance;
  final exact = await db.read(
    (sql) => sql.rawQuery('''
    WITH amounts(value) AS (VALUES(CAST('9223372036854775807' AS INTEGER)),
      (CAST('9223372036854775806' AS INTEGER)),(-3),(0))
    SELECT ${exactSqlSum('total', 'value')} FROM amounts'''),
  );
  verifyInvestor(
    BigInt.parse('18446744073709551610'),
    readExactSqlSum(exact.single, 'total'),
  );
  checkpoint?.call('paid receipt and rollback');
  final paidSku = await app.inventory.create(
    ProductInput(
      name: 'Synthetic funded acquisition',
      sellingPrice: financeMoney(40000),
    ),
  );
  final opening = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  final receiptKey = correctionId();
  final paid = ReceiptFundingInput(
    operation: correctionId(),
    kind: ReceiptFundingKind.paid,
    amount: financeMoney(60000),
    account: store.bank,
    reference: 'Synthetic paid receipt',
  );
  final split = ReceiptFundingInput(
    operation: correctionId(),
    kind: ReceiptFundingKind.paid,
    amount: financeMoney(40000),
    account: store.other,
    reference: 'Synthetic reserve payment',
  );
  Future<EntityId> receive() async => app.inventory.receiveInput(
    paidSku,
    StockInput(5),
    CostAmount.fromMoney(financeMoney(20000)),
    operationKey: receiptKey,
    funding: [paid, split],
    fundingProof: await manualProof(app),
  );
  final received = await receive();
  verifyInvestor(received, await receive());
  final funded = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  verifyInvestor(
    businessValue(opening, BusinessMetric.funds)! - financeMicros(100000),
    businessValue(funded, BusinessMetric.funds),
  );
  verifyInvestor(
    businessValue(opening, BusinessMetric.result),
    businessValue(funded, BusinessMetric.result),
  );
  verifyInvestor(5, (await app.inventory.detail(paidSku)).quantity);
  final failedSku = await app.inventory.create(
    ProductInput(
      name: 'Synthetic rollback acquisition',
      sellingPrice: financeMoney(40000),
    ),
  );
  try {
    await app.inventory.receiveInput(
      failedSku,
      StockInput(4),
      CostAmount.fromMoney(financeMoney(20000)),
      operationKey: correctionId(),
      fundingProof: await manualProof(app),
      funding: [
        ReceiptFundingInput(
          operation: correctionId(),
          kind: paid.kind,
          amount: paid.amount,
          account: paid.account,
          reference: paid.reference,
        ),
        ReceiptFundingInput(
          operation: correctionId(),
          kind: split.kind,
          amount: split.amount,
          account: split.account,
          reference: split.reference,
        ),
      ],
    );
    throw StateError('Overfunded acquisition was committed');
  } on AppError catch (error) {
    verifyInvestor('receiptFundingInvalid', error.message);
  }
  verifyInvestor(0, (await app.inventory.detail(failedSku)).quantity);
  final rolledBack = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  verifyInvestor(
    businessValue(funded, BusinessMetric.funds),
    businessValue(rolledBack, BusinessMetric.funds),
  );

  checkpoint?.call('classified stock loss');
  final stock = await app.inventory.create(
    ProductInput(
      name: 'Synthetic stock loss',
      sellingPrice: financeMoney(40000),
    ),
    initialQuantity: 100,
    unitCost: CostAmount.fromMoney(financeMoney(15000)),
  );
  var count = await app.inventory.createStocktake();
  count = await app.inventory.includeStocktakeProduct(
    count.id,
    count.revision,
    stock,
  );
  final line = count.lines.single.id;
  final observation = (await app.inventory.stocktakeObservations(
    line,
  )).items.single;
  count = await app.inventory.setStocktakeCount(
    count.id,
    count.revision,
    observation.id,
    StockInput(95),
  );
  final before = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  final causes = {
    line.value: [
      (cause: StocktakeCause.damaged, quantity: 3),
      (cause: StocktakeCause.missing, quantity: 2),
    ],
  };
  final revision = count.revision;
  await app.inventory.confirmStocktake(
    count.id,
    revision,
    reason: 'Synthetic confirmed count',
    causes: causes,
  );
  await app.inventory.confirmStocktake(
    count.id,
    revision,
    reason: 'Synthetic confirmed count',
    causes: causes,
  );
  verifyInvestor(95, (await app.inventory.detail(stock)).quantity);
  final cost = await db.read(
    (sql) => sql.query(
      'finance_stock_causes',
      columns: ['value_micros'],
      orderBy: 'position',
    ),
  );
  verifyInvestor(45000000000, cost.first['value_micros']);
  verifyInvestor(30000000000, cost.last['value_micros']);
  final loss = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  verifyInvestor(
    financeMicros(75000),
    businessValue(loss, BusinessMetric.stockLoss),
  );
  verifyInvestor(
    financeMicros(238000),
    businessValue(loss, BusinessMetric.result),
  );
  verifyInvestor(
    businessValue(before, BusinessMetric.funds),
    businessValue(loss, BusinessMetric.funds),
  );

  checkpoint?.call('tax setup and sale');
  final tax = TaxSettings(app.paymentSettings);
  final profile = await tax.load();
  profile.rules.add(
    const TaxRule(
      'fixture-levy',
      'Synthetic levy',
      TaxKind.custom,
      1000,
      from: 0,
    ),
  );
  profile
    ..enabled = true
    ..pkp = PkpStatus.nonPkp
    ..fallback = 'fixture-levy'
    ..admin = 'outside';
  await tax.confirm(profile, {}, (await tax.preview(profile, {})).proof);
  final product = await app.inventory.create(
    ProductInput(
      name: 'Synthetic taxed line',
      sellingPrice: financeMoney(110000),
    ),
    initialQuantity: 1,
    unitCost: CostAmount.fromMoney(financeMoney(60000)),
  );
  var cart = await app.cart.open();
  if (cart.completedId != null) cart = await app.cart.next(cart.id);
  cart = await app.cart.add(cart.id, product);
  await app.checkout.submit(
    cart.id,
    cart.revision,
    CheckoutInput(taxReview: cart.tax!.review),
  );
  checkpoint?.call('tax allocation and reversal');
  final source = (await finance.recordedTaxSources()).single;
  verifyInvestor(10000, source.remaining);
  final beforeTax = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  final operation = correctionId();
  Future<void> pay(String key, int amount, {String? reverses}) async =>
      finance.settleRecordedTax(
        operation: key,
        generation: db.generation,
        proof: await manualProof(app),
        sale: source.sale,
        component: source.component,
        account: store.bank,
        money: financeMoney(amount),
        day: businessDay,
        reference: 'Synthetic bank evidence',
        reason: 'Synthetic internal settlement',
        reverses: reverses,
      );
  await pay(operation, 4000);
  await pay(operation, 4000);
  verifyInvestor(6000, (await finance.recordedTaxSources()).single.remaining);
  final afterTax = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  verifyInvestor(
    businessValue(beforeTax, BusinessMetric.result),
    businessValue(afterTax, BusinessMetric.result),
  );
  verifyInvestor(
    businessValue(beforeTax, BusinessMetric.funds)! - financeMicros(4000),
    businessValue(afterTax, BusinessMetric.funds),
  );
  try {
    await pay(correctionId(), 6001);
    throw StateError('Excess tax payment accepted');
  } on AppError catch (error) {
    verifyInvestor('financeTaxSettlementInvalid', error.message);
  }
  await pay(correctionId(), 6000);
  verifyInvestor(0, (await finance.recordedTaxSources()).length);
  await pay(correctionId(), 4000, reverses: operation);
  verifyInvestor(4000, (await finance.recordedTaxSources()).single.remaining);
  time(DateTime.utc(2026, 12, 25, 3));
  checkpoint?.call('period close and correction');
  final preview = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  final close = await finance.closeBusinessPeriod(
    preview,
    await manualProof(app),
  );
  verifyInvestor(
    close,
    await finance.closeBusinessPeriod(preview, await manualProof(app)),
  );
  await finance.postManual(
    manualInput(
      ManualFinanceKind.income,
      store.bank,
      amount: 5000,
      effective: DateTime.utc(2026, 12, 24, 14).millisecondsSinceEpoch,
    ),
    generation: db.generation,
  );
  final current = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  final frozen = (await finance.closedBusinessPeriod(current))!;
  verifyInvestor(close, frozen.closeId);
  verifyInvestor(
    businessValue(preview, BusinessMetric.result),
    businessValue(frozen, BusinessMetric.result),
  );
  verifyInvestor(
    businessValue(frozen, BusinessMetric.result)! + financeMicros(5000),
    businessValue(current, BusinessMetric.result),
  );
  checkpoint?.call('frozen CSV');
  final artifact = await BusinessReportExporter(finance, app.reportGate)
      .prepare(
        frozen,
        BusinessReportFormat.csv,
        AppLocalizationsEn(),
        ReportExportControl(),
      );
  try {
    final browser = artifact.browserCsv;
    final csv = browser == null
        ? await artifact.file.readAsString()
        : utf8.decode(browser);
    if (!csv.contains('at_close_v${frozen.closeBasis}') ||
        !csv.contains('${businessValue(frozen, BusinessMetric.result)}')) {
      throw StateError('Missing frozen CSV basis');
    }
  } finally {
    await artifact.dispose();
  }
  final pdf = await BusinessReportExporter(finance, app.reportGate).prepare(
    frozen,
    BusinessReportFormat.pdf,
    AppLocalizationsEn(),
    ReportExportControl(),
  );
  try {
    final bytes = pdf.browserCsv ?? await pdf.file.readAsBytes();
    verifyInvestor('%PDF-', ascii.decode(bytes.take(5).toList()));
  } finally {
    await pdf.dispose();
  }
  checkpoint?.call('drawer settlement and reversal');
  final drawer = app.cashDrawer;
  final policy = await drawer.context();
  await app.management.reauthenticate(correctionPin, 'security');
  await drawer.configure(CashDrawerMode.audit, policy.storePolicy.revision);
  final currency = CurrencyPolicy.forCode('IDR');
  await drawer.open(
    operationKey: correctionId(),
    opening: CashPieces(currency, {1000: 50}),
    expected: await drawer.context(),
    reason: 'Synthetic opening',
  );
  final session = (await drawer.context()).session!.id.value;
  final payment = correctionId();
  for (final reverses in [null, payment]) {
    final operation = reverses == null ? payment : correctionId();
    await finance.settleRecordedTax(
      operation: operation,
      generation: db.generation,
      proof: await manualProof(app),
      sale: source.sale,
      component: source.component,
      account: store.drawer,
      money: financeMoney(1000),
      day: investorDay(25),
      reference: 'Synthetic cash evidence',
      reason: 'Synthetic payment movement',
      reverses: reverses,
      session: session,
      pieces: CashPieces(currency, {1000: 1}),
    );
    final journal = await db.read(
      (sql) => sql.query(
        'finance_journal_entries',
        where: 'source_id=?',
        whereArgs: [operation],
      ),
    );
    verifyInvestor(1, journal.length);
  }
  verifyInvestor(
    50000,
    (await drawer.context()).session!.balance.pieces.total.amountMinor,
  );
  checkpoint?.call('append-only cause reclassification');
  final sourceOperation = EntityId(
    (await db.read(
          (sql) => sql.query(
            'finance_stock_causes',
            columns: ['operation_id'],
            limit: 1,
          ),
        )).single['operation_id']
        as String,
  );
  final reviewId = EntityId(correctionId());
  Future<void> review(
    EntityId request,
    int revision,
    StocktakeCause? cause,
  ) async {
    await app.inventory.reviewStockCause(
      operation: sourceOperation,
      request: request,
      expectedRevision: revision,
      cause: cause,
      reason: 'Synthetic evidence review',
      proof: await manualProof(app),
    );
  }

  verifyInvestor(
    0,
    (await app.inventory.stockCauseReviewSource(sourceOperation))!['revision'],
  );
  await review(reviewId, 0, null);
  await review(reviewId, 0, null);
  final unresolved = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  verifyInvestor(
    financeMicros(358000),
    businessValue(unresolved, BusinessMetric.result),
  );
  verifyInvestor(
    businessValue(frozen, BusinessMetric.result),
    businessValue(
      (await finance.closedBusinessPeriod(unresolved))!,
      BusinessMetric.result,
    ),
  );
  for (final (revision, cause) in [
    (0, StocktakeCause.shortage),
    (1, StocktakeCause.found),
  ]) {
    try {
      await review(EntityId(correctionId()), revision, cause);
      throw StateError('Invalid stock review accepted');
    } on AppError catch (error) {
      verifyInvestor('stockCauseReviewInvalid', error.message);
    }
  }
  await review(EntityId(correctionId()), 1, StocktakeCause.shortage);
  final reapplied = await finance.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  verifyInvestor(
    financeMicros(75000),
    businessValue(reapplied, BusinessMetric.stockLoss),
  );
  verifyInvestor(
    financeMicros(283000),
    businessValue(reapplied, BusinessMetric.result),
  );
  verifyInvestor(
    businessValue(unresolved, BusinessMetric.funds),
    businessValue(reapplied, BusinessMetric.funds),
  );
  verifyInvestor(95, (await app.inventory.detail(stock)).quantity);
  checkpoint?.call('archive semantic validation');
  await db.read(BackupValidation.validateWeb);
  return close;
}
