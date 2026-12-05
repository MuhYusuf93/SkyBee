import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';

/// Launch the normal UI against a named, synthetic SQLCipher fixture. Build
/// through test_android.ps1 -PrepareOnly and keep the protected packages intact.
Future<void> main() async {
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(
        r'^m5_acceptance_[0-9]{10,20}\.db$',
      ).hasMatch(DatabaseCoordinator.androidDatabaseName)) {
    throw StateError('Requires a named, isolated M5.5 fixture');
  }
  WidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('KASIR_M55_MANUAL_SEED') &&
      !await LanWarehouse.hasConfiguration(lanStorage())) {
    final database = await DatabaseCoordinator.android();
    try {
      final app = AppServices(database);
      if (!await app.management.isConfigured) {
        // Public synthetic credentials used exclusively by this fixture.
        await app.management.configure('M55 Synthetic Store', '8041', '8041');
        await app.management.unlock('8041');
        await app.management.reauthenticate('8041', 'security');
        await app.management.setTaskPattern(
          3,
          warehousePin: '3790',
          confirmation: '3790',
        );
        await app.management.unlock('8041');
        await app.inventory.create(
          ProductInput(
            name: 'M55 Synthetic Rice',
            sellingPrice: Money(20000, 'IDR', 0),
          ),
          initialQuantity: 5,
          unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        );
      }
    } finally {
      await database.close();
    }
  }
  runApp(const KasirApp());
}
