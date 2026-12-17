/// V68 keeps the purchase-only legacy box available to existing workflows.
/// Its compatibility columns are the only writers of the migrated unit.
final productUnitsSchema = <String>[
  '''CREATE TABLE product_units (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    label TEXT NOT NULL CHECK(length(trim(label))>0),
    alias TEXT CHECK(alias IS NULL OR length(trim(alias))>0),
    factor INTEGER NOT NULL CHECK(typeof(factor)='integer' AND factor>0),
    price_minor INTEGER CHECK(price_minor IS NULL OR
      (typeof(price_minor)='integer' AND price_minor>=0)),
    barcode TEXT UNIQUE CHECK(barcode IS NULL OR
      (length(barcode) BETWEEN 1 AND 256 AND barcode=trim(barcode))),
    active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1)),
    purchase_enabled INTEGER NOT NULL CHECK(purchase_enabled IN (0,1)),
    sale_enabled INTEGER NOT NULL CHECK(sale_enabled IN (0,1)),
    revision INTEGER NOT NULL DEFAULT 0 CHECK(typeof(revision)='integer' AND revision>=0),
    legacy INTEGER NOT NULL DEFAULT 0 CHECK(legacy IN (0,1)),
    CHECK(purchase_enabled=1 OR sale_enabled=1),
    CHECK((legacy=0 AND id<>product_id) OR
      (legacy=1 AND id=product_id AND purchase_enabled=1 AND sale_enabled=0 AND
       alias IS NULL AND barcode IS NULL AND price_minor IS NULL))
  )''',
  'CREATE INDEX product_units_product ON product_units(product_id,active,id)',
  'CREATE INDEX product_units_label_search ON product_units(lower(trim(label)),product_id)',
  'CREATE INDEX product_units_alias_search ON product_units(lower(trim(alias)),product_id) WHERE alias IS NOT NULL',
  "CREATE INDEX product_units_family_search ON product_units(rtrim(rtrim(lower(trim(label)),'0123456789')),product_id)",
  '''CREATE TRIGGER product_unit_policy_epoch AFTER UPDATE OF packaging_visible ON store_feature_policy
      WHEN OLD.packaging_visible IS NOT NEW.packaging_visible BEGIN
        UPDATE cashier_search_versions SET catalogue_epoch=catalogue_epoch+1 WHERE id=1;
        UPDATE catalog_filter_epoch SET revision=revision+1 WHERE id=1;
      END''',
  // Reject corrupt pairs instead of treating an invalid box as a base unit.
  '''CREATE TABLE v68_legacy_pack_check (invalid_count INTEGER CHECK(invalid_count=0))''',
  '''INSERT INTO v68_legacy_pack_check
    SELECT COUNT(*) FROM products WHERE (pack_label IS NULL)<>(pack_size IS NULL)
       OR (pack_size IS NOT NULL AND (typeof(pack_size)<>'integer' OR pack_size<=0
           OR typeof(pack_label)<>'text' OR length(trim(pack_label))=0))''',
  'DROP TABLE v68_legacy_pack_check',
  '''INSERT INTO product_units(id,product_id,label,factor,purchase_enabled,sale_enabled,legacy)
    SELECT id,id,pack_label,pack_size,1,0,1 FROM products WHERE pack_size IS NOT NULL''',
  for (final event in ['INSERT', 'UPDATE OF pack_label,pack_size'])
    '''CREATE TRIGGER product_units_legacy_${event == 'INSERT' ? 'insert' : 'update'}
      AFTER $event ON products WHEN NEW.pack_size IS NOT NULL BEGIN
      INSERT INTO product_units(id,product_id,label,factor,purchase_enabled,sale_enabled,legacy)
        VALUES(NEW.id,NEW.id,NEW.pack_label,NEW.pack_size,1,0,1)
        ON CONFLICT(id) DO UPDATE SET label=excluded.label,factor=excluded.factor,
          active=1,revision=product_units.revision+1
        WHERE legacy=1 AND (active=0 OR label IS NOT excluded.label OR factor IS NOT excluded.factor);
    END''',
  '''CREATE TRIGGER product_units_legacy_disable AFTER UPDATE OF pack_label,pack_size ON products
    WHEN NEW.pack_size IS NULL AND OLD.pack_size IS NOT NULL BEGIN
      UPDATE product_units SET active=0,revision=revision+1 WHERE id=NEW.id AND legacy=1;
    END''',
  for (final event in ['INSERT', 'UPDATE OF barcode'])
    '''CREATE TRIGGER product_units_code_${event == 'INSERT' ? 'insert' : 'update'}
      BEFORE $event ON product_units WHEN NEW.barcode IS NOT NULL AND EXISTS (
        SELECT 1 FROM products WHERE sku=NEW.barcode OR barcode=NEW.barcode
      ) BEGIN SELECT RAISE(ABORT,'product_unit_code_conflict'); END''',
  for (final event in ['INSERT', 'UPDATE OF sku,barcode'])
    '''CREATE TRIGGER products_unit_code_${event == 'INSERT' ? 'insert' : 'update'}
      BEFORE $event ON products WHEN EXISTS (
        SELECT 1 FROM product_units WHERE barcode=NEW.sku OR barcode=NEW.barcode
      ) BEGIN SELECT RAISE(ABORT,'product_unit_code_conflict'); END''',
  for (final table in ['receipt_draft_lines', 'stock_receipt_items']) ...[
    "ALTER TABLE $table ADD COLUMN product_unit_id TEXT CHECK(product_unit_id IS NULL OR length(product_unit_id)=36)",
    "ALTER TABLE $table ADD COLUMN product_unit_revision INTEGER CHECK(product_unit_revision IS NULL OR (typeof(product_unit_revision)='integer' AND product_unit_revision>=0 AND product_unit_id IS NOT NULL))",
  ],
  'ALTER TABLE cart_draft_items ADD COLUMN unit_selections_json TEXT',
  "ALTER TABLE sale_transaction_items ADD COLUMN base_unit_snapshot TEXT CHECK(base_unit_snapshot IS NULL OR length(trim(base_unit_snapshot)) BETWEEN 1 AND 80)",
  'ALTER TABLE sale_return_items ADD COLUMN product_unit_id TEXT CHECK(product_unit_id IS NULL OR length(product_unit_id)=36)',
  'ALTER TABLE sale_return_items ADD COLUMN unit_ranges_json TEXT',
  'ALTER TABLE stocktake_observations ADD COLUMN unit_counts_json TEXT',
  '''CREATE TABLE stock_receipt_groups (
    operation_key TEXT PRIMARY KEY NOT NULL,
    payload_hash TEXT NOT NULL CHECK(length(payload_hash)=64)
  ) WITHOUT ROWID''',
];
