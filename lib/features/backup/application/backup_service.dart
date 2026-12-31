import '../../finance/application/finance_validation.dart';
import '../domain/backup_mode.dart';
import '../../../app/app_version.dart';
import '../../../core/security/recovery_mnemonic.dart';
import '../../../core/domain/app_error.dart';
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/services.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/database/database_gate.dart';
import '../../../data/database/database_security_error.dart';
import '../../../data/database/database_validation.dart';
import '../../../data/database/durable_promotion.dart';
import '../../../data/database/encrypted_database.dart';
import '../../../data/database/schema.dart';
import '../../../data/database/installation_identity.dart';
import '../../../data/database/manual_finance_recovery_schema.dart';
import '../../../data/repositories/sqlite_reports_repository.dart';
import '../../management/application/management_service.dart';
import '../../management/application/employee_access_attempts.dart';
import '../../onboarding/data/onboarding_store.dart';
import '../domain/backup_manifest.dart';
import 'drive_authorization.dart';
import 'backup_validation.dart';
import 'photo_backup_payload.dart';
import '../../product_photos/application/product_photo_files.dart';
import '../../../data/database/product_photo_schema.dart';
import 'completed_snapshot_source.dart';
import 'space_maintenance_service.dart';
import 'backup_retention_service.dart';
import 'retention_metadata_store.dart';

final class PortableBackup {
  const PortableBackup(this.file, this.manifest);
  final File file;
  final BackupManifest manifest;
}

/// A selected restore source stays protected independently of the UI's SQL or
/// work leases. Dispose on cancellation as well as after successful restore.
final class BackupSelection {
  const BackupSelection(this.file, this.candidate, [this._manifestJson]);
  final File file;
  final RetentionCandidate candidate;
  final String? _manifestJson;
  BackupManifest? get manifest => _manifestJson == null
      ? null
      : BackupManifest(jsonDecode(_manifestJson) as Map<String, dynamic>);
}

/// Coordinates only consistent, closed encrypted snapshots. Network and SAF I/O
/// consume the completed archive after releasing the database exclusion gate.
final class BackupService {
  BackupService(
    this.database,
    this.access, {
    this.platform = const KasirPlatform(),
    this.availableBytes,
    this.testStage,
    this.pausePeripherals,
    this.resumePeripherals,
    this.retentionNow,
    DatabaseGate? workGate,
  }) : workGate =
           workGate ??
           (Platform.isAndroid
               ? AndroidDatabaseGate(platform, 'backup-work')
               : const DirectDatabaseGate());
  final DatabaseCoordinator database;
  final ManagementService access;
  final KasirPlatform platform;
  final DatabaseGate workGate;
  final _setupInspections = Expando<int>();
  final Future<int> Function(String directory)? availableBytes;

  /// Fixture-only barriers/faults; production supplies no delay or hook.
  final Future<void> Function(String stage)? testStage;

  static const _profileStages =
      bool.fromEnvironment('KASIR_INTEGRATION_TEST') &&
      bool.fromEnvironment('KASIR_M5171_PROFILE_STAGES');
  final Future<void> Function()? pausePeripherals;
  final FutureOr<void> Function()? resumePeripherals;

  /// Synthetic age clock for retention fixtures; archive creation remains
  /// authenticated by the normal pipeline. Never changes management expiry.
  final int Function()? retentionNow;
  late final retention = BackupRetentionService(
    database,
    access,
    platform,
    workGate,
    now: retentionNow,
  );
  Future<int> _free(String directory) =>
      (availableBytes ?? platform.freeBytes)(directory);
  static const ids = Uuid();
  static String normalizeCode(String value) =>
      RecoveryMnemonic.normalize(value);
  static String newRecoveryCode() => List.generate(
    32,
    (_) => Random.secure().nextInt(256),
  ).map((e) => e.toRadixString(16).padLeft(2, '0')).join();

  Future<String?> _savedModeMarker(String alias) async {
    try {
      return await platform.key(alias, allowCreate: false);
    } on PlatformException catch (error) {
      if (error.code != 'key_missing') rethrow;
      return null;
    }
  }

  /// An older selection did not authorize exporting self-contained archives.
  Future<({BackupMode mode, bool needsAcknowledgment})> modePreference() async {
    final current = await _savedModeMarker('backup-mode-v2');
    if (current != null) {
      return (
        mode: BackupMode.values.singleWhere((mode) => mode.marker == current),
        needsAcknowledgment: false,
      );
    }
    final legacySimple = await _savedModeMarker('backup-mode-v1') == 'B';
    return (
      mode: legacySimple ? BackupMode.simple : BackupMode.safe,
      needsAcknowledgment: legacySimple,
    );
  }

  Future<BackupMode> selectedMode() async => (await modePreference()).mode;

  Future<BackupMode> creationMode() async {
    final preference = await modePreference();
    if (preference.needsAcknowledgment) {
      throw const AppError('m572PortableSimpleNotice');
    }
    return preference.mode;
  }

  Future<void> selectMode(BackupMode mode, {bool acknowledged = false}) =>
      workGate.run(() async {
        await access.authorizeCurrent();
        if (mode == BackupMode.simple && !acknowledged) {
          throw const AppError('m572PortableSimpleNotice');
        }
        await platform.saveSecret('backup-mode-v2', mode.marker);
      });

  /// Generated at the backup screen, saved only after the user confirms an exact
  /// saved copy. The backup code is independent of both PIN and PIN recovery.
  Future<void> confirmRecovery(String shown, String confirmation) =>
      workGate.run(() async {
        await access.authorizeCurrent();
        access.requireFresh('recovery');
        final code = normalizeCode(shown);
        if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(code) ||
            normalizeCode(confirmation) != code) {
          throw const FormatException('backupCodeMismatch');
        }
        await platform.saveSecret('backup-master-v1', code);
        await access.authorizeCurrent();
        access.requireFresh('recovery');
      });

  /// Status only, never an implicit reveal on route loading.
  Future<bool> hasRecoveryCode() async {
    await access.authorizeCurrent();
    try {
      final value = await platform.key('backup-master-v1', allowCreate: false);
      await access.authorizeCurrent();
      return RegExp(r'^[a-f0-9]{64}$').hasMatch(value);
    } on PlatformException catch (e) {
      if (e.code != 'key_missing') rethrow;
      return false;
    }
  }

  Future<String> recoveryCode() async {
    await access.authorizeCurrent();
    access.requireFresh('recovery');
    final value = await platform.key('backup-master-v1', allowCreate: false);
    await access.authorizeCurrent();
    access.requireFresh('recovery');
    return value;
  }

  /// Explicit fresh print authorization is independent of revealing/copying.
  /// Never passes the code to a job record, filesystem name or diagnostic.
  Future<String> recoveryForPrint({FreshActionProof? claim}) =>
      _protectedRecoveryCode('recoveryPrint', claim);

  Future<String> _protectedRecoveryCode(
    String purpose,
    FreshActionProof? claim,
  ) async {
    void fresh() => claim == null
        ? access.requireFresh(purpose)
        : access.requireClaim(claim, purpose);
    await access.authorizeCurrent();
    fresh();
    final value = await platform.key('backup-master-v1', allowCreate: false);
    await access.authorizeCurrent();
    fresh();
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(value)) {
      throw const FormatException('backupCodeInvalid');
    }
    return value;
  }

  Future<String> _ensureStoreIdOn(DatabaseExecutor db) async {
    await db.rawInsert(
      'INSERT OR IGNORE INTO m5_store(id,store_id) VALUES(1,?)',
      [ids.v4()],
    );
    final rows = await db.query('m5_store', columns: ['store_id']);
    return rows.single['store_id'] as String;
  }

  /// Printing/exporting before the first archive uses the same stable store
  /// identity that a later archive will authenticate.
  Future<({String entropy, String storeId, String store, String date})>
  recoveryForSheet(FreshActionProof claim) async {
    const purpose = 'recoverySheet';
    final entropy = await _protectedRecoveryCode(purpose, claim);
    return database.transaction((db) async {
      await access.authorize(db);
      access.requireClaim(claim, purpose);
      final storeId = await _ensureStoreIdOn(db);
      final settings = (await db.query('store_settings')).single;
      await access.authorize(db);
      access.requireClaim(claim, purpose);
      return (
        entropy: entropy,
        storeId: storeId,
        store: settings['name'] as String,
        date: access.clock.today(settings['time_zone'] as String).iso,
      );
    });
  }

  /// Copies only an explicitly displayed recovery code after a fresh PIN gate
  /// check. This does not rotate or confirm the code, inspect the clipboard, or
  /// persist another secret. Android marks the clip as sensitive metadata.
  Future<void> copyRecoveryCode(String shown) async {
    await access.authorizeCurrent();
    access.requireFresh('recovery');
    final code = normalizeCode(shown);
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(code)) {
      throw const FormatException('backupCodeInvalid');
    }
    if (await platform.callNullable<bool>('copyRecoveryCode', {
          'text': RecoveryMnemonic.entropyToMnemonic(code),
          'format': RecoveryMnemonic.version,
        }) !=
        true) {
      throw PlatformException(code: 'clipboard_unavailable');
    }
  }

  Future<String> origin() =>
      platform.key('backup-origin-v1', allowCreate: true);
  static Future<String> portableDatabaseKey(
    String code,
    String id, {
    BackupEnvelope envelope = BackupEnvelope.legacy,
  }) async {
    code = normalizeCode(code);
    final bytes = List.generate(
      32,
      (i) => int.parse(code.substring(i * 2, i * 2 + 2), radix: 16),
    );
    final result = await Hkdf(hmac: Hmac.sha256(), outputLength: 32).deriveKey(
      secretKey: SecretKey(bytes),
      nonce: utf8.encode(id),
      info: utf8.encode(
        envelope.format == 1
            ? 'kasir-backup-database-v1'
            : 'kasir-backup-database-v2/${envelope.marker}',
      ),
    );
    return (await result.extractBytes())
        .map((e) => e.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  /// Headless callers must already have verified their local explicit consent.
  /// It cannot create a recovery key or show an authorization dialog itself.
  Future<PortableBackup> create({
    bool headless = false,
    bool includePhotos = false,
    String? code,
    BackupMode? mode,
    Database? frozen,
    Future<void> Function()? checkAuthorization,
    bool workLeaseHeld = false,
    bool verifyOutsideSourceLease = false,
    DatabaseGate? sourceActivity,
  }) {
    // A warehouse session cannot repurpose a scheduled-worker entrypoint. Real
    // workers own a separate service and must verify local consent themselves.
    if (headless && access.lastRole == ManagementRole.warehouse) {
      return Future.error(const AppError('m53OwnerRequired'));
    }
    Future<PortableBackup> action() => _create(
      headless: headless,
      includePhotos: includePhotos && !headless && frozen == null,
      code: code,
      mode: mode,
      frozen: frozen,
      checkAuthorization: checkAuthorization,
      verifyOutsideSourceLease: verifyOutsideSourceLease,
      sourceActivity: sourceActivity,
    );
    return workLeaseHeld ? action() : workGate.run(action);
  }

  Future<PortableBackup> _create({
    bool headless = false,
    bool includePhotos = false,
    String? code,
    BackupMode? mode,
    Database? frozen,
    Future<void> Function()? checkAuthorization,
    BackupEnvelope? safetyEnvelope,
    bool verifyOutsideSourceLease = false,
    DatabaseGate? sourceActivity,
  }) async {
    Future<void> authorizeSource() =>
        frozen == null ? access.authorizeCurrent() : access.authorize(frozen);
    if (!headless) await authorizeSource();
    if (mode == BackupMode.simple &&
        safetyEnvelope == null &&
        await creationMode() != BackupMode.simple) {
      throw const AppError('m572PortableSimpleNotice');
    }
    final archiveMode =
        mode ?? (code == null ? await creationMode() : BackupMode.safe);
    final envelope =
        safetyEnvelope ??
        (archiveMode == BackupMode.safe
            ? BackupEnvelope.safeV2
            : BackupEnvelope.portableSimple);
    final recovery = switch (envelope) {
      BackupEnvelope.portableSimple => newRecoveryCode(),
      _ => normalizeCode(code ?? await envelope.localKey(platform)),
    };
    final id = ids.v4(), originId = await origin();
    final archiveDatabaseKey = await portableDatabaseKey(
      recovery,
      id,
      envelope: envelope,
    );
    final directory = await Directory(
      p.join(p.dirname(database.databasePath), 'm5_backups', id),
    ).create(recursive: true);
    final exported = File(p.join(directory.path, 'database.db'));
    var completed = false;
    final verifyAfterSource = verifyOutsideSourceLease || includePhotos;
    try {
      late Map<String, Object?> settings;
      late String storeId;
      late int snapshotSchema;
      final files = <String, String>{'database.db': exported.path};
      late Map<String, Object?> expected;
      Future<void> verifySnapshot() async {
        if (_profileStages) await testStage?.call('snapshotVerifyStart');
        final snapshot = await EncryptedDatabase.openFile(
          exported.path,
          archiveDatabaseKey,
          readOnly: true,
        );
        try {
          await DatabaseValidation.integrity(snapshot);
          await EncryptedDatabase.envelopeIntegrity(snapshot);
          if (_profileStages) {
            await testStage?.call('snapshotCopyFingerprintStart');
          }
          if (jsonEncode(expected) !=
              jsonEncode(
                await DatabaseValidation.fingerprint(
                  snapshot,
                  batchMetadata: verifyAfterSource,
                ),
              )) {
            throw StateError('backupSnapshotMismatch');
          }
        } finally {
          await snapshot.close();
        }
        await testStage?.call('snapshotExported');
      }

      Future<void> snapshot(Database db) async {
        const profileSource =
            bool.fromEnvironment('KASIR_INTEGRATION_TEST') &&
            bool.fromEnvironment('KASIR_M510_PROFILE_SOURCE');
        await checkAuthorization?.call();
        if (!headless) await access.authorize(db);
        await EncryptedDatabase.requireCipher(db);
        await DatabaseValidation.integrity(db);
        if (profileSource || _profileStages) {
          await testStage?.call('snapshotSourceValidated');
        }
        snapshotSchema = await db.getVersion();
        storeId = await _ensureStoreIdOn(db);
        settings = (await db.query('store_settings')).single;
        final available = await _free(directory.path);
        if (available <
            (await File(database.databasePath).length()) * 4 + 33554432) {
          throw StateError('backupInsufficientSpace');
        }
        if (profileSource || _profileStages) {
          await testStage?.call('snapshotSourceExportStart');
        }
        await EncryptedDatabase.export(db, exported.path, archiveDatabaseKey);
        if (profileSource || _profileStages) {
          await testStage?.call('snapshotSourceFingerprintStart');
        }
        expected = await DatabaseValidation.fingerprint(
          db,
          batchMetadata: verifyAfterSource,
        );
        if (profileSource || _profileStages) {
          await testStage?.call('snapshotSourceFingerprintDone');
        }
        if (!verifyAfterSource) await verifySnapshot();
        final logo = settings['logo_path'] as String?;
        if (logo != null) {
          final original = File(logo);
          if (!await original.exists() || await original.length() > 4194304) {
            throw StateError('backupLogoUnavailable');
          }
          final copy = await original.copy(p.join(directory.path, 'logo.png'));
          files['logo.png'] = copy.path;
        }
      }

      if (frozen == null) {
        await database.exclusive(
          (db) => sourceActivity?.run(() => snapshot(db)) ?? snapshot(db),
        );
      } else {
        await snapshot(frozen);
      }
      // The export and its expected fingerprint describe the same source
      // revision. Reading the private export needs no live DB lease.
      if (verifyAfterSource) {
        // Android SQLCipher serializes native work across connections. Give
        // checkout already queued on the source a turn before verifying its copy.
        if (frozen == null) await database.allowQueuedContinuations();
        await verifySnapshot();
      }
      final photoIncluded =
          includePhotos && snapshotSchema >= productPhotoVersion;
      if (photoIncluded) {
        if (frozen != null) {
          throw StateError('photoBackupRequiresReleasedLease');
        }
        final snapshot = await EncryptedDatabase.openFile(
          exported.path,
          archiveDatabaseKey,
          readOnly: true,
        );
        try {
          final bytes = await PhotoBackupPayload.size(snapshot);
          // Allow for staging, archive output, self-check extraction, and reserve.
          if (await _free(directory.path) <
              3 * (bytes + await exported.length() + 4194304) + 33554432) {
            throw const AppError('productPhotoBackupSpace');
          }
          final photos = File(p.join(directory.path, photoBackupMember));
          try {
            await PhotoBackupPayload(archiveDatabaseKey).write(
              photos,
              snapshot,
              ProductPhotoFiles(database.databasePath, platform),
            );
          } on Exception {
            throw const AppError('productPhotoBackupFailed');
          }
          files[photoBackupMember] = photos.path;
        } finally {
          await snapshot.close();
        }
      }
      final entries = <String, Object?>{};
      if (_profileStages) await testStage?.call('archiveMemberDigestStart');
      for (final entry in files.entries) {
        final file = File(entry.value);
        entries[entry.key] = {
          'bytes': await file.length(),
          'sha256': await DurablePromotion.digest(file),
        };
      }
      final manifest = BackupManifest({
        'format': envelope.format,
        'codeB': envelope.mode.marker,
        'envelope': envelope.marker,
        'schema': snapshotSchema,
        'appVersion': appVersion,
        'id': id,
        'storeId': storeId,
        'originId': originId,
        'createdAt': DateTime.now().toUtc().millisecondsSinceEpoch,
        'currency': settings['currency_code'],
        'currencyScale': settings['currency_scale'],
        'timeZone': settings['time_zone'],
        'cipher': 'SQLCipher',
        'archiveCipher': 'Tink-AES256-GCM-HKDF-64KiB',
        'files': entries,
        if (snapshotSchema >= productPhotoVersion)
          'productPhotos': photoIncluded ? 'included' : 'excluded',
      });
      final partial = p.join(directory.path, '$id.partial');
      if (_profileStages) await testStage?.call('archivePackingStart');
      await platform.call<bool>('packArchive', {
        'output': partial,
        'key': recovery,
        'codeB': envelope.marker,
        'manifest': jsonEncode(manifest.values),
        'files': files,
      });
      // Read/authenticate our own output before returning a successful artifact.
      final check = p.join(directory.path, 'verify');
      if (_profileStages) await testStage?.call('archiveSelfCheckStart');
      final authenticated = await authenticateEnvelope(
        platform,
        File(partial),
        Directory(check),
        envelope,
        recovery,
        entries.values.fold<int>(
          65536,
          (n, e) => n + (e as Map)['bytes'] as int,
        ),
      );
      if (!CompletedSnapshotSource.manifestMatches(
        authenticated.values,
        manifest.values,
      )) {
        throw const FormatException('backupManifestInvalid');
      }
      if (_profileStages) await testStage?.call('archiveSelfCheckComplete');
      await Directory(check).delete(recursive: true);
      if (!headless) await authorizeSource();
      await checkAuthorization?.call();
      final complete = await File(
        partial,
      ).rename(p.join(directory.path, '$id.kasirbackup'));
      for (final file in files.values) {
        await File(file).delete();
      }
      final index = {
        'manifest': manifest.values,
        'sha256': await DurablePromotion.digest(complete),
      };
      await File(
        p.join(directory.path, 'completed.json'),
      ).writeAsString(jsonEncode(index), flush: true);
      await platform.channelCall('syncDirectory', {'path': directory.path});
      completed = true;
      if (frozen == null) {
        await _record(
          PortableBackup(complete, manifest),
          index['sha256'] as String,
        );
      } else {
        await _recordOn(
          frozen,
          PortableBackup(complete, manifest),
          index['sha256'] as String,
        );
      }
      try {
        await retention.recordLocal(
          complete,
          manifest,
          recovery,
          portable: envelope == BackupEnvelope.portableSimple,
          safety: frozen != null || safetyEnvelope != null,
          headless: headless,
          checkAuthorization: checkAuthorization,
        );
        if (frozen == null && safetyEnvelope == null) {
          final deleted = await retention.afterLocalBackup(
            manifest,
            headless: headless,
            checkAuthorization: checkAuthorization,
          );
          await retention.noteLocal(manifest, deleted: deleted);
        }
      } catch (_) {
        // Completed authenticated output remains a successful backup. Unknown
        // proof/key/policy protects old archives; cleanup can be reviewed later.
        if (frozen == null) {
          try {
            await retention.noteLocal(manifest, deferred: true);
          } catch (_) {
            /* Preserve successful artifact. */
          }
        }
      }
      // The artifact is authenticated and indexed. Optional maintenance metadata
      // or scheduler failure must not cause an upload retry of this valid backup.
      try {
        if (frozen == null) {
          await database.exclusive(
            (db) => SpaceMaintenanceService.candidate(
              db,
              manifest.id,
              DateTime.now().toUtc().millisecondsSinceEpoch,
            ),
          );
        } else {
          await SpaceMaintenanceService.candidate(
            frozen,
            manifest.id,
            DateTime.now().toUtc().millisecondsSinceEpoch,
          );
        }
        // A persisted candidate survives registration failure for next startup.
        await SpaceMaintenanceService.register();
      } catch (_) {
        /* No retry loop. */
      }
      return PortableBackup(complete, manifest);
    } catch (_) {
      if (!completed && await directory.exists()) {
        await directory.delete(recursive: true);
      }
      rethrow;
    }
  }

  Future<void> _record(PortableBackup backup, String sha) =>
      database.exclusive((db) => _recordOn(db, backup, sha));
  Future<void> _recordOn(
    DatabaseExecutor db,
    PortableBackup backup,
    String sha,
  ) async {
    await db.rawInsert(
      'INSERT OR IGNORE INTO local_backups(id,created_at,manifest_json,archive_path,sha256) VALUES(?,?,?,?,?)',
      [
        backup.manifest.id,
        backup.manifest.values['createdAt'],
        jsonEncode(backup.manifest.values),
        backup.file.path,
        sha,
      ],
    );
  }

  /// Repair only this application's completed-artifact index after interruption
  /// or restore. Stream directory entries; never delete unrecognized files or
  /// treat an unvalidated .partial file as a successful backup.
  Future<void> recoverLocalCatalog({bool workLeaseHeld = false}) =>
      workLeaseHeld
      ? _recoverLocalCatalog()
      : workGate.run(_recoverLocalCatalog);

  Future<void> _recoverLocalCatalog() async {
    final root = Directory(
      p.join(p.dirname(database.databasePath), 'm5_backups'),
    );
    if (!await root.exists()) return;
    await for (final entry in root.list(followLinks: false)) {
      if (entry is! Directory) continue;
      final id = p.basename(entry.path);
      if (!RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) continue;
      final marker = File(p.join(entry.path, 'completed.json')),
          archive = File(p.join(entry.path, '$id.kasirbackup'));
      if (!await marker.exists() ||
          await marker.length() > 65536 ||
          !await archive.exists()) {
        continue;
      }
      final known = await database.read(
        (db) => db.query(
          'local_backups',
          columns: ['id'],
          where: 'id=?',
          whereArgs: [id],
        ),
      );
      if (known.isNotEmpty) continue;
      try {
        final data =
            jsonDecode(await marker.readAsString()) as Map<String, dynamic>;
        final manifest = BackupManifest(
          data['manifest'] as Map<String, dynamic>,
        );
        if (manifest.id != id ||
            await DurablePromotion.digest(archive) != data['sha256']) {
          continue;
        }
        await _record(
          PortableBackup(archive, manifest),
          data['sha256'] as String,
        );
      } on FormatException {
        continue;
      }
    }
  }

  Future<List<Map<String, Object?>>> localHistory({
    int? before,
    String? beforeId,
  }) async {
    access.requireAccess();
    return database.read((db) async {
      await access.authorize(db);
      final result = await db.query(
        'local_backups',
        where: before == null ? null : '(created_at,id COLLATE BINARY)<(?,?)',
        whereArgs: before == null ? null : [before, beforeId],
        orderBy: 'created_at DESC,id COLLATE BINARY DESC',
        limit: 30,
      );
      await access.authorize(db);
      return result;
    });
  }

  Future<Map<String, Object?>> overview() async {
    access.requireAccess();
    return database.read((db) async {
      await access.authorize(db);
      final result = <String, Object?>{
        ...(await db.query(
          'store_settings',
          columns: ['name', 'time_zone', 'currency_code'],
        )).single,
        ...(await db.query('backup_schedule')).single,
        'maintenance': (await db.query(
          'space_maintenance',
          where: 'id=1',
        )).single,
      };
      final store = await db.query('m5_store', columns: ['store_id']);
      result['storeId'] = store.isEmpty ? null : store.single['store_id'];
      await access.authorize(db);
      return result;
    });
  }

  Future<BackupSelection> selectLocal(String id) => workGate.run(() async {
    final (file, manifestJson) = await _localArchive(id);
    final candidate = await retention.protectLocal(file, workLeaseHeld: true);
    return BackupSelection(file, candidate, manifestJson);
  });

  Future<File> localFile(String id) async => (await _localArchive(id)).$1;

  Future<(File, String)> _localArchive(String id) async {
    access.requireAccess();
    final row = await database.read((db) async {
      await access.authorize(db);
      return (await db.query(
        'local_backups',
        where: 'id=?',
        whereArgs: [id],
      )).single;
    });
    final path = p.normalize(row['archive_path'] as String);
    final root = p.normalize(
      p.join(p.dirname(database.databasePath), 'm5_backups'),
    );
    if (!p.isWithin(root, path)) throw StateError('backupPathInvalid');
    final file = File(path);
    if (!await file.exists() ||
        await DurablePromotion.digest(file) != row['sha256']) {
      throw StateError('backupChecksumMismatch');
    }
    access.requireAccess();
    return (file, row['manifest_json'] as String);
  }

  static Future<void> validateMembers(
    Directory directory,
    BackupManifest manifest,
  ) async {
    for (final entry in manifest.files.entries) {
      final file = File(p.join(directory.path, entry.key));
      final expected = entry.value as Map;
      if (!await file.exists() ||
          await file.length() != expected['bytes'] ||
          await DurablePromotion.digest(file) != expected['sha256']) {
        throw StateError('backupChecksumMismatch');
      }
    }
    final names = (await directory.list().toList())
        .map((e) => p.basename(e.path))
        .toSet();
    if (names.difference({
      'manifest.json',
      ...manifest.files.keys,
    }).isNotEmpty) {
      throw StateError('backupUnexpectedMember');
    }
  }

  /// Shared by restore, completed snapshot retry, and the writer's readback.
  static Future<BackupManifest> authenticateEnvelope(
    KasirPlatform platform,
    File archive,
    Directory directory,
    BackupEnvelope envelope,
    String key,
    int budget,
  ) async {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(key)) {
      throw const FormatException('backupCodeInvalid');
    }
    await platform.call<bool>('unpackArchive', {
      'input': archive.path,
      'output': directory.path,
      'key': key,
      'codeB': envelope.marker,
      'budget': budget,
    });
    final manifest = BackupManifest(
      jsonDecode(
            await File(p.join(directory.path, 'manifest.json')).readAsString(),
          )
          as Map<String, dynamic>,
    );
    manifest.requireEnvelope(envelope);
    await validateMembers(directory, manifest);
    return manifest;
  }

  /// Decryption is a separate inspect step. Callers must show this metadata and
  /// obtain explicit replacement/draft confirmation before invoking restore.
  Future<BackupInspection> inspect(File archive, String enteredCode) {
    final grant = access.generation, generation = database.generation;
    return workGate.run(() async {
      await access.authorizeCurrent();
      if (grant != access.generation || generation != database.generation) {
        throw StateError('backupSessionChanged');
      }
      return _inspect(archive, enteredCode, grant, generation);
    });
  }

  /// A header only chooses which credentials to request. The archive is still
  /// authenticated and validated by [inspectBeforeSetup].
  Future<BackupEnvelope> identifyBeforeSetup(File archive) async {
    await database.read(OnboardingStore.requireFresh);
    return BackupEnvelope.peek(archive);
  }

  /// A pre-setup inspection grants no management session. Its private
  /// preparation is bound to a fresh workspace and a single DB generation.
  Future<BackupInspection> inspectBeforeSetup(
    File archive,
    String enteredCode,
  ) {
    final generation = database.generation;
    return workGate.run(() async {
      await database.read(OnboardingStore.requireFresh);
      final inspection = await _inspect(
        archive,
        enteredCode,
        access.generation,
        generation,
        beforeSetup: true,
      );
      _setupInspections[inspection] = generation;
      return inspection;
    });
  }

  Future<BackupInspection> _inspect(
    File archive,
    String enteredCode,
    int grant,
    int generation, {
    bool beforeSetup = false,
  }) async {
    Future<void> recheck() => beforeSetup
        ? database.read(OnboardingStore.requireFresh)
        : access.authorizeCurrent();
    await recheck();
    final (envelope, portableSeed) = await BackupEnvelope.read(archive);
    final input = enteredCode.trim();
    final qr = envelope.requiresCodeA && RecoveryMnemonic.isRecoveryQr(input)
        ? RecoveryMnemonic.parseRecoveryQr(input)
        : null;
    final code =
        portableSeed ??
        (envelope.requiresCodeA
            ? qr?.entropy ?? normalizeCode(input)
            : await envelope.localKey(platform));
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(code)) {
      throw const FormatException('backupCodeInvalid');
    }
    final directory = Directory(
      p.join(p.dirname(database.databasePath), 'm5_restore_${ids.v4()}'),
    );
    final candidate = await retention.protectLocal(
      archive,
      workLeaseHeld: true,
    );
    try {
      if (_profileStages) await testStage?.call('inspectEnvelopeStart');
      final originalSha = await DurablePromotion.digest(archive);
      final free = await _free(p.dirname(database.databasePath));
      final manifest = await authenticateEnvelope(
        platform,
        archive,
        directory,
        envelope,
        code,
        free - 33554432,
      );
      if (qr != null &&
          qr.storeId.toLowerCase() != manifest.storeId.toLowerCase()) {
        throw const FormatException('m54RecoveryQrStoreMismatch');
      }
      if (manifest.schema > Schema.version) {
        throw StateError('backupNewerSchema');
      }
      final archiveDatabaseKey = await portableDatabaseKey(
        code,
        manifest.id,
        envelope: envelope,
      );
      final db = await EncryptedDatabase.openFile(
        p.join(directory.path, 'database.db'),
        archiveDatabaseKey,
        readOnly: true,
      );
      try {
        if (_profileStages) await testStage?.call('inspectStructureStart');
        if (await db.getVersion() != manifest.schema) {
          throw StateError('backupSchemaMismatch');
        }
        try {
          await Schema.verifyReleaseLineage(db, manifest.schema);
        } on DatabaseSecurityError catch (error) {
          throw FormatException(error.code);
        }
        await DatabaseValidation.integrity(db);
        await EncryptedDatabase.requireCipher(db);
        await EncryptedDatabase.envelopeIntegrity(db);
        if (manifest.schema == 73) await FinanceValidation.validate(db);
        if (manifest.includesProductPhotos) {
          await PhotoBackupPayload(
            archiveDatabaseKey,
          ).read(File(p.join(directory.path, photoBackupMember)), db);
        }
      } finally {
        await db.close();
      }
      if (_profileStages) await testStage?.call('inspectUpgradeStart');
      await EncryptedDatabase.upgradeStaging(
        p.join(directory.path, 'database.db'),
        archiveDatabaseKey,
      );
      final validated = await EncryptedDatabase.openFile(
        p.join(directory.path, 'database.db'),
        archiveDatabaseKey,
        readOnly: true,
      );
      late Map<String, Object?> summary;
      try {
        if (_profileStages) {
          await testStage?.call('inspectBusinessValidationStart');
        }
        summary = await BackupValidation.validate(
          validated,
          manifest,
          onAttendanceStage: _profileStages ? testStage : null,
        );
        if (!(await SqliteReportsRepository.reconcileDatabase(
          validated,
        )).consistent) {
          throw StateError('backupFinancialIntegrityFailed');
        }
      } finally {
        await validated.close();
      }
      await recheck();
      if (grant != access.generation || generation != database.generation) {
        throw StateError('backupSessionChanged');
      }
      if (await DurablePromotion.digest(archive) != originalSha) {
        throw StateError('backupSourceChanged');
      }
      return BackupInspection(
        directory,
        manifest,
        archiveDatabaseKey,
        await DurablePromotion.digest(
          File(p.join(directory.path, 'database.db')),
        ),
        summary,
        envelope: envelope,
        recoveryCode: envelope.requiresCodeA ? code : null,
        candidate: candidate,
        disposeResources: () => workGate.run(() async {
          if (await directory.exists()) await directory.delete(recursive: true);
          await candidate.release(workLeaseHeld: true);
        }),
      );
    } catch (_) {
      await candidate.release(workLeaseHeld: true);
      if (await directory.exists()) await directory.delete(recursive: true);
      rethrow;
    }
  }

  /// The mandatory safety archive is completed before closing/replacing the
  /// current DB. Incoming PIN verifiers remain intact; authorization is revoked
  /// afterwards, so the restored PIN (or its own recovery) is required next time.
  /// Google consent, device bindings, pending print jobs and legal acceptance
  /// are installation-local and cannot be imported from another installation.
  Future<PortableBackup> restore(
    BackupInspection incoming, {
    required bool confirmReplaceAndDrafts,
  }) => workGate.run(() async {
    if (_setupInspections[incoming] != null) {
      throw StateError('backupSessionChanged');
    }
    return (await _restore(
      incoming,
      confirmReplaceAndDrafts: confirmReplaceAndDrafts,
    ))!;
  });

  Future<void> restoreBeforeSetup(
    BackupInspection incoming, {
    required bool confirmed,
  }) => workGate.run(() async {
    if (_setupInspections[incoming] != database.generation) {
      throw StateError('backupSessionChanged');
    }
    await _restore(
      incoming,
      confirmReplaceAndDrafts: confirmed,
      beforeSetup: true,
    );
    _setupInspections[incoming] = null;
  });

  Future<PortableBackup?> _restore(
    BackupInspection incoming, {
    required bool confirmReplaceAndDrafts,
    bool beforeSetup = false,
  }) async {
    if (beforeSetup) {
      await database.read(OnboardingStore.requireFresh);
    } else {
      await access.authorizeCurrent();
      access.requireFresh('restore');
    }
    if (!confirmReplaceAndDrafts) {
      throw StateError('restoreConfirmationRequired');
    }
    await incoming.verify();
    await pausePeripherals?.call();
    try {
      String? safetyCode;
      var safetyEnvelope = BackupEnvelope.safeV2;
      if (!beforeSetup) {
        try {
          safetyCode = await BackupEnvelope.safeV2.localKey(platform);
        } on PlatformException catch (error) {
          if (error.code != 'key_missing') rethrow;
          safetyCode = incoming._recoveryCode;
          if (safetyCode == null) {
            // A code-free import must never expose the destination's previous
            // database. The local fallback lives under a distinct private alias.
            safetyEnvelope = BackupEnvelope.localSafety;
            safetyCode = await platform.key(
              BackupEnvelope.safetyKeyName,
              allowCreate: true,
            );
          }
        }
      }
      if (incoming.manifest.includesProductPhotos) {
        final incomingDb = await EncryptedDatabase.openFile(
          p.join(incoming.directory.path, 'database.db'),
          incoming._databaseKey,
          readOnly: true,
        );
        try {
          final bytes = await PhotoBackupPayload.size(incomingDb);
          if (await _free(p.dirname(database.databasePath)) <
              bytes + 33554432) {
            throw const AppError('productPhotoBackupSpace');
          }
          await PhotoBackupPayload(incoming._databaseKey).read(
            File(p.join(incoming.directory.path, photoBackupMember)),
            incomingDb,
            restoreTo: ProductPhotoFiles(database.databasePath, platform),
          );
        } finally {
          await incomingDb.close();
        }
      }
      // Keep a portable copy of the previous photos outside the DB lease.
      // The frozen safety snapshot below still captures every business write
      // made before promotion, including those after this photo snapshot.
      if (!beforeSetup &&
          database.schemaVersion >= productPhotoVersion &&
          await database.read(
            (db) async => (await db.query(
              productPhotoTable,
              columns: ['asset_id'],
              limit: 1,
            )).isNotEmpty,
          )) {
        await _create(
          code: safetyCode,
          mode: safetyEnvelope.mode,
          safetyEnvelope: safetyEnvelope,
          includePhotos: true,
        );
      }
      PortableBackup? safety;
      await database.maintenance((path) async {
        if (!beforeSetup) access.requireAccess();
        await incoming.verify();
        final promotion = DurablePromotion(
          path,
          syncDirectory: (directory) =>
              platform.channelCall('syncDirectory', {'path': directory}),
        );
        await promotion.recover();
        if (await File(promotion.stagePath).exists()) {
          await File(promotion.stagePath).delete();
        }
        final encryption = database.encryption;
        if (encryption == null) throw StateError('encryptedRestoreRequired');
        final liveKey = await platform.key(
          encryption.keyName,
          allowCreate: false,
        );
        final incomingFile = File(
          p.join(incoming.directory.path, 'database.db'),
        );
        if (await _free(p.dirname(path)) <
            3 * (await File(path).length()) +
                2 * (await incomingFile.length()) +
                33554432) {
          throw StateError('restoreInsufficientSpace');
        }
        final frozen = await EncryptedDatabase.openFile(path, liveKey);
        var localAttempts = <Map<String, Object?>>[];
        String? localStore;
        try {
          await frozen.execute('PRAGMA foreign_keys=ON');
          await EncryptedDatabase.quiesce(frozen);
          if (await frozen.getVersion() >= 38) {
            localAttempts = await frozen.query('employee_access_attempts');
            final stores = await frozen.query(
              'm5_store',
              columns: ['store_id'],
            );
            localStore = stores.isEmpty
                ? null
                : stores.single['store_id'] as String;
          }
          if (beforeSetup) {
            // A fresh setup has no business data. The previous encrypted file
            // remains the rollback image in the promotion journal.
            await OnboardingStore.requireFresh(frozen);
          } else {
            await testStage?.call('beforeSafetySnapshot');
            safety = await _create(
              code: safetyCode,
              mode: safetyEnvelope.mode,
              frozen: frozen,
              safetyEnvelope: safetyEnvelope,
            );
            await testStage?.call('safetyCreated');
          }
        } finally {
          await frozen.close();
        }
        // The database exclusion lease spans safety creation through promotion:
        // no newer financial commit can fall between its safety copy and the swap.
        await KeystoreDrivePolicy(platform).revoke();
        final source = await EncryptedDatabase.openFile(
          p.join(incoming.directory.path, 'database.db'),
          incoming._databaseKey,
        );
        try {
          await EncryptedDatabase.export(source, promotion.stagePath, liveKey);
        } finally {
          await source.close();
        }
        final stage = await EncryptedDatabase.openFile(
          promotion.stagePath,
          liveKey,
        );
        try {
          String? logoPath;
          if (incoming.manifest.files.containsKey('logo.png')) {
            final logo = File(
              p.join(p.dirname(path), 'logos', '${ids.v4()}.png'),
            );
            await logo.parent.create(recursive: true);
            await File(
              p.join(incoming.directory.path, 'logo.png'),
            ).copy(logo.path);
            final handle = await logo.open(mode: FileMode.append);
            await handle.flush();
            await handle.close();
            logoPath = logo.path;
          }
          await stage.execute('PRAGMA foreign_keys=ON');
          await stage.transaction((dbTxn) async {
            await retireRestoredFinanceAttempts(
              dbTxn,
              incoming.manifest.schema,
            );
            final stores = await dbTxn.query('m5_store', columns: ['store_id']);
            if (localStore != null && stores.single['store_id'] == localStore) {
              await EmployeeAccessAttempts.mergeForRestore(
                dbTxn,
                localAttempts,
              );
            }
            await InstallationIdentity.restored(
              dbTxn,
              DateTime.now().millisecondsSinceEpoch,
            );
            if (!incoming.manifest.includesProductPhotos &&
                database.schemaVersion >= productPhotoVersion) {
              await dbTxn.delete(productPhotoTable);
            }
            if (database.schemaVersion >= Schema.pinFreeManagementVersion) {
              await dbTxn.delete('management_pin_free_entry');
            }
            await dbTxn.delete('print_jobs');
            await dbTxn.delete('printer_profiles');
            await dbTxn.delete('alert_state');
            // Delivery tombstones survive restore to avoid duplicate alerts,
            // while source-device scheduling/admission state never becomes live.
            await dbTxn.update('supplier_reminder_jobs', {
              'active': 0,
              'seen_generation': 0,
              'scheduled_fingerprint': null,
              'error_code': null,
            });
            await dbTxn.update('supplier_reminder_runtime', {
              'generation': 0,
            }, where: 'id=1');
            await dbTxn.delete('backup_runs');
            await dbTxn.delete('local_backups');
            await dbTxn.update('space_maintenance', {
              'candidate_backup': null,
              'candidate_at': null,
              'last_attempt': null,
              'last_success': null,
              'status': 'none',
              'reason': null,
              'before_bytes': null,
              'after_bytes': null,
              'page_count': null,
              'free_pages': null,
            }, where: 'id=1');
            await dbTxn.update('backup_schedule', {
              'next_target': null,
              'last_attempt': null,
              'last_success': null,
              'error_code': null,
              'zone': null,
              'daily_minute': 1260,
              'snooze_hours': 3,
              'occurrence_scope': null,
              'occurrence_deadline': null,
              'snoozed_until': null,
              'run_requested': 0,
              'retry_at': null,
              'anchor_wall': null,
              'anchor_elapsed': null,
              'anchor_boot': null,
            });
            await dbTxn.delete('legal_acceptances');
            await dbTxn.update('m5_store', {'notifications_enabled': 0});
            await dbTxn.update('store_settings', {
              'logo_path': logoPath,
              'backup_enabled': 0,
              'notifications_enabled': 0,
            }, where: 'id=1');
          });
          await DatabaseValidation.integrity(stage);
          await EncryptedDatabase.envelopeIntegrity(stage);
          if (!(await SqliteReportsRepository.reconcileDatabase(
            stage,
          )).consistent) {
            throw StateError('backupFinancialIntegrityFailed');
          }
          await EncryptedDatabase.quiesce(stage);
        } finally {
          await stage.close();
        }
        // Sidecars of the closed source must be folded before renaming. A worker
        // cannot retain a connection outside this cross-engine maintenance lease.
        final live = await EncryptedDatabase.openFile(path, liveKey);
        try {
          await EncryptedDatabase.quiesce(live);
          if (beforeSetup) await OnboardingStore.requireFresh(live);
        } finally {
          await live.close();
        }
        if (!beforeSetup) access.requireAccess();
        // Revoke the old service capability while still inside maintenance.
        // Coordinator generation also rejects pre-restore queued intents.
        access.lock();
        promotion.testPhase = (phase) async =>
            testStage?.call('promotion:$phase');
        try {
          await promotion.promote(() async {
            final reopened = await EncryptedDatabase.openFile(
              path,
              liveKey,
              readOnly: true,
            );
            try {
              await DatabaseValidation.integrity(reopened);
              if (!(await SqliteReportsRepository.reconcileDatabase(
                reopened,
              )).consistent) {
                throw StateError('restoreReopenFailed');
              }
            } finally {
              await reopened.close();
            }
          });
        } catch (_) {
          await promotion.recover();
          rethrow;
        }
      });
      access.lock();
      await recoverLocalCatalog(workLeaseHeld: true);
      return safety;
    } finally {
      await resumePeripherals?.call();
    }
  }
}

/// Contains private encrypted staging, not a live database. Dispose after either
/// cancelling or completing restore; a code is never included in toString/logs.
final class BackupInspection {
  BackupInspection(
    this.directory,
    this.manifest,
    this._databaseKey,
    this.databaseSha256,
    this.summary, {
    required this.envelope,
    this._recoveryCode,
    this.candidate,
    this.disposeResources,
  });
  final Directory directory;
  final BackupManifest manifest;
  final String _databaseKey;
  final String? _recoveryCode;
  final String databaseSha256;
  final Map<String, Object?> summary;
  final RetentionCandidate? candidate;
  final BackupEnvelope envelope;
  BackupMode get mode => envelope.mode;
  final Future<void> Function()? disposeResources;
  Future<void> verify() async {
    if (await DurablePromotion.digest(
          File(p.join(directory.path, 'database.db')),
        ) !=
        databaseSha256) {
      throw StateError('backupStagingChanged');
    }
    if (manifest.files.containsKey('logo.png')) {
      final entry = manifest.files['logo.png'] as Map;
      final file = File(p.join(directory.path, 'logo.png'));
      if (await file.length() != entry['bytes'] ||
          await DurablePromotion.digest(file) != entry['sha256']) {
        throw StateError('backupStagingChanged');
      }
    }
  }

  Future<void> dispose() async {
    if (disposeResources != null) return disposeResources!();
    if (await directory.exists()) await directory.delete(recursive: true);
    await candidate?.release();
  }
}
