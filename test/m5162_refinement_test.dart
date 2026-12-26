import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/cashier/presentation/cart_provider.dart';
import 'package:kasir_app/features/cashier/presentation/checkout_provider.dart';
import 'package:kasir_app/features/cashier_lock/domain/cashier_lock_policy.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:kasir_app/features/printer/application/print_queue_service.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m53_qr_label_queue_suite.dart' show LabelTransport;

Money idr(int amount) => Money(amount, 'IDR', 0);

final class _ReleaseFailure implements DatabaseGate {
  @override
  Future<T> run<T>(Future<T> Function() action) async {
    await action();
    throw const AppError('m3OperationFailed');
  }
}

final class _HeldRelease implements DatabaseGate {
  final entered = Completer<void>(), release = Completer<void>();

  @override
  Future<T> run<T>(Future<T> Function() action) async {
    final result = await action();
    entered.complete();
    await release.future;
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late AppServices app;
  late Directory fixture;
  late CartProvider cart;
  late EntityId product;

  ProductInput item(int amount) =>
      ProductInput(name: 'Synthetic reviewed item', sellingPrice: idr(amount));

  setUp(() async {
    fixture = await Directory.systemTemp.createTemp('skybee_m5162_review_');
    app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${fixture.path}/fixture.db',
      ),
    );
    await app.management.configure('Synthetic store', '0001', '0001');
    await app.management.unlock('0001');
    await app.settings.applyStoreProfile(
      await app.settings.previewStoreProfile(
        template: StoreProfileTemplate.advanced,
      ),
    );
    await app.pricing.saveCategory('Fixture category', 0, 1);
    product = await app.inventory.create(
      item(10000),
      initialQuantity: 5,
      unitCost: CostAmount.fromMoney(idr(4000)),
    );
    cart = CartProvider(app.cart);
    expect(await cart.open(), isTrue);
    expect(await cart.add(product), isTrue);
  });

  tearDown(() async {
    cart.dispose();
    await app.database.close();
    await fixture.delete(recursive: true);
  });

  test(
    'receipt, pack promotion, split payment, tax, points and historical refund conserve facts',
    () async {
      final sku = await app.inventory.create(
        ProductInput(
          name: 'Synthetic packed goods',
          sellingPrice: idr(10000),
          units: const [ProductUnitInput(label: 'Pack', factor: 2)],
        ),
        initialQuantity: 0,
        unitCost: CostAmount.fromMoney(idr(3000)),
      );
      final unit = (await app.inventory.detail(sku)).units.single;
      final receiving = await app.inventory.receiveInput(
        sku,
        StockInput.configured(5, unit),
        CostAmount.fromMoney(idr(6000)),
        operationKey: 'm5162-pack-acquisition',
      );
      final member = await app.members.create(
        const MemberInput(name: 'Synthetic member', phone: '081230000091'),
      );
      await app.loyalty.save(
        0,
        const PointRules(enabled: true, allowPromo: true),
        const TierRules(),
      );
      await app.pricing.savePromotion(
        AdaptivePromotion(
          const IdGenerator().next().value,
          1,
          'Synthetic ten percent',
          AdaptivePromoKind.percent,
          value: 1000,
          skus: {sku.value},
        ),
        active: true,
      );
      final taxes = TaxSettings(app.paymentSettings);
      final profile = await taxes.load()
        ..enabled = true
        ..pkp = PkpStatus.nonPkp
        ..inclusive = false
        ..fallback = 'synthetic'
        ..admin = 'outside';
      profile.rules.add(
        const TaxRule('synthetic', 'Synthetic levy', TaxKind.custom, 1000),
      );
      final before = await taxes.preview(profile, {});
      await taxes.confirm(profile, {}, before.proof);
      await app.paymentSettings.saveAdmin(
        AdminRule(
          revision: 0,
          enabled: true,
          label: 'Synthetic handling',
          currency: cart.snapshot!.currency,
          fixed: 2000,
          scope: AdminScope.selected,
          products: {sku.value},
        ),
        generation: app.database.generation,
      );
      await app.printers.save(
        '00:11:22:33:44:55',
        'Synthetic printer',
        const PrinterProfile(),
      );
      final printPolicy = await app.receiptPolicy.policy();
      await app.receiptPolicy.savePolicy(true, printPolicy.revision);
      final opening = await app.finance.previewOpening();
      await app.management.reauthenticate('0001', financePurpose);
      await app.finance.activate(opening, {
        for (final account in opening.accounts) account['id'] as String: 0,
      }, proof: app.management.claimFresh(financePurpose));
      expect(await cart.remove(), isTrue);
      expect(await cart.selectMember(CustomerChoice(id: member.id)), isTrue);
      expect(await cart.add(sku, unit: unit), isTrue);
      expect(await cart.add(sku, unit: unit), isTrue);
      final draft = cart.snapshot!;
      // Two 2-unit packs at Rp10k/base. Promotion saves Rp4k, 10% tax adds
      // Rp3.6k and fixed administration adds Rp2k. HPP is 4 × Rp3k.
      expect(draft.merchandiseTotal.amountMinor, 36000);
      expect(draft.tax?.added, 3600);
      expect(draft.adminCharge?.amount, 2000);
      expect(draft.total.amountMinor, 41600);
      var failBefore = true;
      var failRead = true;
      final checkout = CheckoutService(
        app.database,
        app.checkout.store,
        testStage: (stage) async {
          if (stage == 'audit' && failBefore) {
            throw StateError('Synthetic rollback');
          }
          if (stage == 'committed') {
            throw const FormatException('Synthetic lost response');
          }
          if (stage == 'checkingResult' && !failBefore && failRead) {
            failRead = false;
            throw StateError('Synthetic failed result read');
          }
        },
      );
      final form = CheckoutProvider(cart, app.cart, checkout);
      addTearDown(form.dispose);
      await form.loadPaymentMethods();
      form.editNonCash(NonCashMethod.transfer, idr(20000));
      await form.receive(idr(22000));
      form.confirmNonCash(true);
      expect(form.calculation?.cash.change.amountMinor, 400);
      expect(await form.submit(), isNull);
      expect(form.error, 'checkoutNotRecorded');
      expect((await app.inventory.detail(sku)).quantity, 10);
      expect((await app.loyalty.profile(member.id)).member?.balance, 0);
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        isEmpty,
      );
      failBefore = false;
      expect(await form.submit(), isNull);
      expect(form.outcomeUncertain, isTrue);
      final reopened = await app.cart.open();
      final sale = await form.submit();
      expect(sale?.id, reopened.completedId);
      expect(sale?.total.amountMinor, 41600);
      expect(sale?.paid.amountMinor, 41600);
      expect(sale?.outstanding, 0);
      expect(sale?.cashTender?.change.amountMinor, 400);
      expect(sale?.loyaltyEarned, 3);
      expect((await app.loyalty.profile(member.id)).member?.balance, 3);
      expect((await app.inventory.detail(sku)).quantity, 6);
      final receipt = sale!;
      await app.database.read((db) async {
        expect(
          (await db.query('sale_transactions')).single['checkout_key'],
          draft.id.value,
        );
        expect(
          (await db.query('sale_transaction_items')).single['cost_micros'],
          12000000000,
        );
        expect(
          (await db.query('sale_batch_allocations')).single['quantity'],
          4,
        );
        expect(
          (await db.query(
            'stock_receipts',
            where: 'id=?',
            whereArgs: [receiving.value],
          )).length,
          1,
        );
      });
      final transport = LabelTransport()..unavailable = true;
      final queue = PrintQueueService(
        app.database,
        app.checkout,
        app.management,
        transport,
      );
      final job = await queue.prepare(receipt.id);
      expect(await queue.send(job), 'failed');
      transport.unavailable = false;
      final retry = await queue.prepare(receipt.id, copy: true);
      expect(await queue.send(retry), 'submitted');
      Future<Map<String, dynamic>> printedSnapshot(String id) async {
        final stored = await queue.job(id);
        expect(stored['sale_transaction_id'], receipt.id.value);
        return jsonDecode(stored['snapshot_json'] as String)
            as Map<String, dynamic>;
      }

      final originalSnapshot = await printedSnapshot(job);
      final copySnapshot = await printedSnapshot(retry);
      expect(copySnapshot, {...originalSnapshot, 'copy': true});
      expect(transport.writes, greaterThan(0));
      expect((await app.receiptPolicy.status(receipt.id)).pending, isTrue);
      await app.receiptPolicy.confirmPaper(
        receipt.id,
        retry,
        operationKey: 'synthetic-operator-confirmed',
      );
      expect((await app.receiptPolicy.status(receipt.id)).pending, isFalse);
      await app.inventory.edit(
        sku,
        ProductInput(name: 'Synthetic packed goods', sellingPrice: idr(15000)),
        (await app.inventory.detail(sku)).revision,
      );
      final line = (await app.saleReturns.lookup(receipt.number)).items.single;
      final quote = await app.saleReturns.preview(receipt.id, [
        SaleReturnSelection(
          line.id,
          2,
          SaleReturnCondition.good,
          unitId: unit.id,
        ),
      ]);
      // One 2-unit pack restores the original Rp18k merchandise and Rp1.8k tax.
      expect(quote.net.amountMinor, 19800);
      expect(quote.refundDue.amountMinor, 19800);
      final returned = await app.saleReturns.post(
        quote,
        operationKey: 'synthetic-return',
        reason: 'Synthetic return',
      );
      expect(
        await app.database.read((db) => db.query('sale_return_refunds')),
        isEmpty,
      );
      expect((await app.inventory.detail(sku)).quantity, 8);
      expect((await app.loyalty.profile(member.id)).member?.balance, 1);
      final refund = await app.saleRefunds.settle(
        returned.id,
        const SaleRefundIntent(SaleRefundMethod.cash),
        operationKey: 'synthetic-refund',
      );
      expect(refund.amount.amountMinor, 19800);
      expect((await app.checkout.receipt(receipt.id)).total.amountMinor, 41600);
      expect((await app.reports.reconcile()).consistent, isTrue);
      Future<List<int>> journal(String key) async => (await app.finance.detail(
        key,
        app.database.generation,
      )).lines.map((line) => line['minor'] as int).toList();
      expect(
        await journal('sale:${receipt.id.value}'),
        unorderedEquals([-36000, -2000, -3600, -12000, 12000, 20000, 21600]),
      );
      expect(
        await journal('saleReturn:${returned.id.value}'),
        unorderedEquals([18000, 1800, -19800, 6000, -6000]),
      );
      expect(
        await journal('refund:${refund.id.value}'),
        unorderedEquals([19800, -19800]),
      );
      await app.database.read((db) async {
        await DatabaseValidation.integrity(db);
        expect(await db.query('sale_transactions'), hasLength(1));
        expect(await db.query('sale_return_refunds'), hasLength(1));
        expect(await db.query('print_receipts'), hasLength(1));
      });
      debugPrint(
        'M5162_ORACLE ${jsonEncode({'draft': draft.id.value, 'sale': receipt.id.value, 'netMerchandise': 36000, 'tax': 3600, 'admin': 2000, 'paid': 41600, 'cashApplied': 21600, 'externalApplied': 20000, 'change': 400, 'stockAfterSale': 6, 'stockAfterReturn': 8, 'cogs': 12000, 'earnedPoints': 3, 'pointsAfterReturn': 1, 'refund': 19800})}',
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'legacy review requires the latest product revision even at the same proposed total',
    () async {
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.simple,
        ),
      );
      expect(await cart.remove(), isTrue);
      expect(await cart.add(product), isTrue);
      final initial = cart.snapshot!;
      expect(initial.adaptive, isFalse);
      await app.inventory.edit(
        product,
        item(11000),
        initial.lines.single.product.revision,
      );
      final proposal = await app.cart.previewPrices(
        initial.id,
        initial.revision,
      );
      expect(proposal.total.amountMinor, 11000);
      await app.inventory.edit(
        product,
        ProductInput(
          name: 'Synthetic renamed product',
          sellingPrice: idr(11000),
        ),
        proposal.lines.single.product.revision,
      );
      await expectLater(
        app.cart.acceptPrices(initial.id, initial.revision, reviewed: proposal),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'code',
            'm3PricesChanged',
          ),
        ),
      );
      final unchanged = await app.cart.read(initial.id);
      expect(unchanged.revision, initial.revision);
      expect(unchanged.total.amountMinor, 10000);
      final latest = await app.cart.previewPrices(initial.id, initial.revision);
      final accepted = await app.cart.acceptPrices(
        initial.id,
        initial.revision,
        reviewed: latest,
      );
      expect(accepted.total.amountMinor, 11000);
      expect(accepted.revision, initial.revision + 1);
    },
  );

  test(
    'a price review cannot approve a product that ran out of saleable stock',
    () async {
      final initial = cart.snapshot!;
      await app.inventory.edit(
        product,
        item(11000),
        initial.lines.single.product.revision,
      );
      final proposal = await app.cart.previewPrices(
        initial.id,
        initial.revision,
      );
      await app.inventory.adjust(
        product,
        0,
        operationKey: 'synthetic-empty-stock',
        reason: 'Synthetic count',
      );
      await expectLater(
        app.cart.acceptPrices(initial.id, initial.revision, reviewed: proposal),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'code',
            'insufficientSaleableStock',
          ),
        ),
      );
      expect((await app.cart.read(initial.id)).revision, initial.revision);
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        isEmpty,
      );
    },
  );

  test(
    'checkout behind a source lease revalidates stock and keeps tender on rollback',
    () async {
      final form = CheckoutProvider(cart, app.cart, app.checkout);
      addTearDown(form.dispose);
      await form.exact();
      final draft = cart.snapshot!;
      final held = Completer<void>();
      final release = Completer<void>();
      final source = app.database.exclusive((_) async {
        held.complete();
        await release.future;
      });
      await held.future;
      final reduction = app.inventory.adjust(
        product,
        0,
        operationKey: 'synthetic-queued-stock',
        reason: 'Synthetic count',
      );
      final checkout = app.checkout.submit(
        draft.id,
        draft.revision,
        form.input,
      );
      final rejection = expectLater(
        checkout,
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'code',
            'insufficientSaleableStock',
          ),
        ),
      );
      release.complete();
      await source;
      await reduction;
      await rejection;
      expect(
        await app.checkout.checkoutResult(draft.id, app.database.generation),
        isNull,
      );
      expect((await app.cart.open()).input.tenderRaw, '10000');
      await app.database.read((db) async {
        expect(await db.query('sale_transactions'), isEmpty);
        expect(await db.query('stock_history', where: "kind='sale'"), isEmpty);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
    },
  );

  test(
    'stable adaptive base-price increase and decrease use the reviewed proposal',
    () async {
      final original = cart.snapshot!;
      expect(original.adaptive, isTrue);
      expect(original.total.amountMinor, 10000);
      await app.inventory.edit(
        product,
        item(11000),
        original.lines.single.product.revision,
      );
      expect(await cart.refresh(), isTrue);
      final raised = await app.cart.previewPrices(
        original.id,
        original.revision,
      );
      expect(raised.total.amountMinor, 11000);
      expect(
        await cart.acceptPrices(reviewed: raised),
        isTrue,
        reason: cart.error,
      );
      final accepted = cart.snapshot!;
      expect(accepted.revision, original.revision + 1);
      expect(accepted.total.amountMinor, 11000);
      await app.inventory.edit(
        product,
        item(9000),
        accepted.lines.single.product.revision,
      );
      await expectLater(
        app.cart.acceptPrices(accepted.id, accepted.revision, reviewed: raised),
        throwsA(isA<AppError>()),
      );
      final afterRejection = await app.cart.read(accepted.id);
      expect(afterRejection.revision, accepted.revision);
      expect(afterRejection.total.amountMinor, 11000);
      expect(await cart.refresh(), isTrue);
      final declined = await app.cart.previewPrices(
        accepted.id,
        accepted.revision,
      );
      expect(declined.total.amountMinor, 9000);
      expect(
        await cart.acceptPrices(reviewed: declined),
        isTrue,
        reason: cart.error,
      );
      final form = CheckoutProvider(cart, app.cart, app.checkout);
      addTearDown(form.dispose);
      await form.exact();
      final sale = await form.submit();
      expect(sale?.total.amountMinor, 9000, reason: form.error);
      expect((await app.checkout.receipt(sale!.id)).total.amountMinor, 9000);
    },
  );

  test(
    'authoritative administration refresh preserves cash and recalculates change',
    () async {
      final form = CheckoutProvider(cart, app.cart, app.checkout);
      addTearDown(form.dispose);
      await form.exact();
      final snapshot = cart.snapshot!;
      await app.paymentSettings.saveAdmin(
        AdminRule(
          revision: 0,
          enabled: true,
          label: 'Fixture fee',
          currency: snapshot.currency,
          fixed: 2000,
          scope: AdminScope.selected,
          products: {product.value},
        ),
        generation: app.database.generation,
      );
      expect(await form.submit(), isNull);
      expect(cart.snapshot!.total.amountMinor, 12000);
      expect(form.digits.raw, '10000');
      expect(form.calculation?.debt.amountMinor, 2000);
      await form.persist();
      expect((await app.cart.open()).input.tenderDetails?.raw, '10000');
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        isEmpty,
      );
      await form.receive(idr(13000));
      expect((await form.submit())?.cashTender?.change.amountMinor, 1000);
    },
  );

  test(
    'external excess stays reviewable across Back and the original payment can be reconciled',
    () async {
      final methods = await app.paymentSettings.readMethods();
      await app.paymentSettings.saveCapabilities(
        custom: true,
        fees: methods.fees,
        revision: methods.revision,
      );
      await app.paymentSettings.saveMethod(
        const PaymentInstrument(
          id: '',
          kind: PaymentKind.wallet,
          name: 'Synthetic wallet',
        ),
        generation: app.database.generation,
      );
      final form = CheckoutProvider(cart, app.cart, app.checkout);
      await form.loadPaymentMethods();
      final wallet = form.methods.singleWhere(
        (part) => part.name == 'Synthetic wallet',
      );
      form.editNonCash(NonCashMethod.transfer, idr(6500));
      form.replaceAdditional([
        NonCashTender(
          NonCashMethod.wallet,
          idr(2000),
          instrumentId: wallet.id,
          instrumentRevision: wallet.revision,
        ),
      ]);
      await form.receive(idr(1500));
      form.confirmNonCash(true);
      expect(form.nonCashReady, isTrue);
      final basket = cart.snapshot!;
      await app.inventory.edit(
        product,
        item(8000),
        basket.lines.single.product.revision,
      );
      expect(await form.submit(), isNull);
      final review = await app.cart.previewPrices(basket.id, basket.revision);
      expect(await cart.acceptPrices(reviewed: review), isTrue);
      expect(form.nonCashReady, isFalse);
      expect(form.externalExcessMinor, 500);
      expect(form.paymentBlocker, 'checkoutExternalDiscrepancy');
      expect(form.tender?.amountMinor, 1500);
      await form.persist();
      form.dispose();
      expect(await cart.open(), isTrue);
      final reopened = CheckoutProvider(cart, app.cart, app.checkout);
      addTearDown(reopened.dispose);
      expect(reopened.externalMinor, 8500);
      expect(reopened.tender?.amountMinor, 1500);
      expect(reopened.nonCashReady, isFalse);
      expect(await reopened.submit(), isNull);
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        isEmpty,
      );
      // The operator reconciles the external difference outside the app and
      // enters the verified amount applied here. This does not post a refund.
      await reopened.loadPaymentMethods();
      reopened.editNonCash(NonCashMethod.transfer, idr(4500));
      reopened.confirmNonCash(true);
      final receipt = await reopened.submit();
      expect(receipt?.total.amountMinor, 8000, reason: reopened.error);
      expect(
        receipt?.paymentNames
            .where((part) => part.id == 'transfer')
            .single
            .amount,
        4500,
      );
      expect(
        receipt?.paymentNames
            .singleWhere((part) => part.id == wallet.id)
            .amount,
        2000,
      );
      expect(receipt?.cashTender?.applied.amountMinor, 1500);
    },
  );

  test(
    'typed postcommit failure and repeated read failures keep the original intent across Back',
    () async {
      await app.cashierLock.load();
      await app.management.reauthenticate('0001', 'security');
      await app.cashierLock.configure(
        enabled: true,
        screenLock: false,
        source: CashierPinSource.cashier,
        revision: app.cashierLock.policy.revision,
        pin: '0003',
        confirmation: '0003',
      );
      await app.cashierLock.unlock('0003');
      var remainingReadFailures = 1;
      var submits = 0;
      final checkout = CheckoutService(
        app.database,
        app.checkout.store,
        testStage: (stage) async {
          if (stage == 'committed') {
            submits++;
            throw const AppError('m3OperationFailed');
          }
          if (stage == 'checkingResult' && remainingReadFailures-- > 0) {
            throw const AppError('m53CashierLocked');
          }
        },
      );
      final form = CheckoutProvider(cart, app.cart, checkout);
      await form.exact();
      final draft = cart.snapshot!;
      expect(await form.submit(), isNull);
      expect(form.outcomeUncertain, isTrue);
      expect(form.error, 'checkoutResultUnknown');
      await app.cashierLock.lock();
      expect(await form.submit(), isNull);
      expect(form.outcomeUncertain, isTrue);
      expect(await cart.remove(), isFalse);
      final original = (await app.database.read(
        (db) => db.query('sale_transactions'),
      )).single;
      form.dispose();
      await app.cashierLock.unlock('0003');
      final reopened = CheckoutProvider(cart, app.cart, checkout);
      addTearDown(reopened.dispose);
      expect(reopened.outcomeUncertain, isTrue);
      final sale = await reopened.submit();
      expect(sale?.id.value, original['id'], reason: reopened.error);
      expect(cart.snapshot!.completedId, sale!.id);
      expect(submits, 1);
      expect(
        (await checkout.checkoutResult(draft.id, app.database.generation))?.id,
        sale.id,
      );
      await app.database.read((db) async {
        expect(await db.query('sale_transactions'), hasLength(1));
        expect(
          await db.query('stock_history', where: "kind='sale'"),
          hasLength(1),
        );
        expect((await db.query('products')).single['stock_quantity'], 4);
        expect(await db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      });
    },
  );

  test(
    'read failure then authoritative rollback keeps same tender and permits one retry',
    () async {
      var firstCommit = true;
      var firstRead = true;
      final checkout = CheckoutService(
        app.database,
        app.checkout.store,
        testStage: (stage) async {
          if (stage == 'audit' && firstCommit) {
            firstCommit = false;
            throw const AppError('m3OperationFailed');
          }
          if (stage == 'checkingResult' && firstRead) {
            firstRead = false;
            throw StateError('Synthetic read failure');
          }
        },
      );
      final form = CheckoutProvider(cart, app.cart, checkout);
      addTearDown(form.dispose);
      await form.exact();
      final draft = cart.snapshot!;
      expect(await form.submit(), isNull);
      expect(form.outcomeUncertain, isTrue);
      expect(await form.submit(), isNull);
      expect(form.outcomeUncertain, isFalse);
      expect(form.error, 'checkoutNotRecorded');
      expect(form.tender?.amountMinor, 10000);
      expect((await app.cart.open()).id, draft.id);
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        isEmpty,
      );
      expect((await form.submit())?.total.amountMinor, 10000);
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        hasLength(1),
      );
    },
  );

  test(
    'a failed payment-activity release still returns the proven receipt',
    () async {
      final form = CheckoutProvider(
        cart,
        app.cart,
        app.checkout,
        paymentActivity: _ReleaseFailure(),
      );
      addTearDown(form.dispose);
      await form.exact();
      final result = await form.submit();
      expect(result?.total.amountMinor, 10000, reason: form.error);
      expect(result?.id, cart.snapshot!.completedId);
      expect(form.outcomeUncertain, isFalse);
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        hasLength(1),
      );
    },
  );

  test(
    'a replaced workspace rejects an old checkout result and ignores old autosaves',
    () async {
      final form = CheckoutProvider(cart, app.cart, app.checkout);
      addTearDown(form.dispose);
      await form.exact();
      final replaced = cart.snapshot!;
      final originalGeneration = app.database.generation;
      await app.database.maintenance((_) async {});
      expect(app.database.generation, originalGeneration + 1);
      expect(form.sameDraft, isFalse);
      await form.receive(idr(23000));
      expect(await form.submit(), isNull);
      await expectLater(
        app.checkout.checkoutResult(replaced.id, originalGeneration),
        throwsA(isA<AppError>()),
      );
      final current = AppServices(app.database);
      expect((await current.cart.open()).input.tenderRaw, '10000');
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        isEmpty,
      );
    },
  );

  test(
    'workspace replacement during activity release discards stale receipt delivery',
    () async {
      final gate = _HeldRelease();
      final form = CheckoutProvider(
        cart,
        app.cart,
        app.checkout,
        paymentActivity: gate,
      );
      addTearDown(() {
        if (!gate.release.isCompleted) gate.release.complete();
        form.dispose();
      });
      await form.exact();
      final pending = form.submit();
      await gate.entered.future.timeout(const Duration(seconds: 10));
      final original = cart.snapshot!.completedId;
      expect(original, isNotNull);
      await app.database.maintenance((_) async {});
      gate.release.complete();
      expect(await pending, isNull);
      final current = AppServices(app.database);
      expect((await current.cart.open()).completedId, original);
      expect(
        await app.database.read((db) => db.query('sale_transactions')),
        hasLength(1),
      );
    },
  );
}
