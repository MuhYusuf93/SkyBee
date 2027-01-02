import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/finance/application/finance_validation.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/expiry_handling.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

/// Local Web SQL regression on an isolated origin and synthetic IndexedDB.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M574_WEB_FIXTURE')) {
    throw StateError('Isolated Web fixture required');
  }
  var now = DateTime.utc(2027, 1, 1);
  final db = DatabaseCoordinator(
    factory: createDatabaseFactoryFfiWeb(
      options: SqfliteFfiWebOptions(indexedDbName: 'm574-expiry-test'),
    ),
    databasePath: 'm574-${DateTime.now().microsecondsSinceEpoch}.db',
  );
  final app = AppServices(db, clock: StoreClock(now: () => now));
  var stage = 'setup';
  Map<String, Object?> result;
  try {
    await app.management.configure('Toko Uji', '8417', '8417');
    await app.management.unlock('8417');
    final inv = app.inventory;
    final product = await inv.create(
      ProductInput(
        name: 'Susu Uji Web',
        sku: 'M574WEB',
        sellingPrice: Rupiah(20000),
        expiryEnabled: true,
      ),
      initialQuantity: 5,
      unitCost: CostAmount.fromRupiah(Rupiah(8000)),
      expiry: CalendarDate('2027-01-03'),
    );
    await inv.receive(
      product,
      15,
      CostAmount.fromRupiah(Rupiah(8000)),
      operationKey: 'undated stock',
    );
    now = DateTime.utc(2027, 1, 2, 17);
    stage = 'visibility';
    final settings = app.settings;
    Future<void> visible(bool enabled) async {
      final current = await settings.storeProfile();
      final pending = await settings.previewStoreProfile(
        changes: current.values.copyWith(expiry: enabled),
      );
      await settings.applyStoreProfile(pending, preserveUnrelatedCost: true);
    }

    await visible(false);
    try {
      await inv.expiryLots(ExpiryWorklist.expired);
      throw StateError('Disabled expiry route opened');
    } on AppError catch (error) {
      if (error.message != 'm574TrackingDisabled') rethrow;
    }
    if (!SettingsSearchIndex()
        .search('expiry date', (_) => true)
        .any((entry) => entry.id == 'catalog.warnings')) {
      throw StateError('Expiry settings search missing');
    }
    if ((await app.search.scan('M574WEB')).saleable != 15) {
      throw StateError('Expiry eligibility changed');
    }
    await visible(true);
    stage = 'posting';
    final expired = (await inv.expiryLots(
      ExpiryWorklist.expired,
    )).page.items.single;
    final preview = await inv.reviewExpiryRemoval([expired.id!]);
    await inv.removeExpiredLots(
      [(batch: expired.id!, quantity: 5)],
      proof: preview.proof,
      operationKey: 'web removal',
      reason: 'Dikeluarkan',
      physicalConfirmed: true,
    );
    final productAfter = await inv.detail(product);
    if (productAfter.quantity != 15 ||
        productAfter.expired != 0 ||
        productAfter.valueMicros !=
            CostAmount.fromRupiah(Rupiah(120000)).micros ||
        (await inv.expiryHistory()).items.single.batches != 1) {
      throw StateError('Expiry ledger did not reconcile');
    }
    await db.read(FinanceValidation.validate);
    result = {'pass': true, 'schema': db.schemaVersion, 'stage': 'complete'};
  } on Object catch (error) {
    result = {
      'pass': false,
      'schema': db.schemaVersion,
      'stage': stage,
      'error': error.runtimeType.toString(),
    };
  } finally {
    await db.close();
  }
  web.document.documentElement!.setAttribute(
    'data-m574-result',
    jsonEncode(result),
  );
}
