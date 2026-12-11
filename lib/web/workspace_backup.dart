import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:sqflite/sqflite.dart';

import '../core/platform/browser_tools.dart';
import '../data/database/database_validation.dart';
import '../data/database/schema.dart';
import '../features/onboarding/data/onboarding_store.dart';
import '../data/repositories/sqlite_reports_repository.dart';
import '../features/backup/application/backup_validation.dart';
import '../features/management/application/management_service.dart';

/// Exports an authenticated copy of the test DB. Restore validates a separate
/// IndexedDB file first and changes the active slot only after verification.
final class WorkspaceBackup {
  WorkspaceBackup(
    this.factory,
    this.access, {
    this.selectionKey = defaultSelectionKey,
  });

  final DatabaseFactory factory;
  final ManagementService access;
  static const _first = 'skybee-kasir-m56-web-test.db';
  static const _second = 'skybee-kasir-m56-web-restore.db';
  static const _demoSlots = (
    'skybee-github-demo.db',
    'skybee-github-demo-restore.db',
  );
  static const defaultSelectionKey = 'active-database';
  final String selectionKey;
  static const suffix = '.skybee-web';
  static const maxBytes = 32 * 1024 * 1024;
  static const _format = 'SkyBee Web Backup 1\n';
  static const _saltSize = 16;
  static const _nonceSize = 12;
  static const _tagSize = 16;
  static const _overhead = _format.length + _saltSize + _nonceSize + _tagSize;

  static String activeDatabase(String selectionKey) {
    final (first, second) = _slots(selectionKey);
    final saved = readBrowserPreference(selectionKey);
    if (saved == null || saved == first) return first;
    if (saved == second) return second;
    throw const FormatException('browserActiveDatabase');
  }

  static (String, String) _slots(String selectionKey) =>
      selectionKey == defaultSelectionKey ? (_first, _second) : _demoSlots;

  static bool hasSelection(String selectionKey) =>
      readBrowserPreference(selectionKey) != null;

  static Future<void> verifyActiveDatabase(
    DatabaseFactory factory,
    String selectionKey,
  ) async {
    if (hasSelection(selectionKey) &&
        !await factory.databaseExists(activeDatabase(selectionKey))) {
      throw StateError('browserDatabaseUnavailable');
    }
  }

  static void markOpened(String selectionKey, String path) =>
      writeBrowserPreference(selectionKey, path);

  Future<SecretKey> _key(String phrase, List<int> salt) => Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  ).deriveKey(secretKey: SecretKey(utf8.encode(phrase)), nonce: salt);

  Future<({Uint8List bytes, int createdAt, String? timeZone})> create(
    String phrase,
  ) async {
    _checkPhrase(phrase);
    final generation = access.generation;
    final dbGeneration = access.database.generation;
    final snapshot = await access.database.exclusive((sql) async {
      await access.authorize(sql);
      final journal = (await sql.rawQuery('PRAGMA journal_mode')).single;
      if (journal.values.single != 'delete') {
        throw StateError('unsupportedBrowserJournal');
      }
      final pages =
          (await sql.rawQuery('PRAGMA page_count')).single.values.single as int;
      final size =
          (await sql.rawQuery('PRAGMA page_size')).single.values.single as int;
      if (pages * size > maxBytes - _overhead) {
        throw StateError('browserBackupLimit');
      }
      final store = (await sql.query(
        'store_settings',
        columns: ['time_zone'],
        where: 'id=1',
      )).single;
      return (
        bytes: await factory.readDatabaseBytes(access.database.databasePath),
        createdAt: access.clock.milliseconds,
        timeZone: store['time_zone'] as String?,
      );
    });
    final random = Random.secure();
    final salt = List.generate(_saltSize, (_) => random.nextInt(256));
    final cipher = AesGcm.with256bits();
    final box = await cipher.encrypt(
      snapshot.bytes,
      secretKey: await _key(phrase, salt),
    );
    await access.authorizeCurrent();
    if (generation != access.generation ||
        dbGeneration != access.database.generation) {
      throw StateError('browserBackupSessionChanged');
    }
    return (
      bytes:
          (BytesBuilder(copy: false)
                ..add(ascii.encode(_format))
                ..add(salt)
                ..add(box.nonce)
                ..add(box.cipherText)
                ..add(box.mac.bytes))
              .takeBytes(),
      createdAt: snapshot.createdAt,
      timeZone: snapshot.timeZone,
    );
  }

  Future<void> restore(Uint8List input, String phrase) =>
      _restore(input, phrase, beforeSetup: false);

  /// Only an unconfigured workspace can use archive authentication without an
  /// existing owner. The same fresh-store predicate is rechecked under the
  /// database lease immediately before the browser slot is promoted.
  Future<void> restoreBeforeSetup(Uint8List input, String phrase) =>
      _restore(input, phrase, beforeSetup: true);

  Future<void> _restore(
    Uint8List input,
    String phrase, {
    required bool beforeSetup,
  }) async {
    _checkPhrase(phrase);
    final generation = access.database.generation;
    FreshActionProof? claim;
    if (beforeSetup) {
      await access.database.read(OnboardingStore.requireFresh);
    } else {
      await access.authorizeCurrent();
      claim = access.claimFresh('restore');
    }

    Future<void> recheck(DatabaseExecutor sql) async {
      if (generation != access.database.generation) {
        throw StateError('browserBackupSessionChanged');
      }
      if (beforeSetup) {
        await OnboardingStore.requireFresh(sql);
      } else {
        await access.authorize(sql);
        access.requireClaim(claim!, 'restore');
      }
    }

    try {
      final crypto = AesGcm.with256bits();
      final saltAt = _format.length;
      final nonceAt = saltAt + _saltSize;
      final dataAt = nonceAt + _nonceSize;
      final tagAt = input.length - _tagSize;
      if (input.length > maxBytes ||
          input.length <= _overhead ||
          !listEquals(input.sublist(0, saltAt), ascii.encode(_format))) {
        throw const FormatException('browserBackupFormat');
      }
      final bytes = Uint8List.fromList(
        await crypto.decrypt(
          SecretBox(
            Uint8List.sublistView(input, dataAt, tagAt),
            nonce: Uint8List.sublistView(input, nonceAt, dataAt),
            mac: Mac(Uint8List.sublistView(input, tagAt)),
          ),
          secretKey: await _key(
            phrase,
            Uint8List.sublistView(input, saltAt, nonceAt),
          ),
        ),
      );
      await access.database.exclusive((sql) async {
        await recheck(sql);
        final version = await sql.getVersion();
        final catalog = await _catalog(sql);
        final (first, second) = _slots(selectionKey);
        final target = access.database.databasePath == first ? second : first;
        // Only the inactive slot is replaced. Failure leaves the live slot and
        // pointer intact, including if the browser quota is exhausted.
        if (beforeSetup && await factory.databaseExists(target)) {
          throw StateError('browserExistingWorkspace');
        }
        await factory.deleteDatabase(target);
        var switched = false;
        try {
          await factory.writeDatabaseBytes(target, bytes);
          final saved = await factory.readDatabaseBytes(target);
          if (!listEquals(bytes, saved)) throw StateError('browserBackupWrite');
          final staged = await factory.openDatabase(
            target,
            options: OpenDatabaseOptions(
              version: version,
              onConfigure: (db) => db.execute('PRAGMA foreign_keys=ON'),
              onUpgrade: Schema.migrate,
            ),
          );
          try {
            if (await staged.getVersion() != version ||
                await _catalog(staged) != catalog) {
              throw const FormatException('browserBackupSchema');
            }
            await DatabaseValidation.integrity(staged);
            await BackupValidation.validateWeb(staged);
            if (!(await SqliteReportsRepository.reconcileDatabase(
              staged,
            )).consistent) {
              throw const FormatException('backupFinancialIntegrityFailed');
            }
          } finally {
            await staged.close();
          }
          await recheck(sql);
          markOpened(selectionKey, target);
          switched = true;
          reloadBrowserWorkspace();
        } finally {
          if (!switched) await factory.deleteDatabase(target);
        }
      });
    } finally {
      if (claim != null) access.releaseClaim(claim);
    }
  }

  static Future<String> _catalog(Database db) async => jsonEncode(
    await db.rawQuery(
      'SELECT type,name,tbl_name,sql FROM sqlite_master '
      'ORDER BY type COLLATE BINARY,name COLLATE BINARY',
    ),
  );

  static void _checkPhrase(String phrase) {
    if (phrase.length < 12 || phrase.length > 256) {
      throw const FormatException('browserBackupPassphrase');
    }
  }
}
