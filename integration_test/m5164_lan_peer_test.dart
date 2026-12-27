import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

const _product = 'M5164 Synthetic Rice';
const _pin = '8041';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const nonce = String.fromEnvironment('SKYBEE_LAN_PEER_FIXTURE');
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      !RegExp(r'^5164[0-9]{8}$').hasMatch(nonce)) {
    throw StateError('Named, isolated LAN fixture required');
  }
  testWidgets(
    'Android peer tests host authority and retries over the physical LAN',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: Text('SkyBee LAN fixture'))),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final root = Directory('${await getDatabasesPath()}/m5164_peer_$nonce');
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final role = (await File('${root.path}/role').readAsString()).trim();
        expect(role, anyOf('host', 'warehouse'));
        try {
          if (role == 'host') {
            await _host(root, platform);
          } else {
            await _warehouse(root, platform);
          }
          debugPrint(
            'M5164_LAN_PEER_RESULT {"role":"$role","physicalLan":true}',
          );
        } finally {
          for (final alias in [
            'lan-tls-v1',
            'lan-warehouse-v1',
            'm5164-peer-db',
          ]) {
            await platform.removeSecret(alias);
          }
          await root.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

Future<void> _host(Directory root, KasirPlatform platform) async {
  final path = '${root.path}/host.db';
  final database = DatabaseCoordinator(
    factory: databaseFactory,
    databasePath: path,
    gate: AndroidDatabaseGate(platform),
    encryption: EncryptedDatabase(
      path,
      keyName: 'm5164-peer-db',
      platform: platform,
    ),
  );
  final app = AppServices(database, backupPlatform: platform);
  var withheld = false;
  final host = LanHost(
    app.inventory,
    app.management,
    platform,
    testStage: (stage, request) async {
      if (stage == 'beforeResponse' &&
          request.uri.path == '/v1/receipt' &&
          !withheld) {
        withheld = true;
        final socket = await request.response.detachSocket(writeHeaders: false);
        socket.destroy();
      }
    },
  );
  try {
    await app.management.configure('M5164 synthetic LAN', _pin, _pin);
    await app.management.unlock(_pin);
    await app.management.reauthenticate(_pin, 'security');
    await app.management.setTaskPattern(
      3,
      warehousePin: '3790',
      confirmation: '3790',
    );
    await app.management.unlock(_pin);
    final item = await app.inventory.create(
      ProductInput(name: _product, sellingPrice: Rupiah(10000)),
      initialQuantity: 5,
      unitCost: CostAmount.fromRupiah(Rupiah(3000)),
    );
    final address = (await File('${root.path}/address').readAsString()).trim();
    const windowProbe = MethodChannel('kasir_app/window_probe');
    final focused = Stopwatch()..start();
    while (await windowProbe.invokeMethod<bool>('hasFocus') != true) {
      if (focused.elapsed >= const Duration(seconds: 15)) {
        throw StateError('Isolated LAN host window never gained focus');
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    await host.start(
      address,
      notificationTitle: 'SkyBee LAN fixture',
      notificationText: 'Synthetic receipt test',
    );
    debugPrint('M5164_LAN_HOST_READY');
    final invite = await host.invite();
    await File(
      '${root.path}/invite.partial',
    ).writeAsString(invite, flush: true);
    await File('${root.path}/invite.partial').rename('${root.path}/invite');
    await _waitFor(root, 'posted');
    expect(withheld, isTrue);
    expect((await app.inventory.detail(item)).quantity, 7);
    final cart = await app.cart.open();
    final draft = await app.cart.add(cart.id, item);
    await app.checkout.submit(draft.id, draft.revision, const CheckoutInput());
    final product = await app.inventory.detail(item);
    expect(product.quantity, 6);
    expect(product.valueMicros, 18000000000);
    await database.read((db) async {
      await DatabaseValidation.integrity(db);
      expect(await db.query('lan_receipt_operations'), hasLength(1));
      expect(await db.query('sale_transactions'), hasLength(1));
    });
    await File('${root.path}/checked-out').create();
    await _waitFor(root, 'catalog-read');
    await host.revoke();
    await File('${root.path}/revoked').create();
    await _waitFor(root, 'denied');
  } finally {
    await host.close();
    await database.close();
  }
}

Future<void> _warehouse(Directory root, KasirPlatform platform) async {
  final warehouse = LanWarehouse(platform);
  await warehouse.load();
  final invitation = await (await _waitFor(root, 'invite')).readAsString();
  await warehouse.pair(invitation);
  await File('${root.path}/invite').delete();
  final page = await warehouse.catalog(_product);
  final item = (page['products'] as List).cast<LanJson>().single;
  await warehouse.saveLines(
    [
      {
        'id': item['id'],
        'name': item['name'],
        'revision': item['revision'],
        'stockRevision': item['stockRevision'],
        'count': 2,
        'costMicros': 3000 * CostAmount.scale,
        'confirmedFree': false,
      },
    ],
    currency: page['currency'] as String,
    zone: page['zone'] as String,
  );
  await expectLater(warehouse.submit(), throwsA(isA<Exception>()));
  final operation = warehouse.operation;
  expect(operation, isNotNull);
  final resumed = LanWarehouse(platform);
  await resumed.load();
  expect(resumed.operation, operation);
  await resumed.submit();
  expect(resumed.receipt, isNotNull);
  expect(resumed.lines, isEmpty);
  await File('${root.path}/posted').create();
  await _waitFor(root, 'checked-out');
  final after = (await resumed.catalog(_product))['products'] as List;
  expect((after.single as LanJson)['quantity'], 6);
  await File('${root.path}/catalog-read').create();
  await _waitFor(root, 'revoked');
  await expectLater(resumed.catalog(_product), throwsA(isA<AppError>()));
  await File('${root.path}/denied').create();
  await _waitFor(root, 'finished');
  await resumed.disconnect(ownerReconciled: false);
}

Future<File> _waitFor(Directory root, String name) async {
  final file = File('${root.path}/$name');
  final watch = Stopwatch()..start();
  while (!await file.exists() && watch.elapsed < const Duration(minutes: 3)) {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  if (!await file.exists()) throw StateError('Missing LAN fixture stage $name');
  return file;
}
