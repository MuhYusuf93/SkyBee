import 'investor_schema.dart';
import 'finance_sources.dart';
import 'manual_finance_schema.dart';

const businessIntegrityVersion = 83;

final integrityDrawerSource = FinanceSource(
  manualDrawerSource.kind,
  manualDrawerSource.table,
  manualDrawerSource.key,
  manualDrawerSource.context,
  manualDrawerSource.lines,
  when:
      "(${manualDrawerSource.when}) AND NEW.operation_key NOT LIKE 'finance-tax/%' "
      "AND NEW.operation_key NOT LIKE 'finance-receipt/%'",
);

String _priorJournal(String name) =>
    investorSchema.singleWhere((sql) => sql.startsWith('CREATE VIEW $name AS'));

// Freeze the last V82 decision so restore can apply the original agreement
// contract to existing decisions while requiring full coverage for new ones.
final businessIntegritySchema = [
  integrityDrawerSource.postingTrigger(attest: true),
  '''CREATE TABLE finance_investor_period_boundary(
    id INTEGER PRIMARY KEY CHECK(id=1),
    last_sequence INTEGER NOT NULL CHECK(last_sequence BETWEEN 0 AND 2251799813685247))''',
  ...['UPDATE', 'DELETE'].map(
    (action) =>
        'CREATE TRIGGER finance_investor_period_boundary_no_${action.toLowerCase()} '
        'BEFORE $action ON finance_investor_period_boundary '
        "BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  ),
  '''CREATE TABLE finance_stock_causes(
    operation_id TEXT NOT NULL REFERENCES inventory_operations(id),
    cause TEXT NOT NULL CHECK(cause IN('damaged','expired','missing','shortage','found')),
    position INTEGER NOT NULL CHECK(position BETWEEN 0 AND 4),
    actor TEXT NOT NULL CHECK(actor IN('owner','warehouse')),
    quantity INTEGER NOT NULL CHECK(typeof(quantity)='integer' AND quantity>0),
    value_micros INTEGER CHECK(value_micros IS NULL OR typeof(value_micros)='integer' AND value_micros>=0),
    PRIMARY KEY(operation_id,cause),
    UNIQUE(operation_id,position))''',
  for (final action in ['UPDATE', 'DELETE'])
    'CREATE TRIGGER finance_stock_causes_no_${action.toLowerCase()} '
        'BEFORE $action ON finance_stock_causes '
        "BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  '''CREATE TABLE finance_stock_cause_reviews(
    id TEXT NOT NULL UNIQUE CHECK(length(id)=36),
    operation_id TEXT NOT NULL REFERENCES inventory_operations(id),
    revision INTEGER NOT NULL CHECK(typeof(revision)='integer' AND revision>0),
    cause TEXT NOT NULL CHECK(cause IN('damaged','expired','missing','shortage','found','unclassified')),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 300),
    recorded_at INTEGER NOT NULL CHECK(recorded_at>=0),
    PRIMARY KEY(operation_id,revision))''',
  for (final action in ['UPDATE', 'DELETE'])
    'CREATE TRIGGER finance_stock_cause_reviews_no_${action.toLowerCase()} '
        'BEFORE $action ON finance_stock_cause_reviews '
        "BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  '''CREATE VIEW finance_stock_review_source AS
    SELECT o.id,o.created_at,
      CASE WHEN l.id IS NOT NULL THEN l.final_quantity-l.baseline_quantity
        ELSE (SELECT sum(h.quantity_delta) FROM stock_history h WHERE h.inventory_operation_id=o.id)
      END AS delta,
      CASE WHEN l.id IS NOT NULL THEN CASE WHEN l.baseline_complete=1 AND l.final_complete=1
        THEN abs(l.final_value_micros-l.baseline_value_micros) END
        ELSE (SELECT CASE WHEN min(h.cost_complete)=1 THEN abs(sum(h.value_delta_micros)) END
          FROM stock_history h WHERE h.inventory_operation_id=o.id)
      END AS value_micros,
      p.currency_code,p.currency_scale
    FROM inventory_operations o JOIN products p ON p.id=o.product_id
    LEFT JOIN stocktake_lines l ON l.operation_id=o.id
    WHERE o.kind IN('adjustment','waste')''',
  '''CREATE VIEW finance_stock_causes_effective AS
    SELECT c.operation_id,c.cause,c.value_micros FROM finance_stock_causes c
    WHERE NOT EXISTS(SELECT 1 FROM finance_stock_cause_reviews r WHERE r.operation_id=c.operation_id)
    UNION ALL
    SELECT r.operation_id,r.cause,s.value_micros FROM finance_stock_cause_reviews r
    JOIN finance_stock_review_source s ON s.id=r.operation_id
    WHERE NOT EXISTS(SELECT 1 FROM finance_stock_cause_reviews n
      WHERE n.operation_id=r.operation_id AND n.revision>r.revision)''',
  '''CREATE TABLE finance_period_closes(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    first_day TEXT NOT NULL,last_day TEXT NOT NULL CHECK(first_day<=last_day),
    period_start INTEGER NOT NULL,period_end INTEGER NOT NULL CHECK(period_end>period_start),
    time_zone TEXT NOT NULL,currency_code TEXT NOT NULL,currency_scale INTEGER NOT NULL,
    store_name TEXT NOT NULL,cutover INTEGER NOT NULL CHECK(cutover<period_end),
    recorded_at INTEGER NOT NULL CHECK(recorded_at>=period_end),
    actor TEXT NOT NULL CHECK(actor='owner'),basis INTEGER NOT NULL CHECK(basis=1),
    snapshot TEXT NOT NULL CHECK(json_valid(snapshot) AND json_type(snapshot)='object'))''',
  'CREATE UNIQUE INDEX finance_period_close_bounds ON finance_period_closes(period_start,period_end)',
  '''CREATE TRIGGER finance_period_close_overlap BEFORE INSERT ON finance_period_closes
    WHEN EXISTS(SELECT 1 FROM finance_period_closes c
      WHERE c.period_start<NEW.period_end AND c.period_end>NEW.period_start)
    BEGIN SELECT RAISE(ABORT,'finance_period_overlap'); END''',
  for (final action in ['UPDATE', 'DELETE'])
    'CREATE TRIGGER finance_period_closes_no_${action.toLowerCase()} '
        'BEFORE $action ON finance_period_closes '
        "BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  '''CREATE TABLE finance_tax_settlements(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 2251799813685247),
    id TEXT UNIQUE NOT NULL CHECK(length(id)=36),
    sale_id TEXT NOT NULL,component TEXT NOT NULL,
    account_id TEXT NOT NULL REFERENCES finance_accounts(id),
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9007199254740991),
    currency_code TEXT NOT NULL,currency_scale INTEGER NOT NULL,time_zone TEXT NOT NULL,
    effective_at INTEGER NOT NULL CHECK(effective_at>=0),
    recorded_at INTEGER NOT NULL CHECK(recorded_at>=effective_at),
    reference TEXT NOT NULL CHECK(length(trim(reference)) BETWEEN 1 AND 80),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 300),
    reverses TEXT UNIQUE REFERENCES finance_tax_settlements(id),
    drawer_event TEXT UNIQUE REFERENCES cash_drawer_events(id),
    request TEXT NOT NULL CHECK(json_valid(request) AND json_type(request)='array'),
    FOREIGN KEY(sale_id,component) REFERENCES sale_taxes(sale_transaction_id,component))''',
  'CREATE INDEX finance_tax_settlement_source ON finance_tax_settlements(sale_id,component,effective_at,sequence)',
  for (final action in ['UPDATE', 'DELETE'])
    'CREATE TRIGGER finance_tax_settlements_no_${action.toLowerCase()} '
        'BEFORE $action ON finance_tax_settlements '
        "BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  '''CREATE TABLE finance_receipt_funding(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 2251799813685247),
    id TEXT UNIQUE NOT NULL CHECK(length(id)=36),
    receipt_id TEXT NOT NULL REFERENCES stock_receipts(id),
    kind TEXT NOT NULL CHECK(kind IN('paid','priorExpense','capital')),
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9007199254740991),
    account_id TEXT REFERENCES finance_accounts(id),
    expense_id TEXT REFERENCES finance_manual_transactions(id),
    drawer_event TEXT UNIQUE REFERENCES cash_drawer_events(id),
    reverses TEXT UNIQUE REFERENCES finance_receipt_funding(id),
    currency_code TEXT NOT NULL,currency_scale INTEGER NOT NULL,time_zone TEXT NOT NULL,
    recorded_at INTEGER NOT NULL CHECK(recorded_at>=0),
    reference TEXT NOT NULL CHECK(length(trim(reference)) BETWEEN 1 AND 160),
    request TEXT NOT NULL CHECK(json_valid(request) AND json_type(request)='array'),
    CHECK((kind='paid')=(account_id IS NOT NULL)),
    CHECK((kind='priorExpense')=(expense_id IS NOT NULL)),
    CHECK(drawer_event IS NULL OR kind='paid'))''',
  'CREATE INDEX finance_receipt_funding_receipt ON finance_receipt_funding(receipt_id,sequence)',
  'CREATE INDEX finance_receipt_funding_expense ON finance_receipt_funding(expense_id,sequence)',
  for (final action in ['UPDATE', 'DELETE'])
    'CREATE TRIGGER finance_receipt_funding_no_${action.toLowerCase()} '
        'BEFORE $action ON finance_receipt_funding '
        "BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  '''CREATE VIEW finance_receipt_funding_current AS
    SELECT f.* FROM finance_receipt_funding f WHERE f.reverses IS NULL AND NOT EXISTS(
      SELECT 1 FROM finance_receipt_funding r WHERE r.reverses=f.id)''',
  '''CREATE TRIGGER finance_receipt_funding_invoice_guard BEFORE INSERT ON supplier_invoices
    WHEN EXISTS(SELECT 1 FROM finance_receipt_funding_current f WHERE f.receipt_id=NEW.receipt_id)
    BEGIN SELECT RAISE(ABORT,'finance_receipt_funding_dependency'); END''',
  '''CREATE TRIGGER finance_receipt_funding_expense_guard BEFORE INSERT ON finance_manual_transactions
    WHEN EXISTS(SELECT 1 FROM finance_receipt_funding_current f WHERE f.expense_id=NEW.reverses)
    BEGIN SELECT RAISE(ABORT,'finance_receipt_funding_dependency'); END''',
  '''${_priorJournal('finance_journal_entries')}
    UNION ALL SELECT -t.sequence,'tax-settlement:'||t.id,
      CASE WHEN t.reverses IS NULL THEN 'taxSettlement' ELSE 'taxSettlementReversal' END,
      t.id,coalesce(t.reverses,t.sale_id),t.effective_at,t.time_zone,t.currency_code,t.currency_scale,0,0
      FROM finance_tax_settlements t
    UNION ALL SELECT -f.sequence,'receipt-funding:'||f.id,
      CASE WHEN f.reverses IS NULL THEN 'receiptFunding' ELSE 'receiptFundingReversal' END,
      f.id,coalesce(f.reverses,f.receipt_id),f.recorded_at,f.time_zone,f.currency_code,f.currency_scale,0,0
      FROM finance_receipt_funding f''',
  '''${_priorJournal('finance_journal_lines')}
    UNION ALL SELECT 'tax-settlement:'||t.id,'funds',t.account_id,t.account_id,
      CASE WHEN reverses IS NULL THEN -amount ELSE amount END,0
      FROM finance_tax_settlements t
    UNION ALL SELECT 'tax-settlement:'||id,'tax','tax',NULL,
      CASE WHEN reverses IS NULL THEN amount ELSE -amount END,0
      FROM finance_tax_settlements
    UNION ALL SELECT 'receipt-funding:'||id,'funding',
      CASE kind WHEN 'paid' THEN account_id WHEN 'capital' THEN 'ownerCapital' ELSE 'operatingExpense' END,
      account_id,CASE WHEN reverses IS NULL THEN -amount ELSE amount END,0
      FROM finance_receipt_funding
    UNION ALL SELECT 'receipt-funding:'||id,'clearing','inventoryFunding',NULL,
      CASE WHEN reverses IS NULL THEN amount ELSE -amount END,0
      FROM finance_receipt_funding''',
];

final businessIntegrityMigration = [
  'DROP TRIGGER finance_post_drawer',
  'DROP VIEW finance_journal_entries',
  'DROP VIEW finance_journal_lines',
  ...businessIntegritySchema,
  '''INSERT INTO finance_investor_period_boundary(id,last_sequence)
    SELECT 1,coalesce(max(sequence),0) FROM finance_investor_decisions''',
];
