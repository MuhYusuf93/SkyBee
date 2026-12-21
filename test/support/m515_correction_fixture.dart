import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';

import 'm515_finance_fixture.dart';

const drawerCash = CashPaymentIntent(source: CashPaymentSource.drawer);
const externalCash = CashPaymentIntent(source: CashPaymentSource.external);
const correctionPin = '0001';
String correctionId() => const IdGenerator().next().value;

Future<String> correctionAccount(
  AppServices app,
  String name,
  String kind,
) async {
  await app.finance.saveAccount(
    generation: app.database.generation,
    name: name,
    kind: kind,
  );
  return (await app.finance.summary()).accounts.singleWhere(
        (r) => r['name'] == name,
      )['id']
      as String;
}

Future<void> correctionMap(
  AppServices app,
  String account, {
  String method = 'cash',
}) async {
  final current = (await app.finance.mappings()).singleWhere(
    (r) => r['id'] == method,
  );
  final target = (await app.finance.summary()).accounts.singleWhere(
    (r) => r['id'] == account,
  );
  await app.management.reauthenticate(correctionPin, financePurpose);
  await app.finance.map(
    generation: app.database.generation,
    method: method,
    methodRevision: current['revision'] as int,
    previousEpoch: current['epoch'] as int?,
    account: account,
    accountRevision: target['revision'] as int,
    proof: app.management.claimFresh(financePurpose),
  );
}

Future<int> correctionActivate(
  AppServices app,
  Map<String, int?> accounts,
) async {
  final preview = await app.finance.previewOpening();
  await app.management.reauthenticate(correctionPin, financePurpose);
  return app.finance.activate(
    preview,
    accounts,
    proof: app.management.claimFresh(financePurpose),
  );
}

Future<EntityId> correctionProduct(AppServices app) => app.inventory.create(
  ProductInput(name: 'Public finance item', sellingPrice: financeMoney(100000)),
  initialQuantity: 20,
  unitCost: CostAmount.fromMoney(financeMoney(40000)),
);

Future<SaleReceipt> correctionSale(
  AppServices app,
  EntityId product, {
  EntityId? member,
  bool debt = false,
  bool cash = true,
}) async {
  final cart = await financeCart(app, product);
  return app.checkout.submit(
    cart.id,
    cart.revision,
    CheckoutInput(
      mode: debt ? PaymentMode.debt : PaymentMode.paid,
      cash: cash && !debt,
      tender: cash && !debt ? financeMoney(100000) : null,
      tenderRaw: cash && !debt ? '100000' : '',
      customer: CustomerChoice(id: member),
    ),
  );
}

typedef CorrectionSeed = ({
  String first,
  String second,
  String idle,
  String moved,
  EntityId product,
  EntityId legacySale,
});

/// Use production V73 schema and services so the donor carries the actual
/// legacy trigger text and the exact pre-correction cash classification.
Future<CorrectionSeed> seedV73(AppServices app) async {
  await app.management.configure(
    'SYNTHETIC CORRECTION',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final product = await correctionProduct(app);
  await correctionSale(app, product);
  final first = await correctionAccount(app, 'Cash A', 'drawer');
  final second = await correctionAccount(app, 'Cash B', 'drawer');
  await correctionMap(app, first);
  await correctionActivate(app, {first: 500000, second: 0});
  final legacy = await correctionSale(app, product);
  await correctionSale(app, product, cash: false);
  await correctionMap(app, second);
  final idle = await correctionAccount(app, 'Idle account', 'bank');
  final moved = await correctionAccount(app, 'Moved account', 'bank');
  await correctionMap(app, moved, method: 'transfer');
  final cart = await financeCart(app, product);
  await app.checkout.submit(
    cart.id,
    cart.revision,
    CheckoutInput(
      cash: true,
      tender: financeMoney(0),
      tenderRaw: '0',
      nonCash: await transferPart(app, cart),
    ),
  );
  expect((await app.finance.summary()).balance[first], financeMicros(500000));
  return (
    first: first,
    second: second,
    idle: idle,
    moved: moved,
    product: product,
    legacySale: legacy.id,
  );
}

Future<NonCashTender> transferPart(AppServices app, CartSnapshot cart) async {
  final method = (await app.checkout.paymentMethods()).singleWhere(
    (x) => x.id == 'transfer',
  );
  return NonCashTender(
    NonCashMethod.transfer,
    financeMoney(100000),
    instrumentId: method.id,
    instrumentRevision: method.revision,
  ).confirm(cart.id, cart.revision, 100000, 100000, 0);
}

Future<void> exerciseV74Cash(
  AppServices app,
  EntityId product,
  String account,
) async {
  final db = app.database;
  final before = (await app.finance.summary()).balance[account] ?? BigInt.zero;
  final cash = await correctionSale(app, product);
  final sale = await app.finance.detail('sale:${cash.id.value}', db.generation);
  expect(
    sale.lines.singleWhere((x) => x['account_key'] == account)['minor'],
    100000,
  );
  expect(
    sale.lines.singleWhere((x) => x['account_key'] == 'cogs')['minor'],
    40000,
  );
  expect(
    (await app.finance.summary()).balance[account],
    before + financeMicros(100000),
  );
  final returnedItem = (await app.saleReturns.lookup(cash.number)).items.single;
  final preview = await app.saleReturns.preview(cash.id, [
    SaleReturnSelection(returnedItem.id, 1, SaleReturnCondition.good),
  ]);
  final returned = await app.saleReturns.post(
    preview,
    operationKey: correctionId(),
    reason: 'Public return',
  );
  final refund = await app.saleRefunds.settle(
    returned.id,
    const SaleRefundIntent(SaleRefundMethod.cash),
    operationKey: correctionId(),
  );
  final payout = await app.finance.detail(
    'refund:${refund.id.value}',
    db.generation,
  );
  expect(
    payout.lines.singleWhere((x) => x['account_key'] == account)['minor'],
    -100000,
  );
  expect((await app.finance.summary()).balance[account], before);
  final cancel = await correctionSale(app, product);
  final reversalKey = correctionId();
  Future<EntityId> reverse() => app.corrections.cancelSale(
    cancel.id,
    operationKey: reversalKey,
    reason: 'Public cancel',
    goodsReturned: true,
    moneyHandled: true,
    cash: drawerCash,
  );
  expect(await reverse(), await reverse());
  expect((await app.finance.summary()).balance[account], before);
  expect(await db.read((sql) => sql.query('cash_drawer_events')), isEmpty);
}
