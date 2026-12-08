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
