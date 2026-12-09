import 'dart:io';

import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'support/m53_supplier_schedules_widgets_suite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  Directory? root;
  late File provisioned;
  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp(
      'kasir_schedule_template_',
    );
    root = directory;
    provisioned = File('${directory.path}/provisioned.db');
    final db = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: '${directory.path}/seed.db',
    );
    try {
      await provisionSupplierScheduleStore(AppServices(db));
      await db.read((sql) => sql.execute('VACUUM INTO ?', [provisioned.path]));
    } finally {
      await db.close();
    }
  });
  tearDownAll(() async => root?.delete(recursive: true));
  m53SupplierSchedulesWidgetsSuite(
    databaseFactoryFfi,
    copyProvisioned: (path) async {
      await provisioned.copy(path);
    },
  );
}
