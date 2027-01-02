import 'dart:async';
import '../../product_photos/presentation/product_photo_view.dart';
import '../../../data/database/schema.dart';
import 'expiry_handling_screen.dart';
import '../../settings/application/settings_service.dart';
import '../../settings/domain/store_profile.dart';
import '../../management/domain/management_role.dart';
import '../../../core/money/money_field.dart';
import '../../../core/domain/value_types.dart' show EntityId;
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../app/skybee_colors.dart';
import '../../../core/presentation/load_failure.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/managed_text_field.dart';
import 'inventory_provider.dart';
import 'master_list.dart';
import 'shelves_screen.dart';
import 'promotions_screen.dart';
import 'product_form.dart';
import 'product_detail_screen.dart';
import 'product_groups_screen.dart';
import '../domain/inventory_models.dart';
import '../domain/warehouse_filter.dart';
import '../../archive/application/archive_purge_service.dart';
import '../../archive/presentation/archive_selection_screen.dart';
import 'relation_field.dart';
import 'receipt_drafts_screen.dart';
import 'stocktake_screen.dart';
import '../../barcode/domain/barcode_camera.dart';
import '../../barcode/presentation/barcode_scanner_screen.dart';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../catalog/presentation/live_product_overlay.dart';
import '../../catalog/presentation/product_selection_dialog.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../catalog/domain/deep_search.dart';
import '../../catalog/presentation/warehouse_catalog_picker.dart';
import '../application/warehouse_deep_search.dart';
import '../../catalog_transfer/presentation/catalog_transfer_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int tab = 0;
  StoreProfileValues? _profile;
  bool _expiry = false;
  late final StreamSubscription<int> _inventoryChanges;
  late final StreamSubscription<Object?> _replacements;

  bool _allows(StoreProfileFeature feature) =>
      _profile?.allows(feature) ?? true;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppServices>();
    if (app.database.schemaVersion >= 59) _loadProfile(app);
    _inventoryChanges = app.database.inventoryChanges.listen(
      (_) => _loadExpiry(app),
    );
    _replacements = app.database.replacements.listen((_) {
      _loadProfile(app);
      _loadExpiry(app);
    });
    _loadExpiry(app);
  }

  Future<void> _loadExpiry(AppServices app) async {
    try {
      final available =
          app.database.schemaVersion >= Schema.expiryHandlingVersion &&
          await app.inventory.expiryTrackingVisible();
      if (mounted && _expiry != available) setState(() => _expiry = available);
    } on Object {
      if (mounted && _expiry) setState(() => _expiry = false);
    }
  }

  @override
  void dispose() {
    _inventoryChanges.cancel();
    _replacements.cancel();
    super.dispose();
  }

  Future<void> _loadProfile(AppServices app) async {
    try {
      final profile = await app.settings.storeProfile();
      if (mounted) setState(() => _profile = profile.values);
    } on Object {
      // Legacy permissions still govern the underlying warehouse operations.
    }
  }

  Future<void> camera() async {
    final services = context.read<AppServices>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BarcodeScannerScreen(
          inventory: true,
          lookup: (code, requireIntent) async {
            final product = await services.inventory.lookupCode(code);
            if (product == null) {
              return const BarcodeFeedback('productNotFound', unknown: true);
            }
            requireIntent();
            if (!mounted) return const BarcodeFeedback('m3OperationFailed');
            await Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => ProductDetailScreen(id: product.id),
              ),
            );
            return const BarcodeFeedback(
              'm53CameraProductOpened',
              success: true,
            );
          },
          registerUnknown: (code) async {
            if (!mounted) return;
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => ProductForm(initialBarcode: code),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            key: const ValueKey('inventory-camera'),
            tooltip: tr(context, 'm53CameraScan'),
            onPressed: camera,
            icon: const Icon(Icons.qr_code_scanner),
          ),
          PopupMenuButton<String>(
            key: const ValueKey('inventory-more'),
            tooltip: tr(context, 'm56More'),
            onSelected: (value) => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => switch (value) {
                  'stocktakes' => const StocktakesScreen(),
                  'expiry' => const ExpiryHandlingScreen(),
                  'catalogTransfer' => const CatalogTransferScreen(),
                  _ => const ReceiptDraftsScreen(),
                },
              ),
            ),
            itemBuilder: (context) => [
              if (_expiry)
                PopupMenuItem(
                  key: const ValueKey('inventory-expiry-handling'),
                  value: 'expiry',
                  child: Text(tr(context, 'm574Handling')),
                ),
              if (tab == 0 &&
                  context.read<AppServices>().management.lastRole ==
                      ManagementRole.owner &&
                  context.read<AppServices>().database.schemaVersion >= 65)
                PopupMenuItem(
                  key: const ValueKey('inventory-catalog-transfer'),
                  value: 'catalogTransfer',
                  child: Text(tr(context, 'm59CatalogTransfer')),
                ),
              if (_allows(StoreProfileFeature.advancedStocktake))
                PopupMenuItem(
                  key: const ValueKey('inventory-stocktakes'),
                  value: 'stocktakes',
                  child: Text(tr(context, 'm53Stocktakes')),
                ),
              PopupMenuItem(
                key: const ValueKey('inventory-receipt-drafts'),
                value: 'receipts',
                child: Text(tr(context, 'm53ReceiptDrafts')),
              ),
            ],
          ),
          const LanguageButton(),
        ],
        toolbarHeight: MediaQuery.textScalerOf(context).scale(34) + 32,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${tr(context, 'management')} · ${tr(context, 'm56LocalWarehouse')}',
              style: Theme.of(context).textTheme.labelMedium,
              overflow: TextOverflow.ellipsis,
            ),
            Text(tr(context, 'inventory'), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in [
                        (0, tr(context, 'products')),
                        if (context
                                .read<AppServices>()
                                .database
                                .schemaVersion >=
                            58)
                          (5, tr(context, 'm581ByGroup')),
                        if (_allows(StoreProfileFeature.categories) || tab == 1)
                          (1, tr(context, 'categories')),
                        if (_allows(StoreProfileFeature.suppliers) || tab == 2)
                          (2, tr(context, 'suppliers')),
                        if (_allows(StoreProfileFeature.shelves) || tab == 3)
                          (3, tr(context, 'm56ShelfTab')),
                        if (_allows(StoreProfileFeature.promotions) || tab == 4)
                          (4, tr(context, 'm56PromoTab')),
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: tab == entry.$1
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.secondaryContainer
                                  : null,
                              side: tab == entry.$1
                                  ? BorderSide(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    )
                                  : null,
                            ),
                            onPressed: () => setState(() => tab = entry.$1),
                            child: Semantics(
                              selected: tab == entry.$1,
                              child: Text(entry.$2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: switch (tab) {
            0 || 5 => ChangeNotifierProvider(
              create: (_) =>
                  InventoryProvider(context.read<AppServices>().inventory)
                    ..refresh(),
              child: _Products(grouped: tab == 5),
            ),
            1 => const MasterList(
              key: ValueKey('category'),
              kind: MasterKind.category,
            ),
            2 => const MasterList(
              key: ValueKey('supplier'),
              kind: MasterKind.supplier,
            ),
            3 => const ShelvesScreen(),
            _ => const PromotionsScreen(),
          },
        ),
      ),
    ),
  );
}

/// Master taps open a separate filtered route with its own bounded page owner.
class InventoryBrowseScreen extends StatelessWidget {
  const InventoryBrowseScreen({
    super.key,
    this.category,
    this.supplier,
    this.shelf,
  });
  final MasterRecord? category, supplier, shelf;
  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'products')),
        actions: const [LanguageButton()],
      ),
      body: SafeArea(
        child: ChangeNotifierProvider(
          create: (_) => InventoryProvider(
            context.read<AppServices>().inventory,
            category: category,
            supplier: supplier,
            shelf: shelf,
          )..refresh(),
          child: const _Products(),
        ),
      ),
    ),
  );
}

class _Products extends StatefulWidget {
  const _Products({this.grouped = false});

  final bool grouped;
  @override
  State<_Products> createState() => _ProductsState();
}

class _ProductsState extends State<_Products> with WidgetsBindingObserver {
  final _searchFocus = FocusNode();
  late final _searchInput = TextEditingController(
    text: context.read<InventoryProvider>().paging.filter.rawQuery,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchFocus.dispose();
    _searchInput.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<InventoryProvider>().refresh();
    }
  }

  @override
  void didHaveMemoryPressure() {
    if (mounted) {
      context
          .read<InventoryProvider>()
          .suggestionSchedule
          .performance
          .pressure();
    }
  }

  Future<void> _openProduct(InventoryProduct product) async {
    _searchFocus.unfocus();
    final state = context.read<InventoryProvider>();
    state.dismissSearch();
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(id: product.id),
      ),
    );
    if (mounted) await state.refresh();
  }

  Future<void> _deepSearch(InventoryProvider state, {EntityId? group}) async {
    final raw = _searchInput.text.trim();
    if (raw.isEmpty && group == null) return;
    _searchFocus.unfocus();
    state.dismissSearch();
    final scope = state.paging.filter;
    final service = state.service;
    final currency = await service.warehouseCurrency();
    if (!mounted) return;
    final selected = await Navigator.push<InventoryProduct>(
      context,
      MaterialPageRoute(
        builder: (_) => WarehouseCatalogPicker<InventoryProduct>(
          initial: DeepSearchRequest(query: raw, selection: scope.selection),
          group: group,
          currency: currency,
          label: (product) => product.displayName,
          exact: service.lookupCode,
          load: (request, after) async {
            final page = await service.deepPage(
              request,
              scope,
              after: after as LocalWarehouseCursor?,
            );
            return (products: page.items, next: page.nextCursor);
          },
          facet: (request, facet, prefix, after) =>
              service.deepFacet(request, scope, facet, prefix, after: after),
          guardedFacet: (request, facet, prefix, after, current) =>
              service.deepFacet(
                request,
                scope,
                facet,
                prefix,
                after: after,
                requireCurrent: current,
              ),
          automaticFacets: (request, current) =>
              service.deepAutomaticFacets(request, scope, current),
        ),
      ),
    );
    if (selected != null && mounted) await _openProduct(selected);
  }

  Future<void> _selection(InventoryProvider state) async {
    _searchFocus.unfocus();
    state.dismissSearch();
    final currency = await state.service.warehouseCurrency();
    if (!mounted) return;
    final chosen = await showProductSelectionDialog(
      context,
      unitUse: state.service.database.schemaVersion >= 68
          ? UnitSelectionUse.purchase
          : null,
      current: state.paging.filter.selection,
      currency: currency,
    );
    if (mounted && chosen != null) await state.select(chosen);
  }

  @override
  Widget build(BuildContext context) => Consumer<InventoryProvider>(
    builder: (context, state, _) {
      final paging = state.paging;
      final scope = paging.filter;
      final visibleArchive = [
        if (scope.isDeleted)
          for (final item in paging.items) (id: item.id, name: item.name),
      ];
      final theme = Theme.of(context);
      final stockFilter = DropdownButtonFormField<WarehouseStockFilter>(
        key: ValueKey(paging.filter.stock),
        initialValue: paging.filter.stock,
        isExpanded: true,
        itemHeight: null,
        decoration: InputDecoration(
          labelText: tr(context, 'm53WarehouseStockFilter'),
        ),
        items: [
          for (final value in WarehouseStockFilter.values)
            if (state.expiryVisible ||
                !value.needsExpiry ||
                value == scope.stock)
              DropdownMenuItem(
                value: value,
                child: Text(
                  tr(context, switch (value) {
                    WarehouseStockFilter.all => 'm53WarehouseAll',
                    WarehouseStockFilter.expired => 'm53WarehouseExpired',
                    WarehouseStockFilter.empty => 'm53WarehouseEmpty',
                    WarehouseStockFilter.low => 'm56StockLow',
                    WarehouseStockFilter.approachingExpiry => 'm574Upcoming',
                    WarehouseStockFilter.untracked => 'm52Untracked',
                  }),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
        ],
        onChanged: (v) {
          if (v != null) state.stock(v);
        },
      );
      final sortFilter = Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<WarehouseSort>(
              key: ValueKey(paging.filter.sort),
              initialValue: paging.filter.sort,
              isExpanded: true,
              itemHeight: null,
              decoration: InputDecoration(
                labelText: tr(context, 'm54WarehouseSort'),
              ),
              items: [
                for (final sort in WarehouseSort.values)
                  DropdownMenuItem(
                    value: sort,
                    child: Text(
                      tr(context, switch (sort) {
                        WarehouseSort.stockPriority =>
                          'm54WarehouseStockPriority',
                        WarehouseSort.name => 'name',
                        WarehouseSort.modified => 'm54WarehouseModified',
                        WarehouseSort.popularity => 'm54WarehousePopularity',
                      }),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (sort) {
                if (sort != null) state.sort(sort);
              },
            ),
          ),
          if (paging.filter.sort != WarehouseSort.stockPriority)
            IconButton(
              key: const ValueKey('warehouse-sort-direction'),
              tooltip: tr(
                context,
                paging.filter.descending
                    ? 'm54SortDescending'
                    : 'm54SortAscending',
              ),
              onPressed: state.reverseSort,
              icon: Icon(
                paging.filter.descending
                    ? Icons.arrow_downward
                    : Icons.arrow_upward,
              ),
            ),
        ],
      );
      // The controls share the scroll viewport with the catalog and keep
      // the bottom action reachable when the keyboard or large text is active.
      final controls = Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LiveProductOverlay(
              focus: _searchFocus,
              session: state.liveQuery,
              active: state.liveQuery.trim().isNotEmpty,
              loading: state.suggestionsLoading,
              panel: state.suggestions.isEmpty || state.suggestionError != null
                  ? ListTile(
                      title: Text(
                        tr(
                          context,
                          state.suggestionError ?? 'selectionNoResults',
                        ),
                      ),
                    )
                  : ListView(
                      primary: false,
                      shrinkWrap: true,
                      children: [
                        if (state.service.database.schemaVersion >= 60)
                          TextButton(
                            onPressed: () => _deepSearch(state),
                            child: Text(tr(context, 'deepSeeAll')),
                          ),
                        for (final product in state.suggestions)
                          ListTile(
                            key: ValueKey(
                              'warehouse-suggestion-${product.id.value}',
                            ),
                            title: highlightedProductName(
                              context,
                              product.displayName,
                              state.liveQuery,
                            ),
                            subtitle: product.row['search_relevance'] == 8
                                ? Text(tr(context, 'm58SimilarWords'))
                                : null,
                            trailing:
                                product.groupWithAlternatives == null ||
                                    paging.filter.isDeleted ||
                                    paging.filter.stock !=
                                        WarehouseStockFilter.all ||
                                    paging.filter.supplierId != null ||
                                    paging.filter.categoryId != null ||
                                    paging.filter.shelfId != null
                                ? null
                                : IconButton(
                                    tooltip: tr(context, 'deepLayers'),
                                    icon: const Icon(Icons.layers_outlined),
                                    onPressed: () => _deepSearch(
                                      state,
                                      group: product.groupWithAlternatives,
                                    ),
                                  ),
                            onTap: () => _openProduct(product),
                          ),
                      ],
                    ),
              anchor: ManagedTextField(
                controller: _searchInput,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                retainFocusOnSubmit: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'm58SearchProducts'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: tr(context, 'm58SearchProducts'),
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () {
                      _searchFocus.unfocus();
                      state.submitSearch(_searchInput.text);
                    },
                  ),
                ),
                onChanged: state.search,
                onSubmitted: (value) {
                  _searchFocus.unfocus();
                  state.submitSearch(value);
                },
              ),
            ),
            if (state.service.database.schemaVersion >= 56) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.filter_alt_outlined),
                    label: Text(tr(context, 'selectionTitle')),
                    onPressed: () => _selection(state),
                  ),
                  if (scope.selection.active)
                    InputChip(
                      label: Text(tr(context, 'selectionActive')),
                      onDeleted: () =>
                          state.select(ProductSelectionFilter.none),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 308 ||
                    MediaQuery.textScalerOf(context).scale(16) > 22) {
                  return Column(
                    children: [
                      stockFilter,
                      const SizedBox(height: 10),
                      sortFilter,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: stockFilter),
                    const SizedBox(width: 10),
                    Expanded(child: sortFilter),
                  ],
                );
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(tr(context, 'showArchived')),
              value: paging.filter.isDeleted,
              onChanged: (value) {
                if (value == null) return;
                FocusManager.instance.primaryFocus?.unfocus();
                state.filter(paging.filter.rawQuery, value);
              },
            ),
            if (scope.isDeleted && !paging.isLoading)
              ArchiveSelectionButton(
                service: context.read<AppServices>().archivePurge,
                kind: ArchivePurgeKind.product,
                rows: visibleArchive,
                scopeIsCurrent: () =>
                    mounted &&
                    paging.filter == scope &&
                    archiveIdsMatch(
                      visibleArchive,
                      paging.items.map((item) => item.id),
                    ),
                reload: state.refresh,
              ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(tr(context, 'm53WarehouseRelations')),
              subtitle:
                  (state.selectedCategory != null ||
                      state.selectedShelf != null ||
                      state.selectedSupplier != null)
                  ? Text(
                      [
                        state.selectedCategory?.name,
                        state.selectedShelf?.name,
                        state.selectedSupplier?.name,
                      ].nonNulls.join(' · '),
                    )
                  : null,
              children: [
                for (final entry in [
                  (MasterKind.category, state.selectedCategory),
                  (MasterKind.shelf, state.selectedShelf),
                  (MasterKind.supplier, state.selectedSupplier),
                ])
                  RelationField(
                    kind: entry.$1,
                    value: entry.$2,
                    onChanged: (v) => state.relation(entry.$1, v),
                  ),
                Text(tr(context, 'm53MasterSupplierHelp')),
              ],
            ),
          ],
        ),
      );
      if (widget.grouped) {
        return ProductGroupList(filter: scope, header: controls);
      }
      final items = paging.items;
      final filtered =
          scope.rawQuery.isNotEmpty ||
          scope.selection.active ||
          scope.stock != WarehouseStockFilter.all ||
          scope.categoryId != null ||
          scope.shelfId != null ||
          scope.supplierId != null;
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: controls),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          tr(context, 'm56CatalogHeading'),
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr(context, 'reload'),
                      onPressed: state.refresh,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
            ),
            if (paging.isLoading)
              SliverToBoxAdapter(
                child: items.isEmpty
                    ? const ProductSearchSkeleton()
                    : LinearProgressIndicator(
                        semanticsLabel: tr(context, 'loading'),
                      ),
              ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  if (index == items.length) {
                    return TextButton(
                      onPressed: paging.isLoading ? null : paging.loadMore,
                      child: Text(tr(context, 'loadMore')),
                    );
                  }
                  final InventoryProduct product = items[index];
                  final roles = SkyBeeColors.of(context);
                  final warnings = [
                    if (product.referenceExpired)
                      (
                        tr(context, 'm53WarehouseReferenceExpired'),
                        roles.warning.ink,
                      ),
                    if (product.lowStock)
                      (tr(context, 'lowStock'), roles.warning.ink),
                    if (product.expired > 0 &&
                        (state.expiryVisible || product.saleable == 0))
                      (
                        AppLocalizations.of(
                          context,
                        )!.expiredUnits(product.expired),
                        roles.danger.ink,
                      ),
                    if (state.expiryVisible && product.undated > 0)
                      (tr(context, 'dateNotRecorded'), roles.information.ink),
                    if (state.expiryVisible && product.nearExpiry > 0)
                      (tr(context, 'expiringSoon'), roles.warning.ink),
                  ];
                  final attrs = product.attributes;
                  final size = attrs.sizeMilli == null
                      ? null
                      : '${attrs.sizeText(Localizations.localeOf(context).languageCode)} ${attrs.unit}';
                  final stock = product.stockTracked
                      ? '${tr(context, 'm56Saleable')} ${product.saleable} ${product.baseUnit}'
                      : tr(context, 'warehouseStockUntracked');
                  return Card(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      title: ProductPhotoTitle(
                        product.id.value,
                        child: Text(
                          product.displayName,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      subtitle: Text.rich(
                        TextSpan(
                          text: [
                            ?size,
                            operationalMoneyLabel(context, product.priceMinor),
                            stock,
                            if (product.isDeleted) tr(context, 'archive'),
                          ].join(' · '),
                          children: [
                            for (final (index, (label, color))
                                in warnings.indexed) ...[
                              TextSpan(text: index == 0 ? '\n' : ' · '),
                              TextSpan(
                                text: label,
                                style: TextStyle(color: color),
                              ),
                            ],
                          ],
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openProduct(product),
                    ),
                  );
                },
                childCount:
                    items.length +
                    (paging.hasMore && !paging.isLoading && paging.error == null
                        ? 1
                        : 0),
              ),
            ),
            if (paging.error case final error?)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LoadFailure(
                    message: message(context, error),
                    onAction: paging.loadMore,
                  ),
                ),
              ),
            if (items.isEmpty && !paging.isLoading && paging.error == null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    tr(
                      context,
                      filtered
                          ? 'selectionNoResults'
                          : scope.isDeleted
                          ? 'warehouseNoArchivedProducts'
                          : 'noProductsYet',
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: BottomActionBar(
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute<bool>(builder: (_) => const ProductForm()),
                );
                await state.refresh();
              },
              icon: const Icon(Icons.add),
              label: Text(tr(context, 'addProduct')),
            ),
          ),
        ),
      );
    },
  );
}
