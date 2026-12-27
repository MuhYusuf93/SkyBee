import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';

import 'm5_acceptance_app.dart' show m5AcceptanceShell;

/// Starts the real onboarding on a dedicated, retained TalkBack fixture.
void main() {
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(
        r'^m5_acceptance_5164[0-9]+\.db$',
      ).hasMatch(DatabaseCoordinator.androidDatabaseName)) {
    throw StateError('m5164IsolatedManualFixtureRequired');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(m5AcceptanceShell(const KasirApp()));
}
