import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

/// Exercise the real legacy schema, SQLCipher upgrade and portable restore
/// inside distinct synthetic installation namespaces. No clock backfill.
Future<void> verifyManagedUpgrade(Directory root) async {
  final nonce = DateTime.now().microsecondsSinceEpoch;
  final opened = <AppServices>[];
  AppServices open(int index, int version) {
    final platform = KasirPlatform(
      fixtureNamespace: 'test-m51-${nonce + index}',
    );
    final path = '${root.path}/upgrade-$index.db';
    final app = AppServices(
      DatabaseCoordinator(
        databasePath: path,
        factory: databaseFactory,
        schemaVersion: version,
        encryption: EncryptedDatabase(
          path,
          keyName: 'm584-upgrade',
          platform: platform,
        ),
      ),
      backupPlatform: platform,
    );
    opened.add(app);
    return app;
  }

  Future<void> close(AppServices a) async {
    a.photoLoader?.dispose();
    a.productPhotos?.dispose();
    await a.database.close();
  }

  try {
    final legacy = open(1, 94);
    await legacy.management.configure('Synthetic warehouse', '8417', '8417');
    await legacy.management.unlock('8417');
    final old = await legacy.inventory.create(
      ProductInput(name: 'Sabun lama', sellingPrice: Rupiah(3500)),
      initialQuantity: 5,
      unitCost: CostAmount.fromRupiah(Rupiah(1000)),
    );
    final before = await legacy.database.read(
      (sql) async => (await sql.query('products')).single,
    );
    await close(legacy);
    opened.remove(legacy);
    final source = open(1, Schema.version);
    await source.management.unlock('8417');
    const field = 'last_warehouse_managed_at';
    final migrated = await source.inventory.detail(old);
    expect(migrated.row, containsPair(field, null));
    final after = await source.database.read(
      (sql) async => (await sql.query('products')).single,
    );
    expect(Map.of(after)..remove(field), before);
    final fresh = await source.inventory.create(
      ProductInput(name: 'Susu baru', sellingPrice: Rupiah(4500)),
    );
    final stamp = (await source.inventory.detail(fresh)).row[field];
    expect(stamp, isA<int>());
    final code = List.filled(32, 'ab').join();
    await source.backupPlatform.saveSecret(BackupMode.safe.keyName, code);
    final backup = await source.backups.create();
    expect(backup.manifest.schema, Schema.version);
    final destination = open(2, Schema.version);
    final selection = await destination.backups.inspectBeforeSetup(
      backup.file,
      code,
    );
    try {
      await destination.backups.restoreBeforeSetup(selection, confirmed: true);
    } finally {
      await selection.dispose();
    }
    await destination.management.unlock('8417');
    expect(
      (await destination.inventory.detail(old)).row,
      containsPair(field, null),
    );
    expect((await destination.inventory.detail(fresh)).row[field], stamp);
    for (final app in opened) {
      await app.database.read((sql) async {
        await DatabaseValidation.integrity(sql);
        expect(await sql.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        expect(
          (await sql.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
      });
    }
  } finally {
    for (final app in opened) {
      await close(app);
      for (final alias in [
        'm584-upgrade',
        'product-photos-v1',
        'backup-origin-v1',
        BackupMode.safe.keyName,
        'backup-mode-v1',
        'backup-mode-portable-v2',
      ]) {
        await app.backupPlatform.removeSecret(alias);
      }
    }
  }
}
