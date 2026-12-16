/// Versioned promotion definitions and draft/posted price facts. Existing
/// wholesale prices and promotions remain the canonical legacy source.
const adaptivePricingSchema = [
  '''ALTER TABLE store_feature_policy ADD COLUMN adaptive_pricing_flags
     INTEGER NOT NULL DEFAULT 0 CHECK(adaptive_pricing_flags BETWEEN 0 AND 127)''',
  'ALTER TABLE cart_drafts ADD COLUMN adaptive_quote_json TEXT',
  'ALTER TABLE sale_transaction_items ADD COLUMN adaptive_price_json TEXT',
  '''CREATE TABLE pricing_categories (
      id TEXT PRIMARY KEY NOT NULL, name TEXT NOT NULL,
      normalized_name TEXT NOT NULL, position INTEGER NOT NULL DEFAULT 0,
      basis_points INTEGER NOT NULL CHECK(basis_points BETWEEN 0 AND 10000),
      revision INTEGER NOT NULL CHECK(revision>0),
      archived INTEGER NOT NULL CHECK(archived IN (0,1))) WITHOUT ROWID''',
  '''CREATE UNIQUE INDEX pricing_category_name ON pricing_categories(normalized_name)
      WHERE archived=0''',
  '''CREATE INDEX pricing_category_order ON pricing_categories
      (archived,position,normalized_name,id)''',
  '''ALTER TABLE customers ADD COLUMN pricing_category_id TEXT
      REFERENCES pricing_categories(id) ON DELETE RESTRICT''',
  'CREATE INDEX customers_pricing_category ON customers(pricing_category_id)',
  '''CREATE TABLE pricing_category_rules (
      pricing_category_id TEXT NOT NULL REFERENCES pricing_categories(id),
      scope TEXT NOT NULL CHECK(scope IN ('sku','category')),
      scope_id TEXT NOT NULL, kind TEXT NOT NULL CHECK(kind IN ('percent','price','excluded')),
      value INTEGER NOT NULL CHECK(value BETWEEN 0 AND 9007199254740991),
      CHECK(scope='sku' OR kind='excluded'),
      CHECK(kind<>'percent' OR value<=10000),
      CHECK(kind<>'excluded' OR value=0),
      PRIMARY KEY(pricing_category_id,scope,scope_id)) WITHOUT ROWID''',
  'CREATE INDEX pricing_category_scope ON pricing_category_rules(scope,scope_id)',
  '''CREATE TABLE pricing_wholesale_tiers (
      product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
      minimum INTEGER NOT NULL CHECK(minimum BETWEEN 1 AND 9007199254740991),
      price INTEGER NOT NULL CHECK(price BETWEEN 0 AND 9007199254740991),
      PRIMARY KEY(product_id,minimum)) WITHOUT ROWID''',
  '''CREATE TABLE pricing_promotions (
      id TEXT PRIMARY KEY NOT NULL, version INTEGER NOT NULL CHECK(version>0),
      name TEXT NOT NULL, normalized_name TEXT NOT NULL,
      active INTEGER NOT NULL CHECK(active IN (0,1)),
      archived INTEGER NOT NULL CHECK(archived IN (0,1) AND (archived=0 OR active=0)),
      FOREIGN KEY(id,version) REFERENCES pricing_promotion_versions(id,version)
        DEFERRABLE INITIALLY DEFERRED) WITHOUT ROWID''',
  '''CREATE INDEX pricing_promotion_order
      ON pricing_promotions(archived,normalized_name,id)''',
  '''CREATE TABLE pricing_promotion_versions (
      id TEXT NOT NULL REFERENCES pricing_promotions(id)
        DEFERRABLE INITIALLY DEFERRED,
      version INTEGER NOT NULL CHECK(version>0), definition TEXT NOT NULL,
      created_at INTEGER NOT NULL, PRIMARY KEY(id,version)) WITHOUT ROWID''',
  '''CREATE TABLE pricing_promotion_scopes (
      scope TEXT NOT NULL CHECK(scope IN ('sku','group','category','all')),
      scope_id TEXT NOT NULL, promotion_id TEXT NOT NULL REFERENCES pricing_promotions(id),
      PRIMARY KEY(scope,scope_id,promotion_id)) WITHOUT ROWID''',
  'CREATE INDEX pricing_promotion_scope_id ON pricing_promotion_scopes(promotion_id)',
  '''CREATE TRIGGER pricing_version_immutable BEFORE UPDATE ON pricing_promotion_versions
     BEGIN SELECT RAISE(ABORT,'immutable_pricing_version'); END''',
  '''CREATE TRIGGER adaptive_price_immutable BEFORE UPDATE OF adaptive_price_json
     ON sale_transaction_items WHEN OLD.adaptive_price_json IS NOT NEW.adaptive_price_json
     BEGIN SELECT RAISE(ABORT,'immutable_adaptive_price'); END''',
];
