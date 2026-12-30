import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5172_payroll_widget_suite.dart';
import 'm5173_payroll_finance_test.dart' as finance;
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android fixture required');
  }
  if (!const bool.fromEnvironment('KASIR_M5173_UI_ONLY')) {
    finance.main();
  }
  final factory = EncryptedFixtureFactory();
  String? path;
  var passed = false;
  payrollWidgetSuite(
    factory,
    () async {
      final root = await databaseFactory.getDatabasesPath();
      return path =
          '$root/m5_regression_517_3_1_${DateTime.now().millisecondsSinceEpoch}.db';
    },
    completed: () => passed = true,
    exerciseCashier: true,
    exerciseCorrection: true,
    exerciseAnalytics: true,
    secureFlag: () async =>
        await const MethodChannel(
          'kasir_app/window_probe',
        ).invokeMethod<bool>('secureFlag') ==
        true,
  );
  tearDownAll(() async {
    if (path case final file?) await factory.deleteDatabase(file);
    if (passed) {
      debugPrint(
        'M5173_UI_RESULT {"ownerCorrection":true,"warehouseHidden":true,"windowSecure":true,"cashier":true,"analyticsReconciliationDetail":true}',
      );
    }
  });
}
