import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m53_cashier_lock_suite.dart' show CashierSyntheticScreens;
import 'support/m54_employee_access_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late File provisioned;
  setUpAll(() async {
    final root = await Directory.systemTemp.createTemp('kasir_m54_snapshot_');
    addTearDown(() => root.delete(recursive: true));
    provisioned = File('${root.path}/provisioned.db');
    final db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${root.path}/seed.db',
    );
    try {
      await provisionM54EmployeeStore(
        AppServices(
          db,
          clock: StoreClock(
            now: () => DateTime.utc(2026, 11, 6),
            elapsedMilliseconds: () => 0,
          ),
          biometrics: CashierSyntheticScreens(),
        ),
      );
      // Copy policy and real verifiers into a separate database per test.
      // Each test still unlocks a fresh session and makes actual PIN attempts.
      await db.read((sql) => sql.execute('VACUUM INTO ?', [provisioned.path]));
    } finally {
      await db.close();
    }
  });
  m54EmployeeAccessSuite(
    databaseFactoryFfi,
    copyProvisioned: (path) async {
      await provisioned.copy(path);
    },
  );
}
