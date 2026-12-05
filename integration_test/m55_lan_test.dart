import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_transport.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:sqflite/sqflite.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:path/path.dart' as path_util;

import '../test/support/m55_lan_suite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Requires the isolated and paused Android runner');
  }
  var suffix = 0;
  String unique() => '${DateTime.now().microsecondsSinceEpoch}${suffix++}';
  m55LanSuite(
    open: ({version, path}) => DatabaseCoordinator.android(
      databaseName: path == null
          ? 'm5_acceptance_${unique()}.db'
          : path_util.basename(path),
    ),
    platform: () => KasirPlatform(fixtureNamespace: 'test-m51-${unique()}'),
  );
  test(
    'encrypted archive restores LAN receipt and rejects stale authority',
    () async {
      final serial = unique();
      final root = Directory(
        path_util.join(await getDatabasesPath(), 'm55_portable_$serial'),
      );
      expect(await root.exists(), isFalse);
      await root.create();
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$serial');
      final file = path_util.join(root.path, 'fixture.db');
      const keyName = 'm55-fixture-db';
      final db = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: file,
        gate: const AndroidDatabaseGate(),
        encryption: EncryptedDatabase(
          file,
          keyName: keyName,
          platform: platform,
        ),
      );
      final app = AppServices(db, backupPlatform: platform);
      final backup = BackupService(db, app.management, platform: platform);
      final identity = LanTlsIdentity.generate();
      final host = LanHost(
        app.inventory,
        app.management,
        platform,
        fixtureIdentity: identity,
        lifetime: FixtureLanHostLifetime(platform),
      );
      BackupInspection? inspected;
      try {
        await app.management.configure(
          'Synthetic archive shop',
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
        final id = await app.inventory.create(
          ProductInput(
            name: 'Portable Rice',
            sellingPrice: Money(20000, 'IDR', 0),
          ),
          initialQuantity: 1,
          unitCost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        );
        await host.start(InternetAddress.loopbackIPv4.address);
        final warehouse = LanWarehouse(platform, allowLoopbackForTest: true);
        await warehouse.load();
        await warehouse.pair(await host.invite());
        final old = host.endpoint!;
        final token =
            (jsonDecode(
                  await platform.key('lan-warehouse-v1', allowCreate: false),
                )
                as LanJson)['token'];
        Future<(String, String)> receive() async {
          final page = await warehouse.catalog('Portable');
          final product = (page['products'] as List).single as LanJson;
          final op = const IdGenerator().next().value;
          final payload = jsonEncode({
            'currency': page['currency'],
            'zone': page['zone'],
            'lines': [
              {
                'id': id.value,
                'revision': product['revision'],
                'stockRevision': product['stockRevision'],
                'count': 2,
                'costMicros': 3000 * CostAmount.scale,
                'confirmedFree': false,
              },
            ],
          });
          final result = await old.call('receipt', {
            'token': token,
            'id': op,
            'payload': payload,
          }, allowLoopbackForTest: true);
          expect(result, contains('receipt'));
          return (op, payload);
        }

        final (backedUp, _) = await receive();
        await app.management.reauthenticate('8041', 'recovery');
        final code = lanSecret();
        await backup.confirmRecovery(code, code);
        final archive = await backup.create();
        final (ambiguous, payload) = await receive();
        expect((await app.inventory.detail(id)).quantity, 5);
        await host.close();
        inspected = await backup.inspect(archive.file, code);
        await app.management.reauthenticate('8041', 'restore');
        await backup.restore(inspected, confirmReplaceAndDrafts: true);
        await app.management.unlock('8041');
        await host.start(InternetAddress.loopbackIPv4.address);
        final next = host.endpoint!;
        expect(next.store, old.store);
        expect(next.authority, isNot(old.authority));
        final oldAuthority = LanEndpoint(
          next.address,
          next.port,
          next.pin,
          old.store,
          old.authority,
        );
        await expectLater(
          oldAuthority.call('receipt', {
            'token': token,
            'id': ambiguous,
            'payload': payload,
          }, allowLoopbackForTest: true),
          throwsA(
            isA<AppError>().having(
              (error) => error.message,
              'message',
              'm55GenerationChanged',
            ),
          ),
        );
        expect(await host.reconcile(backedUp), isNotNull);
        expect(await host.reconcile(ambiguous), isNull);
        final restored = await app.inventory.detail(id);
        expect(restored.quantity, 3);
        expect(restored.valueMicros, 7000 * CostAmount.scale);
      } finally {
        await inspected?.dispose();
        await host.close();
        await db.close();
        for (final alias in ['lan-warehouse-v1', 'backup-master-v1', keyName]) {
          await platform.removeSecret(alias);
        }
        await root.delete(recursive: true);
      }
    },
  );
}
