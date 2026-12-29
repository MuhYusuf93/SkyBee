import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../integration_test/support/m5172_benchmark.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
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
