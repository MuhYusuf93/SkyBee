import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/features/settings/application/settings_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/durable_promotion.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/application/drive_authorization.dart';
import 'package:kasir_app/features/backup/application/drive_rest.dart';
import 'package:kasir_app/features/backup/application/setup_drive_restore.dart';
import 'package:kasir_app/features/onboarding/data/onboarding_store.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../test/support/m582_store_profile_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('M5.8.2 requires an isolated SQLCipher fixture');
  }
  final run = DateTime.now().microsecondsSinceEpoch;
  var counter = 0;
  m582StoreProfileSuite(
    EncryptedFixtureFactory(),
    () async => path.join(
      await getDatabasesPath(),
      'm5_regression_${run}_${counter++}.db',
    ),
  );
  for (final sourceVersion in [57, Schema.version]) {
    test(
      sourceVersion == Schema.version
          ? 'M582 fresh setup Drive fixture validates an encrypted portable archive'
          : 'M582 restores a V57 encrypted archive into the current schema',
      () async {
        final root = await Directory(
          path.join(await getDatabasesPath(), 'm582_setup_restore_$run'),
        ).create();
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$run');
        Future<DatabaseCoordinator> open(
          String name, {
          int schema = Schema.version,
        }) async {
          final directory = await Directory(
            path.join(root.path, name),
          ).create();
          final dbPath = path.join(directory.path, 'fixture.db');
          return DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: dbPath,
            schemaVersion: schema,
            gate: const AndroidDatabaseGate(),
            encryption: EncryptedDatabase(
              dbPath,
              keyName: name,
              platform: platform,
            ),
          );
        }

        final source = await open('source', schema: sourceVersion);
        final target = await open('target');
        BackupInspection? inspection;
        SetupDriveRestore? drive;
        try {
          final from = AppServices(source, backupPlatform: platform);
          await from.management.configure(
            'Public restore fixture',
            '0001',
            '0001',
          );
          await from.management.unlock('0001');
          final code = BackupService.newRecoveryCode();
          await platform.saveSecret('backup-master-v1', code);
          final productId = await from.inventory.create(
            ProductInput(
              name: 'Portable synthetic SKU',
              sku: 'RESTORE-57',
              barcode: '000075001',
              sellingPrice: Rupiah(12000),
            ),
            initialQuantity: 3,
            unitCost: CostAmount.fromRupiah(Rupiah(5000)),
          );
          final archive = await from.backups.create();
          expect(archive.manifest.schema, sourceVersion);
          final bytes = await archive.file.readAsBytes();
          final item = {
            'id': 'fixture_archive',
            'name': 'Public portable backup',
            'size': bytes.length.toString(),
            'md5Checksum': md5.convert(bytes).toString(),
            'appProperties': {
              'namespace': DriveRest.namespace,
              'complete': '1',
              'storeId': archive.manifest.storeId,
              'originId': archive.manifest.originId,
              'sha256': sha256.convert(bytes).toString(),
            },
          };
          final into = AppServices(target, backupPlatform: platform);
          expect(await target.read(OnboardingStore.needsSetup), isTrue);
          final baseline = await DurablePromotion.digest(
            File(target.databasePath),
          );
          final methods = <String>[];
          final opened = await SetupDriveRestore.open(
            target,
            isMounted: () => true,
            consent: (isCurrent) async {
              expect(isCurrent(), isTrue);
              return (id: 'syntheticAccount', email: 'fixture@example.invalid');
            },
            transport: (policyStore) => DriveRest(
              policyStore,
              const _FixtureToken(),
              client: MockClient((request) async {
                methods.add(request.method);
                final url = request.url;
                if (url.queryParameters['alt'] == 'media') {
                  return http.Response.bytes(bytes, 200);
                }
                final payload = switch (url.path) {
                  '/drive/v3/about' => {
                    'user': {
                      'emailAddress': 'fixture@example.invalid',
                      'permissionId': 'syntheticPermission',
                    },
                  },
                  '/drive/v3/files' => {
                    'files': [item],
                  },
                  '/drive/v3/files/fixture_archive' => item,
                  _ => throw StateError('unexpected fixture Drive request'),
                };
                return http.Response(jsonEncode(payload), 200);
              }),
            ),
          );
          drive = opened;
          final versions = await opened.versions();
          expect(versions.files.single['id'], 'fixture_archive');
          final candidate = File(
            path.join(
              path.dirname(target.databasePath),
              'drive-fixture.kasirbackup',
            ),
          );
          await expectLater(
            opened.download(
              'unlisted',
              candidate,
              freeBytes: (_) async => 100 << 20,
            ),
            throwsA(isA<DriveFailure>()),
          );
          await opened.download(
            'fixture_archive',
            candidate,
            freeBytes: (_) async => 100 << 20,
          );
          expect(methods, everyElement('GET'));
          expect((await into.drive.policies.read()).connected, isFalse);
          await expectLater(
            into.backups.inspectBeforeSetup(candidate, '00' * 32),
            throwsA(anything),
          );
          expect(
            await DurablePromotion.digest(File(target.databasePath)),
            baseline,
          );
          inspection = await into.backups.inspectBeforeSetup(candidate, code);
          await expectLater(
            into.backups.restoreBeforeSetup(inspection, confirmed: false),
            throwsStateError,
          );
          expect(
            await DurablePromotion.digest(File(target.databasePath)),
            baseline,
          );
          await into.backups.restoreBeforeSetup(inspection, confirmed: true);
          expect(await target.read(OnboardingStore.needsSetup), isFalse);
          expect(into.management.isUnlocked, isFalse);
          expect(target.encryption!.key, isNot(source.encryption!.key));
          await expectLater(opened.versions(), throwsA(anything));
          await into.management.unlock('0001');
          expect(into.management.isUnlocked, isTrue);
          expect(await into.settings.storeName(), 'Public restore fixture');
          expect(await target.read((db) => db.getVersion()), Schema.version);
          await target.read(DatabaseValidation.integrity);
          final product = await into.inventory.detail(productId);
          expect(product.quantity, 3);
          expect(
            product.valueMicros,
            CostAmount.fromRupiah(Rupiah(15000)).micros,
          );
          // Restore invalidates services issued for the previous generation.
          // Recreate the application scope before reading through the cashier.
          final reopened = AppServices(target, backupPlatform: platform);
          expect((await reopened.search.scan('000075001')).id, productId);
          if (sourceVersion < 59) {
            expect(
              (await into.settings.storeProfile()).status,
              StoreProfileStatus.migrated,
            );
          }
        } finally {
          drive?.close();
          await inspection?.dispose();
          await target.close();
          await source.close();
          await root.delete(recursive: true);
        }
      },
    );
  }
}

final class _FixtureToken implements DriveTokenSource {
  const _FixtureToken();

  @override
  Future<String> token(DrivePolicy expected) async => 'fixture-token';

  @override
  Future<void> invalidate(String token) async {}
}
