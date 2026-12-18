import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_pieces.dart';
import 'package:kasir_app/features/cashier/application/sale_refund_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_platform/kasir_platform.dart';

import 'm513_payment_fixture.dart' show idr, paymentError;

Future<Map<String, Object?>> m513RefundFixFixture(
  Directory parent,
  DatabaseCoordinator Function(String path, int schema) open, {
  KasirPlatform platform = const KasirPlatform(),
  Future<void> Function(AppServices app, EntityId refundId)? verifyRestore,
  Future<void> Function(AppServices app)? verifyExports,
}) async {
  final root = await parent.createTemp('m513_refund_fix_');
  final path = '${root.path}/fixture.db';
  var db = open(path, 70);
  final clock = StoreClock(now: () => DateTime.utc(2026, 12, 18, 8));
  AppServices appFor() =>
      AppServices(db, clock: clock, backupPlatform: platform);
  var app = appFor();
  try {
    await app.management.configure('SYNTHETIC REFUND FIX', '0001', '0001');
    await app.management.unlock('0001');
    final policy = await app.paymentSettings.readMethods();
    await app.paymentSettings.saveCapabilities(
      custom: true,
      fees: true,
      revision: policy.revision,
    );
    for (final (name, kind, fee) in [
      ('Transfer BCA', PaymentKind.transfer, 3000),
      ('Transfer Mandiri', PaymentKind.transfer, 0),
      ('QRIS GoPay', PaymentKind.qris, 0),
      ('Transfer BRI', PaymentKind.transfer, 0),
    ]) {
      await app.paymentSettings.saveMethod(
        PaymentInstrument(
          id: '',
          kind: kind,
          name: name,
          rule: ProcessingRule([ProcessingBand(fixed: fee)]),
        ),
        generation: db.generation,
      );
    }
    final choices = await app.checkout.paymentMethods();
    PaymentInstrument named(String name) =>
        choices.singleWhere((entry) => entry.name == name);
    final bca = named('Transfer BCA'), mandiri = named('Transfer Mandiri');
    final gopay = named('QRIS GoPay'), bri = named('Transfer BRI');
    final product = await app.inventory.create(
      ProductInput(name: 'Fixture goods', sellingPrice: idr(1000000)),
      initialQuantity: 30,
      unitCost: CostAmount.fromMoney(idr(900000)),
    );
    await app.paymentSettings.saveAdmin(
      AdminRule(
        revision: 0,
        enabled: true,
        label: 'Fixture admin',
        currency: CurrencyPolicy.forCode('IDR'),
        fixed: 2000,
      ),
      generation: db.generation,
    );
    var cart = await app.cart.open();
    var nextOrder = 0;
    Future<SaleReceipt> sell(
      List<PaymentInstrument> methods, {
      int units = 1,
    }) async {
      if (nextOrder++ > 0) cart = await app.cart.next(cart.id);
      cart = await app.cart.add(cart.id, product, units: units);
      final total = cart.total.amountMinor;
      final parts = [
        for (final (i, method) in methods.indexed)
          NonCashTender(
            NonCashMethod.forKind(method.kind),
            idr(
              methods.length == 1
                  ? total
                  : i == 0
                  ? 10000
                  : total - 10000,
            ),
            instrumentId: method.id,
            instrumentRevision: method.revision,
          ).confirm(cart.id, cart.revision, total, total, 0),
      ];
      return app.checkout.submit(
        cart.id,
        cart.revision,
        CheckoutInput(
          cash: true,
          tender: idr(parts.isEmpty ? total : 0),
          nonCash: parts.firstOrNull,
          additionalPayments: parts.skip(1).toList(),
          adminReview: cart.adminCharge!.review,
        ),
      );
    }

    Future<EntityId> returnUnits(
      SaleReceipt sale,
      int units,
      String key,
      int expected,
    ) async {
      final sold = (await app.saleReturns.lookup(sale.number)).items.single;
      final quote = await app.saleReturns.preview(sale.id, [
        SaleReturnSelection(sold.id, units, SaleReturnCondition.good),
      ]);
      expect(quote.refundDue.amountMinor, expected);
      return (await app.saleReturns.post(
        quote,
        operationKey: key,
        reason: 'Synthetic return',
      )).id;
    }

    Future<OriginalPayment> source(
      EntityId returned,
      PaymentInstrument method,
    ) async => (await app.saleRefunds.originalMethods(
      returned,
    )).singleWhere((entry) => entry.methodId == method.id);

    final first = await sell([bca]);
    final initial = await app.reports.summary(await app.reports.currentMonth());
    expect(
      initial.profitAfterFeesMicros,
      BigInt.from(97000 * CostAmount.scale),
    );
    expect(initial.paymentFees!.adminNet, 2000);
    final kept = await sell([bca]);
    final legacyReturn = await returnUnits(first, 1, 'legacy-return', 1002000);
    final legacySource = await source(legacyReturn, bca);
    final legacy = await app.saleRefunds.settle(
      legacyReturn,
      SaleRefundIntent(SaleRefundMethod.external, original: legacySource),
      operationKey: 'legacy',
    );
    Future<List<Object?>> paymentFacts() => db.read(
      (sql) async => [
        for (final table in [
          'payments',
          'payment_events',
          'payment_allocations',
        ])
          await sql.query(table, orderBy: 'rowid'),
      ],
    );
    final beforeMigration = await paymentFacts();
    await db.close();
    db = open(path, 71);
    app = appFor();
    await app.management.unlock('0001');
    cart = await app.cart.read(cart.id);
    expect(await paymentFacts(), beforeMigration);
    expect(
      (await app.saleRefunds.feeDetail(legacy.id)).receipt.instrument?.id,
      bca.id,
    );
    expect(
      (await app.saleRefunds.settle(
        legacyReturn,
        SaleRefundIntent(SaleRefundMethod.external, original: legacySource),
        operationKey: 'legacy',
      )).id,
      legacy.id,
    );
    await db.read(BackupValidation.validateWeb);
    final configured = await app.saleRefunds.methods();
    expect(
      configured.map((entry) => entry.id),
      containsAll([bca.id, mandiri.id, gopay.id, bri.id, 'qris', 'transfer']),
    );

    Future<SaleRefundReceipt> payOut(
      EntityId returned,
      PaymentInstrument actual,
      String key, {
      OriginalPayment? original,
    }) async {
      final intent = SaleRefundIntent(
        SaleRefundMethod.external,
        instrument: (id: actual.id, revision: actual.revision),
        original: original,
      );
      final result = await app.saleRefunds.settle(
        returned,
        intent,
        operationKey: key,
      );
      expect(result.instrument, (
        id: actual.id,
        kind: actual.kind,
        name: actual.name,
        revision: actual.revision,
      ));
      expect(result.original?.paymentId, original?.paymentId);
      expect(result.original?.ordinal, original?.ordinal);
      expect(result.drawerEvent, isNull);
      expect(
        (await app.saleRefunds.settle(returned, intent, operationKey: key)).id,
        result.id,
      );
      await expectLater(
        app.saleRefunds.settle(
          returned,
          intent,
          operationKey: '$key-duplicate',
        ),
        throwsA(paymentError('m54RefundUnavailable')),
      );
      return result;
    }

    final same = await returnUnits(kept, 1, 'same-return', 1002000);
    await payOut(same, bca, 'same', original: await source(same, bca));
    final partialSale = await sell([bca], units: 2);
    final partial = await returnUnits(
      partialSale,
      1,
      'partial-return',
      1000000,
    );
    final changed = await payOut(
      partial,
      mandiri,
      'different',
      original: await source(partial, bca),
    );
    final rest = await returnUnits(partialSale, 1, 'remainder-return', 1002000);
    await app.saleRefunds.settle(
      rest,
      SaleRefundIntent(
        SaleRefundMethod.external,
        original: await source(rest, bca),
      ),
      operationKey: 'unknown-actual',
    );
    final cashSale = await sell([]);
    final cashReturn = await returnUnits(
      cashSale,
      1,
      'cash-sale-return',
      1002000,
    );
    final cashSource = (await app.saleRefunds.originalMethods(
      cashReturn,
    )).single;
    expect(cashSource.methodId, 'cash');
    await payOut(cashReturn, bri, 'cash-to-bank', original: cashSource);
    final mixed = await sell([bca, bri]);
    final mixedReturn = await returnUnits(mixed, 1, 'mixed-return', 1002000);
    final mixedSource = await source(mixedReturn, bca);
    expect(mixedSource.availableMinor, 10000);
    final mixedFacts = await paymentFacts();
    await payOut(mixedReturn, mandiri, 'mixed', original: mixedSource);
    expect(await paymentFacts(), mixedFacts);
    final cashPayoutSale = await sell([gopay]);
    final historicalSale = await sell([gopay]);
    final cashPayoutReturn = await returnUnits(
      cashPayoutSale,
      1,
      'bank-cash-return',
      1002000,
    );
    final drawer = await app.cashDrawer.context();
    final pieces = CashPieces(drawer.currency, {100000: 10, 2000: 1});
    final session = await app.cashDrawer.open(
      operationKey: 'open-fixture',
      expected: drawer,
      opening: pieces,
      reason: 'Synthetic float',
    );
    final cashPayout = await app.saleRefunds.settle(
      cashPayoutReturn,
      SaleRefundIntent(
        SaleRefundMethod.cash,
        session: session,
        outgoing: pieces,
        original: await source(cashPayoutReturn, gopay),
      ),
      operationKey: 'actual-cash',
    );
    expect(cashPayout.drawerEvent, isNotNull);
    expect(cashPayout.instrument?.id, 'cash');
    expect(
      (await app.cashDrawer.context())
          .session!
          .balance
          .pieces
          .total
          .amountMinor,
      0,
    );

    final historicalReturn = await returnUnits(
      historicalSale,
      1,
      'historical-return',
      1002000,
    );
    await app.paymentSettings.saveMethod(
      PaymentInstrument(
        id: gopay.id,
        kind: gopay.kind,
        name: 'QRIS GoPay archived',
        revision: gopay.revision,
        active: false,
      ),
      generation: db.generation,
    );
    expect(
      (await app.saleRefunds.methods()).map((entry) => entry.id),
      isNot(contains(gopay.id)),
    );
    final old = await source(historicalReturn, gopay);
    expect(old.archived, true);
    for (final invalid in [
      const SaleRefundIntent(SaleRefundMethod.external, historical: true),
      SaleRefundIntent(
        SaleRefundMethod.external,
        historical: true,
        original: mixedSource,
      ),
      SaleRefundIntent(
        SaleRefundMethod.external,
        instrument: (id: gopay.id, revision: gopay.revision),
        original: old,
      ),
    ]) {
      await expectLater(
        app.saleRefunds.settle(
          historicalReturn,
          invalid,
          operationKey: 'bad-archive',
        ),
        throwsA(paymentError('m513Changed')),
      );
    }
    final historical = await app.saleRefunds.settle(
      historicalReturn,
      SaleRefundIntent(
        SaleRefundMethod.external,
        historical: true,
        original: old,
      ),
      operationKey: 'historical',
    );
    expect(historical.instrument?.name, gopay.name);
    expect(historical.instrument?.revision, gopay.revision);

    final paymentBeforeFees = await paymentFacts();
    final reportBeforeFees = await app.reports.summary(
      await app.reports.currentMonth(),
    );
    final feesBefore = reportBeforeFees.paymentFees!;
    expect(
      feesBefore.methods
          .where((entry) => entry.id == mandiri.id)
          .single
          .refunds,
      2002000,
    );
    expect(
      feesBefore.methods.where((entry) => entry.id == null).single.refunds,
      1002000,
    );
    expect(
      feesBefore.methods.where((entry) => entry.id == 'cash').single.refunds,
      1002000,
    );
    expect(feesBefore.unknownRefundFees, 8);
    expect(feesBefore.confirmedRefundFees, 0);

    final initialFee = await app.saleRefunds.feeDetail(changed.id);
    expect(initialFee.revision, 0);
    expect(initialFee.amount, isNull);
    const purpose = SaleRefundService.feePurpose;
    expect(() => app.management.claimFresh(purpose), throwsA(isA<AppError>()));
    await app.management.reauthenticate('0001', 'security');
    await expectLater(
      app.saleRefunds.recordFee(
        changed.id,
        idr(1),
        expectedRevision: 0,
        expectedGeneration: db.generation,
        operationKey: 'wrong-purpose',
        reason: 'Rejected',
        proof: app.management.claimFresh('security'),
      ),
      throwsA(isA<AppError>()),
    );
    await app.management.reauthenticate('0001', purpose);
    final staleProof = app.management.claimFresh(purpose);
    app.management.lock();
    await expectLater(
      app.saleRefunds.recordFee(
        changed.id,
        idr(1),
        expectedRevision: 0,
        expectedGeneration: db.generation,
        operationKey: 'locked-owner',
        reason: 'Rejected',
        proof: staleProof,
      ),
      throwsA(isA<AppError>()),
    );
    await expectLater(
      app.saleRefunds.feeDetail(changed.id),
      throwsA(isA<AppError>()),
    );
    await app.management.unlock('0001');
    Future<RefundFeeDetail> observe(
      Money? value,
      int revision,
      String key,
    ) async {
      await app.management.reauthenticate('0001', purpose);
      return app.saleRefunds.recordFee(
        changed.id,
        value,
        expectedRevision: revision,
        expectedGeneration: db.generation,
        operationKey: key,
        reason: 'Verified fixture $key',
        proof: app.management.claimFresh(purpose),
      );
    }

    expect((await observe(idr(0), 0, 'zero')).amount?.amountMinor, 0);
    final zero = await app.reports.summary(await app.reports.currentMonth());
    expect(zero.paymentFees!.unknownRefundFees, 7);
    expect(zero.paymentFees!.confirmedRefundFees, 0);
    expect((await observe(idr(2500), 1, 'positive')).revision, 2);
    expect((await observe(idr(2500), 1, 'positive')).revision, 2);
    await expectLater(
      observe(idr(2500), 1, 'stale'),
      throwsA(paymentError('m513Changed')),
    );
    final feeReport = await app.reports.summary(
      await app.reports.currentMonth(),
    );
    expect(feeReport.paymentFees!.confirmedRefundFees, 2500);
    expect(feeReport.paymentFees!.unknownRefundFees, 7);
    expect(
      feeReport.paymentFees!.methods
          .singleWhere((row) => row.id == mandiri.id)
          .confirmedRefundFees,
      2500,
    );
    expect(
      feeReport.profitAfterFeesMicros,
      reportBeforeFees.profitAfterFeesMicros,
    );
    expect(feeReport.paymentFees!.estimatedFee, feesBefore.estimatedFee);
    expect(feeReport.refundsMinor, reportBeforeFees.refundsMinor);
    expect(await paymentFacts(), paymentBeforeFees);
    expect((await app.reports.reconcile()).consistent, isTrue);
    await db.read(DatabaseValidation.integrity);
    await db.read(BackupValidation.validateWeb);
    await verifyRestore?.call(app, changed.id);
    await verifyExports?.call(app);
    return {
      'schema': 71,
      'refunds': 8,
      'confirmedMinor': 2500,
      'unknownFees': 7,
      'actualMethod': changed.instrument?.name,
      'sourceMethod': changed.original?.name,
      'originalMdrPreserved': true,
    };
  } finally {
    await db.close();
    await root.delete(recursive: true);
  }
}
