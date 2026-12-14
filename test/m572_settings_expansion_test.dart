import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m572_settings_expansion_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m572SettingsExpansionSuite(
    () async {
      final root = await Directory.systemTemp.createTemp('kasir_d07_');
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${root.path}/m5_regression_d07.db',
        ),
      );
      await app.management.configure('Synthetic D07 store', '0001', '0001');
      await app.management.unlock('0001');
      return app;
    },
    (app) async {
      await app.database.close();
      final path = app.database.databasePath;
      await databaseFactoryFfi.deleteDatabase(path);
      await File(path).parent.delete();
    },
  );
}
