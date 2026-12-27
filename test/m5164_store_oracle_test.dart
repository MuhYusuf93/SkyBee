import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/sale_return_models.dart';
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
}
