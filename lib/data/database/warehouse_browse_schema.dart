// A receipt's supplier is a transaction fact, not the master relationship.
// Legacy products deliberately keep NULL rather than inferring a supplier.
const warehouseBrowseSchema = [
  'ALTER TABLE products ADD COLUMN master_supplier_id TEXT REFERENCES suppliers(id) ON DELETE RESTRICT',
  'CREATE INDEX products_warehouse_created ON products(is_deleted,created_at DESC,id COLLATE BINARY DESC)',
  'CREATE INDEX products_warehouse_supplier ON products(master_supplier_id,is_deleted,created_at DESC,id COLLATE BINARY DESC)',
  'CREATE INDEX products_warehouse_shelf ON products(shelf_id,is_deleted,created_at DESC,id COLLATE BINARY DESC)',
  'CREATE INDEX products_warehouse_category ON products(category_id,is_deleted,created_at DESC,id COLLATE BINARY DESC)',
];

// Keep the original unit CHECK and all populated columns unchanged. The
// mutually exclusive addition works for products and immutable sale facts.
final warehouseOnsSchema = [
  for (final suffix in ['', '_snapshot'])
    '''ALTER TABLE ${suffix.isEmpty ? 'products' : 'sale_transaction_items'}
      ADD COLUMN size_ons_milli$suffix INTEGER CHECK(
        size_ons_milli$suffix IS NULL OR
        (typeof(size_ons_milli$suffix)='integer' AND
         size_ons_milli$suffix BETWEEN 1 AND 999999999999 AND
         size_milli$suffix IS NULL AND size_unit$suffix IS NULL))''',
];
