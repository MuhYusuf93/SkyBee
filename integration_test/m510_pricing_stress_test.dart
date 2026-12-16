import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/m510_pricing_stress.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  testWidgets('M510 scoped pricing stress on 10,000 catalog SKUs', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final result = await m510PricingStress(
        EncryptedFixtureFactory(),
        android: true,
      );
      debugPrint('M510_PRICING_RESULT ${jsonEncode(result)}');
    });
  });
}
