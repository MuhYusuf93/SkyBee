import 'package:sqflite/sqflite.dart';
import '../../core/domain/product_label_code.dart';
import '../../core/domain/sale_receipt_code.dart';
import 'keyset_queries.dart';
import '../../core/security/recovery_mnemonic.dart';
import '../../core/domain/app_error.dart';

/// One exact lookup for HID, camera and typed codes. UNION deduplicates a
/// product matching its own SKU/barcode, but a collision with another product
/// remains ambiguous. Internal identities also consider archived targets so an
/// old label cannot silently resolve to another product's coincident code.
abstract final class ProductCodeResolver {
  static SqlQuery query(
    String input, {
    bool includeArchived = true,
    bool includeUnits = false,
  }) {
    final code = input.trim();
    if (RecoveryMnemonic.isRecoveryQr(code)) {
      throw const AppError('m54RecoveryOnly');
    }
    if (SaleReceiptCode.isSaleQr(code)) {
      throw const AppError('m54SaleReceiptOnly');
    }
    final id = ProductLabelCode.productId(code);
    final filter = includeArchived || id != null ? '' : 'AND is_deleted=0';
    final unitColumn = includeUnits ? ',NULL AS unit_id' : '';
    return SqlQuery(
      '''SELECT id$unitColumn FROM products WHERE (barcode=? OR sku=?) $filter
      ${id == null ? '' : 'UNION SELECT id$unitColumn FROM products WHERE id=?'}
      ${includeUnits ? '''UNION SELECT product_id,id FROM product_units WHERE barcode=?''' : ''}
      ORDER BY id COLLATE BINARY LIMIT 2''',
      [code, code, if (id != null) id.value, if (includeUnits) code],
    );
  }

  static Future<List<Map<String, Object?>>> lookup(
    DatabaseExecutor db,
    String input, {
    bool includeArchived = true,
    bool includeUnits = false,
  }) {
    final statement = query(
      input,
      includeArchived: includeArchived,
      includeUnits: includeUnits,
    );
    return db.rawQuery(statement.sql, statement.arguments);
  }
}
