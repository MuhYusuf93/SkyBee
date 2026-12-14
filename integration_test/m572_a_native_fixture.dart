import 'support/legacy_backup_fixture.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

/// Runs on a retained integration APK with an independent SQLCipher workspace
/// and independent fixture keys. The result contains no credentials or data.
Future<void> main() async {
  final nonce = RegExp(
    r'^m5_acceptance_([0-9]{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Isolated restore fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Scaffold(body: Text('M5.7.2-A fixture'))));
  await WidgetsBinding.instance.endOfFrame;

  final databases = Directory(await getDatabasesPath());
  final root = Directory('${databases.path}/m572-a-$nonce');
  final status = File('${databases.parent.path}/cache/m572-a-$nonce.json');
  final keyNamespace = 'test-m51-$nonce';
  final platform = KasirPlatform(fixtureNamespace: keyNamespace);
  final foreign = KasirPlatform(
    fixtureNamespace: 'test-m51-${int.parse(nonce) + 1}',
  );
  final checks = <String>[];
  final opened = <DatabaseCoordinator>[];
  var stage = 'initialize';
  Map<String, Object?> result;

  AppServices workspace(String name, {KasirPlatform? keys}) {
    final directory = Directory('${root.path}/$name')
      ..createSync(recursive: true);
    final path = '${directory.path}/workspace.db';
    final db = DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: path,
      encryption: EncryptedDatabase(path, keyName: name, platform: platform),
    );
    opened.add(db);
    return AppServices(db, backupPlatform: keys ?? platform);
  }

  const pin = '7777'; // Public synthetic fixture only.
  final recovery = 'ab' * 32;
  try {
    stage = 'single-owner';
    final source = workspace('source');
    final initial = await source.onboarding.load(forWizard: true);
    final draft = await source.onboarding.save(
      initial.draft.copyWith(
        name: 'Synthetic recovery fixture',
        profileTemplate: StoreProfileTemplate.simple,
      ),
      step: 2,
      revision: initial.revision,
    );
    await source.onboarding.finishWithoutPin(draft.revision);
    await source.management.enterLocalOwner();
    final setup = await source.management.prepareLocalOwnerPin(pin, pin);
    await source.management.finishLocalOwnerPin(setup.proof);
    _require(
      !source.management.isUnlocked && !await source.management.localOwnerMode,
    );
    await source.management.unlock(pin);
    checks.add(stage);

    stage = 'archives';
    await platform.saveSecret(BackupMode.safe.keyName, recovery);
    final safe = await source.backups.create(mode: BackupMode.safe);
    await source.backups.selectMode(BackupMode.simple, acknowledged: true);
    final simple = await source.backups.create();
    final malformed = File('${root.path}/invalid.kasirbackup');
    await malformed.writeAsString('unsupported archive');
    final marked = await safe.file.readAsBytes();
    marked[15] = 66;
    final tampered = await File(
      '${root.path}/tampered.kasirbackup',
    ).writeAsBytes(marked);
    final legacy = await legacyBackupFixture(
      platform,
      safe,
      recovery,
      BackupEnvelope.legacy,
      recovery,
      root,
    );
    final oldKey = 'bc' * 32;
    await platform.saveSecret(BackupMode.simple.keyName, oldKey);
    final bound = await legacyBackupFixture(
      platform,
      safe,
      recovery,
      BackupEnvelope.simple,
      oldKey,
      root,
    );

    stage = 'wrong-code-and-tampering';
    final reject = workspace('reject');
    _require(
      await reject.backups.identifyBeforeSetup(safe.file) ==
          BackupEnvelope.safeV2,
    );
    await _reject(() => reject.backups.identifyBeforeSetup(malformed));
    await _reject(
      () => reject.backups.inspectBeforeSetup(safe.file, 'cd' * 32),
    );
    await _reject(() => reject.backups.inspectBeforeSetup(tampered, ''));
    _require(await reject.onboarding.needed);
    checks.add(stage);

    stage = 'foreign-simple';
    final other = workspace('foreign', keys: foreign);
    _require(
      await other.backups.identifyBeforeSetup(bound) == BackupEnvelope.simple,
    );
    var missingOriginalKey = false;
    try {
      await other.backups.inspectBeforeSetup(bound, '');
    } on FormatException catch (error) {
      missingOriginalKey = error.message == 'm57SimpleKeyUnavailable';
    }
    _require(missingOriginalKey && await other.onboarding.needed);
    checks.add(stage);

    for (final (name, file, marker, code) in [
      ('safe', safe.file, BackupEnvelope.safeV2, recovery),
      ('simple', simple.file, BackupEnvelope.portableSimple, ''),
      ('bound', bound, BackupEnvelope.simple, ''),
      ('legacy', legacy, BackupEnvelope.legacy, recovery),
    ]) {
      stage = name;
      final target = workspace(name);
      // Initialize the on-disk fresh database and wizard draft as Android does.
      await target.onboarding.load(forWizard: true);
      _require(await target.backups.identifyBeforeSetup(file) == marker);
      final preview = await target.backups.inspectBeforeSetup(file, code);
      try {
        _require(preview.summary['name'] == 'Synthetic recovery fixture');
        await _reject(
          () => target.backups.restoreBeforeSetup(preview, confirmed: false),
        );
        _require(await target.onboarding.needed);
        await target.backups.restoreBeforeSetup(preview, confirmed: true);
        await _reject(
          () => target.backups.restoreBeforeSetup(preview, confirmed: true),
        );
      } finally {
        await preview.dispose();
      }
      _require(
        !await target.onboarding.needed && !target.management.isUnlocked,
      );
      await target.database.close();
      opened.remove(target.database);
      stage = '$name-cold-reopen';
      final reopened = workspace(name);
      await reopened.database.read((db) async {
        await EncryptedDatabase.requireCipher(db);
        await DatabaseValidation.integrity(db);
      });
      await reopened.management.unlock(pin);
      _require(
        reopened.management.isUnlocked &&
            !await reopened.management.localOwnerMode,
      );
      await _reject(() => reopened.backups.inspectBeforeSetup(file, code));
      checks.add(name);
    }
    result = {
      'result': 'PASS',
      'checks': checks,
      'schema': source.database.schemaVersion,
    };
  } on Object catch (error) {
    result = {
      'result': 'FAIL',
      'stage': stage,
      'kind': error.runtimeType.toString(),
      if (error is AppError) 'error': error.message,
      if (error is StateError &&
          error.message.toString().contains(RegExp(r'^[A-Za-z0-9_]+$')))
        'error': error.message.toString(),
    };
  } finally {
    try {
      for (final database in opened) {
        await database.close();
      }
      final secrets = Directory('${databases.parent.path}/no_backup');
      await for (final entity in secrets.list(followLinks: false)) {
        final filename = entity.uri.pathSegments.last;
        if (entity is File && filename.startsWith('secret-$keyNamespace-')) {
          await const KasirPlatform().removeSecret(filename.substring(7));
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

Future<void> _reject<T>(Future<T> Function() operation) async {
  try {
    await operation();
  } on Object {
    return;
  }
  throw StateError('fixtureExpectedRejection');
}

void _require(bool condition) {
  if (!condition) throw StateError('fixtureAssertionFailed');
}
