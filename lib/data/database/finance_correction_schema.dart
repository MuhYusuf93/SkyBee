import 'finance_sources.dart';

const financeCorrectionVersion = 74;

/// Archived V73 records keep their original SQL and posting rules. V74 adds
/// independent witnesses and a supplemental balanced cash reclassification.
final financeCorrectionSchema = <String>[
  '''CREATE TABLE finance_boundary(
    id INTEGER PRIMARY KEY CHECK(id=1),
    legacy_last_sequence INTEGER NOT NULL CHECK(legacy_last_sequence>=0),
    legacy_activated INTEGER NOT NULL CHECK(legacy_activated IN(0,1)))''',
  '''CREATE TABLE finance_source_exemptions(
    entry_id TEXT PRIMARY KEY NOT NULL) WITHOUT ROWID''',
  '''CREATE TABLE finance_source_postings(
    entry_id TEXT PRIMARY KEY NOT NULL REFERENCES finance_entries(id),
    mapping_epoch INTEGER NOT NULL CHECK(mapping_epoch>=0),
    time_zone TEXT NOT NULL) WITHOUT ROWID''',
  '''CREATE TABLE finance_cutover_accounts(
    account_id TEXT PRIMARY KEY NOT NULL REFERENCES finance_accounts(id)) WITHOUT ROWID''',
  '''CREATE TABLE finance_cutover_seal(
    id INTEGER PRIMARY KEY CHECK(id=1) REFERENCES finance_opening(id),
    exemptions INTEGER NOT NULL CHECK(exemptions>=0),
    accounts INTEGER NOT NULL CHECK(accounts>=0))''',
  '''CREATE TABLE finance_account_openings(
    account_id TEXT PRIMARY KEY NOT NULL REFERENCES finance_accounts(id),
    operation_id TEXT NOT NULL UNIQUE,
    entry_id TEXT NOT NULL UNIQUE REFERENCES finance_entries(id) DEFERRABLE INITIALLY DEFERRED,
    opening_minor INTEGER CHECK(opening_minor IS NULL OR
      (typeof(opening_minor)='integer' AND opening_minor BETWEEN 0 AND 9000000000000)),
    effective_at INTEGER NOT NULL CHECK(typeof(effective_at)='integer' AND effective_at>=0),
    time_zone TEXT NOT NULL,
    CHECK(entry_id='opening:'||account_id)) WITHOUT ROWID''',
  '''CREATE TABLE finance_cash_corrections(
    sequence INTEGER PRIMARY KEY,
    origin_id TEXT NOT NULL,
    origin_leg TEXT NOT NULL,
    account_id TEXT NOT NULL REFERENCES finance_accounts(id),
    minor INTEGER NOT NULL CHECK(typeof(minor)='integer' AND minor<>0),
    UNIQUE(origin_id,origin_leg),
    FOREIGN KEY(origin_id,origin_leg) REFERENCES finance_lines(entry_id,leg))''',
  'CREATE INDEX finance_cash_corrections_account ON finance_cash_corrections(account_id)',
  '''CREATE UNIQUE INDEX finance_cash_corrections_entry ON finance_cash_corrections(
    ('cashCorrection:'||origin_id||':'||origin_leg))''',
  '''CREATE VIEW finance_journal_entries AS
    SELECT * FROM finance_entries
    UNION ALL SELECT -r.sequence,'cashCorrection:'||r.origin_id||':'||r.origin_leg,
      'cashCorrection',r.origin_id||':'||r.origin_leg,r.origin_id,e.source_at,e.time_zone,
      e.currency_code,e.currency_scale,e.mapping_epoch,0
    FROM finance_cash_corrections r JOIN finance_entries e ON e.id=r.origin_id''',
  '''CREATE VIEW finance_journal_lines AS
    SELECT * FROM finance_lines
    UNION ALL SELECT 'cashCorrection:'||origin_id||':'||origin_leg,
      'funds',account_id,account_id,minor,0 FROM finance_cash_corrections
    UNION ALL SELECT 'cashCorrection:'||origin_id||':'||origin_leg,
      'counterpart','unassigned',NULL,-minor,0 FROM finance_cash_corrections''',
  '''CREATE VIEW finance_expected_cash_corrections AS
    SELECT e.id AS origin_id,l.leg AS origin_leg,m.account_id,l.minor
    FROM finance_boundary b JOIN finance_entries e ON e.sequence<=b.legacy_last_sequence
    JOIN finance_lines l ON l.entry_id=e.id AND l.account_key='unassigned' AND l.residual=0 AND l.minor<>0
    JOIN finance_mappings m ON m.epoch=(SELECT epoch FROM finance_mappings
      WHERE method_id='cash' AND epoch<=e.mapping_epoch ORDER BY epoch DESC LIMIT 1)
    WHERE m.account_id IS NOT NULL AND (
      ${financeSources.where((s) => financeDrawerEvidence.containsKey(s.kind)).map(_historicalCash).join('\n OR ')}
    )''',
  for (final table in [
    'boundary',
    'source_exemptions',
    'source_postings',
    'cutover_accounts',
    'cutover_seal',
    'account_openings',
    'cash_corrections',
  ])
    for (final action in ['UPDATE', 'DELETE'])
      "CREATE TRIGGER finance_${table}_no_${action.toLowerCase()} BEFORE $action ON finance_$table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  for (final table in ['source_exemptions', 'cutover_accounts'])
    '''CREATE TRIGGER finance_${table}_sealed BEFORE INSERT ON finance_$table
      WHEN EXISTS(SELECT 1 FROM finance_cutover_seal)
      BEGIN SELECT RAISE(ABORT,'finance_cutover_sealed'); END''',
  '''CREATE TRIGGER finance_account_opening_eligible BEFORE INSERT ON finance_account_openings
    WHEN NOT EXISTS(SELECT 1 FROM finance_opening)
      OR NOT EXISTS(SELECT 1 FROM finance_accounts a WHERE a.id=NEW.account_id AND a.archived=0)
      OR EXISTS(SELECT 1 FROM finance_entries WHERE id=NEW.entry_id)
      OR EXISTS(SELECT 1 FROM finance_lines WHERE account_key=NEW.account_id)
      OR EXISTS(SELECT 1 FROM finance_cash_corrections WHERE account_id=NEW.account_id)
    BEGIN SELECT RAISE(ABORT,'finance_account_opening_ineligible'); END''',
  '''CREATE TRIGGER finance_seal BEFORE INSERT ON finance_entries
    WHEN NOT EXISTS(SELECT 1 FROM finance_opening o WHERE o.currency_code=NEW.currency_code
        AND o.currency_scale=NEW.currency_scale
        AND (NEW.kind<>'opening' OR NEW.related_id=o.operation_id AND NEW.source_at=o.cutoff_at
          AND NEW.time_zone=o.time_zone OR EXISTS(SELECT 1 FROM finance_account_openings a
          WHERE a.entry_id=NEW.id AND a.operation_id=NEW.related_id
            AND a.effective_at=NEW.source_at AND a.time_zone=NEW.time_zone)))
      OR NEW.mapping_epoch<>(SELECT COALESCE(MAX(epoch),0) FROM finance_mappings)
      OR EXISTS(SELECT 1 FROM finance_lines l JOIN finance_accounts a ON a.id=l.account_id
        WHERE l.entry_id=NEW.id AND (a.archived<>0 OR a.currency_code<>NEW.currency_code
          OR a.currency_scale<>NEW.currency_scale))
      OR EXISTS(SELECT 1 FROM finance_lines WHERE entry_id=NEW.id GROUP BY entry_id
        HAVING SUM(minor)<>0 OR SUM(residual)<>0)
    BEGIN SELECT RAISE(ABORT,'finance_entry_invalid'); END''',
  // The existing writer opens finance in one serialized transaction. Snapshot
  // the eligible pre-cutover origins inside that same SQLite transaction.
  '''CREATE TRIGGER finance_capture_cutover AFTER INSERT ON finance_opening
    BEGIN
      INSERT INTO finance_cutover_accounts SELECT id FROM finance_accounts WHERE archived=0;
      ${financeSources.map((source) => '${source.preexisting()};').join('\n')}
      $_sealCutover;
    END''',
  for (final source in financeSources)
    source.corrected.postingTrigger(attest: true),
];

const _sealCutover = '''INSERT INTO finance_cutover_seal
  SELECT 1,(SELECT COUNT(*) FROM finance_source_exemptions),
    (SELECT COUNT(*) FROM finance_cutover_accounts) FROM finance_opening''';

String _historicalCash(FinanceSource source) {
  final context = source.corrected.context.replaceAll('NEW.', 'n.');
  final identity = source.key.replaceAll('NEW.', 'n.');
  final condition = source.when.replaceAll('NEW.', 'n.');
  final leg = switch (source.kind) {
    'sale' || 'collection' =>
      '''EXISTS(SELECT 1 FROM payment_events p
      WHERE p.payment_id=c.payment_id AND p.method_id='cash' AND l.leg='instrument:'||p.ordinal)''',
    _ => "l.leg='funds'",
  };
  return '''(e.kind='${source.kind}' AND EXISTS(SELECT 1 FROM ${source.table} n
    WHERE ($identity)=e.source_id AND ($condition)
      AND EXISTS(SELECT 1 FROM ($context) c WHERE c.financial_drawer=1 AND $leg)))''';
}

final financeCorrectionMigration = <String>[
  'DROP TRIGGER finance_seal',
  for (final source in financeSources)
    'DROP TRIGGER finance_post_${source.kind}',
  ...financeCorrectionSchema,
  '''INSERT INTO finance_boundary SELECT 1,COALESCE(MAX(sequence),0),
     EXISTS(SELECT 1 FROM finance_opening) FROM finance_entries''',
  '''INSERT INTO finance_cutover_accounts SELECT a.id FROM finance_accounts a
     JOIN finance_entries e ON e.id='opening:'||a.id''',
  // Legacy history without a header has no independent commit-order witness.
  // Preserve it as an explicit exception, never infer a cutoff from UTC order.
  for (final source in financeSources)
    "${source.preexisting(migration: true)} AND EXISTS(SELECT 1 FROM finance_opening)",
  _sealCutover,
  '''INSERT INTO finance_cash_corrections(origin_id,origin_leg,account_id,minor)
     SELECT origin_id,origin_leg,account_id,minor FROM finance_expected_cash_corrections
     ORDER BY origin_id,origin_leg''',
];
