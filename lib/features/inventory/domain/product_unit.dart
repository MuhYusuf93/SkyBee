import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';

/// Configuration supplied by an authorized editor. No ID means a new unit.
/// Omitted units retain their settings and identity.
final class ProductUnitInput {
  const ProductUnitInput({
    this.id,
    required this.label,
    this.alias,
    required this.factor,
    this.price,
    this.barcode,
    this.active = true,
    this.purchase = true,
    this.sale = true,
  });

  final EntityId? id;
  final String label;
  final String? alias, barcode;
  final int factor;
  final Money? price;
  final bool active, purchase, sale;
}

/// A direct conversion to the SKU's base unit. Product identity and stock
/// ownership remain on the parent, including when this unit is disabled.
final class ProductUnit {
  const ProductUnit({
    required this.id,
    required this.label,
    required this.factor,
    required this.revision,
    required this.active,
    required this.purchase,
    required this.sale,
    required this.legacy,
    this.alias,
    this.barcode,
    this.priceMinor,
  });

  factory ProductUnit.fromRow(Map<String, Object?> row) => ProductUnit(
    id: EntityId(row['id'] as String),
    label: row['label'] as String,
    factor: row['factor'] as int,
    revision: row['revision'] as int,
    active: row['active'] == 1,
    purchase: row['purchase_enabled'] == 1,
    sale: row['sale_enabled'] == 1,
    legacy: row['legacy'] == 1,
    alias: row['alias'] as String?,
    barcode: row['barcode'] as String?,
    priceMinor: row['price_minor'] as int?,
  );

  final EntityId id;
  final String label;
  final int factor, revision;
  final bool active, purchase, sale, legacy;
  final String? alias, barcode;
  final int? priceMinor;

  int baseQuantity(int quantity) => checkedNonNegative(
    BigInt.from(Quantity(quantity).value) * BigInt.from(factor),
  );

  static String validateLabel(String label) {
    final value = label.trim();
    if (value.isEmpty || value.length > 80) {
      throw const AppError('m511UnitInvalid');
    }
    return value;
  }
}
