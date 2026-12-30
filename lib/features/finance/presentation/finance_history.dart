part of 'finance_screen.dart';

String _entryLabel(BuildContext context, Map<String, Object?> row) {
  if (row['kind'] != 'opening') return _name(context, row['kind']);
  final role = (row['source_id'] as String).split('/').first;
  return '${tr(context, 'financeOpening')} · ${role.length == 36 ? tr(context, 'financeAccounts') : _name(context, role)}';
}

String _entryDate(BuildContext context, Map<String, Object?> row) => context
    .read<AppServices>()
    .management
    .clock
    .displayTime(row['source_at'] as int, row['time_zone'] as String);

String _manualStatus(Map<String, Object?> row) {
  if (row['reverses'] != null) return 'financeStatusReversal';
  if (row['replaced_by'] != null) return 'financeStatusCorrected';
  if (row['reversed_by'] != null) return 'financeStatusReversed';
  if ((row['metadata_revision'] as int? ?? 0) > 0) {
    return 'financeStatusCorrected';
  }
  return 'financeStatusActive';
}

class _FinanceHistory extends StatefulWidget {
  const _FinanceHistory();

  @override
  State<_FinanceHistory> createState() => _FinanceHistoryState();
}

class _FinanceHistoryState extends State<_FinanceHistory> {
  AppServices get app => context.read<AppServices>();
  FinanceHistoryFilter _filter = const FinanceHistoryFilter();
  late Future<FinancePage> _page = context
      .read<AppServices>()
      .finance
      .journal();
  final _anchors = <FinanceJournalCursor?>[null];
  int? _generation;

  void _go(FinanceJournalCursor? next, int generation, {bool back = false}) {
    if (back) {
      _anchors.removeLast();
    } else {
      _anchors.add(next);
    }
    _generation = generation;
    _retry();
  }

  void _retry() {
    final page = app.finance.journal(
      after: _anchors.last,
      generation: _generation,
      filter: _filter,
    );
    setState(() {
      _page = page;
    });
  }

  void _reset() => setState(() {
    _generation = null;
    _anchors
      ..clear()
      ..add(null);
    _page = app.finance.journal(filter: _filter);
  });

  Future<void> _filters() async {
    final selected = await _open<FinanceHistoryFilter>(
      context,
      _HistoryFilters(_filter),
    );
    if (mounted && selected != null) {
      _filter = selected;
      _reset();
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'financeHistory')),
        actions: [
          if (app.database.schemaVersion >= manualFinanceVersion)
            IconButton(
              tooltip: tr(context, 'financeHistoryFilters'),
              icon: const Icon(Icons.filter_list),
              onPressed: _filters,
            ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: _page,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Center(
                child: CircularProgressIndicator(
                  semanticsLabel: tr(context, 'loading'),
                ),
              );
            }
            if (snapshot.error case final failure?) {
              final stale =
                  failure is AppError && failure.message == 'financeChanged';
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  LoadFailure(
                    message: _error(context, failure),
                    onAction: stale ? _reset : _retry,
                    action: stale ? 'm5Refresh' : 'tryAgain',
                  ),
                ],
              );
            }
            final page = snapshot.requireData;
            final rows = page.entries;
            if (rows.isEmpty && _anchors.length == 1) {
              final filtered =
                  _filter.from != null ||
                  _filter.through != null ||
                  _filter.kind != null ||
                  _filter.category != null ||
                  _filter.account != null ||
                  _filter.actor != null ||
                  _filter.status != null ||
                  _filter.manual != null;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    tr(
                      context,
                      filtered
                          ? 'financeJournalFilteredEmpty'
                          : 'financeEmptyHistory',
                    ),
                  ),
                  if (filtered)
                    TextButton(
                      onPressed: () {
                        _filter = const FinanceHistoryFilter();
                        _reset();
                      },
                      child: Text(tr(context, 'selectionClear')),
                    ),
                ],
              );
            }
            return ListView.builder(
              key: ValueKey(_anchors.last),
              padding: const EdgeInsets.all(16),
              itemCount: rows.length + 1,
              itemBuilder: (context, index) {
                if (index == rows.length) {
                  return Wrap(
                    spacing: 12,
                    children: [
                      if (_anchors.length > 1)
                        OutlinedButton(
                          onPressed: () =>
                              _go(null, page.generation, back: true),
                          child: Text(tr(context, 'financePrevious')),
                        ),
                      if (page.next != null)
                        OutlinedButton(
                          onPressed: () => _go(page.next, page.generation),
                          child: Text(tr(context, 'financeNext')),
                        ),
                    ],
                  );
                }
                final row = rows[index];
                final minor = row['display_minor'] as int?;
                return ListTile(
                  title: Text(_entryLabel(context, row)),
                  subtitle: Text(
                    [
                      _entryDate(context, row),
                      if (row['manual_account'] case final String account)
                        [
                          account,
                          if (row['destination_name']
                              case final String destination)
                            destination,
                        ].join(' → '),
                      if (row['actor'] != null) tr(context, _manualStatus(row)),
                      if (row['category_name'] != null)
                        _categoryLabel(context, row),
                      if (minor != null)
                        _balance(
                          context,
                          BigInt.from(minor) * _microsUnit +
                              BigInt.from(row['display_residual'] as int),
                          CurrencyPolicy.forCode(
                            row['currency_code'] as String,
                          ),
                        ),
                    ].join('\n'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final edited = await _open<bool>(
                      context,
                      _FinanceDetail(row['id'] as String, page.generation),
                    );
                    if (edited == true && mounted) _reset();
                  },
                );
              },
            );
          },
        ),
      ),
    ),
  );
}

class _FinanceDetail extends StatefulWidget {
  const _FinanceDetail(this.id, this.generation);
  final String id;
  final int generation;

  @override
  State<_FinanceDetail> createState() => _FinanceDetailState();
}

class _FinanceDetailState extends State<_FinanceDetail> {
  late var _data = _read(widget.id, widget.generation);

  late final _read = context.read<AppServices>().finance.detail;
  bool _busy = false;
  Object? _failure;

  Future<void> _change(
    Map<String, Object?> original,
    List<Map<String, Object?>> lines,
  ) async {
    final app = context.read<AppServices>();
    final kind = ManualFinanceKind.values.byName(original['kind'] as String);
    final changed = await _open<bool>(
      context,
      ManagementGate(
        child: _ManualFinanceRoute(
          kind: kind,
          options: app.finance.manualOptions(kind),
          summary: app.finance.summary(),
          original: original,
          originalLines: lines,
        ),
      ),
    );
    if (changed == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _reverse(Map<String, Object?> original) async {
    final app = context.read<AppServices>();
    final reason = await _open<String>(context, const _ManualReversalReason());
    if (reason == null ||
        !mounted ||
        !await _authorizeFinance(context) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      final id = original['id'] as String;
      final operation = const IdGenerator().next().value;
      if (_durableFinance(app)) {
        final attempt = ManualFinanceAttempt.reverse(operation, id, reason);
        await app.finance.prepareManualAttempt(
          attempt,
          generation: widget.generation,
        );
        final result = await app.finance.submitManualAttempt(
          operation,
          generation: widget.generation,
          proof: app.management.claimFresh(financePurpose),
        );
        if (!mounted) return;
        await _acknowledgeManual(context, result, widget.generation);
      } else {
        await app.finance.reverseManual(
          id: id,
          operation: operation,
          reason: reason,
          generation: widget.generation,
          proof: app.management.claimFresh(financePurpose),
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _failure = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget? _source(Map<String, Object?> entry) {
    final kind = entry['kind'];
    final source = entry['source_id'] as String;
    final related = entry['related_id'] as String?;
    return switch (kind) {
      'cashCorrection' => _FinanceDetail(related!, widget.generation),
      'sale' => SaleDetailScreen(id: EntityId(source)),
      'saleReversal' => SaleDetailScreen(id: EntityId(related!)),
      'saleReturn' => SaleReturnDetailScreen(id: EntityId(source)),
      'refund' => SaleReturnDetailScreen(id: EntityId(related!)),
      'drawer' => CashDrawerDetailScreen(id: EntityId(related!), owner: true),
      'supplierInvoice' => SupplierInvoiceScreen(id: EntityId(source)),
      'supplierPayment' ||
      'supplierVoid' => SupplierInvoiceScreen(id: EntityId(related!)),
      'supplierCredit' => SupplierCreditScreen(id: EntityId(source)),
      'supplierCreditReversal' ||
      'supplierAllocation' ||
      'supplierRefund' => SupplierCreditScreen(id: EntityId(related!)),
      'payrollAccrual' ||
      'payrollAdjustment' ||
      'payrollPayment' ||
      'payrollPaymentReversal' ||
      'payrollVoid' when related != null => PayrollSlipDetailScreen(
        id: related,
      ),
      'payrollAdvance' when related != null => PayrollAdvanceDetailScreen(
        id: related,
      ),
      'payrollOpening' when related != null =>
        source.contains('/advance/')
            ? PayrollAdvanceDetailScreen(id: related)
            : PayrollSlipDetailScreen(id: related),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final detail = _buildDetail(context);
    return widget.id.startsWith('payroll:')
        ? ScreenPrivacy(child: detail)
        : detail;
  }

  Widget _buildDetail(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeHistory'))),
      body: SafeArea(
        child: FutureBuilder(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Center(
                child: CircularProgressIndicator(
                  semanticsLabel: tr(context, 'loading'),
                ),
              );
            }
            if (snapshot.error case final failure?) {
              final retry = canRetryRead(failure, {'financeChanged'});
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  LoadFailure(
                    message: _error(context, failure),
                    onAction: retry
                        ? () {
                            final data = _read(widget.id, widget.generation);
                            setState(() {
                              _data = data;
                            });
                          }
                        : () => Navigator.maybePop(context),
                    action: retry ? 'tryAgain' : 'goBack',
                  ),
                ],
              );
            }
            final data = snapshot.data;
            if (data == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final entry = data.entry;
            final source = _source(entry);
            final currency = CurrencyPolicy.forCode(
              entry['currency_code'] as String,
            );
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  _entryLabel(context, entry),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(_entryDate(context, entry)),
                if (entry['kind'] == 'settlement' ||
                    entry['kind'] == 'settlementReversal')
                  ListTile(
                    title: Text(tr(context, 'financePayout')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final detail = context
                          .read<AppServices>()
                          .finance
                          .settlementDetail(entry['source_id'] as String);
                      await _open<void>(
                        context,
                        _financeLoaded(
                          detail,
                          (row) => _PayoutDetail(row, currency),
                        ),
                      );
                    },
                  ),
                if (data.manual case final manual?) ...[
                  Text(tr(context, _manualStatus(manual))),
                  Text(
                    tr(
                      context,
                      manual['actor'] == 'owner'
                          ? 'financeFilterOwner'
                          : 'financeFilterCashier',
                    ),
                  ),
                  if (manual['category_name'] != null)
                    Text(
                      _categoryLabel(
                        context,
                        manual['metadata_id'] == null
                            ? manual
                            : {
                                'category_name':
                                    manual['effective_category_name'],
                                'category_seed':
                                    manual['effective_category_seed'],
                              },
                      ),
                    ),
                  if ((manual['effective_note'] ?? manual['note'])
                      case final String note when note.isNotEmpty)
                    Text(note),
                  if (data.metadata.isNotEmpty)
                    ExpansionTile(
                      title: Text(tr(context, 'financeMetadataHistory')),
                      children: [
                        for (final revision in data.metadata)
                          ListTile(
                            title: Text(
                              revision['category_name'] == null
                                  ? tr(context, 'financeDrawerMetadata')
                                  : _categoryLabel(context, revision),
                            ),
                            subtitle: Text(
                              [
                                revision['reason'],
                                revision['note'],
                                context
                                    .read<AppServices>()
                                    .management
                                    .clock
                                    .displayTime(
                                      revision['recorded_at'] as int,
                                      manual['time_zone'] as String,
                                    ),
                              ].join('\n'),
                            ),
                          ),
                        ListTile(
                          title: Text(tr(context, 'financeOriginalEntry')),
                          subtitle: Text(
                            [
                              if (manual['category_name'] != null)
                                _categoryLabel(context, manual),
                              manual['note'],
                            ].join('\n'),
                          ),
                        ),
                      ],
                    ),
                  Text(
                    '${tr(context, 'financePostedAt')} ${context.read<AppServices>().management.clock.displayTime(manual['posted_at'] as int, manual['time_zone'] as String)}',
                  ),
                  for (final (field, label) in [
                    ('reverses', 'financeOriginalEntry'),
                    ('replaces', 'financeOriginalEntry'),
                    ('reversed_by', 'financeStatusReversal'),
                    ('replaced_by', 'financeReplacementEntry'),
                  ])
                    if (manual[field] case final String id)
                      ListTile(
                        title: Text(tr(context, label)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open<void>(
                          context,
                          _FinanceDetail('manual:$id', widget.generation),
                        ),
                      ),
                  if (manual['reverses'] == null &&
                      manual['reversed_by'] == null)
                    if (manual['drawer_session'] != null) ...[
                      Text(tr(context, 'financeManualDrawerCorrection')),
                      if (_durableFinance(context.read<AppServices>()))
                        OutlinedButton(
                          onPressed: () async {
                            final saved = await _open<bool>(
                              context,
                              _DrawerMetadataScreen(manual, widget.generation),
                            );
                            if (saved == true && context.mounted) {
                              Navigator.pop(context, true);
                            }
                          },
                          child: Text(tr(context, 'financeDrawerMetadata')),
                        ),
                    ] else
                      Wrap(
                        spacing: 12,
                        children: [
                          if (manual['residual_account'] == null)
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () => _change(manual, data.lines),
                              child: Text(tr(context, 'financeManualEdit')),
                            ),
                          OutlinedButton(
                            onPressed: _busy ? null : () => _reverse(manual),
                            child: Text(tr(context, 'financeManualReverse')),
                          ),
                        ],
                      ),
                  if (_failure != null) Text(_error(context, _failure)),
                  const _ManualRecoveryControl(),
                ],
                ..._coverage(context, entry['coverage'] as int),
                if (data.lines.any(
                  (line) => line['account_key'] == 'unassigned',
                ))
                  Text(tr(context, 'financeUnassigned')),
                for (final line in data.lines)
                  ListTile(
                    title: Text(
                      line['name'] as String? ??
                          _name(context, line['account_key']),
                    ),
                    subtitle: Text(
                      _balance(
                        context,
                        BigInt.from(line['minor'] as int) * _microsUnit +
                            BigInt.from(line['residual'] as int),
                        currency,
                      ),
                    ),
                  ),
                for (final fact in data.paymentFacts)
                  ListTile(
                    title: Text(
                      fact['method_name'] as String? ??
                          tr(context, 'financeUnknown'),
                    ),
                    subtitle: Text(
                      [
                        _balance(
                          context,
                          BigInt.from(fact['amount_minor'] as int) *
                              _microsUnit,
                          currency,
                        ),
                        if (fact['fee_status'] == 'estimated')
                          '${tr(context, 'financeEstimatedCost')} ${moneyLabel(context, fact['fee_minor'] as int, currency: currency)}',
                        if (fact['fee_status'] == 'unknown')
                          tr(context, 'financeFeeUnknown'),
                        if (fact['fee_status'] == 'knownZero')
                          tr(context, 'financeEstimatedZero'),
                      ].join('\n'),
                    ),
                  ),
                if (data.actualFee case final fee?)
                  ListTile(
                    title: Text(tr(context, 'financeActualFee')),
                    subtitle: Text(
                      moneyLabel(context, fee, currency: currency),
                    ),
                  ),
                if (source != null)
                  OutlinedButton(
                    onPressed: () => _open<void>(context, source),
                    child: Text(tr(context, 'financeOpenSource')),
                  ),
                Text(tr(context, 'financeSource')),
                SelectableText(entry['source_id'] as String),
                if (entry['related_id'] case final String related) ...[
                  Text(tr(context, 'financeRelated')),
                  SelectableText(related),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _ManualReversalReason extends StatefulWidget {
  const _ManualReversalReason();
  @override
  State<_ManualReversalReason> createState() => _ManualReversalReasonState();
}

class _ManualReversalReasonState extends State<_ManualReversalReason> {
  final reason = TextEditingController();
  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeManualReverse'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(context, 'financeManualReverseConfirm')),
          ManagedTextField(
            controller: reason,
            maxLength: 1000,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: tr(context, 'financeManualReason'),
            ),
          ),
          FilledButton(
            style: destructiveButtonStyle(context),
            onPressed: reason.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, reason.text.trim()),
            child: Text(tr(context, 'financeManualReverse')),
          ),
        ],
      ),
    ),
  );
}

class _HistoryFilters extends StatefulWidget {
  const _HistoryFilters(this.initial);
  final FinanceHistoryFilter initial;
  @override
  State<_HistoryFilters> createState() => _HistoryFiltersState();
}

class _HistoryFiltersState extends State<_HistoryFilters> {
  late CalendarDate? from = widget.initial.from,
      through = widget.initial.through;
  late String? kind = widget.initial.kind,
      category = widget.initial.category,
      account = widget.initial.account,
      actor = widget.initial.actor,
      status = widget.initial.status;
  late String? source = widget.initial.manual?.toString();
  late final app = context.read<AppServices>();
  late final _accounts = app.finance.summary();
  late final _categories = app.finance.manualCategories();
  late final _policy = app.finance.manualPolicy();

  Future<void> _date(bool start, String zone) async {
    final current = start ? from : through;
    final today = DateTime.parse(app.management.clock.today(zone).iso);
    final selected = await showDatePicker(
      context: context,
      initialDate: current == null ? today : DateTime.parse(current.iso),
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (mounted && selected != null) {
      final day = CalendarDate(selected.toIso8601String().substring(0, 10));
      setState(() {
        if (start) {
          from = day;
        } else {
          through = day;
        }
      });
    }
  }

  Widget _field(
    String label,
    String? selected,
    Map<String, String> values,
    ValueChanged<String?> update,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label:$selected'),
    initialValue: values.containsKey(selected) ? selected : '',
    isExpanded: true,
    decoration: InputDecoration(labelText: tr(context, label)),
    onChanged: (value) => setState(() => update(value == '' ? null : value)),
    items: [
      DropdownMenuItem(value: '', child: Text(tr(context, 'financeFilterAll'))),
      for (final entry in values.entries)
        DropdownMenuItem(
          value: entry.key,
          child: Text(entry.value, overflow: TextOverflow.ellipsis),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeHistoryFilters'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder(
            future: _policy,
            builder: (context, state) {
              final data = state.data;
              if (data == null) {
                return state.hasError
                    ? Text(_error(context, state.error))
                    : const LinearProgressIndicator();
              }
              return Column(
                children: [
                  for (final (start, date, key) in [
                    (true, from, 'financeFilterFrom'),
                    (false, through, 'financeFilterTo'),
                  ])
                    ListTile(
                      title: Text(tr(context, key)),
                      subtitle: Text(
                        date?.iso ?? tr(context, 'financeFilterAll'),
                      ),
                      trailing: date == null
                          ? const Icon(Icons.calendar_today_outlined)
                          : IconButton(
                              tooltip: tr(context, 'financeFilterAll'),
                              icon: const Icon(Icons.clear),
                              onPressed: () => setState(() {
                                if (start) {
                                  from = null;
                                } else {
                                  through = null;
                                }
                              }),
                            ),
                      onTap: () => _date(start, data.zone),
                    ),
                ],
              );
            },
          ),
          _field('financeFilterKind', kind, {
            for (final key in [
              ...ManualFinanceKind.values.map((k) => k.name),
              ...financeSources.map((s) => s.kind),
              if (context.read<AppServices>().payroll.financeSupported) ...[
                'payrollOpening',
                'payrollAccrual',
                'payrollAdjustment',
                'payrollVoid',
                'payrollPayment',
                'payrollPaymentReversal',
                'payrollAdvance',
              ],
              if (context.read<AppServices>().database.schemaVersion >=
                  financeSettlementVersion) ...[
                'settlement',
                'settlementReversal',
              ],
              'cashCorrection',
            ])
              key: _name(context, key),
            'opening': tr(context, 'financeOpening'),
          }, (value) => kind = value),
          FutureBuilder(
            future: _accounts,
            builder: (context, state) {
              if (state.hasError) return Text(_error(context, state.error));
              return _field('financeAccounts', account, {
                'unassigned': tr(context, 'financeUnassigned'),
                for (final row
                    in state.data?.accounts ?? const <Map<String, Object?>>[])
                  row['id'] as String: row['name'] as String,
              }, (value) => account = value);
            },
          ),
          FutureBuilder(
            future: _categories,
            builder: (context, state) {
              if (state.hasError) return Text(_error(context, state.error));
              return _field('financeManualCategory', category, {
                for (final row in state.data ?? const <Map<String, Object?>>[])
                  row['id'] as String: _categoryLabel(context, row),
              }, (value) => category = value);
            },
          ),
          _field(
            'financeFilterSource',
            source,
            {
              'true': tr(context, 'financeFilterManual'),
              'false': tr(context, 'financeFilterAutomatic'),
            },
            (value) {
              source = value;
              if (value == 'false') {
                actor = null;
                status = null;
                category = null;
              }
            },
          ),
          if (source != 'false') ...[
            Text(tr(context, 'financeManualFilterHelp')),
            _field('financeFilterActor', actor, {
              'owner': tr(context, 'financeFilterOwner'),
              'cashier': tr(context, 'financeFilterCashier'),
            }, (value) => actor = value),
            _field('financeFilterStatus', status, {
              'active': tr(context, 'financeStatusActive'),
              'reversed': tr(context, 'financeStatusReversed'),
              'corrected': tr(context, 'financeStatusCorrected'),
              'reversal': tr(context, 'financeStatusReversal'),
            }, (value) => status = value),
          ],
          FilledButton(
            onPressed:
                from != null &&
                    through != null &&
                    from!.iso.compareTo(through!.iso) > 0
                ? null
                : () => Navigator.pop(
                    context,
                    FinanceHistoryFilter(
                      from: from,
                      through: through,
                      kind: kind,
                      category: category,
                      account: account,
                      actor: actor,
                      status: status,
                      manual: source == null ? null : source == 'true',
                    ),
                  ),
            child: Text(tr(context, 'financeHistoryFilters')),
          ),
        ],
      ),
    ),
  );
}
