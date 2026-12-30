import 'business_refinement_schema.dart';
import 'business_integrity_schema.dart';
import 'finance_sources.dart';

const payrollFinanceVersion = 91;
const payrollReconciliationVersion = 92;
const payrollDrawerPrefix = 'finance-payroll/';
const payrollJournalPrefix = 'payroll:';
const payrollPayable = 'payrollPayable';
const payrollAdvanceReceivable = 'employeeAdvanceReceivable';
const payrollOverpaid = 'payrollOverpaid';
const payrollOtherPayable = 'payrollOtherPayable';

final payrollAwareDrawerSource = FinanceSource(
  integrityDrawerSource.kind,
  integrityDrawerSource.table,
  integrityDrawerSource.key,
  integrityDrawerSource.context,
  integrityDrawerSource.lines,
  when:
      "(${integrityDrawerSource.when}) AND NEW.operation_key NOT LIKE '$payrollDrawerPrefix%'",
);

String _journal(String name) => businessRefinementSchema.singleWhere(
  (sql) => sql.startsWith('CREATE VIEW $name AS'),
);

/// Add a source family to the Finance journal. The old journal, statements,
/// mappings and period confirmations retain their original rows and sequence.
final payrollFinanceMigration = <String>[
  '''ALTER TABLE store_feature_policy ADD COLUMN employee_analytics_enabled INTEGER
    NOT NULL DEFAULT 0 CHECK(employee_analytics_enabled IN (0,1)
    AND (employee_analytics_enabled=0 OR employee_management_enabled=1))''',
  '''ALTER TABLE store_feature_policy ADD COLUMN payroll_finance_enabled INTEGER
    NOT NULL DEFAULT 0 CHECK(payroll_finance_enabled IN (0,1)
    AND (payroll_finance_enabled=0 OR payroll_enabled=1))''',
  '''ALTER TABLE payroll_events ADD COLUMN finance_account_id TEXT
    REFERENCES finance_accounts(id)''',
  '''ALTER TABLE payroll_advances ADD COLUMN finance_account_id TEXT
    REFERENCES finance_accounts(id)''',
  'DROP TRIGGER finance_post_drawer',
  payrollAwareDrawerSource.postingTrigger(attest: true),
  '''CREATE TABLE finance_payroll_cutover(
    id INTEGER PRIMARY KEY CHECK(id=1), operation_id TEXT NOT NULL UNIQUE,
    effective_at INTEGER NOT NULL, zone TEXT NOT NULL,
    currency_code TEXT NOT NULL, currency_scale INTEGER NOT NULL,
    slip_watermark INTEGER NOT NULL, event_watermark INTEGER NOT NULL,
    advance_watermark INTEGER NOT NULL, reason TEXT NOT NULL,
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id))''',
  '''CREATE TABLE finance_payroll_open_positions(
    cutover_id INTEGER NOT NULL REFERENCES finance_payroll_cutover(id),
    source_type TEXT NOT NULL CHECK(source_type IN ('slip','advance')),
    source_id TEXT NOT NULL, revision INTEGER, amount INTEGER NOT NULL,
    PRIMARY KEY(source_type,source_id),
    CHECK((source_type='slip')=(revision IS NOT NULL)),
    CHECK(amount BETWEEN -9000000000000 AND 9000000000000)) WITHOUT ROWID''',
  '''CREATE TABLE finance_payroll_component_map(
    component_id TEXT NOT NULL, component_revision INTEGER NOT NULL,
    revision INTEGER NOT NULL CHECK(revision>0),
    classification TEXT NOT NULL CHECK(classification IN ('labor','expenseOffset','otherPayable','review')),
    recorded_at INTEGER NOT NULL, reason TEXT NOT NULL,
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    PRIMARY KEY(component_id,component_revision,revision),
    FOREIGN KEY(component_id,component_revision) REFERENCES payroll_components(id,revision)) WITHOUT ROWID''',
  '''CREATE TABLE finance_payroll_posts(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 1125899906842623),
    id TEXT NOT NULL UNIQUE CHECK(length(id) BETWEEN 36 AND 100),
    kind TEXT NOT NULL CHECK(kind IN ('payrollOpening','payrollAccrual','payrollAdjustment',
      'payrollVoid','payrollPayment','payrollPaymentReversal','payrollAdvance')),
    slip_id TEXT, slip_revision INTEGER, event_id TEXT UNIQUE REFERENCES payroll_events(id),
    advance_id TEXT REFERENCES payroll_advances(id),
    effective_at INTEGER NOT NULL, recorded_at INTEGER NOT NULL CHECK(recorded_at>=effective_at),
    time_zone TEXT NOT NULL, currency_code TEXT NOT NULL, currency_scale INTEGER NOT NULL,
    account_id TEXT REFERENCES finance_accounts(id),
    drawer_event TEXT UNIQUE REFERENCES cash_drawer_events(id),
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision),
    CHECK((slip_id IS NULL)=(slip_revision IS NULL)))''',
  '''CREATE UNIQUE INDEX finance_payroll_post_revision
    ON finance_payroll_posts(slip_id,slip_revision) WHERE event_id IS NULL AND slip_id IS NOT NULL''',
  '''CREATE UNIQUE INDEX finance_payroll_post_advance
    ON finance_payroll_posts(advance_id) WHERE kind='payrollAdvance'
    '''
      .trimRight(),
  'CREATE INDEX finance_payroll_post_date ON finance_payroll_posts(effective_at,sequence)',
  '''CREATE TABLE finance_payroll_legs(
    post_id TEXT NOT NULL REFERENCES finance_payroll_posts(id) DEFERRABLE INITIALLY DEFERRED,
    leg TEXT NOT NULL, account_key TEXT NOT NULL, account_id TEXT REFERENCES finance_accounts(id),
    minor INTEGER NOT NULL CHECK(typeof(minor)='integer' AND minor<>0
      AND minor BETWEEN -9007199254740991 AND 9007199254740991),
    PRIMARY KEY(post_id,leg),
    CHECK((account_id IS NOT NULL AND account_id=account_key) OR
      (account_id IS NULL AND account_key IN ('openingOffset','operatingExpense',
        '$payrollPayable','$payrollAdvanceReceivable','$payrollOverpaid','$payrollOtherPayable')))) WITHOUT ROWID''',
  'CREATE INDEX finance_payroll_leg_account ON finance_payroll_legs(account_key,post_id)',
  '''CREATE TABLE finance_payroll_batches(
    id TEXT NOT NULL PRIMARY KEY, period_id TEXT NOT NULL REFERENCES payroll_periods(id),
    account_id TEXT NOT NULL REFERENCES finance_accounts(id), account_revision INTEGER NOT NULL,
    day TEXT NOT NULL, method TEXT NOT NULL CHECK(method IN ('cash','transfer','other')),
    reference TEXT NOT NULL, audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    recorded_at INTEGER NOT NULL)''',
  'CREATE INDEX finance_payroll_batches_period ON finance_payroll_batches(period_id,recorded_at DESC,id)',
  '''CREATE TABLE finance_payroll_batch_items(
    batch_id TEXT NOT NULL REFERENCES finance_payroll_batches(id),
    slip_id TEXT NOT NULL, slip_revision INTEGER NOT NULL,
    operation_id TEXT NOT NULL UNIQUE,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9000000000000),
    PRIMARY KEY(batch_id,slip_id),
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision)) WITHOUT ROWID''',
  '''CREATE TABLE finance_payroll_batch_cancellations(
    batch_id TEXT NOT NULL PRIMARY KEY REFERENCES finance_payroll_batches(id),
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id), reason TEXT NOT NULL,
    recorded_at INTEGER NOT NULL) WITHOUT ROWID''',
  '''CREATE TRIGGER finance_payroll_cancelled_batch_guard BEFORE INSERT ON payroll_events
    WHEN EXISTS(SELECT 1 FROM finance_payroll_batch_items i
      JOIN finance_payroll_batch_cancellations c ON c.batch_id=i.batch_id
      WHERE i.operation_id=NEW.id)
    BEGIN SELECT RAISE(ABORT,'finance_payroll_batch_cancelled'); END''',
  '''CREATE TABLE finance_payroll_legacy_reviews(
    id TEXT NOT NULL PRIMARY KEY, slip_id TEXT NOT NULL, slip_revision INTEGER NOT NULL,
    manual_id TEXT NOT NULL UNIQUE REFERENCES finance_manual_transactions(id),
    matched_minor INTEGER NOT NULL CHECK(typeof(matched_minor)='integer' AND matched_minor>0),
    reason TEXT NOT NULL, audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    recorded_at INTEGER NOT NULL,
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision))''',
  'CREATE INDEX finance_payroll_legacy_review_slip ON finance_payroll_legacy_reviews(slip_id,recorded_at,id)',
  '''CREATE TABLE finance_payroll_legacy_review_reversals(
    id TEXT NOT NULL PRIMARY KEY, review_id TEXT NOT NULL UNIQUE REFERENCES finance_payroll_legacy_reviews(id),
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id), reason TEXT NOT NULL,
    recorded_at INTEGER NOT NULL)''',
  '''CREATE TRIGGER finance_payroll_manual_review_guard BEFORE INSERT ON finance_manual_transactions
    WHEN EXISTS(SELECT 1 FROM finance_payroll_legacy_reviews r WHERE r.manual_id=NEW.reverses
      AND NOT EXISTS(SELECT 1 FROM finance_payroll_legacy_review_reversals x WHERE x.review_id=r.id))
    BEGIN SELECT RAISE(ABORT,'finance_payroll_legacy_review_required'); END''',
  '''CREATE TRIGGER finance_payroll_drawer_reversal_guard BEFORE INSERT ON cash_drawer_events
    WHEN NEW.source_kind='journal_reversal' AND EXISTS(
      SELECT 1 FROM finance_payroll_posts p WHERE p.drawer_event=NEW.source_id)
    BEGIN SELECT RAISE(ABORT,'finance_payroll_reverse_from_source'); END''',
  '''CREATE TRIGGER finance_payroll_leg_sealed BEFORE INSERT ON finance_payroll_legs
    WHEN EXISTS(SELECT 1 FROM finance_payroll_posts p WHERE p.id=NEW.post_id)
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_payroll_post_seal BEFORE INSERT ON finance_payroll_posts
    WHEN NOT EXISTS(SELECT 1 FROM finance_opening f JOIN finance_payroll_cutover c ON c.id=1
      WHERE f.id=1 AND c.effective_at>=f.cutoff_at AND NEW.effective_at>=c.effective_at
        AND NEW.currency_code=c.currency_code AND NEW.currency_scale=c.currency_scale)
    OR (SELECT coalesce(sum(minor),0) FROM finance_payroll_legs l WHERE l.post_id=NEW.id)<>0
    BEGIN SELECT RAISE(ABORT,'finance_payroll_post_invalid'); END''',
  for (final table in const [
    'finance_payroll_cutover',
    'finance_payroll_open_positions',
    'finance_payroll_component_map',
    'finance_payroll_posts',
    'finance_payroll_legs',
    'finance_payroll_batches',
    'finance_payroll_batch_items',
    'finance_payroll_batch_cancellations',
    'finance_payroll_legacy_reviews',
    'finance_payroll_legacy_review_reversals',
  ])
    for (final action in const ['UPDATE', 'DELETE'])
      '''CREATE TRIGGER ${table}_no_${action.toLowerCase()} BEFORE $action ON $table
        BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  'DROP VIEW finance_journal_entries',
  'DROP VIEW finance_journal_lines',
  '''${_journal('finance_journal_entries')}
    UNION ALL SELECT 1125899906842624+p.sequence,'$payrollJournalPrefix'||p.id,
      p.kind,p.id,coalesce(p.slip_id,p.advance_id),p.effective_at,p.time_zone,
      p.currency_code,p.currency_scale,0,0 FROM finance_payroll_posts p''',
  '''${_journal('finance_journal_lines')}
    UNION ALL SELECT '$payrollJournalPrefix'||post_id,leg,account_key,account_id,minor,0
      FROM finance_payroll_legs''',
];

const activePayrollExpenseReview = '''NOT EXISTS(SELECT 1
  FROM finance_payroll_legacy_review_reversals x WHERE x.review_id=r.id)''';

/// Replace the V91 lifetime uniqueness rule with one immutable chain per
/// expense. Copy both tables with their original rowids and references before
/// installing the write guards. No Finance source is replayed in migration.
final payrollReconciliationMigration = <String>[
  'DROP TRIGGER finance_payroll_manual_review_guard',
  'DROP INDEX finance_payroll_legacy_review_slip',
  for (final table in const [
    'finance_payroll_legacy_reviews',
    'finance_payroll_legacy_review_reversals',
  ]) ...[
    'DROP TRIGGER ${table}_no_update',
    'DROP TRIGGER ${table}_no_delete',
    'ALTER TABLE $table RENAME TO ${table}_v91',
  ],
  '''CREATE TABLE finance_payroll_legacy_reviews(
    id TEXT NOT NULL PRIMARY KEY, slip_id TEXT NOT NULL, slip_revision INTEGER NOT NULL,
    manual_id TEXT NOT NULL REFERENCES finance_manual_transactions(id),
    matched_minor INTEGER NOT NULL CHECK(typeof(matched_minor)='integer' AND matched_minor>0),
    reason TEXT NOT NULL, audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    recorded_at INTEGER NOT NULL,
    previous_review_id TEXT UNIQUE REFERENCES finance_payroll_legacy_reviews(id),
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision))''',
  'CREATE INDEX finance_payroll_legacy_review_slip ON finance_payroll_legacy_reviews(slip_id,recorded_at,id)',
  'CREATE INDEX finance_payroll_legacy_review_manual ON finance_payroll_legacy_reviews(manual_id,recorded_at,id)',
  '''CREATE UNIQUE INDEX finance_payroll_legacy_review_root
    ON finance_payroll_legacy_reviews(manual_id) WHERE previous_review_id IS NULL''',
  payrollFinanceMigration.firstWhere(
    (sql) =>
        sql.startsWith('CREATE TABLE finance_payroll_legacy_review_reversals('),
  ),
  '''INSERT INTO finance_payroll_legacy_reviews
    (rowid,id,slip_id,slip_revision,manual_id,matched_minor,reason,audit_id,recorded_at,previous_review_id)
    SELECT rowid,id,slip_id,slip_revision,manual_id,matched_minor,reason,audit_id,recorded_at,NULL
    FROM finance_payroll_legacy_reviews_v91''',
  '''INSERT INTO finance_payroll_legacy_review_reversals(rowid,id,review_id,audit_id,reason,recorded_at)
    SELECT rowid,id,review_id,audit_id,reason,recorded_at FROM finance_payroll_legacy_review_reversals_v91''',
  'DROP TABLE finance_payroll_legacy_review_reversals_v91',
  'DROP TABLE finance_payroll_legacy_reviews_v91',
  for (final sql in payrollFinanceMigration)
    if (sql.startsWith('CREATE TRIGGER finance_payroll_manual_review_guard ') ||
        sql.startsWith('CREATE TRIGGER finance_payroll_legacy_reviews_no_') ||
        sql.startsWith(
          'CREATE TRIGGER finance_payroll_legacy_review_reversals_no_',
        ))
      sql,
  '''CREATE TRIGGER finance_payroll_legacy_review_insert_guard
    BEFORE INSERT ON finance_payroll_legacy_reviews
    WHEN EXISTS(SELECT 1 FROM finance_payroll_legacy_reviews r
      WHERE r.manual_id=NEW.manual_id AND $activePayrollExpenseReview)
    OR EXISTS(SELECT 1 FROM finance_payroll_legacy_review_reversals x WHERE x.id=NEW.id)
    OR (NEW.previous_review_id IS NOT NULL AND NOT EXISTS(
      SELECT 1 FROM finance_payroll_legacy_reviews r JOIN finance_payroll_legacy_review_reversals x ON x.review_id=r.id
      WHERE r.id=NEW.previous_review_id AND r.manual_id=NEW.manual_id AND x.recorded_at<=NEW.recorded_at))
    OR EXISTS(SELECT 1 FROM finance_manual_transactions v WHERE v.reverses=NEW.manual_id)
    BEGIN SELECT RAISE(ABORT,'finance_payroll_legacy_review_invalid'); END''',
  '''CREATE TRIGGER finance_payroll_legacy_release_insert_guard
    BEFORE INSERT ON finance_payroll_legacy_review_reversals
    WHEN EXISTS(SELECT 1 FROM finance_payroll_legacy_reviews r WHERE r.id=NEW.id)
    OR NOT EXISTS(SELECT 1 FROM finance_payroll_legacy_reviews r WHERE r.id=NEW.review_id
      AND r.recorded_at<=NEW.recorded_at
      AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions v WHERE v.reverses=r.manual_id))
    BEGIN SELECT RAISE(ABORT,'finance_payroll_legacy_review_invalid'); END''',
];
