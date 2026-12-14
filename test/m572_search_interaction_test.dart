import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m572_search_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m572SearchSuite(
    () async {
      final directory = await Directory.systemTemp.createTemp('kasir_d3_');
      final app = AppServices(
        DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: '${directory.path}/search.db',
        ),
      );
      await app.management.configure('Synthetic D.3 store', '0001', '0001');
      return app;
    },
    (app) async {
      await app.database.close();
      await File(app.database.databasePath).parent.delete(recursive: true);
    },
  );
}
