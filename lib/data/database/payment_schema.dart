/// V70 preserves existing collection and allocation IDs. Payment events
/// describe their actual instruments, independently of cash movements.
final paymentSchema = [
  '''CREATE TABLE payment_methods (
    id TEXT PRIMARY KEY NOT NULL,
    kind TEXT NOT NULL CHECK(kind IN ('cash','transfer','qris','debitCard','creditCard','wallet','other')),
    name TEXT NOT NULL CHECK(length(name) BETWEEN 1 AND 64),
    normalized_name TEXT NOT NULL UNIQUE,
    active INTEGER NOT NULL CHECK(active IN (0,1)),
    display_order INTEGER NOT NULL CHECK(display_order BETWEEN 0 AND 9999),
    icon TEXT NOT NULL CHECK(icon IN ('default','bank','card','wallet','qr')),
    destination TEXT NOT NULL CHECK(length(destination)<=100),
    notes TEXT NOT NULL CHECK(length(notes)<=300),
    revision INTEGER NOT NULL CHECK(revision>=0),
    fee_rule TEXT,
    CHECK(kind<>'cash' OR (id='cash' AND fee_rule IS NULL)),
    CHECK(id NOT IN ('cash','transfer','qris') OR (id=kind AND active=1))
  )''',
  '''INSERT INTO payment_methods VALUES
    ('cash','cash','Tunai','tunai',1,0,'default','','',0,NULL),
    ('qris','qris','QRIS','qris',1,0,'qr','','',0,NULL),
    ('transfer','transfer','Transfer','transfer',1,1,'bank','','',0,NULL)''',
  'CREATE INDEX payment_methods_active_order ON payment_methods(active,display_order,id)',
  '''CREATE TABLE payment_capabilities (
    id INTEGER PRIMARY KEY CHECK(id=1),
    custom_enabled INTEGER CHECK(custom_enabled IN (0,1)),
    fees_enabled INTEGER CHECK(fees_enabled IN (0,1)),
    revision INTEGER NOT NULL CHECK(revision>0)
  )''',
  '''CREATE TABLE payment_settings_history (
    id TEXT PRIMARY KEY NOT NULL,
    subject TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0),
    before_json TEXT, after_json TEXT NOT NULL, created_at INTEGER NOT NULL,
    UNIQUE(subject,revision)
  )''',
  '''CREATE TABLE payment_qris_assets (
    method_id TEXT PRIMARY KEY NOT NULL REFERENCES payment_methods(id),
    bytes BLOB NOT NULL CHECK(length(bytes) BETWEEN 1 AND 4194304),
    hash TEXT NOT NULL CHECK(length(hash)=64),
    width INTEGER NOT NULL CHECK(width BETWEEN 64 AND 4096),
    height INTEGER NOT NULL CHECK(height BETWEEN 64 AND 4096 AND width*height<=4194304)
  )''',
  '''CREATE TABLE payment_events (
    payment_id TEXT NOT NULL REFERENCES payments(id),
    ordinal INTEGER NOT NULL CHECK(ordinal BETWEEN 0 AND 8),
    method_id TEXT REFERENCES payment_methods(id),
    method_kind TEXT, method_name TEXT, method_revision INTEGER,
    amount_minor INTEGER NOT NULL CHECK(amount_minor>0),
    fee_minor INTEGER CHECK(fee_minor BETWEEN 0 AND amount_minor),
    fee_status TEXT NOT NULL CHECK(fee_status IN ('unknown','estimated','knownZero')),
    fee_rule TEXT,
    PRIMARY KEY(payment_id,ordinal),
    CHECK((method_id IS NULL AND method_kind IS NULL AND method_name IS NULL)
      OR (method_id IS NOT NULL AND method_kind IS NOT NULL AND method_name IS NOT NULL)),
    CHECK((fee_status='unknown' AND fee_minor IS NULL AND fee_rule IS NULL)
      OR (fee_status='estimated' AND fee_minor IS NOT NULL AND fee_rule IS NOT NULL)
      OR (fee_status='knownZero' AND fee_minor=0 AND (fee_rule IS NOT NULL OR method_kind='cash')))
  )''',
  'CREATE INDEX payment_events_method ON payment_events(method_id,payment_id)',
  '''INSERT INTO payment_events
    SELECT l.payment_id,0,m.method,m.method,p.name,NULL,m.amount_minor,NULL,'unknown',NULL
    FROM checkout_manual_payments m JOIN checkout_payment_links l USING(sale_transaction_id)
    JOIN payment_methods p ON p.id=m.method''',
  '''INSERT INTO payment_events
    SELECT p.id,CASE WHEN m.method IS NULL THEN 0 ELSE 1 END,
      CASE WHEN t.applied_minor>0 OR c.source='drawer' AND m.method IS NULL THEN 'cash' END,
      CASE WHEN t.applied_minor>0 OR c.source='drawer' AND m.method IS NULL THEN 'cash' END,
      CASE WHEN t.applied_minor>0 OR c.source='drawer' AND m.method IS NULL THEN 'Tunai' END,
      NULL,p.amount_rupiah-COALESCE(m.amount_minor,0),
      CASE WHEN t.applied_minor>0 OR c.source='drawer' AND m.method IS NULL THEN 0 END,
      CASE WHEN t.applied_minor>0 OR c.source='drawer' AND m.method IS NULL THEN 'knownZero' ELSE 'unknown' END,NULL
    FROM payments p LEFT JOIN checkout_payment_links l ON l.payment_id=p.id
    LEFT JOIN checkout_manual_payments m ON m.sale_transaction_id=l.sale_transaction_id
    LEFT JOIN checkout_tenders t ON t.sale_transaction_id=l.sale_transaction_id
    LEFT JOIN payment_cash_sources c ON c.payment_id=p.id
    WHERE p.kind='receipt' AND p.amount_rupiah>COALESCE(m.amount_minor,0)''',
  '''CREATE TABLE administration_rules (
    revision INTEGER PRIMARY KEY CHECK(revision>0),
    definition TEXT NOT NULL
  )''',
  '''CREATE TABLE administration_charges (
    sale_transaction_id TEXT PRIMARY KEY NOT NULL REFERENCES sale_transactions(id),
    rule_revision INTEGER NOT NULL REFERENCES administration_rules(revision),
    label TEXT NOT NULL CHECK(length(label) BETWEEN 1 AND 64),
    basis_minor INTEGER NOT NULL CHECK(basis_minor>0),
    amount_minor INTEGER NOT NULL CHECK(amount_minor>0),
    rounding_minor INTEGER NOT NULL CHECK(rounding_minor BETWEEN 0 AND amount_minor),
    eligible_json TEXT NOT NULL
  )''',
  '''CREATE TABLE administration_returns (
    sale_return_id TEXT PRIMARY KEY NOT NULL REFERENCES sale_returns(id),
    amount_minor INTEGER NOT NULL CHECK(amount_minor>0)
  )''',
  """CREATE TABLE payment_refund_sources (
    refund_id TEXT PRIMARY KEY NOT NULL REFERENCES sale_return_refunds(id),
    payment_id TEXT NOT NULL,
    ordinal INTEGER NOT NULL,
    FOREIGN KEY(payment_id,ordinal) REFERENCES payment_events(payment_id,ordinal)
  )""",
  'CREATE INDEX payment_refund_sources_event ON payment_refund_sources(payment_id,ordinal)',
  '''CREATE TRIGGER payment_method_identity BEFORE UPDATE OF id,kind ON payment_methods
    WHEN NEW.id IS NOT OLD.id OR NEW.kind IS NOT OLD.kind
    BEGIN SELECT RAISE(ABORT,'immutable_payment_identity'); END''',
  "ALTER TABLE cart_drafts ADD COLUMN payment_events_json TEXT",
  'DROP TRIGGER checkout_tenders_insert_guard',
  """CREATE TRIGGER checkout_tenders_insert_guard BEFORE INSERT ON checkout_tenders WHEN NOT EXISTS(
    SELECT 1 FROM sale_transactions s WHERE s.id=NEW.sale_transaction_id
    AND NEW.noncash_minor=COALESCE((SELECT SUM(e.amount_minor)
      FROM checkout_payment_links l JOIN payment_events e ON e.payment_id=l.payment_id
      WHERE l.sale_transaction_id=s.id AND e.method_kind<>'cash'),0)
    AND NEW.applied_minor=MIN(NEW.received_minor,s.total_rupiah-NEW.noncash_minor)
    AND NEW.debt_minor=s.total_rupiah-NEW.applied_minor-NEW.noncash_minor)
    BEGIN SELECT RAISE(ABORT,'invalid_tender'); END""",
  for (final table in [
    'payment_events',
    'administration_rules',
    'administration_charges',
    'administration_returns',
    'payment_settings_history',
    'payment_refund_sources',
  ])
    for (final action in ['update', 'delete'])
      "CREATE TRIGGER ${table}_no_$action BEFORE ${action.toUpperCase()} ON $table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
];
