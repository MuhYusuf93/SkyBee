import '../../../core/domain/value_types.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import '../../cashier_lock/application/cashier_lock_service.dart';
import '../domain/cashier_models.dart';
import 'cashier_store.dart';

final class _LearningEvidence {
  _LearningEvidence(this.id, this.name, this.lastAt, this.interaction);

  final EntityId id;
  final String name;
  Object interaction;
  int lastAt, observations = 1, accepted = 0;
}

/// Pending evidence stays in memory and is discarded across database
/// generations. The only durable write is one conventional product alias.
final class SearchAliasLearning {
  SearchAliasLearning(this._database, this._store);

  final DatabaseCoordinator _database;
  final CashierStore _store;
  final _pending = <String, _LearningEvidence>{};
  int? _generation;

  static final _learnable = RegExp(
    r'^[\p{L}]+(?: [\p{L}]+){0,3}$',
    unicode: true,
  );
  static const _expiry = Duration(hours: 8);
  static const _separation = Duration(seconds: 2);

  bool suggested(String query, CashierProduct product) {
    _synchronize();
    if (product.groupWithAlternatives != null) return false;
    final evidence = _pending[normalizeName(query)];
    return evidence != null &&
        evidence.id == product.id &&
        evidence.name == product.name &&
        evidence.observations >= 2;
  }

  void _synchronize() {
    if (_generation != _database.generation) {
      _pending.clear();
      _generation = _database.generation;
    }
    final now = _store.clock.milliseconds;
    _pending.removeWhere(
      (_, evidence) => now - evidence.lastAt >= _expiry.inMilliseconds,
    );
  }

  Future<void> afterAdd(
    String text,
    CashierProduct product, {
    required int generation,
    required Object interaction,
    required bool acceptedSuggestion,
  }) async {
    if (generation != _database.generation) return;
    final query = normalizeName(text);
    if (query.length < 4 || query.length > 40 || !_learnable.hasMatch(query)) {
      return;
    }
    _synchronize();
    final score = AdaptiveProductQuery(
      query,
    ).score(structuredSize: _database.schemaVersion >= 56);
    await _database
        .transaction(
          (dbTxn) async {
            final proof = await CashierLockService.beginOn(
              dbTxn,
              _store.cashierAccess,
            );
            final found = await dbTxn.rawQuery(
              '''SELECT p.name,p.is_deleted,${score.sql} AS relevance FROM products p
        WHERE p.id=?''',
              [...score.arguments, product.id.value],
            );
            if (found.isEmpty ||
                found.single['is_deleted'] != 0 ||
                found.single['name'] != product.name ||
                found.single['relevance'] != 8) {
              return false;
            }
            if (_database.schemaVersion >= 58 &&
                (await dbTxn.rawQuery(
                  '''
                  SELECT 1 FROM products p
                  JOIN product_groups g ON g.id=p.product_group_id AND g.archived=0
                  JOIN products other ON other.product_group_id=g.id
                    AND other.id<>p.id AND other.is_deleted=0
                  WHERE p.id=? LIMIT 1
                ''',
                  [product.id.value],
                )).isNotEmpty) {
              _pending.remove(query);
              return false;
            }
            if (_database.schemaVersion >= 60 &&
                (await dbTxn.query(
                  'product_group_aliases',
                  columns: ['normalized_alias'],
                  where: 'normalized_alias=?',
                  whereArgs: [query],
                )).isNotEmpty) {
              _pending.remove(query);
              return false;
            }
            final conflicts = await dbTxn.rawQuery(
              '''SELECT 1 FROM products WHERE normalized_name=? OR lower(sku)=?
        OR barcode=? UNION ALL SELECT 1 FROM product_aliases
        WHERE normalized_alias=? LIMIT 1''',
              [query, query, query, query],
            );
            if (conflicts.isNotEmpty) {
              _pending.remove(query);
              return false;
            }
            // Recheck after queued work and before counting an event or writing.
            await CashierLockService.endOn(dbTxn, proof);
            _synchronize();
            final now = _store.clock.milliseconds;
            final evidence = _pending[query];
            if (evidence == null ||
                evidence.id != product.id ||
                evidence.name != product.name) {
              if (_pending.length >= 64) _pending.remove(_pending.keys.first);
              _pending[query] = _LearningEvidence(
                product.id,
                product.name,
                now,
                interaction,
              );
              return false;
            }
            if (identical(evidence.interaction, interaction) ||
                now - evidence.lastAt < _separation.inMilliseconds) {
              return false;
            }
            evidence.interaction = interaction;
            evidence.lastAt = now;
            if (!acceptedSuggestion || evidence.observations < 2) {
              evidence.observations++;
              return false;
            }
            if (evidence.accepted == 0) {
              evidence.accepted = 1;
              return false;
            }
            await dbTxn.insert('product_aliases', {
              'product_id': product.id.value,
              'normalized_alias': query,
            });
            await CashierLockService.endOn(dbTxn, proof);
            return true;
          },
          expectedGeneration: generation,
          inventoryChangedWhen: (saved) => saved,
        )
        .then((saved) {
          if (saved) _pending.remove(query);
        });
  }
}
