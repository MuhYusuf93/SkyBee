// Scoped to the current installation. Restored rows remain historical and
// cannot authenticate or answer retries for the restored host generation.
const lanWarehouseSchema = [
  """CREATE TABLE lan_warehouse_devices(
      authority TEXT PRIMARY KEY REFERENCES installation_metadata(id),
      device_id TEXT NOT NULL,
      token_hash TEXT NOT NULL,
      access_epoch TEXT NOT NULL)""",
  """CREATE TABLE lan_receipt_operations(
      authority TEXT NOT NULL REFERENCES installation_metadata(id),
      device_id TEXT NOT NULL,
      id TEXT NOT NULL CHECK(length(id)=36),
      request_hash TEXT NOT NULL CHECK(length(request_hash)=64),
      receipt_id TEXT REFERENCES stock_receipts(id),
      rejection TEXT,
      CHECK(receipt_id IS NULL OR rejection IS NULL),
      PRIMARY KEY(authority,device_id,id)) WITHOUT ROWID""",
  'CREATE INDEX lan_operation_id ON lan_receipt_operations(id)',
  'CREATE INDEX lan_operation_receipt ON lan_receipt_operations(receipt_id)',
];
