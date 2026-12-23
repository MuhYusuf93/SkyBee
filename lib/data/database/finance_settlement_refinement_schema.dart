import 'finance_settlement_audit_schema.dart';

const financeSettlementRefinementVersion = 79;
const financeSettlementRefinementBatchLimit = 320;
const financeSettlementPayloadLimit = 32768;
const financeProviderOffsetReversalAudit =
    'finance_provider_fee_offset_reversed';

String _v78(String name) => financeSettlementAuditSchema.singleWhere(
  (sql) =>
      sql.startsWith('CREATE VIEW $name AS') ||
      sql.startsWith('CREATE TRIGGER $name '),
);

String _activeRefund(String refund, String before) =>
    '''
  COALESCE((SELECT SUM(used.amount) FROM finance_settlement_deductions used
    JOIN finance_settlements p ON p.id=used.payout_id
    WHERE used.refund_id=$refund AND used.kind='refund' AND p.sequence<$before
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v
        WHERE v.reverses=p.id AND v.sequence<$before)),0)''';

const _last = '9223372036854775807';

final _remainingRefund =
    '''CREATE VIEW finance_remaining_refund AS
  SELECT r.*,r.amount_minor-${_activeRefund('r.id', _last)} AS remaining
  FROM finance_settlement_refund_evidence r''';

// A proved withholding still has an open dispute until all principal is paid.
// Only the hard dispute blocks every posting on the affected receipt.
final _receipts = _v78('finance_pending_receipts').replaceFirst(
  RegExp(
    r"OR EXISTS\(SELECT 1 FROM finance_refund_funding f WHERE [\s\S]+? END AS disputed",
  ),
  '''OR EXISTS(
        SELECT 1 FROM finance_refund_funding f WHERE f.sale_transaction_id=e.source_id
          AND (f.funding='unknown' OR f.provider_id=l.account_id AND f.funding='postedPending'))
      END AS hard_disputed,
      CASE WHEN l.leg='position' THEN 0 ELSE EXISTS(
        SELECT 1 FROM finance_remaining_refund f WHERE f.sale_transaction_id=e.source_id
          AND f.provider_id=l.account_id AND f.remaining>0) END AS refund_pending''',
);

final _remaining = '''CREATE VIEW finance_settlement_remaining AS
  SELECT r.*,r.hard_disputed OR r.refund_pending AS disputed,
    r.gross-COALESCE((SELECT SUM(a.amount) FROM finance_settlement_allocations a
      JOIN finance_settlements s ON s.id=a.payout_id
      WHERE a.entry_id=r.entry_id AND a.leg=r.leg AND NOT EXISTS(
        SELECT 1 FROM finance_settlements v WHERE v.reverses=s.id)),0) AS remaining
  FROM finance_pending_receipts r''';

// All original facts and the V77 boundary stay immutable. The second boundary
// limits compatibility concessions to the facts already accepted under V78.
const _prior =
    '(SELECT last_sequence FROM finance_settlement_refinement_boundary WHERE id=1)';

final _invalidSettlement = _v78('finance_invalid_settlement')
    .replaceFirst('d.amount IS NOT r.amount_minor', '''(
      CASE WHEN s.sequence<=$_prior THEN d.amount IS NOT r.amount_minor
      ELSE d.amount>r.amount_minor-${_activeRefund('d.refund_id', 's.sequence')}
      END)''')
    .replaceFirst(
      "(d.kind='refund' OR s.sequence<=",
      "(d.kind='refund' AND s.sequence<=$_prior OR s.sequence<=",
    )
    .replaceFirst('ELSE $financeSettlementBatchLimit END', '''
      WHEN s.sequence<=$_prior THEN $financeSettlementBatchLimit
      ELSE $financeSettlementRefinementBatchLimit END''');

final _gapSlices = _v78('finance_settlement_gap_slices')
    .replaceFirst(
      'a.leg,g.gap,',
      'a.leg,MAX(0,g.gap-MAX(0,g.claimed-g.supported)) AS gap,',
    )
    .replaceFirst(
      'g.gap>0 AND g.claimed<=g.supported',
      'g.gap>MAX(0,g.claimed-g.supported)',
    );

const _supportedGap = 'MAX(0,COALESCE(g.gap-MAX(0,g.claimed-g.supported),0))';
const _legacyDischarge = '''COALESCE((SELECT SUM(MIN(r.amount,COALESCE((
      SELECT SUM(MIN(x.amount,a.amount)) FROM finance_settlement_gap_slices x
      JOIN finance_settlement_allocations a ON a.entry_id=x.entry_id AND a.leg=x.leg
      WHERE x.id=s.id AND a.payout_id=r.followup_id),0)))
    FROM finance_settlement_reviews r JOIN finance_settlement_legacy_reviews old ON old.id=r.id
    WHERE r.original_id=s.id AND r.followup_id IS NOT NULL
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=r.followup_id)),0)''';

final _difference = _v78('finance_settlement_open_difference')
    .replaceFirst(' OR g.claimed>g.supported', '')
    .replaceFirst(
      's.prior_refund-s.prior_fee\n          -COALESCE',
      '''s.prior_refund-s.prior_fee
          -MAX(0,COALESCE(g.claimed-g.supported,0))
          -COALESCE''',
    )
    .replaceFirst('WHERE r.original_id=s.id\n', '''WHERE r.original_id=s.id
            AND (g.claimed<=g.supported OR NOT EXISTS(SELECT 1 FROM finance_settlement_legacy_reviews old WHERE old.id=r.id))
''')
    .replaceFirst(
      'x.reverses=r.followup_id)),0) END AS open_gap',
      '''x.reverses=r.followup_id)),0)
          -CASE WHEN g.claimed>g.supported THEN MIN($_supportedGap,$_legacyDischarge) ELSE 0 END END AS open_gap''',
    );

/// Reuses the V79 interpretation with reviews, payouts and reversals visible
/// only at the requested cutoff. Capacity at original posting is immutable.
String get financeSettlementReportDifferences => _difference
    .substring('CREATE VIEW finance_settlement_open_difference AS'.length)
    .replaceAll('finance_settlements ', 'report_payouts ')
    .replaceAll('finance_settlement_reviews ', 'report_reviews ');

final _reviewGuard = _v78('finance_settlement_review_guard').replaceFirst(
  '''    OR EXISTS(SELECT 1 FROM finance_settlement_gross_check g WHERE g.id=NEW.original_id
      AND g.claimed>g.supported AND NEW.followup_id IS NOT NULL)
''',
  '',
);

// A same-sale proved refund may remain pending following an evidenced partial
// withholding. Paying that disputed receipt requires a positive matching
// withholding in this payout while the obligation is still outstanding.
final _payoutGuard = _v78('finance_settlement_guard').replaceFirst(
  'a.payout_id=NEW.id AND r.disputed<>0)',
  '''a.payout_id=NEW.id AND (
    r.hard_disputed<>0 OR EXISTS(SELECT 1 FROM finance_remaining_refund f
      JOIN finance_entries e ON e.source_id=f.sale_transaction_id AND e.id=r.entry_id AND e.kind='sale'
      WHERE f.provider_id=r.provider_id AND f.remaining>0 AND NOT EXISTS(
        SELECT 1 FROM finance_settlement_deductions d
        WHERE d.payout_id=NEW.id AND d.refund_id=f.id AND d.kind='refund'))))
  OR NEW.reverses IS NOT NULL AND EXISTS(
    SELECT 1 FROM finance_refund_invalid_reversal WHERE id=NEW.id)''',
);

const _invalidRefundReversal =
    '''CREATE VIEW finance_refund_invalid_reversal AS
  SELECT r.id FROM finance_settlements r JOIN finance_settlements old ON old.id=r.reverses
  WHERE r.sequence>$_prior AND EXISTS(
    SELECT 1 FROM finance_settlement_deductions a JOIN finance_settlement_deductions d
      ON d.refund_id=a.refund_id AND d.kind='refund'
    JOIN finance_settlements p ON p.id=d.payout_id
    WHERE a.payout_id=old.id AND a.kind='refund' AND p.sequence>old.sequence AND p.sequence<r.sequence
      AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id AND v.sequence<r.sequence))''';

const _offsetEffects = '''CREATE VIEW finance_provider_offset_effects AS
  SELECT sequence,credit_refund AS refund_id,amount AS delta,payout_boundary,NULL AS reversal_boundary,recorded_at FROM finance_provider_offsets
  UNION ALL SELECT sequence,payable_refund,-amount,payout_boundary,NULL,recorded_at FROM finance_provider_offsets
  UNION ALL SELECT o.sequence,o.credit_refund,-o.amount,r.payout_boundary,r.offset_boundary,r.recorded_at
    FROM finance_provider_offset_reversals r JOIN finance_provider_offsets o ON o.id=r.original_id
  UNION ALL SELECT o.sequence,o.payable_refund,o.amount,r.payout_boundary,r.offset_boundary,r.recorded_at
    FROM finance_provider_offset_reversals r JOIN finance_provider_offsets o ON o.id=r.original_id''';

final _invalidOffset = _v78('finance_provider_invalid_offset').replaceAll(
  'x.sequence<o.sequence',
  'COALESCE(x.reversal_boundary,x.sequence)<o.sequence',
);

const _invalidOffsetReversal =
    '''CREATE VIEW finance_provider_invalid_offset_reversal AS
  SELECT r.id FROM finance_provider_offset_reversals r JOIN finance_provider_offsets o ON o.id=r.original_id
  WHERE r.provider_id<>o.provider_id OR r.recorded_at<o.recorded_at OR r.offset_boundary<o.sequence
    OR r.payout_boundary<o.payout_boundary
    OR r.offset_boundary>(SELECT MAX(sequence) FROM finance_provider_offsets)
    OR r.payout_boundary>(SELECT COALESCE(MAX(sequence),0) FROM finance_settlements)
    OR NOT EXISTS(SELECT 1 FROM refund_fee_observations f WHERE f.refund_id=o.credit_refund AND f.revision=r.credit_revision)
    OR NOT EXISTS(SELECT 1 FROM refund_fee_observations f WHERE f.refund_id=o.payable_refund AND f.revision=r.payable_revision)
    OR EXISTS(SELECT 1 FROM finance_provider_offsets later
      WHERE later.sequence>o.sequence AND later.sequence<=r.offset_boundary
        AND (later.credit_refund IN(o.credit_refund,o.payable_refund) OR later.payable_refund IN(o.credit_refund,o.payable_refund))
        AND NOT EXISTS(SELECT 1 FROM finance_provider_offset_reversals fixed
          WHERE fixed.original_id=later.id AND fixed.sequence<r.sequence))
    OR EXISTS(SELECT 1 FROM finance_settlement_deductions d JOIN finance_settlements p ON p.id=d.payout_id
      WHERE d.kind='observedFee' AND d.refund_id IN(o.credit_refund,o.payable_refund)
        AND p.sequence>o.payout_boundary AND p.sequence<=r.payout_boundary
        AND NOT EXISTS(SELECT 1 FROM finance_settlements v WHERE v.reverses=p.id AND v.sequence<=r.payout_boundary))''';

final financeSettlementRefinementSchema = [
  '''CREATE TABLE finance_settlement_refinement_boundary(
    id INTEGER PRIMARY KEY CHECK(id=1),last_sequence INTEGER NOT NULL CHECK(last_sequence>=0))''',
  '''CREATE TRIGGER finance_settlement_refinement_boundary_no_update BEFORE UPDATE ON finance_settlement_refinement_boundary
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_settlement_refinement_boundary_no_delete BEFORE DELETE ON finance_settlement_refinement_boundary
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TABLE finance_provider_offset_reversals(
    sequence INTEGER PRIMARY KEY,id TEXT UNIQUE NOT NULL CHECK(length(id)=36),
    original_id TEXT UNIQUE NOT NULL REFERENCES finance_provider_offsets(id),
    provider_id TEXT NOT NULL REFERENCES finance_providers(account_id),
    credit_revision INTEGER NOT NULL,payable_revision INTEGER NOT NULL,
    offset_boundary INTEGER NOT NULL,payout_boundary INTEGER NOT NULL,
    recorded_at INTEGER NOT NULL,reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 1000))''',
  '''CREATE TRIGGER finance_provider_offset_reversals_no_update BEFORE UPDATE ON finance_provider_offset_reversals
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_provider_offset_reversals_no_delete BEFORE DELETE ON finance_provider_offset_reversals
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  _offsetEffects,
  _invalidOffset,
  _invalidOffsetReversal,
  '''CREATE TRIGGER finance_provider_offset_reversals_guard AFTER INSERT ON finance_provider_offset_reversals
    WHEN EXISTS(SELECT 1 FROM finance_provider_invalid_offset_reversal WHERE id=NEW.id)
    BEGIN SELECT RAISE(ABORT,'finance_provider_offset_dependency'); END''',
  _remainingRefund,
  _receipts,
  _remaining,
  _invalidSettlement,
  _gapSlices,
  _difference,
  _reviewGuard,
  _invalidRefundReversal,
  _payoutGuard,
];

final financeSettlementRefinementMigration = [
  for (final (kind, name) in [
    ('VIEW', 'finance_provider_offset_effects'),
    ('VIEW', 'finance_provider_invalid_offset'),
    ('VIEW', 'finance_pending_receipts'),
    ('VIEW', 'finance_settlement_remaining'),
    ('VIEW', 'finance_invalid_settlement'),
    ('VIEW', 'finance_settlement_gap_slices'),
    ('VIEW', 'finance_settlement_open_difference'),
    ('TRIGGER', 'finance_settlement_review_guard'),
    ('TRIGGER', 'finance_settlement_guard'),
  ])
    'DROP $kind $name',
  ...financeSettlementRefinementSchema,
  'INSERT INTO finance_settlement_refinement_boundary SELECT 1,COALESCE(MAX(sequence),0) FROM finance_settlements',
];
