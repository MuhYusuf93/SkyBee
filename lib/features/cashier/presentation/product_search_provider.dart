import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../application/product_search_service.dart';
import '../domain/cashier_models.dart';
import '../domain/product_search_page.dart';
import '../../catalog/application/live_search_schedule.dart';

/// Only query/suggestion state; never owns a basket or starts checkout.
final class ProductSearchProvider extends ChangeNotifier {
  ProductSearchProvider(
    this.service, {
    this.delay,
    this.order = ProductSearchOrder.frequent,
  }) {
    final paged = service;
    if (paged is PagedProductSearch) {
      _invalidations = paged.invalidations.listen((_) {
        if (!_disposed && (query.trim().isNotEmpty || filter.active)) {
          change(query);
        }
      });
    }
  }
  final ProductSearch service;
  final Duration? delay;
  final schedule = LiveSearchSchedule();
  StreamSubscription<void>? _invalidations;
  ProductSearchCursor? _cursor;
  ProductSearchOrder order;
  ProductSelectionFilter filter = ProductSelectionFilter.none;
  void setFilter(ProductSelectionFilter value) {
    if (filter == value) return;
    filter = value;
    change(query);
  }

  bool loadingMore = false;
  int? windowThrough;
  bool get supportsPages => service is PagedProductSearch;
  bool get hasMore => _cursor != null;
  void setOrder(ProductSearchOrder value) {
    if (order == value) return;
    order = value;
    change(query);
  }

  void refresh() {
    if (query.trim().isNotEmpty || filter.active) change(query);
  }

  List<CashierProduct> results = const [];
  Set<EntityId> similarIds = const {};
  String query = '';
  String? error;
  bool loading = false;
  int _generation = 0;
  bool scanning = false;
  bool _disposed = false;
  int get inputVersion => _generation;

  /// A completed earlier add must not clear newer text/scan errors.
  bool clearAfter(int version) {
    if (version != _generation || _disposed) return false;
    change('');
    return true;
  }

  void change(String text, {bool expanded = false}) {
    schedule.cancel();
    final generation = ++_generation;
    query = text;
    results = const [];
    similarIds = const {};
    _cursor = null;
    loadingMore = false;
    windowThrough = null;
    error = null;
    scanning = false;
    loading = text.trim().isNotEmpty || filter.active;
    notifyListeners();
    if (!loading) return;
    final activeFilter = filter, activeOrder = order;
    final typoLimit = expanded ? 600 : schedule.performance.typoLimit;
    schedule.request((isCurrent) async {
      try {
        final paged = service;
        ProductSearchPage? page;
        if (paged is ProductSearchService &&
            activeOrder == ProductSearchOrder.adaptive) {
          if (text.trim().isNotEmpty) {
            final first = await paged.page(
              text,
              order: activeOrder,
              filter: activeFilter,
              indexedFirst: true,
            );
            if (!isCurrent()) return;
            if (first.items.isNotEmpty &&
                first.items.every((product) => product.saleable > 0)) {
              results = first.items;
              loading = false;
              notifyListeners();
            }
          }
          page = await paged.page(
            text,
            order: activeOrder,
            filter: activeFilter,
            includeTypos: false,
          );
          if (!isCurrent()) return;
          if (page.items.isEmpty && text.trim().isNotEmpty) {
            page = await paged.page(
              text,
              order: activeOrder,
              filter: activeFilter,
              typoLimit: typoLimit,
            );
          }
        } else if (paged is PagedProductSearch) {
          page = await paged.page(
            text,
            order: activeOrder,
            filter: activeFilter,
          );
        }
        final next = page?.items ?? await service.suggest(text);
        if (!isCurrent() || _disposed || generation != _generation) return;
        // Keep the visible prefix fixed through an in-progress pointer tap.
        // Only IDs that still passed the final access/filter read survive.
        final previous = results.map((product) => product.id).toSet();
        final current = {for (final product in next) product.id: product};
        results = List.unmodifiable([
          for (final id in previous) ?current[id],
          for (final product in next)
            if (!previous.contains(product.id)) product,
        ]);
        similarIds = page?.similarIds ?? const {};
        _cursor = page?.nextCursor;
        windowThrough = page?.windowThrough;
        loading = false;
        notifyListeners();
      } on AppError catch (e) {
        if (_disposed || generation != _generation) return;
        error = e.message;
        loading = false;
        notifyListeners();
      } on Object {
        if (_disposed || generation != _generation) return;
        error = 'm3SearchFailed';
        loading = false;
        notifyListeners();
      }
    }, debounce: delay);
  }

  /// A bounded view keeps at most three pages. SQL owns the full ranking and
  /// aggregates; evicting old UI rows cannot change the financial statistics.
  Future<void> more() async {
    final paged = service, cursor = _cursor;
    if (_disposed ||
        loading ||
        loadingMore ||
        cursor == null ||
        paged is! PagedProductSearch) {
      return;
    }
    final generation = _generation;
    loadingMore = true;
    notifyListeners();
    try {
      final page = await paged.page(
        query,
        order: order,
        after: cursor,
        filter: filter,
      );
      if (_disposed || generation != _generation) return;
      final combined = [...results, ...page.items];
      results = List.unmodifiable(
        combined.skip((combined.length - 48).clamp(0, combined.length)),
      );
      similarIds = {
        for (final product in results)
          if (similarIds.contains(product.id) ||
              page.similarIds.contains(product.id))
            product.id,
      };
      _cursor = page.nextCursor;
      windowThrough = page.windowThrough;
    } on AppError catch (e) {
      if (_disposed || generation != _generation) return;
      if (e.message == 'm3DraftChanged') {
        change(query);
        return;
      }
      error = e.message;
    } on Object {
      if (!_disposed && generation == _generation) error = 'm3SearchFailed';
    } finally {
      if (!_disposed && generation == _generation) {
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<CashierProduct?> scan(
    String code, {
    bool suggestIfNotFound = false,
  }) async {
    schedule.cancel();
    final generation = ++_generation;
    _cursor = null;
    loadingMore = false;
    windowThrough = null;
    loading = true;
    scanning = true;
    error = null;
    notifyListeners();
    try {
      final product = await service.scan(code);
      if (_disposed) return null;
      // Enter is an explicit add intent, unlike a suggestion query. A later
      // scan must never discard this scan; CartProvider serializes additions.
      if (generation == _generation) {
        loading = false;
        scanning = false;
        notifyListeners();
      }
      return product;
    } on AppError catch (e) {
      if (!_disposed && generation == _generation) {
        if (suggestIfNotFound &&
            (e.message == 'productNotFound' ||
                e.message == 'm3AmbiguousCode')) {
          // Keyboard Search can be a name token. Only an exact code adds.
          change(code, expanded: true);
          return null;
        }
        error = e.message;
        loading = false;
        scanning = false;
        notifyListeners();
      }
      return null;
    } on Object {
      if (!_disposed && generation == _generation) {
        error = 'm3SearchFailed';
        loading = false;
        scanning = false;
        notifyListeners();
      }
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    schedule.cancel();
    unawaited(_invalidations?.cancel());
    super.dispose();
  }
}
