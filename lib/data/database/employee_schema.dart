const employeeManagementVersion = 85;

const _profileColumns = '''
  code TEXT NOT NULL COLLATE NOCASE CHECK(length(code) BETWEEN 1 AND 32 AND code NOT GLOB '*[^A-Z0-9_-]*'),
  name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 120),
  name_key TEXT NOT NULL CHECK(length(name_key) BETWEEN 1 AND 240),
  phone TEXT CHECK(phone IS NULL OR length(phone) BETWEEN 1 AND 40),
  job TEXT CHECK(job IS NULL OR length(trim(job)) BETWEEN 1 AND 80),
  work_type TEXT CHECK(work_type IN ('permanent','contract','daily','partTime')),
  notes TEXT CHECK(notes IS NULL OR length(notes) BETWEEN 1 AND 1000),
  status TEXT NOT NULL CHECK(status IN ('active','inactive','ended')),
  archived INTEGER NOT NULL CHECK(archived IN (0,1) AND (archived=0 OR status<>'active')),
  starts_on TEXT NOT NULL CHECK(length(starts_on)=10),
  ends_on TEXT CHECK(ends_on IS NULL OR (length(ends_on)=10 AND ends_on>=starts_on)),
  account TEXT CHECK(account IS NULL OR (account='owner' AND status='active' AND archived=0)),
  revision INTEGER NOT NULL CHECK(typeof(revision)='integer' AND revision>=1),
  effective_on TEXT NOT NULL CHECK(length(effective_on)=10),
  CHECK((status='ended')=(ends_on IS NOT NULL))''';

/// The projection serves lists, while immutable snapshots preserve the exact
/// facts a later workflow can cite. Period identifiers survive date corrections.
const employeeSchema = [
  'ALTER TABLE store_feature_policy ADD COLUMN employee_management_enabled INTEGER NOT NULL DEFAULT 0 CHECK(employee_management_enabled IN(0,1))',
  '''CREATE TABLE employees(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    period INTEGER NOT NULL CHECK(typeof(period)='integer' AND period>=1),
    $_profileColumns)''',
  'CREATE UNIQUE INDEX employee_current_account ON employees(account) WHERE account IS NOT NULL',
  'CREATE INDEX employee_name_page ON employees(name_key,id)',
  'CREATE INDEX employee_status_page ON employees(archived,status,name_key,id)',
  '''CREATE TABLE employee_codes(
    code TEXT PRIMARY KEY NOT NULL COLLATE NOCASE CHECK(length(code) BETWEEN 1 AND 32 AND code NOT GLOB '*[^A-Z0-9_-]*'),
    employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE RESTRICT)''',
  '''CREATE TABLE employee_revisions(
    employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE RESTRICT,
    period INTEGER NOT NULL CHECK(typeof(period)='integer' AND period>=1),
    action TEXT NOT NULL CHECK(action IN('created','edited','status','archive','rehire','link','unlink')),
    actor_installation_id TEXT NOT NULL REFERENCES installation_metadata(id) ON DELETE RESTRICT,
    actor_role TEXT NOT NULL CHECK(actor_role='owner'),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=0),
    reason TEXT CHECK(length(trim(reason)) BETWEEN 1 AND 500),
    $_profileColumns,
    CHECK(action IN('created','edited') OR reason IS NOT NULL),
    PRIMARY KEY(employee_id,revision))''',
  'CREATE INDEX employee_effective_history ON employee_revisions(employee_id,effective_on DESC,revision DESC)',
  'CREATE INDEX employee_period_history ON employee_revisions(employee_id,period,revision DESC)',
  '''CREATE TRIGGER employee_no_delete BEFORE DELETE ON employees
    BEGIN SELECT RAISE(ABORT,'employee_no_delete'); END''',
  '''CREATE TRIGGER employee_revision_no_update BEFORE UPDATE ON employee_revisions
    BEGIN SELECT RAISE(ABORT,'employee_revision_immutable'); END''',
  '''CREATE TRIGGER employee_revision_no_delete BEFORE DELETE ON employee_revisions
    BEGIN SELECT RAISE(ABORT,'employee_revision_immutable'); END''',
];
