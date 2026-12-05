import 'dart:convert';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../inventory/domain/product_attributes.dart';

enum SelectionDimension { weight, volume }

/// Transient catalogue selection only. It never describes stock quantities or
/// checkout prices. Metadata is normalized to thousandths of g/ml using ints.
final class ProductSelectionFilter {
  const ProductSelectionFilter._({
    this.supplierId,
    this.categoryId,
    this.dimension,
    this.unit,
    this.minimumSizeMilli,
    this.maximumSizeMilli,
    this.minimumPriceMinor,
    this.maximumPriceMinor,
    this.currencyCode,
  });
  static const none = ProductSelectionFilter._();
  factory ProductSelectionFilter({
    EntityId? supplierId,
    EntityId? categoryId,
    SelectionDimension? dimension,
    String? unit,
    int? minimumSizeMilli,
    int? maximumSizeMilli,
    int? minimumPriceMinor,
    int? maximumPriceMinor,
    String? currencyCode,
  }) {
    final units = dimension == null ? const <String>[] : unitsFor(dimension);
    if ((dimension == null) != (unit == null) ||
        unit != null && !units.contains(unit) ||
        dimension == null &&
            (minimumSizeMilli != null || maximumSizeMilli != null)) {
      throw const AppError('selectionInvalid');
    }
    for (final value in [minimumSizeMilli, maximumSizeMilli]) {
      if (value != null && (value < 0 || value > ProductAttributes.maxMilli)) {
        throw const AppError('selectionInvalid');
      }
    }
    for (final value in [minimumPriceMinor, maximumPriceMinor]) {
      if (value != null && (value < 0 || value > Money.maxAmountMinor)) {
        throw const AppError('selectionInvalid');
      }
    }
    if (minimumSizeMilli != null &&
            maximumSizeMilli != null &&
            minimumSizeMilli > maximumSizeMilli ||
        minimumPriceMinor != null &&
            maximumPriceMinor != null &&
            minimumPriceMinor > maximumPriceMinor) {
      throw const AppError('selectionRangeInvalid');
    }
    if (minimumPriceMinor != null || maximumPriceMinor != null) {
      if (!CurrencyPolicy.catalog.any((value) => value.code == currencyCode)) {
        throw const AppError('selectionInvalid');
      }
    } else {
      currencyCode = null;
    }
    return ProductSelectionFilter._(
      supplierId: supplierId,
      categoryId: categoryId,
      dimension: dimension,
      unit: unit,
      minimumSizeMilli: minimumSizeMilli,
      maximumSizeMilli: maximumSizeMilli,
      minimumPriceMinor: minimumPriceMinor,
      maximumPriceMinor: maximumPriceMinor,
      currencyCode: currencyCode,
    );
  }
  final EntityId? supplierId, categoryId;
  final SelectionDimension? dimension;
  final String? unit, currencyCode;
  final int? minimumSizeMilli,
      maximumSizeMilli,
      minimumPriceMinor,
      maximumPriceMinor;
  bool get active =>
      supplierId != null ||
      categoryId != null ||
      dimension != null ||
      minimumPriceMinor != null ||
      maximumPriceMinor != null;
  static List<String> unitsFor(SelectionDimension dimension) =>
      dimension == SelectionDimension.weight
      ? const ['g', 'kg', 'ons']
      : const ['ml', 'l'];
  int get multiplier => switch (unit) {
    'kg' || 'l' => 1000,
    'ons' => 100,
    _ => 1,
  };
  int? get minimumBaseMilli =>
      minimumSizeMilli == null ? null : minimumSizeMilli! * multiplier;
  int? get maximumBaseMilli =>
      maximumSizeMilli == null ? null : maximumSizeMilli! * multiplier;
  Map<String, dynamic> toJson() => {
    'supplier': supplierId?.value,
    'category': categoryId?.value,
    'dimension': dimension?.name,
    'unit': unit,
    'minSize': minimumSizeMilli,
    'maxSize': maximumSizeMilli,
    'minPrice': minimumPriceMinor,
    'maxPrice': maximumPriceMinor,
    'currency': currencyCode,
  };
  factory ProductSelectionFilter.fromJson(Map<String, dynamic>? value) {
    if (value == null) return none;
    final kind = value['dimension'];
    if (kind != null && !SelectionDimension.values.any((d) => d.name == kind)) {
      throw const AppError('selectionInvalid');
    }
    return ProductSelectionFilter(
      supplierId: value['supplier'] == null
          ? null
          : EntityId(value['supplier'] as String),
      categoryId: value['category'] == null
          ? null
          : EntityId(value['category'] as String),
      dimension: kind == null
          ? null
          : SelectionDimension.values.byName(kind as String),
      unit: value['unit'] as String?,
      minimumSizeMilli: value['minSize'] as int?,
      maximumSizeMilli: value['maxSize'] as int?,
      minimumPriceMinor: value['minPrice'] as int?,
      maximumPriceMinor: value['maxPrice'] as int?,
      currencyCode: value['currency'] as String?,
    );
  }
  String get fingerprint => jsonEncode(toJson());
  @override
  bool operator ==(Object other) =>
      other is ProductSelectionFilter && fingerprint == other.fingerprint;
  @override
  int get hashCode => fingerprint.hashCode;

  /// Shares the product parser's locale/precision. Zero is meaningful for a
  /// range even though a product's actual descriptive size must be positive.
  static int? parseSize(String text, String language) {
    if (RegExp(
      language == 'id' ? r'^0(?:,0{1,3})?$' : r'^0(?:\.0{1,3})?$',
    ).hasMatch(text.trim())) {
      return 0;
    }
    return ProductAttributes.parseSize(text, language: language);
  }
}
