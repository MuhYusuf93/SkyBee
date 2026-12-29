import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5172_payroll_widget_suite.dart';
import 'm5172_payroll_test.dart' as safe_payroll;
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android integration fixture required');
  }
  final factory = EncryptedFixtureFactory();
  String? path;
  var passed = false;
  const exerciseSettlement = bool.fromEnvironment(
    'KASIR_PAYROLL_UI_SETTLEMENT',
  );
  const realmeRefinement = bool.fromEnvironment('KASIR_M5172_REALME');
  if (realmeRefinement) safe_payroll.main();
  payrollWidgetSuite(
    factory,
    () async {
      final root = await databaseFactory.getDatabasesPath();
      return path =
          '$root/m5_regression_517_2_20_${DateTime.now().millisecondsSinceEpoch}.db';
    },
    completed: () => passed = true,
    exerciseSettlement: exerciseSettlement,
    exerciseCashier: true,
    exerciseBatch: realmeRefinement,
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
        'M5172_UI_RESULT {"ownerSlip":true,"warehouseHidden":true,"windowSecure":true,"cashier":true,"settlement":$exerciseSettlement,"batchProgress":$realmeRefinement}',
      );
    }
  });
}
