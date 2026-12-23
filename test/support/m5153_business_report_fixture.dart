import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';
import 'm5151_manual_fixture.dart';

final businessDay = CalendarDate('2026-12-24');
final businessPeriod = (first: businessDay, last: businessDay);

/// Bulk inserts in the disposable load database follow the canonical manual
/// posting trigger. Functional acceptance uses the public service separately.
Future<Map<String, Object?>> seedBusinessReportLoad(
  AppServices app,
  int count,
) async {
  final seed = await app.database.read(
    (db) async => (await db.query(
      'finance_manual_transactions',
      where: "kind='income'",
    )).single,
  );
  await app.database.transaction((db) async {
    final row = Map<String, Object?>.from(seed)..remove('sequence');
    final batch = db.batch();
    for (var n = 0; n < count; n++) {
      final id = '51530000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
      batch.insert('finance_manual_transactions', {...row, 'id': id});
      batch.rawInsert(
        'INSERT INTO finance_manual_lines SELECT * FROM $manualFinanceLegs WHERE id=?',
        [id],
      );
      batch.insert('finance_manual_postings', {
        'id': id,
        'time_zone': 'Asia/Jakarta',
      });
    }
    await batch.apply(noResult: true);
  });
  return seed;
}

void _equal(Object? actual, Object? expected, {String? reason}) {
  if (actual != expected) {
    throw StateError(
      '${reason ?? 'Business report fixture'} expected $expected, got $actual',
    );
  }
}

BigInt? businessValue(BusinessReportSnapshot s, BusinessMetric m) =>
    s.rows.singleWhere((r) => r.metric == m).micros;

Future<String> businessFacts(AppServices app) => app.database.read((db) async {
  final facts = <Object>[];
  for (final table in [
    'finance_journal_entries',
    'finance_journal_lines',
    'finance_accounts',
    'finance_settlements',
    'finance_settlement_allocations',
    'finance_reconciliations',
    'finance_statement_matches',
    'sale_transactions',
    'sale_transaction_items',
    'payments',
    'store_feature_policy',
  ]) {
    facts.add(await db.query(table, orderBy: '1,2'));
  }
  return sha256.convert(utf8.encode(jsonEncode(facts))).toString();
});

Future<
  ({String drawer, String bank, String provider, String other, EntityId member})
>
seedBusinessReports(AppServices app, void Function(DateTime) time) async {
  time(DateTime.utc(2026, 12, 23, 12));
  final service = app.finance;
  await app.management.configure(
    '=SYNTHETIC FINANCE',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final generation = app.database.generation;
  final drawer = await correctionAccount(app, 'Drawer', 'drawer');
  final bank = await correctionAccount(app, ('=Bank ' * 9).trim(), 'bank');
  final provider = await correctionAccount(app, 'QRIS', 'pending');
  final other = await correctionAccount(app, 'Archive reserve', 'reserve');
  await correctionMap(app, drawer);
  await correctionMap(app, provider, method: 'qris');
  final settings = await service.businessReportPolicy();
  _equal(settings.flags, 0);
  await service.saveBusinessReportPolicy(
    7,
    expected: settings,
    generation: generation,
    proof: await manualProof(app),
  );
  _equal((await service.businessReportContext()).active, false);
  await correctionActivate(app, {
    drawer: 500000,
    bank: 990000,
    provider: 0,
    other: 10000,
  });
  await enableManual(app);
  await service.saveSettlementProvider(
    provider,
    bank,
    dueDays: 2,
    revision: 0,
    generation: generation,
    proof: await manualProof(app),
  );
  await service.saveSettlementFlags(
    127,
    expected: await service.settlementFlags(),
    generation: generation,
    proof: await manualProof(app),
  );
  time(DateTime.utc(2026, 12, 23, 17, 1));
  final member = (await app.members.create(
    const MemberInput(name: 'Synthetic member', phone: '081230000018'),
    requestId: const IdGenerator().next(),
  )).id;
  Future<void> sale(
    int price,
    int? cost,
    PaymentMode mode, {
    String? method,
  }) async {
    final product = await app.inventory.create(
      ProductInput(
        name: 'Synthetic item $price',
        sellingPrice: financeMoney(price),
      ),
      initialQuantity: 1,
      unitCost: cost == null ? null : CostAmount.fromMoney(financeMoney(cost)),
    );
    final cart = await financeCart(app, product);
    final tenderMethod = method == null
        ? null
        : (await app.checkout.paymentMethods()).singleWhere(
            (p) => p.id == method,
          );
    final tender = tenderMethod == null
        ? null
        : NonCashTender(
            NonCashMethod.forKind(tenderMethod.kind),
            financeMoney(price),
            instrumentId: tenderMethod.id,
            instrumentRevision: tenderMethod.revision,
          ).confirm(cart.id, cart.revision, price, price, 0);
    await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        mode: mode,
        cash: mode != PaymentMode.debt,
        tender: mode == PaymentMode.debt
            ? null
            : financeMoney(tender == null ? price : 0),
        tenderRaw: mode == PaymentMode.debt
            ? ''
            : tender == null
            ? '$price'
            : '0',
        nonCash: tender,
        customer: CustomerChoice(id: mode == PaymentMode.debt ? member : null),
      ),
    );
  }

  await sale(300000, 180000, PaymentMode.paid);
  await sale(400000, 240000, PaymentMode.paid, method: 'qris');
  await sale(300000, 180000, PaymentMode.debt);
  final pending = await service.businessReport(
    BusinessReport.overview,
    businessPeriod,
  );
  _equal(businessValue(pending, BusinessMetric.pending), financeMicros(400000));
  _equal(businessValue(pending, BusinessMetric.funds), financeMicros(1800000));
  final receipt = (await service.pendingReceipts(provider)).rows.single;
  final payout = FinanceSettlementRequest(
    id: correctionId(),
    provider: provider,
    revision: 1,
    destination: bank,
    at: app.management.clock.milliseconds,
    zone: 'Asia/Jakarta',
    declared: 400000,
    net: 393000,
    mdr: 7000,
    evidence: 'Synthetic statement',
    reference: 'Synthetic payout',
    allocations: [
      (
        entry: receipt['entry_id'] as String,
        leg: receipt['leg'] as String,
        amount: 400000,
        remaining: 400000,
      ),
    ],
  );
  await service.prepareSettlement(payout, generation: generation);
  await service.submitSettlement(
    payout.id,
    generation: generation,
    proof: await manualProof(app),
  );
  await service.finishSettlement(
    payout.id,
    generation: generation,
    discard: false,
  );
  for (final (kind, amount) in [
    (ManualFinanceKind.income, 20000),
    (ManualFinanceKind.expense, 100000),
    (ManualFinanceKind.capital, 200000),
    (ManualFinanceKind.withdrawal, 50000),
  ]) {
    await service.postManual(
      manualInput(kind, bank, amount: amount),
      generation: generation,
      proof: kind.categorized ? null : await manualProof(app),
    );
  }
  return (
    drawer: drawer,
    bank: bank,
    provider: provider,
    other: other,
    member: member,
  );
}

Future<void> verifyBusinessAmounts(AppServices app) async {
  final service = app.finance;
  final profit = await service.businessReport(
    BusinessReport.profit,
    businessPeriod,
  );
  final cash = await service.businessReport(
    BusinessReport.cash,
    businessPeriod,
  );
  final position = await service.businessReport(
    BusinessReport.position,
    businessPeriod,
  );
  final obligations = await service.businessReport(
    BusinessReport.obligations,
    businessPeriod,
  );
  for (final (snapshot, metric, value) in [
    (profit, BusinessMetric.sales, 1000000),
    (profit, BusinessMetric.cost, 600000),
    (profit, BusinessMetric.gross, 400000),
    (profit, BusinessMetric.income, 20000),
    (profit, BusinessMetric.expense, 100000),
    (profit, BusinessMetric.fee, 7000),
    (profit, BusinessMetric.result, 313000),
    (cash, BusinessMetric.operating, 613000),
    (cash, BusinessMetric.financing, 150000),
    (cash, BusinessMetric.netMovement, 763000),
    (cash, BusinessMetric.funds, 2263000),
    (position, BusinessMetric.receivable, 300000),
    (obligations, BusinessMetric.pending, 0),
  ]) {
    _equal(
      businessValue(snapshot, metric),
      financeMicros(value),
      reason: metric.name,
    );
  }
  _equal(
    cash.balances
        .where((b) => b.kind != 'pending')
        .fold<BigInt>(BigInt.zero, (sum, b) => sum + b.opening),
    financeMicros(1500000),
  );
  final operating = await service.businessDetails(
    cash,
    BusinessMetric.operating,
  );
  _equal(
    operating.rows.singleWhere((r) => r.kind == 'settlement').micros,
    financeMicros(393000),
  );
  _equal(operating.rows.length, 4);
  final fees = await service.businessDetails(profit, BusinessMetric.fee);
  _equal(fees.rows.single.micros, financeMicros(7000));
  await app.database.read((db) async {
    await DatabaseValidation.integrity(db);
    await FinanceValidation.validate(db);
  });
}
