import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import 'inventory_models.dart';
import 'stock_input.dart';
import 'warehouse_filter.dart';

/// A group carries labels only. All saleable and financial facts belong to SKUs.
final class ProductGroup {
  ProductGroup.fromRow(
    Map<String, Object?> row, {
    Iterable<String> aliases = const [],
  }) : id = EntityId(row['id'] as String),
       name = row['name'] as String,
       attributeLabel = row['attribute_label'] as String?,
       revision = row['revision'] as int,
       archived = row['archived'] == 1,
       searchAliases = List.unmodifiable(aliases);

  final EntityId id;
  final String name;
  final String? attributeLabel;
  final int revision;
  final bool archived;
  final List<String> searchAliases;

  static String? label(String? value, {int limit = 80, bool required = false}) {
    final text = value?.trim();
    if (text == null || text.isEmpty) {
      if (required) throw const AppError('m581InvalidGroupLabel');
      return null;
    }
    if (text.runes.length > limit ||
        text.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
      throw const AppError('m581InvalidGroupLabel');
    }
    return text;
  }
}

/// An explicit choice supplied by the editor, never inferred from an SKU name.
final class ProductGroupChoice {
  const ProductGroupChoice({this.variant, this.distinction});

  final String? variant;
  final String? distinction;
}

/// Constructs draft options from explicit axes. Canonically equal sizes and
/// names map to one option. No product exists until a caller selects and saves
/// its option through InventoryService.
List<GroupedProductInput> groupCandidateMatrix({
  required GroupedProductInput defaults,
  required Iterable<String> variants,
  required Iterable<ProductAttributes> sizes,
  required int capacity,
}) {
  if (capacity < 1 || capacity > 50) {
    throw const AppError('m581GroupBatchLimit');
  }
  final labels = <String, String>{};
  for (final value in variants) {
    if (ProductGroup.label(value) case final label?) {
      labels.putIfAbsent(normalizeName(label), () => label);
      if (labels.length > capacity) throw const AppError('m581GroupBatchLimit');
    }
  }
  final measures = <(String, int), ProductAttributes>{};
  for (final size in sizes) {
    if (size.canonicalSize case final canonical?) {
      measures.putIfAbsent(canonical, () => size);
      if (measures.length > capacity) {
        throw const AppError('m581GroupBatchLimit');
      }
    }
  }
  final Iterable<String?> labelAxis = labels.isEmpty ? [null] : labels.values;
  final Iterable<ProductAttributes?> sizeAxis = measures.isEmpty
      ? <ProductAttributes?>[null]
      : measures.values;
  if (labelAxis.length * sizeAxis.length > capacity) {
    throw const AppError('m581GroupBatchLimit');
  }
  final initial = defaults.product;
  return [
    for (final label in labelAxis)
      for (final measure in sizeAxis)
        GroupedProductInput(
          ProductInput(
            name: initial.name,
            sellingPrice: initial.sellingPrice,
            wholesalePrice: initial.wholesalePrice,
            packLabel: initial.packLabel,
            packSize: initial.packSize,
            baseUnit: initial.baseUnit,
            units: [
              for (final unit in initial.units)
                ProductUnitInput(
                  label: unit.label,
                  alias: unit.alias,
                  factor: unit.factor,
                  price: unit.price,
                  active: unit.active,
                  purchase: unit.purchase,
                  sale: unit.sale,
                ),
            ],
            categoryId: initial.categoryId,
            minStock: initial.minStock,
            lowStockEnabled: initial.lowStockEnabled,
            expiryEnabled: initial.expiryEnabled,
            warrantyMonths: initial.warrantyMonths,
            attributes: ProductAttributes(
              sizeMilli: measure?.sizeMilli,
              unit: measure?.unit,
              shelf: initial.attributes?.shelf,
              note: initial.attributes?.note,
            ),
            shelfId: initial.shelfId,
            masterSupplierId: initial.masterSupplierId,
            supplierIds: initial.supplierIds,
          ),
          choice: ProductGroupChoice(variant: label),
          stockTracking: defaults.stockTracking,
        ),
  ];
}

typedef GroupBrowseEntry = ({
  EntityId id,
  String name,
  int? skuCount,
  String? variant,
  String? distinction,
  ProductAttributes attributes,
});

typedef GroupBrowseCursor = ({
  String name,
  EntityId id,
  EntityId? groupId,
  bool groupsOnly,
  bool archivedOnly,
  int generation,
  int revision,
  WarehouseFilter? filter,
  String? stockDay,
  int? popularityRevision,
  List<Object> sortValues,
});

enum GroupSkuField { category, supplier, shelf, packaging, warranty, units }

/// A null value clears the selected optional field; a null edit preserves it.
final class GroupSkuEdit {
  const GroupSkuEdit.master(this.field, this.master)
    : assert(
        field == GroupSkuField.category ||
            field == GroupSkuField.supplier ||
            field == GroupSkuField.shelf,
      ),
      packageLabel = null,
      units = const [],
      number = null;
  const GroupSkuEdit.packaging(this.packageLabel, this.number)
    : field = GroupSkuField.packaging,
      units = const [],
      master = null;
  const GroupSkuEdit.warranty(this.number)
    : field = GroupSkuField.warranty,
      master = null,
      units = const [],
      packageLabel = null;
  GroupSkuEdit.units(List<ProductUnitInput> values)
    : field = GroupSkuField.units,
      master = null,
      packageLabel = null,
      number = null,
      units = List.unmodifiable(values);

  final GroupSkuField field;
  final EntityId? master;
  final String? packageLabel;
  final int? number;
  final List<ProductUnitInput> units;
}

typedef GroupSkuImpact = ({String? oldValue, String? newValue, bool changed});

typedef GroupPriceLine = ({
  EntityId product,
  String name,
  int revision,
  int stockRevision,
  Money oldRetail,
  Money? oldWholesale,
  Money retail,
  Money? wholesale,
  List<String> warnings,
  GroupSkuImpact? attribute,
});

/// Binds approval to the exact group/SKU revisions and values shown in preview.
final class GroupPricePreview {
  GroupPricePreview({
    required this.group,
    required this.groupRevision,
    required this.retail,
    required this.wholesale,
    required List<GroupPriceLine> lines,
    this.attribute,
    this.clearWholesale = false,
  }) : lines = List.unmodifiable(lines);

  final EntityId group;
  final int groupRevision;
  final Money? retail, wholesale;
  final List<GroupPriceLine> lines;
  final GroupSkuEdit? attribute;
  final bool clearWholesale;
}

/// One selected row in the group creation draft. A batch posts only these rows.
final class GroupedProductInput {
  const GroupedProductInput(
    this.product, {
    this.choice = const ProductGroupChoice(),
    this.initialQuantity,
    this.initialPurchase,
    this.initialInput,
    this.initialParts = const [],
    this.confirmedFree = false,
    this.unitCost,
    this.expiry,
    this.stockTracking = true,
    this.referenceCost,
  });

  final ProductInput product;
  final ProductGroupChoice choice;
  final int? initialQuantity;
  final StockPurchase? initialPurchase;
  final StockInput? initialInput;
  final List<StockAcquisitionPart> initialParts;
  final bool confirmedFree;
  final CostAmount? unitCost;
  final CalendarDate? expiry;
  final bool stockTracking;
  final CostAmount? referenceCost;

  GroupedProductInput withChoice(ProductGroupChoice selection) =>
      _copy(product, selection);

  GroupedProductInput withUnitDefaults(ProductInput defaults) =>
      _copy(product.withUnitDefaults(defaults), choice);

  GroupedProductInput _copy(
    ProductInput replacement,
    ProductGroupChoice selection,
  ) => GroupedProductInput(
    replacement,
    choice: selection,
    initialQuantity: initialQuantity,
    initialPurchase: initialPurchase,
    initialInput: initialInput,
    initialParts: initialParts,
    confirmedFree: confirmedFree,
    unitCost: unitCost,
    expiry: expiry,
    stockTracking: stockTracking,
    referenceCost: referenceCost,
  );
}
