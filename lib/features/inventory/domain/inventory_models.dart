import '../../../core/domain/value_types.dart';
import 'product_attributes.dart';
import 'product_unit.dart';
export 'product_attributes.dart';
export 'product_unit.dart';

/// Immutable inventory screen snapshot, physical stock distinct from saleable.
final class InventoryProduct {
  InventoryProduct(
    Map<String, Object?> row, {
    required this.saleable,
    required this.expired,
    required this.undated,
    this.nearExpiry = 0,
    this.expiryVisible = true,
    this.held = 0,
    List<ProductUnit> units = const [],
  }) : row = Map.unmodifiable(row),
       units = List.unmodifiable(units);
  final Map<String, Object?> row;
  final int saleable;
  final int expired;
  final int undated;
  final int nearExpiry;
  final bool expiryVisible;
  final int held;
  EntityId get id => EntityId(row['id'] as String);
  String get name => row['name'] as String;
  String get displayName => row['group_display_name'] as String? ?? name;
  EntityId? get groupWithAlternatives => row['group_alternatives'] == 1
      ? EntityId(row['product_group_id'] as String)
      : null;
  String get sku => row['sku'] as String;
  String? get barcode => row['barcode'] as String?;
  List<MasterRecord> get supplierLinks =>
      row['supplier_links'] as List<MasterRecord>? ?? const [];
  int get quantity => row['stock_quantity'] as int;
  bool get costComplete => row['cost_complete'] != 0;
  int? get valueMicros =>
      costComplete ? row['inventory_value_micros'] as int : null;
  int get revision => row['revision'] as int;
  int get stockRevision => row['stock_revision'] as int;

  /// Minor units; currency_code/currency_scale in the row define storage units.
  /// The SQL suffix is a historical compatibility name, never a currency guess.
  int get priceMinor => row['selling_price_rupiah'] as int;

  /// Compatibility for pre-V4 callers/fixtures.
  int get price => priceMinor;
  int? get wholesaleMinor => row['wholesale_price_minor'] as int?;
  String? get packLabel => row['pack_label'] as String?;
  int? get packSize => row['pack_size'] as int?;
  String get baseUnit => row['base_unit_label'] as String? ?? 'pcs';
  final List<ProductUnit> units;
  bool get isDeleted => row['is_deleted'] == 1;
  bool get referenceExpired => row['reference_expired'] == 1;
  bool get stockTracked => row['stock_tracking_enabled'] != 0;
  int? get referenceCostMicros => row['reference_cost_micros'] as int?;
  ProductAttributes get attributes => ProductAttributes.fromRow(row);
  int? get warrantyMonths => row['warranty_months'] as int?;
  bool get expiryEnabled => row['expiry_enabled'] == 1;
  bool get lowStock =>
      stockTracked &&
      row['low_stock_enabled'] == 1 &&
      saleable < (row['min_stock'] as int);
}

final class ProductInput {
  const ProductInput({
    required this.name,
    required this.sellingPrice,
    this.wholesalePrice,
    this.packLabel,
    this.packSize,
    this.sku,
    this.barcode,
    this.categoryId,
    this.aliases = const [],
    this.minStock = 5,
    this.lowStockEnabled = true,
    this.expiryEnabled = false,
    this.warrantyMonths,
    this.attributes,
    this.shelfId,
    this.masterSupplierId,
    this.supplierIds,
    this.baseUnit,
    this.units = const [],
  });
  final String name;
  final Money sellingPrice;
  final Money? wholesalePrice;
  final String? packLabel;
  final int? packSize;
  final String? sku;
  final String? barcode;
  final EntityId? categoryId;
  final List<String> aliases;
  final int minStock;
  final bool lowStockEnabled;
  final bool expiryEnabled;
  final int? warrantyMonths;
  final ProductAttributes? attributes;
  final EntityId? shelfId;
  final EntityId? masterSupplierId;
  final String? baseUnit;
  final List<ProductUnitInput> units;

  /// Null keeps the legacy single-primary edit contract. An explicit list
  /// replaces master associations while leaving receipt suppliers untouched.
  final List<EntityId>? supplierIds;

  /// Applies shared unit defaults to a candidate without copying another
  /// candidate's barcode or rewriting the independently chosen attributes.
  ProductInput withUnitDefaults(ProductInput defaults) {
    final merged = {for (final unit in units) normalizeName(unit.label): unit};
    for (final unit in defaults.units) {
      final key = normalizeName(unit.label);
      final own = merged[key];
      merged[key] = ProductUnitInput(
        id: own?.id,
        label: unit.label,
        alias: unit.alias,
        factor: unit.factor,
        price: unit.price,
        barcode: own?.barcode,
        active: unit.active,
        purchase: unit.purchase,
        sale: unit.sale,
      );
    }
    return ProductInput(
      name: name,
      sellingPrice: sellingPrice,
      wholesalePrice: wholesalePrice,
      packLabel: packLabel,
      packSize: packSize,
      sku: sku,
      barcode: barcode,
      categoryId: categoryId,
      aliases: aliases,
      minStock: minStock,
      lowStockEnabled: lowStockEnabled,
      expiryEnabled: expiryEnabled,
      warrantyMonths: warrantyMonths,
      attributes: attributes,
      shelfId: shelfId,
      masterSupplierId: masterSupplierId,
      supplierIds: supplierIds,
      baseUnit: defaults.baseUnit ?? baseUnit,
      units: List.unmodifiable(merged.values),
    );
  }
}

enum MasterKind { category, supplier, shelf }

extension MasterKindTable on MasterKind {
  String get table => switch (this) {
    MasterKind.category => 'categories',
    MasterKind.supplier => 'suppliers',
    MasterKind.shelf => 'shelves',
  };
}

final class MasterRecord {
  const MasterRecord({
    required this.id,
    required this.name,
    this.contact,
    this.isDeleted = false,
    this.email,
    this.website,
  });
  final EntityId id;
  final String name;
  final String? contact;
  final bool isDeleted;
  final String? email, website;
}

final class MasterCursor {
  const MasterCursor(
    this.name,
    this.id,
    this.kind,
    this.prefix,
    this.isDeleted,
  );
  final String name;
  final EntityId id;
  final MasterKind kind;
  final String prefix;
  final bool isDeleted;
}

final class StockBatch {
  const StockBatch({
    required this.id,
    required this.remaining,
    required this.receivedAt,
    this.expiry,
  });
  final EntityId id;
  final int remaining;
  final int receivedAt;
  final CalendarDate? expiry;
}

final class BatchAllocation {
  const BatchAllocation(this.batchId, this.quantity);
  final EntityId batchId;
  final int quantity;
}

final class BatchCursor {
  const BatchCursor(this.productId, this.receivedAt, this.id);
  final EntityId productId;
  final int receivedAt;
  final EntityId id;
}

final class UndoToken {
  const UndoToken({
    required this.productId,
    required this.expectedRevision,
    required this.expiresAt,
    this.previousPrice,
    this.wholesaleChanged = false,
    this.previousWholesale,
    this.previousDeleted,
  });
  final EntityId productId;
  final int expectedRevision;
  final int expiresAt;
  final int? previousPrice;
  final bool wholesaleChanged;
  final int? previousWholesale;
  final bool? previousDeleted;
}
