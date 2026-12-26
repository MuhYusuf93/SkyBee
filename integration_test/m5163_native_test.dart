import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/database/schema.dart';

import 'm5101_scheduled_backup_test.dart' as backup;
import 'm510_cashier_ui_test.dart' as cashier;
import 'm5161_integrity_test.dart' as integrity;
import 'm5162_checkout_performance_test.dart' as performance;
import 'm5162_checkout_recovery_test.dart' as recovery;
import 'm5163_localization_test.dart' as localization;
import 'm59_catalog_benchmark_test.dart' as catalog;

/// Runs the affected production paths from one isolated APK. The runner
/// resumes the original recovery fixture twice and checks the terminal marker.
void main() {
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !const bool.fromEnvironment('KASIR_M59_CHECKOUT_OVERLAP') ||
      !const bool.fromEnvironment('KASIR_M5162_REFINEMENT_UI') ||
      !const bool.fromEnvironment('KASIR_M5162_CASHIER_UI') ||
      !const bool.fromEnvironment('KASIR_M5162_BACKUP') ||
      !const bool.fromEnvironment('KASIR_M5162_SNAPSHOT_REVIEW')) {
    throw StateError('Isolated refinement and benchmark campaign required');
  }
  recovery.main();
  localization.main();
  cashier.main();
  performance.main();
  catalog.main();
  integrity.main();
  backup.main();
  test('emit complete M5.16.3 native campaign marker', () {
    debugPrint('M5163_NATIVE_RESULT {"schema":${Schema.version},"suites":7}');
  });
}
