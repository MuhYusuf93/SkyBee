import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:sqflite/sqflite.dart';

import 'support/encrypted_fixture_factory.dart';
import 'support/m5172_benchmark.dart';
import 'support/m5172_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android benchmark fixture required');
  }
  test(
    'Payroll 1,200 slips, paged review, collective draft and PDF on SQLCipher',
    () async {
      final root = await databaseFactory.getDatabasesPath();
      final token = DateTime.now().millisecondsSinceEpoch;
      final path = '$root/m5_regression_517_2_100_$token.db';
      final factory = EncryptedFixtureFactory();
      var heldUs = 0, waitUs = 0, leases = 0;
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: path,
        onLeaseBreakdown: (sample) {
          heldUs += sample.held.inMicroseconds;
          waitUs +=
              sample.processWait.inMicroseconds +
              sample.gateWait.inMicroseconds;
          leases++;
        },
      );
      try {
        final app = AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2027, 1, 5, 11),
            elapsedMilliseconds: () => 0,
          ),
        );
        final result = await payrollBenchmark(
          app,
          100,
          12,
          finalizationsPerPeriod: 5,
          progress: (phase, milliseconds) =>
              debugPrint('M5172_BENCH_STAGE $phase ${milliseconds}ms'),
        );
        expect(result['slips'], 1200);
        expect(result['finalized'], 60);
        final cashier = await checkPayrollCashier(app);
        debugPrint(
          'M5172_LEASES {"count":$leases,"heldUs":$heldUs,"waitUs":$waitUs}',
        );
        debugPrint(
          'M5172_BENCH_RESULT {"employees":100,"slips":1200,"finalized":60,"cashier":${jsonEncode(cashier)}}',
        );
      } finally {
        await db.close();
        await factory.deleteDatabase(path);
      }
    },
    timeout: const Timeout(Duration(minutes: 18)),
  );
}
