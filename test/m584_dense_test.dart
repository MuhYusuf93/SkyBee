import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'support/database_contract_suite.dart' show productRow, fixtureId;
import '../integration_test/support/m584_extra.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test(
    'M584 dense sales overlap with live search',
    () async {
      final dir = await Directory.systemTemp.createTemp('m584_');
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${dir.path}/m5_regression_12345678_1.db',
      );
      final app = AppServices(db);
      try {
        await app.management.configure('Synthetic Warehouse', '8417', '8417');
        await db.transaction((sql) async {
          for (final (i, name) in ['Sabun', 'Minyak Sania', 'Zaitun'].indexed) {
            await sql.insert('products', {
              ...productRow(i + 1, name, barcode: '0058400${i + 1}'),
              'stock_tracking_enabled': 0,
              'stock_quantity': 999,
              'cost_complete': 1,
              'reference_cost_micros': 0,
            });
          }
        });
        await additionalSearchEvidence(
          app,
          EntityId(fixtureId(1)),
          EntityId(fixtureId(2)),
        );
        await db.read((sql) async {
          expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        });
      } finally {
        await db.close();
        await databaseFactoryFfi.deleteDatabase(db.databasePath);
        await dir.delete();
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
