import 'package:sqflite/sqflite.dart';

import '../../../core/domain/value_types.dart';

/// Canonical stock mutations accept an existing executor. The workflow owns
/// the surrounding transaction and authorization.
abstract interface class InventoryStockPosting {
  bool complete(Map<String, Object?> row);
  Future<Map<String, Object?>> currency(DatabaseExecutor db);
  Future<void> operation(
    DatabaseExecutor db,
    EntityId operation,
    EntityId product,
    String key,
    String hash,
    String kind,
    Map<String, Object?> before, {
    EntityId? receiptId,
    EntityId? reverses,
    EntityId? receiptItem,
    int? recordedAt,
  });
  Future<Map<String, Object?>> product(
    DatabaseExecutor db,
    EntityId id, {
    bool active = true,
  });
  Future<void> stock(
    DatabaseExecutor db,
    EntityId id,
    Map<String, Object?> old,
    int quantity,
    int value, {
    bool? complete,
    int? recordedAt,
  });
}
