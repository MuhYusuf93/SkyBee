final loyaltySchema = <String>[
  "ALTER TABLE customers ADD COLUMN loyalty_category_mode TEXT NOT NULL DEFAULT 'manual' CHECK(loyalty_category_mode IN ('manual','automatic','none'))",
  "ALTER TABLE cart_draft_items ADD COLUMN price_choice TEXT NOT NULL DEFAULT 'automatic' CHECK(price_choice IN ('automatic','general','retail'))",
  'ALTER TABLE sale_returns ADD COLUMN loyalty_ranges TEXT',
  'ALTER TABLE sale_returns ADD COLUMN loyalty_points INTEGER NOT NULL DEFAULT 0 CHECK(loyalty_points BETWEEN 0 AND 1000000000)',
  'ALTER TABLE cart_drafts ADD COLUMN redeem_points INTEGER NOT NULL DEFAULT 0 CHECK(redeem_points BETWEEN 0 AND 1000000000)',
  "ALTER TABLE pricing_category_rules ADD COLUMN minimum_units INTEGER CHECK(minimum_units IS NULL OR (scope='sku' AND minimum_units BETWEEN 1 AND 1000000))",
  '''CREATE TABLE loyalty_programs (
    revision INTEGER PRIMARY KEY CHECK(revision>0),
    definition TEXT NOT NULL,
    created_at INTEGER NOT NULL
  )''',
  '''CREATE TABLE loyalty_sales (
    sale_transaction_id TEXT PRIMARY KEY REFERENCES sale_transactions(id),
    member_id TEXT NOT NULL REFERENCES customers(id),
    revision INTEGER NOT NULL REFERENCES loyalty_programs(revision),
    tier_name TEXT,
    category_id TEXT REFERENCES pricing_categories(id),
    category_source TEXT NOT NULL CHECK(category_source IN ('manual','automatic','none')),
    earn_step INTEGER NOT NULL CHECK(earn_step>=0),
    earn_rate INTEGER NOT NULL CHECK(earn_rate>=0),
    multiplier INTEGER NOT NULL CHECK(multiplier BETWEEN 100 AND 10000),
    expiry_months INTEGER NOT NULL CHECK(expiry_months IN (0,3,6,12)),
    time_zone TEXT NOT NULL,
    initial_points INTEGER NOT NULL CHECK(initial_points>=0),
    initially_pending INTEGER NOT NULL CHECK(initially_pending IN (0,1)),
    redeemed INTEGER NOT NULL CHECK(redeemed>=0),
    discount_minor INTEGER NOT NULL CHECK(discount_minor>=0)
  )''',
  'CREATE INDEX loyalty_sales_member ON loyalty_sales(member_id,sale_transaction_id)',
  '''CREATE TABLE loyalty_accounts (
    member_id TEXT PRIMARY KEY REFERENCES customers(id),
    balance INTEGER NOT NULL CHECK(balance BETWEEN -9007199254740991 AND 9007199254740991)
  )''',
  '''CREATE TABLE loyalty_lots (
    id TEXT PRIMARY KEY,
    member_id TEXT NOT NULL REFERENCES customers(id),
    sale_transaction_id TEXT REFERENCES loyalty_sales(sale_transaction_id),
    created_at INTEGER NOT NULL,
    expires_at INTEGER,
    remaining INTEGER NOT NULL CHECK(remaining>=0),
    CHECK(expires_at IS NULL OR expires_at>=0)
  )''',
  '''CREATE INDEX loyalty_lots_available ON loyalty_lots
    (member_id, (expires_at IS NULL), expires_at, created_at, id) WHERE remaining>0''',
  '''CREATE INDEX loyalty_lots_sale ON loyalty_lots
    (sale_transaction_id,created_at,id) WHERE sale_transaction_id IS NOT NULL''',
  '''CREATE TABLE loyalty_ledger (
    id TEXT PRIMARY KEY,
    member_id TEXT NOT NULL REFERENCES customers(id),
    sale_transaction_id TEXT REFERENCES loyalty_sales(sale_transaction_id),
    lot_id TEXT REFERENCES loyalty_lots(id),
    source_lot_id TEXT REFERENCES loyalty_lots(id),
    operation TEXT NOT NULL,
    kind TEXT NOT NULL CHECK(kind IN ('earn','redeem','reverse','expiry','restore','adjust','offset')),
    points INTEGER NOT NULL CHECK(points BETWEEN -1000000000 AND 1000000000),
    lot_delta INTEGER NOT NULL DEFAULT 0,
    offset_points INTEGER NOT NULL DEFAULT 0 CHECK(offset_points>=0),
    created_at INTEGER NOT NULL,
    revision INTEGER REFERENCES loyalty_programs(revision),
    actor TEXT NOT NULL CHECK(actor IN ('owner','cashier','system')),
    reason TEXT,
    CHECK(lot_id IS NOT NULL OR lot_delta=0),
    CHECK((kind='restore')=(source_lot_id IS NOT NULL))
  )''',
  'CREATE INDEX loyalty_ledger_member ON loyalty_ledger(member_id,created_at DESC,id DESC)',
  'CREATE INDEX loyalty_ledger_sale ON loyalty_ledger(sale_transaction_id,kind,id)',
  'CREATE INDEX loyalty_ledger_operation ON loyalty_ledger(member_id,kind,operation)',
  'CREATE INDEX loyalty_ledger_lot ON loyalty_ledger(lot_id,kind,id)',
  '''CREATE TRIGGER loyalty_ledger_post AFTER INSERT ON loyalty_ledger BEGIN
    INSERT INTO loyalty_accounts(member_id,balance) VALUES(NEW.member_id, NEW.points)
      ON CONFLICT(member_id) DO UPDATE SET balance=balance+NEW.points;
    UPDATE loyalty_lots SET remaining=remaining+NEW.lot_delta
      WHERE id=NEW.lot_id AND member_id=NEW.member_id;
  END''',
  '''CREATE TABLE loyalty_sale_progress (
    sale_transaction_id TEXT PRIMARY KEY REFERENCES loyalty_sales(sale_transaction_id),
    awarded INTEGER NOT NULL CHECK(awarded>=0),
    restored INTEGER NOT NULL CHECK(restored>=0)
  )''',
  '''CREATE TABLE loyalty_tier_state (
    member_id TEXT PRIMARY KEY REFERENCES customers(id),
    version_key TEXT NOT NULL,
    tier_id TEXT,
    tier_name TEXT,
    grace_until INTEGER,
    evaluated_at INTEGER NOT NULL,
    current_until INTEGER NOT NULL,
    spent INTEGER NOT NULL CHECK(spent>=0),
    sales INTEGER NOT NULL CHECK(sales>=0),
    days INTEGER NOT NULL CHECK(days>=0)
  )''',
  '''CREATE TABLE loyalty_tier_history (
    id TEXT PRIMARY KEY,
    member_id TEXT NOT NULL REFERENCES customers(id),
    revision INTEGER NOT NULL REFERENCES loyalty_programs(revision),
    from_tier TEXT,
    to_tier TEXT,
    from_name TEXT,
    to_name TEXT,
    reason TEXT NOT NULL,
    sale_transaction_id TEXT REFERENCES sale_transactions(id),
    grace_until INTEGER,
    created_at INTEGER NOT NULL
  )''',
  'CREATE INDEX loyalty_tier_history_member ON loyalty_tier_history(member_id,created_at DESC,id DESC)',
  for (final table in [
    'loyalty_programs',
    'loyalty_ledger',
    'loyalty_sales',
    'loyalty_tier_history',
  ])
    for (final event in ['UPDATE', 'DELETE'])
      '''CREATE TRIGGER ${table}_no_${event.toLowerCase()} BEFORE $event ON $table
         BEGIN SELECT RAISE(ABORT,'loyalty_append_only'); END''',
];
