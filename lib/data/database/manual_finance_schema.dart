import 'finance_correction_schema.dart';
import 'finance_sources.dart';

const manualFinanceVersion = 75;
const manualFinanceLimit = 9000000000000;
const manualDrawerPrefix = 'finance-manual:';

enum ManualFinanceKind {
  income('otherIncome', 1, 1),
  expense('operatingExpense', -1, 2),
  capital('ownerCapital', 1, 4),
  withdrawal('ownerWithdrawal', -1, 8),
  transfer(null, -1, 16),
  asset('businessAsset', -1, 32),
  loan('loanPrincipal', 1, 32),
  principal('loanPrincipal', -1, 32);

  const ManualFinanceKind(this.counterpart, this.direction, this.flag);
  final String? counterpart;
  final int direction, flag;
  bool get categorized => this == income || this == expense;
}

const manualIncomeSeeds = [
  'commission',
  'services',
  'rentIncome',
  'incentive',
  'interestIncome',
  'otherIncome',
];
const manualExpenseSeeds = [
  'utilities',
  'wages',
  'rentExpense',
  'transport',
  'supplies',
  'maintenance',
  'marketing',
  'cleaning',
  'administration',
  'interestExpense',
  'otherExpense',
];

String _choices(Iterable<String> values) =>
    values.map((value) => "'$value'").join(',');
String _previousView(String name) => financeCorrectionSchema.singleWhere(
  (sql) => sql.startsWith('CREATE VIEW $name AS'),
);

/// The same identifiers and sign rules drive posting and independent restore
/// comparison. Reversals reference immutable source facts.
const manualFinanceLegs = 'finance_manual_expected_lines';
const manualKnownOpening = '''EXISTS(SELECT 1 FROM finance_lines l
  WHERE l.entry_id='opening:'||a.id AND l.leg='position' AND l.account_id=a.id)''';

final _drawer = financeSources
    .singleWhere((source) => source.kind == 'drawer')
    .corrected;
final manualDrawerSource = FinanceSource(
  _drawer.kind,
  _drawer.table,
  _drawer.key,
  _drawer.context,
  _drawer.lines,
  when:
      "(${_drawer.when}) AND substr(NEW.operation_key,1,15)<>'$manualDrawerPrefix'",
);

final manualFinanceSchema = <String>[
  '''CREATE TABLE finance_manual_policy(
    id INTEGER PRIMARY KEY CHECK(id=1),
    flags INTEGER CHECK(flags IS NULL OR typeof(flags)='integer' AND flags BETWEEN 0 AND 63),
    cashier_flags INTEGER NOT NULL DEFAULT 0 CHECK(typeof(cashier_flags)='integer' AND cashier_flags BETWEEN 0 AND 3))''',
  '''CREATE TABLE finance_manual_categories(
    id TEXT PRIMARY KEY NOT NULL,
    kind TEXT NOT NULL CHECK(kind IN('income','expense')),
    seed TEXT UNIQUE,
    name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 64),
    normalized TEXT NOT NULL,
    archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN(0,1)),
    revision INTEGER NOT NULL DEFAULT 1 CHECK(revision>=1),
    UNIQUE(kind,normalized))''',
  '''CREATE TRIGGER finance_manual_categories_identity BEFORE UPDATE ON finance_manual_categories
    WHEN NEW.id IS NOT OLD.id OR NEW.kind IS NOT OLD.kind OR NEW.seed IS NOT OLD.seed
      OR NEW.revision<>OLD.revision+1
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_manual_categories_retain BEFORE DELETE ON finance_manual_categories
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TABLE finance_manual_transactions(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 4503599627370495),
    id TEXT UNIQUE NOT NULL REFERENCES finance_manual_postings(id) DEFERRABLE INITIALLY DEFERRED CHECK(length(id)=36),
    request TEXT NOT NULL,
    kind TEXT NOT NULL CHECK(kind IN(${_choices(ManualFinanceKind.values.map((kind) => kind.name))})),
    account_id TEXT NOT NULL REFERENCES finance_accounts(id),
    destination_id TEXT REFERENCES finance_accounts(id),
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND $manualFinanceLimit),
    category_id TEXT REFERENCES finance_manual_categories(id),
    category_name TEXT,
    category_seed TEXT,
    effective_at INTEGER NOT NULL CHECK(typeof(effective_at)='integer' AND effective_at>=0),
    posted_at INTEGER NOT NULL CHECK(typeof(posted_at)='integer' AND posted_at>=effective_at),
    time_zone TEXT NOT NULL,
    currency_code TEXT NOT NULL,
    currency_scale INTEGER NOT NULL,
    mapping_epoch INTEGER NOT NULL CHECK(mapping_epoch>=0),
    actor TEXT NOT NULL CHECK(actor IN('owner','cashier')),
    note TEXT NOT NULL CHECK(length(note)<=1000),
    reverses TEXT UNIQUE REFERENCES finance_manual_transactions(id),
    replaces TEXT UNIQUE REFERENCES finance_manual_transactions(id),
    residual_account TEXT REFERENCES finance_accounts(id),
    drawer_session TEXT REFERENCES cash_drawer_sessions(id),
    drawer_delta INTEGER NOT NULL DEFAULT 0 CHECK(typeof(drawer_delta)='integer' AND abs(drawer_delta) IN(0,amount)),
    CHECK((destination_id IS NOT NULL)=(kind='transfer') AND destination_id IS NOT account_id),
    CHECK((category_id IS NOT NULL)=(kind IN('income','expense')) AND (category_id IS NULL)=(category_name IS NULL)),
    CHECK(category_id IS NOT NULL OR category_seed IS NULL),
    CHECK(residual_account IS NULL OR (kind='transfer' AND residual_account IN(account_id,destination_id) AND actor='owner')),
    CHECK((drawer_session IS NULL)=(drawer_delta=0)),
    CHECK(reverses IS NULL OR (replaces IS NULL AND actor='owner' AND length(trim(note))>0)),
    CHECK(replaces IS NULL OR actor='owner'),
    CHECK(reverses IS NOT id AND replaces IS NOT id),
    CHECK(actor='owner' OR (kind IN('income','expense') AND reverses IS NULL AND replaces IS NULL)))''',
  'CREATE INDEX finance_manual_transactions_period ON finance_manual_transactions(effective_at DESC,sequence DESC)',
  'CREATE INDEX finance_manual_transactions_account ON finance_manual_transactions(account_id,effective_at)',
  'CREATE INDEX finance_manual_transactions_destination ON finance_manual_transactions(destination_id,effective_at)',
  'CREATE INDEX finance_manual_transactions_category ON finance_manual_transactions(category_id,effective_at)',
  '''CREATE TABLE finance_manual_postings(
    id TEXT PRIMARY KEY NOT NULL REFERENCES finance_manual_transactions(id),
    time_zone TEXT NOT NULL,
    drawer_event TEXT UNIQUE REFERENCES cash_drawer_events(id)) WITHOUT ROWID''',
  '''CREATE TABLE finance_manual_lines(
    id TEXT NOT NULL REFERENCES finance_manual_postings(id) DEFERRABLE INITIALLY DEFERRED,
    leg TEXT NOT NULL CHECK(leg IN('funds','counterpart')),
    account_key TEXT NOT NULL,
    minor INTEGER NOT NULL CHECK(typeof(minor)='integer' AND abs(minor) BETWEEN 1 AND $manualFinanceLimit),
    PRIMARY KEY(id,leg)) WITHOUT ROWID''',
  'CREATE INDEX finance_manual_lines_account ON finance_manual_lines(account_key,id)',
  '''CREATE VIEW $manualFinanceLegs AS
    WITH facts AS (SELECT t.*,CASE t.kind
      ${ManualFinanceKind.values.map((kind) => "WHEN '${kind.name}' THEN ${kind.direction}").join(' ')}
      END * CASE WHEN t.reverses IS NULL THEN 1 ELSE -1 END * t.amount AS delta,
      CASE t.kind ${ManualFinanceKind.values.where((kind) => kind.counterpart != null).map((kind) => "WHEN '${kind.name}' THEN '${kind.counterpart}'").join(' ')}
        ELSE t.destination_id END AS counterpart
      FROM finance_manual_transactions t)
    SELECT id,'funds' AS leg,account_id AS account_key,delta AS minor FROM facts
    UNION ALL SELECT id,'counterpart',counterpart,-delta FROM facts''',
  '''CREATE VIEW finance_manual_invalid_source AS
    SELECT t.id FROM finance_manual_transactions t
    LEFT JOIN finance_opening o ON o.id=1
    LEFT JOIN finance_accounts a ON a.id=t.account_id
    LEFT JOIN finance_accounts b ON b.id=t.destination_id
    LEFT JOIN finance_manual_categories c ON c.id=t.category_id
    LEFT JOIN finance_manual_transactions original ON original.id=t.reverses
    LEFT JOIN finance_manual_transactions replaced ON replaced.id=t.replaces
    LEFT JOIN finance_manual_transactions reversal ON reversal.reverses=t.replaces
    WHERE o.id IS NULL OR t.effective_at<o.cutoff_at
      OR t.currency_code<>o.currency_code OR t.currency_scale<>o.currency_scale
      OR t.mapping_epoch<>0 AND NOT EXISTS(SELECT 1 FROM finance_mappings m WHERE m.epoch=t.mapping_epoch)
      OR a.id IS NULL OR a.kind='pending' OR a.currency_code<>t.currency_code OR a.currency_scale<>t.currency_scale
      OR t.effective_at<MAX(a.created_at,COALESCE((SELECT effective_at FROM finance_account_openings WHERE account_id=a.id),0))
      OR t.destination_id IS NOT NULL AND (b.id IS NULL OR b.kind='pending'
        OR b.currency_code<>t.currency_code OR b.currency_scale<>t.currency_scale
        OR t.effective_at<MAX(b.created_at,COALESCE((SELECT effective_at FROM finance_account_openings WHERE account_id=b.id),0)))
      OR t.category_id IS NOT NULL AND (c.kind IS NOT t.kind OR t.category_seed IS NOT NULL AND t.category_seed IS NOT c.seed)
      OR t.reverses IS NOT NULL AND (
        original.id IS NULL OR original.sequence>=t.sequence OR original.reverses IS NOT NULL
        OR t.kind<>original.kind OR t.amount<>original.amount OR t.account_id<>original.account_id
        OR t.destination_id IS NOT original.destination_id OR t.category_id IS NOT original.category_id
        OR t.category_name IS NOT original.category_name OR t.category_seed IS NOT original.category_seed
        OR t.residual_account IS NOT original.residual_account OR original.drawer_session IS NOT NULL
        OR t.drawer_session IS NOT NULL OR t.effective_at<>original.effective_at OR t.time_zone<>original.time_zone)
      OR t.replaces IS NOT NULL AND (replaced.sequence>=t.sequence OR reversal.id IS NULL
        OR reversal.sequence>=t.sequence OR replaced.kind<>t.kind OR replaced.residual_account IS NOT NULL)
      OR t.residual_account IS NOT NULL AND NOT EXISTS(SELECT 1 FROM finance_accounts a
        WHERE a.id=t.residual_account AND a.archived=1 AND $manualKnownOpening)
      OR t.actor='cashier' AND (a.kind<>'drawer' OR a.id IS NOT (SELECT account_id
        FROM finance_mappings WHERE method_id='cash' AND epoch<=t.mapping_epoch ORDER BY epoch DESC LIMIT 1))
      OR t.drawer_session IS NOT NULL AND NOT EXISTS(SELECT 1 FROM cash_drawer_sessions s
        JOIN $manualFinanceLegs l ON l.id=t.id AND l.minor=t.drawer_delta
        WHERE s.id=t.drawer_session AND s.time_zone=t.time_zone AND s.currency_code=t.currency_code
          AND s.currency_scale=t.currency_scale AND s.created_at<=t.effective_at
          AND l.account_key IS (SELECT account_id FROM finance_mappings
            WHERE method_id='cash' AND epoch<=t.mapping_epoch ORDER BY epoch DESC LIMIT 1))''',
  '''CREATE VIEW finance_manual_invalid_posting AS
    SELECT p.id FROM finance_manual_postings p
    LEFT JOIN finance_manual_transactions t ON t.id=p.id
    LEFT JOIN cash_drawer_events d ON d.id=p.drawer_event
    WHERE t.id IS NULL OR t.time_zone<>p.time_zone
      OR (p.drawer_event IS NULL)<>(t.drawer_session IS NULL)
      OR p.drawer_event IS NOT NULL AND (d.session_id IS NOT t.drawer_session OR d.source_id IS NOT t.id
        OR d.operation_key IS NOT ('$manualDrawerPrefix'||t.id)
        OR d.source_kind IS NOT CASE WHEN t.drawer_delta>0 THEN 'journal_in' ELSE 'journal_out' END
        OR d.cash_in_minor<>MAX(t.drawer_delta,0) OR d.cash_out_minor<>MAX(-t.drawer_delta,0)
        OR d.created_at<t.posted_at)
      OR EXISTS(SELECT leg,account_key,minor FROM $manualFinanceLegs WHERE id=p.id
        EXCEPT SELECT leg,account_key,minor FROM finance_manual_lines WHERE id=p.id)
      OR EXISTS(SELECT leg,account_key,minor FROM finance_manual_lines WHERE id=p.id
        EXCEPT SELECT leg,account_key,minor FROM $manualFinanceLegs WHERE id=p.id)''',
  '''CREATE TRIGGER finance_manual_source_guard AFTER INSERT ON finance_manual_transactions
    WHEN EXISTS(SELECT 1 FROM finance_manual_invalid_source WHERE id=NEW.id)
      OR NEW.reverses IS NULL AND EXISTS(SELECT 1 FROM finance_accounts a
        WHERE a.id IN(NEW.account_id,NEW.destination_id) AND a.archived=1 AND a.id IS NOT NEW.residual_account)
      OR NEW.reverses IS NULL AND NEW.category_id IS NOT NULL AND NOT EXISTS(
        SELECT 1 FROM finance_manual_categories c WHERE c.id=NEW.category_id AND c.archived=0
          AND c.name=NEW.category_name AND NEW.category_seed IS CASE WHEN c.name=c.seed THEN c.seed END)
      OR NEW.mapping_epoch<>(SELECT COALESCE(MAX(epoch),0) FROM finance_mappings)
    BEGIN SELECT RAISE(ABORT,'finance_manual_invalid'); END''',
  '''CREATE TRIGGER finance_manual_posting_guard AFTER INSERT ON finance_manual_postings
    WHEN EXISTS(SELECT 1 FROM finance_manual_invalid_posting WHERE id=NEW.id)
    BEGIN SELECT RAISE(ABORT,'finance_manual_invalid'); END''',
  '''CREATE TRIGGER finance_manual_lines_seal BEFORE INSERT ON finance_manual_lines
    WHEN EXISTS(SELECT 1 FROM finance_manual_postings WHERE id=NEW.id)
    BEGIN SELECT RAISE(ABORT,'finance_entry_sealed'); END''',
  '''CREATE TRIGGER finance_manual_drawer_guard BEFORE INSERT ON cash_drawer_events
    WHEN substr(NEW.operation_key,1,15)='$manualDrawerPrefix'
       AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions t WHERE t.id=NEW.source_id
         AND t.drawer_session=NEW.session_id AND '$manualDrawerPrefix'||t.id=NEW.operation_key
         AND t.drawer_delta=NEW.cash_in_minor-NEW.cash_out_minor)
      OR NEW.source_kind='journal_reversal' AND EXISTS(SELECT 1 FROM finance_manual_postings p
         WHERE p.drawer_event=NEW.source_id)
    BEGIN SELECT RAISE(ABORT,'finance_manual_drawer_invalid'); END''',
  '''CREATE TRIGGER finance_manual_opening_guard BEFORE INSERT ON finance_account_openings
    WHEN EXISTS(SELECT 1 FROM finance_manual_lines WHERE account_key=NEW.account_id)
    BEGIN SELECT RAISE(ABORT,'finance_account_opening_ineligible'); END''',
  for (final table in ['transactions', 'postings', 'lines'])
    for (final action in ['UPDATE', 'DELETE'])
      "CREATE TRIGGER finance_manual_${table}_no_${action.toLowerCase()} BEFORE $action ON finance_manual_$table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  manualDrawerSource.postingTrigger(attest: true),
  '''${_previousView('finance_journal_entries')}
    UNION ALL SELECT t.sequence-4503599627370496,'manual:'||t.id,t.kind,t.id,
      COALESCE(t.reverses,t.replaces),t.effective_at,t.time_zone,
      t.currency_code,t.currency_scale,t.mapping_epoch,0
    FROM finance_manual_transactions t JOIN finance_manual_postings p ON p.id=t.id''',
  '''${_previousView('finance_journal_lines')}
    UNION ALL SELECT 'manual:'||l.id,l.leg,l.account_key,
      CASE WHEN length(l.account_key)=36 THEN l.account_key END,l.minor,0
    FROM finance_manual_lines l''',
];

final manualFinanceMigration = [
  'DROP TRIGGER finance_post_drawer',
  'DROP VIEW finance_journal_entries',
  'DROP VIEW finance_journal_lines',
  ...manualFinanceSchema,
  'INSERT INTO finance_manual_policy(id) VALUES(1)',
  for (final (kind, seeds) in [
    ('income', manualIncomeSeeds),
    ('expense', manualExpenseSeeds),
  ])
    for (final seed in seeds)
      "INSERT INTO finance_manual_categories(id,kind,seed,name,normalized) VALUES('seed:$seed','$kind','$seed','$seed','@seed:$seed')",
];
int manualFinanceDefaultFlags(String? origin) => switch (origin) {
  'growing' => 31,
  'advanced' || 'custom' => 63,
  _ => 0,
};
