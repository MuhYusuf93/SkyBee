import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/repositories/sqlite_reports_repository.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:kasir_app/features/lan/application/wifi_direct.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

/// Interactive USB-controlled acceptance fixture. Only the named test DB and
/// its wrapped workspace are used. The test controller exchanges an invitation
/// privately over USB and never reads credentials from an operational app.
Future<void> main() async {
  const deep = bool.fromEnvironment('KASIR_M583_DIRECT_FIXTURE');
  const databaseName = DatabaseCoordinator.androidDatabaseName;
  final namespace = deep
      ? RegExp(
          r'^m5_acceptance_([0-9]{13})\.db$',
        ).firstMatch(databaseName)?.group(1)
      : null;
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      (deep
          ? namespace == null
          : databaseName != 'm5_acceptance_202612030001.db')) {
    throw StateError('Isolated Wi-Fi Direct fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final fixture = _Fixture(namespace: namespace);
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ListenableBuilder(
            listenable: fixture,
            builder: (_, _) =>
                Text('SkyBee Wi-Fi Direct fixture\n${fixture.status}'),
          ),
        ),
      ),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(fixture.run()));
}

final class _Fixture extends ChangeNotifier {
  _Fixture({required this.namespace});
  final String? namespace;
  static const controlSkuName = 'Direct Fixture Rice';
  final storage = lanStorage();
  late final DatabaseCoordinator database;
  late final AppServices app;
  late final LanWarehouse warehouse;
  late final LanHost host;
  late final Directory directory;
  WifiDirectSession? session;
  String status = 'waiting';
  bool dropResponse = false;
  int receiptRequests = 0, statusRequests = 0;
  String? lastPeer, lastLocal;

  File file(String name) => File(path.join(directory.path, name));

  Future<void> report(int command, LanJson body) async {
    status = '${body['ok'] == false ? 'error' : 'ready'} · $command';
    final pending = file('result.tmp');
    await pending.writeAsString(
      jsonEncode({'sequence': command, ...body}),
      flush: true,
    );
    await pending.rename(file('result.json').path);
    notifyListeners();
  }

  Future<void> run() async {
    final databases = await getDatabasesPath();
    directory = Directory(
      path.join(
        path.dirname(databases),
        'files',
        namespace == null ? 'm55_direct_fixture' : 'm583_direct_$namespace',
      ),
    );
    await directory.create(recursive: true);
    database = await DatabaseCoordinator.android();
    app = AppServices(database);
    warehouse = LanWarehouse(storage);
    await warehouse.load();
    host = LanHost(
      app.inventory,
      app.management,
      storage,
      testStage: (stage, request) async {
        if (stage != 'beforeResponse') return;
        lastPeer = request.connectionInfo?.remoteAddress.address;
        lastLocal = request.requestedUri.host;
        if (request.uri.path == '/v1/receipt-status') statusRequests++;
        if (request.uri.path != '/v1/receipt') return;
        receiptRequests++;
        if (!dropResponse) return;
        dropResponse = false;
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
        throw const SocketException(
          'fixture response interrupted after commit',
        );
      },
    );
    // Never replay an ADB command left by a previous process.
    var sequence = await file('command.json').exists()
        ? (jsonDecode(await file('command.json').readAsString())
                  as LanJson)['sequence']
              as int
        : 0;
    await report(0, {'ok': true});
    while (true) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!await file('command.json').exists()) continue;
      final input =
          jsonDecode(await file('command.json').readAsString()) as LanJson;
      final next = input['sequence'] as int;
      if (next <= sequence) continue;
      sequence = next;
      try {
        final result = await execute(input);
        await report(sequence, {'ok': true, ...result});
        if (input['action'] == 'finish') return;
      } catch (error) {
        if (const ['host', 'discover', 'connect'].contains(input['action'])) {
          await session?.close();
          session = null;
        }
        await report(sequence, {
          'ok': false,
          'error': error is AppError
              ? error.message
              : error.runtimeType.toString(),
          'pending': warehouse.operation != null,
          'draftLines': warehouse.lines.length,
        });
      }
    }
  }

  Future<LanJson> execute(LanJson command) async {
    switch (command['action']) {
      case 'seed':
        if (!await app.management.isConfigured) {
          await app.management.configure(
            'Synthetic Direct Shop',
            '8041',
            '8041',
          );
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
              name: controlSkuName,
              sellingPrice: Money(20000, 'IDR', 0),
            ),
            initialQuantity: 5,
            unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
          );
          if (namespace != null) {
            await database.transaction(
              (sql) => sql.update('store_feature_policy', {
                'product_groups_enabled': 1,
              }, where: 'id=1'),
            );
            await app.inventory.createProductGroup(
              draftId: const IdGenerator().next(),
              name: 'Direct Powder',
              attributeLabel: 'Scent',
              products: [
                for (final size in [400000, 800000])
                  GroupedProductInput(
                    ProductInput(
                      name: 'Lavender $size',
                      barcode: '221$size',
                      sellingPrice: Rupiah(20000),
                      attributes: ProductAttributes(sizeMilli: size, unit: 'g'),
                    ),
                    choice: const ProductGroupChoice(variant: 'Lavender'),
                    initialQuantity: 5,
                    unitCost: CostAmount.fromRupiah(Rupiah(1000)),
                  ),
              ],
            );
          }
        }
        return audit();
      case 'host':
        await app.management.unlock('8041');
        session = WifiDirectSession(storage, host: true);
        await session!.begin();
        final link = await waitPath();
        await host.start(link.owner.address, direct: session);
        return describe(link);
      case 'discover':
        await session?.close();
        session = WifiDirectSession(storage, host: false);
        await session!.begin();
        return {};
      case 'peers':
        return {
          'peers': [
            for (final peer in await session!.peers())
              {'name': peer.name, 'id': peer.id},
          ],
        };
      case 'connect':
        await session!.connect(command['peer'] as String);
        final link = await waitPath();
        await warehouse.selectTransport(session);
        return describe(link);
      case 'invite':
        await app.management.unlock('8041');
        await file(
          'invitation.txt',
        ).writeAsString(await host.invite(), flush: true);
        return {};
      case 'pair':
        final invite = file('invitation.txt');
        try {
          await warehouse.pair(await invite.readAsString());
        } finally {
          await invite.delete();
        }
        return catalog();
      case 'catalog':
        return catalog();
      case 'deep':
        return deep();
      case 'loseResponse':
        dropResponse = true;
        return {};
      case 'receive':
        final page = await warehouse.catalog('Direct Fixture');
        final row = (page['products'] as List).single as LanJson;
        await warehouse.saveLines(
          [
            {
              'id': row['id'],
              'name': row['name'],
              'revision': row['revision'],
              'stockRevision': row['stockRevision'],
              'count': 2,
              'costMicros': 1000 * CostAmount.scale,
              'confirmedFree': false,
            },
          ],
          currency: page['currency'] as String,
          zone: page['zone'] as String,
        );
        await warehouse.submit();
        return catalog();
      case 'retry':
        if (warehouse.operation == null) {
          throw StateError('No unresolved operation');
        }
        await warehouse.submit();
        return catalog();
      case 'disconnect':
        await warehouse.releaseDirect();
        await host.close();
        await session?.close();
        session = null;
        return {
          'pending': warehouse.operation != null,
          'draftLines': warehouse.lines.length,
        };
      case 'sell':
        final id = await database.read(
          (sql) async => EntityId(
            (await sql.query(
                  'products',
                  columns: ['id'],
                  where: 'name=?',
                  whereArgs: [controlSkuName],
                )).single['id']
                as String,
          ),
        );
        var cart = await app.cart.open();
        if (cart.completedId != null) cart = await app.cart.next(cart.id);
        cart = await app.cart.add(cart.id, id);
        await app.checkout.submit(
          cart.id,
          cart.revision,
          const CheckoutInput(),
        );
        return audit();
      case 'audit':
        return audit();
      case 'finish':
        await warehouse.releaseDirect();
        await host.close();
        await session?.close();
        await database.close();
        return {};
      default:
        throw StateError('Invalid test command');
    }
  }

  Future<WifiDirectPath> waitPath() async {
    final watch = Stopwatch()..start();
    while (watch.elapsed < const Duration(seconds: 165)) {
      final result = await session!.path();
      if (result != null) return result;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    throw const AppError('m55DirectTimeout');
  }

  LanJson describe(WifiDirectPath link) => {
    'local': link.local.address,
    'owner': link.owner.address,
    if (link.ownerName != null) 'ownerName': link.ownerName,
    'interface': link.interface,
    'prefix': link.prefix,
  };

  Future<LanJson> catalog() async {
    final page = await warehouse.catalog('Direct Fixture');
    return {
      'stock': ((page['products'] as List).single as LanJson)['quantity'],
      'paired': warehouse.paired,
      'pending': warehouse.operation != null,
      'draftLines': warehouse.lines.length,
    };
  }

  Future<LanJson> deep() async {
    if (namespace == null) {
      throw StateError('Deep Search fixture mode required');
    }
    await warehouse.catalog('');
    final watch = Stopwatch()..start();
    final global = await warehouse.deepCatalog(
      DeepSearchRequest(query: 'direct powder lavender 400g'),
    );
    final roundTrip = watch.elapsedMilliseconds;
    final match = (global['products'] as List).cast<LanJson>().single;
    final request = DeepSearchRequest(
      groupId: EntityId(match['group'] as String),
      rankingHint: 'lavender 400g',
    );
    final result = await warehouse.deepCatalog(request);
    final rows = (result['products'] as List).cast<LanJson>();
    final sizes = await warehouse.deepCatalog(
      request,
      facet: CatalogFacet.size,
    );
    final options = (sizes['options'] as List).cast<LanJson>();
    final exact = await warehouse.exactProduct('221800000');
    if (rows.length != 2 ||
        rows.first['id'] != match['id'] ||
        options.length != 2 ||
        options.any((option) => option['sku_count'] != 1) ||
        exact?['id'] != rows.last['id'] ||
        rows.any((row) => row.containsKey('reference_cost_micros'))) {
      throw StateError('Deep Search facts differ on the Direct link');
    }
    return {
      'globalRoundTripMs': roundTrip,
      'scopedSkus': rows.length,
      'facetOptions': options.length,
      'exactCode': true,
      'pending': warehouse.operation != null,
    };
  }

  Future<LanJson> audit() => database.read((sql) async {
    await DatabaseValidation.integrity(sql);
    final product = (await sql.query(
      'products',
      where: 'name=?',
      whereArgs: [controlSkuName],
    )).single;
    final operations = await sql.query('lan_receipt_operations');
    return {
      'stock': product['stock_quantity'],
      'valueMicros': product['inventory_value_micros'],
      'receipts': operations.where((row) => row['receipt_id'] != null).length,
      'incomplete': operations
          .where((row) => row['receipt_id'] == null && row['rejection'] == null)
          .length,
      'sales': (await sql.query('sale_transactions')).length,
      'payments': (await sql.query('payments')).length,
      'ledgerBalanced': (await SqliteReportsRepository.reconcileDatabase(
        sql,
      )).consistent,
      'receiptRequests': receiptRequests,
      'statusRequests': statusRequests,
      'observedPeer': lastPeer,
      'observedLocal': lastLocal,
    };
  });
}
