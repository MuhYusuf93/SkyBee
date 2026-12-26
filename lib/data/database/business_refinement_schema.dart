import 'business_integrity_schema.dart';

const businessRefinementVersion = 84;

String _integrityView(String name) => businessIntegritySchema.singleWhere(
  (sql) => sql.startsWith('CREATE VIEW $name AS'),
);

final businessRefinementSchema = [
  '''CREATE TABLE finance_tax_legacy_boundary(
    id INTEGER PRIMARY KEY CHECK(id=1),last_sequence INTEGER NOT NULL CHECK(last_sequence>=0))''',
  '''CREATE TABLE finance_tax_batches(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 2251799813685247),
    id TEXT NOT NULL UNIQUE CHECK(length(id)=36),rule_id TEXT NOT NULL CHECK(length(rule_id)>0),
    component_kind TEXT NOT NULL CHECK(component_kind IN('goods','admin')),
    first_day TEXT NOT NULL,last_day TEXT NOT NULL CHECK(first_day<=last_day),
    from_at INTEGER NOT NULL,until_at INTEGER NOT NULL CHECK(until_at>from_at),
    effective_at INTEGER NOT NULL CHECK(effective_at>=0),
    recorded_at INTEGER NOT NULL CHECK(recorded_at>=effective_at),
    time_zone TEXT NOT NULL,currency_code TEXT NOT NULL,currency_scale INTEGER NOT NULL,
    account_id TEXT NOT NULL REFERENCES finance_accounts(id),
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9007199254740991),
    reference TEXT NOT NULL CHECK(length(trim(reference)) BETWEEN 1 AND 80),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 300),
    reverses TEXT UNIQUE REFERENCES finance_tax_batches(id),
    request TEXT NOT NULL CHECK(json_valid(request) AND json_type(request)='array'))''',
  '''CREATE TABLE finance_tax_batch_allocations(
    batch_id TEXT NOT NULL REFERENCES finance_tax_batches(id),
    position INTEGER NOT NULL CHECK(typeof(position)='integer' AND position>=0),
    sale_id TEXT NOT NULL,component TEXT NOT NULL,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9007199254740991),
    FOREIGN KEY(sale_id,component) REFERENCES sale_taxes(sale_transaction_id,component),
    PRIMARY KEY(batch_id,position),UNIQUE(batch_id,sale_id,component)) WITHOUT ROWID''',
  'CREATE INDEX finance_tax_batch_allocation_source ON finance_tax_batch_allocations(sale_id,component)',
  '''CREATE VIEW finance_tax_effects AS
    SELECT sequence,0 AS batch,id,sale_id,component,amount,effective_at,recorded_at,reverses,
      sequence<=(SELECT last_sequence FROM finance_tax_legacy_boundary WHERE id=1) AS legacy
    FROM finance_tax_settlements
    UNION ALL
    SELECT t.sequence,1,t.id,a.sale_id,a.component,a.amount,t.effective_at,t.recorded_at,t.reverses,0
    FROM finance_tax_batches t JOIN finance_tax_batch_allocations a ON a.batch_id=t.id''',
  '''CREATE TABLE finance_period_legacy_closes(
    close_id TEXT PRIMARY KEY NOT NULL REFERENCES finance_period_closes(id)) WITHOUT ROWID''',
  '''CREATE TABLE finance_period_confirmations(
    close_id TEXT PRIMARY KEY NOT NULL REFERENCES finance_period_closes(id),
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    basis INTEGER NOT NULL CHECK(basis=2),
    journal_watermark INTEGER NOT NULL CHECK(typeof(journal_watermark)='integer' AND journal_watermark>=0),
    source_basis TEXT NOT NULL CHECK(json_valid(source_basis) AND json_type(source_basis)='array'),
    metrics TEXT NOT NULL CHECK(json_valid(metrics) AND json_type(metrics)='array'),
    coverage TEXT NOT NULL CHECK(json_valid(coverage)),
    funds TEXT NOT NULL CHECK(json_valid(funds) AND json_type(funds)='array')) WITHOUT ROWID''',
  '''CREATE TABLE finance_stock_cause_evidence(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 2251799813685247),
    id TEXT NOT NULL UNIQUE CHECK(length(id)=36),
    operation_id TEXT NOT NULL REFERENCES inventory_operations(id),
    evidence_id TEXT NOT NULL REFERENCES inventory_operations(id) CHECK(evidence_id<>operation_id),
    cause TEXT NOT NULL CHECK(cause IN('damaged','expired','missing','shortage','found','unclassified')),
    classification TEXT NOT NULL CHECK(classification IN('priorCount','openingInput','verifiedFound')),
    quantity INTEGER NOT NULL CHECK(typeof(quantity)='integer' AND quantity>0),
    value_micros INTEGER CHECK(value_micros IS NULL OR typeof(value_micros)='integer' AND value_micros>=0),
    base_revision INTEGER NOT NULL CHECK(base_revision>=0),
    recorded_at INTEGER NOT NULL CHECK(recorded_at>=0),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 300),
    reverses TEXT UNIQUE REFERENCES finance_stock_cause_evidence(id))''',
  'CREATE INDEX finance_stock_evidence_target ON finance_stock_cause_evidence(operation_id,cause,sequence)',
  'CREATE INDEX finance_stock_evidence_origin ON finance_stock_cause_evidence(evidence_id,sequence)',
  '''CREATE VIEW finance_stock_evidence_current AS
    SELECT v.* FROM finance_stock_cause_evidence v WHERE v.reverses IS NULL AND NOT EXISTS(
      SELECT 1 FROM finance_stock_cause_evidence r WHERE r.reverses=v.id)''',
  '''CREATE VIEW finance_stock_cause_portions AS
    SELECT s.id AS operation_id,c.cause,c.quantity,c.value_micros,0 AS revision
      FROM finance_stock_review_source s JOIN finance_stock_causes c ON c.operation_id=s.id
      WHERE NOT EXISTS(SELECT 1 FROM finance_stock_cause_reviews r WHERE r.operation_id=s.id)
    UNION ALL
    SELECT s.id,r.cause,abs(s.delta),s.value_micros,r.revision FROM finance_stock_review_source s
      JOIN finance_stock_cause_reviews r ON r.operation_id=s.id
      WHERE NOT EXISTS(SELECT 1 FROM finance_stock_cause_reviews n WHERE n.operation_id=s.id AND n.revision>r.revision)
    UNION ALL
    SELECT s.id,CASE WHEN o.kind='waste' THEN 'damaged' ELSE 'unclassified' END,abs(s.delta),s.value_micros,0
      FROM finance_stock_review_source s JOIN inventory_operations o ON o.id=s.id
      WHERE s.delta<>0 AND NOT EXISTS(SELECT 1 FROM finance_stock_causes c WHERE c.operation_id=s.id)
        AND NOT EXISTS(SELECT 1 FROM finance_stock_cause_reviews r WHERE r.operation_id=s.id)''',
  '''CREATE VIEW finance_stock_cause_restated AS
    SELECT p.operation_id,p.cause,p.quantity-coalesce(sum(v.quantity),0) AS quantity,
      p.value_micros-coalesce(sum(v.value_micros),0) AS value_micros
    FROM finance_stock_cause_portions p LEFT JOIN finance_stock_evidence_current v
      ON v.operation_id=p.operation_id AND v.cause=p.cause AND v.base_revision=p.revision
    GROUP BY p.operation_id,p.cause HAVING p.quantity>coalesce(sum(v.quantity),0)''',
  for (final table in const [
    'finance_tax_legacy_boundary',
    'finance_tax_batches',
    'finance_tax_batch_allocations',
    'finance_period_legacy_closes',
    'finance_period_confirmations',
    'finance_stock_cause_evidence',
  ])
    for (final action in const ['UPDATE', 'DELETE'])
      'CREATE TRIGGER ${table}_no_${action.toLowerCase()} BEFORE $action ON $table '
          "BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  '''${_integrityView('finance_journal_entries')}
    UNION ALL SELECT -2251799813685248-t.sequence,'tax-batch:'||t.id,
      CASE WHEN t.reverses IS NULL THEN 'taxSettlement' ELSE 'taxSettlementReversal' END,
      t.id,t.reverses,t.effective_at,t.time_zone,t.currency_code,t.currency_scale,0,0
      FROM finance_tax_batches t''',
  '''${_integrityView('finance_journal_lines')}
    UNION ALL SELECT 'tax-batch:'||id,'funds',account_id,account_id,
      CASE WHEN reverses IS NULL THEN -amount ELSE amount END,0 FROM finance_tax_batches
    UNION ALL SELECT 'tax-batch:'||id,'tax','tax',NULL,
      CASE WHEN reverses IS NULL THEN amount ELSE -amount END,0 FROM finance_tax_batches''',
];

final businessRefinementMigration = [
  'DROP VIEW finance_journal_entries',
  'DROP VIEW finance_journal_lines',
  ...businessRefinementSchema,
  '''INSERT INTO finance_tax_legacy_boundary(id,last_sequence)
    SELECT 1,coalesce(max(sequence),0) FROM finance_tax_settlements''',
  'INSERT INTO finance_period_legacy_closes(close_id) SELECT id FROM finance_period_closes',
  '''CREATE TRIGGER finance_period_legacy_closes_sealed BEFORE INSERT ON finance_period_legacy_closes
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_tax_legacy_boundary_sealed BEFORE INSERT ON finance_tax_legacy_boundary
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
];
