import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/finance/application/finance_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/web/workspace_backup.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

const selection = 'm515-finance-web-fixture';
const phrase = 'synthetic finance restore fixture';
const shop = 'SYNTHETIC WEB FINANCE';

void _require(bool pass) {
  if (!pass) throw StateError('Unexpected finance fixture facts');
}

void _publish(Map<String, Object?> data) {
  final json = jsonEncode(data);
  web.document.documentElement?.setAttribute('data-m515-result', json);
  debugPrint('M515_WEB_RESULT $json');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_M515_WEB_FIXTURE')) {
    throw StateError('Isolated Web finance fixture required');
  }
  final factory = createDatabaseFactoryFfiWeb(
    options: SqfliteFfiWebOptions(indexedDbName: selection),
  );
  final path = WorkspaceBackup.activeDatabase(selection);
  DatabaseCoordinator open(int schema) => DatabaseCoordinator(
    factory: factory,
    databasePath: path,
    schemaVersion: schema,
  );
  var database = open(73);
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.15 Web fixture'))));
  try {
    final restored = WorkspaceBackup.hasSelection(selection);
    await WorkspaceBackup.verifyActiveDatabase(factory, selection);
    if (!restored) {
      database = open(72);
      final legacy = AppServices(database);
      await legacy.management.configure(shop, '0001', '0001');
      await legacy.management.unlock('0001');
      await legacy.inventory.create(
        ProductInput(
          name: 'Synthetic item',
          sellingPrice: Money(100000, 'IDR', 0),
        ),
        initialQuantity: 2,
        unitCost: CostAmount.fromMoney(Money(50000, 'IDR', 0)),
      );
      await database.close();
      database = open(73);
    }
    final app = AppServices(database);
    await app.management.unlock('0001');
    if (restored) {
      final balance = (await app.finance.summary()).balance;
      final rows = (await app.finance.journal()).entries;
      _require(
        balance['goods'] == BigInt.from(-100000000000) &&
            balance['inventory'] == BigInt.from(50000000000) &&
            rows.where((row) => row['kind'] == 'sale').length == 1,
      );
      _publish({
        'restored': true,
        'schema': 73,
        'goods': 100000,
        'inventory': 50000,
      });
      return;
    }
    final initial = await app.finance.summary();
    _require(initial.opening == null);
    final preview = await app.finance.previewOpening();
    _require(
      preview.positions.singleWhere((a) => a.key == 'inventory').value ==
          BigInt.from(100000000000),
    );
    await app.management.reauthenticate('0001', financePurpose);
    await app.finance.activate(
      preview,
      {},
      proof: app.management.claimFresh(financePurpose),
    );
    final product = await database.read(
      (db) async => EntityId(
        (await db.query('products', columns: ['id'])).single['id'] as String,
      ),
    );
    final draft = await app.cart.add((await app.cart.open()).id, product);
    await app.checkout.submit(draft.id, draft.revision, const CheckoutInput());

    final backup = WorkspaceBackup(
      factory,
      app.management,
      selectionKey: selection,
    );
    final archive = await backup.create(phrase);
    final corrupt = Uint8List.fromList(archive.bytes);
    corrupt[corrupt.length - 1] ^= 1;
    await app.management.reauthenticate('0001', 'restore');
    try {
      await backup.restore(
        corrupt,
        phrase,
        confirm: (name) async => name == shop,
      );
      throw StateError('Corrupt archive accepted');
    } on SecretBoxAuthenticationError {
      _require(!WorkspaceBackup.hasSelection(selection));
    }
    await app.management.reauthenticate('0001', 'restore');
    await backup.restore(
      archive.bytes,
      phrase,
      confirm: (name) async => name == shop,
    );
  } on Object catch (error) {
    _publish({'restored': false, 'failure': error.toString()});
    rethrow;
  } finally {
    await database.close();
  }
}
