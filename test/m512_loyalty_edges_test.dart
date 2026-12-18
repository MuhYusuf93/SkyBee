import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_validation.dart';
import 'package:kasir_app/features/cashier/application/cashier_store.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/application/loyalty_restore_validation.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/printer/application/receipt_pdf.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/reports/domain/report_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'loyalty allocations rollback atomically and reopen reviewed QRIS and transfer',
    () async {
      await _shop((shop) async {
        final (app, member, sku, clock, _) = shop;
        await app.loyalty.save(
          0,
          const PointRules(enabled: true),
          const TierRules(),
        );
        final earned = await _buy(app, member, sku, 10);
        expect(earned.loyaltyEarned, 10);
        var draft = await app.cart.next((await app.cart.open()).id);
        draft = await app.cart.selectMember(
          draft.id,
          CustomerChoice(id: member),
        );
        draft = await app.cart.add(draft.id, sku, units: 2);
        final stale = NonCashTender(
          NonCashMethod.qris,
          Rupiah(10000),
        ).confirm(draft.id, draft.revision, 20000, 20000, 0);
        draft = await app.cart.redeem(draft.id, draft.revision, 10);
        expect(draft.total.amountMinor, 19000);
        CheckoutInput payment(NonCashTender method) => CheckoutInput(
          cash: true,
          tender: Rupiah(10000),
          nonCash: method,
          memberIntent: true,
          customer: CustomerChoice(id: member),
        );
        await expectLater(
          app.checkout.submit(draft.id, draft.revision, payment(stale)),
          throwsA(_error('m54NonCashUnconfirmed')),
        );
        final qris = NonCashTender(
          NonCashMethod.qris,
          Rupiah(10000),
        ).confirm(draft.id, draft.revision, 19000, 19000, 0);
        final failing = CheckoutService(
          app.database,
          CashierStore(clock),
          testStage: (stage) async {
            if (stage == 'loyalty') {
              throw StateError('Synthetic rollback after points and payment');
            }
          },
        );
        await expectLater(
          failing.submit(draft.id, draft.revision, payment(qris)),
          throwsStateError,
        );
        expect((await app.loyalty.profile(member)).member!.balance, 10);
        expect((await app.inventory.detail(sku)).quantity, 90);
        final sale = await app.checkout.submit(
          draft.id,
          draft.revision,
          payment(qris),
        );
        expect(sale.cashTender!.change.amountMinor, 1000);
        expect(sale.nonCash!.amount.amountMinor, 10000);
        expect(sale.paid.amountMinor, 19000);
        expect(sale.loyaltyEarned, 1);
        expect(
          (await app.checkout.submit(
            draft.id,
            draft.revision,
            payment(qris),
          )).id,
          sale.id,
        );

        draft = await app.cart.next(draft.id);
        draft = await app.cart.selectMember(
          draft.id,
          CustomerChoice(id: member),
        );
        draft = await app.cart.add(draft.id, sku);
        draft = await app.cart.redeem(draft.id, draft.revision, 1);
        final other = (await app.members.create(
          const MemberInput(
            name: 'Another synthetic person',
            phone: '081230000023',
          ),
          requestId: const IdGenerator().next(),
        )).id;
        draft = await app.cart.selectMember(
          draft.id,
          CustomerChoice(id: other),
        );
        expect(draft.loyalty!.requested, 0);
        expect(draft.total.amountMinor, 10000);
        final transfer = NonCashTender(
          NonCashMethod.transfer,
          Rupiah(7000),
        ).confirm(draft.id, draft.revision, 10000, 10000, 0);
        final debt = await app.checkout.submit(
          draft.id,
          draft.revision,
          CheckoutInput(
            mode: PaymentMode.partial,
            cash: true,
            tender: Rupiah(2000),
            nonCash: transfer,
            memberIntent: true,
            customer: CustomerChoice(id: other),
          ),
        );
        expect(debt.outstanding, 1000);
        expect(debt.loyaltyPending, isTrue);
        expect((await app.loyalty.profile(other)).pending, 1);
        final receipt = await app.digitalReceipts.document(
          sale.id,
          history: false,
          language: 'en',
        );
        expect(receipt.text, contains('Points discount (10)'));
        final pdf = await renderReceiptPdf(receipt.layout);
        expect(String.fromCharCodes(pdf.take(4)), '%PDF');
        final filter = ReportFilter(
          start: UtcInstant.fromMilliseconds(sale.createdAt),
          end: UtcInstant.fromMilliseconds(sale.createdAt + 1000),
          customerId: member,
        );
        final artifact = await app.reportExport.create(
          filter,
          xlsx: false,
          control: ReportExportControl(),
        );
        try {
          final rows = await artifact.file.readAsLines();
          final header = rows.first.replaceAll('"', '').split(',');
          final pointDiscount = header.indexOf('loyalty_discount_minor');
          expect(pointDiscount, greaterThanOrEqualTo(0));
          expect(
            rows.any(
              (row) =>
                  row.contains('loyalty_events') && row.contains(member.value),
            ),
            isTrue,
          );
          expect(
            rows.any(
              (row) =>
                  row.contains('loyalty_balances') && row.contains(other.value),
            ),
            isFalse,
          );
          final discounted = rows.singleWhere(
            (row) =>
                row.contains('original_sale_item') &&
                row.contains(sale.id.value),
          );
          expect(
            discounted.replaceAll('"', '').split(',')[pointDiscount],
            '1000',
          );
        } finally {
          await artifact.dispose();
        }
        await app.database.read(BackupValidation.validateWeb);
      });
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'a returned earned lot reconciles deficit and expiry without a second debit',
    () async {
      await _shop((shop) async {
        final (app, member, sku, _, date) = shop;
        await app.loyalty.save(
          0,
          const PointRules(enabled: true, expiryMonths: 3),
          const TierRules(),
        );
        final first = await _buy(app, member, sku, 10);
        final spent = await _buy(app, member, sku, 1, redeem: 10, next: true);
        expect((await app.loyalty.profile(member)).member!.balance, 0);
        await _return(app, first, 4, 'observed-4');
        expect((await app.loyalty.profile(member)).member!.balance, -4);
        await _buy(app, member, sku, 2, next: true);
        expect((await app.loyalty.profile(member)).member!.balance, -2);
        date.value = DateTime.utc(2027, 1, 2);
        await _return(app, spent, 1, 'restore-expired');
        expect((await app.loyalty.profile(member)).member!.balance, -2);
        final newer = await _buy(app, member, sku, 10, next: true);
        expect((await app.loyalty.profile(member)).member!.balance, 8);
        date.value = DateTime.utc(2027, 5, 1);
        expect((await app.loyalty.profile(member)).member!.balance, 0);
        await _return(app, newer, 4, 'offset-expiry');
        expect((await app.loyalty.profile(member)).member!.balance, 0);
        final offsets = await app.database.read(
          (db) => db.query('loyalty_ledger', where: "kind='offset'"),
        );
        expect(offsets.single['offset_points'], 4);
        await app.database.read(BackupValidation.validateWeb);
        await app.database.transaction(
          (db) => db.rawUpdate('UPDATE loyalty_accounts SET balance=99'),
        );
        await expectLater(
          app.database.read(LoyaltyRestoreValidation.validate),
          throwsFormatException,
        );
      });
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'tier visit count rolls over in store time, with calendar grace and immediate return downgrade',
    () async {
      await _shop((shop) async {
        final (app, member, sku, _, date) = shop;
        date.value = DateTime.utc(2026, 9, 28, 16);
        const tier = TierRules(
          enabled: true,
          period: TierPeriod.calendarMonth,
          graceDays: 2,
          levels: [
            LoyaltyTier('base', 'Basic'),
            LoyaltyTier(
              'plus',
              'Plus',
              spent: 20000,
              sales: 2,
              days: 2,
              multiplier: 150,
            ),
          ],
        );
        await app.loyalty.save(0, const PointRules(), tier);
        await _buy(app, member, sku, 1);
        await _buy(app, member, sku, 1, next: true);
        var current = (await app.loyalty.profile(member)).member!.tier!;
        expect(current.activity, (spent: 20000, sales: 2, days: 1));
        expect(current.tier!.id, 'base');
        date.value = DateTime.utc(2026, 9, 28, 17);
        final last = await _buy(app, member, sku, 1, next: true);
        current = (await app.loyalty.profile(member)).member!.tier!;
        expect(current.activity, (spent: 30000, sales: 3, days: 2));
        expect(current.tier!.id, 'plus');
        date.value = DateTime.utc(2026, 9, 30, 17);
        current = (await app.loyalty.profile(member)).member!.tier!;
        expect(current.tier!.id, 'plus');
        expect(
          current.graceUntil,
          DateTime.utc(2026, 10, 2, 17).millisecondsSinceEpoch,
        );
        await _return(app, last, 1, 'tier-drop');
        current = (await app.loyalty.profile(member)).member!.tier!;
        expect(current.tier!.id, 'base');
        expect(current.graceUntil, isNull);

        // Historical inclusion applies only to paid visit facts and cannot issue
        // points retroactively when earning is activated independently.
        await app.loyalty.save(
          1,
          const PointRules(enabled: true),
          const TierRules(
            enabled: true,
            period: TierPeriod.lifetime,
            history: true,
            levels: [
              LoyaltyTier('base', 'Basic'),
              LoyaltyTier('plus', 'Plus', spent: 20000, sales: 2, days: 1),
            ],
          ),
        );
        final profile = await app.loyalty.profile(member);
        expect(profile.member!.tier!.tier!.id, 'plus');
        expect(profile.member!.balance, 0);
      });
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'manual assignment survives automatic mapping and inactive category presets',
    () async {
      await _shop((shop) async {
        final (app, member, sku, _, _) = shop;
        await app.pricing.saveCategory('Manual reseller', 2000, 0);
        await app.pricing.saveCategory('Tier benefit', 1000, 1);
        final categories = (await app.pricing.categories()).items;
        final manual = categories[0].id, automatic = categories[1].id;
        await app.pricing.assignCategory(member, null, manual);
        await app.loyalty.save(
          0,
          const PointRules(),
          TierRules(
            enabled: true,
            levels: [LoyaltyTier('member', 'Active', category: automatic)],
          ),
        );
        Future<void> apply(StoreProfileTemplate preset) async {
          await app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(template: preset),
          );
        }

        await apply(StoreProfileTemplate.advanced);
        var draft = await app.cart.open();
        draft = await app.cart.selectMember(
          draft.id,
          CustomerChoice(id: member),
        );
        draft = await app.cart.add(draft.id, sku);
        expect(draft.total.amountMinor, 8000);
        await app.loyalty.pricingMode(
          member,
          LoyaltyCategoryMode.manual,
          LoyaltyCategoryMode.automatic,
        );
        draft = await app.cart.read(draft.id);
        expect(draft.priceChanged, isTrue);
        draft = await app.cart.acceptPrices(draft.id, draft.revision);
        expect(draft.total.amountMinor, 9000);
        await apply(StoreProfileTemplate.simple);
        draft = await app.cart.read(draft.id);
        draft = await app.cart.acceptPrices(draft.id, draft.revision);
        expect(draft.total.amountMinor, 10000);
        expect(draft.loyalty!.member!.tier!.tier!.id, 'member');
        await apply(StoreProfileTemplate.advanced);
        await app.loyalty.pricingMode(
          member,
          LoyaltyCategoryMode.automatic,
          LoyaltyCategoryMode.manual,
        );
        draft = await app.cart.read(draft.id);
        draft = await app.cart.acceptPrices(draft.id, draft.revision);
        expect(draft.total.amountMinor, 8000);
        expect((await app.pricing.memberCategory(member))!.id, manual);
        expect((await app.loyalty.read()).points.enabled, isFalse);
      });
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

Matcher _error(String key) =>
    isA<AppError>().having((error) => error.message, 'message', key);

class _Date {
  var value = DateTime.utc(2026, 9, 28, 15);
}

Future<void> _shop(
  Future<void> Function((AppServices, EntityId, EntityId, StoreClock, _Date))
  scenario,
) async {
  final root = await Directory.systemTemp.createTemp('m512_edges_');
  final db = DatabaseCoordinator(
    factory: databaseFactoryFfi,
    databasePath: '${root.path}/fixture.db',
  );
  final date = _Date();
  final clock = StoreClock(now: () => date.value);
  final app = AppServices(db, clock: clock);
  try {
    await app.management.configure('SYNTHETIC LOYALTY EDGES', '0001', '0001');
    await app.management.unlock('0001');
    final member = (await app.members.create(
      const MemberInput(name: 'Synthetic shopper', phone: '081230000022'),
      requestId: const IdGenerator().next(),
    )).id;
    final sku = await app.inventory.create(
      ProductInput(name: 'Synthetic reward SKU', sellingPrice: Rupiah(10000)),
      initialQuantity: 100,
      unitCost: CostAmount.fromRupiah(Rupiah(3000)),
    );
    await scenario((app, member, sku, clock, date));
  } finally {
    await db.close();
    await root.delete(recursive: true);
  }
}

Future<SaleReceipt> _buy(
  AppServices app,
  EntityId member,
  EntityId sku,
  int quantity, {
  int redeem = 0,
  bool next = false,
}) async {
  var draft = await app.cart.open();
  if (next) draft = await app.cart.next(draft.id);
  draft = await app.cart.selectMember(draft.id, CustomerChoice(id: member));
  draft = await app.cart.add(draft.id, sku, units: quantity);
  if (redeem != 0) {
    draft = await app.cart.redeem(draft.id, draft.revision, redeem);
  }
  return app.checkout.submit(
    draft.id,
    draft.revision,
    CheckoutInput(memberIntent: true, customer: CustomerChoice(id: member)),
  );
}

Future<void> _return(
  AppServices app,
  SaleReceipt sale,
  int quantity,
  String key,
) async {
  final item = (await app.saleReturns.lookup(sale.number)).items.single;
  final quote = await app.saleReturns.preview(sale.id, [
    SaleReturnSelection(item.id, quantity, SaleReturnCondition.good),
  ]);
  await app.saleReturns.post(
    quote,
    operationKey: key,
    reason: 'Synthetic return',
  );
}
