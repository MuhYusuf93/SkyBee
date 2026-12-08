import '../../core/domain/value_types.dart';
import '../../features/catalog/domain/deep_search.dart';
import '../database/product_selection_schema.dart';
import 'adaptive_product_query.dart';
import 'product_selection_queries.dart';
import 'query_support.dart';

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

  SqlQuery matches({CatalogFacet? omit, bool includeWeakMatches = true}) {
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
    final shortlist = request.query.trim().isNotEmpty && includeWeakMatches
        ? engine.typoCandidates('deep_eligible', request.typoBudget)
        : null;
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
      )
      ${shortlist == null ? '' : ',deep_typos AS (${shortlist.sql})'}
      ,deep_scored AS (
        SELECT p.*,(${score.sql}) AS deep_relevance,
          (${hint.sql}) AS deep_hint FROM deep_eligible p
      ),deep_matches AS (
        SELECT * FROM deep_scored WHERE deep_relevance IS NOT NULL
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
  SqlQuery facet(CatalogFacet facet, {String prefix = '', int limit = 24}) {
    final scope = matches(omit: facet);
    final key = _key(facet);
    final (label, detail) = switch (facet) {
      CatalogFacet.group => ("coalesce(g.name,'')", 'NULL'),
      CatalogFacet.variant => (
        "coalesce(v.label,'')",
        "CASE WHEN v.id IS NOT NULL THEN g.name ELSE NULL END",
      ),
      CatalogFacet.size => (key, 'p.deep_size_dimension'),
    };
    final name = normalizeName(prefix);
    return SqlQuery(
      '''
      ${scope.sql}
      ,facet_values AS (
        SELECT $key AS id,$label AS label,$detail AS detail,COUNT(*) AS sku_count
        FROM deep_matches p
        LEFT JOIN product_groups g ON g.id=p.deep_group_id
        LEFT JOIN product_group_variants v ON v.id=p.deep_variant_id
        WHERE (?='' OR instr(lower($label), ?) > 0)
        GROUP BY 1,2,3
      )
      SELECT * FROM facet_values
      ORDER BY lower(label) COLLATE BINARY,id COLLATE BINARY LIMIT ?
    ''',
      [...scope.arguments, name, name, limit + 1],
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
