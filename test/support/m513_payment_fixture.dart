import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/features/settings/application/qris_asset_service.dart';
import 'package:kasir_platform/kasir_platform.dart';

Money idr(int minor) => Money(minor, 'IDR', 0);
Matcher paymentError(String key) =>
    isA<AppError>().having((error) => error.message, 'message', key);

Future<Map<String, Object?>> m513Fixture(
  Directory parent,
  DatabaseCoordinator Function(String path, int schema) open, {
  KasirPlatform platform = const KasirPlatform(),
  Future<void> Function(AppServices app, SaleReceipt sale)? verifyArchive,
  Future<void> Function(AppServices app, SaleReceipt sale)? verifyLegacy,
}) async {
  final root = await parent.createTemp('m513_payments_');
  final path = '${root.path}/m513_fixture.db';
  final clock = StoreClock(now: () => DateTime.utc(2026, 12, 18, 8));
  var database = open(path, 69);
  try {
    AppServices appFor(DatabaseCoordinator db) =>
        AppServices(db, clock: clock, backupPlatform: platform);
    final baseline = appFor(database);
    await baseline.management.configure(
      'SYNTHETIC PAYMENT MASTER',
      '0001',
      '0001',
    );
    await baseline.management.unlock('0001');
    final item = await baseline.inventory.create(
      ProductInput(name: 'Synthetic service', sellingPrice: idr(300000)),
      initialQuantity: 100,
      unitCost: CostAmount.fromMoney(idr(250000)),
    );
    final member = (await baseline.members.create(
      const MemberInput(name: 'Fixture member', phone: '081230000013'),
      requestId: const IdGenerator().next(),
    )).id;
    Future<QrisImageAsset> makeImage(int shade) async {
      final bitmap = image.Image(width: 64, height: 64);
      image.fill(bitmap, color: image.ColorRgb8(shade, shade, shade));
      return QrisAssetService.normalize(
        Uint8List.fromList(image.encodePng(bitmap)),
      );
    }

    final legacyImage = await makeImage(20);
    await baseline.qrisAssets.save(legacyImage, expectedHash: null);
    var cart = await baseline.cart.open();
    cart = await baseline.cart.add(cart.id, item);
    final legacyTender = NonCashTender(
      NonCashMethod.qris,
      idr(300000),
    ).confirm(cart.id, cart.revision, 300000, 300000, 0);
    final legacy = await baseline.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(cash: true, tender: idr(0), nonCash: legacyTender),
    );
    final prior = (await baseline.digitalReceipts.document(
      legacy.id,
      history: false,
      language: 'en',
    )).text;
    await verifyLegacy?.call(baseline, legacy);
    await database.close();
    database = open(path, 70);
    final app = appFor(database);
    await app.management.unlock('0001');
    expect((await app.paymentSettings.readAdmin()).rule, isNull);
    expect((await app.qrisAssets.ownerImage())!.hash, legacyImage.hash);
    expect(
      (await app.digitalReceipts.document(
        legacy.id,
        history: false,
        language: 'en',
      )).text,
      prior,
    );
    await database.read(DatabaseValidation.integrity);
    await database.read(BackupValidation.validateWeb);
    final migrated = await database.read((sql) => sql.query('payment_events'));
    expect(migrated.single['method_id'], 'qris');
    expect(migrated.single['fee_status'], 'unknown');

    final firstSettings = await app.paymentSettings.readMethods();
    await app.paymentSettings.saveCapabilities(
      custom: true,
      fees: true,
      revision: firstSettings.revision,
    );
    final qris = firstSettings.methods.singleWhere(
      (method) => method.id == 'qris',
    );
    Future<void> save(PaymentInstrument method) =>
        app.paymentSettings.saveMethod(method, generation: database.generation);
    await save(
      PaymentInstrument(
        id: qris.id,
        kind: qris.kind,
        name: qris.name,
        revision: qris.revision,
        rule: ProcessingRule.qrisTemplate(micro: true),
      ),
    );
    await save(
      PaymentInstrument(
        id: '',
        kind: PaymentKind.qris,
        name: 'QRIS Fixture',
        order: 2,
        rule: ProcessingRule([const ProcessingBand(rate: 3000)]),
      ),
    );
    await save(
      PaymentInstrument(
        id: '',
        kind: PaymentKind.debitCard,
        name: 'Fixture Debit',
        order: 3,
        rule: ProcessingRule([const ProcessingBand(fixed: 10)]),
      ),
    );
    await expectLater(
      save(
        const PaymentInstrument(
          id: '',
          kind: PaymentKind.transfer,
          name: 'qris elsewhere',
        ),
      ),
      throwsA(paymentError('m513Invalid')),
    );
    final available = await app.checkout.paymentMethods();
    final custom = available.singleWhere(
      (method) => method.name == 'QRIS Fixture',
    );
    final card = available.singleWhere(
      (method) => method.name == 'Fixture Debit',
    );
    final customImage = await makeImage(33);
    await app.qrisAssets.save(
      customImage,
      expectedHash: null,
      methodId: custom.id,
    );
    expect(
      (await app.qrisAssets.ownerImage(methodId: custom.id))!.hash,
      customImage.hash,
    );
    expect((await app.qrisAssets.ownerImage())!.hash, legacyImage.hash);

    final currency = cart.currency;
    AdminRule rule(
      int revision, {
      bool enabled = true,
      int fixed = 2000,
      int rate = 0,
    }) => AdminRule(
      revision: revision,
      enabled: enabled,
      label: 'Fixture service fee',
      currency: currency,
      fixed: fixed,
      rate: rate,
      scope: AdminScope.selected,
      products: {item.value},
    );
    app.management.lock();
    await expectLater(
      app.paymentSettings.saveAdmin(rule(0), generation: database.generation),
      throwsA(isA<AppError>()),
    );
    await app.management.unlock('0001');
    await app.paymentSettings.saveAdmin(
      rule(0),
      generation: database.generation,
    );

    cart = await app.cart.next(cart.id);
    cart = await app.cart.add(cart.id, item, units: 2);
    expect(cart.merchandiseTotal.amountMinor, 600000);
    expect(cart.total.amountMinor, 602000);
    NonCashTender receipt(
      PaymentInstrument method,
      CartSnapshot quote,
      int value,
    ) =>
        NonCashTender(
          NonCashMethod.forKind(method.kind),
          idr(value),
          instrumentId: method.id,
          instrumentRevision: method.revision,
        ).confirm(
          quote.id,
          quote.revision,
          quote.total.amountMinor,
          quote.total.amountMinor,
          0,
        );
    CheckoutInput pay(
      CartSnapshot quote,
      List<NonCashTender> parts, {
      String? administration,
    }) => CheckoutInput(
      cash: true,
      tender: idr(0),
      tenderRaw: '0',
      nonCash: parts.first,
      additionalPayments: parts.skip(1).toList(),
      adminReview: administration ?? quote.adminCharge!.review,
    );
    final input = pay(cart, [receipt(custom, cart, 602000)]);
    await expectLater(
      app.checkout.submit(
        cart.id,
        cart.revision,
        pay(cart, [receipt(custom, cart, 602000)], administration: 'forged'),
      ),
      throwsA(paymentError('m513Changed')),
    );
    final interrupted = CheckoutService(
      database,
      app.checkout.store,
      testStage: (stage) async {
        if (stage == 'payment') {
          throw StateError('synthetic rollback after payments');
        }
      },
    );
    await expectLater(
      interrupted.submit(cart.id, cart.revision, input),
      throwsStateError,
    );
    expect(
      await database.read((db) => db.query('administration_charges')),
      isEmpty,
    );
    expect((await app.cart.read(cart.id)).completedId, isNull);
    final watched = Stopwatch()..start();
    final sale = await app.checkout.submit(cart.id, cart.revision, input);
    final submitUs = watched.elapsedMicroseconds;
    expect(
      (await app.checkout.submit(cart.id, cart.revision, input)).id,
      sale.id,
    );
    expect(sale.adminAmount, 2000);
    expect(sale.paymentNames.single.name, custom.name);
    final events = await database.read(
      (db) => db.query(
        'payment_events',
        where: 'method_id=?',
        whereArgs: [custom.id],
      ),
    );
    expect(events.single['fee_minor'], 1806);
    expect(events.single['amount_minor'], 602000);
    final beforeEdit = (await app.digitalReceipts.document(
      sale.id,
      history: false,
      language: 'en',
    )).text;
    expect(beforeEdit, contains('Fixture service fee'));
    expect(beforeEdit, isNot(contains('MDR')));
    final summary = await app.reports.summary(await app.reports.currentMonth());
    expect(summary.salesMinor, 900000);
    expect(summary.paymentFees!.adminNet, 2000);
    expect(summary.paymentFees!.estimatedFee, 1806);
    expect(summary.paymentFees!.unknownGross, 300000);
    expect(summary.profitAfterFeesMicros, isNull);
    await verifyArchive?.call(app, sale);

    await save(
      PaymentInstrument(
        id: custom.id,
        kind: custom.kind,
        name: 'Archived fixture QRIS',
        revision: custom.revision,
        active: false,
        rule: ProcessingRule([const ProcessingBand(rate: 7000)]),
      ),
    );
    expect(
      (await app.checkout.paymentMethods()).any(
        (method) => method.id == custom.id,
      ),
      false,
    );
    await app.paymentSettings.saveAdmin(
      rule(1, enabled: false),
      generation: database.generation,
    );
    expect(
      (await app.digitalReceipts.document(
        sale.id,
        history: false,
        language: 'en',
      )).text,
      beforeEdit,
    );

    final sold = (await app.saleReturns.lookup(sale.number)).items.single;
    for (var turn = 0; turn < 2; turn++) {
      final quote = await app.saleReturns.preview(sale.id, [
        SaleReturnSelection(sold.id, 1, SaleReturnCondition.good),
      ]);
      expect(quote.net.amountMinor, turn == 0 ? 300000 : 302000);
      final returned = await app.saleReturns.post(
        quote,
        operationKey: 'm513-return-$turn',
        reason: 'Synthetic return',
      );
      final original = (await app.saleRefunds.originalMethods(
        returned.id,
      )).single;
      expect(original.name, custom.name);
      expect(original.availableMinor, turn == 0 ? 602000 : 302000);
      final refund = SaleRefundIntent(
        SaleRefundMethod.external,
        original: original,
      );
      final settled = await app.saleRefunds.settle(
        returned.id,
        refund,
        operationKey: 'm513-refund-$turn',
      );
      expect(
        (await app.saleRefunds.settle(
          returned.id,
          refund,
          operationKey: 'm513-refund-$turn',
        )).id,
        settled.id,
      );
    }

    cart = await app.cart.next(cart.id);
    cart = await app.cart.add(cart.id, item);
    final stale = cart;
    await app.paymentSettings.saveAdmin(
      rule(2, fixed: 0, rate: 10000),
      generation: database.generation,
    );
    await expectLater(
      app.checkout.submit(
        stale.id,
        stale.revision,
        CheckoutInput(
          mode: PaymentMode.debt,
          customer: CustomerChoice(id: member),
        ),
      ),
      throwsA(paymentError('m513Changed')),
    );
    cart = await app.cart.read(cart.id);
    final transfer = available.singleWhere((method) => method.id == 'transfer');
    final split = pay(cart, [
      receipt(card, cart, 100000),
      receipt(transfer, cart, 203000),
    ]);
    await app.cart.saveInput(cart.id, cart.revision, split);
    final draft = await app.cart.read(cart.id);
    expect(draft.input.additionalPayments.single.id, 'transfer');
    expect(draft.input.nonCash!.reviewed, isNull);
    final splitSale = await app.checkout.submit(cart.id, cart.revision, split);
    expect(splitSale.paymentNames.map((event) => event.amount), [
      100000,
      203000,
    ]);

    for (var index = 0; index < 2; index++) {
      cart = await app.cart.next(cart.id);
      cart = await app.cart.add(cart.id, item);
      final debt = await app.checkout.submit(
        cart.id,
        cart.revision,
        CheckoutInput(
          mode: PaymentMode.debt,
          customer: CustomerChoice(id: member),
          adminReview: cart.adminCharge!.review,
        ),
      );
      expect(debt.outstanding, 303000);
    }
    final plan = await app.receivables.preview(member, idr(606000));
    expect(plan.allocations.length, 2);
    final repayment = CashPaymentIntent(
      source: CashPaymentSource.external,
      instrumentId: card.id,
      instrumentRevision: card.revision,
    );
    final payment = await app.receivables.record(plan, cash: repayment);
    expect(await app.receivables.record(plan, cash: repayment), payment);
    final related = await database.read(
      (db) => db.query(
        'payment_events',
        where: 'payment_id=?',
        whereArgs: [payment.value],
      ),
    );
    expect(related.single['fee_minor'], 10);
    expect(related.single['amount_minor'], 606000);
    expect((await app.reports.reconcile()).consistent, true);
    await database.read(DatabaseValidation.integrity);
    await database.read(BackupValidation.validateWeb);
    return {
      'schema': 70,
      'legacySchema': 69,
      'feeMinor': 1806,
      'estimatedNetMinor': 600194,
      'splitExternal': 2,
      'repaymentAllocations': plan.allocations.length,
      'paymentFeeOnce': related.single['fee_minor'],
      'adminRefundMinor': 2000,
      'submitUs': submitUs,
    };
  } finally {
    await database.close();
    await root.delete(recursive: true);
  }
}
