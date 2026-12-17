import 'package:sqflite/sqflite.dart';
import '../../core/domain/app_error.dart';
import '../../core/domain/value_types.dart';
import '../../core/domain/unit_search_terms.dart';
import '../../features/catalog/domain/product_selection_filter.dart';
import '../database/product_selection_schema.dart';
import 'query_support.dart';

/// EXISTS preserves one row per product under many-to-many supplier links.
SqlQuery selectionWhere(ProductSelectionFilter filter, {String alias = 'p'}) {
  final prefix = alias.isEmpty ? '' : '$alias.';
  final clauses = <String>[];
  final args = <Object?>[];
  if (filter.supplierId != null) {
    clauses.add(
      'EXISTS(SELECT 1 FROM product_suppliers link WHERE link.product_id=${alias.isEmpty ? 'products.' : prefix}id AND link.supplier_id=?)',
    );
    args.add(filter.supplierId!.value);
  }
  if (filter.categoryId != null) {
    clauses.add('${prefix}category_id=?');
    args.add(filter.categoryId!.value);
  }
  if (filter.dimension != null) {
    clauses.add('${selectionDimensionSql(prefix)}=?');
    args.add(filter.dimension!.name);
  }
  if (filter.minimumBaseMilli != null) {
    clauses.add('${selectionSizeSql(prefix)}>=?');
    args.add(filter.minimumBaseMilli);
  }
  if (filter.maximumBaseMilli != null) {
    clauses.add('${selectionSizeSql(prefix)}<=?');
    args.add(filter.maximumBaseMilli);
  }
  if (filter.packagingName case final name?) {
    final options = unitSearchAlternatives(name);
    final marks = List.filled(options.length, '?').join(',');
    final use = filter.packagingUse == UnitSelectionUse.sale
        ? 'sale_enabled'
        : 'purchase_enabled';
    final price = '${prefix}selling_price_rupiah';
    const bound = Money.maxAmountMinor;
    final shelfPrice =
        '''CASE WHEN $price>$bound/u.factor THEN min(coalesce(u.price_minor,${bound + 1}),${bound + 1})
        ELSE min(coalesce(u.price_minor,$price*u.factor),$price*u.factor) END''';
    clauses.add(
      '''EXISTS(SELECT 1 FROM product_units u JOIN store_feature_policy f ON f.id=1 AND f.packaging_visible=1
      WHERE u.product_id=${alias.isEmpty ? 'products.' : prefix}id AND u.active=1 AND u.$use=1
      AND (lower(trim(u.label)) IN($marks) OR lower(trim(u.alias)) IN($marks)
        OR (lower(trim(u.label)) GLOB '* [0-9]*' AND rtrim(rtrim(lower(trim(u.label)),'0123456789')) IN($marks)))
      ${filter.pricePerPackaging && filter.minimumPriceMinor != null ? 'AND ($shelfPrice)>=?' : ''}
      ${filter.pricePerPackaging && filter.maximumPriceMinor != null ? 'AND ($shelfPrice)<=?' : ''})''',
    );
    args.addAll([
      ...options,
      ...options,
      ...options,
      if (filter.pricePerPackaging) ...[
        ?filter.minimumPriceMinor,
        ?filter.maximumPriceMinor,
      ],
    ]);
  }
  if (!filter.pricePerPackaging && filter.minimumPriceMinor != null) {
    clauses.add('${prefix}selling_price_rupiah>=?');
    args.add(filter.minimumPriceMinor);
  }
  if (!filter.pricePerPackaging && filter.maximumPriceMinor != null) {
    clauses.add('${prefix}selling_price_rupiah<=?');
    args.add(filter.maximumPriceMinor);
  }
  return SqlQuery(clauses.isEmpty ? '1=1' : clauses.join(' AND '), args);
}

Future<int> selectionEpochOn(DatabaseExecutor db, int schema) async =>
    schema < 56
    ? 0
    : (await db.query(
            'catalog_filter_epoch',
            columns: ['revision'],
            where: 'id=1',
          )).single['revision']
          as int;

/// Deleted/archived choices are errors, never a reason to broaden the query.
Future<void> validateSelectionOn(
  DatabaseExecutor db,
  ProductSelectionFilter filter,
  int schema,
) async {
  if (!filter.active) return;
  if (schema < 56) throw const AppError('selectionUnavailable');
  if (filter.packagingName != null && schema < 68) {
    throw const AppError('m511UnitsDisabled');
  }
  for (final choice in [
    ('suppliers', filter.supplierId),
    ('categories', filter.categoryId),
  ]) {
    if (choice.$2 != null &&
        (await db.query(
          choice.$1,
          columns: ['id'],
          where: 'id=? AND is_deleted=0',
          whereArgs: [choice.$2!.value],
          limit: 1,
        )).isEmpty) {
      throw const AppError('selectionMasterUnavailable');
    }
  }
  if (filter.currencyCode != null &&
      (await db.query(
            'store_settings',
            columns: ['currency_code'],
            where: 'id=1',
          )).single['currency_code'] !=
          filter.currencyCode) {
    throw const AppError('selectionCurrencyChanged');
  }
}

/// Bounded, public name/ID lookup. Never exposes supplier contact/financial data.
Future<Map<String, dynamic>> selectionMastersOn(
  DatabaseExecutor db, {
  required String kind,
  String query = '',
  Map<String, dynamic>? after,
  required int schema,
  required int generation,
  String? selectedId,
}) async {
  if (schema < 56) throw const AppError('selectionUnavailable');
  if (!['supplier', 'category'].contains(kind) || query.length > 200) {
    throw const AppError('selectionInvalid');
  }
  final epoch = await selectionEpochOn(db, schema),
      normalized = normalizeName(query),
      end = prefixEnd(normalizeName(query));
  if (selectedId != null) {
    EntityId(selectedId);
    final rows = await db.query(
      kind == 'supplier' ? 'suppliers' : 'categories',
      columns: ['id', 'name'],
      where: 'id=? AND is_deleted=0',
      whereArgs: [selectedId],
      limit: 1,
    );
    return {'items': rows, 'after': null};
  }
  if (after != null &&
      (after['kind'] != kind ||
          after['query'] != normalized ||
          after['epoch'] != epoch ||
          after['generation'] != generation)) {
    throw const AppError('selectionOptionsChanged');
  }
  final where = <String>['is_deleted=0', 'normalized_name COLLATE BINARY>=?'];
  final args = <Object?>[normalized];
  if (end != null) {
    where.add('normalized_name COLLATE BINARY<?');
    args.add(end);
  }
  if (after != null) {
    where.add('(normalized_name COLLATE BINARY,id COLLATE BINARY)>(?,?)');
    args.addAll([
      after['name'] as String,
      EntityId(after['id'] as String).value,
    ]);
  }
  final rows = await db.query(
    kind == 'supplier' ? 'suppliers' : 'categories',
    columns: ['id', 'name', 'normalized_name'],
    where: where.join(' AND '),
    whereArgs: args,
    orderBy: 'normalized_name COLLATE BINARY,id COLLATE BINARY',
    limit: 26,
  );
  final page = rows.take(25).toList();
  return {
    'items': [
      for (final row in page) {'id': row['id'], 'name': row['name']},
    ],
    'after': rows.length > 25
        ? {
            'kind': kind,
            'query': normalized,
            'epoch': epoch,
            'generation': generation,
            'name': page.last['normalized_name'],
            'id': page.last['id'],
          }
        : null,
  };
}
