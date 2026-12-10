import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/domain/app_error.dart';
import '../../core/domain/value_types.dart';
import '../../features/catalog/domain/deep_search.dart';
import '../database/product_selection_schema.dart';
import 'adaptive_product_query.dart';
import 'product_selection_queries.dart';
import 'query_support.dart';

final _indexedWord = RegExp(r'^[a-zA-Z]{3,18}$');

/// Shared set of searchable SKU rows for paged results and separate facets.
final class DeepCatalogQuery {
  const DeepCatalogQuery(
    this.request, {
    this.archived = false,
    this.groupAliases = false,
    this.allowedProducts,
  });
  final DeepSearchRequest request;
  final bool archived, groupAliases;
  final SqlQuery? allowedProducts;

  /// A subset with all tiers zero through three for a plain Global word.
  /// Callers must prove the subset fills an entire page before using it.
  SqlQuery? indexedStrongMatches() {
    if (archived ||
        request.groupId != null ||
        request.selection.active ||
        request.facets.isNotEmpty ||
        allowedProducts != null ||
        !_indexedWord.hasMatch(request.query.trim())) {
      return null;
    }
    final candidates = AdaptiveProductQuery(
      request.query,
    ).indexedActiveCandidates();
    return SqlQuery('''
      WITH deep_matches AS (
        SELECT p.*,c.relevance AS deep_relevance,0 AS deep_hint
        FROM (${candidates.sql}) c JOIN products p ON p.id=c.product_id
        WHERE p.is_deleted=0
      )
    ''', candidates.arguments);
  }

  SqlQuery matches({
    CatalogFacet? omit,
    bool includeWeakMatches = true,
    bool materializeRanking = false,
  }) {
    final filter = selectionWhere(request.selection);
    final conditions = [filter.sql];
    final arguments = <Object?>[...filter.arguments];
    if (request.groupId case final id?) {
      conditions.add('p.product_group_id=? AND g.id IS NOT NULL');
      arguments.add(id.value);
    }
    if (allowedProducts case final scope?) {
      conditions.add('p.id IN (SELECT id FROM (${scope.sql}))');
      arguments.addAll(scope.arguments);
    }
    for (final facet in CatalogFacet.values) {
      if (omit == facet) continue;
      final ids = request.facets[facet];
      if (ids == null) continue;
      conditions.add(
        '${_key(facet)} IN (${List.filled(ids.length, '?').join(',')})',
      );
      arguments.addAll(ids);
    }

    final engine = AdaptiveProductQuery(
      request.query,
      groupMetadata: true,
      groupAliases: groupAliases,
    );
    final measurement = engine.measurementScope;
    if (measurement case final size?) {
      conditions.add(size.sql);
      arguments.addAll(size.arguments);
    }
    final shortlist = request.query.trim().isNotEmpty && includeWeakMatches
        ? engine.typoCandidates('deep_eligible', request.typoBudget)
        : null;
    // Keep the measured eligible set reusable by ranking and the typo
    // shortlist. OFFSET 0 inhibits flattening without capping the scope.
    final reusableScope = measurement != null && shortlist != null;
    // The broad cashier page can keep the score and id once, then fetch
    // product columns for the matches. Facets and filtered scopes keep
    // their regular query plan.
    final narrowRanking =
        materializeRanking &&
        measurement == null &&
        shortlist != null &&
        request.groupId == null &&
        !request.selection.active &&
        request.facets.isEmpty &&
        allowedProducts == null;
    final score = engine.score(
      typo: shortlist != null,
      typoScope: const SqlQuery('p.id IN (SELECT id FROM deep_typos)', []),
    );
    final hint = AdaptiveProductQuery(
      request.rankingHint,
      groupMetadata: true,
    ).score(typo: false);
    return SqlQuery(
      '''
      WITH deep_eligible AS (
        SELECT p.*,g.id AS deep_group_id,g.name AS deep_group_name,
          g.attribute_label AS deep_attribute,
          v.id AS deep_variant_id,v.label AS deep_variant_name,
          ${selectionDimensionSql('p.')} AS deep_size_dimension,
          ${selectionSizeSql('p.')} AS deep_size_milli
        FROM products p
        LEFT JOIN product_groups g ON g.id=p.product_group_id AND g.archived=0
        LEFT JOIN product_group_variants v
          ON v.id=p.product_group_variant_id AND v.group_id=g.id
        WHERE p.is_deleted=? AND ${conditions.join(' AND ')}
        ${reusableScope ? 'LIMIT -1 OFFSET 0' : ''}
      )
      ${shortlist == null ? '' : ',deep_typos AS (${shortlist.sql})'}
      ,deep_scored AS ${narrowRanking ? 'MATERIALIZED ' : ''}(
        SELECT ${narrowRanking ? 'p.id' : 'p.*'},(${score.sql}) AS deep_relevance,
          (${hint.sql}) AS deep_hint FROM deep_eligible p
      ),deep_matches AS (
        ${narrowRanking ? '''
          SELECT p.*,s.deep_relevance,s.deep_hint FROM deep_scored s
          CROSS JOIN deep_eligible p ON p.id=s.id WHERE s.deep_relevance IS NOT NULL
        ''' : 'SELECT * FROM deep_scored WHERE deep_relevance IS NOT NULL'}
      )
    ''',
      [
        archived ? 1 : 0,
        ...arguments,
        ...?shortlist?.arguments,
        ...score.arguments,
        ...hint.arguments,
      ],
    );
  }

  /// Facets exclude their own selected values. The bounded page contains
  /// counts across the full matched set, not across the first results page.
  SqlQuery facet(
    CatalogFacet facet, {
    String prefix = '',
    int limit = 24,
    CatalogFacetCursor? after,
  }) {
    final scope = matches(omit: facet);
    final key = _key(facet);
    final (label, detail) = switch (facet) {
      CatalogFacet.group => ("coalesce(g.name,'')", 'NULL'),
      CatalogFacet.variant => (
        "coalesce(v.label,'')",
        "CASE WHEN v.id IS NOT NULL THEN g.name ELSE NULL END",
      ),
      CatalogFacet.size => (
        '''CASE WHEN p.deep_size_dimension IS NULL THEN '' ELSE
          CAST(p.deep_size_milli/1000 AS TEXT) ||
          CASE WHEN p.deep_size_milli%1000=0 THEN ''
            ELSE '.' || rtrim(printf('%03d',p.deep_size_milli%1000),'0') END ||
          CASE p.deep_size_dimension WHEN 'weight' THEN ' g' ELSE ' ml' END
          END''',
        'p.deep_size_dimension',
      ),
    };
    final name = normalizeName(prefix);
    final sized = facet == CatalogFacet.size;
    final match = sized ? "replace(lower($label),' ','')" : 'lower($label)';
    final search = sized ? name.replaceAll(' ', '').replaceAll(',', '.') : name;
    final labelKey = sized
        ? "coalesce(detail,'') || '|' || lower(label)"
        : 'lower(label)';
    return SqlQuery(
      '''
      ${scope.sql}
      ,facet_values AS (
        SELECT $key AS id,$label AS label,$detail AS detail,COUNT(*) AS sku_count
        FROM deep_matches p
        LEFT JOIN product_groups g ON g.id=p.deep_group_id
        LEFT JOIN product_group_variants v ON v.id=p.deep_variant_id
        WHERE (?='' OR instr($match, ?) > 0)
        GROUP BY 1,2,3
      )
      ,facet_order AS (SELECT *,$labelKey AS label_key FROM facet_values)
      SELECT * FROM facet_order
      ${after == null ? '' : 'WHERE (label_key COLLATE BINARY,id COLLATE BINARY)>(?,?)'}
      ORDER BY label_key COLLATE BINARY,id COLLATE BINARY LIMIT ?
    ''',
      [
        ...scope.arguments,
        search,
        search,
        if (after != null) ...[after.label, after.id],
        limit + 1,
      ],
    );
  }

  /// Continuation belongs to one authorized catalogue snapshot and one facet.
  Future<CatalogFacetPage> readFacet(
    DatabaseExecutor db,
    CatalogFacet facet, {
    required String scope,
    String prefix = '',
    int limit = 24,
    CatalogFacetCursor? after,
  }) async {
    if (prefix.length > 100) throw const AppError('selectionInvalid');
    final scopeBytes = utf8.encode(
      jsonEncode([
        scope,
        request.fingerprint,
        facet.name,
        normalizeName(prefix),
        limit,
      ]),
    );
    final snapshot = sha256.convert(scopeBytes).toString();
    if (after != null && after.snapshot != snapshot) {
      throw const AppError('m53WarehouseChanged');
    }
    final sql = this.facet(facet, prefix: prefix, limit: limit, after: after);
    final rows = await db.rawQuery(sql.sql, sql.arguments);
    final more = rows.length > limit;
    final last = more ? rows[limit - 1] : null;
    return CatalogFacetPage(
      [
        for (final row in rows.take(limit))
          CatalogFacetOption(
            row['id'] as String,
            row['label'] as String,
            row['sku_count'] as int,
            detail: row['detail'] as String?,
          ),
      ],
      hasMore: more,
      nextCursor: last == null
          ? null
          : (
              label: last['label_key'] as String,
              id: last['id'] as String,
              snapshot: snapshot,
            ),
    );
  }

  String _key(CatalogFacet facet) => switch (facet) {
    CatalogFacet.group => "coalesce(g.id,'')",
    CatalogFacet.variant => "coalesce(v.id,'')",
    CatalogFacet.size =>
      """CASE WHEN ${selectionDimensionSql('p.')} IS NULL
      THEN '' ELSE ${selectionDimensionSql('p.')} || ':' ||
      ${selectionSizeSql('p.')} END""",
  };
}
