import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm5101_scheduled_backup_test.dart' as backup;
import 'm51_security_test.dart' as security;
import 'm53_qr_labels_test.dart' as labels;
import 'm55_lan_test.dart' as lan;

/// Replays the affected production boundaries using the existing native
/// fixtures. Printer transport is simulated and LAN uses test identities.
void main() {
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !const bool.fromEnvironment('KASIR_M5162_BACKUP')) {
    throw StateError('M5.16.4 operational checks require the V84 fixture');
  }
  // Native PIN derivation on the ARM32 fixtures outlasts the test package's
  // default watchdog in some cases. Performance gates remain separate.
  group(
    'authorization and privacy',
    security.main,
    timeout: const Timeout(Duration(minutes: 3)),
  );
  group('automatic backup at deadline', backup.main);
  group(
    'label validation and queue',
    labels.main,
    timeout: const Timeout(Duration(minutes: 3)),
  );
  group(
    'LAN authority and receipts',
    lan.main,
    timeout: const Timeout(Duration(minutes: 4)),
  );
  test('emit operational acceptance marker', () {
    debugPrint('M5164_OPERATIONS_RESULT {"suites":4,"schema":84}');
  });
}
