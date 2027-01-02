/// Keep each inventory operation and stock history row as the posting source.
/// The header only correlates the batch postings made by one confirmation.
const expiryHandlingMigration = [
  '''ALTER TABLE m5_store ADD COLUMN expiry_reminders_enabled INTEGER NOT NULL
    DEFAULT 1 CHECK(expiry_reminders_enabled IN (0,1))''',
  '''CREATE TABLE expiry_removals (
    id TEXT PRIMARY KEY NOT NULL CHECK(length(id)=36),
    operation_key TEXT NOT NULL UNIQUE CHECK(length(trim(operation_key))>0),
    payload_hash TEXT NOT NULL,
    actor TEXT NOT NULL CHECK(actor IN ('owner','warehouse')),
    created_at INTEGER NOT NULL CHECK(created_at>=0))''',
  '''ALTER TABLE inventory_operations ADD COLUMN expiry_removal_id TEXT
    REFERENCES expiry_removals(id) ON DELETE RESTRICT''',
  '''CREATE INDEX expiry_removals_list ON expiry_removals(created_at DESC,id DESC)''',
  '''CREATE INDEX inventory_operations_expiry_removal
    ON inventory_operations(expiry_removal_id) WHERE expiry_removal_id IS NOT NULL''',
  '''CREATE INDEX stock_batches_expiry_worklist ON stock_batches(expiry_date,id)
    WHERE expiry_date IS NOT NULL AND remaining_quantity>0''',
  '''CREATE INDEX products_reference_expiry_worklist ON products(reference_expiry_date,id)
    WHERE reference_expiry_date IS NOT NULL AND is_deleted=0 AND stock_tracking_enabled=0''',
  '''CREATE INDEX stock_history_expiry_removal ON stock_history(created_at DESC,id DESC)
    WHERE kind='waste' AND stock_batch_id IS NOT NULL''',
  '''CREATE TRIGGER expiry_removals_no_update BEFORE UPDATE ON expiry_removals
    BEGIN SELECT RAISE(ABORT,'immutable_expiry_removal'); END''',
  '''CREATE TRIGGER expiry_removals_no_delete BEFORE DELETE ON expiry_removals
    BEGIN SELECT RAISE(ABORT,'immutable_expiry_removal'); END''',
];
