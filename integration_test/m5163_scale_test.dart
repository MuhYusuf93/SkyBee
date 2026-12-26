import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';

import '../test/m5163_catalog_staging_test.dart';
import '../test/m5163_large_data_benchmark_test.dart';
import '../test/support/m51_report_export_suite.dart';
import '../test/support/m53_stocktake_widgets_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated data and presentation fixture required');
  }
  final factory = EncryptedFixtureFactory();
  Future<DatabaseCoordinator> open() async {
    final root = await Directory(
      await factory.getDatabasesPath(),
    ).createTemp('m5163_scale_');
    final path = '${root.path}/m5_regression_5163_77.db';
    addTearDown(() async {
      await factory.deleteDatabase(path);
      await root.delete();
    });
    return DatabaseCoordinator(
      factory: factory,
      databasePath: path,
      gate: const AndroidDatabaseGate(),
    );
  }

  m5163CatalogStagingSuite(open);
  m5163LargeDataSuite(open, spreadsheetRows: 5000, spreadsheetSamples: 3);
  // Native SQLCipher and the PIN KDF also run during fixture setup. Use a
  // watchdog for the full case and keep the measured workload limits separate.
  group(
    'Native report export',
    () => m51ReportExportSuite(
      factory,
      caseTimeout: const Timeout(Duration(minutes: 5)),
    ),
  );
  group('Native stocktake UI', () => m53StocktakeWidgetsSuite(factory));
  test('emit isolated data and presentation campaign marker', () {
    debugPrint(
      'M5163_SCALE_RESULT {"schema":84,"stagingRows":10000,'
      '"spreadsheetRows":5000,"loyaltyHistory":1200,"suites":4}',
    );
  });
}
