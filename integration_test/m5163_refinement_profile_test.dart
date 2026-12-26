import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm5162_checkout_performance_test.dart' as checkout;
import 'm5163_report_profile_test.dart' as reports;
import 'm5163_runtime_profile_test.dart' as runtime;

void main() {
  // The runtime suite requests three controlled fixture restarts before it
  // returns. The other workloads run only after the last cold sample.
  group('Native runtime', runtime.main);
  group('Native report history', reports.main);
  group('Steady-state checkout and receiving', checkout.main);
  test('emit final profile campaign marker', () {
    expect(kProfileMode, isTrue);
    debugPrint('M5163_REFINEMENT_PROFILE {"profile":true,"suites":3}');
  });
}
