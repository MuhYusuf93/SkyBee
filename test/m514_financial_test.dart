import 'dart:io';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/cash_drawer/domain/cash_drawer_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/features/printer/application/receipt_layout.dart';
import 'package:kasir_app/features/printer/application/receipt_snapshots.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/features/tax/application/tax_report.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory root;
  late AppServices app;
  late DateTime saleTime;
  late TaxSettings owner;
  late EntityId sku, member;
  Money idr(int n) => Money(n, 'IDR', 0);
  setUp(() async {
    saleTime = DateTime.utc(2026, 12, 20, 8);
    root = await Directory.systemTemp.createTemp('tax_ledger_fixture_');
    app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/fixture.db',
      ),
      clock: StoreClock(now: () => saleTime),
    );
    await app.management.configure('SYNTHETIC TAX LEDGER', '0001', '0001');
    await app.management.unlock('0001');
    sku = await app.inventory.create(
      ProductInput(name: 'Item', sellingPrice: idr(111000)),
      initialQuantity: 20,
      unitCost: CostAmount.fromMoney(idr(70000)),
    );
    member = (await app.members.create(
      const MemberInput(name: 'Synthetic', phone: '081230000017'),
      requestId: const IdGenerator().next(),
    )).id;
    await app.loyalty.save(
      0,
      const PointRules(enabled: true),
      const TierRules(),
    );
    await app.paymentSettings.saveAdmin(
      AdminRule(
        revision: 0,
        label: 'Service',
        enabled: true,
        fixed: 1001,
        currency: CurrencyPolicy.forCode('IDR'),
      ),
      generation: app.database.generation,
    );
    owner = TaxSettings(app.paymentSettings);
    final p = await owner.load();
    p
      ..pkp = PkpStatus.pkp
      ..enabled = true
      ..fallback = 'a'
      ..admin = 'a'
      ..adminInclusive = false;
    p.rules.add(
      const TaxRule(
        'a',
        'PPN',
        TaxKind.ppn,
        1200,
        numerator: 11,
        denominator: 12,
        from: 1738368000000,
      ),
    );
    await owner.confirm(p, {}, (await owner.preview(p, {})).proof);
  });
  tearDown(() async {
    await app.database.close();
    await root.delete(recursive: true);
  });
  Future<CartSnapshot> add() async {
    var d = await app.cart.open();
    if (d.completedId != null) d = await app.cart.next(d.id);
    d = await app.cart.add(d.id, sku);
    return app.cart.selectMember(d.id, CustomerChoice(id: member));
  }

  CheckoutInput input(CartSnapshot d, {bool debt = false}) => CheckoutInput(
    mode: debt ? PaymentMode.debt : PaymentMode.paid,
    memberIntent: true,
    customer: CustomerChoice(id: member),
    adminReview: d.adminCharge!.review,
    taxReview: d.tax!.review,
  );
  test(
    'M514 inclusive points, exclusive admin, Kasbon collection, redemption, partial facts and CSV',
    () async {
      final d = await add();
      final sale = await app.checkout.submit(
        d.id,
        d.revision,
        input(d, debt: true),
      );
      expect(sale.outstanding, 112111);
      expect(sale.loyaltyPending, isTrue);
      final method = (await app.checkout.paymentMethods()).first;
      for (final n in [30000, 82111]) {
        final plan = await app.receivables.preview(member, idr(n));
        await app.receivables.record(
          plan,
          cash: CashPaymentIntent(
            source: CashPaymentSource.external,
            instrumentId: method.id,
            instrumentRevision: method.revision,
          ),
        );
      }
      expect((await app.loyalty.profile(member)).member!.balance, 10);
      final filter = await app.reports.currentMonth();
      final facts = await app.database.read(
        (db) => TaxReport.summary(db, filter),
      );
      expect(facts.single['recorded'], 11110);
      final summary = await app.reports.summary(filter);
      expect(summary.salesMinor, 100000);
      expect(summary.paymentFees!.adminNet, 1001);
      expect(summary.paymentsMinor, 112111);
      expect(
        summary.grossProfitMicros,
        BigInt.from(30000) * BigInt.from(CostAmount.scale),
      );
      final next = await add();
      final redeemed = await app.cart.redeem(next.id, next.revision, 10);
      expect(redeemed.tax!.parts[sku.value]!.basis, 110000);
      expect(redeemed.tax!.embeddedMerchandise, 10901);
      final paid = await app.checkout.submit(
        next.id,
        redeemed.revision,
        input(redeemed),
      );
      expect(paid.loyaltyEarned, 9);
      final item = (await app.saleReturns.lookup(paid.number)).items.single;
      final quote = await app.saleReturns.preview(paid.id, [
        SaleReturnSelection(item.id, 1, SaleReturnCondition.good),
      ]);
      expect(quote.net.amountMinor, paid.total.amountMinor);
      await app.saleReturns.post(
        quote,
        operationKey: 'test-debt-return',
        reason: 'Fixture',
      );
      expect((await app.loyalty.profile(member)).member!.balance, 10);
      final csv = await app.reportExport.create(
        filter,
        xlsx: false,
        control: ReportExportControl(),
      );
      try {
        final text = await csv.file.readAsString();
        expect(text, contains('tax_added_minor'));
        expect(text, contains('ppn'));
        expect(text, contains('return'));
      } finally {
        await csv.dispose();
      }
      await app.database.read(BackupValidation.validateWeb);
    },
  );
  test(
    'M514 same payable revision change invalidates intent, cancellation reverses once',
    () async {
      var d = await add();
      final old = input(d);
      final p = await owner.load()
        ..detailed = false;
      await owner.confirm(p, {}, (await owner.preview(p, {})).proof);
      await expectLater(
        app.checkout.submit(d.id, d.revision, old),
        throwsA(anything),
      );
      d = await app.cart.read(d.id);
      final sale = await app.checkout.submit(d.id, d.revision, input(d));
      Future<EntityId> cancel() => app.corrections.cancelSale(
        sale.id,
        operationKey: 'tax-void',
        reason: 'Fixture',
        goodsReturned: true,
        moneyHandled: true,
      );
      expect(await cancel(), await cancel());
      final filter = await app.reports.currentMonth();
      final row = (await app.database.read(
        (db) => TaxReport.summary(db, filter),
      )).single;
      expect(row['recorded'], 0);
      expect(row['corrections'], 11110);
      expect((await app.reports.summary(filter)).salesMinor, 0);
      await app.database.read(BackupValidation.validateWeb);
    },
  );
  test(
    'M514 rounded cash, 58 mm tiles, historical receipt, exact refund',
    () async {
      final rounding = await app.cashRounding.save(
        await app.cashRounding.forOwner(),
        500,
      );
      final d = await add();
      final sale = await app.checkout.submit(
        d.id,
        d.revision,
        CheckoutInput(
          cash: true,
          tender: idr(112000),
          tenderRaw: '112000',
          roundingMinor: 111,
          roundingRevision: rounding.revision,
          memberIntent: true,
          customer: CustomerChoice(id: member),
          adminReview: d.adminCharge!.review,
          taxReview: d.tax!.review,
        ),
      );
      final snapshot = await app.database.read(
        (db) => ReceiptSnapshots.read(db, sale, legacy: false),
      );
      final thermal = ReceiptLayout.sale(snapshot, const PrinterProfile());
      expect(thermal.lines.map((l) => l.text).join(), contains('PPN'));
      var count = 0;
      await for (final tile in thermal.tiles()) {
        expect(tile.width, 384);
        tile.dispose();
        count++;
      }
      expect(count, greaterThan(0));
      final item = (await app.saleReturns.lookup(sale.number)).items.single;
      final quote = await app.saleReturns.preview(sale.id, [
        SaleReturnSelection(item.id, 1, SaleReturnCondition.good),
      ]);
      expect(quote.net.amountMinor, 112000);
      await app.saleReturns.post(
        quote,
        operationKey: 'test-round-return',
        reason: 'Fixture',
      );
      await app.database.read(BackupValidation.validateWeb);
    },
  );
  test(
    'M514 36-line basket, custom split and rollback after payment',
    () async {
      final methodSettings = await app.paymentSettings.readMethods();
      await app.paymentSettings.saveCapabilities(
        custom: true,
        fees: true,
        revision: methodSettings.revision,
      );
      await app.paymentSettings.saveMethod(
        PaymentInstrument(
          id: '',
          kind: PaymentKind.debitCard,
          name: 'Fixture debit',
          rule: ProcessingRule([const ProcessingBand(fixed: 50)]),
        ),
        generation: app.database.generation,
      );
      final methods = await app.checkout.paymentMethods();
      final card = methods.singleWhere((m) => m.name == 'Fixture debit');
      final transfer = methods.singleWhere((m) => m.id == 'transfer');
      final ids = <EntityId>[];
      for (var i = 0; i < 36; i++) {
        ids.add(
          await app.inventory.create(
            ProductInput(name: 'Fixture item $i', sellingPrice: idr(111000)),
            initialQuantity: 3,
            unitCost: CostAmount.fromMoney(idr(40000)),
          ),
        );
      }
      final p = await owner.load();
      final assignments = <String, TaxAssignment>{
        for (final (index, id) in ids.indexed)
          'product:${id.value}': (
            rule: index % 3 == 0 ? 'outside' : 'a',
            inclusive: index % 3 != 1,
          ),
      };
      final review = await owner.preview(p, assignments);
      await owner.confirm(p, assignments, review.proof);
      var cart = await app.cart.open();
      for (final id in ids) {
        cart = await app.cart.add(cart.id, id);
      }
      final payable = cart.total.amountMinor;
      expect(payable, 4143631);
      expect(cart.tax!.embeddedMerchandise, 132000);
      expect(cart.tax!.added, 146630);
      NonCashTender tender(PaymentInstrument method, int amount) =>
          NonCashTender(
            NonCashMethod.forKind(method.kind),
            idr(amount),
            instrumentId: method.id,
            instrumentRevision: method.revision,
          ).confirm(cart.id, cart.revision, payable, payable, 0);
      final cash = payable - 1000000 - 500000;
      final payment = CheckoutInput(
        cash: true,
        tender: idr(cash),
        tenderRaw: cash.toString(),
        taxReview: cart.tax!.review,
        adminReview: cart.adminCharge!.review,
        nonCash: tender(card, 1000000),
        additionalPayments: [tender(transfer, 500000)],
      );
      final before = await app.database.read(DatabaseValidation.fingerprint);
      final interrupted = CheckoutService(
        app.database,
        app.paymentSettings.store,
        testStage: (stage) async {
          if (stage == 'payment') {
            throw StateError('Fixture rollback after payment');
          }
        },
      );
      await expectLater(
        interrupted.submit(cart.id, cart.revision, payment),
        throwsStateError,
      );
      expect(await app.database.read(DatabaseValidation.fingerprint), before);
      final sale = await app.checkout.submit(cart.id, cart.revision, payment);
      expect(sale.taxes.length, 37);
      expect(sale.paymentNames.length, 2);
      expect(sale.total.amountMinor, payable);
      expect(
        (await app.checkout.submit(cart.id, cart.revision, payment)).id,
        sale.id,
      );
      await app.database.read(BackupValidation.validateWeb);
    },
  );
  test(
    'M514 expired assignment keeps the draft editable and blocks commit',
    () async {
      final p = await owner.load();
      final expires = DateTime.utc(2026, 12, 21);
      p.rules.add(
        TaxRule(
          'temporary',
          'Service',
          TaxKind.custom,
          300,
          until: expires.millisecondsSinceEpoch,
        ),
      );
      final assignments = {
        'product:${sku.value}': (rule: 'temporary', inclusive: false),
      };
      await owner.confirm(
        p,
        assignments,
        (await owner.preview(p, assignments)).proof,
      );
      final quoted = await add();
      expect(quoted.taxBlocked, isFalse);
      saleTime = expires;
      final after = await app.cart.read(quoted.id);
      expect(after.taxBlocked, isTrue);
      await expectLater(
        app.checkout.submit(quoted.id, quoted.revision, input(quoted)),
        throwsA(invalidTax),
      );
      final (repaired, _) = await app.cart.remove(quoted.id, productId: sku);
      expect(repaired.lines, isEmpty);
      expect(repaired.taxBlocked, isFalse);
    },
  );
  test('M514 warehouse cannot read or confirm owner tax choices', () async {
    final draft = await owner.load()
      ..enabled = false;
    final preview = await owner.preview(draft, {});
    await app.management.reauthenticate('0001', 'security');
    await app.management.setTaskPattern(
      3,
      warehousePin: '1234',
      confirmation: '1234',
    );
    await app.management.unlock('1234', role: ManagementRole.warehouse);
    final denied = throwsA(
      isA<AppError>().having((e) => e.message, 'message', 'm53OwnerRequired'),
    );
    final warehouse = TaxSettings(app.paymentSettings);
    await expectLater(warehouse.load(), denied);
    await expectLater(warehouse.confirm(draft, {}, preview.proof), denied);
    await app.management.unlock('0001');
    expect((await TaxSettings(app.paymentSettings).load()).enabled, isTrue);
  });
}
