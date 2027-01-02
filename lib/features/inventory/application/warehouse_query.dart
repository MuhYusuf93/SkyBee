import 'package:sqflite/sqflite.dart';
import '../../../core/pagination/page.dart';
import '../../settings/domain/expiry_preferences.dart';
import '../../../data/repositories/keyset_queries.dart'
    show SqlQuery, prefixEnd;
import '../domain/inventory_models.dart';
import '../domain/warehouse_filter.dart';
import '../../../data/repositories/adaptive_product_query.dart';
import '../../../data/repositories/product_selection_queries.dart';
import '../../../data/repositories/product_group_labels.dart';

List<String> warehouseSortColumns(WarehouseSort sort) => switch (sort) {
  WarehouseSort.stockPriority => const ['warehouse_rank', 'created_at'],
  WarehouseSort.name => const ['normalized_name'],
  WarehouseSort.modified => const [
    'managed_unknown',
    'managed_time',
    'normalized_name',
  ],
  WarehouseSort.popularity => const ['popularity_receipts', 'popularity_units'],
};

/// SQL ranks/filters before LIMIT. Date-sensitive rank needs a SQL sort; the
/// product/date indexes bound master filters and remaining-batch existence.
SqlQuery warehouseQuery(
  WarehouseFilter filter,
  WarehouseCursor? after,
  String day,
  int pageSize, {
  bool useSupplierLinks = false,
  bool reserveStock = false,
  bool adaptiveSearch = false,
  bool suggestions = false,
  bool managedSuggestions = false,
  bool hasManagedTime = true,
  bool structuredSize = true,
  bool groupMetadata = false,
  bool groupAliases = false,
  bool includeUnits = false,
  int typoLimit = 600,
  bool selectionOnly = false,
  bool expiryVisible = true,
  int? expiryDays,
}) {
  validatePageSize(pageSize);
  final managed = !suggestions && filter.sort == WarehouseSort.modified;
  final stamp = hasManagedTime ? 'p.last_warehouse_managed_at' : 'NULL';
  // Keep unknown dates last even in ascending order. The separate flag keeps
  // epoch zero distinct from NULL and the whole cursor tuple non-null.
  final managedProjection = managed
      ? '''
      ,CASE WHEN $stamp IS NULL THEN ${filter.descending ? -1 : 1} ELSE 0 END AS managed_unknown,
       COALESCE($stamp,0) AS managed_time'''
      : '';
  final priority = filter.sort == WarehouseSort.stockPriority;
  final popular = !suggestions && filter.sort == WarehouseSort.popularity;
  final direction = filter.descending ? 'DESC' : 'ASC';
  final columns = [
    for (final column in warehouseSortColumns(filter.sort))
      column == 'normalized_name' ? '$column COLLATE BINARY' : column,
    'id COLLATE BINARY',
  ];
  final conditions = <String>['p.is_deleted=?'];
  final search = adaptiveSearch && filter.namePrefix.isNotEmpty
      ? AdaptiveProductQuery(
          filter.rawQuery,
          groupMetadata: groupMetadata,
          groupAliases: groupAliases,
          unitContext: includeUnits ? UnitSearchContext.purchase : null,
        )
      : null;
  // Only the unrestricted active V95 suggestion scope equals the helper's
  // universe. Freeze its typo budget before adding all possible normal IDs.
  // Keep short/compound words, archived and filtered scopes on the full path.
  final globalWord =
      suggestions &&
      hasManagedTime &&
      !selectionOnly &&
      after == null &&
      !filter.isDeleted &&
      filter.categoryId == null &&
      filter.shelfId == null &&
      filter.supplierId == null &&
      filter.stock == WarehouseStockFilter.all &&
      !filter.selection.active &&
      RegExp(r'^[a-zA-Z]{4,18}$').hasMatch(filter.rawQuery);
  final shortlist = search?.typoCandidates(
    'eligible',
    typoLimit,
    unrestrictedActive: globalWord,
  );
  final ids = globalWord && shortlist != null ? search!.activeWordIds() : null;
  final score = search?.score(
    typo: shortlist != null,
    structuredSize: structuredSize,
    typoScope: ids == null
        ? const SqlQuery('p.id IN (SELECT id FROM search_typos)', [])
        : const SqlQuery('seeds.can_correct=1', []),
  );
  // SQL parameters follow CTE order. A CROSS JOIN drives wide row
  // lookups from the deduplicated IDs, never a Dart list or a second top K.
  final values = <Object?>[
    if (ids != null) ...shortlist!.arguments,
    ...?ids?.arguments,
    if (expiryVisible) ...[day, day],
    filter.isDeleted ? 1 : 0,
  ];
  final selection = selectionWhere(filter.selection);
  conditions.add(selection.sql);
  values.addAll(selection.arguments);
  for (final relation in [
    ('category_id', filter.categoryId),
    ('shelf_id', filter.shelfId),
  ]) {
    if (relation.$2 != null) {
      conditions.add('p.${relation.$1}=?');
      values.add(relation.$2!.value);
    }
  }
  if (filter.supplierId case final supplier?) {
    conditions.add(
      useSupplierLinks
          ? 'EXISTS(SELECT 1 FROM product_suppliers ps WHERE ps.product_id=p.id AND ps.supplier_id=?)'
          : 'p.master_supplier_id=?',
    );
    values.add(supplier.value);
  }
  if (score == null && filter.namePrefix.isNotEmpty) {
    final prefix = filter.namePrefix;
    final end = prefixEnd(prefix);
    // A typed number can start a later name token, including leading zeros.
    // Other searches retain the indexed full-name prefix path.
    final numeric = RegExp(r'^[0-9]+$').hasMatch(prefix);
    conditions.add(
      '((p.normalized_name COLLATE BINARY>=?${end == null ? '' : ' AND p.normalized_name COLLATE BINARY<?'})'
      '${numeric ? ' OR p.normalized_name GLOB ?' : ''})',
    );
    values.add(prefix);
    if (end != null) values.add(end);
    if (numeric) values.add('* $prefix*');
  }
  final stockRules = <String>[];
  if (filter.stock == WarehouseStockFilter.expired) {
    stockRules.add('warehouse_rank=0');
  }
  if (filter.stock == WarehouseStockFilter.empty) {
    stockRules.add('stock_tracking_enabled=1 AND stock_quantity=0');
  }
  if (filter.stock == WarehouseStockFilter.untracked) {
    conditions.add('p.stock_tracking_enabled=0');
  }
  if (filter.stock == WarehouseStockFilter.approachingExpiry) {
    final lowerBatch = expiryDays == null ? '' : 'AND b.expiry_date>?';
    final lowerReference = expiryDays == null
        ? ''
        : 'AND p.reference_expiry_date>?';
    conditions.add(
      '''(
      (p.stock_tracking_enabled=1 AND EXISTS(SELECT 1 FROM stock_batches b
        WHERE b.product_id=p.id AND b.remaining_quantity>0 AND b.expiry_date<=? $lowerBatch)) OR
      (p.stock_tracking_enabled=0 AND p.expiry_enabled=1 AND p.reference_expiry_date<=? $lowerReference))''',
    );
    final cutoff = expiryThrough(day, expiryDays ?? defaultExpiryWarningDays);
    values.addAll([
      cutoff,
      if (expiryDays != null) day,
      cutoff,
      if (expiryDays != null) day,
    ]);
  }
  if (filter.stock == WarehouseStockFilter.low) {
    final held = reserveStock
        ? '''COALESCE((SELECT SUM(r.quantity) FROM stock_batches b
          JOIN supplier_stock_reserved_batches r ON r.batch_id=b.id
          WHERE b.product_id=p.id),0)'''
        : '0';
    final join = reserveStock
        ? 'LEFT JOIN supplier_stock_reserved_batches r ON r.batch_id=b.id'
        : '';
    final piece = reserveStock ? 'COALESCE(r.quantity,0)' : '0';
    conditions.add('''p.stock_tracking_enabled=1 AND p.low_stock_enabled=1 AND
      MAX(0,MIN(p.stock_quantity-$held,CASE WHEN p.expiry_enabled=1 OR EXISTS(
        SELECT 1 FROM stock_batches dated WHERE dated.product_id=p.id
          AND dated.expiry_date<=? AND dated.remaining_quantity>0) THEN
        COALESCE((SELECT SUM(b.remaining_quantity-$piece) FROM stock_batches b $join
          WHERE b.product_id=p.id AND (b.expiry_date IS NULL OR b.expiry_date>?)),0)
        ELSE p.stock_quantity END))<p.min_stock''');
    values.addAll([day, day]);
  }
  final outer = <String>[];
  if (score != null) outer.add('search_relevance IS NOT NULL');
  if (shortlist != null && ids == null) values.addAll(shortlist.arguments);
  if (score != null) values.addAll(score.arguments);
  if (after != null) {
    if (priority) {
      outer.add(
        '(warehouse_rank>? OR (warehouse_rank=? AND (created_at,id COLLATE BINARY)<(?,?)))',
      );
      values.add(after.sortValues.first);
    } else {
      final operator = filter.descending ? '<' : '>';
      final marks = List.filled(columns.length, '?').join(',');
      outer.add('(${columns.join(',')})$operator($marks)');
    }
    values.addAll([...after.sortValues, after.id.value]);
  }
  if (!selectionOnly) values.add(pageSize + 1);
  // SQLite sorts unknown (NULL) last under DESC. Preserve exact-code
  // precedence and the existing order among equally recent matches.
  final suggestionRanking = managedSuggestions
      ? '''CASE WHEN search_relevance=0 THEN 0 ELSE 1 END,
        CASE WHEN search_relevance<>0 THEN p.last_warehouse_managed_at END DESC,'''
      : '';
  final sort = suggestions
      ? '${suggestionRanking}search_relevance,p.normalized_name COLLATE BINARY,p.id COLLATE BINARY'
      : priority
      ? 'warehouse_rank ASC,created_at DESC,id COLLATE BINARY DESC'
      : columns.map((column) => '$column $direction').join(',');
  // The shortlist has one consumer. An ID present in both sources keeps
  // permission to try a correction only after normal scoring fails. OFFSET
  // prevents flattening from evaluating that score again for WHERE/ORDER BY.
  final seeds = ids == null
      ? ''
      : '''
    search_typos AS (${shortlist!.sql}),
    search_seeds AS (
      SELECT id,MAX(can_correct) AS can_correct FROM (
        SELECT id,1 AS can_correct FROM search_typos
        UNION ALL SELECT id,0 FROM (${ids.sql})
      ) GROUP BY id
    ),''';
  final verification = ids == null
      ? 'eligible p'
      : 'search_seeds seeds CROSS JOIN eligible p ON p.id=seeds.id LIMIT -1 OFFSET 0';
  return SqlQuery('''WITH $seeds ranked AS (
    SELECT p.*,c.name AS category_name,s.name AS master_supplier_name,
      CASE ${expiryVisible ? '''WHEN (
        (p.stock_tracking_enabled=1 AND EXISTS(SELECT 1 FROM stock_batches b
          WHERE b.product_id=p.id AND b.remaining_quantity>0 AND b.expiry_date<=?)) OR
        (p.stock_tracking_enabled=0 AND p.expiry_enabled=1 AND p.reference_expiry_date<=?)) THEN 0''' : ''}
      WHEN p.stock_tracking_enabled=1 AND p.stock_quantity=0 THEN 1 ELSE 2 END AS warehouse_rank $managedProjection
      ${popular ? ',COALESCE(stats.receipts,0) AS popularity_receipts,COALESCE(stats.net_quantity,0) AS popularity_units' : ''}
    FROM products p LEFT JOIN categories c ON c.id=p.category_id
    LEFT JOIN suppliers s ON s.id=p.master_supplier_id
    ${popular ? 'LEFT JOIN cashier_product_popularity stats ON stats.product_id=p.id' : ''}
    WHERE ${conditions.join(' AND ')}
    ), eligible AS (SELECT * FROM ranked
      ${stockRules.isEmpty ? '' : 'WHERE ${stockRules.join(' AND ')}'})
    ${shortlist == null || ids != null ? '' : ', search_typos AS(${shortlist.sql})'}
    ${score == null ? '' : ', matches AS (SELECT p.*,${score.sql} AS search_relevance FROM $verification)'}
    SELECT p.* FROM ${score == null ? 'eligible' : 'matches'} p
    ${outer.isEmpty ? '' : 'WHERE ${outer.join(' AND ')}'}
    ${selectionOnly ? '' : 'ORDER BY $sort LIMIT ?'}''', values);
}

/// One aggregate platform call enriches up to200 authorized rows. Both detail
/// and browsing use MIN(physical, eligible batches), never qty-minus-expired
/// which would sell an unallocated legacy balance as if its expiry were known.
Future<List<InventoryProduct>> warehouseProductsOn(
  DatabaseExecutor db,
  List<Map<String, Object?>> rows,
  String today, {
  bool reserveStock = false,
  int expiryDays = defaultExpiryWarningDays,
  bool expiryVisible = true,
  bool groupChoices = false,
  Map<String, List<ProductUnit>> unitsByProduct = const {},
}) async {
  if (rows.isEmpty) return const [];
  if (rows.length > 200) throw RangeError.range(rows.length, 1, 200);
  final ids = rows.map((r) => r['id']).toList(),
      marks = List.filled(rows.length, '?').join(',');
  final upcoming = expiryThrough(today, expiryDays);
  final reserved = reserveStock ? 'COALESCE(r.quantity,0)' : '0';
  final batches = await db.rawQuery(
    '''SELECT b.product_id,
    SUM(CASE WHEN expiry_date<=? THEN remaining_quantity ELSE 0 END) AS expired,
    SUM(CASE WHEN expiry_date IS NULL THEN remaining_quantity ELSE 0 END) AS undated,
    SUM(CASE WHEN expiry_date IS NULL OR expiry_date>? THEN remaining_quantity-$reserved ELSE 0 END) AS eligible,
    SUM(CASE WHEN expiry_date>? AND expiry_date<=? THEN remaining_quantity ELSE 0 END) AS upcoming,
    SUM($reserved) AS reserved
    FROM stock_batches b
    ${reserveStock ? 'LEFT JOIN supplier_stock_reserved_batches r ON r.batch_id=b.id' : ''}
    WHERE b.product_id IN($marks) AND remaining_quantity>0 GROUP BY b.product_id''',
    [today, today, today, upcoming, ...ids],
  );
  final byId = {for (final b in batches) b['product_id']: b};
  final labels = await productGroupLabels(db, rows);
  final alternatives = groupChoices
      ? await activeGroupAlternativesOn(db, rows)
      : const <Object?>{};

  return List.unmodifiable(
    rows.map((source) {
      final row = Map<String, Object?>.of(source),
          b = byId[row['id']],
          tracked = row['stock_tracking_enabled'] != 0,
          expiry = row['expiry_enabled'] == 1,
          quantity = row['stock_quantity'] as int;
      if (alternatives.contains(row['product_group_id'])) {
        row['group_alternatives'] = 1;
      }
      final reference = row['reference_expiry_date'] as String?;
      if (labels[row['id']] case final label?) {
        row['group_display_name'] = label;
      }
      final referenceExpired =
          !tracked &&
          expiry &&
          reference != null &&
          reference.compareTo(today) <= 0;
      row['reference_expired'] = referenceExpired ? 1 : 0;
      final held = tracked ? (b?['reserved'] as int?) ?? 0 : 0;
      var saleable = held <= quantity ? quantity - held : 0;
      final expired = tracked ? ((b?['expired'] as int?) ?? 0) : 0;
      if (tracked && (expiry || expired > 0)) {
        final eligible = (b?['eligible'] as int?) ?? 0;
        if (eligible < saleable) saleable = eligible;
      }
      return InventoryProduct(
        row,
        saleable: referenceExpired ? 0 : saleable,
        expired: expired,
        undated: tracked && expiry ? ((b?['undated'] as int?) ?? 0) : 0,
        nearExpiry: expiryVisible && tracked
            ? ((b?['upcoming'] as int?) ?? 0)
            : 0,
        expiryVisible: expiryVisible,
        held: held,
        units: unitsByProduct[row['id']] ?? const [],
      );
    }),
  );
}
