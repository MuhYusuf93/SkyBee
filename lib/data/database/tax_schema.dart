/// V72 is additive. A null sale revision is historical, zero is explicitly off.
final taxSchema = [
  'ALTER TABLE store_feature_policy ADD COLUMN tax_enabled INTEGER NOT NULL DEFAULT 0 CHECK(tax_enabled IN (0,1))',
  'ALTER TABLE sale_transactions ADD COLUMN tax_revision INTEGER CHECK(tax_revision>=0)',
  'ALTER TABLE cart_drafts ADD COLUMN tax_review TEXT',
  '''CREATE TABLE tax_profiles(
    revision INTEGER PRIMARY KEY CHECK(revision>0), created_at INTEGER NOT NULL,
    actor TEXT NOT NULL CHECK(actor='owner'), definition TEXT NOT NULL CHECK(json_valid(definition)))''',
  '''CREATE TABLE tax_assignments(
    target TEXT NOT NULL, revision INTEGER NOT NULL REFERENCES tax_profiles(revision),
    rule_id TEXT, inclusive INTEGER CHECK(inclusive IN (0,1)),
    PRIMARY KEY(target,revision)) WITHOUT ROWID''',
  '''CREATE TABLE sale_taxes(
    sale_transaction_id TEXT NOT NULL REFERENCES sale_transactions(id),
    component TEXT NOT NULL, item_id TEXT UNIQUE REFERENCES sale_transaction_items(id),
    revision INTEGER NOT NULL REFERENCES tax_profiles(revision),
    snapshot TEXT NOT NULL CHECK(json_valid(snapshot)),
    basis INTEGER NOT NULL CHECK(basis>=0), dpp INTEGER NOT NULL CHECK(dpp>=0),
    included INTEGER NOT NULL CHECK(included BETWEEN 0 AND basis),
    added INTEGER NOT NULL CHECK(added>=0 AND (included=0 OR added=0)),
    rounding INTEGER NOT NULL CHECK(rounding BETWEEN 0 AND basis-included),
    CHECK((component='admin' AND item_id IS NULL) OR (component<>'admin' AND item_id IS NOT NULL)),
    PRIMARY KEY(sale_transaction_id,component)) WITHOUT ROWID''',
  '''CREATE TABLE return_taxes(
    sale_return_id TEXT NOT NULL REFERENCES sale_returns(id),
    sale_transaction_id TEXT NOT NULL, component TEXT NOT NULL,
    basis INTEGER NOT NULL CHECK(basis>=0), dpp INTEGER NOT NULL CHECK(dpp>=0),
    included INTEGER NOT NULL CHECK(included BETWEEN 0 AND basis),
    added INTEGER NOT NULL CHECK(added>=0), rounding INTEGER NOT NULL CHECK(rounding>=0),
    PRIMARY KEY(sale_return_id,component),
    FOREIGN KEY(sale_transaction_id,component) REFERENCES sale_taxes(sale_transaction_id,component)) WITHOUT ROWID''',
  'CREATE INDEX return_tax_source ON return_taxes(sale_transaction_id,component)',
  for (final table in [
    'tax_profiles',
    'tax_assignments',
    'sale_taxes',
    'return_taxes',
  ])
    for (final operation in ['UPDATE', 'DELETE'])
      '''CREATE TRIGGER ${table}_no_$operation BEFORE $operation ON $table
      BEGIN SELECT RAISE(ABORT,'immutable tax fact'); END''',
];
