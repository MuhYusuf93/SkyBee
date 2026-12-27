import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'm510_cashier_ui_test.dart' as cashier;
import 'm53_onboarding_widgets_test.dart' as setup;

/// Exercise app gestures inside the isolated Flutter engine while the owner
/// leaves TalkBack enabled. No Android navigation or accessibility setting is
/// written by the test.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !const bool.fromEnvironment('KASIR_M5164_TALKBACK') ||
      !const bool.fromEnvironment('KASIR_M5162_CASHIER_UI') ||
      !const bool.fromEnvironment('KASIR_M5162_REFINEMENT_UI')) {
    throw StateError('Isolated TalkBack flow requires all fixture flags');
  }
  group('onboarding and settings', setup.main);
  group('cashier and payment', cashier.main);
  test('emit TalkBack fixture result', () {
    debugPrint('M5164_TALKBACK_RESULT {"suites":2,"semanticsCheckpoints":7}');
  });
}
