import 'finance_settlement_schema.dart';
import 'manual_finance_schema.dart';

const investorVersion = 82;
const investorPayable = 'investorDistributionPayable';
const investorEquity = 'investorEquityDistribution';
const investorLimit = manualFinanceLimit;
bool investorDefaultEnabled(String? profile) =>
    profile == 'advanced' || profile == 'custom';

String _journal(String name) => financeSettlementSchema.singleWhere(
  (statement) => statement.startsWith('CREATE VIEW $name AS'),
);

final _journalEntryWithPartners = _journal('finance_journal_entries')
    .replaceFirst(
      "'manual:'||t.id,t.kind,t.id,",
      """'manual:'||t.id,CASE im.kind
      WHEN 'initial' THEN 'investorCapital'
      WHEN 'additional' THEN 'investorCapital'
      WHEN 'capitalReturn' THEN 'investorCapitalReturn'
      WHEN 'payment' THEN 'investorPayment'
      ELSE t.kind END,t.id,""",
    )
    .replaceFirst(
      'COALESCE(t.reverses,t.replaces),t.effective_at,',
      'COALESCE(im.reverses,im.decision,t.reverses,t.replaces),t.effective_at,',
    )
    .replaceFirst(
      'FROM finance_manual_transactions t JOIN finance_manual_postings p ON p.id=t.id',
      '''FROM finance_manual_transactions t JOIN finance_manual_postings p ON p.id=t.id
    LEFT JOIN finance_investor_movements im ON im.source=t.id''',
    );

final _journalLineWithPartners = _journal('finance_journal_lines')
    .replaceFirst(
      "'manual:'||l.id,l.leg,l.account_key,",
      """'manual:'||l.id,l.leg,CASE WHEN im.id IS NULL OR l.leg<>'counterpart' THEN l.account_key
      WHEN im.kind='payment' THEN '$investorPayable' ELSE 'ownerCapital' END,""",
    )
    .replaceFirst(
      'FROM finance_manual_lines l',
      'FROM finance_manual_lines l LEFT JOIN finance_investor_movements im ON im.source=l.id',
    );

final investorSchema = [
  '''CREATE TABLE finance_investor_commands(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    request TEXT NOT NULL CHECK(length(request) BETWEEN 1 AND 120000),
    recorded_at INTEGER NOT NULL CHECK(recorded_at>=0))''',
  '''CREATE TABLE finance_investor_participants(
    id TEXT PRIMARY KEY NOT NULL REFERENCES finance_investor_commands(id))''',
  '''CREATE TABLE finance_investor_profiles(
    participant TEXT NOT NULL REFERENCES finance_investor_participants(id),
    revision INTEGER NOT NULL CHECK(revision>=1),
    operation TEXT NOT NULL UNIQUE REFERENCES finance_investor_commands(id),
    name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 96),
    normalized TEXT NOT NULL CHECK(length(normalized)>0),
    roles INTEGER NOT NULL CHECK(roles BETWEEN 1 AND 15),
    joined TEXT NOT NULL,
    phone TEXT CHECK(length(phone)<=48),
    email TEXT CHECK(length(email)<=254),
    note TEXT NOT NULL CHECK(length(note)<=500),
    archived INTEGER NOT NULL CHECK(archived IN(0,1)),
    PRIMARY KEY(participant,revision))''',
  'CREATE INDEX finance_investor_profile_list '
      'ON finance_investor_profiles(archived,normalized,participant,revision)',
  '''CREATE VIEW finance_investor_current_profiles AS
    SELECT p.* FROM finance_investor_profiles p WHERE NOT EXISTS(
      SELECT 1 FROM finance_investor_profiles n
      WHERE n.participant=p.participant AND n.revision>p.revision)''',
  '''CREATE TABLE finance_investor_agreements(
    id TEXT PRIMARY KEY NOT NULL REFERENCES finance_investor_commands(id),
    kind TEXT NOT NULL CHECK(kind IN('ownership','profit')),
    day TEXT NOT NULL,
    effective_at INTEGER NOT NULL CHECK(effective_at>=0),
    time_zone TEXT NOT NULL,
    basis TEXT NOT NULL CHECK(basis IN('manual','capital')),
    evidence TEXT NOT NULL CHECK(length(trim(evidence)) BETWEEN 1 AND 500),
    UNIQUE(kind,effective_at))''',
  '''CREATE TABLE finance_investor_shares(
    agreement TEXT NOT NULL REFERENCES finance_investor_agreements(id),
    participant TEXT NOT NULL REFERENCES finance_investor_participants(id),
    profile_revision INTEGER NOT NULL,
    bps INTEGER NOT NULL CHECK(typeof(bps)='integer' AND bps BETWEEN 0 AND 10000),
    PRIMARY KEY(agreement,participant),
    FOREIGN KEY(participant,profile_revision) REFERENCES finance_investor_profiles(participant,revision))''',
  '''CREATE TABLE finance_investor_decisions(
    sequence INTEGER PRIMARY KEY CHECK(sequence BETWEEN 1 AND 2251799813685247),
    id TEXT UNIQUE NOT NULL REFERENCES finance_investor_commands(id),
    first_day TEXT NOT NULL,
    last_day TEXT NOT NULL,
    period_start INTEGER NOT NULL,
    period_end INTEGER NOT NULL CHECK(period_end>period_start),
    effective_at INTEGER NOT NULL CHECK(effective_at>=period_start),
    time_zone TEXT NOT NULL,
    currency_code TEXT NOT NULL,
    currency_scale INTEGER NOT NULL,
    source TEXT NOT NULL CHECK(length(trim(source)) BETWEEN 1 AND 120),
    evidence TEXT NOT NULL CHECK(length(trim(evidence)) BETWEEN 1 AND 500),
    basis TEXT NOT NULL CHECK(basis IN('recorded','external')),
    method TEXT NOT NULL CHECK(method IN('ownership','profit','manual')),
    agreement TEXT REFERENCES finance_investor_agreements(id),
    approved INTEGER NOT NULL CHECK(typeof(approved)='integer' AND approved BETWEEN 1 AND $investorLimit),
    retained INTEGER NOT NULL CHECK(typeof(retained)='integer' AND retained>=0 AND retained<approved),
    reverses TEXT UNIQUE REFERENCES finance_investor_decisions(id),
    CHECK((method='manual')=(agreement IS NULL)))''',
  'CREATE INDEX finance_investor_decision_period ON finance_investor_decisions(period_start,period_end)',
  'CREATE INDEX finance_investor_decision_source ON finance_investor_decisions(source)',
  '''CREATE TABLE finance_investor_allocations(
    decision TEXT NOT NULL REFERENCES finance_investor_decisions(id),
    participant TEXT NOT NULL REFERENCES finance_investor_participants(id),
    profile_revision INTEGER NOT NULL,
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 0 AND $investorLimit),
    PRIMARY KEY(decision,participant),
    FOREIGN KEY(participant,profile_revision) REFERENCES finance_investor_profiles(participant,revision))''',
  'CREATE INDEX finance_investor_allocations_participant '
      'ON finance_investor_allocations(participant,decision)',
  '''CREATE TABLE finance_investor_movements(
    id TEXT PRIMARY KEY NOT NULL REFERENCES finance_investor_commands(id),
    kind TEXT NOT NULL CHECK(kind IN('initial','additional','capitalReturn','payment')),
    source TEXT NOT NULL UNIQUE REFERENCES finance_manual_transactions(id) DEFERRABLE INITIALLY DEFERRED,
    participant TEXT NOT NULL REFERENCES finance_investor_participants(id),
    decision TEXT,
    reverses TEXT UNIQUE REFERENCES finance_investor_movements(id),
    CHECK(id=source AND (kind='payment')=(decision IS NOT NULL)),
    FOREIGN KEY(decision,participant) REFERENCES finance_investor_allocations(decision,participant))''',
  'CREATE INDEX finance_investor_movements_participant ON finance_investor_movements(participant,decision)',
  '''CREATE TABLE finance_investor_attributions(
    id TEXT PRIMARY KEY NOT NULL REFERENCES finance_investor_commands(id),
    source TEXT NOT NULL REFERENCES finance_manual_transactions(id),
    participant TEXT NOT NULL REFERENCES finance_investor_participants(id),
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND $investorLimit),
    effective_at INTEGER NOT NULL CHECK(effective_at>=0),
    evidence TEXT NOT NULL CHECK(length(trim(evidence)) BETWEEN 1 AND 500),
    reverses TEXT UNIQUE REFERENCES finance_investor_attributions(id))''',
  'CREATE INDEX finance_investor_attributions_source ON finance_investor_attributions(source)',
  'CREATE INDEX finance_investor_attributions_participant ON finance_investor_attributions(participant,effective_at)',
  '''CREATE VIEW finance_investor_unallocated AS
    SELECT t.id,t.account_id,t.effective_at,t.posted_at,t.amount,t.note,
      t.currency_code,t.currency_scale,t.time_zone,
      t.amount-coalesce((SELECT sum(CASE WHEN a.reverses IS NULL THEN a.amount ELSE -a.amount END)
        FROM finance_investor_attributions a WHERE a.source=t.id),0) AS remaining
    FROM finance_manual_transactions t
    WHERE t.kind='capital' AND t.reverses IS NULL AND t.actor='owner'
      AND NOT EXISTS(SELECT 1 FROM finance_investor_movements m WHERE m.source=t.id)
      AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions r WHERE r.reverses=t.id)''',
  '''CREATE VIEW finance_investor_capital_facts AS
    SELECT m.id,m.participant,m.kind,t.account_id,t.effective_at,t.posted_at,t.note,t.currency_code,t.currency_scale,
      t.amount*(CASE t.kind WHEN 'capital' THEN 1 ELSE -1 END) AS minor,m.reverses,t.id AS source
    FROM finance_investor_movements m JOIN finance_manual_transactions t ON t.id=m.source WHERE m.kind<>'payment'
    UNION ALL SELECT a.id,a.participant,'attribution',t.account_id,a.effective_at,c.recorded_at,a.evidence,
      t.currency_code,t.currency_scale,a.amount*(CASE WHEN a.reverses IS NULL THEN 1 ELSE -1 END),a.reverses,t.id
    FROM finance_investor_attributions a JOIN finance_manual_transactions t ON t.id=a.source
    JOIN finance_investor_commands c ON c.id=a.id''',
  """CREATE VIEW finance_investor_payment_facts AS
    SELECT m.id,m.decision,m.participant,t.account_id,t.effective_at,t.posted_at,t.note,t.currency_code,t.currency_scale,
      t.amount*(CASE WHEN m.reverses IS NULL THEN 1 ELSE -1 END) AS minor,m.reverses
    FROM finance_investor_movements m JOIN finance_manual_transactions t ON t.id=m.source WHERE m.kind='payment'""",
  '''CREATE TRIGGER finance_investor_manual_reversal BEFORE INSERT ON finance_manual_transactions
    WHEN EXISTS (SELECT 1 FROM finance_investor_movements m WHERE m.source=NEW.reverses)
      OR EXISTS (SELECT 1 FROM finance_investor_attributions a WHERE a.source=NEW.reverses
        AND NOT EXISTS (SELECT 1 FROM finance_investor_attributions r WHERE r.reverses=a.id)
        AND a.reverses IS NULL)
    BEGIN SELECT RAISE(ABORT,'finance_investor_dependency'); END''',
  for (final table in [
    'commands',
    'participants',
    'profiles',
    'agreements',
    'shares',
    'decisions',
    'allocations',
    'movements',
    'attributions',
  ])
    for (final action in ['UPDATE', 'DELETE'])
      "CREATE TRIGGER finance_investor_${table}_no_${action.toLowerCase()} BEFORE $action "
          "ON finance_investor_$table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  '''$_journalEntryWithPartners
    UNION ALL SELECT d.sequence-9007199254740991,'investor:'||d.id,
      CASE WHEN d.reverses IS NULL THEN 'investorDetermination' ELSE 'investorDecisionReversal' END,
      d.id,d.reverses,d.effective_at,d.time_zone,d.currency_code,d.currency_scale,0,0
    FROM finance_investor_decisions d''',
  '''$_journalLineWithPartners
    UNION ALL SELECT 'investor:'||id,'distribution','$investorEquity',NULL,
      (approved-retained)*CASE WHEN reverses IS NULL THEN 1 ELSE -1 END,0 FROM finance_investor_decisions
    UNION ALL SELECT 'investor:'||id,'payable','$investorPayable',NULL,
      (approved-retained)*CASE WHEN reverses IS NULL THEN -1 ELSE 1 END,0 FROM finance_investor_decisions''',
];

final investorMigration = [
  '''ALTER TABLE store_feature_policy ADD COLUMN investor_enabled INTEGER
    CHECK(investor_enabled IS NULL OR investor_enabled IN(0,1))''',
  'DROP VIEW finance_journal_entries',
  'DROP VIEW finance_journal_lines',
  ...investorSchema,
];
