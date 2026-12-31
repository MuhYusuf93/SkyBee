import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../application/product_search_service.dart';
import '../application/cashier_search_trace.dart';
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
      _invalidations = paged.invalidations.listen((_) => refresh());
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
    if (!_disposed && !scanning && _canShowQuery) _suggest();
  }

  bool _quickSearchFocused = true;
  bool get _canShowQuery =>
      query.trim().isEmpty ? filter.active : _quickSearchFocused;

  /// A hidden text query keeps its editor state but starts no search work.
  /// Refocus takes a fresh first page before the panel can show results again.
  /// A blank query with active filters belongs to the inline catalogue.
  void setQuickSearchFocus(bool focused) {
    if (_disposed || focused == _quickSearchFocused) return;
    _quickSearchFocused = focused;
    CashierSearchTrace.mark(focused ? 'quick.focus' : 'quick.blur');
    if (scanning) return;
    if (focused) {
      if (_canShowQuery && (query.trim().isNotEmpty || !schedule.busy)) {
        _suggest(debounce: Duration.zero);
      }
    } else if (query.trim().isNotEmpty) {
      _cancelRead();
      loading = false;
      loadingMore = false;
    }
  }

  List<CashierProduct> results = const [];
  Set<EntityId> similarIds = const {};
  String query = '';
  String? error;
  bool loading = false;
  int _generation = 0;
  int _readVersion = 0;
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
    _generation++;
    query = text;
    scanning = false;
    _suggest(expanded: expanded);
  }

  void _cancelRead() {
    _readVersion++;
    schedule.cancel();
  }

  void _suggest({bool expanded = false, Duration? debounce}) {
    final search = service;
    final database = search is ProductSearchService ? search.database : null;
    final databaseGeneration = database?.generation;
    final version = ++_readVersion;
    bool current() =>
        !_disposed &&
        version == _readVersion &&
        database?.generation == databaseGeneration;
    results = const [];
    similarIds = const {};
    _cursor = null;
    loadingMore = false;
    windowThrough = null;
    error = null;
    loading = _canShowQuery;
    notifyListeners();
    if (!loading) {
      schedule.cancel();
      return;
    }
    final text = query;
    final activeFilter = filter, activeOrder = order;
    final typoLimit = expanded ? 600 : schedule.performance.typoLimit;
    CashierSearchTrace.mark(
      debounce == Duration.zero ? 'quick.refocus' : 'quick.request',
    );
    schedule.request((isCurrent) async {
      CashierSearchTrace.mark('quick.start');
      try {
        final paged = service;
        ProductSearchPage? page;
        if (paged is ProductSearchService &&
            activeOrder == ProductSearchOrder.adaptive) {
          bool active() => isCurrent() && current();
          if (text.trim().isNotEmpty) {
            CashierSearchTrace.mark('quick.index.queue');
            final first = await paged.page(
              text,
              order: activeOrder,
              filter: activeFilter,
              indexedFirst: true,
              includeTypos: false,
              continueOnIndexMiss: true,
              isCurrent: active,
            );
            CashierSearchTrace.mark('quick.index.end');
            if (!active()) return;
            if (!first.isIndexedPreview) {
              page = first;
            } else if (first.items.isNotEmpty &&
                first.items.every((product) => product.canSell(1))) {
              results = first.items;
              loading = false;
              CashierSearchTrace.mark('quick.index.publish');
              notifyListeners();
            }
          }
          if (page == null) {
            CashierSearchTrace.mark('quick.full.queue');
            page = await paged.page(
              text,
              order: activeOrder,
              filter: activeFilter,
              includeTypos: false,
              isCurrent: active,
            );
          }
          CashierSearchTrace.mark('quick.full.end');
          if (!isCurrent() || !current()) return;
          if (page.items.isEmpty && text.trim().isNotEmpty) {
            page = await paged.page(
              text,
              order: activeOrder,
              filter: activeFilter,
              typoLimit: typoLimit,
              isCurrent: active,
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
        if (!isCurrent() || !current()) return;
        // Keep the visible prefix fixed through an in-progress pointer tap.
        // Only IDs that still passed the final access/filter read survive.
        final previous = results.map((product) => product.id).toSet();
        final matched = {for (final product in next) product.id: product};
        results = List.unmodifiable([
          for (final id in previous) ?matched[id],
          for (final product in next)
            if (!previous.contains(product.id)) product,
        ]);
        similarIds = page?.similarIds ?? const {};
        _cursor = page?.nextCursor;
        windowThrough = page?.windowThrough;
        loading = false;
        CashierSearchTrace.mark('quick.full.publish');
        notifyListeners();
      } on AppError catch (e) {
        if (!current()) return;
        error = e.message;
        loading = false;
        notifyListeners();
      } on Object {
        if (!current()) return;
        error = 'm3SearchFailed';
        loading = false;
        notifyListeners();
      }
    }, debounce: debounce ?? delay);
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
    final version = _readVersion;
    final database = paged is ProductSearchService ? paged.database : null;
    final generation = database?.generation;
    bool current() =>
        !_disposed &&
        version == _readVersion &&
        database?.generation == generation;
    loadingMore = true;
    notifyListeners();
    try {
      final page = await paged.page(
        query,
        order: order,
        after: cursor,
        filter: filter,
      );
      if (!current()) return;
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
      if (!current()) return;
      if (e.message == 'm3DraftChanged') {
        refresh();
        return;
      }
      error = e.message;
    } on Object {
      if (current()) error = 'm3SearchFailed';
    } finally {
      if (current()) {
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<CashierProduct?> scan(
    String code, {
    bool suggestIfNotFound = false,
  }) async {
    _cancelRead();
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
    _cancelRead();
    unawaited(_invalidations?.cancel());
    super.dispose();
  }
}
