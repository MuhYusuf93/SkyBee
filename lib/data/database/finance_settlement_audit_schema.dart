import 'finance_settlement_schema.dart';

const financeSettlementAuditVersion = 78;
const financeSettlementBatchLimit = 250;
const financeProviderOffsetAudit = 'finance_provider_fee_offset';

String _v77(String name) => financeSettlementSchema.singleWhere(
  (sql) =>
      sql.startsWith('CREATE VIEW $name AS') ||
      sql.startsWith('CREATE TRIGGER $name '),
);

const _beforeAudit =
    '(SELECT last_sequence FROM finance_settlement_audit_boundary WHERE id=1)';

/// Proven funding is either the actual assigned account or the immutable
/// outgoing instrument's historical provider. An unspecified instrument with
/// no known account stays unresolved across all potentially involved tenders.
const _refundContext = '''CREATE VIEW finance_refund_funding AS
  SELECT f.id,r.sale_transaction_id,e.source_at,l.account_id,
    CASE WHEN a.kind='pending' THEN a.id ELSE p.provider_id END AS provider_id,
    CASE WHEN f.method='cash' OR l.account_id IS NOT NULL AND a.kind<>'pending'
      THEN 'direct' WHEN a.kind='pending' THEN 'postedPending'
      WHEN p.provider_id IS NOT NULL THEN 'withholding' ELSE 'unknown' END AS funding
  FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
  LEFT JOIN finance_entries e ON e.id='refund:'||f.id
  LEFT JOIN finance_lines l ON l.entry_id=e.id AND l.leg='funds'
  LEFT JOIN finance_accounts a ON a.id=l.account_id
  LEFT JOIN finance_settlement_refund_evidence p ON p.id=f.id''';

const _blockedRefund = '''f.sale_transaction_id=e.source_id
  AND (f.funding='unknown' OR f.provider_id=l.account_id AND (
    f.funding='postedPending' OR f.funding='withholding' AND NOT EXISTS(
      SELECT 1 FROM finance_settlement_deductions d JOIN finance_settlements s ON s.id=d.payout_id
      WHERE d.refund_id=f.id AND d.kind='refund' AND s.provider_id=f.provider_id
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=s.id))))''';

const _opening = '''AND e.coverage=0 AND e.source_id=l.account_id
    AND (EXISTS(SELECT 1 FROM finance_account_openings o
      JOIN audit_log k ON k.action='finance_account_opening_confirmed' AND k.entity_id=o.operation_id
      WHERE o.entry_id=e.id AND o.account_id=l.account_id AND o.opening_minor=l.minor
        AND o.effective_at=e.source_at AND o.time_zone=e.time_zone)
    OR EXISTS(SELECT 1 FROM finance_opening o JOIN finance_cutover_accounts c ON c.account_id=l.account_id
      JOIN finance_cutover_seal s ON s.id=1
      JOIN audit_log k ON k.action='finance_opening_confirmed' AND k.entity_id=o.operation_id
      WHERE o.operation_id=e.related_id AND o.cutoff_at=e.source_at AND o.time_zone=e.time_zone
        AND o.currency_code=e.currency_code AND o.currency_scale=e.currency_scale))''';

final _receipts = _v77('finance_pending_receipts')
    .replaceFirst(
      '''OR EXISTS(SELECT 1 FROM sale_return_refunds f JOIN sale_returns r ON r.id=f.sale_return_id
        WHERE r.sale_transaction_id=e.source_id)''',
      'OR EXISTS(SELECT 1 FROM finance_refund_funding f WHERE $_blockedRefund)',
    )
    .replaceFirst(
      'AND EXISTS(SELECT 1 FROM finance_account_openings o WHERE o.entry_id=e.id AND o.opening_minor=l.minor)',
      _opening,
    )
    .replaceFirst(
      'p.account_id=l.account_id',
      'p.account_id=l.account_key AND p.account_id=l.account_id',
    );

/// Different fee revisions settle only their then proven outstanding
/// clearing. An accounting correction alone can leave a provider credit.
const _deductedBefore = '''COALESCE((SELECT SUM(other.amount)
    FROM finance_settlement_deductions other JOIN finance_settlements prior ON prior.id=other.payout_id
    WHERE other.refund_id=d.refund_id AND other.kind='observedFee' AND prior.sequence<s.sequence
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v
        WHERE v.reverses=prior.id AND v.sequence<s.sequence)),0)''';

const _offsetBefore =
    '''COALESCE((SELECT SUM(x.delta) FROM finance_provider_offset_effects x
    WHERE x.refund_id=d.refund_id AND x.payout_boundary<s.sequence),0)''';

final _invalidSettlement = _v77('finance_invalid_settlement')
    .replaceFirst('d.amount IS NOT f.amount_minor OR e.id IS NULL', '''(
    CASE WHEN s.sequence<=$_beforeAudit THEN d.amount IS NOT f.amount_minor
    ELSE f.amount_minor IS NULL OR d.amount>f.amount_minor-$_deductedBefore+$_offsetBefore END)
    OR e.id IS NULL''')
    .replaceFirst(
      'j.source_at<=s.source_at AND j.source_at<=s.recorded_at',
      'j.source_at<=s.source_at AND j.source_at<s.recorded_at',
    )
    .replaceFirst(
      'OR EXISTS(SELECT 1 FROM refund_fee_observations x JOIN finance_entries',
      '''OR s.sequence>$_beforeAudit AND EXISTS(
                SELECT 1 FROM refund_fee_observations x JOIN finance_entries''',
    )
    .replaceFirst(
      'other.kind=d.kind AND p.sequence<s.sequence',
      "other.kind=d.kind AND (d.kind='refund' OR s.sequence<=$_beforeAudit) AND p.sequence<s.sequence",
    )
    .replaceFirst(
      'WHERE a.payout_id=s.id)>100',
      'WHERE a.payout_id=s.id)>CASE WHEN s.sequence<=$_beforeAudit THEN 100 ELSE $financeSettlementBatchLimit END',
    );

const _availableAtPosting = '''r.gross-COALESCE((SELECT SUM(prior.amount)
    FROM finance_settlement_allocations prior JOIN finance_settlements p ON p.id=prior.payout_id
    WHERE prior.entry_id=r.entry_id AND prior.leg=r.leg AND p.sequence<s.sequence
    AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id AND v.sequence<s.sequence)),0)''';

const _grossCheck =
    '''CREATE VIEW finance_settlement_gross_check AS
  SELECT s.id,s.sequence,s.declared AS claimed,s.declared-s.net-COALESCE(s.mdr,0)
    -COALESCE(s.other_fee,0)-s.prior_refund-s.prior_fee AS gap,
    COALESCE((SELECT SUM($_availableAtPosting) FROM finance_settlement_allocations a
      JOIN finance_pending_receipts r ON r.entry_id=a.entry_id AND r.leg=a.leg
      WHERE a.payout_id=s.id),0) AS supported
  FROM finance_settlements s WHERE s.reverses IS NULL''';

/// Decompose a bounded gross claim across the selected lots in stable order.
/// Only the unpaid share of this specific claim can justify a review link.
const _gapSlices =
    '''CREATE VIEW finance_settlement_gap_slices AS
  WITH capacity AS (
    SELECT s.id,a.entry_id,a.leg,g.gap,MAX(0,$_availableAtPosting-a.amount) AS spare
    FROM finance_settlements s JOIN finance_settlement_gross_check g ON g.id=s.id
    JOIN finance_settlement_allocations a ON a.payout_id=s.id
    JOIN finance_pending_receipts r ON r.entry_id=a.entry_id AND r.leg=a.leg
    WHERE g.gap>0 AND g.claimed<=g.supported
  ), positioned AS (
    SELECT c.*,SUM(spare) OVER(PARTITION BY id ORDER BY entry_id,leg
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)-spare AS before
    FROM capacity c
  )
  SELECT id,entry_id,leg,MIN(spare,gap-before) AS amount FROM positioned WHERE spare>0 AND gap>before''';

const _guard =
    '''CREATE TRIGGER finance_settlement_guard AFTER INSERT ON finance_settlements
  WHEN EXISTS(SELECT 1 FROM finance_invalid_settlement WHERE id=NEW.id)
    OR EXISTS(SELECT 1 FROM finance_settlement_gross_check WHERE id=NEW.id AND claimed>supported)
    OR NEW.declared>NEW.net+COALESCE(NEW.mdr,0)+COALESCE(NEW.other_fee,0)+NEW.prior_fee+NEW.prior_refund
    AND EXISTS(SELECT 1 FROM finance_settlement_gap_slices x
      JOIN finance_settlement_gap_slices y ON y.entry_id=x.entry_id AND y.leg=x.leg
      JOIN finance_settlement_open_difference d ON d.id=y.id
      WHERE x.id=NEW.id AND y.id<>x.id AND d.open_gap>0)
    OR NEW.reverses IS NULL AND EXISTS(SELECT 1 FROM finance_settlement_allocations a
      JOIN finance_pending_receipts r ON r.entry_id=a.entry_id AND r.leg=a.leg
      WHERE a.payout_id=NEW.id AND r.disputed<>0)
  BEGIN SELECT RAISE(ABORT,'finance_settlement_invalid'); END''';

const _reviewCapacity = '''COALESCE((SELECT SUM(MIN(x.amount,y.amount))
    FROM finance_settlement_gap_slices x JOIN finance_settlement_allocations y
      ON y.entry_id=x.entry_id AND y.leg=x.leg
    WHERE x.id=NEW.original_id AND y.payout_id=NEW.followup_id),0)''';

final _reviewGuard = _v77('finance_settlement_review_guard').replaceFirst(
  'OR EXISTS(SELECT 1 FROM finance_settlements v',
  '''OR NEW.followup_id IS NOT NULL AND NEW.amount>$_reviewCapacity
    OR EXISTS(SELECT 1 FROM finance_settlement_gross_check g WHERE g.id=NEW.original_id
      AND g.claimed>g.supported AND NEW.followup_id IS NOT NULL)
    OR EXISTS(SELECT 1 FROM finance_settlements v''',
);

final _difference = _v77('finance_settlement_open_difference')
    .replaceFirst(
      'CASE WHEN s.reverses IS NOT NULL OR v.id IS NOT NULL THEN 0 ELSE',
      '''MAX(0,COALESCE(g.claimed-g.supported,0)) AS unsupported_gross,
      CASE WHEN s.reverses IS NOT NULL OR v.id IS NOT NULL OR g.claimed>g.supported THEN 0 ELSE''',
    )
    .replaceFirst(
      'LEFT JOIN finance_settlements v ON v.reverses=s.id',
      'LEFT JOIN finance_settlements v ON v.reverses=s.id LEFT JOIN finance_settlement_gross_check g ON g.id=s.id',
    );

String _offsetSide(String side, String direction) =>
    '''f.amount_minor
  -COALESCE((SELECT SUM(d.amount) FROM finance_settlement_deductions d
    JOIN finance_settlements p ON p.id=d.payout_id
    WHERE d.refund_id=o.${side}_refund AND d.kind='observedFee' AND p.sequence<=o.payout_boundary
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v
        WHERE v.reverses=p.id AND v.sequence<=o.payout_boundary)),0)
  +COALESCE((SELECT SUM(x.delta) FROM finance_provider_offset_effects x
    WHERE x.refund_id=o.${side}_refund AND x.sequence<o.sequence),0) $direction''';

final _offsetSchema = [
  '''CREATE TABLE finance_provider_offsets(
    sequence INTEGER PRIMARY KEY,
    id TEXT UNIQUE NOT NULL CHECK(length(id)=36),
    provider_id TEXT NOT NULL REFERENCES finance_providers(account_id),
    credit_refund TEXT NOT NULL,credit_revision INTEGER NOT NULL,
    payable_refund TEXT NOT NULL,payable_revision INTEGER NOT NULL,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9000000000000),
    payout_boundary INTEGER NOT NULL CHECK(typeof(payout_boundary)='integer' AND payout_boundary>=0),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=0),
    evidence TEXT NOT NULL CHECK(length(trim(evidence)) BETWEEN 1 AND 1000),
    CHECK(credit_refund<>payable_refund),
    FOREIGN KEY(credit_refund,credit_revision) REFERENCES refund_fee_observations(refund_id,revision),
    FOREIGN KEY(payable_refund,payable_revision) REFERENCES refund_fee_observations(refund_id,revision))''',
  'CREATE INDEX finance_provider_offsets_credit ON finance_provider_offsets(credit_refund,sequence)',
  'CREATE INDEX finance_provider_offsets_payable ON finance_provider_offsets(payable_refund,sequence)',
  '''CREATE TRIGGER finance_provider_offsets_no_update BEFORE UPDATE ON finance_provider_offsets
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_provider_offsets_no_delete BEFORE DELETE ON finance_provider_offsets
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE VIEW finance_provider_offset_effects AS
    SELECT sequence,credit_refund AS refund_id,amount AS delta,payout_boundary FROM finance_provider_offsets
    UNION ALL SELECT sequence,payable_refund,-amount,payout_boundary FROM finance_provider_offsets''',
  '''CREATE VIEW finance_provider_invalid_offset AS
    SELECT o.id FROM finance_provider_offsets o
    WHERE o.payout_boundary>(SELECT COALESCE(MAX(sequence),0) FROM finance_settlements)
    OR NOT EXISTS(SELECT 1 FROM finance_settlement_refund_evidence r
      JOIN refund_fee_observations f ON f.refund_id=r.id AND f.revision=o.credit_revision
      JOIN finance_entries e ON e.id='refundFee:'||f.audit_id
      WHERE r.id=o.credit_refund AND r.provider_id=o.provider_id AND e.source_at<=o.recorded_at
        AND ${_offsetSide('credit', '<= -o.amount')})
    OR NOT EXISTS(SELECT 1 FROM finance_settlement_refund_evidence r
      JOIN refund_fee_observations f ON f.refund_id=r.id AND f.revision=o.payable_revision
      JOIN finance_entries e ON e.id='refundFee:'||f.audit_id
      WHERE r.id=o.payable_refund AND r.provider_id=o.provider_id AND e.source_at<=o.recorded_at
        AND ${_offsetSide('payable', '>= o.amount')})''',
  '''CREATE TRIGGER finance_provider_offset_guard AFTER INSERT ON finance_provider_offsets
    WHEN EXISTS(SELECT 1 FROM finance_provider_invalid_offset WHERE id=NEW.id)
    BEGIN SELECT RAISE(ABORT,'finance_provider_offset_invalid'); END''',
];

final financeSettlementAuditSchema = [
  '''CREATE TABLE finance_settlement_audit_boundary(
    id INTEGER PRIMARY KEY CHECK(id=1),last_sequence INTEGER NOT NULL CHECK(last_sequence>=0))''',
  '''CREATE TRIGGER finance_settlement_audit_boundary_no_change BEFORE UPDATE ON finance_settlement_audit_boundary
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_settlement_audit_boundary_no_delete BEFORE DELETE ON finance_settlement_audit_boundary
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TABLE finance_settlement_legacy_reviews(
    id TEXT PRIMARY KEY NOT NULL REFERENCES finance_settlement_reviews(id)) WITHOUT ROWID''',
  '''CREATE TRIGGER finance_settlement_legacy_reviews_seal BEFORE INSERT ON finance_settlement_legacy_reviews
    WHEN EXISTS(SELECT 1 FROM finance_settlement_audit_boundary)
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_settlement_legacy_reviews_no_update BEFORE UPDATE ON finance_settlement_legacy_reviews
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_settlement_legacy_reviews_no_delete BEFORE DELETE ON finance_settlement_legacy_reviews
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  _refundContext,
  _receipts,
  ..._offsetSchema,
  _invalidSettlement,
  _grossCheck,
  _gapSlices,
  _guard,
  _difference,
  _reviewGuard,
  '''CREATE VIEW finance_settlement_invalid_review_capacity AS
    SELECT r.id FROM finance_settlement_reviews r WHERE r.followup_id IS NOT NULL
      AND NOT EXISTS(SELECT 1 FROM finance_settlement_legacy_reviews l WHERE l.id=r.id)
      AND r.amount>${_reviewCapacity.replaceAll('NEW.', 'r.')}''',
  '''CREATE VIEW finance_current_unassigned AS
    SELECT l.entry_id,l.leg,l.minor+COALESCE((SELECT SUM(d.amount)
      FROM finance_settlement_deductions d JOIN finance_settlements p ON p.id=d.payout_id
      WHERE l.leg='funds' AND d.refund_id=substr(l.entry_id,8) AND d.kind='refund'
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id)),0) AS minor,
      l.residual FROM finance_lines l
    WHERE l.account_key='unassigned' AND NOT EXISTS(SELECT 1 FROM finance_cash_corrections c
      WHERE c.origin_id=l.entry_id AND c.origin_leg=l.leg)''',
];

final financeSettlementAuditMigration = [
  'DROP VIEW finance_pending_receipts',
  'DROP VIEW finance_invalid_settlement',
  'DROP VIEW finance_settlement_open_difference',
  'DROP TRIGGER finance_settlement_guard',
  'DROP TRIGGER finance_settlement_review_guard',
  ...financeSettlementAuditSchema,
  'INSERT INTO finance_settlement_legacy_reviews SELECT id FROM finance_settlement_reviews',
  '''INSERT INTO finance_settlement_audit_boundary SELECT 1,COALESCE(MAX(sequence),0) FROM finance_settlements''',
];
