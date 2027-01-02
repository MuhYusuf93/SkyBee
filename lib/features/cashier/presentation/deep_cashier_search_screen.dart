import '../../product_photos/presentation/product_photo_view.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../core/presentation/route_input_scope.dart';
import '../../../l10n/localization.dart';
import '../../settings/application/operational_feedback.dart';
import '../../barcode/domain/barcode_camera.dart';
import '../../barcode/presentation/barcode_scanner_screen.dart';
import '../../catalog/domain/deep_search.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../catalog/presentation/product_selection_dialog.dart';
import '../../catalog/presentation/catalog_facet_picker.dart';
import '../../catalog/presentation/live_product_overlay.dart';
import '../application/deep_cashier_search.dart';
import '../application/cashier_search_trace.dart';
import '../domain/cashier_models.dart';
import 'cart_provider.dart';
import 'cashier_unit_picker.dart';
import 'cashier_availability_label.dart';

/// This route uses the active cashier cart and a private search request.
class DeepCashierSearchScreen extends StatefulWidget {
  const DeepCashierSearchScreen({
    super.key,
    required this.global,
    required this.cart,
    this.group,
    this.showExpiry = true,
  });

  final DeepSearchRequest global;
  final EntityId? group;
  final CartProvider cart;
  final bool showExpiry;

  @override
  State<DeepCashierSearchScreen> createState() =>
      _DeepCashierSearchScreenState();
}

class _DeepCashierSearchScreenState extends State<DeepCashierSearchScreen> {
  late final app = context.read<AppServices>();
  final route = RouteInputScope();
  final input = TextEditingController();
  final focus = FocusNode();
  final facets = <CatalogFacet, Set<String>>{};
  final options = <CatalogFacet, CatalogFacetPage>{};
  final results = <CashierProduct>[];
  late ProductSelectionFilter selection;
  EntityId? group;
  DeepSearchRequest? previousScope;
  int? expandedTypos;
  DeepCashierCursor? next;
  Timer? debounce, skeletonTimer, facetTimer;
  ModalRoute<dynamic>? searchRoute;
  StreamSubscription<void>? invalidation;
  StreamSubscription<int>? inventoryChanges;
  bool pendingInventoryRefresh = false;
  Future<void> scanTail = Future.value();
  int intent = 0, inputRevision = 0;
  int? consumedInput;
  bool busy = true, applying = false;
  bool loadingFacets = false, showSkeleton = false, boundedTypos = false;
  String? failure, facetFailure;

  @override
  void initState() {
    super.initState();
    group = widget.group;
    input.text = group == null ? widget.global.query : '';
    selection = group == null
        ? widget.global.selection
        : ProductSelectionFilter.none;
    if (app.search.stagedSearchAvailable) {
      invalidation = Stream<void>.multi((sink) {
        final replacement = app.database.replacements.listen(
          (_) => sink.add(null),
        );
        final lock = app.search.store.cashierAccess?.changes.listen(
          (_) => sink.add(null),
        );
        sink.onCancel = () async {
          await replacement.cancel();
          await lock?.cancel();
        };
      }).listen((_) => _reload());
      inventoryChanges = app.database.inventoryChanges.listen((_) {
        if (busy || loadingFacets) {
          pendingInventoryRefresh = true;
        } else {
          _reload(keepResults: true);
        }
      });
    } else {
      invalidation = app.search.invalidations.listen((_) => _reload());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload(immediate: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    searchRoute = ModalRoute.of(context);
    route.attach(
      context.read<RouteObserver<ModalRoute<dynamic>>?>(),
      searchRoute,
    );
  }

  DeepSearchRequest _request() => DeepSearchRequest(
    query: input.text,
    rankingHint: group == null ? '' : widget.global.query,
    groupId: group,
    selection: selection,
    facets: facets,
    typoBudget: expandedTypos ?? widget.global.typoBudget,
  );

  bool _isCurrent(int version) =>
      mounted && version == intent && (searchRoute?.isActive ?? false);

  void _requireCurrent(int version) {
    if (!_isCurrent(version)) throw const DeepSearchSuperseded();
  }

  void _refreshPendingInventory(int version) {
    if (!pendingInventoryRefresh) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isCurrent(version) && pendingInventoryRefresh) {
        _reload(keepResults: true);
      }
    });
  }

  void _reload({bool immediate = false, bool keepResults = false}) {
    if (!mounted) return;
    debounce?.cancel();
    facetTimer?.cancel();
    final version = ++intent;
    pendingInventoryRefresh = false;
    setState(() {
      busy = true;
      showSkeleton = false;
      loadingFacets = false;
      facetFailure = null;
      boundedTypos = false;
      next = null;
      failure = null;
      if (!keepResults) results.clear();
      options.clear();
    });
    skeletonTimer?.cancel();
    skeletonTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted && version == intent && busy && route.canReceive) {
        setState(() => showSkeleton = true);
      }
    });
    if (immediate) {
      unawaited(_load(version));
    } else {
      debounce = Timer(const Duration(milliseconds: 300), () => _load(version));
    }
  }

  Future<void> _load(int version, {bool append = false}) async {
    if (!_isCurrent(version)) return;
    final request = _request();
    try {
      final page = await app.search.deepPage(
        request,
        after: append ? next : null,
        requireCurrent: () => _requireCurrent(version),
      );
      if (!_isCurrent(version)) return;
      CashierSearchTrace.mark('deep.publish');
      setState(() {
        if (!append) results.clear();
        results.addAll(page.items);
        next = page.nextCursor;
        busy = false;
        if (!append) {
          loadingFacets = true;
          boundedTypos = app.search.hasBoundedDeepTypos(request);
        }
      });
      if (append) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isCurrent(version)) return;
        facetTimer = Timer(
          automaticFacetDelay,
          () => _loadFacets(version, request),
        );
      });
    } on DeepSearchSuperseded {
      return;
    } on Object catch (error) {
      if (_isCurrent(version)) {
        if (append && error is AppError && error.message == 'm3DraftChanged') {
          _reload(keepResults: true);
          return;
        }
        setState(() {
          busy = false;
          failure = safeError(error);
        });
        _refreshPendingInventory(version);
      }
    }
  }

  Future<void> _loadFacets(int version, DeepSearchRequest request) async {
    CashierSearchTrace.mark('facet.request');
    try {
      final staged = await app.search.deepAutomaticFacets(
        request,
        requireCurrent: () => _requireCurrent(version),
      );
      if (staged != null) {
        if (_isCurrent(version)) setState(() => options.addAll(staged));
        return;
      }
      for (final facet in CatalogFacet.values) {
        if (!_isCurrent(version)) return;
        if (request.groupId != null && facet == CatalogFacet.group) continue;
        final list = await app.search.deepFacet(
          request,
          facet,
          requireCurrent: () => _requireCurrent(version),
        );
        if (!_isCurrent(version)) return;
        setState(() => options[facet] = list);
      }
    } on DeepSearchSuperseded {
      return;
    } on Object catch (error) {
      if (_isCurrent(version)) {
        setState(() => facetFailure = safeError(error));
      }
    } finally {
      if (_isCurrent(version)) {
        setState(() => loadingFacets = false);
        _refreshPendingInventory(version);
      }
    }
  }

  void _setGroupMode({bool originalOnly = false, bool global = false}) {
    if (global) {
      previousScope = _request();
      group = null;
      selection = widget.global.selection;
      facets.clear();
    }
    expandedTypos = null;
    input.text = global || originalOnly ? widget.global.query : '';
    inputRevision++;
    _reload(immediate: true);
  }

  void _restoreScope() {
    final previous = previousScope!;
    previousScope = null;
    group = previous.groupId;
    selection = previous.selection;
    facets
      ..clear()
      ..addEntries(
        previous.facets.entries.map(
          (entry) => MapEntry(entry.key, Set.of(entry.value)),
        ),
      );
    expandedTypos = previous.typoBudget;
    input.text = previous.query;
    inputRevision++;
    _reload(immediate: true);
  }

  Future<void> _advanced() async {
    final selected = await showProductSelectionDialog(
      context,
      unitUse: app.database.schemaVersion >= 68 ? UnitSelectionUse.sale : null,
      current: selection,
      currency: widget.cart.snapshot!.currency,
      loadMasters: app.search.filterMasters,
    );
    if (mounted && selected != null) {
      selection = selected;
      _reload(immediate: true);
    }
  }

  Future<void> _select(
    CashierProduct item, {
    void Function()? requireIntent,
  }) async {
    final scanned = requireIntent != null;
    if (!route.canReceive || (!scanned && applying)) return;
    final guard = requireIntent ?? route.capture();
    if (!scanned) setState(() => applying = true);
    try {
      final added = await widget.cart.add(
        item.id,
        requireIntent: guard,
        unit: item.scannedUnit,
      );
      if (!mounted || !route.canReceive) return;
      final status = tr(
        context,
        added ? 'm53CameraAdded' : widget.cart.error ?? 'm3OperationFailed',
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('$status · ${item.displayName}')),
        );
    } finally {
      if (mounted && !scanned) setState(() => applying = false);
    }
  }

  Future<void> _camera() async {
    if (!route.canReceive) return;
    focus.unfocus();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BarcodeScannerScreen(
          playDefaultSound: false,
          lookup: (code, requireIntent) async {
            try {
              final item = await app.search.scan(code);
              requireIntent();
              final added = await widget.cart.add(
                item.id,
                requireIntent: requireIntent,
                unit: item.scannedUnit,
              );
              return BarcodeFeedback(
                added
                    ? 'm53CameraAdded'
                    : widget.cart.error ?? 'm3OperationFailed',
                success: added,
                detail: added ? item.displayName : null,
              );
            } on AppError catch (error) {
              if (error.message != 'm54ScanRouteChanged') {
                app.feedback.emit(OperationFeedback.rejected);
              }
              return BarcodeFeedback(
                error.message,
                unknown: error.message == 'productNotFound',
              );
            }
          },
        ),
      ),
    );
    if (mounted && route.canReceive) _reload(immediate: true);
  }

  /// HID and IME may emit identical Enter events. Always resolve exactly and
  /// consume an input before awaiting lookup. Deep navigation is explicit.
  void _submit(String value) {
    if (value.trim().isEmpty ||
        value != input.text ||
        consumedInput == inputRevision ||
        !route.canReceive) {
      return;
    }
    final guard = route.capture();
    final revision = ++inputRevision;
    consumedInput = revision;
    input.clear();
    intent++;
    debounce?.cancel();
    facetTimer?.cancel();
    scanTail = scanTail.then((_) async {
      if (!mounted) return;
      try {
        guard();
        final item = await app.search.scan(value);
        guard();
        await _select(item, requireIntent: guard);
      } on Object catch (error) {
        if (mounted && route.canReceive && revision == inputRevision) {
          if (safeError(error) != 'm54ScanRouteChanged') {
            app.feedback.emit(OperationFeedback.rejected);
          }
          input.text = value;
          _reload();
          setState(() => failure = safeError(error));
        }
        return;
      }
      if (mounted && revision == inputRevision) _reload(immediate: true);
    });
  }

  String _facetName(CatalogFacet facet) => tr(context, switch (facet) {
    CatalogFacet.group => 'm581Groups',
    CatalogFacet.variant => 'm581Variants',
    CatalogFacet.size => 'storeProfileSingleSize',
  });

  String _optionLabel(CatalogFacet facet, CatalogFacetOption option) {
    if (option.id.isEmpty) return tr(context, 'deepWithoutValue');
    if (facet != CatalogFacet.size) {
      return option.detail == null
          ? option.label
          : '${option.label} · ${option.detail}';
    }
    final parts = option.id.split(':');
    final value = int.parse(parts.last) / 1000;
    return '${value == value.toInt() ? value.toInt() : value} ${parts.first == 'weight' ? 'g' : 'ml'}';
  }

  Future<void> _chooseFacet(CatalogFacet facet) async {
    final chosen = Set<String>.of(facets[facet] ?? const {});
    final request = _request();
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (dialog) => CatalogFacetPicker(
        facet: facet,
        heading: _facetName(facet),
        first: options[facet]!,
        selected: chosen,
        label: (option) => _optionLabel(facet, option),
        search: (prefix, after) =>
            app.search.deepFacet(request, facet, prefix: prefix, after: after),
        guardedSearch: (prefix, after, current) => app.search.deepFacet(
          request,
          facet,
          prefix: prefix,
          after: after,
          requireCurrent: current,
        ),
      ),
    );
    if (!mounted || result == null) return;
    facets[facet] = result;
    _reload(immediate: true);
  }

  @override
  void dispose() {
    skeletonTimer?.cancel();
    debounce?.cancel();
    facetTimer?.cancel();
    unawaited(invalidation?.cancel());
    unawaited(inventoryChanges?.cancel());
    route.dispose();
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.cart,
    builder: (context, _) {
      final cart = widget.cart.snapshot;
      return Scaffold(
        appBar: AppBar(
          title: Text(tr(context, group == null ? 'deepGlobal' : 'deepScoped')),
          actions: [
            if (!kIsWeb)
              IconButton(
                tooltip: tr(context, 'm53CameraScan'),
                onPressed: _camera,
                icon: const Icon(Icons.qr_code_scanner),
              ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: results.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const ValueKey('cashier-deep-query'),
                    controller: input,
                    focusNode: focus,
                    maxLength: 200,
                    autocorrect: false,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) {
                      expandedTypos = null;
                      inputRevision++;
                      _reload();
                    },
                    onSubmitted: _submit,
                    decoration: InputDecoration(
                      labelText: tr(context, 'nameCodeOrBarcode'),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (group != null) ...[
                        OutlinedButton(
                          onPressed: _setGroupMode,
                          child: Text(tr(context, 'deepAllGroup')),
                        ),
                        OutlinedButton(
                          onPressed: () => _setGroupMode(originalOnly: true),
                          child: Text(tr(context, 'deepOriginal')),
                        ),
                        TextButton(
                          onPressed: () => _setGroupMode(global: true),
                          child: Text(tr(context, 'deepGlobal')),
                        ),
                      ],
                      if (previousScope != null)
                        OutlinedButton(
                          onPressed: _restoreScope,
                          child: Text(tr(context, 'deepBackToGroup')),
                        ),
                      OutlinedButton(
                        onPressed: _advanced,
                        child: Text(tr(context, 'selectionTitle')),
                      ),
                      for (final entry in options.entries)
                        if (entry.value.options.length > 1 ||
                            entry.value.hasMore)
                          OutlinedButton(
                            onPressed: () => _chooseFacet(entry.key),
                            child: Text(_facetName(entry.key)),
                          ),
                      for (final entry in facets.entries)
                        if (entry.value.isNotEmpty)
                          InputChip(
                            label: Text(
                              '${_facetName(entry.key)} (${entry.value.length})',
                            ),
                            onDeleted: () {
                              facets.remove(entry.key);
                              _reload(immediate: true);
                            },
                          ),
                      if (facets.isNotEmpty || selection.active)
                        TextButton(
                          onPressed: () {
                            facets.clear();
                            selection = ProductSelectionFilter.none;
                            _reload(immediate: true);
                          },
                          child: Text(tr(context, 'selectionClear')),
                        ),
                    ],
                  ),
                  if (loadingFacets)
                    Text(
                      '${tr(context, 'selectionTitle')} · ${tr(context, 'loading')}',
                    ),
                  if (facetFailure case final message?)
                    Text(
                      '${tr(context, 'selectionTitle')} · ${tr(context, message)}',
                    ),
                  if (busy && results.isEmpty && showSkeleton)
                    const ProductSearchSkeleton(),
                  if (busy && results.isNotEmpty)
                    const LinearProgressIndicator(),
                  if (failure case final message?) Text(tr(context, message)),
                  if (boundedTypos) ...[
                    Text(tr(context, 'deepTypoBudgetNotice')),
                    if ((expandedTypos ?? widget.global.typoBudget) <
                        DeepSearchRequest.maxTypoBudget)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                expandedTypos = DeepSearchRequest.maxTypoBudget;
                                _reload(immediate: true);
                              },
                        child: Text(tr(context, 'deepExpandTypos')),
                      ),
                  ],
                  if (!busy && failure == null && results.isEmpty)
                    Text(tr(context, 'selectionNoResults')),
                ],
              );
            }
            if (index > results.length) {
              return next == null
                  ? const SizedBox.shrink()
                  : TextButton(
                      onPressed: busy
                          ? null
                          : () {
                              setState(() => busy = true);
                              _load(intent, append: true);
                            },
                      child: Text(tr(context, 'm53SearchMore')),
                    );
            }
            final item = results[index - 1];
            final unitMatches = searchedUnits(item, input.text, selection);
            final unit = unitMatches.singleOrNull;
            final wanted = unit?.factor ?? 1;
            final inCart =
                cart?.lines
                    .where((line) => line.product.id == item.id)
                    .firstOrNull
                    ?.quantity ??
                0;
            return ListTile(
              key: ValueKey(item.id),
              title: ProductPhotoTitle(
                item.id.value,
                searchResult: true,
                child: Text(item.displayName),
              ),
              subtitle: Text(
                [
                  unit == null
                      ? operationalMoneyLabel(context, item.price.amountMinor)
                      : '${unit.label} × ${unit.factor} · ${normalCashierUnitPrice(context, item, unit)}',
                  cashierAvailabilityLabel(
                    context,
                    item,
                    requested: inCart + wanted,
                    showExpiry: widget.showExpiry,
                  ),
                  if (inCart > 0) '${tr(context, 'deepCart')}: $inCart',
                ].join(' · '),
              ),
              onTap: item.canSell(wanted) && !applying && !widget.cart.busy
                  ? () async {
                      final picked = unitMatches.length > 1
                          ? await chooseCashierUnit(
                              context,
                              item,
                              inCart,
                              options: unitMatches,
                            )
                          : unit;
                      if (!mounted ||
                          (unitMatches.length > 1 && picked == null)) {
                        return;
                      }
                      await _select(
                        picked == null ? item : item.withSelectedUnit(picked),
                      );
                    }
                  : null,
              trailing: item.saleUnits.isEmpty
                  ? null
                  : IconButton(
                      tooltip: tr(context, 'm511SaleUnit'),
                      icon: const Icon(Icons.expand_more),
                      onPressed: applying || widget.cart.busy
                          ? null
                          : () async {
                              final unit = await chooseCashierUnit(
                                context,
                                item,
                                inCart,
                              );
                              if (unit != null && mounted) {
                                await _select(item.withSelectedUnit(unit));
                              }
                            },
                    ),
            );
          },
        ),
        bottomNavigationBar: SafeArea(
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              [
                tr(context, 'deepCart'),
                if (cart != null)
                  '${cart.lines.fold<int>(0, (sum, line) => sum + line.quantity)}',
                if (cart != null)
                  operationalMoneyLabel(context, cart.total.amountMinor),
              ].join(' · '),
            ),
          ),
        ),
      );
    },
  );
}
