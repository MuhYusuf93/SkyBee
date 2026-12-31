import '../../../core/domain/value_types.dart';
import 'cashier_models.dart';
import '../../catalog/domain/product_selection_filter.dart';

enum ProductSearchOrder { frequent, relevance, adaptive }

/// A cursor binds the exact code text, rank tuple and database/cache snapshot.
/// A later sale, catalogue mutation, date or restore must start a new page set.
final class ProductSearchCursor {
  const ProductSearchCursor({
    required this.query,
    required this.order,
    required this.generation,
    required this.catalogueEpoch,
    required this.cacheRevision,
    required this.storeDay,
    required this.timeZone,
    required this.codeTier,
    required this.eligibility,
    required this.receipts,
    required this.quantity,
    required this.relevance,
    required this.name,
    required this.id,
    this.filter = ProductSelectionFilter.none,
    this.filterEpoch = 0,
    this.includesTypos = true,
    this.typoLimit = 240,
  });
  final String query, storeDay, timeZone, name;
  final ProductSearchOrder order;
  final int generation,
      catalogueEpoch,
      cacheRevision,
      codeTier,
      eligibility,
      receipts,
      quantity,
      relevance;
  final EntityId id;
  final ProductSelectionFilter filter;
  final int filterEpoch;
  final bool includesTypos;
  final int typoLimit;
}

final class ProductSearchPage {
  ProductSearchPage({
    required List<CashierProduct> items,
    this.nextCursor,
    required this.windowFrom,
    required this.windowThrough,
    this.similarIds = const {},
    this.isIndexedPreview = false,
  }) : items = List.unmodifiable(items);
  final List<CashierProduct> items;
  final ProductSearchCursor? nextCursor;
  final int windowFrom, windowThrough;
  final Set<EntityId> similarIds;

  /// An indexed first page still needs an authoritative ranked read.
  final bool isIndexedPreview;
}
