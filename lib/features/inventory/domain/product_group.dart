import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import 'inventory_models.dart';
import 'stock_input.dart';

/// A group carries labels only. All saleable and financial facts belong to SKUs.
final class ProductGroup {
  ProductGroup.fromRow(Map<String, Object?> row)
    : id = EntityId(row['id'] as String),
      name = row['name'] as String,
      attributeLabel = row['attribute_label'] as String?,
      revision = row['revision'] as int,
      archived = row['archived'] == 1;

  final EntityId id;
  final String name;
  final String? attributeLabel;
  final int revision;
  final bool archived;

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
  int generation,
  int revision,
});

/// One selected row in the group creation draft. A batch posts only these rows.
final class GroupedProductInput {
  const GroupedProductInput(
    this.product, {
    this.choice = const ProductGroupChoice(),
    this.initialQuantity,
    this.initialPurchase,
    this.initialInput,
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
  final bool confirmedFree;
  final CostAmount? unitCost;
  final CalendarDate? expiry;
  final bool stockTracking;
  final CostAmount? referenceCost;

  GroupedProductInput withChoice(ProductGroupChoice selection) =>
      GroupedProductInput(
        product,
        choice: selection,
        initialQuantity: initialQuantity,
        initialPurchase: initialPurchase,
        initialInput: initialInput,
        confirmedFree: confirmedFree,
        unitCost: unitCost,
        expiry: expiry,
        stockTracking: stockTracking,
        referenceCost: referenceCost,
      );
}
