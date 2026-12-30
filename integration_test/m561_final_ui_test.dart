import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/data/database/database_gate.dart';

import '../test/support/m561_final_ui_cases.dart';
import '../test/support/m561_appearance_cases.dart';
import 'm561_final_performance_test.dart' as performance;
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Requires the isolated and paused Android runner');
  }
  if (!const bool.fromEnvironment('M561_UI_ONLY')) performance.main();
  for (final language in ['id', 'en']) {
    testWidgets('appearance sample stays static ($language)', (tester) async {
      await exerciseDisplayMatrix(tester, language: language);
    });
  }
  m561FinalUiCases(
    EncryptedFixtureFactory(),
    gate: const AndroidDatabaseGate(),
    logResult: true,
  );
}
