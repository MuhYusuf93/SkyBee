import 'dart:convert';

import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';
import 'm5151_manual_fixture.dart';
import 'm5153_business_report_fixture.dart';
import 'm5155_investor_fixture.dart';

CalendarDate _day(int month, int day) => CalendarDate(
  '2026-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}',
);

Future<void> _rejected(Future<void> Function() action) async {
  try {
    await action();
  } on AppError {
    return;
  }
  throw StateError('Synthetic invalid tax operation succeeded');
}

/// Valid operational sources, covering backdating, a real reduction after
/// settlement, stale preview, exact aggregate posting and reversal.
Future<Map<String, int>> exerciseTaxRefinement(
  AppServices app,
  void Function(DateTime) setTime, {
  bool measureLoad = false,
  bool challengeBatchArchive = false,
}) async {
  void time(int month, int day, int hour) =>
      setTime(DateTime.utc(2026, month, day, hour));
  time(1, 1, 1);
  final finance = app.finance, db = app.database;
  await app.management.configure(
    'Synthetic temporal tax',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final bank = await correctionAccount(app, 'Tax settlement bank', 'bank');
  final drawer = await correctionAccount(app, 'Tax test drawer', 'drawer');
  await correctionMap(app, drawer);
  await finance.saveBusinessReportPolicy(
    7,
    expected: await finance.businessReportPolicy(),
    generation: db.generation,
    proof: await manualProof(app),
  );
  await correctionActivate(app, {bank: 3000000, drawer: 0});
  final tax = TaxSettings(app.paymentSettings);
  final profile = await tax.load();
  profile.rules.add(
    const TaxRule(
      'fixture-2026-tax',
      'Synthetic collected tax',
      TaxKind.custom,
      1000,
      from: 0,
    ),
  );
  profile
    ..enabled = true
    ..pkp = PkpStatus.nonPkp
    ..fallback = 'fixture-2026-tax'
    ..admin = 'outside';
  await tax.confirm(profile, {}, (await tax.preview(profile, {})).proof);
  final product = await app.inventory.create(
    ProductInput(
      name: 'Synthetic collected SKU',
      sellingPrice: financeMoney(110000),
    ),
    initialQuantity: 5,
    unitCost: CostAmount.fromMoney(financeMoney(60000)),
  );
  Future<SaleReceipt> sell() async {
    final cart = await financeCart(app, product);
    return app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(taxReview: cart.tax!.review),
    );
  }

  time(1, 1, 3);
  final sale = await sell();
  final source = (await finance.recordedTaxSources()).single;
  verifyInvestor(10000, source.remaining);
  Future<void> pay(
    int date,
    int amount,
    String operation, {
    String? reverses,
  }) async => finance.settleRecordedTax(
    operation: operation,
    generation: db.generation,
    proof: await manualProof(app),
    sale: source.sale,
    component: source.component,
    account: bank,
    money: financeMoney(amount),
    day: _day(1, date),
    reference: 'Synthetic bank evidence',
    reason: 'Synthetic temporal check',
    reverses: reverses,
  );
  final original = correctionId();
  time(1, 20, 3);
  await pay(20, 10000, original);
  time(1, 25, 3);
  await pay(25, 10000, correctionId(), reverses: original);
  time(1, 26, 3);
  final invalid = correctionId();
  await _rejected(() => pay(10, 8000, invalid));
  verifyInvestor(10000, (await finance.recordedTaxSources()).single.remaining);
  final valid = correctionId();
  await pay(26, 5000, valid);
  await pay(26, 5000, valid);
  final returnSource = await app.saleReturns.lookup(sale.code!.qr);
  time(1, 29, 3);
  final period = (first: _day(1, 1), last: _day(1, 30));
  final beforeReturn = await finance.businessReport(
    BusinessReport.overview,
    period,
  );
  await app.saleReturns.post(
    await app.saleReturns.preview(sale.id, [
      SaleReturnSelection(
        returnSource.items.single.id,
        1,
        SaleReturnCondition.good,
      ),
    ]),
    operationKey: correctionId(),
    reason: 'Synthetic tax reduction after payment',
  );
  final afterReturn = await finance.businessReport(
    BusinessReport.overview,
    period,
  );
  verifyInvestor(
    businessValue(beforeReturn, BusinessMetric.funds),
    businessValue(afterReturn, BusinessMetric.funds),
  );
  verifyInvestor(BigInt.from(5000), await finance.recordedTaxOverpayment());
  verifyInvestor(
    financeMicros(5000),
    businessValue(afterReturn, BusinessMetric.taxOverpaid),
  );
  time(2, 1, 3);
  await sell();
  time(2, 2, 3);
  await sell();
  final scope = (
    identity: (await finance.recordedTaxIdentities()).single,
    period: (first: _day(2, 1), last: _day(2, 2)),
    day: _day(2, 2),
  );
  final preview = await finance.previewTaxBatch(scope);
  verifyInvestor(2, preview.count);
  verifyInvestor(BigInt.from(20000), preview.available);
  final batch = correctionId();
  Future<void> batchPay(
    String id,
    TaxBatchPreview? p, {
    String? reverses,
  }) async => finance.settleTaxBatch(
    operation: id,
    generation: db.generation,
    proof: await manualProof(app),
    scope: scope,
    preview: p,
    account: bank,
    money: financeMoney(15000),
    reference: 'Synthetic aggregate payment',
    reason: 'Synthetic collective trace',
    reverses: reverses,
  );
  final beforeBatch = await finance.businessReport(
    BusinessReport.overview,
    scope.period,
  );
  final failed = correctionId();
  await db.transaction(
    (sql) => sql.execute('''CREATE TRIGGER fixture_mid_tax_payment
    BEFORE INSERT ON finance_tax_batch_allocations WHEN NEW.position=1
    BEGIN SELECT RAISE(ABORT,'synthetic_mid_batch'); END'''),
  );
  var rolledBack = false;
  try {
    await batchPay(failed, preview);
  } catch (error) {
    if (!error.toString().contains('synthetic_mid_batch')) rethrow;
    rolledBack = true;
  } finally {
    await db.transaction(
      (sql) => sql.execute('DROP TRIGGER fixture_mid_tax_payment'),
    );
  }
  verifyInvestor(true, rolledBack);
  verifyInvestor(
    0,
    (await db.read(
      (sql) =>
          sql.query('finance_tax_batches', where: 'id=?', whereArgs: [failed]),
    )).length,
  );
  await batchPay(batch, preview);
  await batchPay(batch, preview);
  await _rejected(() => batchPay(correctionId(), preview));
  final remaining = await finance.previewTaxBatch(scope);
  verifyInvestor(BigInt.from(5000), remaining.available);
  final children = await finance.taxBatchDetails(batch);
  verifyInvestor(10000, children.first['amount']);
  verifyInvestor(5000, children.last['amount']);
  final afterBatch = await finance.businessReport(
    BusinessReport.overview,
    scope.period,
  );
  verifyInvestor(
    businessValue(beforeBatch, BusinessMetric.funds)! - financeMicros(15000),
    businessValue(afterBatch, BusinessMetric.funds),
  );
  verifyInvestor(
    businessValue(beforeBatch, BusinessMetric.result),
    businessValue(afterBatch, BusinessMetric.result),
  );
  await batchPay(correctionId(), null, reverses: batch);
  verifyInvestor(
    BigInt.from(20000),
    (await finance.previewTaxBatch(scope)).available,
  );
  await db.read(BackupValidation.validateWeb);
  if (challengeBatchArchive) {
    final badArchive = Object();
    try {
      await db.transaction((sql) async {
        const trigger = 'finance_tax_batch_allocations_no_delete';
        final definition =
            (await sql.query(
                  'sqlite_master',
                  columns: ['sql'],
                  where: 'name=?',
                  whereArgs: [trigger],
                )).single['sql']
                as String;
        await sql.execute('DROP TRIGGER $trigger');
        await sql.delete(
          'finance_tax_batch_allocations',
          where: 'batch_id=? AND position=1',
          whereArgs: [batch],
        );
        await sql.execute(definition);
        try {
          await BackupValidation.validateWeb(sql);
        } on FormatException catch (error) {
          verifyInvestor('backupFinanceInvalid', error.message);
          throw badArchive;
        }
        throw StateError(
          'Restored a collective payment with a missing allocation',
        );
      });
    } catch (error) {
      if (!identical(error, badArchive)) rethrow;
    }
    await db.read(BackupValidation.validateWeb);
  }
  final rollback = Object();
  final backdate = DateTime.utc(
    2026,
    1,
    10,
    16,
    59,
    59,
    999,
  ).millisecondsSinceEpoch;
  final attemptedAt = DateTime.utc(2026, 1, 26, 3).millisecondsSinceEpoch;
  try {
    await db.transaction((sql) async {
      await sql.insert('finance_tax_settlements', {
        'id': invalid,
        'sale_id': source.sale,
        'component': source.component,
        'account_id': bank,
        'amount': 8000,
        'currency_code': 'IDR',
        'currency_scale': 0,
        'time_zone': 'Asia/Jakarta',
        'effective_at': backdate,
        'recorded_at': attemptedAt,
        'reference': 'Synthetic forged bank evidence',
        'reason': 'Synthetic archive chronology',
        'request': jsonEncode([
          source.sale,
          source.component,
          bank,
          8000,
          'IDR',
          0,
          '2026-01-10',
          'Synthetic forged bank evidence',
          'Synthetic archive chronology',
          null,
          null,
          null,
        ]),
      });
      await app.management.audit(sql, 'finance_tax_settled', entityId: invalid);
      try {
        await BackupValidation.validateWeb(sql);
      } on FormatException catch (error) {
        verifyInvestor('backupFinanceInvalid', error.message);
        throw rollback;
      }
      throw StateError('Synthetic chronology archive accepted');
    });
  } catch (error) {
    if (!identical(error, rollback)) rethrow;
  }
  await db.read(BackupValidation.validateWeb);
  if (!measureLoad) return {};
  time(3, 1, 3);
  return _measureTaxLoad(app, bank, scope.identity);
}

/// Add one paid collective allocation to the canonical V84 fixture before
/// exporting it. Verify its source and aggregate posting after replacement.
Future<String> postTaxArchiveFixture(AppServices app) async {
  final source = (await app.finance.recordedTaxSources()).single;
  final identity = (await app.finance.recordedTaxIdentities()).single;
  final options = await app.finance.businessFundingOptions();
  final bank =
      options.accounts.firstWhere((row) => row['kind'] == 'bank')['id']
          as String;
  final day = app.management.clock.today(options.zone);
  final scope = (identity: identity, period: businessPeriod, day: day);
  final preview = await app.finance.previewTaxBatch(scope);
  verifyInvestor(BigInt.from(4000), preview.available);
  final key = correctionId();
  await app.finance.settleTaxBatch(
    operation: key,
    generation: app.database.generation,
    proof: await manualProof(app),
    scope: scope,
    preview: preview,
    account: bank,
    money: financeMoney(1000),
    reference: 'Synthetic archive batch',
    reason: 'Synthetic archive payment',
  );
  final stillOpen = (await app.finance.recordedTaxSources()).single;
  verifyInvestor(source.sale, stillOpen.sale);
  verifyInvestor(3000, stillOpen.remaining);
  return key;
}

Future<void> verifyTaxArchiveFixture(AppServices app, String key) async {
  final entry = (await app.finance.taxBatchHistory()).single;
  verifyInvestor(key, entry['id']);
  verifyInvestor(1000, entry['amount']);
  verifyInvestor(1, entry['source_count']);
  final allocation = (await app.finance.taxBatchDetails(key)).single;
  final source = (await app.finance.recordedTaxSources()).single;
  verifyInvestor(source.sale, allocation['sale_id']);
  verifyInvestor(source.component, allocation['component']);
  verifyInvestor(3000, source.remaining);
}

/// Populate the existing source, tax and finance tables in a disposable
/// benchmark store. Operational signing/restore remains covered by the real
/// checkout fixtures above, before these synthetic load rows are added.
Future<Map<String, int>> _measureTaxLoad(
  AppServices app,
  String bank,
  TaxIdentity identity,
) async {
  final db = app.database, finance = app.finance;
  final at = app.management.clock.milliseconds;
  await db.transaction((sql) async {
    final source = (await sql.query('sale_taxes', limit: 1)).single;
    final sale = (await sql.query(
      'sale_transactions',
      where: 'id=?',
      whereArgs: [source['sale_transaction_id']],
    )).single;
    final item = (await sql.query(
      'sale_transaction_items',
      where: 'id=?',
      whereArgs: [source['item_id']],
    )).single;
    final draft = (await sql.query(
      'cart_drafts',
      where: 'id=?',
      whereArgs: [sale['draft_id']],
    )).single;
    final sourceEntry = (await sql.query(
      'finance_entries',
      where: "id='sale:'||?",
      whereArgs: [sale['id']],
    )).single;
    final writes = sql.batch();
    String id(int prefix, int index) =>
        '5161${prefix.toString().padLeft(4, '0')}-0000-4000-8000-${index.toString().padLeft(12, '0')}';
    for (var i = 1; i <= 1284; i++) {
      final order = id(11, i), detail = id(12, i), basket = id(13, i);
      final tax = i == 1284 ? 1999 : 1947;
      writes.insert('cart_drafts', {
        ...draft,
        'id': basket,
        'state': 'active',
        'completed_sale_transaction_id': null,
        'created_at': at,
        'updated_at': at,
      });
      writes.insert('sale_transactions', {
        ...sale,
        'id': order,
        'draft_id': basket,
        'checkout_key': order,
        'created_at': at,
      });
      writes.insert('sale_transaction_items', {
        ...item,
        'id': detail,
        'sale_transaction_id': order,
      });
      writes.insert('sale_taxes', {
        ...source,
        'sale_transaction_id': order,
        'component': detail,
        'item_id': detail,
        'included': tax,
      });
      writes.insert('finance_entries', {
        ...(Map.of(sourceEntry)..remove('sequence')),
        'id': 'sale:$order',
        'source_id': order,
        'source_at': at,
        'related_id': null,
      });
    }
    await writes.commit(noResult: true);
  });
  final scope = (
    identity: identity,
    period: (first: _day(3, 1), last: _day(3, 1)),
    day: _day(3, 1),
  );
  final clock = Stopwatch()..start();
  final preview = await finance.previewTaxBatch(scope);
  final previewMs = clock.elapsedMilliseconds;
  verifyInvestor(1284, preview.count);
  verifyInvestor(BigInt.from(2500000), preview.available);
  final operation = correctionId();
  Future<void> post(String id, TaxBatchPreview preview, int amount) async =>
      finance.settleTaxBatch(
        operation: id,
        generation: db.generation,
        proof: await manualProof(app),
        scope: scope,
        preview: preview,
        account: bank,
        money: financeMoney(amount),
        reference: 'Synthetic bulk payment',
        reason: 'Synthetic bulk reconciliation',
      );
  final before = await finance.businessReport(
    BusinessReport.overview,
    scope.period,
  );
  clock.reset();
  await post(operation, preview, 2000000);
  final commitMs = clock.elapsedMilliseconds;
  final left = await finance.previewTaxBatch(scope);
  verifyInvestor(BigInt.from(500000), left.available);
  clock.reset();
  final allocation = (await finance.taxBatchDetails(operation));
  final history = (await finance.taxBatchHistory()).first;
  final detailMs = clock.elapsedMilliseconds;
  verifyInvestor(30, allocation.length);
  verifyInvestor(1028, history['source_count']);
  final after = await finance.businessReport(
    BusinessReport.overview,
    scope.period,
  );
  verifyInvestor(
    businessValue(before, BusinessMetric.funds)! - financeMicros(2000000),
    businessValue(after, BusinessMetric.funds),
  );
  verifyInvestor(
    businessValue(before, BusinessMetric.result),
    businessValue(after, BusinessMetric.result),
  );
  final entry = await db.read(
    (sql) => sql.query(
      'finance_journal_lines',
      where: 'entry_id=? AND leg=?',
      whereArgs: ['tax-batch:$operation', 'funds'],
    ),
  );
  verifyInvestor(-2000000, entry.single['minor']);
  await post(correctionId(), left, 500000);
  verifyInvestor(BigInt.zero, (await finance.previewTaxBatch(scope)).available);
  return {
    'sources': 1284,
    'previewMs': previewMs,
    'commitMs': commitMs,
    'detailAndHistoryMs': detailMs,
  };
}
