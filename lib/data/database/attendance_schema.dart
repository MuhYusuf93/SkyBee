const attendanceVersion = 86;
const attendanceHistoryVersion = 87;
const attendanceSwapVersion = 88;

/// Earlier swaps retain their assignment revisions and audit. No requester
/// can be reconstructed from those records, so only new swaps get provenance.
const attendanceSwapSchema = [
  '''CREATE TABLE work_shift_swaps(
    id TEXT PRIMARY KEY NOT NULL REFERENCES audit_log(id),
    work_day TEXT NOT NULL,
    request_source TEXT NOT NULL CHECK(request_source IN ('owner','employee','unknown')),
    requester_id TEXT, requester_revision INTEGER,
    first_source_id TEXT NOT NULL, first_source_revision INTEGER NOT NULL,
    second_source_id TEXT NOT NULL, second_source_revision INTEGER NOT NULL,
    first_override_id TEXT NOT NULL UNIQUE, second_override_id TEXT NOT NULL UNIQUE,
    override_revision INTEGER NOT NULL DEFAULT 1 CHECK(override_revision=1),
    CHECK((request_source='employee' AND requester_id IS NOT NULL AND requester_revision IS NOT NULL)
      OR (request_source<>'employee' AND requester_id IS NULL AND requester_revision IS NULL)),
    CHECK(first_source_id<>second_source_id AND first_override_id<>second_override_id),
    FOREIGN KEY(requester_id,requester_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(first_source_id,first_source_revision) REFERENCES work_assignment_revisions(id,revision),
    FOREIGN KEY(second_source_id,second_source_revision) REFERENCES work_assignment_revisions(id,revision),
    FOREIGN KEY(first_override_id,override_revision) REFERENCES work_assignment_revisions(id,revision),
    FOREIGN KEY(second_override_id,override_revision) REFERENCES work_assignment_revisions(id,revision))''',
  '''CREATE TRIGGER work_shift_swaps_no_update BEFORE UPDATE ON work_shift_swaps
    BEGIN SELECT RAISE(ABORT,'immutable_attendance_history'); END''',
  '''CREATE TRIGGER work_shift_swaps_no_delete BEFORE DELETE ON work_shift_swaps
    BEGIN SELECT RAISE(ABORT,'immutable_attendance_history'); END''',
];

/// V86 records only today's policy. Migration deliberately leaves past policy
/// unset. Legacy assignments are anchored only when their immutable sessions
/// agree on the employment period that used them.
final attendanceHistorySchema = [
  'ALTER TABLE attendance_credentials ADD COLUMN revision INTEGER NOT NULL DEFAULT 1 CHECK(revision>0)',
  '''CREATE TABLE attendance_day_policies(
    id INTEGER PRIMARY KEY, effective_day TEXT NOT NULL, recorded_at INTEGER NOT NULL,
    zone TEXT NOT NULL, flags INTEGER NOT NULL CHECK(flags BETWEEN 0 AND 63),
    mode TEXT NOT NULL CHECK(mode IN ('free','fixed','shift')))''',
  'CREATE INDEX attendance_day_policy_lookup ON attendance_day_policies(effective_day,id)',
  '''CREATE TABLE work_assignment_periods(
    assignment_id TEXT PRIMARY KEY, assignment_revision INTEGER NOT NULL DEFAULT 1 CHECK(assignment_revision=1),
    employee_id TEXT NOT NULL, period INTEGER NOT NULL CHECK(period>0),
    recorded_revision INTEGER NOT NULL, period_revision INTEGER NOT NULL,
    source TEXT NOT NULL CHECK(source IN ('assignment','session')),
    FOREIGN KEY(assignment_id,assignment_revision) REFERENCES work_assignment_revisions(id,revision),
    FOREIGN KEY(employee_id,recorded_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(employee_id,period_revision) REFERENCES employee_revisions(employee_id,revision))''',
  '''INSERT INTO work_assignment_periods(assignment_id,employee_id,period,recorded_revision,period_revision,source)
    WITH evidence AS (
      SELECT assignment_id,MIN(period) AS period,MIN(id) AS session_id FROM attendance_sessions
      WHERE assignment_id IS NOT NULL GROUP BY assignment_id HAVING MIN(period)=MAX(period)
    ) SELECT e.assignment_id,s.employee_id,e.period,s.recorded_revision,s.period_revision,'session'
      FROM evidence e JOIN attendance_sessions s ON s.id=e.session_id''',
  '''CREATE TABLE work_leave_schedule_basis(
    id TEXT PRIMARY KEY, approved_revision INTEGER NOT NULL, zone TEXT NOT NULL,
    FOREIGN KEY(id,approved_revision) REFERENCES work_leave_revisions(id,revision))''',
  '''CREATE TABLE work_week_cleared_days(
    assignment_id TEXT PRIMARY KEY REFERENCES work_assignment_periods(assignment_id))''',
  '''CREATE TABLE work_leave_schedule_intervals(
    id TEXT NOT NULL REFERENCES work_leave_schedule_basis(id), start_at INTEGER NOT NULL,
    end_at INTEGER NOT NULL CHECK(end_at>start_at), PRIMARY KEY(id,start_at))''',
  '''CREATE TABLE work_overtime_intervals(
    id TEXT PRIMARY KEY, request_revision INTEGER NOT NULL DEFAULT 1 CHECK(request_revision=1),
    start_at INTEGER NOT NULL, end_at INTEGER NOT NULL CHECK(end_at>start_at),
    FOREIGN KEY(id,request_revision) REFERENCES work_overtime_revisions(id,revision))''',
  '''CREATE INDEX work_overtime_by_session ON work_overtime_revisions(session_id,session_revision,id,revision)
    WHERE session_id IS NOT NULL''',
  for (final table in [
    'attendance_day_policies',
    'work_assignment_periods',
    'work_leave_schedule_basis',
    'work_leave_schedule_intervals',
    'work_overtime_intervals',
    'work_week_cleared_days',
  ]) ...[
    '''CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table
      BEGIN SELECT RAISE(ABORT,'immutable_attendance_history'); END''',
    '''CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table
      BEGIN SELECT RAISE(ABORT,'immutable_attendance_history'); END''',
  ],
];

final attendanceSchema = [
  '''ALTER TABLE store_feature_policy ADD COLUMN attendance_flags INTEGER NOT NULL
    DEFAULT 0 CHECK(attendance_flags BETWEEN 0 AND 63 AND
      (attendance_flags & 4=0 OR attendance_flags & 2<>0))''',
  '''CREATE TABLE attendance_policy(
    id INTEGER PRIMARY KEY CHECK(id=1),
    mode TEXT NOT NULL CHECK(mode IN ('free','fixed','shift')),
    card_pin INTEGER NOT NULL CHECK(card_pin IN (0,1)),
    cashier_flags INTEGER NOT NULL CHECK(cashier_flags BETWEEN 0 AND 7),
    revision INTEGER NOT NULL CHECK(revision>0))''',
  "INSERT INTO attendance_policy VALUES(1,'free',1,0,1)",
  '''CREATE TABLE attendance_credentials(
    employee_id TEXT PRIMARY KEY REFERENCES employees(id),
    verifier BLOB CHECK(verifier IS NULL OR length(verifier)=32),
    salt BLOB CHECK(salt IS NULL OR length(salt)=24),
    card TEXT UNIQUE CHECK(card IS NULL OR length(card)=44),
    failures INTEGER NOT NULL DEFAULT 0 CHECK(failures BETWEEN 0 AND 12),
    retry_at INTEGER NOT NULL DEFAULT 0 CHECK(retry_at>=0),
    CHECK((verifier IS NULL)=(salt IS NULL)))''',
  '''CREATE TABLE work_shift_revisions(
    id TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0),
    label TEXT NOT NULL CHECK(length(label) BETWEEN 1 AND 80),
    color INTEGER NOT NULL CHECK(color BETWEEN 0 AND 4294967295),
    start_minute INTEGER NOT NULL CHECK(start_minute BETWEEN 0 AND 1439),
    end_minute INTEGER NOT NULL CHECK(end_minute BETWEEN 0 AND 1439
      AND start_minute<>end_minute),
    break_mode TEXT NOT NULL CHECK(break_mode IN ('none','fixed','actual')),
    break_minutes INTEGER NOT NULL CHECK(break_minutes BETWEEN 0 AND 1439),
    late_grace INTEGER NOT NULL CHECK(late_grace BETWEEN 0 AND 720),
    early_grace INTEGER NOT NULL CHECK(early_grace BETWEEN 0 AND 720),
    overtime INTEGER NOT NULL CHECK(overtime IN (0,1)),
    archived INTEGER NOT NULL CHECK(archived IN (0,1)),
    recorded_at INTEGER NOT NULL, reason TEXT,
    PRIMARY KEY(id,revision))''',
  '''CREATE TABLE work_assignment_revisions(
    id TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0),
    employee_id TEXT NOT NULL REFERENCES employees(id),
    shift_id TEXT, shift_revision INTEGER,
    start_day TEXT NOT NULL, end_day TEXT,
    weekdays INTEGER NOT NULL CHECK(weekdays BETWEEN 1 AND 127),
    kind TEXT NOT NULL CHECK(kind IN ('pattern','extra','override','holiday')),
    active INTEGER NOT NULL CHECK(active IN (0,1)),
    recorded_at INTEGER NOT NULL, reason TEXT NOT NULL,
    CHECK(end_day IS NULL OR end_day>=start_day),
    CHECK((shift_id IS NULL)=(shift_revision IS NULL)),
    CHECK((kind='holiday')=(shift_id IS NULL)),
    CHECK(kind='pattern' OR (end_day IS NOT NULL AND start_day=end_day)),
    PRIMARY KEY(id,revision),
    FOREIGN KEY(shift_id,shift_revision) REFERENCES work_shift_revisions(id,revision))''',
  'CREATE INDEX work_assignment_employee ON work_assignment_revisions(employee_id,start_day,end_day,id,revision)',
  '''CREATE TABLE attendance_sessions(
    id TEXT PRIMARY KEY, employee_id TEXT NOT NULL REFERENCES employees(id),
    work_day TEXT NOT NULL, zone TEXT NOT NULL, period INTEGER NOT NULL CHECK(period>0),
    recorded_revision INTEGER NOT NULL, period_revision INTEGER NOT NULL, status_revision INTEGER,
    recorded_status TEXT NOT NULL CHECK(recorded_status='active'),
    mode TEXT NOT NULL CHECK(mode IN ('free','fixed','shift')),
    assignment_id TEXT, assignment_revision INTEGER,
    scheduled_start INTEGER, scheduled_end INTEGER,
    break_mode TEXT NOT NULL CHECK(break_mode IN ('none','fixed','actual')),
    break_minutes INTEGER NOT NULL CHECK(break_minutes BETWEEN 0 AND 1439),
    late_grace INTEGER NOT NULL CHECK(late_grace BETWEEN 0 AND 720),
    early_grace INTEGER NOT NULL CHECK(early_grace BETWEEN 0 AND 720),
    overtime INTEGER NOT NULL CHECK(overtime IN (0,1)),
    first_at INTEGER NOT NULL, last_at INTEGER NOT NULL,
    state TEXT NOT NULL CHECK(state IN ('working','resting','closed','reversed')),
    revision INTEGER NOT NULL CHECK(revision>0),
    CHECK(last_at>=first_at),
    CHECK((assignment_id IS NULL)=(assignment_revision IS NULL)),
    CHECK((assignment_id IS NULL)=(scheduled_start IS NULL)),
    CHECK((scheduled_start IS NULL)=(scheduled_end IS NULL)),
    CHECK(scheduled_end IS NULL OR scheduled_end>scheduled_start),
    FOREIGN KEY(employee_id,recorded_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(employee_id,period_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(employee_id,status_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(assignment_id,assignment_revision) REFERENCES work_assignment_revisions(id,revision))''',
  "CREATE UNIQUE INDEX attendance_active_employee ON attendance_sessions(employee_id) WHERE state IN ('working','resting')",
  'CREATE INDEX attendance_report_period ON attendance_sessions(work_day,employee_id,id)',
  'CREATE INDEX attendance_actual_employee ON attendance_sessions(employee_id,first_at,last_at)',
  '''CREATE TABLE attendance_event_revisions(
    session_id TEXT NOT NULL REFERENCES attendance_sessions(id),
    event_no INTEGER NOT NULL CHECK(event_no>0),
    version INTEGER NOT NULL CHECK(version>0),
    session_revision INTEGER NOT NULL CHECK(session_revision>0),
    operation_key TEXT NOT NULL UNIQUE,
    action TEXT NOT NULL CHECK(action IN ('arrive','breakStart','breakEnd','leave')),
    actual_at INTEGER NOT NULL, recorded_at INTEGER NOT NULL,
    offset_minutes INTEGER NOT NULL CHECK(offset_minutes BETWEEN -840 AND 840),
    method TEXT NOT NULL CHECK(method IN ('pin','card','ownerAccount','manual')),
    actor TEXT NOT NULL CHECK(actor IN ('employee','owner')),
    reason TEXT, clock_alert INTEGER NOT NULL CHECK(clock_alert IN (0,1)),
    CHECK((method IN ('ownerAccount','manual'))=(actor='owner')),
    CHECK(method<>'manual' OR (reason IS NOT NULL AND length(trim(reason))>0)),
    CHECK(version=1 OR method='manual'),
    PRIMARY KEY(session_id,event_no,version), UNIQUE(session_id,session_revision))''',
  '''CREATE TABLE attendance_reversals(
    session_id TEXT PRIMARY KEY REFERENCES attendance_sessions(id),
    operation_key TEXT NOT NULL UNIQUE, recorded_at INTEGER NOT NULL,
    reason TEXT NOT NULL CHECK(length(trim(reason))>0))''',
  '''CREATE TABLE attendance_cashier_overrides(
    operation_key TEXT PRIMARY KEY REFERENCES cash_drawer_sessions(operation_key)
      DEFERRABLE INITIALLY DEFERRED,
    recorded_at INTEGER NOT NULL, reason TEXT NOT NULL CHECK(length(trim(reason))>0))''',
  '''CREATE TABLE work_leave_types(
    id TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0),
    label TEXT NOT NULL CHECK(length(trim(label)) BETWEEN 1 AND 80),
    category TEXT NOT NULL CHECK(category IN ('permission','sick','leave','fieldWork','holiday')),
    paid INTEGER NOT NULL CHECK(paid IN (0,1)),
    limited INTEGER NOT NULL CHECK(limited IN (0,1)),
    active INTEGER NOT NULL CHECK(active IN (0,1)),
    recorded_at INTEGER NOT NULL,
    PRIMARY KEY(id,revision))''',
  '''CREATE TABLE work_leave_quota_revisions(
    employee_id TEXT NOT NULL REFERENCES employees(id), type_id TEXT NOT NULL,
    type_revision INTEGER NOT NULL, year INTEGER NOT NULL CHECK(year BETWEEN 1900 AND 9999),
    revision INTEGER NOT NULL CHECK(revision>0), half_days INTEGER NOT NULL CHECK(half_days>=0),
    recorded_at INTEGER NOT NULL, reason TEXT NOT NULL CHECK(length(trim(reason))>0),
    PRIMARY KEY(employee_id,type_id,year,revision),
    FOREIGN KEY(type_id,type_revision) REFERENCES work_leave_types(id,revision))''',
  '''CREATE TABLE work_leave_revisions(
    id TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0), operation_key TEXT NOT NULL UNIQUE,
    employee_id TEXT NOT NULL REFERENCES employees(id), type_id TEXT NOT NULL, type_revision INTEGER NOT NULL,
    period INTEGER NOT NULL CHECK(period>0), recorded_revision INTEGER NOT NULL, period_revision INTEGER NOT NULL, status_revision INTEGER,
    start_day TEXT NOT NULL, end_day TEXT NOT NULL CHECK(end_day>=start_day), zone TEXT NOT NULL,
    portion TEXT NOT NULL CHECK(portion IN ('full','morning','afternoon')),
    half_days INTEGER NOT NULL CHECK(half_days>0),
    state TEXT NOT NULL CHECK(state IN ('draft','pending','approved','rejected','cancelled')),
    recorded_at INTEGER NOT NULL, reason TEXT NOT NULL CHECK(length(trim(reason))>0),
    CHECK(portion='full' OR start_day=end_day),
    PRIMARY KEY(id,revision),
    FOREIGN KEY(type_id,type_revision) REFERENCES work_leave_types(id,revision),
    FOREIGN KEY(employee_id,recorded_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(employee_id,period_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(employee_id,status_revision) REFERENCES employee_revisions(employee_id,revision))''',
  'CREATE INDEX work_leave_employee_days ON work_leave_revisions(employee_id,start_day,end_day,id,revision)',
  '''CREATE TABLE work_overtime_revisions(
    id TEXT NOT NULL, revision INTEGER NOT NULL CHECK(revision>0), operation_key TEXT NOT NULL UNIQUE,
    employee_id TEXT NOT NULL REFERENCES employees(id), session_id TEXT REFERENCES attendance_sessions(id),
    session_revision INTEGER CHECK(session_revision>0),
    period INTEGER NOT NULL CHECK(period>0), recorded_revision INTEGER NOT NULL, period_revision INTEGER NOT NULL, status_revision INTEGER,
    work_day TEXT NOT NULL, zone TEXT NOT NULL, candidate_ms INTEGER NOT NULL CHECK(candidate_ms>=0),
    approved_minutes INTEGER CHECK(approved_minutes>=0),
    state TEXT NOT NULL CHECK(state IN ('pending','approved','rejected','cancelled')),
    recorded_at INTEGER NOT NULL, reason TEXT NOT NULL CHECK(length(trim(reason))>0),
    CHECK((session_id IS NULL)=(session_revision IS NULL)),
    CHECK((state='approved')=(approved_minutes IS NOT NULL)),
    PRIMARY KEY(id,revision),
    FOREIGN KEY(employee_id,recorded_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(employee_id,period_revision) REFERENCES employee_revisions(employee_id,revision),
    FOREIGN KEY(employee_id,status_revision) REFERENCES employee_revisions(employee_id,revision))''',
  'CREATE INDEX work_overtime_days ON work_overtime_revisions(work_day,employee_id,id,revision)',
  for (final table in _immutableAttendanceTables) ...[
    '''CREATE TRIGGER ${table}_no_update BEFORE UPDATE ON $table
      BEGIN SELECT RAISE(ABORT,'immutable_attendance_history'); END''',
    '''CREATE TRIGGER ${table}_no_delete BEFORE DELETE ON $table
      BEGIN SELECT RAISE(ABORT,'immutable_attendance_history'); END''',
  ],
  '''CREATE TRIGGER attendance_sessions_immutable BEFORE UPDATE ON attendance_sessions
    WHEN NEW.employee_id<>OLD.employee_id OR NEW.work_day<>OLD.work_day
      OR NEW.zone<>OLD.zone OR NEW.period<>OLD.period OR NEW.recorded_revision<>OLD.recorded_revision
      OR NEW.period_revision<>OLD.period_revision OR NEW.status_revision IS NOT OLD.status_revision OR NEW.recorded_status<>OLD.recorded_status
      OR NEW.mode<>OLD.mode OR NEW.assignment_id IS NOT OLD.assignment_id
      OR NEW.assignment_revision IS NOT OLD.assignment_revision
      OR NEW.scheduled_start IS NOT OLD.scheduled_start OR NEW.scheduled_end IS NOT OLD.scheduled_end
      OR NEW.break_mode<>OLD.break_mode OR NEW.break_minutes<>OLD.break_minutes
      OR NEW.late_grace<>OLD.late_grace OR NEW.early_grace<>OLD.early_grace
      OR NEW.overtime<>OLD.overtime OR NEW.revision<>OLD.revision+1
    BEGIN SELECT RAISE(ABORT,'immutable_attendance_source'); END''',
];

const _immutableAttendanceTables = [
  'work_shift_revisions',
  'work_assignment_revisions',
  'attendance_event_revisions',
  'attendance_reversals',
  'attendance_cashier_overrides',
  'work_leave_types',
  'work_leave_quota_revisions',
  'work_leave_revisions',
  'work_overtime_revisions',
];
