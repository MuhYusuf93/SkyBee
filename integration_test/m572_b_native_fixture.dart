import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/address/data/address_lookup.dart';
import 'package:kasir_app/features/address/data/address_reference.dart';
import 'package:kasir_app/features/address/data/reference_native.dart';
import 'package:kasir_app/features/address/domain/store_address.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

/// Cold lookup and migration/backup round trips in disposable files and keys
/// inside the retained integration package. Reports contain synthetic metrics.
Future<void> main() async {
  final nonce = RegExp(
    r'^m5_acceptance_([0-9]{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated address fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.7.2-B fixture'))));
  await WidgetsBinding.instance.endOfFrame;

  final databases = Directory(await getDatabasesPath());
  final root = Directory('${databases.path}/m572-b-$nonce');
  final status = File('${databases.parent.path}/cache/m572-b-$nonce.json');
  final keyNamespace = 'test-m51-$nonce';
  final platform = KasirPlatform(fixtureNamespace: keyNamespace);
  final opened = <DatabaseCoordinator>[];
  final checks = <String>[];
  var stage = 'initialize';
  Map<String, Object?> result;

  AppServices workspace(String name, {int? schema}) {
    final directory = Directory('${root.path}/$name')
      ..createSync(recursive: true);
    final path = '${directory.path}/workspace.db';
    final cipher = EncryptedDatabase(path, keyName: name, platform: platform);
    final db = schema == null
        ? DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            encryption: cipher,
          )
        : DatabaseCoordinator(
            factory: databaseFactory,
            databasePath: path,
            encryption: cipher,
            schemaVersion: schema,
          );
    opened.add(db);
    return AppServices(db, backupPlatform: platform);
  }

  Future<void> close(AppServices app) async {
    await app.database.close();
    opened.remove(app.database);
  }

  const pin = '7777';
  const legacyAddress = 'Fixture address, independent of the catalog';
  final recovery = 'ab' * 32;
  Database? reference;
  try {
    await root.create(recursive: true);
    stage = 'reference';
    final watch = Stopwatch()..start();
    reference = await checkAddressReference(
      await openAddressReference(
        addressAsset,
        addressReferenceVersion,
        directory: root.path,
      ),
      addressReferenceVersion,
    );
    final openUs = watch.elapsedMicroseconds;
    final lookup = SqlAddressLookup(() async => reference!);
    watch.reset();
    final districts = await lookup.districtsForPostalCode('10110');
    final firstPostalUs = watch.elapsedMicroseconds;
    _require(districts.single.last.id == '31.71.01');
    _require((await lookup.regions()).length == 38);
    final villages = await lookup.regions(
      parent: districts.single.last.id,
      postalCode: '10110',
    );
    _require(villages.first.name == 'Gambir');
    _require(
      (await lookup.postalCodesForVillage(villages.first.id)).single == '10110',
    );
    _require((await lookup.villagesNamed('gambir')).isNotEmpty);
    await DatabaseValidation.integrity(reference);
    final samples = <int>[];
    for (var i = 0; i < 40; i++) {
      watch.reset();
      await lookup.districtsForPostalCode(i.isEven ? '10110' : '23773');
      await lookup.regions(
        parent: '31.71.01',
        query: 'ga',
        postalCode: '10110',
      );
      samples.add(watch.elapsedMicroseconds);
    }
    samples.sort();
    final copied = File(
      '${root.path}/reference/indonesia-address-v$addressReferenceVersion.sqlite',
    );
    final referenceBytes = await copied.length();
    await reference.close();
    reference = null;
    checks.add(stage);

    stage = 'v62-source';
    final old = workspace('store', schema: 62);
    await old.management.configure('Synthetic address fixture', pin, pin);
    await old.management.unlock(pin);
    await old.settings.save(
      name: 'Synthetic address fixture',
      zone: 'Asia/Jakarta',
      address: legacyAddress,
    );
    final backupV62 = await old.backups.create(code: recovery);
    _require(backupV62.manifest.schema == 62);
    await close(old);

    stage = 'migrate-62-to-63';
    final app = workspace('store', schema: 63);
    await app.management.unlock(pin);
    final legacy = await app.settings.load();
    _require(
      app.database.schemaVersion == 63 &&
          legacy['address'] == legacyAddress &&
          legacy[StoreAddress.column] == null,
    );
    await app.database.read((db) async {
      await DatabaseValidation.integrity(db);
      await EncryptedDatabase.requireCipher(db);
    });
    checks.add(stage);

    stage = 'restore-v62';
    final older = workspace('legacy');
    final previewV62 = await older.backups.inspectBeforeSetup(
      backupV62.file,
      recovery,
    );
    try {
      await older.backups.restoreBeforeSetup(previewV62, confirmed: true);
    } finally {
      await previewV62.dispose();
    }
    await older.management.unlock(pin);
    final restoredLegacy = await older.settings.load();
    _require(
      restoredLegacy['address'] == legacyAddress &&
          restoredLegacy[StoreAddress.column] == null,
    );
    checks.add(stage);

    stage = 'restore-v63';
    final address = StoreAddress(
      detail: 'Synthetic line',
      postalCode: '10110',
      regions: [...districts.single, villages.first],
    );
    await app.settings.save(
      name: 'Synthetic address fixture',
      zone: 'Asia/Jakarta',
      address: address.formatted,
      addressParts: address,
    );
    final before = await app.settings.load();
    _require(
      before['address'] == address.formatted &&
          before[StoreAddress.column] == address.persistedJson(),
    );
    final archive = await app.backups.create(code: recovery);
    _require(archive.manifest.schema == 63);
    final target = workspace('restored');
    final preview = await target.backups.inspectBeforeSetup(
      archive.file,
      recovery,
    );
    try {
      await target.backups.restoreBeforeSetup(preview, confirmed: true);
    } finally {
      await preview.dispose();
    }
    await close(target);
    final reopened = workspace('restored');
    await reopened.management.unlock(pin);
    final settings = await reopened.settings.load();
    _require(
      settings['address'] == address.formatted &&
          StoreAddress.fromSettings(settings).persistedJson() ==
              address.persistedJson(),
    );
    await reopened.database.read((db) async {
      await DatabaseValidation.integrity(db);
      await EncryptedDatabase.requireCipher(db);
    });
    checks.add(stage);
    result = {
      'result': 'PASS',
      'checks': checks,
      'schema': 63,
      'referenceBytes': referenceBytes,
      'coldCopyOpenUs': openUs,
      'firstPostalUs': firstPostalUs,
      'queryPairCount': samples.length,
      'queryPairP95Us': samples[(samples.length * .95).ceil() - 1],
    };
  } on Object catch (error) {
    result = {
      'result': 'FAIL',
      'stage': stage,
      'kind': error.runtimeType.toString(),
      if (error is AppError) 'error': error.message,
      if (error is StateError &&
          RegExp(r'^[A-Za-z0-9_]+$').hasMatch(error.message.toString()))
        'error': error.message.toString(),
    };
  } finally {
    try {
      await reference?.close();
      for (final database in opened) {
        await database.close();
      }
      final secrets = Directory('${databases.parent.path}/no_backup');
      if (await secrets.exists()) {
        await for (final entity in secrets.list(followLinks: false)) {
          final filename = entity.uri.pathSegments.last;
          if (entity is File && filename.startsWith('secret-$keyNamespace-')) {
            await const KasirPlatform().removeSecret(filename.substring(7));
          }
        }
      }
      if (await root.exists()) await root.delete(recursive: true);
    } on Object catch (error) {
      result = {
        'result': 'FAIL',
        'stage': 'cleanup',
        'kind': error.runtimeType.toString(),
      };
    }
  }
  await status.writeAsString(jsonEncode(result), flush: true);
}

void _require(bool condition) {
  if (!condition) throw StateError('fixtureAssertionFailed');
}
