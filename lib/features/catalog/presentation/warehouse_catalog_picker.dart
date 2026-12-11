import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../l10n/localization.dart';
import '../../../core/presentation/route_input_scope.dart';
import '../domain/deep_search.dart';
import '../domain/product_selection_filter.dart';
import 'catalog_facet_picker.dart';
import 'live_product_overlay.dart';
import 'product_selection_dialog.dart';

typedef WarehouseSearchPage<T> = ({List<T> products, Object? next});

/// Both warehouse adapters return selections to their original route. The
/// remote caller can only put an authorized product into its receipt editor.
class WarehouseCatalogPicker<T> extends StatefulWidget {
  const WarehouseCatalogPicker({
    super.key,
    required this.initial,
    required this.currency,
    required this.load,
    required this.facet,
    this.guardedFacet,
    this.automaticFacets,
    required this.label,
    this.masters,
    this.exact,
    this.group,
  });
  final DeepSearchRequest initial;
  final CurrencyPolicy currency;
  final Future<WarehouseSearchPage<T>> Function(DeepSearchRequest, Object?)
  load;
  final Future<CatalogFacetPage> Function(
    DeepSearchRequest,
    CatalogFacet,
    String,
    CatalogFacetCursor?,
  )
  facet;
  final Future<CatalogFacetPage> Function(
    DeepSearchRequest,
    CatalogFacet,
    String,
    CatalogFacetCursor?,
    void Function(),
  )?
  guardedFacet;
  final Future<Map<CatalogFacet, CatalogFacetPage>?> Function(
    DeepSearchRequest,
    void Function(),
  )?
  automaticFacets;
  final String Function(T) label;
  final SelectionMasterLoader? masters;
  final Future<T?> Function(String)? exact;
  final EntityId? group;

  @override
  State<WarehouseCatalogPicker<T>> createState() =>
      _WarehouseCatalogPickerState<T>();
}

class _WarehouseCatalogPickerState<T> extends State<WarehouseCatalogPicker<T>> {
  late EntityId? group = widget.group;
  DeepSearchRequest? previousScope;
  late final query = TextEditingController(
    text: group == null ? widget.initial.query : '',
  );
  late ProductSelectionFilter selection = group == null
      ? widget.initial.selection
      : ProductSelectionFilter.none;
  final chosen = <CatalogFacet, Set<String>>{};
  final options = <CatalogFacet, CatalogFacetPage>{};
  final products = <T>[];
  Object? next;
  final route = RouteInputScope();
  Timer? timer, skeletonTimer, facetTimer;
  ModalRoute<dynamic>? searchRoute;
  bool resolvingCode = false;
  int generation = 0;
  bool loading = true;
  bool loadingFacets = false, showSkeleton = false;
  String? failure, facetFailure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _queue(immediate: true);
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

  Future<void> _submit(String value) async {
    final exact = widget.exact;
    if (exact == null ||
        resolvingCode ||
        !route.canReceive ||
        value != query.text ||
        value.trim().isEmpty) {
      return;
    }
    final check = route.capture();
    final epoch = generation;
    resolvingCode = true;
    timer?.cancel();
    try {
      final result = await exact(value);
      if (!mounted || !route.canReceive || epoch != generation) return;
      check();
      if (result != null) {
        query.clear();
        Navigator.pop(context, result);
      } else {
        _queue(immediate: true);
      }
    } on Object catch (error) {
      if (mounted && route.canReceive && epoch == generation) {
        setState(() {
          loading = false;
          failure = safeError(error);
        });
      }
    } finally {
      resolvingCode = false;
    }
  }

  DeepSearchRequest _request() => DeepSearchRequest(
    query: query.text,
    selection: selection,
    facets: chosen,
    groupId: group,
    rankingHint: group == null ? '' : widget.initial.query,
    typoBudget: widget.initial.typoBudget,
  );

  bool _isCurrent(int epoch) =>
      mounted && epoch == generation && (searchRoute?.isActive ?? false);

  void _queue({bool immediate = false}) {
    timer?.cancel();
    facetTimer?.cancel();
    final request = ++generation;
    setState(() {
      loading = true;
      loadingFacets = false;
      showSkeleton = false;
      facetFailure = null;
      products.clear();
      options.clear();
      next = null;
      failure = null;
    });
    skeletonTimer?.cancel();
    skeletonTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted && request == generation && loading && route.canReceive) {
        setState(() => showSkeleton = true);
      }
    });
    if (immediate) {
      unawaited(_load(request));
    } else {
      timer = Timer(const Duration(milliseconds: 320), () => _load(request));
    }
  }

  Future<void> _load(int epoch, {bool append = false}) async {
    if (!_isCurrent(epoch)) return;
    final search = _request();
    try {
      final page = await widget.load(search, append ? next : null);
      if (!_isCurrent(epoch)) return;
      setState(() {
        products.addAll(page.products);
        next = page.next;
        loading = false;
        if (!append) loadingFacets = true;
      });
      if (append) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isCurrent(epoch)) return;
        facetTimer = Timer(
          automaticFacetDelay,
          () => _loadFacets(epoch, search),
        );
      });
    } on Object catch (error) {
      if (_isCurrent(epoch)) {
        setState(() {
          failure = safeError(error);
          loading = false;
        });
      }
    }
  }

  Future<void> _loadFacets(int epoch, DeepSearchRequest search) async {
    try {
      void requireCurrent() {
        if (!_isCurrent(epoch)) throw const DeepSearchSuperseded();
      }

      final staged = await widget.automaticFacets?.call(search, requireCurrent);
      if (staged != null) {
        if (_isCurrent(epoch)) setState(() => options.addAll(staged));
        return;
      }
      for (final facet in CatalogFacet.values) {
        if (!_isCurrent(epoch)) return;
        if (search.groupId != null && facet == CatalogFacet.group) continue;
        final values =
            await (widget.guardedFacet?.call(
                  search,
                  facet,
                  '',
                  null,
                  requireCurrent,
                ) ??
                widget.facet(search, facet, '', null));
        if (!_isCurrent(epoch)) return;
        setState(() => options[facet] = values);
      }
    } on Object catch (error) {
      if (_isCurrent(epoch)) {
        setState(() => facetFailure = safeError(error));
      }
    } finally {
      if (_isCurrent(epoch)) setState(() => loadingFacets = false);
    }
  }

  String _title(CatalogFacet facet) => tr(context, switch (facet) {
    CatalogFacet.group => 'm581Groups',
    CatalogFacet.variant => 'm581Variants',
    CatalogFacet.size => 'storeProfileSingleSize',
  });

  String _option(CatalogFacet facet, CatalogFacetOption value) {
    if (value.id.isEmpty) return tr(context, 'deepWithoutValue');
    if (facet == CatalogFacet.size) {
      final parts = value.id.split(':');
      final size = int.parse(parts.last) / 1000;
      return '${size == size.toInt() ? size.toInt() : size} ${parts.first == 'weight' ? 'g' : 'ml'}';
    }
    return value.detail == null
        ? value.label
        : '${value.label} · ${value.detail}';
  }

  Future<void> _choose(CatalogFacet facet) async {
    final request = _request();
    final answer = await showDialog<Set<String>>(
      context: context,
      builder: (_) => CatalogFacetPicker(
        facet: facet,
        heading: _title(facet),
        first: options[facet]!,
        selected: Set.of(chosen[facet] ?? const {}),
        label: (value) => _option(facet, value),
        search: (value, after) => widget.facet(request, facet, value, after),
        guardedSearch: widget.guardedFacet == null
            ? null
            : (value, after, current) =>
                  widget.guardedFacet!(request, facet, value, after, current),
      ),
    );
    if (!mounted || answer == null) return;
    chosen[facet] = answer;
    _queue(immediate: true);
  }

  Future<void> _filter() async {
    final value = await showProductSelectionDialog(
      context,
      current: selection,
      currency: widget.currency,
      loadMasters: widget.masters,
    );
    if (!mounted || value == null) return;
    selection = value;
    _queue(immediate: true);
  }

  @override
  void dispose() {
    facetTimer?.cancel();
    skeletonTimer?.cancel();
    timer?.cancel();
    route.dispose();
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, group == null ? 'deepGlobal' : 'deepScoped')),
    ),
    body: ListView.builder(
      itemCount: products.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: query,
                  maxLength: 200,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => _queue(),
                  onSubmitted: _submit,
                  decoration: InputDecoration(
                    labelText: tr(context, 'nameCodeOrBarcode'),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (group != null) ...[
                      TextButton(
                        onPressed: () {
                          query.clear();
                          _queue(immediate: true);
                        },
                        child: Text(tr(context, 'deepAllGroup')),
                      ),
                      TextButton(
                        onPressed: () {
                          query.text = widget.initial.query;
                          _queue(immediate: true);
                        },
                        child: Text(tr(context, 'deepOriginal')),
                      ),
                      TextButton(
                        onPressed: () {
                          previousScope = _request();
                          group = null;
                          selection = widget.initial.selection;
                          chosen.clear();
                          query.text = widget.initial.query;
                          _queue(immediate: true);
                        },
                        child: Text(tr(context, 'deepGlobal')),
                      ),
                    ],
                    if (previousScope case final previous?)
                      OutlinedButton(
                        onPressed: () {
                          previousScope = null;
                          group = previous.groupId;
                          selection = previous.selection;
                          chosen
                            ..clear()
                            ..addEntries(
                              previous.facets.entries.map(
                                (entry) =>
                                    MapEntry(entry.key, Set.of(entry.value)),
                              ),
                            );
                          query.text = previous.query;
                          _queue(immediate: true);
                        },
                        child: Text(tr(context, 'deepBackToGroup')),
                      ),
                    OutlinedButton(
                      onPressed: _filter,
                      child: Text(tr(context, 'selectionTitle')),
                    ),
                    for (final entry in options.entries)
                      if (entry.value.hasMore || entry.value.options.length > 1)
                        OutlinedButton(
                          onPressed: () => _choose(entry.key),
                          child: Text(_title(entry.key)),
                        ),
                    for (final entry in chosen.entries)
                      if (entry.value.isNotEmpty)
                        InputChip(
                          label: Text(
                            '${_title(entry.key)} (${entry.value.length})',
                          ),
                          onDeleted: () {
                            chosen.remove(entry.key);
                            _queue(immediate: true);
                          },
                        ),
                    if (chosen.isNotEmpty || selection.active)
                      TextButton(
                        onPressed: () {
                          selection = ProductSelectionFilter.none;
                          chosen.clear();
                          _queue(immediate: true);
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
                if (loading && products.isEmpty && showSkeleton)
                  const ProductSearchSkeleton(),
                if (loading && products.isNotEmpty)
                  const LinearProgressIndicator(),
                if (failure != null) Text(tr(context, failure!)),
                if (!loading && failure == null && products.isEmpty)
                  Text(tr(context, 'selectionNoResults')),
              ],
            ),
          );
        }
        if (index > products.length) {
          return next == null
              ? const SizedBox.shrink()
              : TextButton(
                  onPressed: loading
                      ? null
                      : () {
                          setState(() => loading = true);
                          _load(generation, append: true);
                        },
                  child: Text(tr(context, 'm53SearchMore')),
                );
        }
        final product = products[index - 1];
        return ListTile(
          title: Text(widget.label(product)),
          onTap: () => Navigator.pop(context, product),
        );
      },
    ),
  );
}
