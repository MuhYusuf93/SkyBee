/// V71 keeps the original payment and outgoing instrument independent. An
/// explicit null snapshot represents an unspecified external instrument.
final refundInstrumentSchema = [
  """CREATE TABLE refund_instruments (
    refund_id TEXT PRIMARY KEY NOT NULL REFERENCES sale_return_refunds(id),
    method_id TEXT REFERENCES payment_methods(id),
    method_kind TEXT,
    method_name TEXT,
    method_revision INTEGER CHECK(method_revision IS NULL OR typeof(method_revision)='integer' AND method_revision>=0),
    historical INTEGER NOT NULL CHECK(historical IN (0,1)),
    CHECK((method_id IS NULL AND method_kind IS NULL AND method_name IS NULL AND method_revision IS NULL AND historical=0)
      OR (method_id IS NOT NULL AND method_kind IS NOT NULL AND method_name IS NOT NULL
        AND length(method_name) BETWEEN 1 AND 64 AND (method_revision IS NOT NULL OR historical=1)))
  )""",
  """CREATE TABLE refund_fee_observations (
    refund_id TEXT NOT NULL REFERENCES sale_return_refunds(id),
    revision INTEGER NOT NULL CHECK(typeof(revision)='integer' AND revision>0),
    amount_minor INTEGER CHECK(amount_minor IS NULL OR
      typeof(amount_minor)='integer' AND amount_minor BETWEEN 0 AND 9000000000000),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 500),
    audit_id TEXT NOT NULL UNIQUE REFERENCES audit_log(id),
    operation_key TEXT NOT NULL UNIQUE CHECK(length(operation_key) BETWEEN 1 AND 200),
    PRIMARY KEY(refund_id,revision)
  )""",
  for (final table in ['refund_instruments', 'refund_fee_observations'])
    for (final action in ['update', 'delete'])
      "CREATE TRIGGER ${table}_no_$action BEFORE ${action.toUpperCase()} ON $table BEGIN SELECT RAISE(ABORT,'immutable_fact'); END",
];
