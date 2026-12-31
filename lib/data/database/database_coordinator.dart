import 'dart:async';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'schema.dart';
import 'database_gate.dart';
import 'encrypted_database.dart';
import '../../features/store_reset/application/store_reset_recovery.dart';
import 'package:kasir_platform/kasir_platform.dart';

enum DatabaseReplacementReason { restore, reset, replace }

/// Opt-in fixture timings from the same operation. No record contents are
/// captured and normal application builds leave this observer disabled.
typedef DatabaseLeaseTiming = ({
  Duration processWait,
  Duration gateWait,
  Duration held,
  int queuedAhead,
  int generation,
  int revision,
  bool rejectedByReplacement,
});

final class DatabaseReplacement {
  const DatabaseReplacement(
    this.generation,
    this.succeeded, {
    this.reason = DatabaseReplacementReason.restore,
  });
  final DatabaseReplacementReason reason;
  final int generation;
  final bool succeeded;
}

/// Owns one lazy connection and serializes operation lifetimes. Services may
/// coordinate repositories in a single dbTxn; widgets/Providers never get SQL.
/// A future backup/restore must enter [exclusive] instead of copying a live DB.
final class DatabaseCoordinator {
  DatabaseCoordinator({
    required DatabaseFactory factory,
    required String databasePath,
    this.schemaVersion = Schema.version,
    this.gate,
    this.encryption,
    this.closeAfterOperation = false,
    this.singleInstance = false,
    this.onLeaseTiming,
    this.onLeaseBreakdown,
    // ignore: prefer_initializing_formals
  }) : _factory = factory,
       _path = databasePath;
  final DatabaseFactory _factory;
  final String _path;
  final int schemaVersion;
  final DatabaseGate? gate;
  final EncryptedDatabase? encryption;
  final bool closeAfterOperation;
  final bool singleInstance;

  /// Optional synthetic-fixture telemetry for queue and ownership duration.
  /// This receives no database content or operation arguments.
  final void Function(Duration wait, Duration held)? onLeaseTiming;
  final void Function(DatabaseLeaseTiming)? onLeaseBreakdown;
  bool _bootstrapped = false;
  String get databasePath => _path;
  Database? _database;
  Future<void> _tail = Future.value();
  bool _closed = false;
  int _operations = 0;
  final _commits = StreamController<int>.broadcast();
  int _revision = 0;
  int _generation = 0;
  int get generation => _generation;
  final _replacements = StreamController<DatabaseReplacement>.broadcast();
  final _inventoryChanges = StreamController<int>.broadcast();
  final _supplierChanges = StreamController<int>.broadcast();
  Stream<int> get inventoryChanges => _inventoryChanges.stream;

  /// Financial/visit writers opt in after commit. Draft keystrokes must not
  /// trigger a full supplier reminder reconciliation.
  Stream<int> get supplierChanges => _supplierChanges.stream;
  Stream<DatabaseReplacement> get replacements => _replacements.stream;
  int get revision => _revision;

  /// Route-scoped readers invalidate mutable cursor sessions after a successful
  /// dbTxn. Rollbacks emit nothing; no feature state lives in this coordinator.
  Stream<int> get commits => _commits.stream;

  /// A manual acceptance fixture and its headless worker must select the same
  /// fresh sandbox DB. The override is compile-time and entirely ignored by an
  /// ordinary build; existing sandbox/operational files are never reset.
  static const androidDatabaseName =
      bool.fromEnvironment('KASIR_INTEGRATION_TEST')
      ? String.fromEnvironment(
          'KASIR_FIXTURE_DATABASE',
          defaultValue: 'kasir_app.db',
        )
      : 'kasir_app.db';

  static Future<DatabaseCoordinator> android({
    bool headless = false,
    String databaseName = androidDatabaseName,
    void Function(Duration wait, Duration held)? onLeaseTiming,
    void Function(DatabaseLeaseTiming)? onLeaseBreakdown,
  }) async {
    // Retained integration packages can contain old periodic work. Domain-only
    // campaigns must not let that work open/migrate their legacy default DB.
    // Named test fixtures use their own explicit factory and remain available.
    if (const bool.fromEnvironment('KASIR_INTEGRATION_TEST') &&
        const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') &&
        databaseName == 'kasir_app.db') {
      throw StateError('retainedFixtureDatabaseDisabled');
    }
    if (databaseName != 'kasir_app.db' &&
        (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
            !RegExp(
              r'^m5_(?:worker|acceptance)_[0-9]{1,20}\.db$',
            ).hasMatch(databaseName))) {
      throw StateError('fixtureDatabaseNotAllowed');
    }
    final location = path.join(await getDatabasesPath(), databaseName);
    return DatabaseCoordinator(
      factory: databaseFactory,
      databasePath: location,
      gate: const AndroidDatabaseGate(),
      encryption: EncryptedDatabase(
        location,
        afterKeySelection: StoreResetRecovery(
          location,
          const KasirPlatform(),
        ).complete,
        keyName: databaseName == 'kasir_app.db'
            ? 'database-v1'
            : 'fixture-${databaseName.replaceAll('.', '-')}',
      ),
      closeAfterOperation: headless,
      onLeaseTiming: const bool.fromEnvironment('KASIR_INTEGRATION_TEST')
          ? onLeaseTiming
          : null,
      onLeaseBreakdown: const bool.fromEnvironment('KASIR_INTEGRATION_TEST')
          ? onLeaseBreakdown
          : null,
    );
  }

  Future<T> _serialize<T>(
    Future<T> Function() action, {
    bool acceptReplacement = false,
    int? generation,
    void Function()? onLeaseAcquired,
  }) {
    final expectedGeneration = generation ?? _generation;
    final observe = onLeaseBreakdown;
    final timing = onLeaseTiming == null && observe == null
        ? null
        : (Stopwatch()..start());
    final queuedAhead = _operations;
    var processWait = Duration.zero;
    Future<T> perform() async {
      final queued = timing?.elapsed;
      final rejected = !acceptReplacement && expectedGeneration != _generation;
      if (rejected) {
        if (observe != null) {
          observe((
            processWait: processWait,
            gateWait: queued! - processWait,
            held: Duration.zero,
            queuedAhead: queuedAhead,
            generation: _generation,
            revision: _revision,
            rejectedByReplacement: true,
          ));
        }
        throw StateError('databaseReplacedRetry');
      }
      try {
        onLeaseAcquired?.call();
        return await action();
      } finally {
        if (closeAfterOperation) {
          await _database?.close();
          _database = null;
        }
        if (queued != null) {
          final held = timing!.elapsed - queued;
          onLeaseTiming?.call(queued, held);
          observe?.call((
            processWait: processWait,
            gateWait: queued - processWait,
            held: held,
            queuedAhead: queuedAhead,
            generation: _generation,
            revision: _revision,
            rejectedByReplacement: false,
          ));
        }
      }
    }

    _operations++;
    final result = _tail
        .then((_) {
          if (observe != null) processWait = timing!.elapsed;
          return gate == null ? perform() : gate!.run(perform);
        })
        .whenComplete(() => _operations--);
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  /// Let already queued work finish and enqueue its immediate follow-up
  /// before a background reader takes its next lease. Snapshot the FIFO once
  /// so sustained foreground work cannot keep the reader out indefinitely.
  Future<void> allowQueuedContinuations() async {
    if (_operations == 0) return;
    await _tail;
    await Future<void>(() {});
  }

  Future<Database> _open() async {
    if (_closed) throw StateError('Database sudah ditutup.');
    if (!_bootstrapped && encryption != null) {
      await encryption!.bootstrap();
      _bootstrapped = true;
    }
    if (_database != null) return _database!;
    final options = OpenDatabaseOptions(
      version: schemaVersion,
      singleInstance: singleInstance,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        // Android SQLiteDatabase rejects result-producing PRAGMAs via
        // execute(), even when assignment syntax is used.
        await db.rawQuery('PRAGMA busy_timeout = 5000');
      },
      onCreate: (db, version) => Schema.migrate(db, 0, version),
      onUpgrade: Schema.migrate,
      onOpen: (db) async =>
          Schema.verifyReleaseLineage(db, await db.getVersion()),
      onDowngrade: (db, oldVersion, newVersion) async {
        throw StateError('Downgrade skema ditolak agar data tetap aman.');
      },
    );
    return _database =
        await (encryption?.open(options) ??
            _factory.openDatabase(_path, options: options));
  }

  /// Do not nest coordinator calls inside the callback: use its db/dbTxn.
  Future<T> read<T>(Future<T> Function(Database db) operation) =>
      _serialize(() async => operation(await _open()));

  /// Retain the same process/file lease across an unopened-file preflight,
  /// migration and verification. Releasing it between those steps lets a
  /// headless worker migrate/write before the foreground proof is complete.
  /// Callbacks must not re-enter this coordinator or acquire its gate again.
  Future<T> openWithPreflight<T>({
    required Future<void> Function() beforeOpen,
    required Future<T> Function(Database db) afterOpen,
  }) => _serialize(() async {
    if (_closed || _database != null || _bootstrapped) {
      throw StateError('databasePreflightRequiresUnopened');
    }
    await beforeOpen();
    return afterOpen(await _open());
  });

  /// Errors rollback all SQL in the callback; no device/network work inside.
  Future<T> transaction<T>(
    Future<T> Function(Transaction dbTxn) operation, {
    bool inventoryChanged = false,
    bool Function(T result)? inventoryChangedWhen,
    bool supplierChanged = false,
    int? expectedGeneration,
    void Function()? onLeaseAcquired,
  }) => _serialize(
    () async {
      final result = await (await _open()).transaction(operation);
      _commits.add(++_revision);
      if (inventoryChanged || (inventoryChangedWhen?.call(result) ?? false)) {
        _inventoryChanges.add(_revision);
      }
      if (supplierChanged) _supplierChanges.add(_revision);
      return result;
    },
    generation: expectedGeneration,
    onLeaseAcquired: onLeaseAcquired,
  );

  /// Gates ordinary readers/writers, including queued operations, for future
  /// maintenance. This is a boundary, not a backup implementation.
  Future<T> exclusive<T>(Future<T> Function(Database db) operation) =>
      read(operation);

  /// Space maintenance must not queue behind checkout or wait for a worker's
  /// file lease. It shares the exact process/file gate, without replacement or
  /// generation events: compacting is not restoring a different database.
  Future<T?> tryIdle<T>(Future<T> Function(Database db) operation) async {
    if (_closed ||
        _operations != 0 ||
        (gate != null && gate is! TryDatabaseGate)) {
      return null;
    }
    _operations++;
    T? value;
    Future<void> perform() async {
      try {
        value = await operation(await _open());
      } finally {
        if (closeAfterOperation) {
          await _database?.close();
          _database = null;
        }
      }
    }

    final result = gate == null
        ? perform()
        : (gate as TryDatabaseGate).tryRun(perform);
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    try {
      await result;
      return value;
    } finally {
      _operations--;
    }
  }

  /// Maintenance owns the gate after closing the live connection. The callback
  /// must use private staging connections and must not re-enter this coordinator.
  Future<T> maintenance<T>(
    Future<T> Function(String path) operation, {
    DatabaseReplacementReason reason = DatabaseReplacementReason.restore,
  }) => _serialize(() async {
    await _database?.close();
    _database = null;
    var success = false;
    try {
      final result = await operation(_path);
      success = true;
      return result;
    } finally {
      _bootstrapped = false;
      _generation++;
      _commits.add(++_revision);
      _replacements.add(
        DatabaseReplacement(_generation, success, reason: reason),
      );
    }
  });

  /// Drain in-flight work then close. Subsequent operations are rejected.
  Future<void> close() => _serialize(() async {
    _closed = true;
    await _database?.close();
    _database = null;
    unawaited(_commits.close());
    unawaited(_replacements.close());
    unawaited(_inventoryChanges.close());
    unawaited(_supplierChanges.close());
  }, acceptReplacement: true);
}
