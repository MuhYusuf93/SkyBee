import 'manual_finance_schema.dart';

const financeSettlementVersion = 77;
const cashierResolutionAudit = 'finance_cashier_attempt_resolved';

List<String> _immutable(String table) => [
  for (final action in ['UPDATE', 'DELETE'])
    '''CREATE TRIGGER ${table}_no_${action.toLowerCase()} BEFORE $action ON $table
      BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
];

final cashierResolutionSchema = [
  '''CREATE TABLE finance_cashier_resolutions(
    operation_id TEXT PRIMARY KEY NOT NULL CHECK(length(operation_id)=36),
    old_state TEXT NOT NULL CHECK(old_state IN('pending','failed','committed')),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 1000),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=0)
  ) WITHOUT ROWID''',
  ..._immutable('finance_cashier_resolutions'),
  '''CREATE TRIGGER finance_cashier_resolution_fence BEFORE INSERT ON finance_manual_attempts
    WHEN EXISTS(SELECT 1 FROM finance_cashier_resolutions r WHERE r.operation_id=NEW.id)
    BEGIN SELECT RAISE(ABORT,'finance_attempt_retired'); END''',
  '''CREATE VIEW finance_cashier_invalid_resolution AS
    SELECT r.operation_id FROM finance_cashier_resolutions r
    LEFT JOIN finance_manual_attempts a ON a.id=r.operation_id
    LEFT JOIN finance_manual_transactions t ON t.id=r.operation_id
    WHERE (r.old_state='committed' AND
      (a.state IS NOT 'committed' OR a.actor IS NOT 'cashier' OR a.acknowledged IS NOT 1
        OR t.actor IS NOT 'cashier' OR t.posted_at>r.recorded_at))
      OR (r.old_state<>'committed' AND (a.id IS NOT NULL OR t.id IS NOT NULL))
      OR (SELECT COUNT(*) FROM audit_log l WHERE l.entity_id=r.operation_id
        AND l.action='$cashierResolutionAudit' AND l.mode='management'
        AND l.actor_role='owner' AND l.created_at>=r.recorded_at)<>1
    UNION ALL SELECT l.entity_id FROM audit_log l WHERE l.action='$cashierResolutionAudit'
      AND NOT EXISTS(SELECT 1 FROM finance_cashier_resolutions r WHERE r.operation_id=l.entity_id)''',
];

const settlementAudit = 'finance_settlement_recorded';
const settlementReviewAudit = 'finance_settlement_difference_reviewed';
const reconciliationAudit = 'finance_reconciliation_recorded';
const statementAudit = 'finance_statement_recorded';
const statementMatchAudit = 'finance_statement_matched';
const statementReopenAudit = 'finance_statement_reopened';

String _journalView(String name) => manualFinanceSchema.singleWhere(
  (sql) => sql.startsWith('CREATE VIEW $name AS'),
);

final financeSettlementSchema = [
  ...cashierResolutionSchema,
  '''CREATE TABLE finance_settlement_policy(id INTEGER PRIMARY KEY CHECK(id=1),
    flags INTEGER CHECK(flags IS NULL OR typeof(flags)='integer' AND flags BETWEEN 0 AND 127))''',
  '''CREATE TABLE finance_providers(
    account_id TEXT PRIMARY KEY NOT NULL REFERENCES finance_accounts(id),
    destination_id TEXT NOT NULL REFERENCES finance_accounts(id),
    due_days INTEGER CHECK(due_days IS NULL OR typeof(due_days)='integer' AND due_days BETWEEN 0 AND 365),
    revision INTEGER NOT NULL CHECK(typeof(revision)='integer' AND revision>0)) WITHOUT ROWID''',
  '''CREATE TABLE finance_settlement_attempts(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    payload TEXT NOT NULL CHECK(length(payload)<=32768 AND json_valid(payload)),
    state TEXT NOT NULL CHECK(state IN('pending','failed','committed','retired')),
    acknowledged INTEGER NOT NULL DEFAULT 0 CHECK(acknowledged IN(0,1)),
    CHECK(acknowledged=0 OR state IN('committed','retired')),
    CHECK(state<>'retired' OR acknowledged=1)) WITHOUT ROWID''',
  '''CREATE UNIQUE INDEX finance_settlement_attempt_one ON finance_settlement_attempts(acknowledged)
    WHERE acknowledged=0''',
  '''CREATE TRIGGER finance_settlement_attempt_guard BEFORE UPDATE ON finance_settlement_attempts
    WHEN NEW.id IS NOT OLD.id OR NEW.payload IS NOT OLD.payload
      OR OLD.acknowledged>NEW.acknowledged OR OLD.state IN('committed','retired') AND NEW.state<>OLD.state
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_settlement_attempt_retain BEFORE DELETE ON finance_settlement_attempts
    WHEN OLD.state IN('committed','retired') BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TABLE finance_settlements(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 2251799813685247),
    id TEXT UNIQUE NOT NULL REFERENCES finance_settlement_attempts(id),
    provider_id TEXT NOT NULL REFERENCES finance_providers(account_id),
    destination_id TEXT NOT NULL REFERENCES finance_accounts(id),
    declared INTEGER NOT NULL CHECK(typeof(declared)='integer' AND declared BETWEEN 1 AND $manualFinanceLimit),
    net INTEGER NOT NULL CHECK(typeof(net)='integer' AND net BETWEEN 0 AND declared),
    mdr INTEGER CHECK(mdr IS NULL OR typeof(mdr)='integer' AND mdr BETWEEN 0 AND declared),
    other_fee INTEGER CHECK(other_fee IS NULL OR typeof(other_fee)='integer' AND other_fee BETWEEN 0 AND declared),
    prior_refund INTEGER NOT NULL DEFAULT 0 CHECK(typeof(prior_refund)='integer' AND prior_refund BETWEEN 0 AND declared),
    prior_fee INTEGER NOT NULL DEFAULT 0 CHECK(typeof(prior_fee)='integer' AND prior_fee BETWEEN 0 AND declared),
    evidence TEXT NOT NULL CHECK(length(trim(evidence)) BETWEEN 1 AND 1000),
    reference TEXT CHECK(length(trim(reference)) BETWEEN 1 AND 120),
    source_at INTEGER NOT NULL CHECK(typeof(source_at)='integer' AND source_at>=0),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=source_at),
    time_zone TEXT NOT NULL,
    reverses TEXT UNIQUE REFERENCES finance_settlements(id),
    CHECK(id IS NOT reverses AND (net>0 OR COALESCE(mdr,0)+COALESCE(other_fee,0)+prior_refund+prior_fee=declared)),
    CHECK(net+COALESCE(mdr,0)+COALESCE(other_fee,0)+prior_refund+prior_fee BETWEEN 1 AND declared))''',
  'CREATE INDEX finance_settlements_provider ON finance_settlements(provider_id,source_at DESC,sequence DESC)',
  'CREATE INDEX finance_settlements_reference ON finance_settlements(provider_id,reference)',
  '''CREATE TABLE finance_settlement_allocations(
    payout_id TEXT NOT NULL REFERENCES finance_settlements(id) DEFERRABLE INITIALLY DEFERRED,
    entry_id TEXT NOT NULL,
    leg TEXT NOT NULL,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND $manualFinanceLimit),
    PRIMARY KEY(payout_id,entry_id,leg),
    FOREIGN KEY(entry_id,leg) REFERENCES finance_lines(entry_id,leg)) WITHOUT ROWID''',
  'CREATE INDEX finance_settlement_source ON finance_settlement_allocations(entry_id,leg,payout_id)',
  '''CREATE TABLE finance_settlement_deductions(
    payout_id TEXT NOT NULL REFERENCES finance_settlements(id) DEFERRABLE INITIALLY DEFERRED,
    refund_id TEXT NOT NULL REFERENCES sale_return_refunds(id),
    kind TEXT NOT NULL CHECK(kind IN('refund','observedFee')),
    fee_revision INTEGER,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND $manualFinanceLimit),
    PRIMARY KEY(payout_id,refund_id,kind),
    CHECK((fee_revision IS NULL)=(kind='refund')),
    FOREIGN KEY(refund_id,fee_revision) REFERENCES refund_fee_observations(refund_id,revision)) WITHOUT ROWID''',
  'CREATE INDEX finance_settlement_deduction_refund ON finance_settlement_deductions(refund_id,kind,payout_id)',
  '''CREATE VIEW finance_settlement_refund_evidence AS
    SELECT f.id,f.amount_minor,r.sale_transaction_id,i.method_id,
      e.source_at,e.mapping_epoch,m.account_id AS provider_id
    FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
    JOIN refund_instruments i ON i.refund_id=f.id AND i.historical=0
    JOIN finance_entries e ON e.id='refund:'||f.id
    JOIN finance_lines l ON l.entry_id=e.id AND l.leg='funds' AND l.account_key='unassigned' AND l.minor=-f.amount_minor
    JOIN finance_mappings m ON m.epoch=(SELECT MAX(x.epoch) FROM finance_mappings x
      WHERE x.method_id=i.method_id AND x.epoch<=e.mapping_epoch)
    JOIN finance_accounts a ON a.id=m.account_id AND a.kind='pending'
    WHERE i.method_kind IN('qris','debitCard','creditCard')''',
  '''CREATE VIEW finance_pending_receipts AS
    SELECT e.id AS entry_id,l.leg,e.sequence,e.source_at,t.payment_id,
      l.account_id AS provider_id,l.minor AS gross,t.method_id,t.fee_minor AS estimated_fee,
      t.fee_status,CASE WHEN l.leg='position' THEN 0 ELSE EXISTS(
        SELECT 1 FROM payments p WHERE p.reverses_payment_id=t.payment_id
      ) OR EXISTS(SELECT 1 FROM sale_transaction_reversals s WHERE s.sale_transaction_id=e.source_id)
      OR EXISTS(SELECT 1 FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
        WHERE r.sale_transaction_id=e.source_id) END AS disputed
    FROM finance_lines l JOIN finance_entries e ON e.id=l.entry_id
    JOIN finance_providers p ON p.account_id=l.account_id
    JOIN finance_accounts a ON a.id=p.account_id AND a.kind='pending'
    LEFT JOIN payment_events t ON t.payment_id=CASE WHEN e.kind='sale' THEN e.related_id ELSE e.source_id END
      AND l.leg='instrument:'||t.ordinal AND t.amount_minor=l.minor
    WHERE l.minor>0 AND l.residual=0 AND (e.kind IN('sale','collection') AND t.method_id IS NOT NULL
        AND t.method_kind<>'cash' OR e.kind='opening' AND l.leg='position'
        AND EXISTS(SELECT 1 FROM finance_account_openings o WHERE o.entry_id=e.id AND o.opening_minor=l.minor))''',
  '''CREATE VIEW finance_settlement_remaining AS
    SELECT r.*,r.gross-COALESCE((SELECT SUM(a.amount) FROM finance_settlement_allocations a
      JOIN finance_settlements s ON s.id=a.payout_id
      WHERE a.entry_id=r.entry_id AND a.leg=r.leg
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=s.id)),0) AS remaining
    FROM finance_pending_receipts r''',
  '''CREATE VIEW finance_invalid_settlement AS
    SELECT s.id FROM finance_settlements s
    LEFT JOIN finance_settlements original ON original.id=s.reverses
    JOIN finance_accounts provider ON provider.id=s.provider_id
    JOIN finance_accounts destination ON destination.id=s.destination_id
    LEFT JOIN finance_opening o ON o.id=1
    WHERE provider.kind<>'pending' OR destination.kind NOT IN('bank','wallet')
      OR provider.currency_code<>destination.currency_code OR provider.currency_scale<>destination.currency_scale
      OR o.id IS NULL OR s.source_at<MAX(o.cutoff_at,provider.created_at,destination.created_at,
        COALESCE((SELECT effective_at FROM finance_account_openings WHERE account_id=s.destination_id),0))
      OR s.reverses IS NULL AND (s.net+COALESCE(s.mdr,0)+COALESCE(s.other_fee,0)+s.prior_refund+s.prior_fee IS NOT
        (SELECT SUM(a.amount) FROM finance_settlement_allocations a WHERE a.payout_id=s.id)
        OR s.prior_refund<>COALESCE((SELECT SUM(d.amount) FROM finance_settlement_deductions d
          WHERE d.payout_id=s.id AND d.kind='refund'),0)
        OR s.prior_fee<>COALESCE((SELECT SUM(d.amount) FROM finance_settlement_deductions d
          WHERE d.payout_id=s.id AND d.kind='observedFee'),0)
        OR EXISTS(SELECT 1 FROM finance_settlement_deductions d
          LEFT JOIN finance_settlement_refund_evidence r ON r.id=d.refund_id
          LEFT JOIN refund_fee_observations f ON f.refund_id=d.refund_id AND f.revision=d.fee_revision
          LEFT JOIN finance_entries e ON e.id='refundFee:'||f.audit_id
          WHERE d.payout_id=s.id AND (r.provider_id IS NOT s.provider_id OR r.source_at>s.source_at
            OR d.kind='refund' AND d.amount IS NOT r.amount_minor
            OR d.kind='observedFee' AND (d.amount IS NOT f.amount_minor OR e.id IS NULL OR e.source_at>s.source_at
              OR EXISTS(SELECT 1 FROM refund_fee_observations x JOIN finance_entries j ON j.id='refundFee:'||x.audit_id
                WHERE x.refund_id=d.refund_id AND x.revision>f.revision AND j.source_at<=s.source_at AND j.source_at<=s.recorded_at))
            OR EXISTS(SELECT 1 FROM finance_settlement_deductions other JOIN finance_settlements p ON p.id=other.payout_id
              WHERE other.refund_id=d.refund_id AND other.kind=d.kind AND p.sequence<s.sequence
                AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id AND v.sequence<s.sequence))))
        OR (SELECT COUNT(*) FROM finance_settlement_allocations a WHERE a.payout_id=s.id)>100
        OR EXISTS(SELECT 1 FROM finance_settlement_allocations a
          LEFT JOIN finance_pending_receipts r ON r.entry_id=a.entry_id AND r.leg=a.leg
          WHERE a.payout_id=s.id AND (r.provider_id IS NOT s.provider_id OR r.source_at>s.source_at
            OR a.amount>r.gross
            OR r.gross<(SELECT SUM(other.amount) FROM finance_settlement_allocations other
              JOIN finance_settlements p ON p.id=other.payout_id
              WHERE other.entry_id=a.entry_id AND other.leg=a.leg AND p.sequence<=s.sequence
                AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id AND v.sequence<s.sequence)))))
      OR s.reverses IS NOT NULL AND (original.reverses IS NOT NULL OR original.sequence>=s.sequence
        OR s.provider_id<>original.provider_id OR s.destination_id<>original.destination_id
        OR s.declared<>original.declared OR s.net<>original.net OR s.mdr IS NOT original.mdr
        OR s.other_fee IS NOT original.other_fee OR s.prior_refund<>original.prior_refund
        OR s.prior_fee<>original.prior_fee OR s.source_at<>original.source_at
        OR s.time_zone<>original.time_zone OR s.reference IS NOT NULL
        OR EXISTS(SELECT 1 FROM finance_settlement_allocations a WHERE a.payout_id=s.id)
        OR EXISTS(SELECT 1 FROM finance_settlement_deductions d WHERE d.payout_id=s.id))
      OR s.reference IS NOT NULL AND EXISTS(SELECT 1 FROM finance_settlements earlier
        WHERE earlier.provider_id=s.provider_id AND earlier.reference=s.reference AND earlier.sequence<s.sequence
          AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=earlier.id AND v.sequence<s.sequence))''',
  '''CREATE TRIGGER finance_settlement_guard AFTER INSERT ON finance_settlements
    WHEN EXISTS(SELECT 1 FROM finance_invalid_settlement WHERE id=NEW.id)
      OR NEW.reverses IS NULL AND EXISTS(SELECT 1 FROM finance_settlement_allocations a
        JOIN finance_pending_receipts r ON r.entry_id=a.entry_id AND r.leg=a.leg
        WHERE a.payout_id=NEW.id AND r.disputed<>0 AND (r.entry_id NOT LIKE 'sale:%'
          OR EXISTS(SELECT 1 FROM sale_transaction_reversals v WHERE 'sale:'||v.sale_transaction_id=r.entry_id)
          OR EXISTS(SELECT 1 FROM payments p WHERE p.reverses_payment_id=r.payment_id)
          OR EXISTS(SELECT 1 FROM sale_return_refunds f JOIN sale_returns t ON t.id=f.sale_return_id
            WHERE 'sale:'||t.sale_transaction_id=r.entry_id AND NOT EXISTS(
              SELECT 1 FROM finance_settlement_deductions d JOIN finance_settlements p ON p.id=d.payout_id
              WHERE d.refund_id=f.id AND d.kind='refund' AND p.provider_id=NEW.provider_id
                AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id)))))
    BEGIN SELECT RAISE(ABORT,'finance_settlement_invalid'); END''',
  '''CREATE TRIGGER finance_settlement_allocations_seal BEFORE INSERT ON finance_settlement_allocations
    WHEN EXISTS(SELECT 1 FROM finance_settlements WHERE id=NEW.payout_id)
    BEGIN SELECT RAISE(ABORT,'finance_entry_sealed'); END''',
  ..._immutable('finance_settlements'),
  ..._immutable('finance_settlement_allocations'),
  '''CREATE TRIGGER finance_settlement_deductions_seal BEFORE INSERT ON finance_settlement_deductions
    WHEN EXISTS(SELECT 1 FROM finance_settlements WHERE id=NEW.payout_id)
    BEGIN SELECT RAISE(ABORT,'finance_entry_sealed'); END''',
  ..._immutable('finance_settlement_deductions'),
  '''CREATE TABLE finance_settlement_reviews(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    original_id TEXT NOT NULL REFERENCES finance_settlements(id),
    followup_id TEXT REFERENCES finance_settlements(id),
    classification TEXT NOT NULL CHECK(classification IN('unknown','fee','refund','partial','entry','rounding','other')),
    amount INTEGER CHECK(amount IS NULL OR typeof(amount)='integer' AND amount BETWEEN 1 AND $manualFinanceLimit),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 1000),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=0),
    CHECK((amount IS NULL)=(followup_id IS NULL)),UNIQUE(original_id,followup_id)) WITHOUT ROWID''',
  'CREATE INDEX finance_settlement_review_followup ON finance_settlement_reviews(followup_id)',
  ..._immutable('finance_settlement_reviews'),
  '''CREATE VIEW finance_settlement_open_difference AS
    SELECT s.*,v.id AS reversed_by,s.declared-s.net-COALESCE(s.mdr,0)-COALESCE(s.other_fee,0)-s.prior_refund-s.prior_fee AS gap,
      CASE WHEN s.reverses IS NOT NULL OR v.id IS NOT NULL THEN 0 ELSE
        s.declared-s.net-COALESCE(s.mdr,0)-COALESCE(s.other_fee,0)-s.prior_refund-s.prior_fee
          -COALESCE((SELECT SUM(r.amount) FROM finance_settlement_reviews r WHERE r.original_id=s.id
            AND NOT EXISTS(SELECT 1 FROM finance_settlements x WHERE x.reverses=r.followup_id)),0) END AS open_gap
    FROM finance_settlements s LEFT JOIN finance_settlements v ON v.reverses=s.id''',
  '''CREATE VIEW finance_settlement_invalid_review AS
    SELECT r.id FROM finance_settlement_reviews r JOIN finance_settlements a ON a.id=r.original_id
    LEFT JOIN finance_settlements b ON b.id=r.followup_id
    WHERE a.reverses IS NOT NULL OR r.recorded_at<a.recorded_at
      OR a.declared-a.net-COALESCE(a.mdr,0)-COALESCE(a.other_fee,0)-a.prior_refund-a.prior_fee<=0
      OR r.followup_id IS NOT NULL AND (b.provider_id<>a.provider_id OR b.sequence<=a.sequence
        OR b.reverses IS NOT NULL OR r.recorded_at<b.recorded_at OR b.source_at<a.source_at
        OR NOT EXISTS(SELECT 1 FROM finance_settlement_allocations x JOIN finance_settlement_allocations y
          ON y.entry_id=x.entry_id AND y.leg=x.leg WHERE x.payout_id=a.id AND y.payout_id=b.id)
        OR (SELECT SUM(x.amount) FROM finance_settlement_reviews x WHERE x.followup_id=b.id
          AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=x.original_id))
            >b.net+COALESCE(b.mdr,0)+COALESCE(b.other_fee,0)+b.prior_refund+b.prior_fee)
    UNION ALL SELECT id FROM finance_settlement_open_difference WHERE open_gap<0''',
  '''CREATE TRIGGER finance_settlement_review_guard AFTER INSERT ON finance_settlement_reviews
    WHEN EXISTS(SELECT 1 FROM finance_settlement_invalid_review WHERE id=NEW.id OR id=NEW.original_id)
      OR EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses IN(NEW.original_id,NEW.followup_id))
    BEGIN SELECT RAISE(ABORT,'finance_settlement_invalid_review'); END''',
  '''${_journalView('finance_journal_entries')}
    UNION ALL SELECT s.sequence-6755399441055744,'settlement:'||s.id,
      CASE WHEN s.reverses IS NULL THEN 'settlement' ELSE 'settlementReversal' END,
      s.id,s.reverses,s.source_at,s.time_zone,a.currency_code,a.currency_scale,0,0
    FROM finance_settlements s JOIN finance_accounts a ON a.id=s.provider_id''',
  '''${_journalView('finance_journal_lines')}
    UNION ALL SELECT 'settlement:'||id,'pending',provider_id,provider_id,
      (CASE WHEN reverses IS NULL THEN -1 ELSE 1 END)*(net+COALESCE(mdr,0)+COALESCE(other_fee,0)+prior_refund+prior_fee),0
      FROM finance_settlements
    UNION ALL SELECT 'settlement:'||id,'funds',destination_id,destination_id,
      (CASE WHEN reverses IS NULL THEN 1 ELSE -1 END)*net,0 FROM finance_settlements WHERE net<>0
    UNION ALL SELECT 'settlement:'||id,'cost','providerCost',NULL,
      (CASE WHEN reverses IS NULL THEN 1 ELSE -1 END)*(COALESCE(mdr,0)+COALESCE(other_fee,0)),0
      FROM finance_settlements WHERE COALESCE(mdr,0)+COALESCE(other_fee,0)>0
    UNION ALL SELECT 'settlement:'||id,'refund','unassigned',NULL,
      (CASE WHEN reverses IS NULL THEN 1 ELSE -1 END)*prior_refund,0 FROM finance_settlements WHERE prior_refund<>0
    UNION ALL SELECT 'settlement:'||id,'clearing','providerClearing',NULL,
      (CASE WHEN reverses IS NULL THEN 1 ELSE -1 END)*prior_fee,0 FROM finance_settlements WHERE prior_fee<>0''',
  '''CREATE TABLE finance_reconciliations(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    account_id TEXT NOT NULL REFERENCES finance_accounts(id),
    source_at INTEGER NOT NULL CHECK(typeof(source_at)='integer' AND source_at>=0),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=source_at),
    time_zone TEXT NOT NULL,
    actual INTEGER NOT NULL CHECK(typeof(actual)='integer' AND abs(actual)<=$manualFinanceLimit),
    recorded_micros TEXT,
    drawer_session TEXT REFERENCES cash_drawer_closures(session_id),
    reference TEXT NOT NULL CHECK(length(reference)<=120),
    note TEXT NOT NULL CHECK(length(note)<=1000)) WITHOUT ROWID''',
  'CREATE INDEX finance_reconciliations_account ON finance_reconciliations(account_id,source_at DESC,id DESC)',
  ..._immutable('finance_reconciliations'),
  '''CREATE TABLE finance_statement_evidence(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    account_id TEXT NOT NULL REFERENCES finance_accounts(id),
    source_at INTEGER NOT NULL CHECK(typeof(source_at)='integer' AND source_at>=0),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=source_at),
    time_zone TEXT NOT NULL,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND abs(amount) BETWEEN 1 AND $manualFinanceLimit),
    reference TEXT CHECK(length(trim(reference)) BETWEEN 1 AND 120),
    observation_id TEXT REFERENCES finance_reconciliations(id),
    note TEXT NOT NULL CHECK(length(trim(note)) BETWEEN 1 AND 1000),
    UNIQUE(account_id,reference)) WITHOUT ROWID''',
  'CREATE INDEX finance_statement_period ON finance_statement_evidence(account_id,source_at DESC,id DESC)',
  '''CREATE TABLE finance_statement_matches(
    sequence INTEGER PRIMARY KEY,
    id TEXT NOT NULL UNIQUE CHECK(length(id)=36),
    evidence_id TEXT NOT NULL REFERENCES finance_statement_evidence(id),
    entry_id TEXT NOT NULL,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND $manualFinanceLimit),
    matched_at INTEGER NOT NULL CHECK(typeof(matched_at)='integer' AND matched_at>=0),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 1000))''',
  'CREATE INDEX finance_statement_match_evidence ON finance_statement_matches(evidence_id,sequence)',
  'CREATE INDEX finance_statement_match_entry ON finance_statement_matches(entry_id,sequence)',
  '''CREATE TABLE finance_statement_reopens(
    match_id TEXT PRIMARY KEY NOT NULL REFERENCES finance_statement_matches(id),
    last_sequence INTEGER NOT NULL CHECK(last_sequence>0),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=0),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 1000)) WITHOUT ROWID''',
  ..._immutable('finance_statement_evidence'),
  '''CREATE TRIGGER finance_statement_observation_guard AFTER INSERT ON finance_statement_evidence
    WHEN NEW.observation_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM finance_reconciliations r
      WHERE r.id=NEW.observation_id AND r.account_id=NEW.account_id AND r.recorded_at<=NEW.recorded_at)
    BEGIN SELECT RAISE(ABORT,'finance_statement_invalid'); END''',
  ..._immutable('finance_statement_matches'),
  ..._immutable('finance_statement_reopens'),
  '''CREATE VIEW finance_statement_match_status AS
    SELECT m.*,e.account_id,CASE
      WHEN v.match_id IS NOT NULL THEN 'reopened'
      WHEN EXISTS(SELECT 1 FROM finance_settlements p WHERE 'settlement:'||p.reverses=m.entry_id)
        OR EXISTS(SELECT 1 FROM finance_manual_transactions t WHERE 'manual:'||t.reverses=m.entry_id)
        OR EXISTS(SELECT 1 FROM finance_entries t WHERE t.kind='saleReversal' AND 'sale:'||t.related_id=m.entry_id)
        OR EXISTS(SELECT 1 FROM finance_entries t WHERE t.kind='paymentReversal' AND 'collection:'||t.related_id=m.entry_id)
      THEN 'review' ELSE 'matched' END AS status
    FROM finance_statement_matches m JOIN finance_statement_evidence e ON e.id=m.evidence_id
    LEFT JOIN finance_statement_reopens v ON v.match_id=m.id''',
  '''CREATE VIEW finance_statement_invalid_match AS
    SELECT m.id FROM finance_statement_matches m JOIN finance_statement_evidence e ON e.id=m.evidence_id
    LEFT JOIN finance_journal_entries j ON j.id=m.entry_id
    WHERE j.id IS NULL OR j.kind IN('opening','settlementReversal') OR m.matched_at<e.recorded_at
      OR m.matched_at<j.source_at OR NOT EXISTS(SELECT 1 FROM finance_journal_lines l
        WHERE l.entry_id=m.entry_id AND l.account_id=e.account_id GROUP BY l.entry_id
        HAVING SUM(l.residual)=0 AND SUM(l.minor)*CASE WHEN e.amount>0 THEN 1 ELSE -1 END >=
          (SELECT SUM(other.amount) FROM finance_statement_matches other
            JOIN finance_statement_evidence x ON x.id=other.evidence_id
            WHERE other.entry_id=m.entry_id AND x.account_id=e.account_id AND other.sequence<=m.sequence
              AND NOT EXISTS(SELECT 1 FROM finance_statement_reopens v WHERE v.match_id=other.id AND v.last_sequence<m.sequence)))
      OR abs(e.amount)<(SELECT SUM(other.amount) FROM finance_statement_matches other
        WHERE other.evidence_id=m.evidence_id AND other.sequence<=m.sequence
          AND NOT EXISTS(SELECT 1 FROM finance_statement_reopens v WHERE v.match_id=other.id AND v.last_sequence<m.sequence))''',
  '''CREATE TRIGGER finance_statement_match_guard AFTER INSERT ON finance_statement_matches
    WHEN EXISTS(SELECT 1 FROM finance_statement_invalid_match WHERE id=NEW.id)
      OR EXISTS(SELECT 1 FROM finance_statement_match_status WHERE id=NEW.id AND status<>'matched')
    BEGIN SELECT RAISE(ABORT,'finance_statement_invalid'); END''',
  '''CREATE TRIGGER finance_settlement_opening_guard BEFORE INSERT ON finance_account_openings
    WHEN EXISTS(SELECT 1 FROM finance_settlements WHERE destination_id=NEW.account_id OR provider_id=NEW.account_id)
    BEGIN SELECT RAISE(ABORT,'finance_account_opening_ineligible'); END''',
  '''CREATE TRIGGER finance_settlement_payment_dependency BEFORE INSERT ON payments
    WHEN NEW.reverses_payment_id IS NOT NULL AND EXISTS(
      SELECT 1 FROM finance_pending_receipts r
      JOIN finance_settlement_allocations a ON a.entry_id=r.entry_id AND a.leg=r.leg
      WHERE r.payment_id=NEW.reverses_payment_id
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=a.payout_id))
    BEGIN SELECT RAISE(ABORT,'finance_settlement_dependency'); END''',
  '''CREATE TRIGGER finance_settlement_sale_dependency BEFORE INSERT ON sale_transaction_reversals
    WHEN EXISTS(SELECT 1 FROM finance_settlement_allocations a WHERE a.entry_id='sale:'||NEW.sale_transaction_id
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=a.payout_id))
    BEGIN SELECT RAISE(ABORT,'finance_settlement_dependency'); END''',
];

final financeSettlementMigration = [
  'DROP VIEW finance_journal_entries',
  'DROP VIEW finance_journal_lines',
  ...financeSettlementSchema,
  'INSERT INTO finance_settlement_policy(id) VALUES(1)',
];
