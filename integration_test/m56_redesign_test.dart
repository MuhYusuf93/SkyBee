import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/support/m53_onboarding_widgets_suite.dart';
import '../test/support/m56_redesign_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError(
      'M5.6 requires an isolated fixture with background work paused',
    );
  }
  final factory = EncryptedFixtureFactory();
  group('Redesign', () => m56RedesignSuite(factory));
  group('Fresh onboarding', () => m53OnboardingWidgetsSuite(factory));
}
