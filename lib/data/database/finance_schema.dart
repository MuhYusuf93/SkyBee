import 'finance_sources.dart';

const financeInternalAccounts = [
  'unassigned',
  'receivable',
  'inventory',
  'supplierPayable',
  'supplierCredit',
  'refundPayable',
  'tax',
  'goods',
  'admin',
  'cogs',
  'costBasis',
  'inventoryFunding',
  'stockAdjustment',
  'providerCost',
  'providerClearing',
  'drawerCounterpart',
  'openingOffset',
];

const financeAccountKinds = [
  'drawer',
  'reserve',
  'bank',
  'wallet',
  'pending',
  'other',
];

String _choices(Iterable<String> values) => values.map((v) => "'$v'").join(',');

const financeVersion = 73;
const financeUnknownCost = 1;
const financeUnknownTax = 2;
const financeUnknownFee = 4;
const financeEstimatedFee = 8;
const financeUnknownDrawer = 16;
const financeUnknownOpening = 32;

const _currencyCheck = '''CHECK((currency_code='IDR' AND currency_scale=0)
  OR (currency_code IN ('USD','MYR','EUR') AND currency_scale=2))''';

/// The journal is sealed by inserting its header last. Deferred FK checks
/// reject abandoned lines and no line can be added to a sealed entry.
final financeSchema = [
  '''CREATE TABLE finance_opening(
    id INTEGER PRIMARY KEY CHECK(id=1), operation_id TEXT NOT NULL UNIQUE,
    cutoff_at INTEGER NOT NULL CHECK(typeof(cutoff_at)='integer' AND cutoff_at>=0),
    time_zone TEXT NOT NULL, currency_code TEXT NOT NULL, currency_scale INTEGER NOT NULL,
    $_currencyCheck)''',
  '''CREATE TABLE finance_accounts(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    kind TEXT NOT NULL CHECK(kind IN(${_choices(financeAccountKinds)})),
    name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 64),
    normalized_name TEXT NOT NULL UNIQUE,
    archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN(0,1)),
    revision INTEGER NOT NULL DEFAULT 1 CHECK(typeof(revision)='integer' AND revision>=1),
    created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
    currency_code TEXT NOT NULL, currency_scale INTEGER NOT NULL,
    $_currencyCheck)''',
  '''CREATE TABLE finance_mappings(
    epoch INTEGER PRIMARY KEY,
    method_id TEXT NOT NULL REFERENCES payment_methods(id),
    account_id TEXT REFERENCES finance_accounts(id),
    created_at INTEGER NOT NULL)''',
  'CREATE INDEX finance_mapping_method ON finance_mappings(method_id,epoch DESC)',
  '''CREATE TABLE finance_entries(
    sequence INTEGER PRIMARY KEY,
    id TEXT NOT NULL UNIQUE,
    kind TEXT NOT NULL CHECK(kind IN(${_choices(['opening', ...financeSources.map((s) => s.kind)])})),
    source_id TEXT NOT NULL CHECK(length(source_id) BETWEEN 1 AND 100),
    related_id TEXT, source_at INTEGER NOT NULL CHECK(typeof(source_at)='integer' AND source_at>=0),
    time_zone TEXT NOT NULL,
    currency_code TEXT NOT NULL, currency_scale INTEGER NOT NULL,
    mapping_epoch INTEGER NOT NULL CHECK(typeof(mapping_epoch)='integer' AND mapping_epoch>=0),
    coverage INTEGER NOT NULL CHECK(typeof(coverage)='integer' AND coverage BETWEEN 0 AND 63),
    CHECK(id=kind||':'||source_id), $_currencyCheck)''',
  'CREATE INDEX finance_entries_kind ON finance_entries(kind,source_id)',
  'CREATE INDEX finance_entries_period ON finance_entries(source_at DESC,sequence DESC)',
  '''CREATE TABLE finance_lines(
    entry_id TEXT NOT NULL REFERENCES finance_entries(id) DEFERRABLE INITIALLY DEFERRED,
    leg TEXT NOT NULL CHECK(length(leg) BETWEEN 1 AND 100),
    account_key TEXT NOT NULL,
    account_id TEXT REFERENCES finance_accounts(id),
    minor INTEGER NOT NULL CHECK(typeof(minor)='integer' AND minor BETWEEN -9007199254740991 AND 9007199254740991),
    residual INTEGER NOT NULL CHECK(typeof(residual)='integer' AND residual BETWEEN -999999 AND 999999
      AND (minor=0 OR residual=0 OR (minor<0)=(residual<0))),
    CHECK((account_id IS NOT NULL AND account_id=account_key) OR
      (account_id IS NULL AND account_key IN(${_choices(financeInternalAccounts)}))),
    PRIMARY KEY(entry_id,leg)) WITHOUT ROWID''',
  'CREATE INDEX finance_lines_account ON finance_lines(account_key,entry_id)',
  '''CREATE TRIGGER finance_closed_entry BEFORE INSERT ON finance_lines
    WHEN EXISTS(SELECT 1 FROM finance_entries WHERE id=NEW.entry_id)
    BEGIN SELECT RAISE(ABORT,'finance_entry_sealed'); END''',
  '''CREATE TRIGGER finance_seal BEFORE INSERT ON finance_entries
    WHEN NOT EXISTS(SELECT 1 FROM finance_opening o WHERE o.currency_code=NEW.currency_code
        AND o.currency_scale=NEW.currency_scale
        AND (NEW.kind<>'opening' OR NEW.related_id=o.operation_id AND NEW.source_at=o.cutoff_at
          AND NEW.time_zone=o.time_zone))
      OR NEW.mapping_epoch<>(SELECT COALESCE(MAX(epoch),0) FROM finance_mappings)
      OR EXISTS(SELECT 1 FROM finance_lines l JOIN finance_accounts a ON a.id=l.account_id
        WHERE l.entry_id=NEW.id AND (a.archived<>0 OR a.currency_code<>NEW.currency_code
          OR a.currency_scale<>NEW.currency_scale))
      OR EXISTS(SELECT 1 FROM finance_lines WHERE entry_id=NEW.id GROUP BY entry_id
        HAVING SUM(minor)<>0 OR SUM(residual)<>0)
    BEGIN SELECT RAISE(ABORT,'finance_entry_invalid'); END''',
  '''CREATE TRIGGER finance_currency_guard BEFORE UPDATE OF currency_code,currency_scale ON store_settings
    WHEN (NEW.currency_code<>OLD.currency_code OR NEW.currency_scale<>OLD.currency_scale)
      AND (EXISTS(SELECT 1 FROM finance_opening) OR EXISTS(SELECT 1 FROM finance_accounts))
    BEGIN SELECT RAISE(ABORT,'currency_requires_conversion'); END''',
  '''CREATE TRIGGER finance_new_account BEFORE INSERT ON finance_accounts
    WHEN NOT EXISTS(SELECT 1 FROM store_settings s WHERE s.id=1
      AND s.currency_code=NEW.currency_code AND s.currency_scale=NEW.currency_scale)
    BEGIN SELECT RAISE(ABORT,'finance_account_currency'); END''',
  '''CREATE TRIGGER finance_account_identity BEFORE UPDATE ON finance_accounts
    WHEN NEW.id<>OLD.id OR NEW.kind<>OLD.kind OR NEW.created_at<>OLD.created_at
      OR NEW.currency_code<>OLD.currency_code OR NEW.currency_scale<>OLD.currency_scale
      OR NEW.revision<>OLD.revision+1 OR OLD.archived=1
    BEGIN SELECT RAISE(ABORT,'finance_account_identity'); END''',
  '''CREATE TRIGGER finance_mapping_destination BEFORE INSERT ON finance_mappings
    WHEN NOT EXISTS(SELECT 1 FROM payment_methods p WHERE p.id=NEW.method_id
      AND (NEW.account_id IS NULL OR p.active=1 AND EXISTS(SELECT 1 FROM finance_accounts a
        WHERE a.id=NEW.account_id AND a.archived=0 AND
        CASE p.kind
          WHEN 'cash' THEN a.kind='drawer'
          WHEN 'qris' THEN a.kind='pending'
          WHEN 'creditCard' THEN a.kind='pending'
          WHEN 'debitCard' THEN a.kind='pending'
          ELSE a.kind<>'drawer'
        END)))
    BEGIN SELECT RAISE(ABORT,'finance_mapping_destination'); END''',
  for (final table in ['opening', 'mappings', 'entries', 'lines', 'accounts'])
    for (final action in ['UPDATE', 'DELETE'])
      if (table != 'accounts' || action == 'DELETE')
        "CREATE TRIGGER finance_${table}_no_${action.toLowerCase()} BEFORE $action ON finance_$table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
  for (final source in financeSources) source.trigger,
];
