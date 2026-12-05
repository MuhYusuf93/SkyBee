import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/lan/application/lan_host.dart';
import 'package:kasir_app/features/lan/application/lan_warehouse.dart';
import 'package:kasir_platform/kasir_platform.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated native runner required');
  }
  testWidgets(
    'native host lifetime owns and releases its foreground service and CPU lease',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Text('Synthetic LAN host lifecycle test')),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(() async {
        var focused = false;
        for (var attempt = 0; attempt < 30; attempt++) {
          focused =
              await const MethodChannel(
                'kasir_app/window_probe',
              ).invokeMethod<bool>('hasFocus') ??
              false;
          if (focused) break;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        expect(
          focused,
          isTrue,
          reason: 'Visible fixture Activity required for owner activation',
        );
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final database = await DatabaseCoordinator.android(
          databaseName: 'm5_acceptance_$nonce.db',
        );
        final app = AppServices(database, backupPlatform: platform);
        final host = LanHost(app.inventory, app.management, platform);
        Future<Map<Object?, Object?>> status() =>
            platform.call('lanHostStatus');
        try {
          await app.management.configure(
            'Synthetic host lifetime',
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
          final addresses = await LanHost.addresses();
          expect(
            addresses,
            isNotEmpty,
            reason: 'A private local interface is required',
          );
          await host.start(addresses.first);
          expect((await status())['active'], isTrue);
          expect((await status())['wakeLockHeld'], isTrue);
          final warehouse = LanWarehouse(platform);
          await warehouse.load();
          await warehouse.pair(await host.invite());
          app.management.lock();
          expect((await warehouse.catalog(''))['products'], isEmpty);

          // A stale or unrelated engine cannot stop the active host's lease.
          await platform.channelCall('lanHostStop', {
            'owner': const IdGenerator().next().value,
          });
          expect((await status())['active'], isTrue);
          final metadata = await const MethodChannel(
            'kasir_app/notification_probe',
          ).invokeMapMethod<String, Object?>('metadata', {'id': 1777550055});
          if (metadata?['exists'] == true) {
            expect(metadata?['privateVisibility'], isTrue);
          }
          await host.close();
          expect((await status())['active'], isFalse);
          expect((await status())['wakeLockHeld'], isFalse);
          await expectLater(warehouse.catalog(''), throwsA(anything));
        } finally {
          await host.close();
          expect((await status())['active'], isFalse);
          expect((await status())['wakeLockHeld'], isFalse);
          await platform.removeSecret('lan-warehouse-v1');
          await platform.removeSecret('lan-tls-v1');
          await database.close();
          // Delete only this test's closed synthetic database.
          await File(database.databasePath).delete();
        }
      });
    },
  );
}
