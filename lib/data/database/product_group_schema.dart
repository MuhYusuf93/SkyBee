/// Grouping never rewrites legacy product facts. Archived SKUs reserve their
/// combinations so undo and restore cannot collide with a newly created SKU.
const productGroupSchema = [
  '''ALTER TABLE store_feature_policy ADD COLUMN product_groups_enabled
    INTEGER NOT NULL DEFAULT 0 CHECK(product_groups_enabled IN (0,1))''',
  '''ALTER TABLE store_feature_policy ADD COLUMN product_variants_enabled
    INTEGER NOT NULL DEFAULT 1 CHECK(product_variants_enabled IN (0,1))''',
  '''ALTER TABLE store_feature_policy ADD COLUMN product_multi_size_enabled
    INTEGER NOT NULL DEFAULT 1 CHECK(product_multi_size_enabled IN (0,1))''',
  '''CREATE TABLE product_groups(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 200),
    attribute_label TEXT CHECK(length(trim(attribute_label)) BETWEEN 1 AND 80),
    revision INTEGER NOT NULL DEFAULT 1 CHECK(revision>=1),
    archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0,1)))''',
  '''CREATE TABLE product_group_variants(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    group_id TEXT NOT NULL REFERENCES product_groups(id) ON DELETE RESTRICT,
    label TEXT NOT NULL CHECK(length(trim(label)) BETWEEN 1 AND 80),
    normalized_label TEXT NOT NULL CHECK(length(normalized_label)>0),
    UNIQUE(group_id, normalized_label))''',
  '''ALTER TABLE products ADD COLUMN product_group_id TEXT
    REFERENCES product_groups(id) ON DELETE RESTRICT''',
  '''ALTER TABLE products ADD COLUMN product_group_variant_id TEXT
    REFERENCES product_group_variants(id) ON DELETE RESTRICT''',
  '''ALTER TABLE products ADD COLUMN product_group_distinction TEXT
    CHECK(length(trim(product_group_distinction)) BETWEEN 1 AND 80)''',
  '''ALTER TABLE products ADD COLUMN product_group_distinction_key TEXT''',
  '''CREATE INDEX product_groups_browse
    ON product_groups(archived, name COLLATE NOCASE, id COLLATE BINARY)''',
  '''CREATE INDEX products_group_browse
    ON products(product_group_id, is_deleted, name COLLATE NOCASE, id COLLATE BINARY)
    WHERE product_group_id IS NOT NULL''',
  '''CREATE INDEX products_group_variant ON products(product_group_variant_id)
    WHERE product_group_variant_id IS NOT NULL''',
  // Thousandths of g/ml: ons=100g, kg=1000g and l=1000ml. Absent size,
  // mass and volume remain separate dimensions even at the same magnitude.
  '''CREATE UNIQUE INDEX products_group_combination ON products(
    product_group_id, coalesce(product_group_variant_id, ''),
    CASE WHEN size_ons_milli IS NOT NULL OR size_unit IN ('g','kg') THEN 'mass'
         WHEN size_unit IN ('ml','l') THEN 'volume' ELSE '' END,
    CASE WHEN size_ons_milli IS NOT NULL THEN size_ons_milli * 100
         WHEN size_unit IN ('kg','l') THEN size_milli * 1000
         ELSE coalesce(size_milli,0) END,
    coalesce(product_group_distinction_key,''))
    WHERE product_group_id IS NOT NULL''',
  _validateGroupInsert,
  _validateGroupUpdate,
];

const _validateGroupCondition = '''
    (NEW.product_group_id IS NULL AND
      (NEW.product_group_variant_id IS NOT NULL OR NEW.product_group_distinction IS NOT NULL))
    OR ((NEW.product_group_distinction IS NULL) <> (NEW.product_group_distinction_key IS NULL))
    OR NEW.product_group_distinction_key = ''
    OR (NEW.product_group_variant_id IS NOT NULL AND NOT EXISTS(
      SELECT 1 FROM product_group_variants v
      WHERE v.id=NEW.product_group_variant_id AND v.group_id=NEW.product_group_id))''';

const _validateGroupInsert =
    '''CREATE TRIGGER products_group_validate_insert
    BEFORE INSERT ON products WHEN $_validateGroupCondition
    BEGIN SELECT RAISE(ABORT,'invalid_product_group_membership'); END''';

const _validateGroupUpdate =
    '''CREATE TRIGGER products_group_validate_update
    BEFORE UPDATE OF product_group_id,product_group_variant_id,
      product_group_distinction,product_group_distinction_key ON products
    WHEN $_validateGroupCondition
    BEGIN SELECT RAISE(ABORT,'invalid_product_group_membership'); END''';
