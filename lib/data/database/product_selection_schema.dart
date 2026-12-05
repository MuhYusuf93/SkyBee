/// These exact expressions are shared by filters and their SQLite indexes.
/// Ons is the existing Indonesian 100 g metadata unit, not an ounce.
String selectionDimensionSql([String prefix = '']) =>
    "CASE WHEN ${prefix}size_ons_milli IS NOT NULL OR ${prefix}size_unit IN('g','kg') THEN 'weight' WHEN ${prefix}size_unit IN('ml','l') THEN 'volume' END";
String selectionSizeSql([String prefix = '']) =>
    'CASE WHEN ${prefix}size_ons_milli IS NOT NULL THEN ${prefix}size_ons_milli*100 WHEN ${prefix}size_unit IN(\'kg\',\'l\') THEN ${prefix}size_milli*1000 ELSE ${prefix}size_milli END';

final productSelectionSchema = <String>[
  'CREATE INDEX products_selection_price ON products(is_deleted,selling_price_rupiah,id COLLATE BINARY)',
  'CREATE INDEX products_selection_size ON products(is_deleted,${selectionDimensionSql()},${selectionSizeSql()},id COLLATE BINARY)',
  'CREATE TABLE catalog_filter_epoch(id INTEGER PRIMARY KEY CHECK(id=1),revision INTEGER NOT NULL DEFAULT 0 CHECK(revision>=0))',
  'INSERT INTO catalog_filter_epoch(id) VALUES(1)',
  for (final table in ['suppliers', 'categories', 'product_suppliers'])
    for (final operation in ['INSERT', 'UPDATE', 'DELETE'])
      'CREATE TRIGGER selection_${table}_${operation.toLowerCase()} AFTER $operation ON $table BEGIN UPDATE catalog_filter_epoch SET revision=revision+1 WHERE id=1; END',
];
