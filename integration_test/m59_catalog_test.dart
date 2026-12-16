import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/catalog_transfer/application/catalog_mapping.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../test/support/m59_catalog_suite.dart';
import 'support/encrypted_fixture_factory.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated retained fixture required');
  }
  if (!const bool.fromEnvironment('KASIR_M59_FOCUSED_BACKUP')) {
    m59CatalogDecoders();
    group(
      'M59 SQLCipher',
      () => m59CatalogDatabaseSuite(EncryptedFixtureFactory()),
    );
  }
  testWidgets(
    'M59 verified local backup gates an atomic update on SQLCipher',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('M59 synthetic backup'))),
      );
      await tester.runAsync(() async {
        final watch = Stopwatch()..start();
        void stage(String name) =>
            debugPrint('M59 backup step $name ${watch.elapsedMilliseconds} ms');
        const historicalPid = int.fromEnvironment('KASIR_M59_ANR_PID');
        if (historicalPid > 0) {
          final frames = await const MethodChannel(
            'kasir_app/fixture_anr_probe',
          ).invokeListMethod<String>('mainStack', {'pid': historicalPid});
          for (final frame in frames ?? const <String>[]) {
            debugPrint('M59 previous ANR $frame');
          }
          stage('historical frames ${frames?.length ?? 0}');
        }
        final factory = EncryptedFixtureFactory();
        final nonce = DateTime.now().microsecondsSinceEpoch;
        final location = await Directory(
          await factory.getDatabasesPath(),
        ).createTemp('m59_update_');
        final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
        final held = <int>[];
        final app = AppServices(
          DatabaseCoordinator(
            factory: factory,
            databasePath: '${location.path}/m5_regression_590.db',
            onLeaseTiming: (_, lease) => held.add(lease.inMilliseconds),
          ),
          backupPlatform: platform,
        );
        final backups = BackupService(
          app.database,
          app.management,
          platform: platform,
          testStage: (name) async => stage(name),
        );
        try {
          await app.management.configure(
            'SYNTHETIC UPDATE M59',
            '0001',
            '0001',
          );
          stage('configured');
          await app.management.unlock('0001');
          await app.settings.saveFeaturePolicy(
            const StoreFeaturePolicy(
              enforced: true,
              stockMode: StockMode.partial,
              cost: false,
            ),
          );
          await platform.saveSecret(
            BackupMode.safe.keyName,
            BackupService.newRecoveryCode(),
          );
          Future<CatalogImportPlan> preview(int price, {bool update = false}) {
            final sheet = CatalogMapping.decode(
              Uint8List.fromList(
                utf8.encode(
                  'Product name,SKU,Selling Price\nSynthetic,0015,$price',
                ),
              ),
            ).sheets.single;
            final header = sheet.rows.first;
            return app.inventory.previewCatalog(
              data: CatalogData.products,
              sheet: sheet,
              header: header,
              delimited: true,
              mapping: CatalogMapping.suggest(
                CatalogData.products,
                header,
                sheet.rows.skip(1),
              ),
              options: CatalogImportOptions(updateExisting: update),
            );
          }

          expect(await app.inventory.postCatalog(await preview(5000)), 1);
          stage('seeded');
          if (const bool.fromEnvironment('KASIR_M59_BACKUP_LEASE_DIFF')) {
            held.clear();
            final baseline = await backups.create();
            await backups.localFile(baseline.manifest.id);
            stage(
              'baseline backup max lease ${held.reduce((a, b) => a > b ? a : b)}',
            );
          }
          final update = await preview(8000, update: true);
          expect(update.count(CatalogDisposition.update), 1);
          stage('reviewed');
          held.clear();
          final backup = await app.inventory.backupCatalogUpdate(
            update,
            backups,
          );
          stage(
            'catalog backup max lease ${held.reduce((a, b) => a > b ? a : b)}',
          );
          stage('verified');
          expect(await app.inventory.postCatalog(update, backup: backup), 1);
          stage('updated');
          expect((await app.inventory.lookupCode('0015'))!.priceMinor, 8000);
          final posted = await preview(8000, update: true);
          expect(posted.alreadyPosted, 1);
          expect(posted.count(CatalogDisposition.skip), 1);
        } finally {
          await app.database.close();
          await factory.deleteDatabase(app.database.databasePath);
          await platform.removeSecret(BackupMode.safe.keyName);
          await location.delete(recursive: true);
        }
      });
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
