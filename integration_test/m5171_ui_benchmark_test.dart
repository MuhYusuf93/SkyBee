import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/m5171_attendance_routes.dart';
import '../test/support/m5171_benchmark.dart';
import '../test/support/m5171_pagination_widget.dart';
import '../test/support/m5171_quick_verification.dart';
import '../test/support/m5171_widgets.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('An isolated Android fixture is required.');
  }
  final factory = EncryptedFixtureFactory();
  Future<String> path() async {
    final directory = await Directory(
      await databaseFactory.getDatabasesPath(),
    ).createTemp('m5171_');
    addTearDown(() => directory.delete(recursive: true));
    return '${directory.path}/m5_regression_517_1.db';
  }

  const mixed = bool.fromEnvironment('KASIR_M5171_BENCHMARK_MIXED');
  if (const bool.fromEnvironment('KASIR_M5171_ROUTES_ONLY')) {
    m5171AttendanceRoutes(factory, path);
    test('M5.17.1 attendance route result marker', () {
      debugPrint('M5171_UI_RESULT {"drawerShortcut":true,"roleRoutes":true}');
    });
    return;
  }
  if (const bool.fromEnvironment('KASIR_M5171_PAGING_ONLY')) {
    m5171PaginationWidget(factory, path);
    test('M5.17.1 pagination result marker', () {
      debugPrint('M5171_UI_RESULT {"paging":true}');
    });
    return;
  }
  if (mixed) {
    m5171Benchmark(
      factory,
      path,
      mixed: true,
      dense: const bool.fromEnvironment('KASIR_M5171_BENCHMARK_DENSE'),
    );
    test('M5.17.1 mixed performance fixture result marker', () {
      debugPrint('M5171_MIXED_RESULT {"mixedBenchmark":true}');
    });
    return;
  }
  m5171Widgets(factory, path);
  m5171QuickVerification(factory, path);
  if (const bool.fromEnvironment('KASIR_M5171_BENCHMARK')) {
    m5171Benchmark(factory, path);
  }
  test('M5.17.1 widget fixture result marker', () {
    debugPrint('M5171_UI_RESULT {"calendar":true,"hid":true}');
  });
}
