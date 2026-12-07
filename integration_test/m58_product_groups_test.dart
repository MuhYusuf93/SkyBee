import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../test/support/management_inventory_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.8.1 requires an isolated SQLCipher fixture');
  }
  final run = DateTime.now().microsecondsSinceEpoch;
  var counter = 0;
  managementInventorySuite(
    EncryptedFixtureFactory(),
    () async => path.join(
      await getDatabasesPath(),
      'm5_regression_${run}_${counter++}.db',
    ),
  );
}
