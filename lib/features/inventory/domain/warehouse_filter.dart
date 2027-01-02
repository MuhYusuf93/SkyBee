import '../../../core/domain/value_types.dart';
import '../../catalog/domain/product_selection_filter.dart';

enum WarehouseStockFilter {
  all,
  expired,
  empty,
  low,
  approachingExpiry,
  untracked;

  bool get needsExpiry => this == expired || this == approachingExpiry;
}

/// Keep the stored modified identifier and ordinal for the Last managed option.
enum WarehouseSort { stockPriority, name, modified, popularity }

/// Master relations are stable IDs; receipt suppliers never define this filter.
final class WarehouseFilter {
  WarehouseFilter({
    String namePrefix = '',
    this.isDeleted = false,
    this.categoryId,
    this.shelfId,
    this.supplierId,
    this.stock = WarehouseStockFilter.all,
    this.sort = WarehouseSort.stockPriority,
    this.descending = true,
    this.selection = ProductSelectionFilter.none,
  }) : rawQuery = namePrefix.trim(),
       namePrefix = normalizeName(namePrefix);
  final String namePrefix, rawQuery;
  final bool isDeleted;
  final EntityId? categoryId, shelfId, supplierId;
  final WarehouseStockFilter stock;
  final WarehouseSort sort;
  final bool descending;
  final ProductSelectionFilter selection;
  WarehouseFilter copyWith({
    String? namePrefix,
    bool? isDeleted,
    WarehouseStockFilter? stock,
    WarehouseSort? sort,
    bool? descending,
    ProductSelectionFilter? selection,
  }) => WarehouseFilter(
    namePrefix: namePrefix ?? rawQuery,
    isDeleted: isDeleted ?? this.isDeleted,
    categoryId: categoryId,
    shelfId: shelfId,
    supplierId: supplierId,
    stock: stock ?? this.stock,
    sort: sort ?? this.sort,
    descending: descending ?? this.descending,
    selection: selection ?? this.selection,
  );
  @override
  bool operator ==(Object other) =>
      other is WarehouseFilter &&
      rawQuery == other.rawQuery &&
      isDeleted == other.isDeleted &&
      categoryId == other.categoryId &&
      shelfId == other.shelfId &&
      supplierId == other.supplierId &&
      stock == other.stock &&
      sort == other.sort &&
      selection == other.selection &&
      descending == other.descending;
  @override
  int get hashCode => Object.hash(
    rawQuery,
    isDeleted,
    categoryId,
    shelfId,
    supplierId,
    stock,
    sort,
    descending,
    selection,
  );
}

/// The stored values mirror the selected ORDER BY and are bound to its snapshot.
final class WarehouseCursor {
  WarehouseCursor({
    required this.filter,
    required this.day,
    required this.zone,
    required this.generation,
    required this.catalogueEpoch,
    required this.cacheRevision,
    this.filterEpoch = 0,
    this.expiryRevision = 0,
    required List<Object> sortValues,
    required this.id,
  }) : sortValues = List.unmodifiable(sortValues);
  final WarehouseFilter filter;
  final String day, zone;
  final int generation, catalogueEpoch, cacheRevision;
  final int filterEpoch, expiryRevision;
  final List<Object> sortValues;
  final EntityId id;
}
