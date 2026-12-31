import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/data/database/product_photo_schema.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/product_photos/application/photo_encoding.dart';
import 'package:kasir_app/features/product_photos/application/product_photo_files.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

const _pin = '8341';
const _concurrentCheckout = bool.fromEnvironment('KASIR_M5132_BACKUP_CHECKOUT');
const _large = bool.fromEnvironment('KASIR_M5132_LARGE_BACKUP');
const _assetIntegrity = bool.fromEnvironment('KASIR_M5132_ASSET_INTEGRITY');
const _recovery = String.fromEnvironment('KASIR_M5132_PHOTO_RECOVERY');
const _handoff = String.fromEnvironment('KASIR_M5132_PHOTO_HANDOFF');
const _restoreFault = bool.fromEnvironment('KASIR_M5132_RESTORE_FAULT');
const _lineage = bool.fromEnvironment('KASIR_M5132_LINEAGE');
const _warehousePin = '3072';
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

Future<void> _expectAccessDenied(
  Future<void> Function() action,
  String expected,
) async {
  try {
    await action();
  } on AppError catch (error) {
    if (error.message == expected) return;
    rethrow;
  }
  throw StateError('Expected access denial: $expected');
}

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android fixture required');
  }
  runApp(const MaterialApp(home: Scaffold(body: Text('Product photo test'))));
  await binding.endOfFrame;
  if (_recovery.isNotEmpty) {
    await _checkRecovery();
    return;
  }
  Directory? handoff;
  if (_handoff.isNotEmpty) {
    if (!RegExp(r'^\d{10,20}$').hasMatch(_handoff)) {
      throw StateError('A unique numeric handoff namespace is required');
    }
    handoff = Directory('${await getDatabasesPath()}/m5132_handoff_$_handoff');
    final input = Directory('${handoff.path}/import');
    if (await input.exists()) {
      if (_restoreFault) {
        await _checkRestoreFault(input);
      } else {
        await _restoreOnOtherDevice(input);
      }
      return;
    }
    if (_restoreFault) throw StateError('Portable fixture input is missing');
  }
  final watch = Stopwatch()..start();
  final root = await Directory(
    await getDatabasesPath(),
  ).createTemp('m5132_prod_');
  final nonce = DateTime.now().microsecondsSinceEpoch * 10;
  final checks = <String>[];
  final times = <String, int>{};
  var minFree = await const KasirPlatform().freeBytes(root.path);
  final initialFree = minFree;
  Future<void> recordFree(String label) async {
    final free = await const KasirPlatform().freeBytes(root.path);
    if (free < minFree) minFree = free;
    times[label] = free;
  }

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
        schemaVersion: schema ?? Schema.version,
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
    final initialVersion = _lineage ? Schema.pinFreeManagementVersion : 92;
    final original = open('source', 1, schema: initialVersion);
    await original.management.configure('Synthetic photo store', _pin, _pin);
    await original.management.unlock(_pin);
    if (_lineage) {
      await original.management.reauthenticate(_pin, 'security');
      await original.management.setTaskPattern(
        3,
        warehousePin: _warehousePin,
        confirmation: _warehousePin,
      );
      for (final role in ManagementRole.values) {
        await original.management.reauthenticate(
          _pin,
          PinFreeRoleAccess.freshPurpose,
        );
        await original.management.setPinFreeRoleEntry(role, true);
      }
    }
    final legacy = await original.inventory.create(
      ProductInput(name: 'Legacy product', sellingPrice: Rupiah(3000)),
      initialQuantity: 25,
      unitCost: CostAmount.fromRupiah(Rupiah(1000)),
    );
    PortableBackup? officialArchive;
    if (_lineage) {
      await original.backupPlatform.saveSecret(BackupMode.safe.keyName, _code);
      officialArchive = await original.backups.create();
      _verify(
        officialArchive.manifest.schema == Schema.pinFreeManagementVersion &&
            !officialArchive.manifest.values.containsKey('productPhotos'),
        'Expected official V93 archive',
      );
    }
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
      _verify(
        await db.getVersion() == productPhotoVersion,
        'Expected migration',
      );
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
      if (initialVersion < Schema.pinFreeManagementVersion) {
        afterTables.remove('management_pin_free_entry');
      }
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
    checks.add(
      'migrationV${initialVersion}toV${productPhotoVersion}AndDefaultOff',
    );

    if (officialArchive != null) {
      for (final role in ManagementRole.values) {
        _verify(
          await source.management.allowsPinFreeRoleEntry(role),
          'Local policy changed on upgrade',
        );
        await source.management.enterPinFreeRole(role);
        await source.management.authorizeCurrent(
          capability: ManagementCapability.inventory,
        );
        _verify(
          source.management.role == role &&
              !source.management.hasFresh(PinFreeRoleAccess.freshPurpose),
          'Incorrect routine grant',
        );
        if (role == ManagementRole.warehouse) {
          await _expectAccessDenied(
            () => source.management.authorizeCurrent(),
            'm53OwnerRequired',
          );
        } else {
          await _expectAccessDenied(
            () => source.management.setPinFreeRoleEntry(role, false),
            'm51FreshAuthenticationRequired',
          );
        }
      }
      checks.add('routineRolesPreservedAndSensitiveOperationsDenied');
      await source.management.unlock(_pin);
      final destination = open('official-restore', 5);
      final selection = await destination.backups.inspectBeforeSetup(
        officialArchive.file,
        _code,
      );
      try {
        await destination.backups.restoreBeforeSetup(
          selection,
          confirmed: true,
        );
      } finally {
        await selection.dispose();
      }
      for (final role in ManagementRole.values) {
        _verify(
          !await destination.management.allowsPinFreeRoleEntry(role),
          'Restore imported a PIN-free grant',
        );
        await destination.management.unlock(
          role == ManagementRole.owner ? _pin : _warehousePin,
          role: role,
        );
        _verify(destination.management.role == role, 'Restored PIN rejected');
      }
      await destination.management.unlock(_pin);
      _verify(
        (await destination.inventory.detail(legacy)).quantity == 25 &&
            (await destination.settings
                    .preferences())['product_photos_enabled'] ==
                0 &&
            await photo(destination, legacy) == null,
        'Official archive changed legacy facts',
      );
      checks.add(
        'officialV93ArchiveRestoresBothPinsWithoutLocalPolicyOrPhotos',
      );
    }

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
    try {
      await photos.withEdit(
        (replacement: prepared, remove: false),
        (commit) => source.inventory.edit(
          product,
          ProductInput(name: 'Rejected edit', sellingPrice: Rupiah(5000)),
          -1,
          commitPhoto: commit,
        ),
      );
      throw StateError('Stale product edit unexpectedly succeeded');
    } on AppError catch (error) {
      _verify(
        error.message == 'productChangedReloadBeforeSaving',
        'Unexpected edit failure',
      );
    }
    _verify(
      (await photo(source, product))!.asset == ref.asset,
      'Rejected edit replaced the master',
    );
    checks.add('staleEditKeepsPriorPhoto');

    final refs = [ref];
    if (_large) {
      stage = 'largeAssetSeed';
      final random = Random(5132);
      final raster = img.Image(width: 640, height: 640);
      for (final pixel in raster) {
        pixel.setRgb(
          random.nextInt(256),
          random.nextInt(256),
          random.nextInt(256),
        );
      }
      final large = await prepareProductPhoto(img.encodePng(raster));
      final count = (100 * 1024 * 1024) ~/ large.jpeg.length + 1;
      final template = await source.database.read(
        (db) async => (await db.query(
          'products',
          where: 'id=?',
          whereArgs: [product.value],
        )).single,
      );
      await source.backups.workGate.run(() async {
        for (var i = 0; i < count; i++) {
          final id = '51321000-0000-4000-8000-${i.toString().padLeft(12, '0')}';
          final ref = ProductPhotoRef.create(id, large);
          await photos.files.publish(ref, large.jpeg, deferDirectorySync: true);
          refs.add(ref);
        }
        await photos.files.syncPublished();
        await source.database.transaction((db) async {
          final batch = db.batch();
          for (final (index, ref) in refs.indexed.skip(1)) {
            final name = 'Synthetic backup item $index';
            batch.insert('products', {
              ...template,
              'id': ref.product,
              'barcode': null,
              'sku': 'PHOTO-ARCHIVE-$index',
              'name': name,
              'normalized_name': normalizeName(name),
              'compact_name': normalizeName(name).replaceAll(' ', ''),
              'stock_quantity': 0,
              'inventory_value_micros': 0,
            });
            batch.insert(productPhotoTable, ref.toRow());
          }
          await batch.apply(noResult: true);
        });
      });
      await source.management.unlock(_pin);
      times['seededMasters'] = refs.length;
    }

    stage = 'backup';
    if (_large) await source.management.unlock(_pin);
    await source.backupPlatform.saveSecret(BackupMode.safe.keyName, _code);
    final assetsOff = await source.backups.create();
    _verify(
      !assetsOff.manifest.includesProductPhotos,
      'Default backup included photos',
    );
    final measured = BackupService(
      source.database,
      source.management,
      platform: source.backupPlatform,
      testStage: (stage) async {
        if (_concurrentCheckout &&
            stage == 'archivePackingStart' &&
            !times.containsKey('concurrentCheckoutMs')) {
          // No source SQL lease should be held while assembling the archive.
          Future<void> sell() async {
            var cart = await source.cart.open();
            cart = await source.cart.add(cart.id, legacy);
            await source.checkout.submit(
              cart.id,
              cart.revision,
              const CheckoutInput(),
            );
            await source.cart.next(cart.id);
          }

          final start = Stopwatch()..start();
          await sell().timeout(const Duration(seconds: 15));
          times['concurrentCheckoutMs'] = start.elapsedMilliseconds;
        }
        if (stage == 'archiveSelfCheckStart' ||
            stage == 'archiveSelfCheckComplete') {
          await recordFree(stage);
        }
      },
    );
    if (_large) await source.management.unlock(_pin);
    final tSafe = Stopwatch()..start();
    final safe = await measured.create(includePhotos: true);
    times['safeBackupMs'] = tSafe.elapsedMilliseconds;
    if (_concurrentCheckout) {
      _verify(
        times.containsKey('concurrentCheckoutMs'),
        'Archive stage hook missing',
      );
      _verify(
        (await source.inventory.detail(legacy)).quantity == 24,
        'Concurrent sale should affect the live store',
      );
    }
    if (_large) await source.management.unlock(_pin);
    await source.backups.selectMode(BackupMode.simple, acknowledged: true);
    final tSimple = Stopwatch()..start();
    final simple = await source.backups.create(includePhotos: true);
    times['simpleBackupMs'] = tSimple.elapsedMilliseconds;
    await recordFree('afterBackupFreeBytes');
    times['safeBackupBytes'] = await safe.file.length();
    times['simpleBackupBytes'] = await simple.file.length();
    if (_large) {
      _verify(
        await safe.file.length() > 100 * 1024 * 1024,
        'Large archive did not exceed the historical limit',
      );
    }
    checks.add('safeAndSimpleSnapshots');
    if (handoff != null) {
      final output = await Directory(
        '${handoff.path}/export',
      ).create(recursive: true);
      await safe.file.copy('${output.path}/safe.kasirbackup');
      await simple.file.copy('${output.path}/simple.kasirbackup');
      final detail = await source.inventory.detail(product);
      await File('${output.path}/facts.json').writeAsString(
        jsonEncode({
          'id': product.value,
          'name': detail.displayName,
          'price': detail.priceMinor,
          'quantity': detail.quantity,
          'refs': [for (final item in refs) item.toRow()],
        }),
        flush: true,
      );
      checks.add('syntheticArchivesStagedForOtherDevice');
    }
    stage = 'diskBudget';
    if (_large) await source.management.unlock(_pin);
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
      final total = await destination.database.read(
        (db) async => (await db.rawQuery(
          'SELECT COUNT(*) AS n FROM $productPhotoTable',
        )).single['n'],
      );
      _verify(
        total == (included ? refs.length : 0),
        'Incomplete restored collection',
      );
      if (actual != null) {
        _verify(
          actual.hash == ref.hash && actual.asset == ref.asset,
          'Generation changed',
        );
        final restoredPhotos = destination.productPhotos!;
        _verify(
          (await restoredPhotos.files.read(actual)).length == ref.bytes,
          'Destination could not authenticate the master',
        );
        if (_assetIntegrity) {
          _verify(
            await restoredPhotos.files.readThumbnail(actual) == null,
            'Archive unexpectedly contained a derivative',
          );
          await destination.management.unlock(_pin);
          await restoredPhotos.setEnabled(true);
          final loaded = await destination.photoLoader!.load(
            product.value,
            false,
            () => true,
          );
          try {
            _verify(
              !loaded.retry && loaded.image != null,
              'Restored master did not decode',
            );
            _verify(
              await restoredPhotos.files.readThumbnail(actual) != null,
              'Derived thumbnail did not become available',
            );
          } finally {
            loaded.image?.dispose();
          }
          checks.add(
            'lazyThumbnailAfterRestore${index == 2 ? 'Safe' : 'Simple'}',
          );
        }
      }
      await destination.management.unlock(_pin);
      if (_lineage) {
        for (final role in ManagementRole.values) {
          _verify(
            !await destination.management.allowsPinFreeRoleEntry(role),
            'Restored local PIN-free policy',
          );
        }
        await destination.management.unlock(
          _warehousePin,
          role: ManagementRole.warehouse,
        );
        _verify(
          destination.management.role == ManagementRole.warehouse,
          'Warehouse PIN lost',
        );
        await destination.management.unlock(_pin);
      }
      if (_concurrentCheckout && index == 2) {
        _verify(
          (await destination.inventory.detail(legacy)).quantity == 25,
          'Concurrent sale leaked into the completed snapshot',
        );
        checks.add('concurrentCheckoutPreservesFrozenSnapshot');
      }
      var cart = await destination.cart.open();
      cart = await destination.cart.add(cart.id, product);
      await destination.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );
    }
    await recordFree('afterRestoreFreeBytes');
    times['observedFreeBytesDelta'] = initialFree - minFree;
    checks.add('portableRestoreWithIndependentKeysAndCheckout');

    stage = 'missing';
    if (_large) await source.management.unlock(_pin);
    final photoFile = File('${photos.files.root.path}/${ref.name}.photo');
    if (_assetIntegrity) {
      stage = 'invalidDeclaredIncluded';
      final originalArchiveLength = await simple.file.length();
      final encryptedMaster = await photoFile.readAsBytes();
      // Change ciphertext at the same length so the full integrity path runs.
      encryptedMaster[encryptedMaster.length ~/ 2] ^= 1;
      await photoFile.writeAsBytes(encryptedMaster, flush: true);
      await source.management.unlock(_pin);
      try {
        await source.backups.create(includePhotos: true);
        throw StateError(
          'Invalid declared-included asset unexpectedly exported',
        );
      } on AppError catch (error) {
        _verify(
          error.message == 'productPhotoBackupFailed',
          'Wrong integrity error',
        );
      }
      _verify(
        await simple.file.length() == originalArchiveLength,
        'Existing archive changed after rejection',
      );
      _verify(
        (await photo(source, product))?.asset == ref.asset,
        'Invalid input changed source reference',
      );
      final excluded = await source.backups.create();
      _verify(
        !excluded.manifest.includesProductPhotos,
        'Business-only export required the corrupt master',
      );
      checks.add('invalidIncludedMasterRejectedAndBusinessOnlyBackupSucceeds');
    }
    stage = 'missing';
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
        'backup-mode-portable-v2',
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

/// The runner copies these synthetic archives into the other device's private
/// fixture directory. The receiving installation creates its own key aliases.
Future<void> _restoreOnOtherDevice(Directory input) async {
  final facts =
      jsonDecode(await File('${input.path}/facts.json').readAsString())
          as Map<String, dynamic>;
  final id = EntityId(facts['id'] as String);
  final refs = (facts['refs'] as List).cast<Map<String, dynamic>>();
  final timings = <String, int>{};
  final root = await input.parent.createTemp('received_');

  try {
    for (final (index, mode, code) in [(2, 'safe', _code), (3, 'simple', '')]) {
      final platform = KasirPlatform(
        fixtureNamespace: 'test-m51-$_handoff$index',
      );
      final path = '${root.path}/$mode.db';
      final database = DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        encryption: EncryptedDatabase(
          path,
          keyName: 'portable-$mode',
          platform: platform,
        ),
      );
      var app = AppServices(database, backupPlatform: platform);
      try {
        final watch = Stopwatch()..start();
        final selected = await app.backups.inspectBeforeSetup(
          File('${input.path}/$mode.kasirbackup'),
          code,
        );
        try {
          await app.backups.restoreBeforeSetup(selected, confirmed: true);
        } finally {
          await selected.dispose();
        }
        timings[mode] = watch.elapsedMilliseconds;
        app.photoLoader?.dispose();
        app.productPhotos?.dispose();
        app = AppServices(database, backupPlatform: platform);
        final actual = await database.read((sql) async {
          await DatabaseValidation.integrity(sql);
          return sql.query(productPhotoTable, orderBy: 'product_id');
        });
        _verify(actual.length == refs.length, 'Incomplete device handoff');
        final expectedByProduct = {
          for (final ref in refs) ref['product_id']: ref,
        };
        for (final row in actual) {
          final ref = ProductPhotoRef.fromRow(row);
          final expected = expectedByProduct[ref.product];
          _verify(
            ref.asset == expected?['asset_id'] &&
                ref.hash == expected?['sha256'],
            'Master changed during device handoff',
          );
          await app.productPhotos!.files.read(ref);
        }
        await app.management.unlock(_pin);
        final detail = await app.inventory.detail(id);
        _verify(
          detail.displayName == facts['name'] &&
              detail.priceMinor == facts['price'] &&
              detail.quantity == facts['quantity'],
          'Business facts changed during device handoff',
        );
        var cart = await app.cart.open();
        cart = await app.cart.add(cart.id, id);
        await app.checkout.submit(
          cart.id,
          cart.revision,
          const CheckoutInput(),
        );
      } finally {
        app.photoLoader?.dispose();
        app.productPhotos?.dispose();
        await database.close();
      }
    }
    debugPrint(
      'M5132_PHOTO_RESULT ${jsonEncode({'result': 'PASS', 'deviceHandoff': true, 'masters': refs.length, 'restoreMs': timings, 'checkout': true})}',
    );
    debugPrint('All tests passed!');
  } catch (error) {
    debugPrint('M5132_PHOTO_HANDOFF_FAILURE ${error.runtimeType}: $error');
    debugPrint('Some tests failed.');
  }
}

/// Exercises an active synthetic store, where both its current master and the
/// incoming master exist before a failed database promotion.
Future<void> _checkRestoreFault(Directory input) async {
  final root = await input.parent.createTemp('rollback_');
  final path = '${root.path}/target.db';
  final platform = KasirPlatform(
    fixtureNamespace: 'test-m51-${DateTime.now().microsecondsSinceEpoch}',
  );
  final database = DatabaseCoordinator(
    factory: databaseFactory,
    databasePath: path,
    encryption: EncryptedDatabase(
      path,
      keyName: 'rollback',
      platform: platform,
    ),
  );
  var app = AppServices(database, backupPlatform: platform);
  var stage = 'setup';
  try {
    await app.management.configure('Existing synthetic store', _pin, _pin);
    await app.management.unlock(_pin);
    final photos = app.productPhotos!;
    await photos.setEnabled(true);
    final raster = img.Image(width: 96, height: 96)
      ..clear(img.ColorRgb8(80, 30, 120));
    final prepared = encodeProductPhoto(img.encodePng(raster));
    final product = await photos.withEdit(
      (replacement: prepared, remove: false),
      (commit) => app.inventory.create(
        ProductInput(name: 'Existing drink', sellingPrice: Rupiah(4000)),
        initialQuantity: 4,
        unitCost: CostAmount.fromRupiah(Rupiah(900)),
        commitPhoto: commit,
      ),
    );
    stage = 'restoreBudget';
    final archive = File('${input.path}/safe.kasirbackup');
    final constrained = BackupService(
      database,
      app.management,
      platform: platform,
      availableBytes: (_) async => 1,
    );
    await app.management.reauthenticate(_pin, 'restore');
    final selection = await app.backups.inspect(archive, _code);
    try {
      await constrained.restore(selection, confirmReplaceAndDrafts: true);
      throw StateError('Restore ignored its storage budget');
    } on AppError catch (error) {
      _verify(
        error.message == 'productPhotoBackupSpace',
        'Unexpected restore space failure',
      );
    } finally {
      await selection.dispose();
    }
    _verify(
      (await app.inventory.detail(product)).quantity == 4,
      'Space rejection changed stock',
    );

    stage = 'interruptedRestore';
    const interruption = 'Synthetic photo restore interruption';
    var reached = false;
    final failing = BackupService(
      database,
      app.management,
      platform: platform,
      testStage: (phase) async {
        if (phase == 'promotion:newMoved') {
          reached = true;
          throw StateError(interruption);
        }
      },
    );
    final incoming = await failing.inspect(archive, _code);
    try {
      await app.management.reauthenticate(_pin, 'restore');
      await failing.restore(incoming, confirmReplaceAndDrafts: true);
      throw StateError('Restore ignored the requested interruption');
    } on StateError catch (error) {
      _verify(
        reached && error.message == interruption,
        'Did not reach rollback phase',
      );
    } finally {
      await incoming.dispose();
    }
    stage = 'reopen';
    app.photoLoader?.dispose();
    app.productPhotos?.dispose();
    app = AppServices(database, backupPlatform: platform);
    final row = await database.read((sql) async {
      await DatabaseValidation.integrity(sql);
      return (await sql.query(productPhotoTable)).single;
    });
    final reference = ProductPhotoRef.fromRow(row);
    _verify(
      reference.product == product.value,
      'Rollback changed the photo reference',
    );
    reference.validate(prepared.jpeg);
    await app.productPhotos!.files.read(reference);
    await app.management.unlock(_pin);
    _verify(
      (await app.inventory.detail(product)).quantity == 4,
      'Rollback changed stock',
    );
    var cart = await app.cart.open();
    cart = await app.cart.add(cart.id, product);
    await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
    debugPrint(
      'M5132_PHOTO_RESULT {"result":"PASS","restoreSpaceRejected":true,"promotionRolledBack":true,"priorMasterPreserved":true,"checkout":true}',
    );
    debugPrint('All tests passed!');
  } catch (error) {
    debugPrint(
      'M5132_PHOTO_RESTORE_FAULT_FAILURE $stage ${error.runtimeType}: $error',
    );
    debugPrint('Some tests failed.');
  } finally {
    app.photoLoader?.dispose();
    app.productPhotos?.dispose();
    await database.close();
  }
}

/// An external force-stop leaves an immutable promoted master and a partial
/// stage without SQL references. Cleanup after relaunch owns both paths.
Future<void> _checkRecovery() async {
  if (!RegExp(r'^\d{10,20}$').hasMatch(_recovery)) {
    throw StateError('A unique numeric fixture namespace is required');
  }
  final root = Directory(
    '${await getDatabasesPath()}/m5132_recovery_$_recovery',
  );
  await root.create();
  final marker = File('${root.path}/phase.json');
  final platform = KasirPlatform(fixtureNamespace: 'test-m51-$_recovery');
  const alias = 'photo-restart';
  final path = '${root.path}/recovery.db';
  final app = AppServices(
    DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: path,
      encryption: EncryptedDatabase(path, keyName: alias, platform: platform),
    ),
    backupPlatform: platform,
  );
  final service = app.productPhotos!;
  final restarted = await marker.exists();

  try {
    if (!restarted) {
      await app.management.configure('Synthetic recovery store', _pin, _pin);
      await app.management.unlock(_pin);
      await service.setEnabled(true);
      final image = img.Image(width: 96, height: 96);
      final active = encodeProductPhoto(img.encodePng(image));
      final product = await service.withEdit(
        (replacement: active, remove: false),
        (commit) => app.inventory.create(
          ProductInput(name: 'Recovery drink', sellingPrice: Rupiah(3000)),
          initialQuantity: 3,
          unitCost: CostAmount.fromRupiah(Rupiah(700)),
          commitPhoto: commit,
        ),
      );
      final replacement = encodeProductPhoto(
        img.encodePng(image..clear(img.ColorRgb8(60, 125, 180))),
      );
      final uncommitted = ProductPhotoRef.create(product.value, replacement);
      final interrupted = ProductPhotoRef.create(product.value, replacement);

      // Retain the lease until Android stops the process, as would happen
      // during an actual replacement that was interrupted before SQL commit.
      await app.backups.workGate.run(() async {
        await service.files.publish(uncommitted, replacement.jpeg);
        final stageName = '${interrupted.name}.photo.pending';
        await File(
          '${service.files.root.path}/$stageName',
        ).writeAsBytes([1, 2, 3], flush: true);
        await marker.writeAsString(
          jsonEncode({
            'id': product.value,
            'sha256': await app.database.read(
              (db) async =>
                  (await db.query(productPhotoTable)).single['sha256'],
            ),
            'promoted': '${uncommitted.name}.photo',
            'partial': stageName,
          }),
          flush: true,
        );
        debugPrint('M5132_PHOTO_RESTART_READY');
        await Future<void>.delayed(const Duration(minutes: 3));
        throw StateError('External restart was not observed');
      });
    }

    final state =
        jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
    final promoted = File('${service.files.root.path}/${state['promoted']}');
    final partial = File('${service.files.root.path}/${state['partial']}');
    _verify(
      await promoted.exists() && await partial.exists(),
      'Interrupted writes were not observed',
    );
    final preserved = await app.database.read((db) async {
      await DatabaseValidation.integrity(db);
      return ProductPhotoRef.fromRow(
        (await db.query(productPhotoTable)).single,
      );
    });
    _verify(
      preserved.product == state['id'] && preserved.hash == state['sha256'],
      'Reference changed after process death',
    );
    service.initialize(true);
    final deadline = Stopwatch()..start();
    while ((await promoted.exists() || await partial.exists()) &&
        deadline.elapsed < const Duration(seconds: 25)) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    _verify(
      !await promoted.exists() && !await partial.exists(),
      'Startup cleanup left an interrupted asset',
    );
    _verify(
      (await service.files.read(preserved)).isNotEmpty,
      'Startup cleanup removed the referenced asset',
    );
    await app.management.unlock(_pin);
    var cart = await app.cart.open();
    cart = await app.cart.add(cart.id, EntityId(state['id'] as String));
    await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
    debugPrint(
      'M5132_PHOTO_RESULT {"result":"PASS","processRestart":true,"assetPreserved":true,"stagingReconciled":true,"promotedOrphanReconciled":true,"checkout":true}',
    );
    debugPrint('All tests passed!');
  } catch (error) {
    debugPrint('M5132_PHOTO_RECOVERY_FAILURE ${error.runtimeType}: $error');
    debugPrint('Some tests failed.');
  } finally {
    app.photoLoader?.dispose();
    service.dispose();
    await app.database.close();
  }
}
