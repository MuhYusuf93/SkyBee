import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/finance_schema.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/core/domain/value_types.dart';

import 'm515_correction_fixture.dart';
import 'm515_finance_fixture.dart';

Future<FreshActionProof> manualProof(AppServices app) async {
  await app.management.reauthenticate(correctionPin, financePurpose);
  return app.management.claimFresh(financePurpose);
}

Future<void> enableManual(AppServices app, {int cashier = 0}) async =>
    app.finance.saveManualPolicy(
      generation: app.database.generation,
      expected: await app.finance.manualPolicy(),
      flags: 63,
      cashierFlags: cashier,
      proof: await manualProof(app),
    );

ManualFinanceInput manualInput(
  ManualFinanceKind kind,
  String account, {
  String? destination,
  String? operation,
  String? category,
  int amount = 10000,
  int? effective,
  String? residual,
  BigInt? balance,
  bool confirmed = false,
  String? session,
  CashPieces? pieces,
}) => ManualFinanceInput(
  operation: operation ?? correctionId(),
  kind: kind,
  account: account,
  destination: destination,
  category: kind.categorized
      ? category ??
            (kind == ManualFinanceKind.income
                ? 'seed:commission'
                : 'seed:interestExpense')
      : null,
  money: financeMoney(amount),
  zone: 'Asia/Jakarta',
  effectiveAt: effective,
  residualAccount: residual,
  expectedResidual: balance,
  confirmedMovement: confirmed,
  session: session,
  pieces: pieces,
);

Future<void> exerciseManualFinance(AppServices app) async {
  await app.management.configure(
    'SYNTHETIC MANUAL',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final drawer = await correctionAccount(app, 'Named drawer', 'drawer');
  final bank = await correctionAccount(app, 'Bank', 'bank');
  final pending = await correctionAccount(app, 'Pending', 'pending');
  final cutoff = await correctionActivate(app, {
    drawer: 0,
    bank: 0,
    pending: null,
  });
  await correctionMap(app, drawer);
  final generation = app.database.generation;
  expect((await app.finance.manualPolicy()).flags, 0);
  expect(await app.finance.cashierManualFlags(), 0);
  await enableManual(app);
  expect(await app.finance.manualCategories(), hasLength(17));
  final income = manualInput(ManualFinanceKind.income, drawer);
  await Future.wait([
    app.finance.postManual(income, generation: generation),
    app.finance.postManual(income, generation: generation),
  ]);
  for (final kind in ManualFinanceKind.values.where(
    (kind) => kind != ManualFinanceKind.income,
  )) {
    await app.finance.postManual(
      manualInput(
        kind,
        drawer,
        destination: kind == ManualFinanceKind.transfer ? bank : null,
      ),
      generation: generation,
      proof: kind.categorized ? null : await manualProof(app),
    );
  }
  await expectLater(
    app.finance.postManual(
      manualInput(ManualFinanceKind.expense, pending),
      generation: generation,
    ),
    throwsA(isA<AppError>()),
  );
  await expectLater(
    app.finance.postManual(
      manualInput(ManualFinanceKind.expense, drawer, effective: cutoff - 1),
      generation: generation,
    ),
    throwsA(isA<AppError>()),
  );
  await expectLater(
    app.finance.postManual(
      manualInput(ManualFinanceKind.expense, drawer),
      generation: generation,
      cashier: true,
    ),
    throwsA(isA<AppError>()),
  );
  await enableManual(app, cashier: 2);
  expect(await app.finance.cashierManualFlags(), 2);
  expect(
    (await app.finance.manualOptions(
      ManualFinanceKind.expense,
      cashier: true,
    )).accounts.single['id'],
    drawer,
  );
  await expectLater(
    app.finance.postManual(
      manualInput(ManualFinanceKind.expense, bank),
      generation: generation,
      cashier: true,
    ),
    throwsA(isA<AppError>()),
  );
  await app.finance.postManual(
    manualInput(ManualFinanceKind.expense, drawer),
    generation: generation,
    cashier: true,
  );
  final before = (await app.finance.summary()).balance;
  expect(before[drawer], financeMicros(-30000));
  expect(before[bank], financeMicros(10000));
  expect(before['goods'], isNull);
  expect(before['otherIncome'], financeMicros(-10000));
  expect(before['operatingExpense'], financeMicros(20000));
  expect(before['ownerCapital'], financeMicros(-10000));
  expect(before['ownerWithdrawal'], financeMicros(10000));
  expect(before['loanPrincipal'], BigInt.zero);
  expect(before['businessAsset'], financeMicros(10000));
  final history = await app.finance.journal(
    filter: const FinanceHistoryFilter(manual: true),
  );
  expect(history.entries, hasLength(9));
  expect(
    (await app.finance.journal(
      filter: const FinanceHistoryFilter(category: 'seed:commission'),
    )).entries,
    hasLength(1),
  );
  expect(
    await app.database.read((db) => db.query('cash_drawer_events')),
    isEmpty,
  );

  final revised = manualInput(ManualFinanceKind.income, bank, amount: 17000);
  await app.finance.postManual(
    revised,
    generation: generation,
    proof: await manualProof(app),
    replaces: income.operation,
    reason: 'Correct receiving account',
  );
  expect(
    (await app.finance.journal(
      filter: const FinanceHistoryFilter(status: 'corrected'),
    )).entries.single['source_id'],
    income.operation,
  );
  final reverse = correctionId();
  for (var attempt = 0; attempt < 2; attempt++) {
    await app.finance.reverseManual(
      id: revised.operation,
      operation: reverse,
      reason: 'Duplicate external report',
      generation: generation,
      proof: await manualProof(app),
    );
  }
  expect((await app.finance.summary()).balance['otherIncome'], BigInt.zero);
  final transfer = (await app.finance.journal(
    filter: const FinanceHistoryFilter(kind: 'transfer'),
  )).entries.single;
  expect(
    (await app.finance.detail(transfer['id'] as String, generation)).lines,
    hasLength(2),
  );
  await app.database.read(FinanceValidation.validate);
}

Future<void> exerciseManualDrawer(AppServices app) async {
  await app.management.configure(
    'SYNTHETIC DRAWER',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final drawer = await correctionAccount(app, 'Tracking drawer', 'drawer');
  final bank = await correctionAccount(app, 'Bank', 'bank');
  await correctionActivate(app, {drawer: 100000, bank: 100000});
  await correctionMap(app, drawer);
  await enableManual(app);
  final generation = app.database.generation;
  final money = CurrencyPolicy.forCode('IDR');
  final pieces = CashPieces(money, {10000: 1});
  final opening = CashPieces(money, {10000: 10});
  final context = await app.cashDrawer.context();
  await app.management.reauthenticate(correctionPin, "security");
  await app.cashDrawer.configure(
    CashDrawerMode.audit,
    context.storePolicy.revision,
  );
  await app.cashDrawer.open(
    operationKey: correctionId(),
    opening: opening,
    expected: await app.cashDrawer.context(),
    reason: "",
  );
  final session = (await app.cashDrawer.context()).session!.id.value;
  final income = manualInput(
    ManualFinanceKind.income,
    drawer,
    session: session,
    pieces: pieces,
  );
  await app.finance.postManual(income, generation: generation);
  await app.finance.postManual(income, generation: generation);
  for (final (source, target) in [(drawer, bank), (bank, drawer)]) {
    await app.finance.postManual(
      manualInput(
        ManualFinanceKind.transfer,
        source,
        destination: target,
        session: session,
        pieces: pieces,
      ),
      generation: generation,
      proof: await manualProof(app),
    );
  }
  await expectLater(
    app.finance.reverseManual(
      id: income.operation,
      operation: correctionId(),
      reason: 'Closed physical correction boundary',
      generation: generation,
      proof: await manualProof(app),
    ),
    throwsA(isA<AppError>()),
  );
  final balance = (await app.cashDrawer.context())
      .session!
      .balance
      .pieces
      .total
      .amountMinor;
  expect(balance, 110000);
  expect((await app.finance.summary()).balance[drawer], financeMicros(110000));
  expect(
    await app.database.read((db) => db.query('cash_drawer_events')),
    hasLength(3),
  );
  expect(
    (await app.finance.journal(
      filter: const FinanceHistoryFilter(kind: 'drawer'),
    )).entries,
    isEmpty,
  );
  await app.database.read(FinanceValidation.validate);
}

Future<(String, String)> seedArchivedResidual(AppServices app) async {
  expect(app.database.schemaVersion, financeVersion);
  await app.management.configure(
    'SYNTHETIC RESIDUAL',
    correctionPin,
    correctionPin,
  );
  await app.management.unlock(correctionPin);
  final first = await correctionAccount(app, 'Drawer A', 'drawer');
  final second = await correctionAccount(app, 'Drawer B', 'drawer');
  await correctionMap(app, first);
  await correctionActivate(app, {first: 0, second: 0});
  final product = await correctionProduct(app);
  await correctionSale(app, product);
  await correctionMap(app, second);
  await app.finance.archive(
    generation: app.database.generation,
    id: first,
    revision: 1,
    proof: await manualProof(app),
  );
  expect((await app.finance.summary()).balance[first], BigInt.zero);
  return (first, second);
}

Future<void> exerciseArchivedResidual(
  AppServices app,
  (String, String) accounts,
) async {
  final (first, second) = accounts;
  await app.management.unlock(correctionPin);
  final generation = app.database.generation;
  final before = await app.finance.summary();
  expect(before.archivedResiduals.single['id'], first);
  expect(before.archivedRecordedTotal, financeMicros(100000));
  expect(before.balance[second], BigInt.zero);
  await enableManual(app);
  expect(
    (await app.finance.manualOptions(
      ManualFinanceKind.transfer,
    )).accounts.map((a) => a['id']),
    isNot(contains(first)),
  );
  await expectLater(
    app.finance.postManual(
      manualInput(ManualFinanceKind.transfer, first, destination: second),
      generation: generation,
      proof: await manualProof(app),
    ),
    throwsA(isA<AppError>()),
  );
  final resolve = manualInput(
    ManualFinanceKind.transfer,
    first,
    destination: second,
    amount: 100000,
    residual: first,
    balance: before.archivedRecordedTotal,
    confirmed: true,
  );
  await app.finance.postManual(
    resolve,
    generation: generation,
    proof: await manualProof(app),
  );
  final after = await app.finance.summary();
  expect(after.archivedResiduals, isEmpty);
  expect(after.accounts.singleWhere((a) => a['id'] == first)['archived'], 1);
  expect(after.balance[first], BigInt.zero);
  expect(after.balance[second], financeMicros(100000));
  expect(
    await app.database.read((db) => db.query('finance_cash_corrections')),
    hasLength(1),
  );
  expect(
    await app.database.read((db) => db.query('cash_drawer_events')),
    isEmpty,
  );
  await app.finance.reverseManual(
    id: resolve.operation,
    operation: correctionId(),
    reason: 'Transfer was already recorded',
    generation: generation,
    proof: await manualProof(app),
  );
  expect(
    (await app.finance.summary()).archivedRecordedTotal,
    financeMicros(100000),
  );
  await app.database.read(FinanceValidation.validate);
}
