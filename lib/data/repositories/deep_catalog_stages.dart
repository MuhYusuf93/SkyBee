import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/domain/app_error.dart';
import '../../features/catalog/domain/deep_search.dart';
import '../database/database_coordinator.dart';
import 'deep_catalog_query.dart';
import 'query_support.dart';
import 'search_device.dart' if (dart.library.ffi) 'search_device_native.dart';

typedef DeepStageGuard = Future<String> Function(Database db);

/// A bounded, revision-checked read plan. Every stage returns the coordinator
/// lease so a queued sale or receipt can finish before the next batch.
final class DeepCatalogStages {
  DeepCatalogStages(
    this.database,
    this.query,
    this.guard, {
    required this.batchSize,
  });

  final DatabaseCoordinator database;
  final DeepCatalogQuery query;
  final DeepStageGuard guard;
  final int batchSize;
  String? _snapshot;

  static bool enabled(DatabaseCoordinator database) =>
      database.schemaVersion >= 61 &&
      !database.closeAfterOperation &&
      constrainedSearchDevice;

  static Future<bool> hasCatalogue(Database db, int minimum) async =>
      (await db.rawQuery(
        'SELECT 1 FROM products WHERE is_deleted=0 LIMIT 1 OFFSET ?',
        [minimum - 1],
      )).isNotEmpty;

  /// Catalogue and lock epochs are persistent for cross-engine writers. The
  /// caller includes warehouse stock dependencies only for stock-bound scopes.
  static Future<({int membership, int filter, String zone})> context(
    DatabaseExecutor db,
  ) async {
    final row = (await db.rawQuery('''SELECT m.revision AS membership,
      f.revision AS filter,s.time_zone FROM deep_membership_epoch m
      CROSS JOIN catalog_filter_epoch f CROSS JOIN store_settings s
      WHERE m.id=1 AND f.id=1 AND s.id=1''')).single;
    return (
      membership: row['membership'] as int,
      filter: row['filter'] as int,
      zone: row['time_zone'] as String,
    );
  }

  Future<T> read<T>(Future<T> Function(Database db, String snapshot) action) =>
      database.read((db) async {
        final current = await guard(db);
        if (_snapshot != null && current != _snapshot) {
          throw const AppError('m53WarehouseChanged');
        }
        _snapshot = current;
        final result = await action(db, current);
        if (await guard(db) != current) {
          throw const AppError('m53WarehouseChanged');
        }
        return result;
      });

  Future<void> visit(
    Future<bool> Function(Database db, DeepRange range, List<String> shortlist)
    batch, {
    CatalogFacet? omit,
  }) async {
    final shortlist = <String>[];
    if (query.usesOrderedShortlist) {
      // A two-word shortlist can take longer than the facet itself. Read the
      // same ordered prefix in bounded leases before starting the counts.
      await visitRanges((db, range) async {
        await extendShortlist(db, range, shortlist, omit: omit);
        return shortlist.length < query.request.typoBudget;
      });
    } else {
      await read((db, _) => extendShortlist(db, null, shortlist, omit: omit));
    }
    await database.allowQueuedContinuations();
    await visitRanges((db, range) => batch(db, range, shortlist));
  }

  Future<void> extendShortlist(
    Database db,
    DeepRange? range,
    List<String> shortlist, {
    CatalogFacet? omit,
  }) async {
    final remaining = query.request.typoBudget - shortlist.length;
    if (remaining == 0) return;
    final sql = query.matches(
      omit: omit,
      range: range,
      shortlistOnly: true,
      shortlistLimit: remaining,
    );
    final rows = await db.rawQuery(sql.sql, sql.arguments);
    shortlist.addAll(rows.map((row) => row['id'] as String));
  }

  /// Bounds are ordered by the same key as the global typo shortlist.
  Future<void> visitRanges(
    Future<bool> Function(Database db, DeepRange range) batch,
  ) async {
    DeepRangeKey? start;
    while (true) {
      final lower = start;
      final (end, complete) = await read((db, _) async {
        // Column-level BINARY collation lets SQLite seek both key columns.
        final bounds = await db.rawQuery(
          '''SELECT normalized_name,id FROM products INDEXED BY products_catalog
            WHERE is_deleted=? ${lower == null ? '' : 'AND (normalized_name,id)>(?,?)'}
            ORDER BY normalized_name,id LIMIT 1 OFFSET ?''',
          [
            query.archived ? 1 : 0,
            if (lower != null) ...[lower.name, lower.id],
            batchSize - 1,
          ],
        );
        final row = bounds.firstOrNull;
        final end = row == null
            ? null
            : (name: row['normalized_name'] as String, id: row['id'] as String);
        final keepGoing = await batch(db, (start: lower, end: end));
        return (end, !keepGoing || end == null);
      });
      if (complete) return;
      await database.allowQueuedContinuations();
      start = end;
    }
  }

  /// The first k distinct keys of a union can be counted from each batch's
  /// first k keys: any omitted key has k strictly earlier keys in that batch.
  Future<Map<CatalogFacet, CatalogFacetPage>> facets(
    List<CatalogFacet> facets, {
    String prefix = '',
    int limit = 24,
    CatalogFacetCursor? after,
    void Function()? onSql,
  }) async {
    final omit = facets.length == 1 ? facets.single : null;
    if (omit == null && query.request.facets.isNotEmpty) {
      throw ArgumentError(
        'Selected facets require independent matching scopes',
      );
    }
    final tokens = await read(
      (_, scope) async => {
        for (final facet in facets)
          facet: query.facetSnapshot(facet, scope, prefix, limit, after),
      },
    );
    final merged = {
      for (final facet in facets) facet: <Map<String, Object?>>[],
    };
    await visit((db, range, shortlist) async {
      final matches = query.matches(
        omit: omit,
        range: range,
        frozenShortlist: shortlist,
        stagedFacet: true,
      );
      final statements = [
        for (final facet in facets)
          query.facetOf(
            omit != null
                ? matches
                : const SqlQuery(
                    'WITH scoped_matches AS (SELECT * FROM deep_matches)',
                    [],
                  ),
            facet,
            prefix: prefix,
            limit: limit,
            after: after,
            source: omit == null ? 'scoped_matches' : 'deep_matches',
          ),
      ];
      if (omit != null) {
        final sql = statements.single;
        onSql?.call();
        _merge(merged[omit]!, await db.rawQuery(sql.sql, sql.arguments), limit);
      } else {
        final sql = matches.sql.replaceFirst(
          'deep_matches AS (',
          'deep_matches AS MATERIALIZED (',
        );
        final group = [
          for (final (index, stmt) in statements.indexed)
            'SELECT $index AS facet_index,x.* FROM (${stmt.sql}) x',
        ].join(' UNION ALL ');
        onSql?.call();
        final rows = await db.rawQuery('$sql $group', [
          ...matches.arguments,
          for (final s in statements) ...s.arguments,
        ]);
        for (final (index, facet) in facets.indexed) {
          _merge(
            merged[facet]!,
            rows.where((r) => r['facet_index'] == index),
            limit,
          );
        }
      }
      return true;
    }, omit: omit);
    // Seals results against a queued mutation after the final batch.
    return read(
      (_, _) async => {
        for (final facet in facets)
          facet: query.facetPage(merged[facet]!, limit, tokens[facet]!),
      },
    );
  }

  static void _merge(
    List<Map<String, Object?>> previous,
    Iterable<Map<String, Object?>> batch,
    int limit,
  ) {
    final counts = {
      for (final row in previous)
        (row['label_key'] as String, row['id'] as String): row,
    };
    for (final row in batch) {
      final key = (row['label_key'] as String, row['id'] as String);
      final existing = counts[key];
      counts[key] = existing == null
          ? row
          : {
              ...row,
              'sku_count':
                  (row['sku_count'] as int) + (existing['sku_count'] as int),
            };
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final byLabel = _binaryCompare(a.$1, b.$1);
        return byLabel == 0 ? _binaryCompare(a.$2, b.$2) : byLabel;
      });
    previous
      ..clear()
      ..addAll(keys.take(limit + 1).map((key) => counts[key]!));
  }

  static int _binaryCompare(String left, String right) {
    final a = utf8.encode(left), b = utf8.encode(right);
    for (var i = 0; i < a.length && i < b.length; i++) {
      if (a[i] != b[i]) return a[i] - b[i];
    }
    return a.length - b.length;
  }
}
