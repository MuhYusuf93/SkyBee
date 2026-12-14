import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as hashes;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/security/recovery_mnemonic.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_validation.dart';
import 'package:kasir_app/data/database/durable_promotion.dart';
import 'package:kasir_app/data/database/encrypted_database.dart';
import 'package:kasir_app/features/backup/application/backup_service.dart';
import 'package:kasir_app/features/backup/application/completed_snapshot_auth.dart';
import 'package:kasir_app/features/backup/application/drive_rest.dart';
import 'package:kasir_app/features/backup/domain/backup_mode.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../test/m5_drive_transport_test.dart'
    show PolicyStore, Sessions, Tokens;
import 'support/legacy_backup_fixture.dart';

const _pin = '7777', _otherPin = '8391', _store = 'Synthetic E.1a source';
const _codeA =
    'a0a1a2a3a4a5a6a7a8a9a0a1a2a3a4a5a6a7a8a9a0a1a2a3a4a5a6a7a8a9a0a1';
const _oldSimple =
    'b0b1b2b3b4b5b6b7b8b9b0b1b2b3b4b5b6b7b8b9b0b1b2b3b4b5b6b7b8b9b0b1';
const _facts = [
  'products',
  'stock_batches',
  'stock_history',
  'sale_transactions',
  'sale_transaction_items',
  'payments',
  'payment_allocations',
  'print_receipts',
];

void _check(bool ok, String assertion) {
  if (!ok) throw StateError(assertion);
}

Future<void> _reject<T>(
  Future<T> Function() operation, {
  String? reason,
}) async {
  try {
    final result = await operation();
    if (result is BackupInspection) await result.dispose();
  } on Object catch (error) {
    _check(
      reason == null || error is FormatException && error.message == reason,
      'wrong-rejection',
    );
    return;
  }
  throw StateError('expected-rejection');
}

Future<Map<String, Object?>> _fingerprint(AppServices app) =>
    app.database.read((db) async {
      await EncryptedDatabase.requireCipher(db);
      await EncryptedDatabase.envelopeIntegrity(db);
      await DatabaseValidation.integrity(db);
      _check(await db.getVersion() == 64, 'schema-64');
      final all = (await DatabaseValidation.fingerprint(db))['tables'] as Map;
      return {for (final table in _facts) table: all[table]};
    });

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final nonce = RegExp(
    r'^m5_acceptance_(\d{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Named isolated fixture required');
  }
  runApp(
    const MaterialApp(home: Scaffold(body: Text('Synthetic E.1a transfer'))),
  );
  await binding.endOfFrame;
  final databases = Directory(await getDatabasesPath());
  final root = Directory('${databases.path}/m572-e1a-$nonce');
  final cache = '${databases.parent.path}/cache/m572-e1a-$nonce';
  final command = File('$cache-command'), status = File('$cache.json');
  final transfer = File('$cache-archive'), facts = File('$cache-facts');
  final done = File('$cache-done');
  final keys = KasirPlatform(fixtureNamespace: 'test-m51-$nonce');
  final checks = <String>[];
  final opened = <AppServices>[];
  var stage = 'command';
  var passed = false;
  var errorType = '';
  Future<void> write(String outcome) => status.writeAsString(
    jsonEncode({
      'result': outcome,
      'checks': checks,
      'stage': stage,
      if (errorType.isNotEmpty) 'kind': errorType,
    }),
    flush: true,
  );

  AppServices open(String workspace) {
    final dir = Directory('${root.path}/$workspace')
      ..createSync(recursive: true);
    final path = '${dir.path}/store.db';
    final app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactory,
        databasePath: path,
        encryption: EncryptedDatabase(path, keyName: workspace, platform: keys),
      ),
      backupPlatform: keys,
    );
    opened.add(app);
    return app;
  }

  try {
    _check(
      await command.exists() && !root.existsSync(),
      'fresh-isolated-fixture',
    );
    final role = await command.readAsString();
    if (role == 'source') {
      stage = 'source-seed';
      final app = open('source');
      await app.management.configure(_store, _pin, _pin);
      await app.management.unlock(_pin);
      final product = await app.inventory.create(
        ProductInput(
          name: 'Synthetic tea',
          sellingPrice: Money(12000, 'IDR', 0),
        ),
        initialQuantity: 5,
        unitCost: CostAmount.fromMoney(Money(3000, 'IDR', 0)),
      );
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product);
      await app.checkout.submit(cart.id, cart.revision, const CheckoutInput());
      _check((await app.reports.reconcile()).consistent, 'source-finance');
      final expected = await _fingerprint(app);
      await keys.saveSecret(BackupMode.safe.keyName, _codeA);
      final safe = await app.backups.create();
      _check(
        await BackupEnvelope.peek(safe.file) == BackupEnvelope.safeV2,
        'safe-default',
      );

      stage = 'source-mode-and-archive-validation';
      await keys.saveSecret('backup-mode-v1', 'B');
      await _reject(() => app.backups.create());
      await _reject(() => app.backups.selectMode(BackupMode.simple));
      await app.backups.selectMode(BackupMode.simple, acknowledged: true);
      final portable = await app.backups.create();
      final second = await app.backups.create(
        headless: true,
        checkAuthorization: () async {},
      );
      final (format, seed) = await BackupEnvelope.read(portable.file);
      _check(
        format == BackupEnvelope.portableSimple &&
            seed != _codeA &&
            await BackupEnvelope.peek(second.file) ==
                BackupEnvelope.portableSimple &&
            seed != (await BackupEnvelope.read(second.file)).$2,
        'per-archive-material',
      );
      await _reject(() => app.backups.inspect(safe.file, ''));
      await _reject(() => app.backups.inspect(safe.file, 'cd' * 32));
      final qr = RecoveryMnemonic.recoveryQr(
        storeId: safe.manifest.storeId,
        entropy: _codeA,
      );
      final scanned = await app.backups.inspect(safe.file, qr);
      await scanned.dispose();
      final correct = await app.backups.inspect(safe.file, _codeA);
      await correct.dispose();
      checks.add('safe-code-a-qr-and-informed-mode');

      stage = 'source-compatibility';
      for (final legacy in [
        BackupEnvelope.safe,
        BackupEnvelope.legacy,
        BackupEnvelope.simple,
      ]) {
        final input = legacy.isInstallationBound ? _oldSimple : _codeA;
        final archive = await legacyBackupFixture(
          keys,
          safe,
          _codeA,
          legacy,
          input,
          root,
          preReceiptPreferences: legacy == BackupEnvelope.legacy,
        );
        if (legacy.isInstallationBound) {
          await _reject(
            () => app.backups.inspect(archive, ''),
            reason: 'm57SimpleKeyUnavailable',
          );
          await keys.saveSecret(BackupMode.simple.keyName, _oldSimple);
        }
        final preview = await app.backups.inspect(
          archive,
          legacy.isInstallationBound ? '' : input,
        );
        try {
          _check(preview.envelope == legacy, 'legacy-route');
          if (legacy == BackupEnvelope.legacy) {
            final upgraded = await EncryptedDatabase.openFile(
              '${preview.directory.path}/database.db',
              await BackupService.portableDatabaseKey(
                _codeA,
                preview.manifest.id,
              ),
              readOnly: true,
            );
            try {
              _check(
                preview.manifest.schema == 63 &&
                    await upgraded.getVersion() == 64 &&
                    (await upgraded.query(
                          'store_settings',
                          columns: ['receipt_content_flags'],
                        )).single['receipt_content_flags'] ==
                        15,
                'legacy-receipt-preference-migration',
              );
              await EncryptedDatabase.envelopeIntegrity(upgraded);
              await DatabaseValidation.integrity(upgraded);
              checks.add('legacy-sqlcipher-63-to-64');
            } finally {
              await upgraded.close();
            }
          }
        } finally {
          await preview.dispose();
        }
      }
      await keys.removeSecret(BackupMode.simple.keyName);
      await keys.removeSecret(BackupMode.safe.keyName);
      await CompletedSnapshotAuthenticator(app.database, keys).authenticate(
        portable.file,
        portable.manifest,
        authorize: app.management.authorizeCurrent,
      );
      final verified = await app.backups.inspect(portable.file, '');
      await verified.dispose();
      checks.add('legacy-key-present-and-absent-portable-after-key-loss');

      stage = 'source-rejection';
      final bad = File('${root.path}/invalid.kasirbackup');
      final bytes = await safe.file.readAsBytes();
      final outerRewritten = [
        ...bytes.take(17),
        ...List.filled(32, 0x20),
        ...bytes.skip(17),
      ];
      outerRewritten[15] = 66;
      await bad.writeAsBytes(outerRewritten);
      await _reject(() => app.backups.inspect(bad, _codeA));
      final enclosed = Directory('${root.path}/decrypted');
      final manifest = await BackupService.authenticateEnvelope(
        keys,
        portable.file,
        enclosed,
        format,
        seed!,
        32 * 1024 * 1024,
      );
      await bad.delete();
      await keys.call<bool>('packArchive', {
        'output': bad.path,
        'key': seed,
        'codeB': format.marker,
        'manifest': jsonEncode({...manifest.values, 'codeB': 'A'}),
        'files': {'database.db': '${enclosed.path}/database.db'},
      });
      await _reject(
        () => app.backups.inspect(bad, ''),
        reason: 'backupManifestInvalid',
      );
      final original = await portable.file.readAsBytes();
      await bad.writeAsBytes(original.sublist(0, original.length - 1));
      await _reject(() => app.backups.inspect(bad, ''));
      original[original.length - 20] ^= 1;
      await bad.writeAsBytes(original);
      await _reject(() => app.backups.inspect(bad, ''));
      original[13] = 51;
      await bad.writeAsBytes(original);
      await _reject(() => app.backups.inspect(bad, ''));
      checks.add('downgrade-manifest-corruption-and-version-rejected');
      stage = 'source-export';
      await portable.file.copy(transfer.path);
      await facts.writeAsString(
        jsonEncode({
          'tables': expected,
          'sha': await DurablePromotion.digest(transfer),
          'store': portable.manifest.storeId,
          'origin': portable.manifest.originId,
        }),
        flush: true,
      );
      await write('READY');
      final limit = DateTime.now().add(const Duration(minutes: 5));
      while (!await done.exists() && DateTime.now().isBefore(limit)) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      _check(await done.exists(), 'transfer-completion');
    } else {
      _check(role == 'target', 'fixture-role');
      stage = 'target-fresh';
      final expected =
          jsonDecode(await facts.readAsString()) as Map<String, dynamic>;
      _check(
        await DurablePromotion.digest(transfer) == expected['sha'],
        'copied-archive',
      );
      final fresh = open('fresh');
      await fresh.onboarding.load(forWizard: true);
      final beforeKey = await keys.key('fresh', allowCreate: false);
      final (format, seed) = await BackupEnvelope.read(transfer);
      _check(
        format == BackupEnvelope.portableSimple && beforeKey != seed,
        'separate-operational-key',
      );
      final mockPolicy = PolicyStore();
      final payload = await transfer.readAsBytes();
      final transport = DriveRest(
        mockPolicy,
        Tokens(),
        sessions: Sessions(),
        client: MockClient((request) async {
          if (request.url.path.endsWith('/about')) {
            return http.Response(
              jsonEncode({
                'user': {
                  'emailAddress': mockPolicy.policy.email,
                  'permissionId': mockPolicy.policy.permissionId,
                },
              }),
              200,
            );
          }
          return request.url.queryParameters['alt'] == 'media'
              ? http.Response.bytes(payload, 200)
              : http.Response(
                  jsonEncode({
                    'size': '${payload.length}',
                    'md5Checksum': hashes.md5.convert(payload).toString(),
                    'appProperties': {
                      'namespace': DriveRest.namespace,
                      'storeId': expected['store'],
                      'originId': expected['origin'],
                      'complete': '1',
                      'sha256': expected['sha'],
                    },
                  }),
                  200,
                );
        }),
      );
      final File downloaded;
      try {
        downloaded = await transport.download(
          mockPolicy.policy,
          'synthetic-portable',
          File('${root.path}/mock-drive.kasirbackup'),
          byteBudget: 32 * 1024 * 1024,
        );
      } finally {
        transport.close();
      }
      final pre = await fresh.backups.inspectBeforeSetup(downloaded, '');
      try {
        await _reject(
          () => fresh.backups.restoreBeforeSetup(pre, confirmed: false),
        );
        _check(await fresh.onboarding.needed, 'cancelled-setup');
        await fresh.backups.restoreBeforeSetup(pre, confirmed: true);
      } finally {
        await pre.dispose();
      }
      _check(
        !await fresh.onboarding.needed && !fresh.management.isUnlocked,
        'restored-setup-and-lock',
      );
      _check(
        await keys.key('fresh', allowCreate: false) == beforeKey,
        'preserve-destination-key',
      );
      await fresh.management.unlock(_pin);
      _check((await fresh.reports.reconcile()).consistent, 'target-finance');
      _check(
        jsonEncode(await _fingerprint(fresh)) == jsonEncode(expected['tables']),
        'target-business-facts',
      );
      _check(
        await fresh.backups.selectedMode() == BackupMode.safe,
        'target-safe-default',
      );
      checks.add('independent-device-fresh-restore-receipt-and-finance');
      checks.add('mock-drive-download-preserves-portable-archive');

      stage = 'target-rollback';
      final interrupted = open('rollback');
      await interrupted.management.configure(
        'Synthetic rollback store',
        _otherPin,
        _otherPin,
      );
      await interrupted.management.unlock(_otherPin);
      final beforeRollback = await _fingerprint(interrupted);
      var reachedRename = false;
      final faulty = BackupService(
        interrupted.database,
        interrupted.management,
        platform: keys,
        testStage: (phase) async {
          if (phase == 'promotion:oldMoved') {
            reachedRename = true;
            throw StateError('synthetic-interruption');
          }
        },
      );
      final pending = await faulty.inspect(transfer, '');
      try {
        await interrupted.management.reauthenticate(_otherPin, 'restore');
        await _reject(
          () => faulty.restore(pending, confirmReplaceAndDrafts: true),
        );
        _check(reachedRename, 'promotion-rename-reached');
      } finally {
        await pending.dispose();
      }
      await interrupted.database.close();
      final recovered = open('rollback');
      await recovered.management.unlock(_otherPin);
      _check(
        await recovered.settings.storeName() == 'Synthetic rollback store' &&
            jsonEncode(await _fingerprint(recovered)) ==
                jsonEncode(beforeRollback) &&
            !await File(
              '${recovered.database.databasePath}.promotion',
            ).exists(),
        'cold-rollback-preserved-independent-store',
      );
      checks.add('portable-interruption-cold-rollback');

      stage = 'target-settings';
      final active = open('active');
      await active.management.configure(
        'Synthetic previous target store',
        _otherPin,
        _otherPin,
      );
      await _reject(() => active.backups.inspect(transfer, ''));
      await active.management.unlock(_otherPin);
      final preActive = await active.backups.inspect(transfer, '');
      try {
        await _reject(
          () =>
              active.backups.restore(preActive, confirmReplaceAndDrafts: true),
        );
        await active.management.reauthenticate(_otherPin, 'restore');
        await _reject(
          () =>
              active.backups.restore(preActive, confirmReplaceAndDrafts: false),
        );
        final safety = await active.backups.restore(
          preActive,
          confirmReplaceAndDrafts: true,
        );
        _check(
          await BackupEnvelope.peek(safety.file) == BackupEnvelope.localSafety,
          'private-local-safety',
        );
        _check(
          await keys.key(BackupEnvelope.safetyKeyName, allowCreate: false) !=
              seed,
          'separate-safety-key',
        );
        await active.management.unlock(_pin);
        final old = await active.backups.inspect(safety.file, '');
        try {
          _check(
            old.summary['name'] == 'Synthetic previous target store',
            'safety-preserves-old-store',
          );
        } finally {
          await old.dispose();
        }
        _check(
          await active.backups.selectedMode() == BackupMode.safe,
          'active-preference-unchanged',
        );
      } finally {
        await preActive.dispose();
      }
      checks.add('authorized-settings-restore-and-confidential-safety');
    }
    passed = true;
  } on Object catch (error) {
    errorType =
        error is StateError && RegExp(r'^[a-z0-9-]+$').hasMatch(error.message)
        ? error.message
        : '${error.runtimeType}';
  } finally {
    try {
      for (final app in opened.reversed) {
        await app.database.close();
      }
      final directory = Directory('${databases.parent.path}/no_backup');
      if (await directory.exists()) {
        await for (final file in directory.list(followLinks: false)) {
          final filename = file.uri.pathSegments.last;
          if (file is File && filename.startsWith('secret-test-m51-$nonce-')) {
            await const KasirPlatform().removeSecret(filename.substring(7));
          }
        }
      }
      if (await root.exists()) await root.delete(recursive: true);
      for (final file in [command, transfer, facts, done]) {
        if (await file.exists()) await file.delete();
      }
    } on Object {
      passed = false;
      checks.add('cleanup-failed');
    }
    await write(passed ? 'PASS' : 'FAIL');
  }
}
