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
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:kasir_app/features/printer/application/receipt_layout.dart';
import 'package:kasir_app/features/printer/application/receipt_pdf.dart';
import 'package:kasir_app/features/printer/application/receipt_snapshots.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/tax/application/tax_store.dart';
import 'package:kasir_app/features/tax/application/tax_report.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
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
  Future<void> activateFinance() async {
    final preview = await app.finance.previewOpening();
    await app.management.reauthenticate('0001', financePurpose);
    await app.finance.activate(
      preview,
      {},
      proof: app.management.claimFresh(financePurpose),
    );
  }

  BigInt asLedger(int amount) =>
      BigInt.from(amount) * BigInt.from(CostAmount.scale);

  test(
    'M514 inclusive points, exclusive admin, Kasbon collection, redemption, partial facts and CSV',
    () async {
      await activateFinance();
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
      final clock = app.management.clock;
      final business = await app.finance
          .businessReport(BusinessReport.overview, (
            first: clock.dateAt(filter.start.milliseconds, 'Asia/Jakarta'),
            last: clock.dateAt(filter.end.milliseconds - 1, 'Asia/Jakarta'),
          ));
      BigInt? reportValue(BusinessMetric metric) =>
          business.rows.singleWhere((row) => row.metric == metric).micros;
      expect(reportValue(BusinessMetric.sales), asLedger(100000));
      expect(reportValue(BusinessMetric.administration), asLedger(1001));
      expect(reportValue(BusinessMetric.gross), asLedger(30000));
      final ledger = (await app.finance.summary()).balance;
      expect(ledger['goods'], asLedger(-100000));
      expect(ledger['admin'], asLedger(-1001));
      expect(ledger['tax'], asLedger(-11110));
      expect(ledger['receivable'], BigInt.zero);
      expect(ledger['cogs'], asLedger(70000));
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
      await activateFinance();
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
      final journal = await app.finance.journal();
      expect(
        journal.entries.where((r) => r['kind'] == 'saleReversal'),
        hasLength(1),
      );
      expect(
        journal.entries.where((r) => r['kind'] == 'paymentReversal'),
        hasLength(1),
      );
      final ledger = (await app.finance.summary()).balance;
      for (final role in [
        'goods',
        'admin',
        'tax',
        'cogs',
        'receivable',
        'unassigned',
      ]) {
        expect(ledger[role], BigInt.zero, reason: role);
      }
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
      await activateFinance();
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
      final filter = await app.reports.currentMonth();
      final before = (await app.database.read(
        (db) => TaxReport.summary(db, filter),
      )).single;
      expect(before['merchandise_before_rounding'], 100000);
      expect(before['admin_before_rounding'], 1001);
      expect(
        (before['merchandise_rounding'] as int) +
            (before['admin_rounding'] as int),
        111,
      );
      final ordinary = await app.reports.summary(filter);
      expect(before['merchandise_proceeds'], ordinary.salesMinor);
      expect(before['admin_proceeds'], ordinary.paymentFees!.adminNet);
      expect(before['payable'], sale.total.amountMinor);
      final ledger = (await app.finance.summary()).balance;
      expect(ledger['goods'], asLedger(-ordinary.salesMinor));
      expect(ledger['admin'], asLedger(-ordinary.paymentFees!.adminNet));
      expect(ledger['tax'], asLedger(-(before['recorded'] as int)));
      expect(ledger['unassigned'], asLedger(112000));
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
      final after = (await app.database.read(
        (db) => TaxReport.summary(db, filter),
      )).single;
      for (final field in [
        'merchandise_before_rounding',
        'merchandise_rounding',
        'merchandise_proceeds',
        'admin_before_rounding',
        'admin_rounding',
        'admin_proceeds',
        'payable',
        'dpp',
        'included',
        'added',
        'recorded',
      ]) {
        expect(after[field], 0, reason: field);
      }
      final events = await app.database.read(
        (db) => TaxReport.page(db, filter),
      );
      final merchandiseReturn = events.singleWhere(
        (e) => e['direction'] == 'return' && e['component'] != 'admin',
      );
      final row = TaxReport.csv(merchandiseReturn);
      expect(row['tax_net_before_rounding_minor'], BigInt.from(-100000));
      expect(
        row['tax_rounding_minor'],
        BigInt.from(-(before['merchandise_rounding'] as int)),
      );
      await app.database.read(BackupValidation.validateWeb);
    },
  );
  test(
    'M514 exclusive 100005 basis reconciles cash floor and ledger amounts',
    () async {
      final details = await app.inventory.detail(sku);
      await app.inventory.edit(
        sku,
        ProductInput(name: details.name, sellingPrice: idr(100005)),
        details.revision,
      );
      await app.paymentSettings.saveAdmin(
        AdminRule(
          revision: (await app.paymentSettings.readAdmin()).rule!.revision,
          enabled: false,
          label: 'Service',
          fixed: 1001,
          currency: CurrencyPolicy.forCode('IDR'),
        ),
        generation: app.database.generation,
      );
      final p = await owner.load()
        ..inclusive = false;
      await owner.confirm(p, {}, (await owner.preview(p, {})).proof);
      final rounding = await app.cashRounding.save(
        await app.cashRounding.forOwner(),
        500,
      );
      final d = await add();
      expect(d.total.amountMinor, 111006);
      final sale = await app.checkout.submit(
        d.id,
        d.revision,
        CheckoutInput(
          cash: true,
          tender: idr(111000),
          tenderRaw: '111000',
          roundingMinor: 6,
          roundingRevision: rounding.revision,
          memberIntent: true,
          customer: CustomerChoice(id: member),
          taxReview: d.tax!.review,
        ),
      );
      final filter = await app.reports.currentMonth();
      final row = (await app.database.read(
        (db) => TaxReport.summary(db, filter),
      )).single;
      expect(row['merchandise_before_rounding'], 100005);
      expect(row['recorded'], 11001);
      expect(row['merchandise_rounding'], 6);
      expect(row['merchandise_proceeds'], 99999);
      expect(row['payable'], 111000);
      expect((await app.reports.summary(filter)).salesMinor, 99999);
      expect(sale.total.amountMinor, 111000);
    },
  );

  test(
    'M514 long mixed labels render in ID/EN digital PDF and 58 mm raster',
    () async {
      const label = 'Iuran layanan sintetis untuk produk khusus toko';
      final p = await owner.load()
        ..admin = 'custom';
      p.rules.add(const TaxRule('custom', label, TaxKind.custom, 500));
      await owner.confirm(p, {}, (await owner.preview(p, {})).proof);
      final cart = await add();
      final sale = await app.checkout.submit(
        cart.id,
        cart.revision,
        input(cart),
      );
      final off = await owner.load()
        ..enabled = false;
      await owner.confirm(off, {}, (await owner.preview(off, {})).proof);
      final snapshot = await app.database.read(
        (db) => ReceiptSnapshots.read(db, sale, legacy: false),
      );
      for (final language in ['id', 'en']) {
        final digital = await app.digitalReceipts.document(
          sale.id,
          history: true,
          language: language,
        );
        final thermal = ReceiptLayout.sale({
          ...snapshot,
          'language': language,
        }, const PrinterProfile());
        final added = language == 'id' ? 'Tambahan' : 'Added';
        final included = language == 'id' ? 'Termasuk' : 'Included';
        for (final text in [
          digital.text,
          thermal.lines.map((l) => l.text).join('\n'),
        ]) {
          expect(text, contains('$added $label'));
          expect(text, contains('$included PPN'));
        }
        final pdf = await renderReceiptPdf(digital.layout);
        expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
        var height = 0;
        await for (final tile in thermal.tiles()) {
          try {
            expect(tile.width, 384);
            final packed = await ReceiptLayout.encodeTile(tile);
            expect(packed.length, 8 + tile.height * 48);
            height += tile.height;
          } finally {
            tile.dispose();
          }
        }
        expect(height, greaterThan(200));
      }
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
      expect(after.taxIssue, (label: 'Item', message: 'taxUnavailableRule'));
      await expectLater(
        app.checkout.submit(quoted.id, quoted.revision, input(quoted)),
        throwsA(invalidTax),
      );
      final (repaired, _) = await app.cart.remove(quoted.id, productId: sku);
      expect(repaired.lines, isEmpty);
      expect(repaired.taxBlocked, isFalse);
    },
  );
  test(
    'M514 scheduled preview compares actual store-local boundary and rejects stale proof',
    () async {
      final exclusive = await app.inventory.create(
        ProductInput(
          name: 'Schedule exclusive',
          sellingPrice: idr(100000),
          wholesalePrice: idr(80000),
        ),
      );
      final schedule = await owner.schedule();
      final day = schedule.midnight('2026-12-22');
      final p = await owner.load()
        ..fallback = 'custom'
        ..admin = 'custom';
      p.rules.add(const TaxRule('custom', 'Service tax', TaxKind.custom, 500));
      final key = 'product:${exclusive.value}';
      final patch = {
        key: const TaxAssignmentEdit(
          replaceMode: true,
          inclusive: false,
        ).apply(inheritedTaxAssignment),
      };
      await owner.confirm(p, patch, (await owner.preview(p, patch)).proof);
      final revision = await owner.load();
      revision.rules
        ..removeWhere((r) => r.id == 'custom')
        ..add(TaxRule('custom', 'Service tax', TaxKind.custom, 500, until: day))
        ..add(TaxRule('custom', 'Service tax', TaxKind.custom, 700, from: day));
      final preview = await owner.preview(revision, {});
      expect(preview.periods.first.affected, 0);
      final future = preview.periods.singleWhere((p) => p.at == day);
      expect(future.affected, 2);
      final exclusiveExample = future.examples.singleWhere(
        (e) => e.name == 'Schedule exclusive',
      );
      final exclusiveRetail = exclusiveExample.prices.singleWhere(
        (e) => e.price == 'retail',
      );
      expect(exclusiveRetail.amount + exclusiveRetail.before!.added, 105000);
      expect(exclusiveRetail.amount + exclusiveRetail.after!.added, 107000);
      expect(
        exclusiveExample.prices
            .singleWhere((e) => e.price == 'wholesale')
            .after!
            .added,
        5600,
      );
      final inclusive = future.examples
          .singleWhere((e) => e.name == 'Item')
          .prices
          .first;
      expect(inclusive.amount, 111000);
      expect(inclusive.before!.added, 0);
      expect(inclusive.after!.added, 0);
      expect(inclusive.after!.net, lessThan(inclusive.before!.net));
      expect(
        future.examples.singleWhere((e) => e.admin).prices.single.after!.added,
        70,
      );
      await app.inventory.create(
        ProductInput(name: 'After proof', sellingPrice: idr(10000)),
      );
      await expectLater(
        owner.confirm(revision, {}, preview.proof),
        throwsA(invalidTax),
      );
      await owner.confirm(
        revision,
        {},
        (await owner.preview(revision, {})).proof,
      );
      final d = await add();
      saleTime = DateTime.fromMillisecondsSinceEpoch(day - 1, isUtc: true);
      final old = await app.cart.read(d.id);
      saleTime = DateTime.fromMillisecondsSinceEpoch(day, isUtc: true);
      final next = await app.cart.read(d.id);
      expect(old.tax!.parts[sku.value]!.rule.bps, 500);
      expect(next.tax!.parts[sku.value]!.rule.bps, 700);
      expect(old.tax!.review, isNot(next.tax!.review));
      await expectLater(
        app.checkout.submit(d.id, d.revision, input(old)),
        throwsA(const AppError('m3PricesChanged')),
      );
    },
  );

  test(
    'M514 taxable discounts use the reduced base and free goods block checkout',
    () async {
      await app.settings.applyStoreProfile(
        await app.settings.previewStoreProfile(
          template: StoreProfileTemplate.advanced,
        ),
      );
      final promo = await app.promotions.save(
        product: sku,
        name: 'Synthetic discount',
        minimum: 1,
        basisPoints: 1000,
        active: true,
      );
      final d = await add();
      expect(d.tax!.parts[sku.value]!.basis, 99900);
      expect(d.tax!.parts[sku.value]!.included, 9900);
      await app.promotions.save(
        id: promo,
        product: sku,
        name: 'Synthetic free',
        minimum: 1,
        basisPoints: 10000,
        active: true,
        expectedRevision: 1,
      );
      final current = await app.cart.read(d.id);
      final reviewed = await app.cart.acceptPrices(d.id, current.revision);
      expect(reviewed.taxBlocked, isTrue);
      expect(reviewed.taxIssue?.message, 'taxUnsupportedFree');
      final before = await app.database.read(DatabaseValidation.fingerprint);
      await expectLater(
        app.checkout.submit(
          d.id,
          reviewed.revision,
          CheckoutInput(
            memberIntent: true,
            customer: CustomerChoice(id: member),
            adminReview: reviewed.adminCharge?.review,
          ),
        ),
        throwsA(invalidTax),
      );
      expect(await app.database.read(DatabaseValidation.fingerprint), before);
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
