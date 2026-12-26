import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../data/database/database_coordinator.dart';
import '../../management/application/management_service.dart';

/// Owns inventory operation permissions and transaction entry. Domain
/// services pass the acquired executor to posting code in the same transaction.
final class InventoryTransactions {
  const InventoryTransactions(this.database, this.access);

  final DatabaseCoordinator database;
  final ManagementService access;

  /// Saving a draft does not invalidate catalog and stock queries.
  Future<T> writeDraft<T>(
    Future<T> Function(Transaction dbTxn) operation, {
    void Function()? requireIntent,
  }) => write(operation, inventoryChanged: false, requireIntent: requireIntent);

  Future<T> write<T>(
    Future<T> Function(Transaction dbTxn) operation, {
    bool inventoryChanged = true,
    ManagementCapability capability = ManagementCapability.inventory,
    void Function()? requireIntent,
  }) {
    final generation = access.generation;
    return database
        .transaction((dbTxn) async {
          await access.authorize(dbTxn, capability: capability);
          if (access.generation != generation) {
            throw const AppError('m53SupplierAccessChanged');
          }
          // Input cancellation supplements the persisted role proof; a stale route
          // cannot publish or commit a draft merely because a lookup finished late.
          requireIntent?.call();
          final result = await operation(dbTxn);
          await access.authorize(dbTxn, capability: capability);
          if (access.generation != generation) {
            throw const AppError('m53SupplierAccessChanged');
          }
          requireIntent?.call();
          access.touch();
          return result;
        }, inventoryChanged: inventoryChanged)
        .onError<DatabaseException>((error, stack) {
          if (error.toString().contains('products_group_combination')) {
            throw const AppError('m581DuplicateCombination');
          }
          if (error.toString().contains('m54StockReservedForSupplier')) {
            throw const AppError('m54StockReservedForSupplier');
          }
          Error.throwWithStackTrace(error, stack);
        });
  }

  /// A capability checked before queueing can expire while waiting for SQL.
  /// Recheck at execution and after IO so protected values never escape a
  /// revoked session, even if the route's visibility guard has already closed.
  Future<T> read<T>(
    Future<T> Function(Database db) operation, {
    ManagementCapability capability = ManagementCapability.inventory,
  }) {
    access.requireAccess(capability: capability);
    return database.read((db) async {
      await access.authorize(db, capability: capability);
      final value = await operation(db);
      await access.authorize(db, capability: capability);
      return value;
    });
  }
}
