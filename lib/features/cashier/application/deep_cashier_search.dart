import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/repositories/deep_catalog_query.dart';
import '../../../data/repositories/deep_catalog_stages.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import '../../../data/repositories/product_selection_queries.dart';
import '../../../data/repositories/query_support.dart';
import '../../catalog/domain/deep_search.dart';
import '../../cashier_lock/application/cashier_lock_service.dart';
import '../domain/cashier_models.dart';
import 'product_popularity_store.dart';
import 'product_search_queries.dart';
import 'product_search_service.dart';
import 'cashier_search_trace.dart';

typedef DeepCashierCursor = ({
  String request,
  int generation,
  int catalogue,
  int filter,
  String day,
  int eligibility,
  int cacheRevision,
  int receipts,
  int quantity,
  int rank,
  int hint,
  String name,
  EntityId id,
  int authorization,
});

extension DeepCashierSearch on ProductSearchService {
  bool get stagedSearchAvailable => DeepCatalogStages.enabled(database);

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
    bool? useStages,
    void Function()? onSearchSql,
  }) async {
    final query = DeepCatalogQuery(
      request,
      groupAliases: database.schemaVersion >= 60,
      unitContext: database.schemaVersion >= 68 ? UnitSearchContext.sale : null,
    );
    final canUseIndexedPage = query.indexedStrongMatches() != null;
    // Two-word Global replacement can occupy one lease for several seconds
    // on the largest ARM32 catalogues. Keep the ordinary two-word path on
    // smaller catalogues, including the accepted 10,000-SKU workload.
    if (after == null &&
        query.supportsStagedPage &&
        await _stageCatalogue(
          canUseIndexedPage ? 8192 : 40000,
          requireCurrent,
          useStages,
        )) {
      if (canUseIndexedPage) {
        final fast = await _readDeepPage(
          request,
          pageSize: pageSize,
          requireCurrent: requireCurrent,
          indexedOnly: true,
        );
        if (fast != null) return fast;
      }
      final stages = DeepCatalogStages(
        database,
        query,
        (db) => _stageGuard(db, requireCurrent),
        batchSize: 4096,
      );
      const maximumCandidates = 512;
      const typoBatchSize = 240;
      final candidates = <String, int>{};
      final globalShortlist = <String>[];

      Future<void> collectRanks(
        Database db,
        SqlQuery matches,
        int limit,
      ) async {
        onSearchSql?.call();
        final rows = await db.rawQuery(
          '${matches.sql} SELECT id,deep_relevance FROM deep_matches LIMIT ?',
          [...matches.arguments, limit],
        );
        for (final row in rows) {
          final id = row['id'] as String;
          final rank = row['deep_relevance'] as int;
          final previous = candidates[id];
          if (previous == null || rank < previous) candidates[id] = rank;
        }
      }

      Future<bool> collectStrong(Database db, DeepRange range) async {
        await collectRanks(
          db,
          query.matches(
            range: range,
            includeWeakMatches: false,
            stagedRanks: true,
          ),
          maximumCandidates + 1 - candidates.length,
        );
        return candidates.length <= maximumCandidates;
      }

      // Strong tiers cover every eligible product. For two-word searches,
      // gather the same global typo prefix in primary-key range order so the
      // shortlist itself cannot keep all foreground work in one long queue.
      if (canUseIndexedPage) {
        await stages.visit((db, range, shortlist) async {
          if (globalShortlist.isEmpty) globalShortlist.addAll(shortlist);
          return collectStrong(db, range);
        });
      } else {
        await stages.visitRanges((db, range) async {
          await stages.extendShortlist(db, range, globalShortlist);
          return collectStrong(db, range);
        });
      }
      for (
        var start = 0;
        start < globalShortlist.length &&
            candidates.length <= maximumCandidates;
        start += typoBatchSize
      ) {
        final batch = globalShortlist.skip(start).take(typoBatchSize).toList();
        final shortlisted = DeepCatalogQuery(
          request,
          groupAliases: true,
          unitContext: database.schemaVersion >= 68
              ? UnitSearchContext.sale
              : null,
          allowedProducts: SqlQuery('SELECT value AS id FROM json_each(?)', [
            jsonEncode(batch),
          ]),
        );
        await database.allowQueuedContinuations();
        await stages.read(
          (db, _) => collectRanks(
            db,
            shortlisted.matches(frozenShortlist: batch, stagedRanks: true),
            batch.length,
          ),
        );
      }
      if (candidates.length <= maximumCandidates) {
        // Saleability, pagination and product facts all use the same final
        // lease. Inventory changes do not invalidate the staged lexical rank.
        final result = await stages.read(
          (db, _) => _readDeepPageOn(
            db,
            request,
            pageSize: pageSize,
            requireCurrent: requireCurrent,
            staged: SqlQuery(
              r'''WITH deep_matches AS (
            SELECT p.*,json_extract(j.value,'$[1]') AS deep_relevance,0 AS deep_hint
            FROM json_each(?) j JOIN products p ON p.id=json_extract(j.value,'$[0]')
          )''',
              [
                jsonEncode([
                  for (final row in candidates.entries) [row.key, row.value],
                ]),
              ],
            ),
          ),
        );
        return result!;
      }
    }
    return (await _readDeepPage(
      request,
      after: after,
      pageSize: pageSize,
      requireCurrent: requireCurrent,
    ))!;
  }

  Future<bool> _stageCatalogue(
    int minimum,
    void Function()? requireCurrent,
    bool? useStages,
  ) async {
    if (database.schemaVersion < 61 || !(useStages ?? stagedSearchAvailable)) {
      return false;
    }
    return database.read((db) {
      requireCurrent?.call();
      return DeepCatalogStages.hasCatalogue(
        db,
        useStages == true ? 1 : minimum,
      );
    });
  }

  Future<String> _stageGuard(
    Database db,
    void Function()? requireCurrent, {
    bool selection = false,
  }) async {
    requireCurrent?.call();
    final proof = await CashierLockService.beginOn(db, store.cashierAccess);
    final context = await DeepCatalogStages.context(db);
    final day = store.clock.today(context.zone).iso;
    await CashierLockService.endOn(db, proof);
    requireCurrent?.call();
    return '${database.generation}:${proof.generation}:$day:${context.zone}:'
        '${context.membership}:${selection ? context.filter : 0}';
  }

  Future<Map<CatalogFacet, CatalogFacetPage>?> deepAutomaticFacets(
    DeepSearchRequest request, {
    required void Function() requireCurrent,
    void Function()? onSql,
  }) async {
    if (request.groupId != null ||
        request.facets.isNotEmpty ||
        !await _stageCatalogue(18000, requireCurrent, null)) {
      return null;
    }
    return DeepCatalogStages(
      database,
      DeepCatalogQuery(
        request,
        groupAliases: true,
        unitContext: database.schemaVersion >= 68
            ? UnitSearchContext.sale
            : null,
      ),
      (db) async {
        await _validateDeep(db, request);
        return _stageGuard(
          db,
          requireCurrent,
          selection: request.selection.active,
        );
      },
      batchSize: 2048,
    ).facets(CatalogFacet.values, onSql: onSql);
  }

  Future<Page<CashierProduct, DeepCashierCursor>?> _readDeepPage(
    DeepSearchRequest request, {
    DeepCashierCursor? after,
    required int pageSize,
    void Function()? requireCurrent,
    bool indexedOnly = false,
  }) => database.read(
    (db) => _readDeepPageOn(
      db,
      request,
      after: after,
      pageSize: pageSize,
      requireCurrent: requireCurrent,
      indexedOnly: indexedOnly,
    ),
  );

  Future<Page<CashierProduct, DeepCashierCursor>?> _readDeepPageOn(
    Database db,
    DeepSearchRequest request, {
    DeepCashierCursor? after,
    required int pageSize,
    void Function()? requireCurrent,
    bool indexedOnly = false,
    SqlQuery? staged,
  }) async {
    validatePageSize(pageSize);
    requireCurrent?.call();
    CashierSearchTrace.mark('deep.lease');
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
    final cacheRevision = ProductPopularityStore.ranksManualQuery(request.query)
        ? await ProductPopularityStore.readRevision(
            db,
            store.clock.milliseconds,
            versions['sale_epoch'] as int,
          )
        : 0;
    final popular = cacheRevision != 0;
    if (after != null &&
        (after.request != scope ||
            after.generation != generation ||
            after.catalogue != catalogue ||
            after.filter != filter ||
            after.day != day ||
            after.cacheRevision != cacheRevision ||
            after.authorization != authorization)) {
      throw const AppError('m3DraftChanged');
    }
    final query = DeepCatalogQuery(
      request,
      groupAliases: database.schemaVersion >= 60,
      unitContext: database.schemaVersion >= 68 ? UnitSearchContext.sale : null,
    );
    final orders = [
      'eligible',
      if (popular) ...['code_tier', '-receipts', '-net_quantity'],
      'deep_relevance',
      'hint',
      'normalized_name COLLATE BINARY',
      'id COLLATE BINARY',
    ];
    final order = orders.join(',');
    final bounds = List.filled(orders.length, '?').join(',');
    Future<List<Map<String, Object?>>> readPage(SqlQuery matches) async {
      requireCurrent?.call();
      CashierSearchTrace.mark('deep.sql.start');
      final rows = await db.rawQuery(
        '''
        ${matches.sql}, deep_ordered AS (
          SELECT p.id,p.normalized_name,p.deep_relevance,
            COALESCE(p.deep_hint,999) AS hint,
            CASE WHEN ${saleableProductPredicate(database.schemaVersion >= 47)}
              THEN 0 ELSE 1 END AS eligible
            ${popular ? """, CASE WHEN p.deep_relevance=0 THEN 0 ELSE 1 END AS code_tier,
            COALESCE(stats.receipts,0) AS receipts,
            COALESCE(stats.net_quantity,0) AS net_quantity""" : ''}
          FROM deep_matches p
          ${popular ? 'LEFT JOIN cashier_product_popularity stats ON stats.product_id=p.id' : ''}
        )
        SELECT * FROM deep_ordered
        ${after == null ? '' : 'WHERE ($order)>($bounds)'}
        ORDER BY $order LIMIT ?
      ''',
        [
          ...matches.arguments,
          day,
          day,
          day,
          if (after != null) ...[
            after.eligibility,
            if (popular) ...[
              after.rank == 0 ? 0 : 1,
              -after.receipts,
              -after.quantity,
            ],
            after.rank,
            after.hint,
            after.name,
            after.id.value,
          ],
          pageSize + 1,
        ],
      );
      CashierSearchTrace.mark('deep.sql.end');
      return rows;
    }

    final indexed = popular ? null : query.indexedStrongMatches();
    final strong = indexed == null || staged != null
        ? null
        : await readPage(indexed);
    // Every remaining tier ranks below the indexed rows in the same stock
    // bucket. The extra eligible row also proves the continuation exists.
    final completeIndexed =
        strong != null &&
        strong.length > pageSize &&
        strong.last['eligible'] == 0;
    if (indexedOnly && !completeIndexed) return null;
    final rows = completeIndexed
        ? strong
        : await readPage(staged ?? query.matches(materializeRanking: true));
    requireCurrent?.call();
    final selected = rows.take(pageSize);
    final items = await store.publicProductPage(
      db,
      [for (final row in selected) EntityId(row['id'] as String)],
      today: day,
      schema: database.schemaVersion,
      includeSaleUnits: true,
    );
    CashierSearchTrace.mark('deep.project.end');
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
              cacheRevision: cacheRevision,
              receipts: last['receipts'] as int? ?? 0,
              quantity: last['net_quantity'] as int? ?? 0,
              rank: last['deep_relevance'] as int,
              hint: last['hint'] as int,
              name: last['normalized_name'] as String,
              id: EntityId(last['id'] as String),
              authorization: authorization,
            ),
    );
  }

  Future<CatalogFacetPage> deepFacet(
    DeepSearchRequest request,
    CatalogFacet facet, {
    String prefix = '',
    int limit = 24,
    CatalogFacetCursor? after,
    void Function()? requireCurrent,
    bool? useStages,
    void Function()? onSearchSql,
  }) async {
    validatePageSize(limit);
    if (request.groupId == null &&
        await _stageCatalogue(18000, requireCurrent, useStages)) {
      final pages =
          await DeepCatalogStages(
            database,
            DeepCatalogQuery(
              request,
              groupAliases: true,
              unitContext: database.schemaVersion >= 68
                  ? UnitSearchContext.sale
                  : null,
            ),
            (db) async {
              await _validateDeep(db, request);
              return _stageGuard(
                db,
                requireCurrent,
                selection: request.selection.active,
              );
            },
            batchSize: 2048,
          ).facets(
            [facet],
            prefix: prefix,
            limit: limit,
            after: after,
            onSql: onSearchSql,
          );
      return pages[facet]!;
    }
    return database.read((db) async {
      requireCurrent?.call();
      CashierSearchTrace.mark('facet.lease');
      final proof = await CashierLockService.beginOn(db, store.cashierAccess);
      await _validateDeep(db, request);
      final versions = await ProductPopularityStore.versions(db);
      final catalogue = versions['catalogue_epoch'];
      final filter = await selectionEpochOn(db, database.schemaVersion);
      final settings = await store.settings(db);
      final zone = settings['time_zone'] as String;
      final day = store.clock.today(zone).iso;
      requireCurrent?.call();
      onSearchSql?.call();
      CashierSearchTrace.mark('facet.sql.start');
      final page =
          await DeepCatalogQuery(
            request,
            groupAliases: database.schemaVersion >= 60,
            unitContext: database.schemaVersion >= 68
                ? UnitSearchContext.sale
                : null,
          ).readFacet(
            db,
            facet,
            prefix: prefix,
            limit: limit,
            after: after,
            scope:
                '${database.generation}:${proof.generation}:$zone:$day:$catalogue:$filter',
          );
      CashierSearchTrace.mark('facet.sql.end');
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
