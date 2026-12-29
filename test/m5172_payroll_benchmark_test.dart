import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../integration_test/support/m5172_benchmark.dart';
import '../integration_test/support/m5172_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'M5.17.2 cashier smoke and comparable V88 and V89 timings',
    () async {
      final stats = {
        for (final version in [88, 89]) '$version': <Map<String, int>>[],
      };
      for (var sample = 0; sample < 4; sample++) {
        for (final version in sample.isEven ? [88, 89] : [89, 88]) {
          final db = DatabaseCoordinator(
            factory: databaseFactoryFfi,
            databasePath: inMemoryDatabasePath,
            schemaVersion: version,
          );
          try {
            final app = AppServices(db);
            await app.management.configure(
              'Synthetic timing store',
              '0001',
              '0001',
            );
            await app.management.unlock('0001');
            await app.settings.applyStoreProfile(
              await app.settings.previewStoreProfile(
                template: StoreProfileTemplate.custom,
              ),
            );
            stats['$version']!.add(await checkPayrollCashier(app));
          } finally {
            await db.close();
          }
        }
      }
      debugPrint('M5172_CASHIER_COMPARE ${jsonEncode(stats)}');
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
  for (final (workers, months) in [(5, 4), (25, 4), (100, 12)]) {
    test(
      'M5.17.2 benchmark $workers employees over $months periods',
      () async {
        final db = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        final app = AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2027, 1, 5, 11),
            elapsedMilliseconds: () => 0,
          ),
        );
        final result = await payrollBenchmark(app, workers, months);
        expect(result['slips'], workers * months);
      },
      timeout: const Timeout(Duration(minutes: 9)),
    );
  }
}
