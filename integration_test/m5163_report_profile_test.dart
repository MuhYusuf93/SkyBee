import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/m4_performance_suite.dart';
import 'm5101_scheduled_backup_test.dart' show exerciseScheduledCsvArchive;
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
      addTearDown(() => root.delete(recursive: true));
      return '${root.path}/m5_regression_5163300000.db';
    },
    'Android SQLCipher',
    products: 250,
    sales: 10000,
    nativeReportProfile: true,
    encryptionFor: factory.encryptionFor,
    scheduledArchive:
        const bool.fromEnvironment('KASIR_M5164_SCHEDULED_CSV_OVERLAP')
        ? exerciseScheduledCsvArchive
        : null,
  );
  test('emit native report campaign marker', () {
    const csvOverlap = bool.fromEnvironment('KASIR_M5164_CSV_OVERLAP');
    final runs = csvOverlap ? 1 : 2;
    debugPrint(
      'M5163_REPORT_RESULT {"sales":10000,"products":250,"exports":$runs,"overlaps":$runs,"csvOverlap":$csvOverlap,"profile":$kProfileMode}',
    );
  });
}
