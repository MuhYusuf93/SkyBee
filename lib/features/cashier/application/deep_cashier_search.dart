import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/repositories/deep_catalog_query.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import '../../../data/repositories/product_selection_queries.dart';
import '../../../data/repositories/query_support.dart';
import '../../catalog/domain/deep_search.dart';
import '../../cashier_lock/application/cashier_lock_service.dart';
import '../domain/cashier_models.dart';
import 'product_popularity_store.dart';
import 'product_search_queries.dart';
import 'product_search_service.dart';

typedef DeepCashierCursor = ({
  String request,
  int generation,
  int catalogue,
  int filter,
  String day,
  int eligibility,
  int rank,
  int hint,
  String name,
  EntityId id,
  int authorization,
});

extension DeepCashierSearch on ProductSearchService {
  /// Whether this query may omit typo matches due to its candidate budget.
  bool hasBoundedDeepTypos(DeepSearchRequest request) =>
      AdaptiveProductQuery(
        request.query,
      ).typoCandidates('deep_eligible', request.typoBudget) !=
      null;

  Future<Page<CashierProduct, DeepCashierCursor>> deepPage(
    DeepSearchRequest request, {
    DeepCashierCursor? after,
    int pageSize = 24,
    void Function()? requireCurrent,
  }) {
    validatePageSize(pageSize);
    return database.read((db) async {
      requireCurrent?.call();
      final proof = await CashierLockService.beginOn(db, store.cashierAccess);
      await _validateDeep(db, request);
      final versions = await ProductPopularityStore.versions(db);
      final catalogue = versions['catalogue_epoch'] as int;
      final filter = await selectionEpochOn(db, database.schemaVersion);
      final generation = database.generation;
      final authorization = proof.generation;
      final scope = request.fingerprint;
      final settings = await store.settings(db);
      final zone = settings['time_zone'] as String;
      final day = store.clock.today(zone).iso;
      if (after != null &&
          (after.request != scope ||
              after.generation != generation ||
              after.catalogue != catalogue ||
              after.filter != filter ||
              after.day != day ||
              after.authorization != authorization)) {
        throw const AppError('m3DraftChanged');
      }
      final query = DeepCatalogQuery(
        request,
        groupAliases: database.schemaVersion >= 60,
      );
      const order =
          'eligible,deep_relevance,hint,normalized_name COLLATE BINARY,id COLLATE BINARY';
      Future<List<Map<String, Object?>>> readPage(SqlQuery matches) {
        requireCurrent?.call();
        return db.rawQuery(
          '''
        ${matches.sql}, deep_ordered AS (
          SELECT p.id,p.normalized_name,p.deep_relevance,
            COALESCE(p.deep_hint,999) AS hint,
            CASE WHEN ${saleableProductPredicate(database.schemaVersion >= 47)}
              THEN 0 ELSE 1 END AS eligible
          FROM deep_matches p
        )
        SELECT * FROM deep_ordered
        ${after == null ? '' : 'WHERE ($order)>(?,?,?,?,?)'}
        ORDER BY $order LIMIT ?
      ''',
          [
            ...matches.arguments,
            day,
            day,
            if (after != null) ...[
              after.eligibility,
              after.rank,
              after.hint,
              after.name,
              after.id.value,
            ],
            pageSize + 1,
          ],
        );
      }

      final indexed = query.indexedStrongMatches();
      final strong = indexed == null ? null : await readPage(indexed);
      // Every remaining tier ranks below the indexed rows in the same stock
      // bucket. The extra eligible row also proves the continuation exists.
      final rows =
          strong != null &&
              strong.length > pageSize &&
              strong.last['eligible'] == 0
          ? strong
          : await readPage(query.matches(materializeRanking: true));
      requireCurrent?.call();
      final selected = rows.take(pageSize);
      final items = await store.publicProductPage(
        db,
        [for (final row in selected) EntityId(row['id'] as String)],
        today: day,
        schema: database.schemaVersion,
      );
      if (store.clock.today(zone).iso != day) {
        throw const AppError('m3DraftChanged');
      }
      await CashierLockService.endOn(db, proof);
      final last = selected.lastOrNull;
      return Page(
        items: items,
        nextCursor: rows.length <= pageSize || last == null
            ? null
            : (
                request: scope,
                generation: generation,
                catalogue: catalogue,
                filter: filter,
                day: day,
                eligibility: last['eligible'] as int,
                rank: last['deep_relevance'] as int,
                hint: last['hint'] as int,
                name: last['normalized_name'] as String,
                id: EntityId(last['id'] as String),
                authorization: authorization,
              ),
      );
    });
  }

  Future<CatalogFacetPage> deepFacet(
    DeepSearchRequest request,
    CatalogFacet facet, {
    String prefix = '',
    int limit = 24,
    CatalogFacetCursor? after,
    void Function()? requireCurrent,
  }) {
    validatePageSize(limit);
    return database.read((db) async {
      requireCurrent?.call();
      final proof = await CashierLockService.beginOn(db, store.cashierAccess);
      await _validateDeep(db, request);
      final versions = await ProductPopularityStore.versions(db);
      final catalogue = versions['catalogue_epoch'];
      final filter = await selectionEpochOn(db, database.schemaVersion);
      final settings = await store.settings(db);
      final zone = settings['time_zone'] as String;
      final day = store.clock.today(zone).iso;
      requireCurrent?.call();
      final page =
          await DeepCatalogQuery(
            request,
            groupAliases: database.schemaVersion >= 60,
          ).readFacet(
            db,
            facet,
            prefix: prefix,
            limit: limit,
            after: after,
            scope:
                '${database.generation}:${proof.generation}:$zone:$day:$catalogue:$filter',
          );
      await CashierLockService.endOn(db, proof);
      return page;
    });
  }

  Future<void> _validateDeep(
    DatabaseExecutor db,
    DeepSearchRequest request,
  ) async {
    if (database.schemaVersion < 58) {
      throw const AppError('selectionUnavailable');
    }
    await validateSelectionOn(db, request.selection, database.schemaVersion);
    if (request.groupId case final group?) {
      final active = await db.query(
        'product_groups',
        columns: ['id'],
        where: 'id=? AND archived=0',
        whereArgs: [group.value],
      );
      if (active.isEmpty) throw const AppError('m581GroupUnavailable');
    }
  }
}
