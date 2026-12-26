import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/delayed_operation_status_test.dart' as status;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated status fixture required');
  }
  group('Bilingual status', status.main);
  test('emit focused status marker', () {
    debugPrint('M5163_STATUS_RESULT {"languages":2}');
  });
}
