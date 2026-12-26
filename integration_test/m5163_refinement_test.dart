import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/delayed_operation_status_test.dart' as status;
import '../test/support/m51_report_export_suite.dart';
import '../test/support/m53_stocktake_widgets_suite.dart';
import '../test/support/m59_catalog_suite.dart';
import 'm5163_localization_test.dart' as localization;
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated refinement fixture required');
  }
  final factory = EncryptedFixtureFactory();
  group('Bilingual status', status.main);
  group('Bilingual dispatch', localization.main);
  group(
    'Catalog posting',
    () => m59CatalogDatabaseSuite(factory, widgets: true),
  );
  group(
    'Report export',
    () => m51ReportExportSuite(
      factory,
      caseTimeout: const Timeout(Duration(minutes: 5)),
    ),
  );
  group('Stocktake status', () => m53StocktakeWidgetsSuite(factory));
  test('emit refinement result', () {
    debugPrint('M5163_REFINEMENT_RESULT {"profile":$kProfileMode,"suites":5}');
  });
}
