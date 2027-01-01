import '../../../data/database/schema.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/database/database_gate.dart';
import '../../management/application/management_service.dart';
import 'photo_encoding.dart';
import 'product_photo_files.dart';

typedef PhotoEdit = ({PreparedPhoto? replacement, bool remove});
typedef PhotoCommit = Future<void> Function(DatabaseExecutor db, EntityId id);

/// Coordinates private immutable files with inventory's existing transaction.
final class ProductPhotoService {
  ProductPhotoService(this.database, this.access, KasirPlatform platform)
    : files = ProductPhotoFiles(database.databasePath, platform),
      _gate = AndroidDatabaseGate(platform, 'backup-work');

  final DatabaseCoordinator database;
  final ManagementService access;
  final ProductPhotoFiles files;
  final TryDatabaseGate _gate;
  final enabled = ValueNotifier(false);
  final _changes = StreamController<String>.broadcast();
  Stream<String> get changes => _changes.stream;
  Timer? _cleanup;

  void initialize(bool value) {
    enabled.value = value;
    scheduleCleanup();
  }

  Future<void> setEnabled(bool value) async {
    await database.transaction((db) async {
      await access.authorize(db);
      await db.update('store_settings', {
        'product_photos_enabled': value ? 1 : 0,
      }, where: 'id=1');
      await access.audit(db, 'product_photos_preference');
    });
    enabled.value = value;
  }

  /// Both inventory and its reference commit together. I/O never runs inside
  /// that SQL transaction and the prior file survives any rejected edit.
  Future<T> withEdit<T>(
    PhotoEdit? edit,
    Future<T> Function(PhotoCommit? commit) action,
  ) async {
    if (edit == null) return action(null);
    final grant = access.generation;
    final generation = database.generation;
    String? changed;
    try {
      return await _gate.run(() async {
        final prepared = edit.replacement;
        final ref = prepared == null
            ? null
            : ProductPhotoRef.create('', prepared);
        await access.authorizeCurrent(
          capability: ManagementCapability.inventory,
        );
        if (!enabled.value ||
            grant != access.generation ||
            generation != database.generation) {
          throw const AppError('productPhotoSaveFailed');
        }
        if (ref != null) {
          try {
            await files.publish(ref, prepared!.jpeg);
          } on Exception {
            throw const AppError('productPhotoSaveFailed');
          }
        }
        return action((db, id) async {
          if (grant != access.generation ||
              generation != database.generation ||
              (await db.query(
                    'store_settings',
                    columns: ['product_photos_enabled'],
                    where: 'id=1',
                  )).single['product_photos_enabled'] !=
                  1) {
            throw const AppError('productPhotoSaveFailed');
          }
          if (database.schemaVersion >= Schema.warehouseManagedVersion &&
              (edit.remove || ref != null)) {
            final prior = await db.query(
              productPhotoTable,
              columns: ['sha256'],
              where: 'product_id=?',
              whereArgs: [id.value],
            );
            if (prior.singleOrNull?['sha256'] != ref?.toRow()['sha256']) {
              await db.update(
                'products',
                {'last_warehouse_managed_at': access.clock.milliseconds},
                where: 'id=?',
                whereArgs: [id.value],
              );
            }
          }
          if (edit.remove || ref != null) {
            await db.delete(
              productPhotoTable,
              where: 'product_id=?',
              whereArgs: [id.value],
            );
          }
          if (ref != null) {
            await db.insert(productPhotoTable, {
              ...ref.toRow(),
              'product_id': id.value,
            });
          }
          changed = id.value;
        }).then((result) {
          if (!_changes.isClosed && changed != null) _changes.add(changed!);
          return result;
        });
      });
    } finally {
      scheduleCleanup();
    }
  }

  void scheduleCleanup() {
    if (_changes.isClosed) return;
    _cleanup?.cancel();
    _cleanup = Timer(const Duration(seconds: 8), () {
      unawaited(_reconcile());
    });
  }

  Future<void> _reconcile() async {
    try {
      if (!await files.root.exists() || _changes.isClosed) return;
      var retry = false;
      final acquired = await _gate.tryRun(() async {
        final active = await database.tryIdle((db) async {
          final rows = await db.query(
            productPhotoTable,
            columns: ['asset_id', 'sha256'],
          );
          return {for (final row in rows) (row['asset_id'], row['sha256'])};
        });
        if (active == null) {
          retry = true;
          return;
        }
        // All writers that can add references hold the work lease. Inventory
        // purge can only remove them, so this snapshot can safely over-retain.
        await files.reconcile(
          (asset, hash) async => active.contains((asset, hash)),
        );
      });
      if (!acquired || retry) scheduleCleanup();
    } on FileSystemException {
      // A later change or startup can retry without affecting the committed edit.
    } on Exception {
      // Failure to establish a trustworthy reference set retains all files.
    } on StateError {
      // The originating application scope may have closed.
    }
  }

  void dispose() {
    if (_changes.isClosed) return;
    _cleanup?.cancel();
    unawaited(_changes.close());
    enabled.dispose();
  }
}
