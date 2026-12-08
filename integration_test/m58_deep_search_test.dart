import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../test/support/m583_deep_search_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.8.3 requires an isolated SQLCipher fixture');
  }
  final run = DateTime.now().microsecondsSinceEpoch;
  m583DeepSearchSuite(
    EncryptedFixtureFactory(),
    () async => p.join(await getDatabasesPath(), 'm5_regression_$run.db'),
  );
}
