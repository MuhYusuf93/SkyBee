import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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
  m59CatalogDecoders();
  group(
    'M59 SQLCipher',
    () => m59CatalogDatabaseSuite(EncryptedFixtureFactory()),
  );
  test(
    'M59 verified local backup gates an atomic update on SQLCipher',
    () async {
      final factory = EncryptedFixtureFactory();
      final nonce = DateTime.now().microsecondsSinceEpoch;
      final location = await Directory(
        await factory.getDatabasesPath(),
      ).createTemp('m59_update_');
      final platform = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
      final app = AppServices(
        DatabaseCoordinator(
          factory: factory,
          databasePath: '${location.path}/m5_regression_590.db',
        ),
        backupPlatform: platform,
      );
      try {
        await app.management.configure('SYNTHETIC UPDATE M59', '0001', '0001');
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
        final update = await preview(8000, update: true);
        expect(update.count(CatalogDisposition.update), 1);
        final backup = await app.inventory.backupCatalogUpdate(
          update,
          app.backups,
        );
        expect(await app.inventory.postCatalog(update, backup: backup), 1);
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
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
