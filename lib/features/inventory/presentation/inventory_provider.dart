import 'dart:async';
import '../../../core/domain/app_error.dart';
import '../../../core/pagination/paged_controller.dart';
import '../domain/warehouse_filter.dart';
import '../application/inventory_service.dart';
import '../domain/inventory_models.dart';
import '../../catalog/application/live_search_schedule.dart';
import '../../catalog/domain/product_selection_filter.dart';
import 'package:flutter/foundation.dart';

/// Screen filter/page owner. Mutations live in InventoryService; refresh is
/// targeted to this screen after commit. Cache lives in one paging helper.
final class InventoryProvider extends ChangeNotifier {
  InventoryProvider(
    this.service, {
    MasterRecord? category,
    MasterRecord? shelf,
    MasterRecord? supplier,
  }) : selectedCategory = category,
       selectedShelf = shelf,
       selectedSupplier = supplier {
    paging = PagedController(
      filter: WarehouseFilter(
        categoryId: category?.id,
        shelfId: shelf?.id,
        supplierId: supplier?.id,
      ),
      load: (filter, after) async {
        try {
          return await service.warehousePage(
            filter,
            after,
            adaptiveSearch: true,
          );
        } on AppError catch (e) {
          if (e.message == 'm53WarehouseChanged') {
            scheduleMicrotask(() {
              if (!_disposed) refresh();
            });
          }
          rethrow;
        }
      },
    );
    paging.addListener(_pagingChanged);
    _changes = service.database.inventoryChanges.listen((_) {
      _refreshTimer?.cancel();
      _refreshTimer = Timer(const Duration(milliseconds: 75), () {
        if (_disposed) return;
        refresh();
      });
    });
    _replacements = service.database.replacements.listen((_) {
      dismissSearch();
      refresh();
    });
  }
  final InventoryService service;
  MasterRecord? selectedCategory, selectedShelf, selectedSupplier;
  late final PagedController<InventoryProduct, WarehouseCursor, WarehouseFilter>
  paging;
  late final StreamSubscription<int> _changes;
  late final StreamSubscription<Object?> _replacements;
  Timer? _refreshTimer;
  bool _disposed = false;
  final suggestionSchedule = LiveSearchSchedule();
  List<InventoryProduct> suggestions = const [];
  String? suggestionError;
  String liveQuery = '';
  bool suggestionsLoading = false;
  WarehouseFilter? _suggestionScope;
  bool expiryVisible = false;
  Future<void> refresh() async {
    final allowed = await service.expiryTrackingVisible();
    if (_disposed) return;
    expiryVisible = allowed;
    final scope = paging.filter;
    await paging.reset(
      !allowed && scope.stock.needsExpiry
          ? scope.copyWith(stock: WarehouseStockFilter.all)
          : scope,
    );
    if (!_disposed && liveQuery.isNotEmpty) search(liveQuery);
  }

  Future<void> filter(String prefix, bool archived) => paging.reset(
    paging.filter.copyWith(namePrefix: prefix, isDeleted: archived),
  );
  void search(String prefix) {
    liveQuery = prefix;
    suggestions = const [];
    suggestionError = null;
    suggestionsLoading = prefix.trim().isNotEmpty;
    suggestionSchedule.cancel();
    notifyListeners();
    if (!suggestionsLoading) return;
    final scope = paging.filter.copyWith(
      namePrefix: prefix,
      sort: WarehouseSort.name,
      descending: false,
    );
    _suggestionScope = scope;
    final typoLimit = suggestionSchedule.performance.typoLimit;
    suggestionSchedule.request((isCurrent) async {
      try {
        final results = await service.warehousePage(
          scope,
          null,
          pageSize: 12,
          adaptiveSearch: true,
          suggestions: true,
          rankLiveSuggestions: true,
          typoLimit: typoLimit,
        );
        if (!isCurrent()) return;
        suggestions = results.items;
      } catch (err) {
        if (!isCurrent()) return;
        suggestionError = err is AppError ? err.message : 'm3SearchFailed';
      } finally {
        if (isCurrent()) {
          suggestionsLoading = false;
          notifyListeners();
        }
      }
    });
  }

  void dismissSearch() {
    if (liveQuery.isNotEmpty) search('');
  }

  Future<void> submitSearch(String text) {
    dismissSearch();
    return filter(text, paging.filter.isDeleted);
  }

  void _pagingChanged() {
    final scope = paging.filter.copyWith(
      namePrefix: liveQuery,
      sort: WarehouseSort.name,
      descending: false,
    );
    if (liveQuery.trim().isNotEmpty && scope != _suggestionScope) {
      search(liveQuery);
    } else {
      notifyListeners();
    }
  }

  Future<void> stock(WarehouseStockFilter value) => paging.reset(
    paging.filter.copyWith(
      stock: value.needsExpiry && !expiryVisible
          ? WarehouseStockFilter.all
          : value,
    ),
  );
  Future<void> select(ProductSelectionFilter value) =>
      paging.reset(paging.filter.copyWith(selection: value));
  Future<void> sort(WarehouseSort value) => paging.reset(
    paging.filter.copyWith(
      sort: value,
      descending: value != WarehouseSort.name,
    ),
  );
  Future<void> reverseSort() => paging.reset(
    paging.filter.copyWith(descending: !paging.filter.descending),
  );
  Future<void> relation(MasterKind kind, MasterRecord? value) {
    switch (kind) {
      case MasterKind.category:
        selectedCategory = value;
      case MasterKind.shelf:
        selectedShelf = value;
      case MasterKind.supplier:
        selectedSupplier = value;
    }
    return paging.reset(
      WarehouseFilter(
        namePrefix: paging.filter.rawQuery,
        isDeleted: paging.filter.isDeleted,
        stock: paging.filter.stock,
        sort: paging.filter.sort,
        descending: paging.filter.descending,
        selection: paging.filter.selection,
        categoryId: selectedCategory?.id,
        shelfId: selectedShelf?.id,
        supplierId: selectedSupplier?.id,
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    suggestionSchedule.cancel();
    _refreshTimer?.cancel();
    _changes.cancel();
    _replacements.cancel();
    paging.removeListener(_pagingChanged);
    paging.dispose();
    super.dispose();
  }
}
