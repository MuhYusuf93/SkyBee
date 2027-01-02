import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../app/skybee_colors.dart';
import '../../../app/theme.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../core/pagination/page.dart';
import '../../../core/presentation/load_failure.dart';
import '../../../l10n/localization.dart';
import '../../management/domain/management_role.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/management_session_provider.dart';
import '../application/inventory_service.dart';
import '../domain/expiry_handling.dart';
import '../domain/stock_input.dart';
import 'product_detail_screen.dart';
import '../../suppliers/presentation/supplier_returns_screen.dart';
import 'whole_quantity_formatter.dart';

/// Route-local selection belongs to the current page. The service owns all
/// quantities, visibility, permissions and the stock transaction.
class ExpiryHandlingScreen extends StatefulWidget {
  const ExpiryHandlingScreen({super.key});

  @override
  State<ExpiryHandlingScreen> createState() => _ExpiryHandlingScreenState();
}

class _ExpiryHandlingScreenState extends State<ExpiryHandlingScreen>
    with WidgetsBindingObserver {
  late final app = context.read<AppServices>();
  final selection = <EntityId>{};
  final search = TextEditingController();
  final historyCursors = <ExpiryHistoryCursor?>[null];
  final lotCursors = <ExpiryBatchCursor?>[null];
  late final StreamSubscription<int> changes;
  late final StreamSubscription<Object?> replacements;
  Timer? debounce, calendar;
  String query = '';
  String? error;
  int tab = 0, generation = 0;
  bool busy = true;
  bool reviewOpen = false;
  ExpiryLotsPage? lots;
  ExpiryTotals? totals;
  Page<ExpiryHistoryEntry, ExpiryHistoryCursor>? history;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    changes = app.database.inventoryChanges.listen((_) => _refresh());
    replacements = app.database.replacements.listen((_) => _refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    changes.cancel();
    replacements.cancel();
    debounce?.cancel();
    calendar?.cancel();
    search.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    lotCursors
      ..clear()
      ..add(null);
    historyCursors
      ..clear()
      ..add(null);
    _load();
  }

  Future<void> _load() async {
    final request = ++generation;
    setState(() {
      busy = true;
      error = null;
      selection.clear();
    });
    try {
      if (tab == 2) {
        final result = await app.inventory.expiryHistory(
          after: historyCursors.last,
        );
        if (!mounted || request != generation) return;
        setState(() => history = result);
      } else {
        final result = await app.inventory.expiryLots(
          ExpiryWorklist.values[tab],
          query: query,
          after: lotCursors.last,
        );
        if (!mounted || request != generation) return;
        setState(() {
          lots = result;
          totals = result.totals ?? totals;
        });
        calendar?.cancel();
        final clock = app.management.clock;
        final nextDay = clock.dayStart(
          clock.today(result.zone),
          result.zone,
          nextDay: true,
        );
        calendar = Timer(
          Duration(
            milliseconds: nextDay.milliseconds - clock.milliseconds + 25,
          ),
          _refresh,
        );
      }
    } catch (failure) {
      if (!mounted || request != generation) return;
      setState(() => error = safeError(failure));
    } finally {
      if (mounted && request == generation) setState(() => busy = false);
    }
  }

  Future<void> _openReview() async {
    if (busy || selection.isEmpty || reviewOpen) return;
    setState(() => reviewOpen = true);
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _ExpiryReviewScreen(batches: selection.toList()),
      ),
    );
    if (!mounted) return;
    setState(() => reviewOpen = false);
    if (saved == true) {
      _refresh();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'm574RemovalSaved'))));
    }
  }

  void _queryChanged(String value) {
    debounce?.cancel();
    generation++;
    setState(() {
      busy = true;
      selection.clear();
    });
    debounce = Timer(const Duration(milliseconds: 280), () {
      query = value.trim();
      _refresh();
    });
  }

  String _time(int instant, String zone) =>
      app.management.clock.displayTime(instant, zone);

  @override
  Widget build(BuildContext context) {
    final owner = context.select<ManagementSessionProvider, bool>(
      (session) => session.service.role == ManagementRole.owner,
    );
    final rows = lots?.page.items ?? const <ExpiryLot>[];
    final selectable = <EntityId>[
      for (final lot in rows)
        if (lot.selectable) lot.id!,
    ];
    final valid = !busy && error == null;
    final cursors = tab == 2 ? historyCursors : lotCursors;
    final hasNext = tab == 2
        ? history?.hasMore == true
        : lots?.page.hasMore == true;
    return ManagementGate(
      capability: ManagementCapability.inventory,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'm574Handling')),
          actions: [
            IconButton(
              tooltip: tr(context, 'reloadDetails'),
              onPressed: busy ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        bottomNavigationBar: tab != 0 || selection.isEmpty
            ? null
            : SafeArea(
                minimum: const EdgeInsets.all(12),
                child: FilledButton(
                  onPressed: valid && !reviewOpen ? _openReview : null,
                  child: Text(
                    '${tr(context, 'm574RemoveStock')} (${selection.length})',
                  ),
                ),
              ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final (index, label) in [
                    'm574Expired',
                    'm574Upcoming',
                    'm574History',
                  ].indexed)
                    ChoiceChip(
                      label: Text(tr(context, label)),
                      selected: tab == index,
                      onSelected: (_) {
                        if (tab == index) return;
                        debounce?.cancel();
                        query = search.text.trim();
                        setState(() {
                          tab = index;
                          lots = null;
                          totals = null;
                        });
                        _refresh();
                      },
                    ),
                ],
              ),
              if (tab != 2) ...[
                const SizedBox(height: 12),
                ManagedTextField(
                  controller: search,
                  onChanged: _queryChanged,
                  decoration: InputDecoration(
                    labelText: tr(context, 'm574Search'),
                    prefixIcon: const Icon(Icons.search),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (busy)
                LinearProgressIndicator(semanticsLabel: tr(context, 'loading')),
              if (error case final failure?)
                LoadFailure(
                  message: message(context, failure),
                  onAction: failure == 'm574TrackingDisabled'
                      ? null
                      : failure == 'stockChangedRetryWithCurrentData'
                      ? _refresh
                      : _load,
                ),
              if (valid && tab != 2) ...[
                if (totals case final scope?) ...[
                  if (scope.batches > 0)
                    Text(
                      '${tr(context, 'm574Batches')}: ${scope.batches} · '
                      '${tr(context, 'products')}: ${scope.products}',
                    ),
                  if (scope.knownMicros case final known?
                      when owner && scope.batches > 0)
                    _ExpiryValue(
                      total: known,
                      currency: lots!.currency,
                      anyKnown: scope.products > scope.unknownProducts,
                      anyUnknown: scope.unknownProducts > 0,
                      label: 'm574EstimatedValue',
                    ),
                ],
                if (tab == 1)
                  Text(
                    '${tr(context, 'm574WarningWindow')}: ${lots!.warningDays}',
                  ),
                if (tab == 0 && selectable.isNotEmpty)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr(context, 'm574SelectPage')),
                    tristate: true,
                    value: selection.isEmpty
                        ? false
                        : selection.length == selectable.length
                        ? true
                        : null,
                    onChanged: (_) => setState(() {
                      if (selection.length == selectable.length) {
                        selection.clear();
                      } else {
                        selection.addAll(selectable);
                      }
                    }),
                  ),
                if (selection.isNotEmpty)
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            '${tr(context, 'm574Selected')}: ${selection.length}',
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(selection.clear),
                        child: Text(tr(context, 'm574ClearSelection')),
                      ),
                    ],
                  ),
                if (rows.isEmpty)
                  Text(
                    tr(
                      context,
                      query.isEmpty
                          ? (tab == 0 ? 'm574NoExpired' : 'm574NoUpcoming')
                          : 'm574NoResults',
                    ),
                  ),
                for (final lot in rows)
                  _lotTile(
                    context,
                    lot,
                    selectable: tab == 0 && lot.selectable,
                    costs: owner,
                  ),
              ],
              if (valid && tab == 2) ...[
                if (history?.items.isEmpty ?? true)
                  Text(tr(context, 'm574NoHistory')),
                for (final item
                    in history?.items ?? const <ExpiryHistoryEntry>[])
                  ListTile(
                    title: Text(item.reason),
                    subtitle: Text(
                      '${_time(item.at, item.zone)} · '
                      '${tr(context, item.actor == 'owner' ? 'm574Owner' : 'm574Warehouse')}\n'
                      '${tr(context, 'm574Batches')}: ${item.batches}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _ExpiryHistoryScreen(entry: item),
                      ),
                    ),
                  ),
              ],
              if (valid && (cursors.length > 1 || hasNext))
                Wrap(
                  spacing: 8,
                  children: [
                    if (cursors.length > 1)
                      OutlinedButton(
                        onPressed: () {
                          cursors.removeLast();
                          _load();
                        },
                        child: Text(tr(context, 'm574PreviousPage')),
                      ),
                    if (hasNext)
                      OutlinedButton(
                        onPressed: () {
                          if (tab == 2) {
                            historyCursors.add(history!.nextCursor);
                          } else {
                            lotCursors.add(lots!.page.nextCursor);
                          }
                          _load();
                        },
                        child: Text(tr(context, 'm5NextPage')),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lotTile(
    BuildContext context,
    ExpiryLot lot, {
    required bool selectable,
    required bool costs,
  }) {
    final colors = SkyBeeColors.of(context);
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LotDetails(
          lot: lot,
          receipt: lot.receivedAt == null
              ? null
              : _time(lot.receivedAt!, lots!.zone),
        ),
        if (costs && lot.showEstimate)
          Text(
            operationalMoneyCostLabel(
              context,
              lot.estimateMicros,
              currency: CurrencyPolicy.forCode(lots!.currency),
            ),
          ),
        SkyBeeStatus(
          label: tab == 0
              ? tr(context, 'm574Expired')
              : '${lot.daysRemaining} ${tr(context, 'm574DaysRemaining')}',
          colors: tab == 0 ? colors.danger : colors.warning,
          icon: tab == 0 ? Icons.error_outline : Icons.schedule,
        ),
      ],
    );
    void detail() => Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailScreen(id: lot.productId)),
    );
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (selectable)
            CheckboxListTile(
              title: Text(lot.name),
              subtitle: details,
              value: selection.contains(lot.id),
              onChanged: (selected) => setState(() {
                if (selected == true) {
                  selection.add(lot.id!);
                } else {
                  selection.remove(lot.id);
                }
              }),
            )
          else
            ListTile(title: Text(lot.name), subtitle: details),
          Wrap(
            alignment: WrapAlignment.end,
            children: [
              TextButton(
                onPressed: detail,
                child: Text(tr(context, 'm574ProductDetail')),
              ),
              if (lot.supplierId case final supplier?)
                TextButton(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SupplierReturnsScreen(supplier: supplier),
                    ),
                  ),
                  child: Text(tr(context, 'm53SupplierReturns')),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String _expiryDate(BuildContext context, CalendarDate date) => DateFormat.yMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).format(DateTime.parse(date.iso));

String _batchLabel(BuildContext context, EntityId batch) =>
    '${tr(context, 'm574Batch')} ${batch.value.substring(0, 8)}';

class _LotDetails extends StatelessWidget {
  const _LotDetails({required this.lot, this.receipt});
  final ExpiryLot lot;
  final String? receipt;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (lot.code.isNotEmpty) Text(lot.code),
      Text(
        [
          if (lot.id case final id?) _batchLabel(context, id),
          _expiryDate(context, lot.expiry),
        ].join(' · '),
      ),
      if (receipt != null) Text(receipt!),
      if (lot.physical case final physical?)
        Text('${tr(context, 'm574Remaining')}: $physical ${lot.unit}')
      else
        Text(tr(context, 'm574ReferenceOnly')),
      if (lot.physical != null && lot.available < lot.physical!)
        Text(
          '${tr(context, 'm574Reserved')}: ${lot.physical! - lot.available} ${lot.unit}',
        ),
    ],
  );
}

class _ExpiryValue extends StatelessWidget {
  const _ExpiryValue({
    required this.total,
    required this.currency,
    required this.anyKnown,
    required this.anyUnknown,
    required this.label,
  });
  final BigInt total;
  final String currency, label;
  final bool anyKnown, anyUnknown;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (anyKnown)
        Text(
          '${tr(context, anyUnknown ? 'm574KnownSubtotal' : label)}: '
          '${moneyCodec(context, currency: CurrencyPolicy.forCode(currency)).formatSignedCost(total, operational: true)}',
        ),
      if (anyUnknown) Text(tr(context, 'm574UnknownValue')),
    ],
  );
}

class _ExpiryReviewScreen extends StatefulWidget {
  const _ExpiryReviewScreen({required this.batches});
  final List<EntityId> batches;

  @override
  State<_ExpiryReviewScreen> createState() => _ExpiryReviewScreenState();
}

class _ExpiryReviewScreenState extends State<_ExpiryReviewScreen> {
  late final app = context.read<AppServices>();
  final quantities = <EntityId, TextEditingController>{};
  final reason = TextEditingController();
  String operationKey = const IdGenerator().next().value;
  String? error;
  ExpiryRemovalReview? review;
  bool busy = true, confirmed = false, changed = false, conflict = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      reason.text = tr(context, 'm574DefaultReason');
      _preview(reset: true);
    });
  }

  @override
  void dispose() {
    for (final controller in quantities.values) {
      controller.dispose();
    }
    reason.dispose();
    super.dispose();
  }

  List<ExpiryRemovalInput> _inputs() => [
    for (final entry in quantities.entries)
      (
        batch: entry.key,
        quantity: parseWholeQuantity(entry.value.text, positive: true),
      ),
  ];

  Future<void> _preview({bool reset = false}) async {
    setState(() {
      busy = true;
      confirmed = false;
      error = null;
    });
    try {
      final next = await app.inventory.reviewExpiryRemoval(
        widget.batches,
        inputs: reset ? null : _inputs(),
      );
      if (!mounted) return;
      for (final line in next.lines) {
        final controller = quantities.putIfAbsent(
          line.lot.id!,
          TextEditingController.new,
        );
        if (reset) controller.text = line.quantity.toString();
      }
      setState(() {
        review = next;
        changed = false;
        conflict = false;
        operationKey = const IdGenerator().next().value;
      });
    } catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _changed() => setState(() {
    changed = true;
    confirmed = false;
    error = null;
  });

  Future<void> _commit() async {
    if (busy || changed || conflict || !confirmed) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await app.inventory.removeExpiredLots(
        _inputs(),
        proof: review!.proof,
        operationKey: operationKey,
        reason: reason.text,
        physicalConfirmed: confirmed,
      );
      if (!mounted) return;
      setState(() => busy = false);
      Navigator.pop(context, true);
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        error = safeError(failure);
        conflict = const {
          'stockChangedRetryWithCurrentData',
          'insufficientBatchQuantity',
          'm54StockReservedForSupplier',
          'm574TrackingDisabled',
        }.contains(error);
        if (conflict) confirmed = false;
        busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final owner = context.select<ManagementSessionProvider, bool>(
      (session) => session.service.role == ManagementRole.owner,
    );
    final lines = review?.lines ?? const <ExpiryRemovalLine>[];
    final known = lines.where((line) => line.valueMicros != null).toList();
    final grouped = <EntityId, int>{};
    for (final line in lines) {
      grouped.update(
        line.lot.productId,
        (qty) => qty + line.quantity,
        ifAbsent: () => line.quantity,
      );
    }
    final reasonOk =
        reason.text.trim().isNotEmpty && reason.text.trim().length <= 300;
    return ManagementGate(
      capability: ManagementCapability.inventory,
      child: PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(title: Text(tr(context, 'm574Review'))),
          bottomNavigationBar: lines.isEmpty
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.all(12),
                  child: FilledButton(
                    style: destructiveButtonStyle(context),
                    onPressed:
                        !busy && !changed && !conflict && confirmed && reasonOk
                        ? _commit
                        : null,
                    child: Text(tr(context, 'm574ConfirmRemoval')),
                  ),
                ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (busy)
                  LinearProgressIndicator(
                    semanticsLabel: tr(context, 'loading'),
                  ),
                if (error case final failure?)
                  LoadFailure(
                    message: message(context, failure),
                    onAction:
                        busy ||
                            failure == 'm574TrackingDisabled' ||
                            (lines.isNotEmpty && !conflict)
                        ? null
                        : () => _preview(reset: true),
                    action: 'reloadDetails',
                  ),
                if (lines.isNotEmpty) ...[
                  Text(tr(context, 'm574NoCash')),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line.lot.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          _LotDetails(lot: line.lot),
                          const SizedBox(height: 8),
                          ManagedTextField(
                            key: ValueKey(line.lot.id),
                            controller: quantities[line.lot.id]!,
                            enabled: !busy && !conflict,
                            inputFormatters: [const WholeQuantityFormatter()],
                            keyboardType: TextInputType.number,
                            onChanged: (_) => _changed(),
                            decoration: InputDecoration(
                              labelText:
                                  '${tr(context, 'm574RemovalQuantity')} (${line.lot.unit})',
                              helperText:
                                  '${tr(context, 'm574Available')}: ${line.lot.available}',
                              errorText: _quantityError(line)
                                  ? tr(context, 'm574QuantityInvalid')
                                  : null,
                            ),
                          ),
                          TextButton(
                            onPressed: busy || conflict
                                ? null
                                : () {
                                    quantities[line.lot.id]!.text = line
                                        .lot
                                        .available
                                        .toString();
                                    _changed();
                                  },
                            child: Text(tr(context, 'm574AllAvailable')),
                          ),
                        ],
                      ),
                    ),
                  if (changed && !conflict)
                    OutlinedButton(
                      onPressed: busy || lines.any(_quantityError)
                          ? null
                          : () => _preview(),
                      child: Text(tr(context, 'm574UpdatePreview')),
                    ),
                  if (!changed && !conflict) ...[
                    Text('${tr(context, 'm574Batches')}: ${lines.length}'),
                    for (final id in grouped.keys)
                      Builder(
                        builder: (context) {
                          final lot = lines
                              .firstWhere((line) => line.lot.productId == id)
                              .lot;
                          return Text(
                            '${lot.name} · ${grouped[id]} ${lot.unit}',
                          );
                        },
                      ),
                    if (owner && review!.costVisible)
                      _ExpiryValue(
                        currency: review!.currency,
                        total: known.fold(
                          BigInt.zero,
                          (value, line) =>
                              value + BigInt.from(line.valueMicros!),
                        ),
                        anyKnown: known.isNotEmpty,
                        anyUnknown: known.length < lines.length,
                        label: 'm574EstimatedReduction',
                      ),
                  ],
                  const SizedBox(height: 12),
                  ManagedTextField(
                    controller: reason,
                    enabled: !busy,
                    maxLines: 2,
                    maxLength: 300,
                    onChanged: (_) => setState(() => confirmed = false),
                    decoration: InputDecoration(
                      labelText: tr(context, 'm574RemovalReasonLabel'),
                      errorText: reasonOk
                          ? null
                          : tr(context, 'm574RemovalReason'),
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: confirmed,
                    title: Text(tr(context, 'm574PhysicalConfirmation')),
                    onChanged: busy || changed || conflict || !reasonOk
                        ? null
                        : (value) => setState(() => confirmed = value == true),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _quantityError(ExpiryRemovalLine line) {
    try {
      return parseWholeQuantity(quantities[line.lot.id]!.text, positive: true) >
          line.lot.available;
    } on Object {
      return true;
    }
  }
}

class _ExpiryHistoryScreen extends StatefulWidget {
  const _ExpiryHistoryScreen({required this.entry});
  final ExpiryHistoryEntry entry;

  @override
  State<_ExpiryHistoryScreen> createState() => _ExpiryHistoryScreenState();
}

class _ExpiryHistoryScreenState extends State<_ExpiryHistoryScreen> {
  late final app = context.read<AppServices>();
  late Future<ExpiryHistoryDetail> detail = _load();

  Future<ExpiryHistoryDetail> _load() => app.inventory.expiryHistoryDetail(
    widget.entry.id,
    collective: widget.entry.collective,
  );

  @override
  Widget build(BuildContext context) => ManagementGate(
    capability: ManagementCapability.inventory,
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm574History'))),
      body: SafeArea(
        child: FutureBuilder<ExpiryHistoryDetail>(
          future: detail,
          builder: (context, state) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(widget.entry.reason),
              Text(
                app.management.clock.displayTime(
                  widget.entry.at,
                  widget.entry.zone,
                ),
              ),
              if (state.connectionState != ConnectionState.done)
                LinearProgressIndicator(semanticsLabel: tr(context, 'loading'))
              else if (state.hasError)
                LoadFailure(
                  message: message(context, safeError(state.error!)),
                  onAction: () => setState(() => detail = _load()),
                )
              else if (state.data case final data?)
                for (final line in data.lines)
                  ListTile(
                    title: Text('${line.name} · ${line.quantity} ${line.unit}'),
                    subtitle: Text(
                      [
                        _batchLabel(context, line.batch),
                        if (line.expiry case final expiry?)
                          _expiryDate(context, expiry),
                        if (data.costVisible &&
                            context.select<ManagementSessionProvider, bool>(
                              (session) =>
                                  session.service.role == ManagementRole.owner,
                            ))
                          operationalMoneyCostLabel(
                            context,
                            line.valueMicros,
                            currency: CurrencyPolicy.forCode(data.currency),
                          ),
                      ].join(' · '),
                    ),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}
