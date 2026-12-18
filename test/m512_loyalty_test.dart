import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/loyalty/domain/loyalty_models.dart';
import 'package:kasir_app/features/pricing/domain/adaptive_pricing_engine.dart';
import 'package:kasir_app/features/pricing/domain/pricing_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m512_loyalty_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('minor units and fixed-point earning have deterministic boundaries', () {
    expect(earnedPoints(150000, 10000, 1, 100), 15);
    expect(earnedPoints(150000, 10000, 1, 150), 22);
    expect(earnedPoints(9999, 10000, 1, 999), 0);
    const rules = PointRules(
      enabled: true,
      maxBasisPoints: 3500,
      maxAmount: 5000,
      maxPoints: 49,
    );
    expect(rules.maximum(12550, 350), 43);
    expect(rules.maximum(99999, 350), 49);
    expect(rules.maximum(12550, -12), 0);
  });

  test(
    'restricted lines cannot qualify other SKUs for a targeted promotion',
    () {
      final at = DateTime.utc(2026, 12, 18);
      const engine = AdaptivePricingEngine();
      const category = PricingCategory(
        'c',
        1,
        'Reseller',
        2000,
        sku: {
          'A': CategoryPrice(CategoryPriceKind.percent, 2000, minimumUnits: 2),
        },
      );
      const ordinary = PricingItem('A', 1, 10000);
      const retail = PricingItem('B', 1, 15000, choice: CartPriceChoice.retail);
      const general = PricingItem(
        'B',
        1,
        15000,
        choice: CartPriceChoice.general,
      );
      const campaign = AdaptivePromotion(
        'promo',
        1,
        'Minimum',
        AdaptivePromoKind.minimum,
        minimum: 20000,
        value: 5000,
        customers: {'c'},
      );
      for (final restricted in [retail, general]) {
        expect(
          engine
              .quote(
                [ordinary, restricted],
                [campaign],
                localTime: at,
                category: category,
              )
              .net,
          25000,
        );
      }
      final generalMinimum = engine.quote(
        [ordinary, general],
        [
          const AdaptivePromotion(
            'promo',
            1,
            'Minimum',
            AdaptivePromoKind.minimum,
            minimum: 20000,
            value: 5000,
          ),
        ],
        localTime: at,
        category: category,
      );
      expect(generalMinimum.net, 20000);
      final conversion = engine.quote(
        [
          const PricingItem(
            'A',
            2,
            10000,
            choices: [PricingUnitChoice('pack', 1, 2, 18000)],
          ),
        ],
        [],
        localTime: at,
        category: category,
      );
      expect(conversion.net, 16000);
    },
  );

  test(
    'V68 migration, loyalty sale and retry, return and settlement',
    () async {
      final result = await m512Fixture(
        Directory.systemTemp,
        (path, schema) => DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: path,
          schemaVersion: schema,
        ),
      );
      // Synthetic timing only. These samples do not represent a device gate.
      // ignore: avoid_print
      print('M512_LOYALTY_RESULT ${jsonEncode(result)}');
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
