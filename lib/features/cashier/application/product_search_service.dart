import 'dart:async';
import 'package:sqflite/sqflite.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/pagination/page.dart';
import '../../../data/database/database_coordinator.dart';
import '../../attendance/domain/work_attendance.dart';
import '../../../data/repositories/keyset_queries.dart';
import '../domain/cashier_models.dart';
import '../domain/product_search_page.dart';
import '../../cashier_lock/application/cashier_lock_service.dart';
import 'cashier_store.dart';
import 'cashier_search_trace.dart';
import 'product_popularity_store.dart';
import 'product_search_queries.dart';
import 'search_alias_learning.dart';
import '../../../data/repositories/product_code_resolver.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import '../../../core/domain/product_label_code.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../../data/repositories/product_selection_queries.dart';
export '../../catalog/domain/product_selection_filter.dart';

/// Actual ranked search query; token filtering is indexed, while GROUP BY/
/// ranking still has work proportional to its candidates. No O(1) promise.
SqlQuery rankedProductSearchQuery(String text) {
  final query = normalizeName(text), end = prefixEnd(normalizeName(text));
  final labelId = ProductLabelCode.productId(text.trim());
  return SqlQuery(
    '''WITH candidates AS (
        SELECT id AS product_id,0 AS priority FROM products WHERE is_deleted=0 AND barcode=?
        UNION ALL SELECT id,0 FROM products WHERE is_deleted=0 AND sku=?
        ${labelId == null ? '' : 'UNION ALL SELECT id,0 FROM products WHERE is_deleted=0 AND id=?'}
        UNION ALL SELECT id,1 FROM products WHERE is_deleted=0 AND normalized_name=?
        UNION ALL SELECT product_id,priority FROM cashier_search_terms
        WHERE term COLLATE BINARY>=? ${end == null ? '' : 'AND term COLLATE BINARY<?'})
        SELECT p.id,MIN(c.priority) AS rank FROM candidates c JOIN products p ON p.id=c.product_id
        WHERE p.is_deleted=0 GROUP BY p.id ORDER BY rank,p.normalized_name COLLATE BINARY,p.id COLLATE BINARY LIMIT 16''',
    [
      text.trim(),
      text.trim(),
      if (labelId != null) labelId.value,
      query,
      query,
      ?end,
    ],
  );
}

abstract interface class ProductSearch {
  Future<List<CashierProduct>> suggest(String text);
  Future<CashierProduct> scan(String code);
}

abstract interface class PagedProductSearch implements ProductSearch {
  Stream<void> get invalidations;
  Future<ProductSearchPage> page(
    String text, {
    ProductSearchOrder order = ProductSearchOrder.frequent,
    ProductSearchCursor? after,
    int pageSize = 16,
    ProductSelectionFilter filter = ProductSelectionFilter.none,
  });
}

/// Portable BINARY token-prefix index: no whole catalog in a Provider and no
/// substring LIKE claim. Dirty trigger queue survives restart/master edits.
final class ProductSearchService implements PagedProductSearch {
  ProductSearchService(this.database, this.store, {this.testStage});
  final DatabaseCoordinator database;
  final CashierStore store;
  late final aliasLearning = SearchAliasLearning(database, store);

  /// Deterministic cache-fault injection for newly owned fixtures only.
  final Future<void> Function(String stage)? testStage;
  @override
  late final Stream<void> invalidations = Stream<void>.multi((sink) {
    final subscriptions = <StreamSubscription<dynamic>>[
      database.inventoryChanges.listen((_) => sink.add(null)),
      database.replacements.listen((_) => sink.add(null)),
      if (store.cashierAccess != null)
        store.cashierAccess!.changes.listen((_) => sink.add(null)),
    ];
    sink.onCancel = () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    };
  }, isBroadcast: true);
  bool? fts5Available;
  Future<bool> checkFts5() => database.read((db) async {
    if (fts5Available != null) return fts5Available!;
    try {
      await db.execute(
        'CREATE VIRTUAL TABLE temp.cashier_fts_probe USING fts5(term)',
      );
      await db.execute('DROP TABLE temp.cashier_fts_probe');
      return fts5Available = true;
    } on DatabaseException {
      return fts5Available = false;
    }
  });
  Future<List<Map<String, Object?>>> _exact(DatabaseExecutor db, String code) =>
      ProductCodeResolver.lookup(
        db,
        code,
        includeArchived: false,
        includeUnits: database.schemaVersion >= 68,
      );
  @override
  Future<CashierProduct> scan(String code) => database.read((db) async {
    final proof = await CashierLockService.beginOn(db, store.cashierAccess);
    final value = code.trim();
    if (attendanceCardToken.hasMatch(value)) {
      throw const AppError('attendanceCardUseAttendance');
    }
    final rows = await _exact(db, value);
    if (rows.isEmpty) throw const AppError('productNotFound');
    if (rows.length != 1) throw const AppError('m3AmbiguousCode');
    final product = await store.product(
      db,
      EntityId(rows.single['id'] as String),
      schemaVersion: database.schemaVersion,
    );
    if (product.archived) throw const AppError('productNotFound');
    final unitId = rows.single['unit_id'] as String?;
    final unit = unitId == null
        ? null
        : (await CashierStore.saleUnitsOn(
            db,
            product.id,
            unit: EntityId(unitId),
          )).firstOrNull;
    if (unitId != null && unit == null) {
      throw const AppError('m511UnitUnavailable');
    }
    await CashierLockService.endOn(db, proof);
    return unit == null ? product : product.withSelectedUnit(unit);
  });
  Set<String> _terms(String text) {
    final normalized = normalizeName(text);
    return {
      normalized,
      normalized.replaceAll(' ', ''),
      ...normalized.split(RegExp(r'[\s\p{P}]+', unicode: true)),
    }..remove('');
  }

  Future<void> _refresh(Transaction dbTxn) async {
    while (true) {
      final dirty = await dbTxn.query(
        'cashier_search_dirty',
        orderBy: 'product_id COLLATE BINARY',
        limit: 100,
      );
      if (dirty.isEmpty) return;
      // Bound Dart objects and platform round trips independently. Native
      // Per-product operations can amplify native IPC cost under device load.
      final ids = dirty.map((row) => row['product_id'] as String).toList();
      final marks = List.filled(ids.length, '?').join(',');
      var batch = dbTxn.batch(), pending = 0;
      Future<void> flush() async {
        if (pending == 0) return;
        await batch.commit(noResult: true);
        batch = dbTxn.batch();
        pending = 0;
      }

      Future<void> terms(String id, String text, int priority) async {
        for (final term in _terms(text)) {
          batch.insert('cashier_search_terms', {
            'product_id': id,
            'term': term,
            'priority': priority,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
          if (++pending >= 250) await flush();
        }
      }

      for (final id in ids) {
        batch.delete(
          'cashier_search_terms',
          where: 'product_id=?',
          whereArgs: [id],
        );
        pending++;
      }
      final products = await dbTxn.rawQuery('''SELECT p.id,p.normalized_name,
        c.normalized_name AS category_name FROM products p
        LEFT JOIN categories c ON c.id=p.category_id AND c.is_deleted=0
        WHERE p.id IN($marks) AND p.is_deleted=0''', ids);
      for (final product in products) {
        final id = product['id'] as String;
        await terms(id, product['normalized_name'] as String, 2);
        if (product['category_name'] != null) {
          await terms(id, product['category_name'] as String, 4);
        }
      }
      List<Object?>? cursor;
      while (true) {
        final aliases = await dbTxn.rawQuery(
          '''SELECT a.product_id,a.normalized_alias
          FROM product_aliases a JOIN products p ON p.id=a.product_id
          WHERE a.product_id IN($marks) AND p.is_deleted=0
          ${cursor == null ? '' : 'AND (a.product_id COLLATE BINARY,a.normalized_alias COLLATE BINARY)>(?,?)'}
          ORDER BY a.product_id COLLATE BINARY,a.normalized_alias COLLATE BINARY LIMIT 250''',
          [...ids, ...?cursor],
        );
        if (aliases.isEmpty) break;
        for (final alias in aliases) {
          await terms(
            alias['product_id'] as String,
            alias['normalized_alias'] as String,
            3,
          );
        }
        cursor = [aliases.last['product_id'], aliases.last['normalized_alias']];
      }
      for (final id in ids) {
        batch.delete(
          'cashier_search_dirty',
          where: 'product_id=?',
          whereArgs: [id],
        );
        if (++pending >= 250) await flush();
      }
      await flush();
    }
  }

  @override
  Future<List<CashierProduct>> suggest(String text) async {
    if (database.schemaVersion >= 23) return (await page(text)).items;
    return _legacySuggest(text);
  }

  /// The shortcut is scoped to the active basket and returns public, sellable
  /// products from the same bounded popularity cache as ranked search.
  Future<List<CashierProduct>> favorites(EntityId draftId) async =>
      (await favoriteSelection(draftId)).items;

  /// Distinguishes an empty ranking window from ranked but unsellable items.
  /// Only an empty result needs the bounded probe of the derived cache.
  Future<CashierFavoriteSelection> favoriteSelection(EntityId draftId) =>
      database.transaction((dbTxn) async {
        final proof = await CashierLockService.beginOn(
          dbTxn,
          store.cashierAccess,
        );
        await store.draft(dbTxn, draftId);
        final schema = database.schemaVersion;
        final settings = await store.settings(dbTxn);
        final zone = settings['time_zone'] as String;
        final day = store.clock.today(zone).iso;
        final now = store.clock.milliseconds;
        final versions = await ProductPopularityStore.versions(dbTxn);
        final saleEpoch = versions['sale_epoch'] as int;
        final window = await ProductPopularityStore.window(dbTxn);
        if (!ProductPopularityStore.fresh(window, now, saleEpoch)) {
          await ProductPopularityStore.rebuild(
            dbTxn,
            now,
            saleEpoch,
            schema: schema,
          );
        }
        final query = favoriteProductsQuery(day, reserveStock: schema >= 47);
        final rows = await dbTxn.rawQuery(query.sql, query.arguments);
        final products = await store.publicProductPage(
          dbTxn,
          rows.map((row) => EntityId(row['id'] as String)).toList(),
          today: day,
          schema: schema,
        );
        if (store.clock.today(zone).iso != day) {
          throw const AppError('m3DraftChanged');
        }
        final items = List<CashierProduct>.unmodifiable(
          products.where((product) => product.canSell(1)),
        );
        final hasRankedHistory =
            items.isNotEmpty ||
            (await dbTxn.query(
              'cashier_product_popularity',
              columns: ['product_id'],
              limit: 1,
            )).isNotEmpty;
        await CashierLockService.endOn(dbTxn, proof);
        return (items: items, hasRankedHistory: hasRankedHistory);
      });

  ({int at, int generation})? _lastPopularityAttempt;

  /// Run at a cashier lifecycle idle tick. The coordinator reserves no place
  /// behind busy foreground work, and one attempt per interval bounds retries.
  /// A failed rebuild rolls back and manual ranking can continue without it.
  Future<void> refreshPopularityWhenIdle() async {
    final schema = database.schemaVersion;
    if (schema < 23) return;
    final now = store.clock.milliseconds;
    final generation = database.generation;
    final last = _lastPopularityAttempt;
    if (last != null &&
        last.generation == generation &&
        now >= last.at &&
        now - last.at < ProductPopularityStore.ttlMilliseconds) {
      return;
    }
    try {
      await database.tryIdle((db) async {
        _lastPopularityAttempt = (at: now, generation: generation);
        await db.transaction((dbTxn) async {
          final proof = await CashierLockService.beginOn(
            dbTxn,
            store.cashierAccess,
          );
          final saleEpoch =
              (await ProductPopularityStore.versions(dbTxn))['sale_epoch']
                  as int;
          final window = await ProductPopularityStore.window(dbTxn);
          if (!ProductPopularityStore.fresh(window, now, saleEpoch)) {
            await ProductPopularityStore.rebuild(
              dbTxn,
              now,
              saleEpoch,
              schema: schema,
              testStage: testStage,
            );
          }
          await CashierLockService.endOn(dbTxn, proof);
        });
      });
    } on Object {
      // The cache is optional. The next idle interval may try again.
    }
  }

  Future<List<CashierProduct>> _legacySuggest(String text) async {
    final query = normalizeName(text);
    if (query.isEmpty) return const [];
    await checkFts5(); // Capability recorded; same portable backend on all OS.
    return database.transaction((dbTxn) async {
      final proof = await CashierLockService.beginOn(
        dbTxn,
        store.cashierAccess,
      );
      await _refresh(dbTxn);
      final candidateQuery = rankedProductSearchQuery(text);
      final rows = await dbTxn.rawQuery(
        candidateQuery.sql,
        candidateQuery.arguments,
      );
      final results = <CashierProduct>[];
      for (final row in rows) {
        results.add(await store.product(dbTxn, EntityId(row['id'] as String)));
      }
      await CashierLockService.endOn(dbTxn, proof);
      return List.unmodifiable(results);
    });
  }

  @override
  Future<ProductSearchPage> page(
    String text, {
    ProductSearchOrder order = ProductSearchOrder.frequent,
    ProductSearchCursor? after,
    int pageSize = 16,
    ProductSelectionFilter filter = ProductSelectionFilter.none,
    bool includeTypos = true,
    bool indexedFirst = false,
    int typoLimit = 240,
    bool continueOnIndexMiss = false,
    bool fallbackToTypos = false,
    bool Function()? isCurrent,
  }) async {
    validatePageSize(pageSize);
    final raw = text.trim();
    if (raw.isEmpty && !filter.active) {
      return ProductSearchPage(items: [], windowFrom: 0, windowThrough: 0);
    }
    if (database.schemaVersion < 23) {
      if (filter.active) throw const AppError('selectionUnavailable');
      if (after != null) throw const AppError('m3DraftChanged');
      return ProductSearchPage(
        items: await _legacySuggest(text),
        windowFrom: 0,
        windowThrough: 0,
      );
    }
    void checkCurrent() {
      if (isCurrent?.call() == false) throw const AppError('m3DraftChanged');
    }

    final adaptive = order == ProductSearchOrder.adaptive;
    final singleLetter =
        adaptive && ProductPopularityStore.ranksManualQuery(raw);
    final typo = after?.includesTypos ?? includeTypos;
    final expansion = after?.typoLimit ?? typoLimit;
    if (!adaptive) await checkFts5();
    Future<ProductSearchPage> readOn(
      DatabaseExecutor dbTxn, {
      Transaction? legacyTxn,
    }) async {
      checkCurrent();
      // The indexed preview excludes later words. It cannot prove the final
      // top-K once popularity can outrank a name prefix.
      var indexed = indexedFirst && !singleLetter;
      var includesTypos = typo;
      var phase = indexed
          ? 'quick.index'
          : (typo ? 'quick.typo' : 'quick.full');
      if (CashierSearchTrace.enabled) CashierSearchTrace.mark('$phase.lease');
      final proof = await CashierLockService.beginOn(
        dbTxn,
        store.cashierAccess,
      );
      await validateSelectionOn(dbTxn, filter, database.schemaVersion);
      final filterEpoch = await selectionEpochOn(dbTxn, database.schemaVersion);
      if (legacyTxn != null) await _refresh(legacyTxn);
      final settings = await store.settings(dbTxn),
          versions = await ProductPopularityStore.versions(dbTxn);
      final zone = settings['time_zone'] as String,
          day = store.clock.today(settings['time_zone'] as String).iso;
      final now = store.clock.milliseconds;
      final frequent = order == ProductSearchOrder.frequent;
      final saleEpoch = versions['sale_epoch'] as int;
      final manualRevision = singleLetter
          ? await ProductPopularityStore.readRevision(dbTxn, now, saleEpoch)
          : 0;
      var window = adaptive
          ? <String, Object?>{'window_from': 0, 'window_through': 0}
          : await ProductPopularityStore.window(dbTxn);
      if (after != null &&
          (after.query != raw ||
              after.filter != filter ||
              after.filterEpoch != filterEpoch ||
              after.order != order ||
              after.generation != database.generation ||
              after.catalogueEpoch != versions['catalogue_epoch'] ||
              after.storeDay != day ||
              after.timeZone != zone ||
              (singleLetter && after.cacheRevision != manualRevision) ||
              (frequent &&
                  (after.cacheRevision != window['cache_revision'] ||
                      !ProductPopularityStore.fresh(
                        window,
                        now,
                        saleEpoch,
                      ))))) {
        throw const AppError('m3DraftChanged');
      }
      if (legacyTxn != null &&
          frequent &&
          !ProductPopularityStore.fresh(window, now, saleEpoch)) {
        window = await ProductPopularityStore.rebuild(
          legacyTxn,
          now,
          saleEpoch,
          schema: database.schemaVersion,
          testStage: testStage,
        );
      }
      Future<List<Map<String, Object?>>> rankedRows({
        bool shortlistOnly = false,
      }) async {
        checkCurrent();
        final query = pagedProductSearchQuery(
          raw,
          day,
          order,
          after,
          pageSize,
          reserveStock: database.schemaVersion >= 47,
          filter: filter,
          typo: includesTypos,
          shortlistOnly: shortlistOnly,
          indexedFirst: indexed,
          rankByPopularity: manualRevision != 0,
          typoLimit: expansion,
          structuredSize: database.schemaVersion >= 56,
          groupMetadata: database.schemaVersion >= 58,
          groupAliases: database.schemaVersion >= 60,
          includeUnits: database.schemaVersion >= 68,
        );
        CashierSearchTrace.mark('$phase.sql.start');
        final rows = await dbTxn.rawQuery(query.sql, query.arguments);
        CashierSearchTrace.mark('$phase.sql.end');
        return rows;
      }

      var rows = await rankedRows();
      if (adaptive && indexed && continueOnIndexMiss && rows.isEmpty) {
        // An empty preview has nothing to publish. Reuse its validated scope
        // and lease for authoritative ranking instead of queuing a second read.
        indexed = false;
        phase = typo ? 'quick.typo' : 'quick.full';
        CashierSearchTrace.mark('$phase.reuse');
        rows = await rankedRows();
      }
      if (adaptive &&
          !indexed &&
          rows.isEmpty &&
          after == null &&
          fallbackToTypos &&
          !includesTypos &&
          AdaptiveProductQuery(raw).mayCorrect) {
        // Every strong tier already returned zero in this lease. Verify
        // only bounded candidates without scanning the same catalogue twice.
        includesTypos = true;
        phase = 'quick.typo';
        rows = await rankedRows(shortlistOnly: true);
      }
      checkCurrent();
      final results = await store.publicProductPage(
        dbTxn,
        rows
            .take(pageSize)
            .map((row) => EntityId(row['id'] as String))
            .toList(),
        today: day,
        schema: database.schemaVersion,
        includeGroupChoices: database.schemaVersion >= 58,
        includeSaleUnits: true,
      );
      if (CashierSearchTrace.enabled) {
        CashierSearchTrace.mark('$phase.project.end');
      }
      if (store.clock.today(zone).iso != day) {
        throw const AppError('m3DraftChanged');
      }
      await CashierLockService.endOn(dbTxn, proof);
      final last = rows.take(pageSize).lastOrNull;
      return ProductSearchPage(
        items: results,
        isIndexedPreview: adaptive && indexed,
        similarIds: {
          if (adaptive)
            for (final row in rows.take(pageSize))
              if (row['relevance'] == 8) EntityId(row['id'] as String),
        },
        windowFrom: window['window_from'] as int,
        windowThrough: window['window_through'] as int,
        nextCursor: rows.length > pageSize && last != null
            ? ProductSearchCursor(
                query: raw,
                filter: filter,
                filterEpoch: filterEpoch,
                includesTypos: includesTypos,
                typoLimit: expansion,
                order: order,
                generation: database.generation,
                catalogueEpoch: versions['catalogue_epoch'] as int,
                cacheRevision: frequent
                    ? window['cache_revision'] as int
                    : manualRevision,
                storeDay: day,
                timeZone: zone,
                codeTier: last['code_tier'] as int,
                eligibility: last['eligibility'] as int,
                receipts: last['receipts'] as int,
                quantity: last['net_quantity'] as int,
                relevance: last['relevance'] as int,
                name: last['normalized_name'] as String,
                id: EntityId(last['id'] as String),
              )
            : null,
      );
    }

    if (adaptive) return database.read(readOn);
    return database.transaction((dbTxn) => readOn(dbTxn, legacyTxn: dbTxn));
  }

  /// Public names/IDs are read under the cashier gate, independently of the
  /// protected master editor. Pagination never loads the full master list.
  Future<Map<String, dynamic>> filterMasters(
    String kind,
    String query,
    Map<String, dynamic>? after, {
    String? selectedId,
  }) => database.transaction((db) async {
    final proof = await CashierLockService.beginOn(db, store.cashierAccess);
    final result = await selectionMastersOn(
      db,
      kind: kind,
      query: query,
      after: after,
      schema: database.schemaVersion,
      generation: database.generation,
      selectedId: selectedId,
    );
    await CashierLockService.endOn(db, proof);
    return result;
  });
}
