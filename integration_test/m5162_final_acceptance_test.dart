import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/data/database/schema.dart';

import 'm5101_scheduled_backup_test.dart' as backup;
import 'm510_cashier_ui_test.dart' as cashier;
import 'm5162_checkout_recovery_test.dart' as recovery;

/// Replays the affected entry points from one verified APK and source tree.
/// The runner counts two intentional process stops in the first suite and
/// accepts the terminal marker only after the UI and snapshot tests pass too.
void main() {
  if (!const bool.fromEnvironment('KASIR_M5162_BACKUP') ||
      !const bool.fromEnvironment('KASIR_M5162_SNAPSHOT_REVIEW') ||
      !const bool.fromEnvironment('KASIR_M5162_CASHIER_UI') ||
      !const bool.fromEnvironment('KASIR_M5162_REFINEMENT_UI')) {
    throw StateError('All M5.16.2 final acceptance scenarios are required');
  }
  recovery.main();
  cashier.main();
  backup.main();
  test('emit the final acceptance artifact marker', () {
    debugPrint('M5162_FINAL_RESULT {"schema":${Schema.version},"suites":3}');
  });
}
