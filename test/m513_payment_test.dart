import 'package:archive/archive.dart';
import 'package:kasir_app/features/reports/application/report_export_service.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/payments/domain/payment_rules.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m513_payment_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'MDR uses the inclusive full-amount tier and exact minor-unit rounding',
    () {
      for (final micro in [true, false]) {
        final rule = ProcessingRule.qrisTemplate(micro: micro);
        final threshold = micro ? 500000 : 100000;
        expect(rule.estimate(idr(threshold - 1)), 0);
        expect(rule.estimate(idr(threshold)), 0);
        expect(rule.estimate(idr(threshold + 1)), micro ? 1500 : 700);
        expect(rule.estimate(idr(1000000)), micro ? 3000 : 7000);
        expect(
          () => rule.estimate(Money(100, 'USD', 2)),
          throwsA(invalidPaymentRule),
        );
      }
      final mixed = ProcessingRule([
        const ProcessingBand(rate: 3000, fixed: 10),
      ]);
      expect(mixed.estimate(idr(700000)), 2110);
      expect(
        ProcessingRule([
          const ProcessingBand(rate: 5000),
        ]).estimate(Money(100, 'USD', 2)),
        1,
      );
      expect(() => mixed.estimate(idr(5)), throwsA(invalidPaymentRule));
      expect(ProcessingRule.decode(null), isNull);
      expect(ProcessingRule([const ProcessingBand()]).explicitlyFree, true);
      expect(
        () => ProcessingRule([const ProcessingBand(through: 50)]),
        throwsA(invalidPaymentRule),
      );
      expect(
        () => ProcessingRule([
          const ProcessingBand(through: 50),
          const ProcessingBand(through: 50),
          const ProcessingBand(),
        ]),
        throwsA(invalidPaymentRule),
      );
    },
  );

  test(
    'admin applies once to eligible pre-redemption amounts and respects minimum and cap',
    () {
      final rule = AdminRule(
        revision: 1,
        enabled: true,
        label: 'Service fee',
        currency: CurrencyPolicy.forCode('IDR'),
        rate: 20000,
        minimum: 100000,
        maximum: 2000,
      );
      expect(rule.charge({'a': 99999}), isNull);
      expect(rule.charge({'a': 60000, 'b': 85000})!.amount, 2000);
      expect(rule.charge({'a': 145000})!.basis + 2000, 147000);
    },
  );

  test(
    'V69 migration and M5.13 checkout, snapshots, return, repayment, rollback and restore validation',
    () async {
      final result = await m513Fixture(
        Directory.systemTemp,
        (path, schema) => DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
          schemaVersion: schema,
        ),
      );
      // ignore: avoid_print
      print('M513_PAYMENTS_RESULT ${jsonEncode(result)}');
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
  test(
    'payment-only MDR preserves gross profit in cash and QRIS splits',
    () async {
      final root = await Directory.systemTemp.createTemp('m513_fee_totals_');
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/payment_fixture.db',
      );
      final app = AppServices(database);
      try {
        await app.management.configure('SYNTHETIC FEE TOTALS', '0001', '0001');
        await app.management.unlock('0001');
        for (final profile in StoreProfileTemplate.values) {
          await app.settings.applyStoreProfile(
            await app.settings.previewStoreProfile(template: profile),
          );
          final options = await app.paymentSettings.readMethods();
          expect(options.custom, profile != StoreProfileTemplate.simple);
          expect(options.fees, profile != StoreProfileTemplate.simple);
          expect((await app.paymentSettings.readAdmin()).rule, isNull);
        }
        final sku = await app.inventory.create(
          ProductInput(
            name: 'Fee fixture merchandise',
            sellingPrice: idr(1000000),
          ),
          initialQuantity: 4,
          unitCost: CostAmount.fromMoney(idr(900000)),
        );
        final options = await app.paymentSettings.readMethods();
        final systemQris = options.methods.singleWhere(
          (method) => method.id == 'qris',
        );
        await app.paymentSettings.saveMethod(
          PaymentInstrument(
            id: systemQris.id,
            kind: systemQris.kind,
            name: systemQris.name,
            revision: systemQris.revision,
            rule: ProcessingRule.qrisTemplate(micro: true),
          ),
          generation: database.generation,
        );
        final qris = (await app.checkout.paymentMethods()).singleWhere(
          (method) => method.id == 'qris',
        );
        var cart = await app.cart.open();
        Future<SaleReceipt> take(
          int cash,
          int external, {
          int units = 1,
          EntityId? member,
        }) async {
          cart = await app.cart.add(cart.id, sku, units: units);
          if (member != null) {
            cart = await app.cart.selectMember(
              cart.id,
              CustomerChoice(id: member),
            );
          }
          final due = cart.total.amountMinor;
          final tender = NonCashTender(
            NonCashMethod.qris,
            idr(external),
            instrumentId: qris.id,
            instrumentRevision: qris.revision,
          ).confirm(cart.id, cart.revision, due, due, 0);
          return app.checkout.submit(
            cart.id,
            cart.revision,
            CheckoutInput(
              cash: true,
              tender: idr(cash),
              tenderRaw: cash.toString(),
              nonCash: tender,
              adminReview: cart.adminCharge?.review,
              memberIntent: member != null,
              customer: CustomerChoice(id: member),
            ),
          );
        }

        final first = await take(0, 1000000);
        final filter = await app.reports.currentMonth();
        final summary = await app.reports.summary(filter);
        expect(first.adminAmount, 0);
        expect(summary.salesMinor, 1000000);
        expect(
          summary.grossProfitMicros,
          BigInt.from(100000) * BigInt.from(CostAmount.scale),
        );
        expect(summary.paymentFees!.estimatedFee, 3000);
        expect(summary.paymentFees!.estimatedNet, 997000);
        expect(
          summary.profitAfterFeesMicros,
          BigInt.from(97000) * BigInt.from(CostAmount.scale),
        );
        cart = await app.cart.next(cart.id);
        final second = await take(300000, 700000);
        expect(second.cashTender!.applied.amountMinor, 300000);
        expect(second.paymentNames.single.amount, 700000);
        final combined = await app.reports.summary(filter);
        expect(
          combined.paymentFees!.estimatedFee -
              summary.paymentFees!.estimatedFee,
          2100,
        );
        expect(
          combined.paymentFees!.estimatedNet! -
              summary.paymentFees!.estimatedNet!,
          997900,
        );
        expect(combined.salesMinor, 2000000);
        for (final xlsx in [false, true]) {
          final artifact = await app.reportExport.create(
            filter,
            xlsx: xlsx,
            control: ReportExportControl(),
          );
          try {
            final content = xlsx
                ? String.fromCharCodes(
                    ZipDecoder()
                        .decodeBytes(await artifact.file.readAsBytes())
                        .findFile('xl/workbook.xml')!
                        .content,
                  )
                : await artifact.file.readAsString();
            expect(
              content,
              contains(xlsx ? 'Payment methods' : 'payment_methods'),
            );
            if (!xlsx) expect(content, contains('estimated_fee_minor'));
          } finally {
            await artifact.dispose();
          }
        }

        await app.loyalty.save(
          0,
          const PointRules(enabled: true),
          const TierRules(),
        );
        final member = (await app.members.create(
          const MemberInput(
            name: 'Synthetic fee member',
            phone: '081230000017',
          ),
          requestId: const IdGenerator().next(),
        )).id;
        await app.paymentSettings.saveAdmin(
          AdminRule(
            revision: 0,
            enabled: true,
            label: 'Applicable service',
            currency: CurrencyPolicy.forCode('IDR'),
            rate: 10000,
          ),
          generation: database.generation,
        );
        cart = await app.cart.next(cart.id);
        final withPercent = await take(0, 2020000, units: 2, member: member);
        expect(withPercent.loyaltyEarned, 200);
        expect(withPercent.adminAmount, 20000);
        final sold = (await app.saleReturns.lookup(
          withPercent.number,
        )).items.single;
        for (var part = 0; part < 2; part++) {
          final quote = await app.saleReturns.preview(withPercent.id, [
            SaleReturnSelection(sold.id, 1, SaleReturnCondition.good),
          ]);
          expect(quote.net.amountMinor, 1010000);
          await app.saleReturns.post(
            quote,
            operationKey: 'regular-percent-$part',
            reason: 'Synthetic fractional return',
          );
        }
        expect((await app.loyalty.profile(member)).member!.balance, 0);
        expect((await app.reports.summary(filter)).paymentFees!.adminNet, 0);
      } finally {
        await database.close();
        await root.delete(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
