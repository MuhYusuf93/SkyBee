import '../../../core/domain/value_types.dart';
import '../../../data/repositories/keyset_queries.dart';
import '../domain/product_search_page.dart';
import '../../../core/domain/product_label_code.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../../data/repositories/product_selection_queries.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import 'product_popularity_store.dart';

/// Match the cart's availability rule before LIMIT, including held batches.
/// All comparisons use the caller's one snapshot of the store date.
String saleableProductPredicate(bool reserveStock) {
  final reservedTotal = reserveStock
      ? '''COALESCE((SELECT SUM(r.quantity) FROM stock_batches held
        JOIN supplier_stock_reserved_batches r ON r.batch_id=held.id
        WHERE held.product_id=p.id),0)'''
      : '0';
  return '''(
    (p.stock_tracking_enabled=0 AND
      (p.expiry_enabled=0 OR p.reference_expiry_date IS NULL OR p.reference_expiry_date>?))
    OR (p.stock_tracking_enabled=1 AND p.stock_quantity>$reservedTotal AND
      (p.expiry_enabled=0 AND NOT EXISTS(SELECT 1 FROM stock_batches dated
        WHERE dated.product_id=p.id AND dated.expiry_date<=? AND dated.remaining_quantity>0)
      OR EXISTS(SELECT 1 FROM stock_batches b
        ${reserveStock ? 'LEFT JOIN supplier_stock_reserved_batches r ON r.batch_id=b.id' : ''}
        WHERE b.product_id=p.id AND b.remaining_quantity>${reserveStock ? 'COALESCE(r.quantity,0)' : '0'}
          AND (b.expiry_date IS NULL OR b.expiry_date>?))))
  )''';
}

SqlQuery favoriteProductsQuery(String today, {required bool reserveStock}) =>
    SqlQuery(
      '''SELECT p.id FROM cashier_product_popularity stats
      JOIN products p ON p.id=stats.product_id
      WHERE p.is_deleted=0 AND ${saleableProductPredicate(reserveStock)}
      ORDER BY stats.receipts DESC,stats.net_quantity DESC,
        stats.product_id COLLATE BINARY DESC LIMIT 8''',
      [today, today, today],
    );

/// Query matching and ordering precede LIMIT. Exact codes may remain first even
/// when unavailable; ordinary candidates always rank eligible stock first.
SqlQuery pagedProductSearchQuery(
  String text,
  String today,
  ProductSearchOrder order,
  ProductSearchCursor? after,
  int pageSize, {
  bool reserveStock = false,
  ProductSelectionFilter filter = ProductSelectionFilter.none,
  bool typo = true,
  bool structuredSize = true,
  bool groupMetadata = false,
  bool groupAliases = false,
  bool includeUnits = false,
  bool indexedFirst = false,
  int typoLimit = 240,
  bool rankByPopularity = false,
  bool shortlistOnly = false,
}) {
  final raw = text.trim(),
      q = normalizeName(text),
      end = prefixEnd(normalizeName(text));
  final popular = order == ProductSearchOrder.frequent || rankByPopularity;
  final selection = selectionWhere(filter);
  final labelId = ProductLabelCode.productId(raw);
  final adaptive = order == ProductSearchOrder.adaptive;
  final singleLetter = adaptive && ProductPopularityStore.ranksManualQuery(raw);
  final exactCode = singleLetter
      ? 'm.relevance=0'
      : '''p.barcode=? OR p.sku=? ${labelId == null ? '' : 'OR p.id=?'}
        ${includeUnits ? 'OR p.id=(SELECT product_id FROM product_units WHERE barcode=?)' : ''}''';
  final adaptiveQuery = adaptive
      ? AdaptiveProductQuery(
          raw,
          groupMetadata: groupMetadata,
          groupAliases: groupAliases,
          unitContext: includeUnits ? UnitSearchContext.sale : null,
        )
      : null;
  final indexed = indexedFirst
      ? adaptiveQuery?.indexedActiveCandidates()
      : null;
  final shortlist = typo && indexed == null
      ? adaptiveQuery?.typoCandidates(
          'search_scope',
          typoLimit,
          unrestrictedActive: !filter.active,
        )
      : null;
  // A caller may restrict verification to the shortlist after finding
  // zero normal rows under the same authorization and database lease.
  if (shortlistOnly && shortlist == null) {
    return const SqlQuery('SELECT id FROM products WHERE 0', []);
  }
  final score = indexed == null
      ? adaptiveQuery?.score(
          typo: shortlist != null,
          structuredSize: structuredSize,
          typoScope: shortlistOnly
              ? null
              : const SqlQuery('p.id IN (SELECT id FROM search_typos)', []),
        )
      : null;
  final ids = score != null && !filter.active && !shortlistOnly
      ? adaptiveQuery?.activeWordIds(
          typoTable: shortlist == null ? null : 'search_typos',
        )
      : null;
  final source = ids == null
      ? 'products p'
      : '(${ids.sql}) seeds CROSS JOIN products p ON p.id=seeds.id';
  final tuple =
      '''code_tier,eligibility,${popular ? '-receipts,-net_quantity,' : ''}
    relevance,normalized_name COLLATE BINARY,id COLLATE BINARY''';
  return SqlQuery(
    '''WITH ${shortlist == null ? '' : '''search_scope AS (
        SELECT p.* FROM products p
        WHERE p.is_deleted=0 AND ${selection.sql}),
      search_typos AS (${shortlist.sql}),'''}
    ${indexed != null
        ? 'matched AS(${indexed.sql})'
        : score != null
        ? '''matched AS (
    SELECT p.id AS product_id,${score.sql} AS relevance
    ${shortlistOnly ? 'FROM search_typos t CROSS JOIN products p ON p.id=t.id' : 'FROM $source WHERE p.is_deleted=0 AND ${selection.sql}'})'''
        : '''candidates AS (
    ${raw.isEmpty ? 'SELECT p.id AS product_id,1 AS priority FROM products p WHERE p.is_deleted=0 AND ${selection.sql}' : '''SELECT id AS product_id,0 AS priority FROM products WHERE is_deleted=0 AND barcode=?
    UNION ALL SELECT id,0 FROM products WHERE is_deleted=0 AND sku=?
    ${labelId == null ? '' : 'UNION ALL SELECT id,0 FROM products WHERE is_deleted=0 AND id=?'}
    UNION ALL SELECT id,1 FROM products WHERE is_deleted=0 AND normalized_name=?
    UNION ALL SELECT product_id,priority FROM cashier_search_terms
      WHERE term COLLATE BINARY>=? ${end == null ? '' : 'AND term COLLATE BINARY<?'}'''}),
    matched AS(SELECT product_id,MIN(priority) AS relevance FROM candidates GROUP BY product_id)'''},
    scored AS(SELECT p.id,p.normalized_name,m.relevance,
      CASE WHEN $exactCode THEN 0 ELSE 1 END AS code_tier,
      CASE WHEN ${saleableProductPredicate(reserveStock)} THEN 0 ELSE 1 END AS eligibility,
      ${popular ? 'COALESCE(stats.receipts,0)' : '0'} AS receipts,
      ${popular ? 'COALESCE(stats.net_quantity,0)' : '0'} AS net_quantity
      FROM matched m JOIN products p ON p.id=m.product_id
      ${popular ? 'LEFT JOIN cashier_product_popularity stats ON stats.product_id=p.id' : ''}
      WHERE p.is_deleted=0 AND ${score == null ? selection.sql : 'm.relevance IS NOT NULL'})
    SELECT * FROM scored ${after == null ? '' : 'WHERE ($tuple)>(${List.filled(popular ? 7 : 5, '?').join(',')})'}
    ORDER BY code_tier,eligibility,${popular ? 'receipts DESC,net_quantity DESC,' : ''}
      relevance,normalized_name COLLATE BINARY,id COLLATE BINARY LIMIT ?''',
    [
      if (shortlist != null) ...[
        ...selection.arguments,
        ...shortlist.arguments,
      ],
      if (indexed != null) ...indexed.arguments,
      if (score != null) ...[
        ...score.arguments,
        ...?ids?.arguments,
        if (!shortlistOnly) ...selection.arguments,
      ],
      if (!adaptive && raw.isEmpty) ...selection.arguments,
      if (!adaptive && raw.isNotEmpty) ...[
        raw,
        raw,
        if (labelId != null) labelId.value,
        q,
        q,
        ?end,
      ],
      if (!singleLetter) ...[
        raw,
        raw,
        if (labelId != null) labelId.value,
        if (includeUnits) raw,
      ],
      today,
      today,
      today,
      if (score == null) ...selection.arguments,
      if (after != null) ...[
        after.codeTier,
        after.eligibility,
        if (popular) ...[-after.receipts, -after.quantity],
        after.relevance,
        after.name,
        after.id.value,
      ],
      pageSize + 1,
    ],
  );
}
