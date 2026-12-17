import 'dart:convert';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../inventory/domain/product_attributes.dart';

enum SelectionDimension { weight, volume }

enum UnitSelectionUse { sale, purchase }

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
    this.packagingName,
    this.packagingUse,
    this.pricePerPackaging = false,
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
    String? packagingName,
    UnitSelectionUse? packagingUse,
    bool pricePerPackaging = false,
  }) {
    final label = normalizeName(packagingName ?? '');
    if (label.length > 80 ||
        label.isNotEmpty && packagingUse == null ||
        pricePerPackaging &&
            (label.isEmpty || packagingUse != UnitSelectionUse.sale)) {
      throw const AppError('selectionInvalid');
    }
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
      packagingName: label.isEmpty ? null : label,
      packagingUse: label.isEmpty ? null : packagingUse,
      pricePerPackaging: pricePerPackaging,
    );
  }
  final EntityId? supplierId, categoryId;
  final SelectionDimension? dimension;
  final String? unit, currencyCode;
  final String? packagingName;
  final UnitSelectionUse? packagingUse;
  final bool pricePerPackaging;
  final int? minimumSizeMilli,
      maximumSizeMilli,
      minimumPriceMinor,
      maximumPriceMinor;
  bool get active =>
      supplierId != null ||
      categoryId != null ||
      dimension != null ||
      packagingName != null ||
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
    if (packagingName != null) ...{
      'packagingName': packagingName,
      'packagingUse': packagingUse?.name,
      'pricePerPackaging': pricePerPackaging,
    },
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
      packagingName: value['packagingName'] as String?,
      packagingUse: value['packagingUse'] == null
          ? null
          : UnitSelectionUse.values.byName(value['packagingUse'] as String),
      pricePerPackaging: value['pricePerPackaging'] == true,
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
