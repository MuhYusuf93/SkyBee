/// Group aliases participate in manual search and share the catalogue epoch.
/// Existing SKU aliases and identifiers keep their old resolution paths.
final deepSearchSchema = <String>[
  '''CREATE TABLE product_group_aliases(
    normalized_alias TEXT PRIMARY KEY NOT NULL COLLATE BINARY
      CHECK(length(normalized_alias) BETWEEN 2 AND 80),
    group_id TEXT NOT NULL REFERENCES product_groups(id) ON DELETE RESTRICT)''',
  'CREATE INDEX product_group_aliases_by_group ON product_group_aliases(group_id,normalized_alias)',
  for (final table in [
    'product_groups',
    'product_group_variants',
    'product_group_aliases',
  ])
    for (final event in ['INSERT', 'UPDATE', 'DELETE'])
      '''CREATE TRIGGER search_epoch_${table}_${event.toLowerCase()}
        AFTER $event ON $table
        BEGIN UPDATE cashier_search_versions
          SET catalogue_epoch=catalogue_epoch+1 WHERE id=1; END''',
];

// Only facts read by the matcher or its metadata filters change membership.
// Stock-dependent Warehouse scopes also keep using the catalogue epoch.
const _membershipColumns = [
  'id',
  'is_deleted',
  'normalized_name',
  'compact_name',
  'sku',
  'barcode',
  'selling_price_rupiah',
  'category_id',
  'product_group_id',
  'product_group_variant_id',
  'product_group_distinction_key',
  'size_ons_milli',
  'size_unit',
  'size_milli',
];

final deepMembershipSchema = <String>[
  'CREATE TABLE deep_membership_epoch(id INTEGER PRIMARY KEY CHECK(id=1), revision INTEGER NOT NULL)',
  'INSERT INTO deep_membership_epoch VALUES(1,0)',
  for (final operation in ['INSERT', 'DELETE'])
    'CREATE TRIGGER deep_membership_products_${operation.toLowerCase()} AFTER $operation ON products '
        'BEGIN UPDATE deep_membership_epoch SET revision=revision+1 WHERE id=1; END',
  '''CREATE TRIGGER deep_membership_products_update
    AFTER UPDATE OF ${_membershipColumns.join(',')} ON products
    WHEN ${_membershipColumns.map((c) => 'OLD.$c IS NOT NEW.$c').join(' OR ')}
    BEGIN UPDATE deep_membership_epoch SET revision=revision+1 WHERE id=1; END''',
  for (final table in [
    'categories',
    'product_aliases',
    'product_groups',
    'product_group_variants',
    'product_group_aliases',
  ])
    for (final operation in ['INSERT', 'UPDATE', 'DELETE'])
      '''CREATE TRIGGER deep_membership_${table}_${operation.toLowerCase()}
        AFTER $operation ON $table
        BEGIN UPDATE deep_membership_epoch SET revision=revision+1 WHERE id=1; END''',
];
