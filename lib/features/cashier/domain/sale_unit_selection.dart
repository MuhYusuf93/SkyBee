import '../../../core/domain/value_types.dart';
import '../../inventory/domain/product_unit.dart';

/// Persisted package choices on a single SKU row. Inventory consumers still
/// use the parent row's base quantity for stock, HPP and batch allocation.
final class SaleUnitSelection {
  const SaleUnitSelection(this.unit, this.count);

  factory SaleUnitSelection.fromJson(Map<String, dynamic> json) =>
      SaleUnitSelection(
        ProductUnit(
          id: EntityId(json['id'] as String),
          label: json['label'] as String,
          factor: Quantity.positive(json['factor'] as int).value,
          revision: json['revision'] as int,
          priceMinor: json['price'] as int?,
          active: true,
          purchase: false,
          sale: true,
          legacy: false,
        ),
        Quantity.positive(json['count'] as int).value,
      );

  final ProductUnit unit;
  final int count;
  int get baseQuantity => unit.baseQuantity(count);

  bool matches(ProductUnit other) =>
      unit.id == other.id &&
      unit.revision == other.revision &&
      unit.label == other.label &&
      unit.factor == other.factor &&
      unit.priceMinor == other.priceMinor;

  Map<String, Object?> toJson() => {
    'id': unit.id.value,
    'label': unit.label,
    'factor': unit.factor,
    'revision': unit.revision,
    'price': unit.priceMinor,
    'count': count,
  };
}
