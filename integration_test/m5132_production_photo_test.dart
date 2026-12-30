import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_files.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

const _pin = '8341';
final _code = List.filled(32, 'c7').join();

Future<void> _expectRejected(Future<BackupInspection> Function() action) async {
  try {
    final unexpected = await action();
    await unexpected.dispose();
  } on Exception {
    return;
  } on StateError {
    return;
  }
  throw StateError('Archive unexpectedly accepted');
}

void _verify(bool value, String reason) {
  if (!value) throw StateError(reason);
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android fixture required');
  }
  runApp(const MaterialApp(home: Scaffold(body: Text('Product photo test'))));
  await binding.endOfFrame;
  final watch = Stopwatch()..start();
  final root = await Directory(
    await getDatabasesPath(),
  ).createTemp('m5132_prod_');
  final nonce = DateTime.now().microsecondsSinceEpoch * 10;
  final checks = <String>[];
  final times = <String, int>{};
  var stage = 'migration';
  final apps = <AppServices>[];
  final keys = <(KasirPlatform, String)>[];

  AppServices open(String name, int serial, {int? schema}) {
    final platform = KasirPlatform(
      fixtureNamespace: 'test-m51-${nonce + serial}',
    );
    final path = '${root.path}/$name.db';
    final keyName = 'photo-test-$name';
    if (serial > 0) keys.add((platform, keyName));
    final app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        schemaVersion: schema ?? 93,
        encryption: EncryptedDatabase(
          path,
          keyName: keyName,
          platform: platform,
        ),
      ),
      backupPlatform: platform,
    );
    apps.add(app);
    return app;
  }

  Future<ProductPhotoRef?> photo(AppServices app, EntityId product) =>
      app.database.read((db) async {
        final rows = await db.query(
          productPhotoTable,
          where: 'product_id=?',
          whereArgs: [product.value],
        );
        return rows.isEmpty ? null : ProductPhotoRef.fromRow(rows.single);
      });

  try {
    final original = open('source', 1, schema: 92);
    await original.management.configure('Synthetic photo store', _pin, _pin);
    await original.management.unlock(_pin);
    final legacy = await original.inventory.create(
      ProductInput(name: 'Legacy product', sellingPrice: Rupiah(3000)),
      initialQuantity: 25,
      unitCost: CostAmount.fromRupiah(Rupiah(1000)),
    );
    final baseline = await original.database.read(
      (db) async => (
        await DatabaseValidation.fingerprint(db, batchMetadata: true),
        (await db.query('store_settings')).single,
      ),
    );
    await original.database.close();
    apps.remove(original);
    final source = open('source', 1);
    await source.database.read((db) async {
      _verify(await db.getVersion() == 93, 'Expected migration');
      await EncryptedDatabase.envelopeIntegrity(db);
      await DatabaseValidation.integrity(db);
      final updated = await DatabaseValidation.fingerprint(
        db,
        batchMetadata: true,
      );
      final beforeTables = Map.of(baseline.$1['tables'] as Map)
        ..remove('store_settings');
      final afterTables = Map.of(updated['tables'] as Map)
        ..remove('store_settings')
        ..remove(productPhotoTable);
      final afterSettings = Map.of((await db.query('store_settings')).single)
        ..remove('product_photos_enabled');
      _verify(
        jsonEncode(beforeTables) == jsonEncode(afterTables),
        'Legacy table facts changed',
      );
      _verify(
        jsonEncode(baseline.$2) == jsonEncode(afterSettings),
        'Legacy preferences changed',
      );
    });
    await source.management.unlock(_pin);
    _verify(
      (await source.settings.preferences())['product_photos_enabled'] == 0,
      'Expected default off',
    );
    checks.add('migrationV92toV93AndDefaultOff');

    stage = 'asset';
    final photos = source.productPhotos!;
    await photos.setEnabled(true);
    final raster = img.Image(width: 880, height: 620)
      ..clear(img.ColorRgb8(47, 133, 180));
    final prepared = await prepareProductPhoto(img.encodePng(raster));
    final product = await photos.withEdit(
      (replacement: prepared, remove: false),
      (commit) => source.inventory.create(
        ProductInput(name: 'Synthetic tea', sellingPrice: Rupiah(5000)),
        initialQuantity: 12,
        unitCost: CostAmount.fromRupiah(Rupiah(1500)),
        commitPhoto: commit,
      ),
    );
    final ref = (await photo(source, product))!;
    _verify(
      ref.width == 640 && ref.height == prepared.height,
      'Unexpected master size',
    );
    _verify(
      (await photos.files.read(ref)).length == ref.bytes,
      'Master unreadable',
    );
    await photos.setEnabled(false);
    _verify(
      (await photo(source, product))?.hash == ref.hash,
      'Disabled dropped photo',
    );
    await photos.setEnabled(true);

    stage = 'backup';
    await source.backupPlatform.saveSecret(BackupMode.safe.keyName, _code);
    final assetsOff = await source.backups.create();
    _verify(
      !assetsOff.manifest.includesProductPhotos,
      'Default backup included photos',
    );
    final tSafe = Stopwatch()..start();
    final safe = await source.backups.create(includePhotos: true);
    times['safeBackupMs'] = tSafe.elapsedMilliseconds;
    await source.backups.selectMode(BackupMode.simple, acknowledged: true);
    final tSimple = Stopwatch()..start();
    final simple = await source.backups.create(includePhotos: true);
    times['simpleBackupMs'] = tSimple.elapsedMilliseconds;
    checks.add('safeAndSimpleSnapshots');
    stage = 'diskBudget';
    var freeChecks = 0;
    final constrained = BackupService(
      source.database,
      source.management,
      platform: source.backupPlatform,
      availableBytes: (_) async => ++freeChecks == 1 ? 1 << 32 : 1,
    );
    try {
      await constrained.create(includePhotos: true);
      throw StateError('Backup exceeded simulated disk budget');
    } on AppError catch (error) {
      _verify(
        error.message == 'productPhotoBackupSpace',
        'Wrong disk budget response',
      );
    }
    _verify(
      (await photo(source, product))!.hash == ref.hash,
      'Disk failure changed the asset',
    );
    checks.add('photoBackupDiskBudgetPreservesMaster');
    stage = 'restore';
    for (final (index, archive, code, included) in [
      (2, safe, _code, true),
      (3, simple, '', true),
      (4, assetsOff, _code, false),
    ]) {
      var destination = open('destination-$index', index);
      if (index == 2) {
        await _expectRejected(
          () => destination.backups.inspectBeforeSetup(
            safe.file,
            List.filled(32, 'a5').join(),
          ),
        );
        final corrupted = await safe.file.copy(
          '${root.path}/corrupt.kasirbackup',
        );
        final handle = await corrupted.open(mode: FileMode.append);
        await handle.truncate(await corrupted.length() - 17);
        await handle.close();
        await _expectRejected(
          () => destination.backups.inspectBeforeSetup(corrupted, _code),
        );
        checks.add('wrongCodeAndTruncatedArchiveRejected');
      }
      final start = Stopwatch()..start();
      final backup = await destination.backups.inspectBeforeSetup(
        archive.file,
        code,
      );
      try {
        await destination.backups.restoreBeforeSetup(backup, confirmed: true);
      } finally {
        await backup.dispose();
      }
      times['restore${index}Ms'] = start.elapsedMilliseconds;
      // Match the application's service rebinding after DB promotion.
      final previous = destination;
      previous.photoLoader?.dispose();
      previous.productPhotos?.dispose();
      destination = AppServices(
        previous.database,
        backupPlatform: previous.backupPlatform,
      );
      apps.remove(previous);
      apps.add(destination);
      final actual = await photo(destination, product);
      _verify(included == (actual != null), 'Incorrect photo inclusion');
      if (actual != null) {
        _verify(
          actual.hash == ref.hash && actual.asset == ref.asset,
          'Generation changed',
        );
        _verify(
          (await destination.productPhotos!.files.read(actual)).length ==
              ref.bytes,
          'Destination could not authenticate the master',
        );
      }
      await destination.management.unlock(_pin);
      var cart = await destination.cart.open();
      cart = await destination.cart.add(cart.id, product);
      await destination.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
    }
    checks.add('portableRestoreWithIndependentKeysAndCheckout');

    stage = 'missing';
    final photoFile = File('${photos.files.root.path}/${ref.name}.photo');
    await photoFile.delete();
    final load = await source.photoLoader!.load(
      product.value,
      false,
      () => true,
    );
    _verify(
      !load.retry && load.image == null,
      'Missing file should use placeholder',
    );
    var cart = await source.cart.open();
    cart = await source.cart.add(cart.id, legacy);
    cart = await source.cart.add(cart.id, product);
    await source.checkout.submit(cart.id, cart.revision, const CheckoutInput());
    checks.add('missingPhotoPlaceholderAndCheckout');
    stage = 'complete';
  } catch (error, stack) {
    // The APK uses only synthetic data and namespaced fixture keys.
    debugPrint(
      'M5132_PHOTO_FAILURE $stage ${error.runtimeType} $error\n$stack',
    );
  } finally {
    for (final app in apps) {
      app.photoLoader?.dispose();
      app.productPhotos?.dispose();
      await app.database.close();
    }
    if (await root.exists()) await root.delete(recursive: true);
    for (final (platform, name) in keys.toSet()) {
      for (final alias in [
        name,
        'product-photos-v1',
        'backup-origin-v1',
        BackupMode.safe.keyName,
        'backup-mode-v1',
      ]) {
        try {
          await platform.removeSecret(alias);
        } on Exception {
          // A mode that never used this alias has nothing to remove.
        }
      }
    }
    debugPrint(
      'M5132_PHOTO_RESULT ${jsonEncode({'result': stage == 'complete' ? 'PASS' : 'FAIL', 'stage': stage, 'checks': checks, 'timings': times, 'elapsedMs': watch.elapsedMilliseconds})}',
    );
    debugPrint(
      stage == 'complete' ? 'All tests passed!' : 'Some tests failed.',
    );
  }
}
