const payrollVersion = 89;
const payrollRefinementVersion = 90;

/// V89 revisions keep their original terms. A null date identifies a legacy
/// baseline whose effective date was never recorded.
final payrollRefinementSchema = <String>[
  'ALTER TABLE payroll_components ADD COLUMN effective_day TEXT',
  '''ALTER TABLE payroll_slips ADD COLUMN snapshot_contract INTEGER NOT NULL DEFAULT 1
    CHECK(snapshot_contract IN (1,2))''',
  'CREATE INDEX payroll_component_effective ON payroll_components(id,effective_day DESC,revision DESC)',
  'CREATE INDEX payroll_slip_draft_scope ON payroll_slips(period_id,employee_id,employment_period,id,revision)',
  '''CREATE TABLE payroll_allocation_corrections(
    allocation_id TEXT NOT NULL REFERENCES payroll_events(id),
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    slip_id TEXT NOT NULL, slip_revision INTEGER NOT NULL,
    day TEXT NOT NULL, reason TEXT NOT NULL,
    previous_amount INTEGER NOT NULL CHECK(typeof(previous_amount)='integer' AND previous_amount BETWEEN 0 AND 9000000000000),
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 0 AND 9000000000000 AND amount<>previous_amount),
    PRIMARY KEY(slip_id,slip_revision,allocation_id),
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision)
  )''',
  'CREATE INDEX payroll_allocation_correction_chain ON payroll_allocation_corrections(allocation_id,slip_revision DESC)',
  for (final action in ['UPDATE', 'DELETE'])
    '''CREATE TRIGGER payroll_allocation_corrections_immutable_$action
      BEFORE $action ON payroll_allocation_corrections
      BEGIN SELECT RAISE(ABORT,'payroll history is immutable'); END''',
];

const _immutablePayrollTables = [
  'payroll_rates',
  'payroll_components',
  'payroll_periods',
  'payroll_slips',
  'payroll_advances',
  'payroll_events',
];

/// Payroll uses immutable facts. A newer rate, component or slip adds a
/// revision; payment and reversal events never update the original facts.
final payrollSchema = <String>[
  '''ALTER TABLE store_feature_policy ADD COLUMN payroll_enabled INTEGER
    NOT NULL DEFAULT 0 CHECK(payroll_enabled IN (0,1)
      AND (payroll_enabled=0 OR employee_management_enabled=1))''',
  '''CREATE TABLE payroll_rates(
    employee_id TEXT NOT NULL REFERENCES employees(id), employment_period INTEGER NOT NULL CHECK(employment_period>0),
    effective_day TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0),
    terms TEXT NOT NULL, reason TEXT NOT NULL, recorded_at INTEGER NOT NULL,
    PRIMARY KEY(employee_id,employment_period,revision)
  )''',
  '''CREATE INDEX payroll_rate_effective ON payroll_rates
    (employee_id,employment_period,effective_day DESC,revision DESC)''',
  '''CREATE TABLE payroll_components(
    id TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0),
    terms TEXT NOT NULL, active INTEGER NOT NULL CHECK(active IN (0,1)),
    reason TEXT NOT NULL, recorded_at INTEGER NOT NULL, PRIMARY KEY(id,revision)
  )''',
  '''CREATE TABLE payroll_periods(
    id TEXT NOT NULL PRIMARY KEY, first_day TEXT NOT NULL, last_day TEXT NOT NULL,
    zone TEXT NOT NULL, frequency TEXT NOT NULL, source TEXT NOT NULL,
    paid_leave_days INTEGER NOT NULL CHECK(paid_leave_days IN (0,1)
      AND (paid_leave_days=0 OR source='attendance')),
    recorded_at INTEGER NOT NULL, CHECK(first_day<=last_day)
  )''',
  '''CREATE INDEX payroll_period_page ON payroll_periods(first_day DESC,id DESC)''',
  '''CREATE TABLE payroll_slips(
    id TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0),
    employee_id TEXT NOT NULL REFERENCES employees(id),
    employment_period INTEGER NOT NULL CHECK(employment_period>0),
    period_id TEXT NOT NULL REFERENCES payroll_periods(id),
    state TEXT NOT NULL CHECK(state IN ('draft','finalized','cancelled','reversed','adjusted')),
    input TEXT NOT NULL, snapshot TEXT NOT NULL, reason TEXT NOT NULL,
    gross INTEGER NOT NULL CHECK(typeof(gross)='integer' AND gross BETWEEN 0 AND 9000000000000),
    deductions INTEGER NOT NULL CHECK(typeof(deductions)='integer' AND deductions BETWEEN 0 AND 9000000000000),
    net INTEGER NOT NULL CHECK(typeof(net)='integer' AND net=gross-deductions
      AND (state IN ('draft','cancelled') OR net>=0)),
    recorded_at INTEGER NOT NULL, operation_key TEXT NOT NULL UNIQUE,
    PRIMARY KEY(id,revision)
  )''',
  '''CREATE INDEX payroll_slip_employee ON payroll_slips(employee_id,employment_period,period_id)''',
  '''CREATE INDEX payroll_slip_period ON payroll_slips(period_id,id,revision DESC)''',
  '''CREATE TABLE payroll_advances(
    id TEXT NOT NULL PRIMARY KEY, employee_id TEXT NOT NULL REFERENCES employees(id),
    day TEXT NOT NULL, recorded_at INTEGER NOT NULL, amount INTEGER NOT NULL
      CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9000000000000),
    kind TEXT NOT NULL CHECK(kind IN ('advance','salaryAdvance')), method TEXT NOT NULL,
    reference TEXT NOT NULL, reason TEXT NOT NULL, installment INTEGER NOT NULL
      CHECK(typeof(installment)='integer' AND installment BETWEEN 0 AND amount)
  )''',
  'CREATE INDEX payroll_advance_employee ON payroll_advances(employee_id,id)',
  '''CREATE TABLE payroll_events(
    id TEXT NOT NULL PRIMARY KEY, slip_id TEXT NOT NULL, slip_revision INTEGER NOT NULL,
    sequence INTEGER NOT NULL CHECK(sequence>0),
    advance_id TEXT REFERENCES payroll_advances(id), reverses TEXT UNIQUE REFERENCES payroll_events(id),
    kind TEXT NOT NULL CHECK(kind IN ('payment','paymentReversal','allocation','allocationReversal')),
    amount INTEGER NOT NULL CHECK(typeof(amount)='integer' AND amount BETWEEN 1 AND 9000000000000),
    day TEXT NOT NULL, recorded_at INTEGER NOT NULL, method TEXT NOT NULL,
    reference TEXT NOT NULL, reason TEXT NOT NULL,
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision),
    UNIQUE(slip_id,sequence),
    CHECK((advance_id IS NOT NULL)=(kind IN ('allocation','allocationReversal'))),
    CHECK((reverses IS NOT NULL)=(kind IN ('paymentReversal','allocationReversal')))
  )''',
  'CREATE INDEX payroll_events_slip ON payroll_events(slip_id,recorded_at,id)',
  'CREATE INDEX payroll_events_advance ON payroll_events(advance_id,kind)',
  '''CREATE TRIGGER payroll_currency_guard BEFORE UPDATE OF currency_code,currency_scale ON store_settings
    WHEN (NEW.currency_code<>OLD.currency_code OR NEW.currency_scale<>OLD.currency_scale)
      AND (EXISTS(SELECT 1 FROM payroll_rates) OR EXISTS(SELECT 1 FROM payroll_components)
        OR EXISTS(SELECT 1 FROM payroll_slips) OR EXISTS(SELECT 1 FROM payroll_advances))
    BEGIN SELECT RAISE(ABORT,'currency_requires_conversion'); END''',
  '''CREATE TABLE payroll_overtime_claims(
    approval_id TEXT NOT NULL, approval_revision INTEGER NOT NULL,
    slip_id TEXT NOT NULL, slip_revision INTEGER NOT NULL,
    PRIMARY KEY(approval_id,slip_id,slip_revision),
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision),
    FOREIGN KEY(approval_id,approval_revision) REFERENCES work_overtime_revisions(id,revision)
  )''',
  '''CREATE TABLE payroll_component_claims(
    employee_id TEXT NOT NULL REFERENCES employees(id),
    component_id TEXT NOT NULL, component_revision INTEGER NOT NULL,
    source_reference TEXT NOT NULL, slip_id TEXT NOT NULL, slip_revision INTEGER NOT NULL,
    PRIMARY KEY(employee_id,component_id,source_reference,slip_id,slip_revision),
    FOREIGN KEY(component_id,component_revision) REFERENCES payroll_components(id,revision),
    FOREIGN KEY(slip_id,slip_revision) REFERENCES payroll_slips(id,revision)
  )''',
  for (final table in [
    ..._immutablePayrollTables,
    'payroll_overtime_claims',
    'payroll_component_claims',
  ])
    for (final action in ['UPDATE', 'DELETE'])
      '''CREATE TRIGGER ${table}_immutable_${action.toLowerCase()} BEFORE $action ON $table
        BEGIN SELECT RAISE(ABORT,'payroll history is immutable'); END''',
];
