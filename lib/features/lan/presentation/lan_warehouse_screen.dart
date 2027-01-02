import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_codec.dart';
import '../../../l10n/localization.dart';
import '../../barcode/application/native_barcode_camera.dart';
import '../../barcode/domain/barcode_camera.dart';
import '../../inventory/domain/stock_input.dart';
import '../application/lan_transport.dart';
import '../application/lan_warehouse.dart';
import 'wifi_direct_screen.dart';
import '../../catalog/presentation/product_selection_dialog.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../../catalog/application/live_search_schedule.dart';
import '../../catalog/domain/deep_search.dart';
import '../../catalog/presentation/warehouse_catalog_picker.dart';
import '../../catalog/presentation/live_product_overlay.dart';
import '../../settings/presentation/appearance_controller.dart';
import '../../settings/presentation/appearance_screen.dart';
import '../../../core/presentation/screen_privacy.dart';

class LanWarehouseButton extends StatelessWidget {
  const LanWarehouseButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr(context, 'm55Warehouse'),
    icon: const Icon(Icons.lan_outlined),
    onPressed: () {
      if (context.read<AppServices?>()?.lanHost.endpoint != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr(context, 'm55HostActive'))));
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const LanWarehouseScreen()),
      );
    },
  );
}

/// The route owns a single bounded catalog page and an offline receiving draft.
class LanWarehouseScreen extends StatefulWidget {
  const LanWarehouseScreen({super.key, this.onDisconnected, this.workspace});
  final VoidCallback? onDisconnected;
  final LanWarehouse? workspace;

  @override
  State<LanWarehouseScreen> createState() => _LanWarehouseScreenState();
}

class _LanWarehouseScreenState extends State<LanWarehouseScreen>
    with WidgetsBindingObserver {
  late final warehouse = widget.workspace ?? LanWarehouse(lanStorage());
  final query = TextEditingController(), invitation = TextEditingController();
  final _queryFocus = FocusNode();
  final _liveSearch = LiveSearchSchedule();
  Object _querySession = Object();
  DateTime? _liveRetryAfter;
  List<LanJson> _suggestions = const [];
  String? _suggestionError;
  bool _suggestionsLoading = false;
  Timer? poll;
  LanJson? page;
  List<dynamic>? pageStart;
  String? error;
  String activeQuery = '';
  ProductSelectionFilter selection = ProductSelectionFilter.none;
  String? loadedCurrency;
  DateTime? refreshed;
  bool busy = false, loaded = false, online = false, foreground = true;
  bool polling = false;
  int _refreshRequest = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(
      _run(() async {
        await warehouse.load();
        loaded = true;
      }).whenComplete(() {
        if (mounted && warehouse.paired) unawaited(_poll());
      }),
    );
    poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted &&
          foreground &&
          !busy &&
          warehouse.paired &&
          ModalRoute.of(context)?.isCurrent == true) {
        unawaited(_poll());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      _liveSearch.cancel();
      setState(() => online = false);
    } else if (!busy && warehouse.paired) {
      unawaited(_poll());
    }
  }

  @override
  void didHaveMemoryPressure() => _liveSearch.performance.pressure();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    _liveSearch.cancel();
    _queryFocus.dispose();
    unawaited(warehouse.releaseDirect().catchError((Object _) {}));
    query.dispose();
    invitation.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    _refreshRequest++;
    _liveSearch.cancel();
    _queryFocus.unfocus();
    setState(() {
      busy = true;
      error = null;
      _suggestionsLoading = false;
    });
    try {
      await action();
    } catch (e) {
      error = e is AppError || e is FormatException
          ? safeError(e)
          : 'm55Unavailable';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool deepOpen = false;

  Future<void> _deepSearch([EntityId? group]) async {
    final initial = query.text.trim();
    final currency = loadedCurrency;
    if (deepOpen ||
        busy ||
        !online ||
        currency == null ||
        !warehouse.supportsDeepSearch ||
        (initial.isEmpty && group == null)) {
      return;
    }
    _queryFocus.unfocus();
    deepOpen = true;
    try {
      final selected = await Navigator.push<LanJson>(
        context,
        MaterialPageRoute(
          builder: (_) => WarehouseCatalogPicker<LanJson>(
            initial: DeepSearchRequest(query: initial, selection: selection),
            group: group,
            currency: CurrencyPolicy.forCode(currency),
            label: (item) => item['name'] as String,
            exact: warehouse.exactProduct,
            masters: warehouse.filterMasters,
            load: (request, cursor) async {
              final (after, revision) =
                  (cursor as (List<dynamic>, String)?) ?? (null, null);
              final result = await warehouse.deepCatalog(
                request,
                after: after,
                revision: revision,
              );
              return (
                products: (result['products'] as List).cast<LanJson>(),
                next: result['after'] == null
                    ? null
                    : (
                        result['after'] as List<dynamic>,
                        result['revision'] as String,
                      ),
              );
            },
            facet: (request, facet, prefix, after) async {
              final result = await warehouse.deepCatalog(
                request,
                facet: facet,
                prefix: prefix,
                facetAfter: after,
              );
              return CatalogFacetPage(
                [
                  for (final row in (result['options'] as List).cast<LanJson>())
                    CatalogFacetOption(
                      row['id'] as String,
                      row['label'] as String,
                      row['sku_count'] as int,
                      detail: row['detail'] as String?,
                    ),
                ],
                hasMore: result['hasMore'] == true,
                nextCursor: catalogFacetPosition(result['facetAfter']),
              );
            },
          ),
        ),
      );
      if (mounted && selected != null && online) await _edit(product: selected);
    } finally {
      deepOpen = false;
    }
  }

  Future<void> _poll() async {
    if (polling ||
        deepOpen ||
        busy ||
        _liveSearch.busy ||
        _queryFocus.hasFocus) {
      return;
    }
    polling = true;
    final expected = _refreshRequest + 1;
    try {
      await _refresh(after: pageStart);
      if (mounted &&
          expected == _refreshRequest &&
          (error == 'm55Unavailable' || error == 'm55Access')) {
        error = null;
      }
    } catch (e) {
      if (mounted && expected == _refreshRequest) {
        error = e is AppError ? e.message : 'm55Unavailable';
      }
    } finally {
      polling = false;
      if (mounted && expected == _refreshRequest) setState(() {});
    }
  }

  Future<void> _refresh({List<dynamic>? after}) async {
    final request = ++_refreshRequest, search = activeQuery;
    try {
      LanJson next;
      try {
        next = await warehouse.catalog(
          search,
          after: after,
          revision: page?['revision'] as String?,
          filter: selection,
        );
      } on AppError catch (e) {
        if (e.message != 'm53WarehouseChanged' || after == null) rethrow;
        next = await warehouse.catalog(search, filter: selection);
        after = null;
      }
      if (!mounted || request != _refreshRequest) return;
      page = next;
      context.read<AppearanceController?>()?.setStoreZone(
        next['zone'] as String,
      );
      loadedCurrency = next['currency'] as String;
      pageStart = after;
      online = foreground;
      refreshed = DateTime.now();
    } catch (e) {
      if (mounted && request == _refreshRequest) {
        final selectionFailure =
            e is AppError && e.message.startsWith('selection');
        online = selectionFailure ? foreground : false;
        if (selectionFailure) {
          page = null;
          pageStart = null;
        }
      }
      rethrow;
    }
  }

  bool get _liveAvailable =>
      warehouse.supportsAdaptiveSearch &&
      (_liveRetryAfter?.isBefore(DateTime.now()) ?? true);

  void _searchChanged(String value) {
    final filter = selection;
    _liveSearch.cancel();
    setState(() {
      _querySession = Object();
      _suggestions = const [];
      _suggestionError = null;
      _suggestionsLoading = _liveAvailable && value.trim().isNotEmpty;
    });
    if (!_suggestionsLoading) return;
    _liveSearch.request(
      (isCurrent) async {
        if (busy || !_queryFocus.hasFocus) return;
        final watch = Stopwatch()..start();
        try {
          final response = await warehouse.catalog(
            value,
            filter: filter,
            suggestions: true,
          );
          if (!mounted || !isCurrent() || !_queryFocus.hasFocus) return;
          setState(() {
            _suggestions = (response['products'] as List<dynamic>)
                .cast<LanJson>();
            _suggestionsLoading = false;
            if (watch.elapsed > const Duration(milliseconds: 800)) {
              _liveRetryAfter = DateTime.now().add(const Duration(seconds: 20));
            }
          });
        } catch (status) {
          if (!mounted || !isCurrent() || !_queryFocus.hasFocus) return;
          setState(() {
            _suggestionsLoading = false;
            _suggestionError = status is AppError
                ? status.message
                : 'm58SearchLater';
            _liveRetryAfter = DateTime.now().add(const Duration(seconds: 20));
          });
        }
      },
      debounce:
          _liveSearch.performance.debounce + const Duration(milliseconds: 100),
    );
  }

  Future<void> _submitSearch() => _run(() async {
    activeQuery = query.text.trim();
    setState(() {
      _suggestions = const [];
      _suggestionsLoading = false;
      page = null;
      pageStart = null;
    });
    await _refresh();
  });

  Future<void> _pair(String value) async {
    selection = ProductSelectionFilter.none;
    page = null;
    pageStart = null;
    loadedCurrency = null;
    if (mounted) invitation.clear();
    await warehouse.pair(value);
    await _refresh();
  }

  Future<void> _filters() => _run(() async {
    final value = await showProductSelectionDialog(
      context,
      current: selection,
      currency: CurrencyPolicy.forCode(loadedCurrency!),
      loadMasters: warehouse.filterMasters,
      unitUse: warehouse.supportsUnits ? UnitSelectionUse.purchase : null,
    );
    if (!mounted || value == null || value == selection) return;
    setState(() {
      selection = value;
      page = null;
      pageStart = null;
    });
    await _refresh();
  });

  Future<void> _edit({LanJson? product, int? index}) async {
    final lines = warehouse.lines;
    final previous = index == null ? null : lines[index];
    if (previous != null && product != null) {
      if (!await _confirm('m55ReviewHelp', 'm53ReceiptDraftReview') ||
          !mounted) {
        return;
      }
    }
    final currency = previous == null
        ? page!['currency'] as String
        : warehouse.currency!;
    final zone = previous == null ? page!['zone'] as String : warehouse.zone!;
    final replacement = await Navigator.of(context).push<LanJson>(
      MaterialPageRoute(
        builder: (_) => _LineEditor(
          currency: currency,
          product: product,
          previous: previous,
        ),
      ),
    );
    if (replacement == null || !mounted) return;
    await _run(
      () => warehouse.saveLines(
        [
          for (final (i, line) in lines.indexed)
            i == index ? replacement : line,
          if (index == null) replacement,
        ],
        currency: currency,
        zone: zone,
      ),
    );
  }

  Future<bool> _confirm(String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          content: Text(tr(dialog, message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(tr(dialog, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(tr(dialog, action)),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _submit() => _run(() async {
    if (warehouse.operation == null &&
        !await _confirm(
          'm53ReceiptDraftConfirmHelp',
          'm53ReceiptDraftConfirm',
        )) {
      return;
    }
    if (!mounted) return;
    try {
      await warehouse.submit();
    } catch (_) {
      online = false;
      rethrow;
    }
    await _refresh();
  });

  Future<void> _cancelDraft() => _run(() async {
    if (await _confirm('m53ReceiptDraftCancelHelp', 'm53ReceiptDraftCancel') &&
        mounted) {
      await warehouse.saveLines(
        [],
        currency: warehouse.currency!,
        zone: warehouse.zone!,
      );
    }
  });

  Future<void> _forget() => _run(() async {
    final pending = warehouse.operation != null;
    if (!await _confirm(
          pending ? 'm55ReconcileHelp' : 'm55ForgetHelp',
          'm55Forget',
        ) ||
        !mounted) {
      return;
    }
    await warehouse.disconnect(ownerReconciled: pending);
    selection = ProductSelectionFilter.none;
    pageStart = null;
    loadedCurrency = null;
    page = null;
    online = false;
    refreshed = null;
    if (mounted) widget.onDisconnected?.call();
  });

  Future<void> _direct() => _run(() async {
    online = false;
    await warehouse.releaseDirect();
    if (!mounted) return;
    final session = await openWifiDirect(
      context,
      platform: warehouse.platform,
      host: false,
    );
    if (session == null) return;
    var adopted = false;
    try {
      if (!mounted) return;
      await warehouse.selectTransport(session);
      adopted = true;
      if (warehouse.paired) {
        await _refresh();
      } else if (warehouse.configured) {
        await warehouse.retryPair();
        await _refresh();
      }
    } finally {
      if (!adopted) await session.close();
    }
  });

  Future<void> _returnToLan() => _run(() async {
    online = false;
    await warehouse.selectTransport(null);
    if (warehouse.paired && warehouse.address != null) await _refresh();
  });

  Future<void> _address() async {
    final address = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => _AddressEditor(warehouse.address ?? ''),
      ),
    );
    if (address == null || !mounted) return;
    await _run(() async {
      await warehouse.moveAddress(address);
      if (warehouse.paired) await _refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lines = warehouse.lines;
    final pending = warehouse.operation;
    final products = (page?['products'] as List<dynamic>? ?? [])
        .cast<LanJson>();
    final editable = pending == null && !busy;
    final current = {
      if (online &&
          page?['currency'] == warehouse.currency &&
          page?['zone'] == warehouse.zone)
        for (final product in products) product['id']: product,
    };
    return ScreenPrivacy(
      sensitive: !warehouse.paired,
      child: PopScope(
        canPop: loaded && !warehouse.configured && !busy,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'm55Warehouse')),
            actions: [
              if (context.read<AppearanceController?>() != null)
                const AppearanceButton(),
            ],
            automaticallyImplyLeading: !warehouse.configured,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(tr(context, 'm55WarehouseHelp')),
              if (busy) const LinearProgressIndicator(),
              if (error != null) Text(tr(context, error!)),
              if (!loaded && !busy)
                OutlinedButton(
                  onPressed: () => _run(() async {
                    await warehouse.load();
                    loaded = true;
                  }),
                  child: Text(tr(context, 'tryAgain')),
                ),
              if (loaded) ...[
                if (warehouse.directSelected) Text(tr(context, 'm55Direct')),
                if (!warehouse.configured && warehouse.directLinkSelected)
                  Text(tr(context, 'm55DirectNeedsInvitation')),
                OutlinedButton(
                  onPressed: busy ? null : _direct,
                  child: Text(
                    tr(
                      context,
                      warehouse.directSelected
                          ? 'm55DirectReconnect'
                          : 'm55Direct',
                    ),
                  ),
                ),
                if (warehouse.directSelected)
                  OutlinedButton(
                    onPressed: busy ? null : _returnToLan,
                    child: Text(tr(context, 'm55DirectReturnLan')),
                  ),
              ],
              if (loaded && !warehouse.configured) ...[
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final value = await Navigator.of(context)
                              .push<String>(
                                MaterialPageRoute(
                                  builder: (_) => const _PairScanner(),
                                ),
                              );
                          if (value != null && mounted) {
                            await _run(() => _pair(value));
                          }
                        },
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(tr(context, 'm55Scan')),
                ),
                TextField(
                  controller: invitation,
                  enabled: !busy,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: tr(context, 'm55Invite'),
                  ),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => _run(() => _pair(invitation.text)),
                  child: Text(tr(context, 'm55Pair')),
                ),
              ],
              if (warehouse.configured) ...[
                Text(tr(context, online ? 'm55Online' : 'm55Offline')),
                if (refreshed != null)
                  Text(
                    '${tr(context, 'm55Updated')} ${TimeOfDay.fromDateTime(refreshed!).format(context)}',
                  ),
                if (!warehouse.paired)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => _run(() async {
                            await warehouse.retryPair();
                            await _refresh();
                          }),
                    child: Text(tr(context, 'tryAgain')),
                  ),
                if (warehouse.paired) ...[
                  if (pending != null) ...[
                    Text(tr(context, 'm55Checking')),
                    SelectableText(pending),
                  ],
                  if (warehouse.result case final String result)
                    Text(tr(context, result)),
                  if (warehouse.receipt case final String receipt)
                    SelectableText(receipt),
                  const Divider(),
                  Text(
                    tr(context, 'm53ReceiptDraft'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  for (final (index, line) in lines.indexed)
                    ListTile(
                      title: Text(line['name'] as String),
                      subtitle: Text(
                        '${line['count']} ${line['packLabel'] ?? ''}',
                      ),
                      onTap: editable
                          ? () {
                              final item = current[line['id']];
                              final changed =
                                  item != null &&
                                  (item['revision'] != line['revision'] ||
                                      item['stockRevision'] !=
                                          line['stockRevision']);
                              unawaited(
                                _edit(
                                  index: index,
                                  product: changed ? item : null,
                                ),
                              );
                            }
                          : null,
                      trailing: IconButton(
                        tooltip: tr(context, 'm55RemoveLine'),
                        onPressed: editable
                            ? () => _run(
                                () => warehouse.saveLines(
                                  [...lines]..removeAt(index),
                                  currency: warehouse.currency!,
                                  zone: warehouse.zone!,
                                ),
                              )
                            : null,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  FilledButton(
                    onPressed:
                        busy || lines.isEmpty || !online && pending == null
                        ? null
                        : _submit,
                    child: Text(
                      tr(
                        context,
                        pending == null ? 'm53ReceiptDraftConfirm' : 'm55Retry',
                      ),
                    ),
                  ),
                  if (pending == null && lines.isNotEmpty)
                    OutlinedButton(
                      onPressed: busy ? null : _cancelDraft,
                      child: Text(tr(context, 'm53ReceiptDraftCancel')),
                    ),
                  const Divider(),
                  LiveProductOverlay(
                    focus: _queryFocus,
                    session: _querySession,
                    active:
                        !busy &&
                        query.text.trim().isNotEmpty &&
                        (_suggestionsLoading ||
                            _suggestions.isNotEmpty ||
                            _liveAvailable),
                    loading: _suggestionsLoading,
                    panel: _suggestions.isEmpty
                        ? ListTile(
                            title: Text(
                              tr(
                                context,
                                _suggestionError ?? 'selectionNoResults',
                              ),
                            ),
                          )
                        : ListView(
                            primary: false,
                            shrinkWrap: true,
                            children: [
                              for (final product in _suggestions)
                                ListTile(
                                  title: highlightedProductName(
                                    context,
                                    product['name'] as String,
                                    query.text,
                                  ),
                                  trailing:
                                      warehouse.supportsDeepSearch &&
                                          product['group'] is String
                                      ? IconButton(
                                          tooltip: tr(context, 'deepLayers'),
                                          icon: const Icon(
                                            Icons.layers_outlined,
                                          ),
                                          onPressed: () => _deepSearch(
                                            EntityId(
                                              product['group'] as String,
                                            ),
                                          ),
                                        )
                                      : null,
                                  onTap: editable
                                      ? () {
                                          _queryFocus.unfocus();
                                          _edit(product: product);
                                        }
                                      : null,
                                ),
                            ],
                          ),
                    anchor: TextField(
                      controller: query,
                      focusNode: _queryFocus,
                      enabled: !busy,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      onTapOutside: (_) => _queryFocus.unfocus(),
                      decoration: InputDecoration(
                        labelText: tr(context, 'm58SearchProducts'),
                        helperText: _liveAvailable
                            ? null
                            : tr(context, 'm58SearchLater'),
                      ),
                      onChanged: _searchChanged,
                      onSubmitted: (_) => _submitSearch(),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: busy ? null : _submitSearch,
                    child: Text(tr(context, 'm58SearchProducts')),
                  ),
                  if (warehouse.supportsDeepSearch &&
                      query.text.trim().isNotEmpty)
                    TextButton(
                      onPressed: busy || !online ? null : () => _deepSearch(),
                      child: Text(tr(context, 'deepSeeAll')),
                    ),
                  if (busy && page == null && activeQuery.isNotEmpty)
                    const ProductSearchSkeleton(),
                  if (loadedCurrency != null)
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        OutlinedButton.icon(
                          onPressed: busy || !warehouse.supportsSelection
                              ? null
                              : _filters,
                          icon: const Icon(Icons.filter_list),
                          label: Text(tr(context, 'selectionTitle')),
                        ),
                        if (selection.active)
                          InputChip(
                            label: Text(tr(context, 'selectionActive')),
                            deleteButtonTooltipMessage: tr(
                              context,
                              'selectionClear',
                            ),
                            onDeleted: busy
                                ? null
                                : () => _run(() async {
                                    setState(() {
                                      selection = ProductSelectionFilter.none;
                                      page = null;
                                      pageStart = null;
                                    });
                                    await _refresh();
                                  }),
                          ),
                      ],
                    ),
                  if (!busy && page != null && products.isEmpty)
                    Text(tr(context, 'selectionNoResults')),
                  if (loadedCurrency != null && !warehouse.supportsSelection)
                    Text(tr(context, 'selectionUnavailable')),
                  for (final product in products)
                    ListTile(
                      title: Text(product['name'] as String),
                      subtitle: Text(
                        '${product['sku']} · ${tr(context, 'm55FreeStock')} ${product['free']} / ${product['quantity']}',
                      ),
                      trailing: const Icon(Icons.add),
                      onTap: editable ? () => _edit(product: product) : null,
                    ),
                  if (page?['after'] case final List<dynamic> cursor)
                    OutlinedButton(
                      onPressed: busy || !online
                          ? null
                          : () => _run(() => _refresh(after: cursor)),
                      child: Text(tr(context, 'm55Next')),
                    ),
                ],
                const Divider(),
                if (!warehouse.directSelected)
                  OutlinedButton(
                    onPressed: busy ? null : _address,
                    child: Text(
                      '${tr(context, 'm55Address')} · ${warehouse.address ?? '–'}',
                    ),
                  ),
                OutlinedButton(
                  onPressed: busy ? null : _forget,
                  child: Text(tr(context, 'm55Forget')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressEditor extends StatefulWidget {
  const _AddressEditor(this.address);
  final String address;
  @override
  State<_AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<_AddressEditor> {
  late final input = TextEditingController(text: widget.address);
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'm55Address'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: input,
          decoration: InputDecoration(labelText: tr(context, 'm55Address')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, input.text.trim()),
          child: Text(tr(context, 'm55SaveDraft')),
        ),
      ],
    ),
  );
}

class _LineEditor extends StatefulWidget {
  const _LineEditor({required this.currency, this.product, this.previous});
  final String currency;
  final LanJson? product, previous;

  @override
  State<_LineEditor> createState() => _LineEditorState();
}

class _LineEditorState extends State<_LineEditor> {
  late final count = TextEditingController(
    text: widget.previous?['count']?.toString() ?? '1',
  );
  late final expiry = TextEditingController(
    text: widget.previous?['expiry'] as String?,
  );
  bool get expiryAllowed =>
      (widget.product ?? widget.previous)?['expiryAllowed'] != false;
  final cost = TextEditingController();
  late bool free = widget.previous?['confirmedFree'] == true;
  late bool pack = widget.previous?['packSize'] != null;
  late LanJson? unit = widget.previous?['unitId'] != null
      ? {
          'id': widget.previous!['unitId'],
          'label': widget.previous!['packLabel'],
          'factor': widget.previous!['packSize'],
          'revision': widget.previous!['unitRevision'],
        }
      : units
            .where((item) => item['id'] == widget.product?['matchedUnit'])
            .firstOrNull;
  List<LanJson> get units =>
      (widget.product?['units'] as List?)?.cast<LanJson>() ?? const [];
  String keyOf(LanJson unit) => '${unit['id']}:${unit['revision']}';
  late final MoneyCodec codec;
  bool initialized = false;
  String? error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    final currency = CurrencyPolicy.forCode(widget.currency);
    codec = MoneyCodec(
      currency,
      Localizations.localeOf(context).languageCode == 'id' ? 'id_ID' : 'en_US',
    );
    final micros = widget.previous?['costMicros'] as int?;
    if (micros != null) {
      cost.text = codec.format(
        Money(micros ~/ CostAmount.scale, currency.code, currency.scale),
        label: false,
      );
    }
  }

  @override
  void dispose() {
    count.dispose();
    expiry.dispose();
    cost.dispose();
    super.dispose();
  }

  void _save() {
    final source = widget.previous ?? widget.product!;
    try {
      final quantity = parseWholeQuantity(count.text.trim(), positive: true);
      final date = expiry.text.trim().isEmpty
          ? null
          : CalendarDate(expiry.text.trim()).iso;
      final amount = cost.text.trim().isEmpty
          ? null
          : CostAmount.fromMoney(codec.parse(cost.text.trim()));
      if (amount?.micros == 0 && !free) throw const AppError('m55ConfirmFree');
      final stock = StockInput(
        quantity,
        unit: pack || unit != null ? StockInputUnit.pack : StockInputUnit.base,
        packSize:
            unit?['factor'] as int? ??
            (pack ? source['packSize'] as int? : null),
        packLabel:
            unit?['label'] as String? ??
            (pack ? source['packLabel'] as String? : null),
        productUnitId: unit == null ? null : EntityId(unit!['id'] as String),
        productUnitRevision: unit?['revision'] as int?,
      );
      if (amount != null) StockPurchase(stock, amount).totalMicros;
      final baseline = widget.product ?? source;
      Navigator.pop(context, <String, dynamic>{
        for (final key in ['id', 'name', 'revision', 'stockRevision'])
          key: baseline[key],
        'count': quantity,
        'costMicros': amount?.micros,
        'expiry': date,
        'expiryAllowed': expiryAllowed,
        'confirmedFree': free && amount?.micros == 0,
        'packSize': stock.packSize,
        'packLabel': stock.packLabel,
        if (stock.productUnitId != null) ...{
          'unitId': stock.productUnitId!.value,
          'unitRevision': stock.productUnitRevision,
        },
      });
    } catch (e) {
      setState(() => error = safeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.previous ?? widget.product!;
    final current = unit;
    final legacy = widget.product ?? source;
    final hasLegacy =
        legacy['packSize'] != null &&
        legacy['packLabel'] != null &&
        legacy['unitId'] == null;
    final currentKey = current == null
        ? (pack ? 'legacy' : 'base')
        : keyOf(current);
    return Scaffold(
      appBar: AppBar(title: Text(source['name'] as String)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (units.isNotEmpty || current != null)
            DropdownButtonFormField<String>(
              initialValue: currentKey,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr(context, 'm31InputUnit'),
              ),
              items: [
                DropdownMenuItem(
                  value: 'base',
                  child: Text(
                    widget.product?['baseUnit'] as String? ??
                        tr(context, 'm31BaseUnit'),
                  ),
                ),
                if (hasLegacy)
                  DropdownMenuItem(
                    value: 'legacy',
                    child: Text(
                      '${legacy['packLabel']} × ${legacy['packSize']}',
                    ),
                  ),
                for (final option in units)
                  DropdownMenuItem(
                    value: keyOf(option),
                    child: Text('${option['label']} × ${option['factor']}'),
                  ),
                if (current != null &&
                    !units.any((option) => keyOf(option) == currentKey))
                  DropdownMenuItem(
                    value: currentKey,
                    enabled: false,
                    child: Text('${current['label']} × ${current['factor']}'),
                  ),
              ],
              onChanged: (value) => setState(() {
                unit = units
                    .where((option) => keyOf(option) == value)
                    .firstOrNull;
                pack = value == 'legacy';
                cost.clear();
                free = false;
              }),
            )
          else if (hasLegacy)
            CheckboxListTile(
              value: pack,
              title: Text(
                '${tr(context, 'm31PackUnit')} · ${source['packLabel']} × ${source['packSize']}',
              ),
              onChanged: (value) => setState(() {
                pack = value!;
                cost.clear();
                free = false;
              }),
            ),
          TextField(
            controller: count,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: tr(context, 'm55Quantity')),
          ),
          TextField(
            controller: cost,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText:
                  '${tr(context, 'm55Cost')} (${current?['label'] ?? widget.currency})',
            ),
          ),
          CheckboxListTile(
            value: free,
            onChanged: (value) => setState(() => free = value!),
            title: Text(tr(context, 'm55ConfirmFree')),
          ),
          if (expiryAllowed)
            TextField(
              controller: expiry,
              decoration: InputDecoration(
                labelText: tr(context, 'expiryDateYyyyMmDdOptional'),
              ),
            ),
          if (error != null) Text(tr(context, error!)),
          FilledButton(
            onPressed: _save,
            child: Text(tr(context, 'm55SaveDraft')),
          ),
        ],
      ),
    );
  }
}

class _PairScanner extends StatefulWidget {
  const _PairScanner();
  @override
  State<_PairScanner> createState() => _PairScannerState();
}

class _PairScannerState extends State<_PairScanner>
    with WidgetsBindingObserver {
  final camera = NativeBarcodeCamera();
  StreamSubscription<BarcodeCameraEvent>? events;
  bool ready = false,
      failed = false,
      active = true,
      attached = false,
      completed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    events = camera.events.listen((event) async {
      if (!mounted || !active || completed) return;
      if (event is BarcodeDecoded) {
        final value = event.value;
        if (value.format == 'QR_CODE' && value.text.startsWith('SKYBEE1|')) {
          completed = true;
          await camera.pause();
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.pop(context, value.text);
          }
        } else {
          try {
            await camera.arm();
          } catch (_) {
            if (mounted) setState(() => failed = true);
          }
        }
      } else {
        setState(() => failed = true);
      }
    });
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    try {
      var state = await camera.probe();
      if (state.available && !state.permission) {
        state = await camera.requestPermission();
      }
      if (mounted) {
        setState(() {
          ready = state.available && state.permission;
          failed = !ready;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> _attach(int id) async {
    try {
      await camera.attach(id);
      attached = true;
      if (mounted && active) await camera.arm();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    if (!attached || completed) return;
    if (active) {
      unawaited(
        camera.arm().catchError((Object _) {
          if (mounted) setState(() => failed = true);
        }),
      );
    } else {
      unawaited(camera.pause());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(events?.cancel());
    unawaited(camera.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'm55Scan'))),
    body: failed
        ? Center(child: Text(tr(context, 'm53CameraUnavailable')))
        : ready
        ? AndroidView(
            viewType: 'kasir_app/barcode_camera',
            onPlatformViewCreated: _attach,
          )
        : const Center(child: CircularProgressIndicator()),
  );
}
