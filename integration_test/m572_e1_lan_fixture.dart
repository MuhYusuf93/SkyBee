import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

void _expect(bool condition, String evidence) {
  if (!condition) throw StateError(evidence);
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Named integration fixture required');
  }
  runApp(const MaterialApp(home: Scaffold(body: Text('Synthetic LAN E.1'))));
  await binding.endOfFrame;
  final databases = Directory(await getDatabasesPath());
  final root = Directory('${databases.path}/m572-e1-$nonce');
  final cache = '${databases.parent.path}/cache/m572-e1-$nonce';
  final command = File('$cache-command');
  final signal = File('$cache.json');
  final ticket = File('$cache-ticket');
  final stop = File('$cache-done');
  final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
  final checks = <String>[];
  var stage = 'command';
  var passed = false;

  Future<void> write(String status) => signal.writeAsString(
    jsonEncode({'result': status, 'checks': checks, 'stage': stage}),
    flush: true,
  );

  AppServices open(String alias) {
    final folder = Directory('${root.path}/$alias')
      ..createSync(recursive: true);
    final path = '${folder.path}/store.db';
    return AppServices(
      DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        encryption: EncryptedDatabase(path, keyName: alias, platform: platform),
      ),
      backupPlatform: platform,
    );
  }

  try {
    _expect(
      await command.exists() && !root.existsSync(),
      'Fresh named sandbox required',
    );
    final input = (jsonDecode(await command.readAsString()) as Map)
        .cast<String, String>();
    if (input['role'] == 'host') {
      stage = 'host';
      final app = open('host');
      final host = LanHost(app.inventory, app.management, platform);
      try {
        const pin = '8041';
        await app.management.configure('Synthetic LAN E.1', pin, pin);
        await app.management.unlock(pin);
        await app.management.reauthenticate(pin, 'security');
        await app.management.setTaskPattern(
          3,
          warehousePin: '3790',
          confirmation: '3790',
        );
        await app.management.unlock(pin);
        final product = await app.inventory.create(
          ProductInput(
            name: 'Synthetic LAN Coffee',
            sellingPrice: Money(20000, 'IDR', 0),
          ),
          initialQuantity: 3,
          unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        );
        var cart = await app.cart.open();
        cart = await app.cart.add(cart.id, product);
        await app.checkout.submit(
          cart.id,
          cart.revision,
          const CheckoutInput(),
        );
        await host.start(input['ip']!, notificationTitle: 'Synthetic LAN E.1');
        await ticket.writeAsString(await host.invite(), flush: true);
        checks.add('native-host-checkout');
        await write('READY');
        final deadline = DateTime.now().add(const Duration(seconds: 140));
        while (!await stop.exists() && DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
        }
        _expect(await stop.exists(), 'Warehouse fixture did not finish');
        await host.close();
        stage = 'host-integrity';
        final stock = await app.inventory.detail(product);
        _expect(stock.quantity == 4, 'LAN receipt and checkout stock mismatch');
        _expect(
          (await app.reports.reconcile()).consistent,
          'Host financial integrity',
        );
        checks.add('stock-and-financial-integrity');
        await app.management.reauthenticate(pin, 'recovery');
        const code =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        await app.backups.confirmRecovery(code, code);
        final archive = await app.backups.create();
        final restored = open('restore');
        try {
          final preview = await restored.backups.inspectBeforeSetup(
            archive.file,
            code,
          );
          try {
            await restored.backups.restoreBeforeSetup(preview, confirmed: true);
          } finally {
            await preview.dispose();
          }
          await restored.management.unlock(pin);
          _expect(
            (await restored.inventory.detail(product)).quantity == 4,
            'Restored stock',
          );
          _expect(
            (await restored.reports.reconcile()).consistent,
            'Restored reconciliation',
          );
          await restored.database.read((db) async {
            await EncryptedDatabase.requireCipher(db);
            await DatabaseValidation.integrity(db);
            _expect(await db.getVersion() == 64, 'Restored schema');
          });
          checks.add('encrypted-v64-archive-and-restore');
        } finally {
          await restored.database.close();
        }
      } finally {
        await host.close();
        await app.database.close();
      }
    } else {
      _expect(input['role'] == 'warehouse', 'Unknown fixture role');
      stage = 'warehouse';
      final warehouse = LanWarehouse(platform);
      await warehouse.load();
      try {
        await warehouse.pair(input['invitation']!);
        final page = await warehouse.catalog('Synthetic LAN Coffee');
        final product = (page['products'] as List).cast<LanJson>().single;
        _expect(
          product['free'] == 2,
          'Host checkout not reflected in warehouse',
        );
        final filtered = await warehouse.catalog(
          'coffee',
          filter: ProductSelectionFilter(
            minimumPriceMinor: 25000,
            currencyCode: 'IDR',
          ),
        );
        _expect(
          (filtered['products'] as List).isEmpty,
          'Remote filter ignored',
        );
        final deep = await warehouse.deepCatalog(
          DeepSearchRequest(query: 'coffee'),
        );
        _expect(
          (deep['products'] as List).cast<LanJson>().single['id'] ==
              product['id'],
          'Deep catalog result mismatch',
        );
        checks.add('tls-pairing-filter-and-deep-catalogue');
        await warehouse.saveLines(
          [
            {
              'id': product['id'],
              'revision': product['revision'],
              'stockRevision': product['stockRevision'],
              'count': 2,
              'costMicros': 3000 * CostAmount.scale,
              'confirmedFree': false,
            },
          ],
          currency: page['currency'] as String,
          zone: page['zone'] as String,
        );
        await warehouse.submit();
        _expect(
          warehouse.receipt != null && warehouse.lines.isEmpty,
          'LAN receipt rejected',
        );
        checks.add('warehouse-receipt');
      } finally {
        await warehouse.disconnect(ownerReconciled: true);
      }
    }
    passed = true;
  } on Object catch (error) {
    // Drop all wire data and credentials, including exception arguments.
    checks.add('failure-$stage-${error.runtimeType}');
  } finally {
    try {
      final keys = Directory('${databases.parent.path}/no_backup');
      final prefix = 'secret-test-m51-$nonce-';
      await for (final file in keys.list(followLinks: false)) {
        final name = file.uri.pathSegments.last;
        if (file is File && name.startsWith(prefix)) {
          await const KasirPlatform().removeSecret(name.substring(7));
        }
      }
      if (await root.exists()) await root.delete(recursive: true);
      for (final file in [command, ticket, stop]) {
        if (await file.exists()) await file.delete();
      }
    } on Object {
      passed = false;
      checks.add('cleanup-failed');
    }
    await write(passed ? 'PASS' : 'FAIL');
  }
}
