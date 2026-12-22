import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/cashier/application/sale_refund_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_refund_models.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5152_settlement_fixture.dart';
import 'support/m5151_manual_fixture.dart';
import 'support/m515_correction_fixture.dart';
import 'support/m515_finance_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test('preset defaults and real ID/EN search destinations apply at V77', () {
    expect(
      [
        for (final origin in ['simple', 'growing', 'advanced', 'custom'])
          FinanceSettlementCapability.defaults(origin),
      ],
      [0, 15, 127, 127],
    );
    final index = SettingsSearchIndex();
    for (final (query, id) in [
      ('pencairan', 'finance.payouts'),
      ('settlement', 'finance.payouts'),
      ('rekonsiliasi', 'finance.reconciliation'),
      ('reconciliation', 'finance.reconciliation'),
      ('penyedia', 'finance.settlementSettings'),
      ('cashier recovery', 'finance.recovery'),
    ]) {
      Iterable<String> matches(int version) => index
          .search(query, (e) => e.available((schema: version, web: false)))
          .map((e) => e.id);
      expect(matches(77), contains(id));
      expect(matches(76), isNot(contains(id)));
    }
    final v77 = settingsEntries
        .where((row) => row.available((schema: 77, web: false)))
        .length;
    final v76 = settingsEntries
        .where((row) => row.available((schema: 76, web: false)))
        .length;
    expect(v77 - v76, 4);
    // Kept in the acceptance evidence alongside the settings registry delta.
    debugPrint('M5152 settings Android=$v77 added=${v77 - v76}');
  });
  test(
    'canonical payout, reversal, unexplained residual, comparison and blocked recovery',
    () async {
      final folder = await Directory.systemTemp.createTemp('skybee_m5152_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/finance.db',
      );
      try {
        final app = AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 22, 12),
            elapsedMilliseconds: () => 0,
          ),
        );
        await exerciseSettlement(app);
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
  test(
    'batch and partial allocation, already posted refund and fee clearing',
    () async {
      final folder = await Directory.systemTemp.createTemp('m5152_batch_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${folder.path}/finance.db',
      );
      try {
        final app = AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2026, 12, 22, 12),
            elapsedMilliseconds: () => 0,
          ),
        );
        final finance = app.finance;
        final generation = db.generation;
        await app.management.configure(
          'Synthetic batch',
          correctionPin,
          correctionPin,
        );
        await app.management.unlock(correctionPin);
        final provider = await correctionAccount(app, 'Provider', 'pending');
        final bank = await correctionAccount(app, 'Bank', 'bank');
        await correctionMap(app, provider, method: 'qris');
        await correctionActivate(app, {provider: 0, bank: 0});
        await finance.saveSettlementFlags(
          127,
          expected: await finance.settlementFlags(),
          generation: generation,
          proof: await manualProof(app),
        );
        await finance.saveSettlementProvider(
          provider,
          bank,
          revision: 0,
          generation: generation,
          proof: await manualProof(app),
        );
        final item = await app.inventory.create(
          ProductInput(
            name: 'Synthetic item',
            sellingPrice: financeMoney(250000),
          ),
          initialQuantity: 12,
          unitCost: CostAmount.fromMoney(financeMoney(50000)),
        );
        final method = (await app.checkout.paymentMethods()).singleWhere(
          (m) => m.id == 'qris',
        );
        Future<SaleReceipt> checkout(int quantity) async {
          final cart = await financeCart(app, item, quantity: quantity);
          final amount = 250000 * quantity;
          final tender = NonCashTender(
            NonCashMethod.qris,
            financeMoney(amount),
            instrumentId: method.id,
            instrumentRevision: method.revision,
          ).confirm(cart.id, cart.revision, amount, amount, 0);
          return app.checkout.submit(
            cart.id,
            cart.revision,
            CheckoutInput(
              cash: true,
              tender: financeMoney(0),
              tenderRaw: '0',
              nonCash: tender,
            ),
          );
        }

        final checkoutTiming = Stopwatch()..start();
        for (var index = 0; index < 4; index++) {
          await checkout(1);
        }
        checkoutTiming.stop();
        final at = app.management.clock.milliseconds;
        final lotRows = (await finance.pendingReceipts(
          provider,
          limit: 2,
        )).rows;
        expect(lotRows, hasLength(2));
        final next = (await finance.pendingReceipts(provider, limit: 2)).next;
        expect(
          (await finance.pendingReceipts(provider, after: next, limit: 2)).rows,
          hasLength(2),
        );
        final lots = (await finance.pendingReceipts(provider)).rows;
        SettlementAllocation allocation(Map<String, Object?> row, int amount) =>
            (
              entry: row['entry_id'] as String,
              leg: row['leg'] as String,
              amount: amount,
              remaining: row['remaining'] as int,
            );
        Future<void> payout(
          int gross,
          int net,
          int fee,
          List<SettlementAllocation> allocations, {
          List<SettlementDeduction> deductions = const [],
        }) async {
          final req = FinanceSettlementRequest(
            id: correctionId(),
            provider: provider,
            revision: 1,
            destination: bank,
            at: at,
            zone: 'Asia/Jakarta',
            declared: gross,
            net: net,
            mdr: fee,
            evidence: 'Synthetic batch statement',
            allocations: allocations,
            deductions: deductions,
          );
          await finance.prepareSettlement(req, generation: generation);
          await finance.submitSettlement(
            req.id,
            generation: generation,
            proof: await manualProof(app),
          );
          await finance.finishSettlement(
            req.id,
            generation: generation,
            discard: false,
          );
        }

        await payout(600000, 595800, 4200, [
          allocation(lots[0], 250000),
          allocation(lots[1], 250000),
          allocation(lots[2], 100000),
        ]);
        final remaining = (await finance.pendingReceipts(provider)).rows;
        expect(
          remaining.fold(0, (sum, row) => sum + (row['remaining'] as int)),
          400000,
        );
        await payout(400000, 397200, 2800, [
          for (final row in remaining) allocation(row, row['remaining'] as int),
        ]);
        expect((await finance.summary()).balance[bank], financeMicros(993000));
        final sale = await checkout(4);
        final line = (await app.saleReturns.lookup(sale.number)).items.single;
        final preview = await app.saleReturns.preview(sale.id, [
          SaleReturnSelection(line.id, 2, SaleReturnCondition.good),
        ]);
        final returned = await app.saleReturns.post(
          preview,
          operationKey: 'synthetic-return',
          reason: 'Synthetic return',
        );
        final refund = await app.saleRefunds.settle(
          returned.id,
          SaleRefundIntent(
            SaleRefundMethod.external,
            instrument: (id: method.id, revision: method.revision),
          ),
          operationKey: 'synthetic-refund',
        );
        await app.management.reauthenticate(
          correctionPin,
          SaleRefundService.feePurpose,
        );
        await app.saleRefunds.recordFee(
          refund.id,
          financeMoney(1000),
          expectedRevision: 0,
          expectedGeneration: generation,
          operationKey: 'synthetic-refund-fee',
          reason: 'Synthetic confirmed fee',
          proof: app.management.claimFresh(SaleRefundService.feePurpose),
        );
        expect(
          await finance.settlementDeductionOptions(provider, at),
          hasLength(2),
        );
        final lot = (await finance.pendingReceipts(provider)).rows.single;
        expect(lot['disputed'], 1);
        await payout(
          1000000,
          492000,
          7000,
          [allocation(lot, 1000000)],
          deductions: [
            (refund: refund.id.value, feeRevision: null, amount: 500000),
            (refund: refund.id.value, feeRevision: 1, amount: 1000),
          ],
        );
        final summary = await finance.summary();
        expect(summary.balance[bank], financeMicros(1485000));
        expect(summary.balance['providerCost'], financeMicros(15000));
        expect(summary.balance['providerClearing'], financeMicros(0));
        expect(summary.balance['unassigned'], financeMicros(0));
        expect(await finance.settlementDeductionOptions(provider, at), isEmpty);
        await db.read(FinanceValidation.validate);
        debugPrint(
          'M5152 host four checkout fixture ms=${checkoutTiming.elapsedMilliseconds}',
        );
      } finally {
        await db.close();
        await folder.delete(recursive: true);
      }
    },
  );
}
