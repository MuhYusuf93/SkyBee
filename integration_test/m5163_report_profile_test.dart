import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/m4_performance_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_PERFORMANCE_FIXTURE') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Native isolated report profiling fixture required');
  }
  final factory = EncryptedFixtureFactory();
  m4PerformanceSuite(
    factory,
    () async {
      final root = await Directory(
        await factory.getDatabasesPath(),
      ).createTemp('m5163_report_');
      addTearDown(() => root.delete());
      return '${root.path}/m5_regression_5163300000.db';
    },
    'Android SQLCipher',
    products: 250,
    sales: 10000,
    nativeReportProfile: true,
  );
  test('emit native report campaign marker', () {
    debugPrint(
      'M5163_REPORT_RESULT {"sales":10000,"products":250,"exports":2,"overlaps":2,"profile":$kProfileMode}',
    );
  });
}
