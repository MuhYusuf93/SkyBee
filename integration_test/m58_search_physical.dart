import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/catalog/domain/product_selection_filter.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/domain/product_group.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:sqflite/sqflite.dart';

/// Runs the real TLS catalogue on a local network, with a fresh SQLCipher
/// database and wrapped workspace. ADB moves the one-time synthetic invite
/// between the two private fixture caches without logging it.
Future<void> main() async {
  const name = String.fromEnvironment('KASIR_FIXTURE_DATABASE');
  const address = String.fromEnvironment('KASIR_M58_HOST_ADDRESS');
  final nonce = RegExp(
    r'^m5_acceptance_([0-9]{10,20})\.db$',
  ).firstMatch(name)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null ||
      InternetAddress.tryParse(address) == null) {
    throw StateError('Named M5.8 LAN fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('M5.8 LAN fixture'))),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  final root = Directory(
    '${Directory(await getDatabasesPath()).parent.path}/cache',
  );
  File file(String name) => File('${root.path}/m58-$nonce-$name');
  final result = file('result.json');
  Future<void> record(Map<String, Object?> value) =>
      result.writeAsString(jsonEncode(value), flush: true);
  final db = await DatabaseCoordinator.android();
  LanHost? host;
  var stage = 'role';
  try {
    if ((await LanHost.addresses()).contains(address)) {
      stage = 'host-setup';
      final app = AppServices(db);
      await app.management.configure('M58 LAN Fixture', '8041', '8041');
      await app.management.unlock('8041');
      await app.management.reauthenticate('8041', 'security');
      await app.management.setTaskPattern(
        3,
        warehousePin: '3790',
        confirmation: '3790',
      );
      await app.management.unlock('8041');
      for (final name in ['Aqua 600 ml', 'Aqua 1500 ml', 'Air Mineral']) {
        await app.inventory.create(
          ProductInput(name: name, sellingPrice: Money(20000, 'IDR', 0)),
          initialQuantity: 5,
          unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        );
      }
      await db.transaction(
        (sql) => sql.update('store_feature_policy', {
          'product_groups_enabled': 1,
        }, where: 'id=1'),
      );
      await app.inventory.createProductGroup(
        draftId: const IdGenerator().next(),
        name: 'Public Laundry',
        attributeLabel: 'Aroma',
        products: [
          for (final (size, code) in [
            (400000, '0001334001'),
            (800000, '0001338001'),
          ])
            GroupedProductInput(
              ProductInput(
                name: 'Lavender $size',
                barcode: code,
                sellingPrice: Money(20000, 'IDR', 0),
                attributes: ProductAttributes(sizeMilli: size, unit: 'g'),
              ),
              choice: const ProductGroupChoice(variant: 'Lavender'),
              initialQuantity: 5,
              unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
            ),
        ],
      );
      stage = 'host-start';
      host = app.lanHost;
      await host.start(address);
      await file('invite').writeAsString(await host.invite(), flush: true);
      await record({'host': 'ready'});
      await _waitFor(file('stop'));
      await host.close();
      host = null;
      await record({'host': 'closed'});
    } else {
      stage = 'client-pair';
      final invitation = file('invite');
      await _waitFor(invitation);
      final workspace = LanWarehouse(lanStorage());
      await workspace.pair(await invitation.readAsString());
      await invitation.delete();
      stage = 'client-search';
      await workspace.catalog('');
      if (!workspace.supportsAdaptiveSearch) {
        throw StateError('Missing search capability');
      }
      final watch = Stopwatch()..start();
      final response = await workspace.catalog('aqau 0,6 l', suggestions: true);
      final latency = watch.elapsedMilliseconds;
      final result = (response['products'] as List<dynamic>).single as LanJson;
      if (result['name'] != 'Aqua 600 ml' ||
          result['free'] != 5 ||
          result.containsKey('reference_cost_micros')) {
        throw StateError('Unexpected catalogue result');
      }
      final submitted = await workspace.catalog('600 aqua');
      if ((submitted['products'] as List<dynamic>).single['id'] !=
          result['id']) {
        throw StateError('Submitted result differs');
      }
      final filtered = await workspace.catalog(
        'aqua',
        suggestions: true,
        filter: ProductSelectionFilter(
          minimumPriceMinor: 25000,
          currencyCode: 'IDR',
        ),
      );
      if ((filtered['products'] as List<dynamic>).isNotEmpty) {
        throw StateError('Filter ignored');
      }
      stage = 'client-deep-search';
      if (!workspace.supportsDeepSearch) {
        throw StateError('Missing deep search capability');
      }
      stage = 'client-global';
      final deepWatch = Stopwatch()..start();
      final global = await workspace.deepCatalog(
        DeepSearchRequest(query: 'public laundry lavender 400g'),
      );
      final deepLatency = deepWatch.elapsedMilliseconds;
      final match = (global['products'] as List).cast<LanJson>().single;
      if (!(match['name'] as String).contains('400') ||
          match['group'] is! String ||
          match.containsKey('reference_cost_micros')) {
        throw StateError('Global query or public contract differs');
      }
      stage = 'client-scoped';
      final scoped = DeepSearchRequest(
        groupId: EntityId(match['group'] as String),
        rankingHint: 'lavender 400g',
      );
      final alternatives = await workspace.deepCatalog(scoped);
      final rows = (alternatives['products'] as List).cast<LanJson>();
      if (rows.length != 2 || rows.first['id'] != match['id']) {
        throw StateError('Scoped ranking or alternatives differ');
      }
      stage = 'client-facet';
      final facet = await workspace.deepCatalog(
        scoped,
        facet: CatalogFacet.size,
      );
      final options = (facet['options'] as List).cast<LanJson>();
      if (options.length != 2 ||
          !options.any(
            (item) => item['id'] == 'weight:400000' && item['sku_count'] == 1,
          ) ||
          !options.any(
            (item) => item['id'] == 'weight:800000' && item['sku_count'] == 1,
          )) {
        throw StateError('Scoped facet counts differ');
      }
      stage = 'client-exact';
      final exact = await workspace.exactProduct('0001338001');
      if (exact?['id'] != rows.last['id'] ||
          await workspace.exactProduct('Lavender 800000') != null) {
        throw StateError('Exact catalogue scan differs');
      }
      await record({
        'client': 'passed',
        'roundTripMs': latency,
        'deepRoundTripMs': deepLatency,
        'scopedSkuCount': rows.length,
        'facetOptions': options.length,
        'exactCode': 'passed',
      });
    }
  } catch (error) {
    await record({
      'failed': stage,
      'errorType': error.runtimeType.toString(),
      if (error is SocketException) 'networkError': error.osError?.errorCode,
    });
  } finally {
    await host?.close();
    await db.close();
  }
}

Future<void> _waitFor(File file) async {
  final watch = Stopwatch()..start();
  while (!await file.exists()) {
    if (watch.elapsed > const Duration(seconds: 100)) {
      throw StateError('Fixture control file timed out');
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
