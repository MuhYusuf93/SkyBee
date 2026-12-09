import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:kasir_app/features/settings/application/appearance_store.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path_util;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/demo/skybee_additive_upgrade.dart';
import 'package:kasir_app/demo/skybee_upgrade_audit.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.defaultTestTimeout = const Timeout(Duration(minutes: 3));
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Requires the isolated and paused Android runner');
  }
  for (final oldVersion in [54, 55, 56, 57]) {
    test(
      'SQLCipher populated $oldVersion upgrades to ${Schema.version} with every old row preserved',
      () async {
        final serial = DateTime.now().microsecondsSinceEpoch;
        final root = Directory(
          path_util.join(await getDatabasesPath(), 'm55_display_$serial'),
        );
        expect(await root.exists(), isFalse);
        await root.create();
        final path = path_util.join(root.path, 'fixture.db');
        final report = File(path_util.join(root.path, 'upgrade.json'));
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$serial');
        const keyName = 'additive-upgrade-db';
        DatabaseCoordinator open(int version) => DatabaseCoordinator(
          factory: databaseFactory,
          databasePath: path,
          schemaVersion: version,
          gate: const AndroidDatabaseGate(),
          encryption: EncryptedDatabase(
            path,
            platform: platform,
            keyName: keyName,
          ),
        );
        var db = open(oldVersion);
        try {
          final app = AppServices(db, backupPlatform: platform);
          await app.management.configure('Synthetic upgrade', '8041', '8041');
          await app.management.unlock('8041');
          final product = await app.inventory.create(
            ProductInput(
              name: 'Synthetic rice',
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
          final before = await db.read(SkybeeUpgradeAudit.capture);
          await db.close();
          db = open(Schema.version);
          await SkybeeAdditiveUpgrade.run(db, report);
          expect(
            (await db.read(
              (sql) => SkybeeUpgradeAudit.verify(sql, before),
            ))['allExistingFactsMatch'],
            isTrue,
          );
          final proof = jsonDecode(await report.readAsString()) as Map;
          expect(proof['fromVersion'], oldVersion);
          expect(proof['toVersion'], Schema.version);
          expect(proof['foreignKeysValid'], isTrue);
          expect(proof['quickCheck'], 'ok');
        } finally {
          await db.close();
          await databaseFactory.deleteDatabase(path);
          if (await report.exists()) await report.delete();
          await root.delete();
          await platform.removeSecret(keyName);
        }
      },
    );
  }
  test(
    'native device preferences persist per namespace without changing defaults',
    () async {
      final serial = DateTime.now().microsecondsSinceEpoch;
      final first = KasirPlatform(fixtureNamespace: 'test-m51-$serial');
      final second = KasirPlatform(fixtureNamespace: 'test-m51-${serial + 1}');
      final original = await const PlatformAppearanceStore().read();
      final store = PlatformAppearanceStore(first);
      final controller = AppearanceController(store);
      AppearanceController? reopened;
      try {
        expect(await store.read(), isNull);
        await controller.load();
        await controller.save(
          controller.preferences.copyWith(
            theme: AppearanceTheme.scheduled,
            font: AppearanceFont.large,
            lightStart: 22 * 60,
            darkStart: 6 * 60,
            zone: 'Asia/Jakarta',
          ),
        );
        controller.setActive(false);
        reopened = AppearanceController(PlatformAppearanceStore(first));
        await reopened.load();
        expect(reopened.preferences.toJson(), controller.preferences.toJson());
        expect(reopened.preferences.font, AppearanceFont.large);
        expect(await PlatformAppearanceStore(second).read(), isNull);
        expect(
          (await const PlatformAppearanceStore().read())?.toJson(),
          original?.toJson(),
        );
      } finally {
        controller.dispose();
        reopened?.dispose();
        for (final platform in [first, second]) {
          expect(
            await platform.call<bool>('appearanceClearFixture', {
              'namespace': platform.fixtureNamespace,
            }),
            isTrue,
          );
        }
      }
    },
  );
  test(
    'integration rejects documentation exemption, malformed prefs and default clear',
    () async {
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
      );
      final store = PlatformAppearanceStore(platform);
      try {
        const baseline = AppearancePreferences(theme: AppearanceTheme.dark);
        await store.write(baseline);
        await expectLater(
          store.write(baseline.copyWith(documentationScreenshots: true)),
          throwsA(isA<PlatformException>()),
        );
        await expectLater(
          platform.call<bool>('appearanceWrite', {
            'namespace': platform.fixtureNamespace,
            'value': jsonEncode({...baseline.toJson(), 'lightStart': -1}),
          }),
          throwsA(isA<PlatformException>()),
        );
        expect((await store.read())!.toJson(), baseline.toJson());
        await expectLater(
          platform.call<bool>('appearanceClearFixture', {}),
          throwsA(isA<PlatformException>()),
        );
        await expectLater(
          platform.callNullable<String>('appearanceRead', {
            'namespace': '../escape',
          }),
          throwsA(isA<PlatformException>()),
        );
      } finally {
        expect(
          await platform.call<bool>('appearanceClearFixture', {
            'namespace': platform.fixtureNamespace,
          }),
          isTrue,
        );
      }
    },
  );
}
