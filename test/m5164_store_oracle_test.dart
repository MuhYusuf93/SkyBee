import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/checkout_settlement.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
import 'package:kasir_app/features/inventory/domain/stock_rules.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5164_store_oracle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('exact mixed sale, repayment, return and damage reconcile', () async {
    final root = await Directory.systemTemp.createTemp('m5164_oracle_');
    final database = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${root.path}/oracle.db',
    );
    addTearDown(() async {
      await database.close();
      await root.delete(recursive: true);
    });
    var now = DateTime.utc(2026, 12, 23);
    final app = AppServices(
      database,
      clock: StoreClock(now: () => now, elapsedMilliseconds: () => 0),
    );
    final proof = await postStoreOracle(app, (value) => now = value);
    await verifyStoreOracle(app, proof);
  });

  test('384 seeded sale partitions conserve every original amount', () {
    final random = Random(5164);
    for (var scenario = 0; scenario < 384; scenario++) {
      final pack = random.nextInt(40) + 1;
      final sold = pack * (random.nextInt(20) + 1) + random.nextInt(pack);
      final quantity = random.nextInt(sold) + 1;
      final unitPrice = random.nextInt(99999) + 1;
      final original = sold * unitPrice - random.nextInt(unitPrice);
      // Distribute the remainder one unit at a time using repeated addition.
      // This independently derives floor-prefix amounts without division of
      // a cumulative product or a production money/rounding helper.
      final perUnit = original ~/ sold;
      final remainder = original % sold;
      var carried = 0;
      final pieces = List.generate(sold, (_) {
        carried += remainder;
        if (carried < sold) return perUnit;
        carried -= sold;
        return perUnit + 1;
      });
      final first = returnShare(original, sold, 0, quantity);
      expect(first, pieces.take(quantity).fold(0, (a, b) => a + b));
      expect(first, inInclusiveRange(0, original));
      var returned = quantity;
      var value = first;
      while (returned < sold) {
        final next = random.nextInt(sold - returned) + 1;
        final amount = returnShare(original, sold, returned, next);
        expect(
          amount,
          pieces.skip(returned).take(next).fold(0, (a, b) => a + b),
        );
        returned += next;
        value += amount;
      }
      expect(returned, sold);
      expect(value, original);
    }
  });

  test('384 seeded checkout and pack cases conserve cash and stock value', () {
    final random = Random(516401);
    Money amount(int minor) => Money(minor, 'IDR', 0);
    for (var scenario = 0; scenario < 384; scenario++) {
      final subtotal = 1 + random.nextInt(1000000);
      final external = random.nextInt(subtotal + 1);
      final tendered = random.nextInt(subtotal * 2);
      final step = [0, 100, 500, 1000][scenario % 4];
      final settlement = CheckoutSettlement.calculate(
        amount(subtotal),
        amount(tendered),
        nonCash: amount(external),
        step: step,
      );
      final residual = subtotal - external;
      final rounded = step == 0 ? residual : residual ~/ step * step;
      final due = tendered >= max(1, rounded) ? rounded : residual;
      final applied = min(due, tendered);
      expect(settlement.total.amountMinor, due + external);
      expect(settlement.rounding.amountMinor, residual - due);
      expect(settlement.paid.amountMinor, external + applied);
      expect(settlement.debt.amountMinor, due - applied);
      expect(settlement.cash.change.amountMinor, tendered - applied);
      expect(
        settlement.paid.amountMinor + settlement.debt.amountMinor,
        settlement.total.amountMinor,
      );

      final pack = 2 + random.nextInt(39);
      final packs = 2 + random.nextInt(20);
      final singles = random.nextInt(pack);
      final stock = packs * pack + singles;
      final sold = (1 + random.nextInt(packs - 1)) * pack;
      final value = 1 + random.nextInt(100000000);
      final cost = removalCost(
        quantity: stock,
        valueMicros: value,
        remove: sold,
      );
      expect(
        (cost * stock - value * sold).abs(),
        lessThanOrEqualTo(stock ~/ 2),
      );
      final leftover = stock - sold;
      final finalCost = removalCost(
        quantity: leftover,
        valueMicros: value - cost,
        remove: leftover,
      );
      expect(cost + finalCost, value);
      expect(leftover % pack, singles);
      expect(
        () => removalCost(
          quantity: leftover,
          valueMicros: value - cost,
          remove: leftover + 1,
        ),
        throwsA(
          isA<AppError>().having(
            (error) => error.message,
            'reason',
            'insufficientStock',
          ),
        ),
      );
    }
  });
}
