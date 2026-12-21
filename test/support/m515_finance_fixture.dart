import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/application/sale_refund_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/suppliers/domain/supplier_invoice.dart';
import 'package:kasir_app/features/suppliers/application/supplier_service.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';

typedef FinanceFixtureSeed = ({
  EntityId product,
  EntityId member,
  EntityId invoice,
});
Money financeMoney(int n) => Money(n, 'IDR', 0);
BigInt financeMicros(int minor) =>
    BigInt.from(minor) * BigInt.from(CostAmount.scale);

Future<CartSnapshot> financeCart(
  AppServices app,
  EntityId id, {
  int quantity = 1,
}) async {
  var cart = await app.cart.open();
  if (cart.completedId != null) cart = await app.cart.next(cart.id);
  cart = await app.cart.add(cart.id, id);
  return quantity == 1 ? cart : app.cart.quantity(cart.id, id, quantity);
}

Future<FinanceFixtureSeed> seedFinance(AppServices app) async {
  await app.management.configure('SYNTHETIC FINANCE', '0001', '0001');
  await app.management.unlock('0001');
  final supplier = await app.inventory.saveMaster(
    MasterKind.supplier,
    'Sample supplier',
  );
  await app.suppliers.saveTerms(supplier, 0, allowsCredit: true);
  final product = await app.inventory.create(
    ProductInput(
      name: 'Sample tracked item',
      sellingPrice: financeMoney(100000),
    ),
    initialQuantity: 0,
  );
  final receipt = await app.inventory.receive(
    product,
    20,
    CostAmount.fromMoney(financeMoney(50000)),
    supplierId: supplier,
    operationKey: 'finance-opening-receipt',
  );
  final invoice = await app.suppliers.createInvoice(
    receipt,
    SupplierInvoiceInput(
      invoiceDate: CalendarDate('2026-01-01'),
      dueDate: CalendarDate('2026-12-31'),
      terms: SupplierInvoiceTerms.credit,
    ),
    operationKey: 'finance-opening-invoice',
  );
  final member = (await app.members.create(
    const MemberInput(name: 'Synthetic member', phone: '081230000018'),
    requestId: const IdGenerator().next(),
  )).id;
  final cart = await financeCart(app, product);
  await app.checkout.submit(
    cart.id,
    cart.revision,
    CheckoutInput(
      mode: PaymentMode.debt,
      customer: CustomerChoice(id: member),
    ),
  );
  return (product: product, member: member, invoice: invoice.id);
}

Future<Map<String, Object?>> exerciseFinance(
  AppServices app,
  FinanceFixtureSeed seed, {
  bool full = true,
}) async {
  final db = app.database;
  await app.management.unlock('0001');
  final owner = app.management;
  final finance = app.finance;
  final schema = db.schemaVersion;
  expect(schema, anyOf(73, 74));
  expect((await finance.journal()).entries, isEmpty);
  final zero = BigInt.zero;
  Future<void> auth() => owner.reauthenticate('0001', financePurpose);

  for (final (name, kind) in [
    ('Bank A', 'bank'),
    ('Bank B', 'bank'),
    ('QRIS', 'pending'),
    ('Laci', 'drawer'),
  ]) {
    await finance.saveAccount(
      generation: db.generation,
      name: name,
      kind: kind,
    );
  }
  final accounts = {
    for (final row in (await finance.summary()).accounts) row['name']: row,
  };
  String account(String name) => accounts[name]!['id'] as String;
  Future<void> map(String instrument, String target) async {
    final method = (await finance.mappings()).singleWhere(
      (row) => row['id'] == instrument,
    );
    await auth();
    await finance.map(
      generation: db.generation,
      method: instrument,
      methodRevision: method['revision'] as int,
      previousEpoch: method['epoch'] as int?,
      account: account(target),
      accountRevision: accounts[target]!['revision'] as int,
      proof: owner.claimFresh(financePurpose),
    );
  }

  await map('transfer', 'Bank A');
  await map('qris', 'QRIS');
  await map('cash', 'Laci');

  final stale = await finance.previewOpening();
  expect(
    stale.positions.singleWhere((p) => p.key == 'inventory').value,
    financeMicros(950000),
  );
  expect(
    stale.positions.singleWhere((p) => p.key == 'supplierPayable').value,
    financeMicros(-1000000),
  );
  expect(
    stale.positions.singleWhere((p) => p.key == 'receivable').value,
    financeMicros(100000),
  );
  final inputs = {
    account('Bank A'): 0,
    account('Bank B'): null,
    account('QRIS'): 0,
    account('Laci'): 0,
  };
  final method = (await app.checkout.paymentMethods()).singleWhere(
    (x) => x.id == 'transfer',
  );
  Future<EntityId> collect(int amount) async => app.receivables.record(
    await app.receivables.preview(seed.member, financeMoney(amount)),
    cash: CashPaymentIntent(
      source: CashPaymentSource.external,
      instrumentId: method.id,
      instrumentRevision: method.revision,
    ),
  );
  await collect(10000);
  await auth();
  await expectLater(
    finance.activate(stale, inputs, proof: owner.claimFresh(financePurpose)),
    throwsA(anything),
  );
  final preview = await finance.previewOpening();
  expect(
    preview.positions.singleWhere((p) => p.key == 'receivable').value,
    financeMicros(90000),
  );
  await auth();
  final cutoff = await finance.activate(
    preview,
    inputs,
    proof: owner.claimFresh(financePurpose),
  );
  if (full) {
    await auth();
    expect(
      await finance.activate(
        preview,
        inputs,
        proof: owner.claimFresh(financePurpose),
      ),
      cutoff,
    );
  }
  var summary = await finance.summary();
  expect(summary.balance['goods'] ?? zero, zero);
  expect(summary.balance[account('Bank A')], zero);
  expect(summary.balance.containsKey(account('Bank B')), false);

  final first = await collect(90000);
  summary = await finance.summary();
  expect(summary.balance[account('Bank A')], financeMicros(90000));
  expect(summary.balance['receivable'], zero);
  expect(summary.balance['goods'] ?? zero, zero);
  final collection = await finance.detail(
    'collection:${first.value}',
    db.generation,
  );
  expect(
    collection.lines.map((row) => row['account_key']),
    unorderedEquals([account('Bank A'), 'receivable']),
  );

  final tax = TaxSettings(app.paymentSettings);
  final policy = await tax.load()
    ..enabled = true
    ..pkp = PkpStatus.pkp
    ..fallback = 'standard'
    ..admin = 'outside'
    ..inclusive = false;
  policy.rules.add(
    const TaxRule(
      'standard',
      'PPN',
      TaxKind.ppn,
      1200,
      numerator: 11,
      denominator: 12,
      from: 1738368000000,
    ),
  );
  await tax.confirm(policy, {}, (await tax.preview(policy, {})).proof);

  final cart = await financeCart(app, seed.product, quantity: 2);
  final qris = (await app.checkout.paymentMethods()).singleWhere(
    (x) => x.id == 'qris',
  );
  NonCashTender instrument(PaymentInstrument m, int n) =>
      NonCashTender(
        NonCashMethod.forKind(m.kind),
        financeMoney(n),
        instrumentId: m.id,
        instrumentRevision: m.revision,
      ).confirm(
        cart.id,
        cart.revision,
        cart.total.amountMinor,
        cart.total.amountMinor,
        0,
      );
  final input = CheckoutInput(
    cash: true,
    tender: financeMoney(72000),
    tenderRaw: '72000',
    nonCash: instrument(qris, 100000),
    additionalPayments: [instrument(method, 50000)],
    taxReview: cart.tax!.review,
  );
  if (full) {
    final interrupted = CheckoutService(
      db,
      app.paymentSettings.store,
      testStage: (stage) async {
        if (stage == 'audit') throw StateError('Synthetic rollback');
      },
    );
    await expectLater(
      interrupted.submit(cart.id, cart.revision, input),
      throwsStateError,
    );
    expect((await finance.summary()).balance['goods'] ?? zero, zero);
  }
  final sale = await app.checkout.submit(cart.id, cart.revision, input);
  expect(sale.total.amountMinor, 222000);
  expect(
    (await app.checkout.submit(cart.id, cart.revision, input)).id,
    sale.id,
  );
  final saleJournal = await finance.detail(
    'sale:${sale.id.value}',
    db.generation,
  );
  Map<Object?, Object?> amounts(List<Map<String, Object?>> lines) => {
    for (final line in lines) line['account_key']: line['minor'],
  };
  expect(amounts(saleJournal.lines), {
    account('Bank A'): 50000,
    account('QRIS'): 100000,
    (schema >= 74 ? account('Laci') : 'unassigned'): 72000,
    'goods': -200000,
    'tax': -22000,
    'cogs': 100000,
    'inventory': -100000,
  });
  await map('transfer', 'Bank B');
  expect(
    amounts(
      (await finance.detail('sale:${sale.id.value}', db.generation)).lines,
    ),
    amounts(saleJournal.lines),
  );
  final item = (await app.saleReturns.lookup(sale.number)).items.single;
  final plan = await app.saleReturns.preview(sale.id, [
    SaleReturnSelection(item.id, 1, SaleReturnCondition.good),
  ]);
  final returned = await app.saleReturns.post(
    plan,
    operationKey: 'finance-return-1',
    reason: 'Synthetic return',
  );
  expect(returned.net.amountMinor, 111000);
  expect(
    amounts(
      (await finance.detail(
        'saleReturn:${returned.id.value}',
        db.generation,
      )).lines,
    ),
    {
      'goods': 100000,
      'tax': 11000,
      'refundPayable': -111000,
      'inventory': 50000,
      'cogs': -50000,
    },
  );
  final refund = await app.saleRefunds.settle(
    returned.id,
    const SaleRefundIntent(SaleRefundMethod.external),
    operationKey: 'finance-refund-1',
  );
  expect(
    amounts(
      (await finance.detail('refund:${refund.id.value}', db.generation)).lines,
    ),
    {'refundPayable': 111000, 'unassigned': -111000},
  );
  if (full) {
    var revision = 0;
    for (final amount in <int?>[0, 700, 300, null, 200]) {
      await owner.reauthenticate('0001', SaleRefundService.feePurpose);
      await app.saleRefunds.recordFee(
        refund.id,
        amount == null ? null : financeMoney(amount),
        expectedRevision: revision,
        expectedGeneration: db.generation,
        operationKey: 'finance-fee-${revision++}',
        reason: 'Synthetic fee observation',
        proof: owner.claimFresh(SaleRefundService.feePurpose),
      );
    }
    expect(
      (await finance.summary()).balance['providerCost'],
      financeMicros(200),
    );
  }
  final invoice = await app.suppliers.invoice(seed.invoice);
  final payment = await app.suppliers.payInvoice(
    seed.invoice,
    invoice.revision,
    SupplierPaymentInput(
      amount: financeMoney(250000),
      date: CalendarDate('2026-01-01'),
      source: SupplierPaymentSource.bank,
    ),
    operationKey: 'finance-supplier-payment',
  );
  expect(
    amounts(
      (await finance.detail(
        'supplierPayment:${payment.value}',
        db.generation,
      )).lines,
    ),
    {'supplierPayable': 250000, 'unassigned': -250000},
  );
  final suffix = (await finance.summary()).balance;
  expect(suffix['goods'], financeMicros(-100000));
  expect(suffix['cogs'], financeMicros(50000));
  expect(suffix['tax'], financeMicros(-11000));
  expect(suffix['supplierPayable'], financeMicros(-750000));
  expect(suffix['refundPayable'], zero);

  if (full) {
    for (final preset in StoreProfileTemplate.values) {
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(template: preset),
      );
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(reset: true),
      );
      expect((await finance.summary()).balance, suffix);
      expect((await tax.load()).enabled, true);
    }
  }
  await db.read(BackupValidation.validateWeb);
  owner.lock();
  await expectLater(finance.summary(), throwsA(anything));
  await owner.unlock('0001');
  return {
    'cutoff': cutoff,
    'purchaseOpening': 1000000,
    'openingInventory': 950000,
    'collection': 90000,
    'sale': 222000,
    'goods': 200000,
    'tax': 22000,
    'returnCorrection': 111000,
    'supplierPayment': 250000,
    'actualFee': full ? 200 : null,
  };
}
