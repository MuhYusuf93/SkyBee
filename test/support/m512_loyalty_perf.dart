import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_platform/kasir_platform.dart';

typedef LoyaltyPerfTiming = void Function(Duration wait, Duration held);

/// Runs normal service operations against a representative synthetic member.
Future<Map<String, Object?>> m512LoyaltyPerf(
  Directory parent,
  DatabaseCoordinator Function(String path, LoyaltyPerfTiming timing)
  coordinator,
  KasirPlatform platform,
) async {
  final root = await parent.createTemp('m512_perf_');
  var waiting = 0, held = 0;
  final db = coordinator('${root.path}/perf_fixture.db', (wait, lease) {
    waiting += wait.inMicroseconds;
    held += lease.inMicroseconds;
  });
  var date = DateTime.utc(2026, 11, 4, 8);
  final app = AppServices(
    db,
    clock: StoreClock(now: () => date),
    backupPlatform: platform,
  );
  const barcode = '000512001';
  const historySize = 120, catalogSize = 101, samples = 16;
  try {
    await app.management.configure('SYNTHETIC LOYALTY PERF', '0001', '0001');
    await app.management.unlock('0001');
    final member = (await app.members.create(
      const MemberInput(
        name: 'Synthetic returning shopper',
        phone: '081230000061',
      ),
      requestId: const IdGenerator().next(),
    )).id;
    final sku = await app.inventory.create(
      ProductInput(
        name: 'Synthetic target item',
        barcode: barcode,
        sellingPrice: Rupiah(10000),
      ),
      initialQuantity: 1000,
      unitCost: CostAmount.fromRupiah(Rupiah(2500)),
    );
    // Copy the catalog shape in one synthetic write. Only the target SKU
    // has stock, and every measured sale and historical payment uses checkout.
    await db.transaction((sql) async {
      final template = (await sql.query(
        'products',
        where: 'id=?',
        whereArgs: [sku.value],
      )).single;
      final insert = sql.batch();
      for (var i = 1; i < catalogSize; i++) {
        final name = 'Synthetic background item $i';
        insert.insert('products', {
          ...template,
          'id': const IdGenerator().next().value,
          'name': name,
          'normalized_name': normalizeName(name),
          'sku': 'STRESS-$i',
          'barcode': null,
          'stock_quantity': 0,
          'inventory_value_micros': 0,
          'stock_revision': 0,
        });
      }
      await insert.apply(noResult: true);
    });
    debugPrint('M512_PERF_STAGE catalog $catalogSize ready');
    var draft = await app.cart.open();
    final choice = CustomerChoice(id: member);
    for (var i = 0; i < historySize; i++) {
      if (i % 4 == 0) date = date.add(const Duration(days: 1));
      draft = await app.cart.selectMember(draft.id, choice);
      draft = await app.cart.add(draft.id, sku);
      await app.checkout.submit(
        draft.id,
        draft.revision,
        CheckoutInput(memberIntent: true, customer: choice),
      );
      draft = await app.cart.next(draft.id);
      if ((i + 1) % 40 == 0) {
        debugPrint('M512_PERF_STAGE historical sales ${i + 1}');
      }
    }

    Future<List<int>> measure(Future<void> Function() run) async {
      waiting = held = 0;
      final timer = Stopwatch()..start();
      await run();
      return [timer.elapsedMicroseconds, waiting, held];
    }

    Future<Map<String, Object?>> sample(bool active) async {
      if (active) {
        await app.management.unlock('0001');
        await app.loyalty.save(
          0,
          const PointRules(enabled: true),
          const TierRules(
            enabled: true,
            history: true,
            levels: [
              LoyaltyTier(
                'regular',
                'Regular',
                spent: 500000,
                sales: 80,
                days: 20,
                multiplier: 150,
              ),
            ],
          ),
        );
      }
      final times = <String, List<List<int>>>{
        for (final name in ['lookup', 'scanCart', 'quote', 'submit', 'settle'])
          name: [],
      };
      final cold = await measure(() async {
        draft = await app.cart.selectMember(draft.id, choice);
        expect(
          draft.loyalty?.member?.tier?.activity.sales,
          active ? historySize + samples + 1 : null,
        );
      });
      draft = await app.cart.selectMember(draft.id, const CustomerChoice());
      for (var i = 0; i < samples + 1; i++) {
        times['lookup']!.add(
          await measure(() async {
            final matches = await app.members.forCheckout(
              draft.id,
              query: 'Synthetic returning',
            );
            expect(matches.items.single.id, member);
          }),
        );
        draft = await app.cart.selectMember(draft.id, choice);
        times['scanCart']!.add(
          await measure(() async {
            final found = await app.search.scan(barcode);
            draft = await app.cart.add(
              draft.id,
              found.id,
              selectedUnit: found.scannedUnit,
            );
            expect(draft.total.amountMinor, 10000);
          }),
        );
        times['quote']!.add(
          await measure(() async {
            final read = await app.cart.read(draft.id);
            expect(read.total.amountMinor, 10000);
          }),
        );
        times['submit']!.add(
          await measure(() async {
            final sale = await app.checkout.submit(
              draft.id,
              draft.revision,
              CheckoutInput(
                mode: PaymentMode.debt,
                memberIntent: true,
                customer: choice,
              ),
            );
            expect(sale.loyaltyEarned, active ? 1 : 0);
            expect(sale.outstanding, 10000);
          }),
        );
        final plan = await app.receivables.preview(member, Rupiah(10000));
        times['settle']!.add(
          await measure(() async {
            await app.receivables.record(plan);
          }),
        );
        draft = await app.cart.next(draft.id);
      }

      List<int> percentile(List<List<int>> values, int percent) => [
        for (var column = 0; column < 3; column++)
          ([for (final values in values.skip(1)) values[column]]
            ..sort())[(samples * percent + 99) ~/ 100 - 1],
      ];
      return {
        'memberSelect': cold,
        for (final phase in times.entries)
          phase.key: [
            phase.value.first,
            percentile(phase.value, 50),
            percentile(phase.value, 95),
          ],
      };
    }

    final off = await sample(false);
    debugPrint('M512_PERF_STAGE off complete');
    final on = await sample(true);
    // The timed cashier workload can outlive the Owner's normal five-minute
    // session. Reauthenticate before the untimed Owner-only verification.
    await app.management.unlock('0001');
    final finalProfile = await app.loyalty.profile(member);
    expect(finalProfile.member!.balance, samples + 1);
    expect(
      finalProfile.member!.tier!.activity.sales,
      historySize + 2 * (samples + 1),
    );
    expect(finalProfile.pending, 0);
    return {
      'catalog': catalogSize,
      'initialSales': historySize,
      'samples': samples,
      'order': ['total', 'wait', 'lease'],
      'off': off,
      'on': on,
    };
  } finally {
    await db.close();
    await root.delete(recursive: true);
  }
}
