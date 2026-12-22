import 'package:sqflite/sqflite.dart';

import 'finance_settlement_schema.dart';

const manualFinanceRecoveryVersion = 76;
const manualFinanceMetadataAudit = 'finance_manual_metadata_corrected';

const manualFinanceRecoverySchema = [
  '''CREATE TABLE finance_manual_metadata(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    transaction_id TEXT NOT NULL REFERENCES finance_manual_transactions(id),
    revision INTEGER NOT NULL CHECK(typeof(revision)='integer' AND revision>0),
    category_id TEXT REFERENCES finance_manual_categories(id),
    category_name TEXT,
    category_seed TEXT,
    note TEXT NOT NULL CHECK(length(note)<=1000),
    reason TEXT NOT NULL CHECK(length(trim(reason)) BETWEEN 1 AND 1000),
    recorded_at INTEGER NOT NULL CHECK(typeof(recorded_at)='integer' AND recorded_at>=0),
    UNIQUE(transaction_id,revision),
    CHECK((category_id IS NULL)=(category_name IS NULL)),
    CHECK(category_id IS NOT NULL OR category_seed IS NULL)) WITHOUT ROWID''',
  '''CREATE VIEW finance_manual_effective AS
    SELECT t.*,m.id AS metadata_id,COALESCE(m.revision,0) AS metadata_revision,
      CASE WHEN m.id IS NULL THEN t.category_id ELSE m.category_id END AS effective_category_id,
      CASE WHEN m.id IS NULL THEN t.category_name ELSE m.category_name END AS effective_category_name,
      CASE WHEN m.id IS NULL THEN t.category_seed ELSE m.category_seed END AS effective_category_seed,
      COALESCE(m.note,t.note) AS effective_note
    FROM finance_manual_transactions t LEFT JOIN finance_manual_metadata m
      ON m.transaction_id=t.id AND m.revision=(SELECT MAX(revision)
        FROM finance_manual_metadata WHERE transaction_id=t.id)''',
  '''CREATE VIEW finance_manual_invalid_metadata AS
    SELECT m.id FROM finance_manual_metadata m
    JOIN finance_manual_transactions t ON t.id=m.transaction_id
    LEFT JOIN finance_manual_postings p ON p.id=t.id
    LEFT JOIN finance_manual_categories c ON c.id=m.category_id
    LEFT JOIN finance_manual_metadata previous ON previous.transaction_id=t.id
      AND previous.revision=m.revision-1
    WHERE t.reverses IS NOT NULL OR p.drawer_event IS NULL
      OR m.recorded_at<COALESCE(previous.recorded_at,t.posted_at)
      OR m.revision>1 AND previous.id IS NULL
      OR (m.category_id IS NOT NULL)<>(t.kind IN('income','expense'))
      OR m.category_id IS NOT NULL AND (c.kind IS NOT t.kind
        OR m.category_seed IS NOT NULL AND (m.category_seed IS NOT c.seed OR m.category_name IS NOT c.seed))''',
  '''CREATE TRIGGER finance_manual_metadata_guard AFTER INSERT ON finance_manual_metadata
    WHEN EXISTS(SELECT 1 FROM finance_manual_invalid_metadata WHERE id=NEW.id)
      OR NEW.revision<>(SELECT MAX(revision) FROM finance_manual_metadata WHERE transaction_id=NEW.transaction_id)
      OR NEW.category_id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM finance_manual_categories c
        WHERE c.id=NEW.category_id AND c.archived=0 AND NEW.category_name=c.name
          AND NEW.category_seed IS CASE WHEN c.name=c.seed THEN c.seed END)
        AND NOT EXISTS(SELECT 1 FROM finance_manual_transactions t
          LEFT JOIN finance_manual_metadata p ON p.transaction_id=t.id AND p.revision=NEW.revision-1
          WHERE t.id=NEW.transaction_id
            AND NEW.category_id IS CASE WHEN p.id IS NULL THEN t.category_id ELSE p.category_id END
            AND NEW.category_name IS CASE WHEN p.id IS NULL THEN t.category_name ELSE p.category_name END
            AND NEW.category_seed IS CASE WHEN p.id IS NULL THEN t.category_seed ELSE p.category_seed END)
    BEGIN SELECT RAISE(ABORT,'finance_manual_metadata_invalid'); END''',
  '''CREATE TRIGGER finance_manual_metadata_no_update BEFORE UPDATE ON finance_manual_metadata
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_manual_metadata_no_delete BEFORE DELETE ON finance_manual_metadata
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TABLE finance_manual_attempts(
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    actor TEXT NOT NULL CHECK(actor IN('owner','cashier')),
    action TEXT NOT NULL CHECK(action IN('post','reverse','metadata')),
    payload TEXT NOT NULL CHECK(length(payload)<=32768 AND json_valid(payload)),
    state TEXT NOT NULL CHECK(state IN('pending','failed','committed')),
    acknowledged INTEGER NOT NULL DEFAULT 0 CHECK(acknowledged IN(0,1)),
    CHECK(actor='owner' OR action='post'),
    CHECK(acknowledged=0 OR state='committed')) WITHOUT ROWID''',
  'CREATE UNIQUE INDEX finance_manual_attempt_one ON finance_manual_attempts(actor) WHERE acknowledged=0',
  '''CREATE TRIGGER finance_manual_attempt_guard BEFORE UPDATE ON finance_manual_attempts
    WHEN NEW.id<>OLD.id OR NEW.actor<>OLD.actor OR NEW.action<>OLD.action OR NEW.payload<>OLD.payload
      OR OLD.acknowledged>NEW.acknowledged OR OLD.state='committed' AND NEW.state<>'committed'
    BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
  '''CREATE TRIGGER finance_manual_attempt_no_delete BEFORE DELETE ON finance_manual_attempts
    WHEN OLD.state='committed' BEGIN SELECT RAISE(ABORT,'immutable_fact'); END''',
];

/// A restored workspace retains completed identities for audit. An operation
/// that failed or was never submitted needs explicit entry in the new workspace.
Future<void> retireRestoredFinanceAttempts(
  DatabaseExecutor db,
  int version,
) async {
  if (version < manualFinanceRecoveryVersion) return;
  await db.delete('finance_manual_attempts', where: "state<>'committed'");
  await db.update('finance_manual_attempts', {
    'acknowledged': 1,
  }, where: 'acknowledged=0');
  if (version >= financeSettlementVersion) {
    await db.delete(
      'finance_settlement_attempts',
      where: "state IN('pending','failed')",
    );
    await db.update('finance_settlement_attempts', {
      'acknowledged': 1,
    }, where: 'acknowledged=0');
  }
}
