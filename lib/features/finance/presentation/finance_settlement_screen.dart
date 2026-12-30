part of 'finance_screen.dart';

typedef _SettlementOverview = ({
  FinanceSummary summary,
  int flags,
  List<Map<String, Object?>> providers,
});
typedef _PayoutDifferences = ({
  int count,
  BigInt amount,
  int unsupported,
  BigInt unsupportedAmount,
});

String _payoutSource(
  BuildContext context,
  Map<String, Object?> row,
  String provider,
) {
  final id = row['entry_id'] as String;
  final source = switch (id.split(':').first) {
    'sale' => SaleReceipt.numberFor(
      EntityId((row['sale_id'] as String?) ?? id.substring(5)),
      row['source_at'] as int,
    ),
    'collection' =>
      '${tr(context, 'financeName_collection')} · ${id.substring(11, 19)}',
    'opening' => tr(context, 'financeOpening'),
    _ => tr(context, 'financeUnknown'),
  };
  return '$source · ${row['method_name'] ?? provider}';
}

class _PayoutDifferenceTile extends StatelessWidget {
  const _PayoutDifferenceTile(this.data, this.currency, {this.onTap});
  final Future<_PayoutDifferences> data;
  final CurrencyPolicy currency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => _financeLoaded(data, (value) {
    if (value.count == 0 && value.unsupported == 0) {
      return const SizedBox.shrink();
    }
    return ListTile(
      title: Text(tr(context, 'financePayoutOpenDifference')),
      subtitle: Text(
        [
          if (value.count > 0)
            '${value.count} · ${_balance(context, value.amount * _microsUnit, currency)}',
          if (value.unsupported > 0)
            '${tr(context, 'financePayoutUnsupported')} · ${value.unsupported} · ${_balance(context, value.unsupportedAmount * _microsUnit, currency)}',
        ].join('\n'),
      ),
      onTap: onTap,
    );
  });
}

Future<int?> _financeTime(
  BuildContext context,
  StoreClock clock,
  int at,
  String zone,
) async {
  final date = await showDatePicker(
    context: context,
    initialDate: DateTime.parse(clock.dateAt(at, zone).iso),
    firstDate: DateTime(2000),
    lastDate: DateTime.parse(clock.today(zone).iso),
  );
  if (date == null || !context.mounted) return null;
  final parts = clock
      .displayTime(at, zone)
      .split(' ')
      .last
      .split(':')
      .map(int.parse)
      .toList();
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
  );
  if (time == null || !context.mounted) return null;
  return clock
      .localMinute(
        CalendarDate(date.toIso8601String().substring(0, 10)),
        zone,
        time.hour,
        time.minute,
      )
      .milliseconds;
}

Future<_SettlementOverview> _settlementOverview(AppServices app) async => (
  summary: await app.finance.summary(),
  flags: await app.finance.settlementFlags(),
  providers: await app.finance.settlementProviders(),
);

Widget _financeWorkspace(BuildContext context, String title, Widget body) =>
    ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, title))),
        body: SafeArea(child: body),
      ),
    );

Widget _financeLoaded<T>(Future<T> future, Widget Function(T) ready) =>
    FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(_error(context, snapshot.error)));
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return ready(snapshot.data as T);
      },
    );

class _SettlementScreen extends StatefulWidget {
  const _SettlementScreen();
  @override
  State<_SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<_SettlementScreen> {
  late final app = context.read<AppServices>();
  late Future<_SettlementOverview> overview = _settlementOverview(app);
  late var differences = app.finance.settlementDifferences();

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayout',
    _financeLoaded(
      overview,
      (data) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (data.summary.opening == null)
            Text(tr(context, 'financeSetupHint')),
          if (data.flags & FinanceSettlementCapability.settlement.bit == 0)
            Text(tr(context, 'financeManualUnavailable')),
          if (app.finance.settlementAuditEnabled)
            _PayoutDifferenceTile(differences, data.summary.currency),
          for (final provider in data.providers.where(
            (row) =>
                !app.finance.settlementRefinementEnabled ||
                data.flags & FinanceSettlementCapability.settlement.bit != 0 ||
                row['has_obligation'] == 1 ||
                row['has_history'] == 1,
          ))
            ListTile(
              title: Text(provider['name'] as String),
              subtitle: Text(
                [
                  provider['destination_name'] as String,
                  _balance(
                    context,
                    data.summary.balance[provider['account_id']] ?? BigInt.zero,
                    data.summary.currency,
                  ),
                  if (provider['archived'] == 1) tr(context, 'financeArchived'),
                ].join(' · '),
              ),
              onTap: () async {
                await _open<void>(context, _ProviderPayouts(data, provider));
                if (mounted) {
                  setState(() {
                    overview = _settlementOverview(app);
                    differences = app.finance.settlementDifferences();
                  });
                }
              },
            ),
          ListTile(
            title: Text(tr(context, 'financePayoutPolicy')),
            onTap: () async {
              await _open<void>(context, const _SettlementSettings());
              if (mounted) setState(() => overview = _settlementOverview(app));
            },
          ),
          ListTile(
            title: Text(tr(context, 'financeRecoveryTitle')),
            onTap: () => _open<void>(context, const _PayoutRecovery()),
          ),
        ],
      ),
    ),
  );
}

class _ProviderPayouts extends StatefulWidget {
  const _ProviderPayouts(this.data, this.provider);
  final _SettlementOverview data;
  final Map<String, Object?> provider;
  @override
  State<_ProviderPayouts> createState() => _ProviderPayoutsState();
}

class _ProviderPayoutsState extends State<_ProviderPayouts> {
  late final app = context.read<AppServices>();
  String get provider => widget.provider['account_id'] as String;
  SettlementCursor? after;
  FinanceCursor? historyAfter;
  final selection = <(String, String), Map<String, Object?>>{};
  int? from, through;
  int? skipped;
  bool rangeTooLarge = false;
  bool includeSettled = false;
  late var pending = app.finance.pendingReceipts(
    provider,
    from: from,
    through: through,
    includeSettled: includeSettled,
  );
  late var history = app.finance.settlementHistory(provider);
  late final overviewZone = app.finance.manualPolicy().then((p) => p.zone);
  late var overdue = _overdue();
  Future<({int count, BigInt amount})>? _overdue() =>
      widget.provider['due_days'] is int
      ? overviewZone.then(
          (zone) => app.finance.overduePayouts(
            provider,
            widget.provider['due_days'] as int,
            zone,
          ),
        )
      : null;

  void _reload() => setState(() {
    after = null;
    historyAfter = null;
    selection.clear();
    skipped = null;
    rangeTooLarge = false;
    pending = app.finance.pendingReceipts(
      provider,
      from: from,
      through: through,
      includeSettled: includeSettled,
    );
    history = app.finance.settlementHistory(provider);
    overdue = _overdue();
  });

  Future<void> _filter() async {
    final zone = await overviewZone;
    if (!mounted) return;
    final clock = app.management.clock;
    final dates = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.parse(clock.today(zone).iso),
    );
    if (dates == null || !mounted) return;
    from = clock
        .dayStart(
          CalendarDate(dates.start.toIso8601String().substring(0, 10)),
          zone,
        )
        .milliseconds;
    through =
        clock
            .dayStart(
              CalendarDate(dates.end.toIso8601String().substring(0, 10)),
              zone,
              nextDay: true,
            )
            .milliseconds -
        1;
    _reload();
  }

  int get batchLimit => app.finance.settlementBatchLimit;
  bool selectingRange = false;

  Future<void> _selectRange() async {
    final start = from, end = through;
    if (start == null || end == null || selectingRange) return;
    setState(() => selectingRange = true);
    try {
      final result = await app.finance.previewSettlementBatch(
        provider,
        start,
        end,
      );
      if (!mounted || from != start || through != end) return;
      setState(() {
        skipped = result.skipped;
        rangeTooLarge = result.exceedsLimit;
        selection.clear();
        if (!rangeTooLarge) {
          for (final row in result.eligible) {
            selection[(row['entry_id'] as String, row['leg'] as String)] = row;
          }
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_error(context, e))));
      }
    } finally {
      if (mounted) setState(() => selectingRange = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currency = widget.data.summary.currency;
    final restricted =
        app.finance.settlementAuditEnabled &&
        widget.data.flags & FinanceSettlementCapability.settlement.bit == 0;
    final canPost =
        widget.data.summary.opening != null &&
        (!app.finance.settlementRefinementEnabled ||
            !restricted ||
            widget.provider['has_obligation'] == 1) &&
        (app.finance.settlementAuditEnabled
            ? widget.data.summary.accounts.any(
                (a) =>
                    a['archived'] == 0 &&
                    ['bank', 'wallet'].contains(a['kind']),
              )
            : widget.data.flags & FinanceSettlementCapability.settlement.bit !=
                      0 &&
                  widget.provider['destination_archived'] == 0);
    final canBatch =
        app.finance.settlementAuditEnabled ||
        widget.data.flags & FinanceSettlementCapability.batch.bit != 0;
    return _financeWorkspace(
      context,
      'financePayout',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.provider['name'] as String,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(tr(context, 'financePayoutRemaining')),
          if (restricted) Text(tr(context, 'financePayoutCompletion')),
          if (app.finance.settlementAuditEnabled &&
              (!app.finance.settlementRefinementEnabled ||
                  widget.provider['has_history'] == 1))
            ListTile(
              title: Text(tr(context, 'financePayoutPostedFee')),
              onTap: () =>
                  _open<void>(context, _ProviderFeeReview(provider, currency)),
            ),
          if (app.finance.settlementAuditEnabled)
            _financeLoaded(
              app.finance.settlementDifferences(provider: provider),
              (value) => ListTile(
                title: Text(tr(context, 'financePayoutOpenDifference')),
                subtitle: Text(
                  '${value.count} · ${_balance(context, value.amount * _microsUnit, currency)}'
                  '\n${tr(context, 'financePayoutUnsupported')} ${value.unsupported} · ${_balance(context, value.unsupportedAmount * _microsUnit, currency)}',
                ),
              ),
            ),
          SwitchListTile(
            title: Text(tr(context, 'financePayoutShowSettled')),
            value: includeSettled,
            onChanged: (value) {
              includeSettled = value;
              _reload();
            },
          ),
          if ((from, through) case (final int start, final int end))
            _financeLoaded(overviewZone, (zone) {
              final clock = app.management.clock;
              final format = MaterialLocalizations.of(context).formatShortDate;
              return Text(
                '${format(DateTime.parse(clock.dateAt(start, zone).iso))} – '
                '${format(DateTime.parse(clock.dateAt(end, zone).iso))}',
              );
            }),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _filter,
                child: Text(tr(context, 'financeHistoryFilters')),
              ),
              if (from != null)
                TextButton(
                  onPressed: () {
                    from = null;
                    through = null;
                    _reload();
                  },
                  child: Text(tr(context, 'financeFilterAll')),
                ),
              if (from != null && canPost && app.finance.settlementAuditEnabled)
                TextButton(
                  onPressed: selectingRange ? null : _selectRange,
                  child: Text(tr(context, 'financePayoutSelectRange')),
                ),
            ],
          ),
          if (selectingRange) const LinearProgressIndicator(),
          if (rangeTooLarge)
            Text('${tr(context, 'financePayoutBatchBound')} ($batchLimit)'),
          if (skipped != null)
            Text(
              '${tr(context, 'financePayoutSkipped')} $skipped · '
              '${tr(context, 'financePayoutSettled')} / ${tr(context, 'financePayoutDisputed')}',
            ),
          if (selection.isNotEmpty)
            Text(
              '${tr(context, 'financePayoutSelected')} ${selection.length} · '
              '${_balance(context, selection.values.fold(BigInt.zero, (sum, row) => sum + BigInt.from(row['remaining'] as int)) * _microsUnit, currency)}',
            ),
          if (widget.data.flags & FinanceSettlementCapability.expectation.bit !=
                  0 &&
              overdue != null)
            _financeLoaded(
              overdue!,
              (result) => ListTile(
                title: Text(tr(context, 'financePayoutDue')),
                subtitle: Text(
                  '${result.count} · ${_balance(context, result.amount * _microsUnit, currency)}',
                ),
              ),
            ),
          _financeLoaded(
            pending,
            (page) => Column(
              children: [
                if (canPost && canBatch && page.rows.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() {
                      for (final row in page.rows) {
                        if (selection.length >= batchLimit) break;
                        if (row['remaining'] == 0 || row['disputed'] != 0) {
                          continue;
                        }
                        selection[(
                              row['entry_id'] as String,
                              row['leg'] as String,
                            )] =
                            row;
                      }
                    }),
                    child: Text(tr(context, 'financePayoutSelectPage')),
                  ),
                if (page.rows.isEmpty)
                  Text(tr(context, 'financeRecoveryEmpty')),
                for (final row in page.rows)
                  CheckboxListTile(
                    value: selection.containsKey((
                      row['entry_id'] as String,
                      row['leg'] as String,
                    )),
                    title: Text(
                      _payoutSource(
                        context,
                        row,
                        widget.provider['name'] as String,
                      ),
                    ),
                    subtitle: Text(
                      row['disputed'] != 0
                          ? '${tr(context, 'financePayoutDisputed')} · ${moneyLabel(context, row['remaining'] as int, currency: currency)}'
                          : [
                              moneyLabel(
                                context,
                                row['remaining'] as int,
                                currency: currency,
                              ),
                              tr(
                                context,
                                row['remaining'] == 0
                                    ? 'financePayoutSettled'
                                    : row['remaining'] == row['gross']
                                    ? 'financePayoutRemaining'
                                    : 'financePayoutPartialStatus',
                              ),
                              app.management.clock.displayTime(
                                row['source_at'] as int,
                                widget.data.summary.opening!['time_zone']
                                    as String,
                              ),
                              if (row['estimated_fee'] case final int amount)
                                '${tr(context, 'financePayoutEstimated')} ${moneyLabel(context, amount, currency: currency)}',
                            ].join(' · '),
                    ),
                    onChanged:
                        !canPost ||
                            row['remaining'] == 0 ||
                            row['hard_disputed'] == 1
                        ? null
                        : (checked) => setState(() {
                            final key = (
                              row['entry_id'] as String,
                              row['leg'] as String,
                            );
                            if (checked == true) {
                              if (!canBatch) selection.clear();
                              if (selection.length < batchLimit) {
                                selection[key] = row;
                              }
                            } else {
                              selection.remove(key);
                            }
                          }),
                  ),
                if (page.next != null)
                  TextButton(
                    onPressed: () => setState(() {
                      after = page.next;
                      pending = app.finance.pendingReceipts(
                        provider,
                        after: after,
                        from: from,
                        through: through,
                        includeSettled: includeSettled,
                      );
                    }),
                    child: Text(tr(context, 'loadMore')),
                  ),
                if (after != null)
                  TextButton(
                    onPressed: _reload,
                    child: Text(tr(context, 'reload')),
                  ),
              ],
            ),
          ),
          if (canPost)
            FilledButton(
              onPressed: selection.isEmpty
                  ? null
                  : () async {
                      await _open<void>(
                        context,
                        _PayoutForm(
                          widget.provider,
                          widget.data,
                          selection.values.toList(),
                        ),
                      );
                      if (mounted) _reload();
                    },
              child: Text(tr(context, 'financePayoutNew')),
            ),
          const Divider(),
          Text(tr(context, 'financeHistory')),
          _financeLoaded(
            history,
            (rows) => Column(
              children: [
                for (final row in rows)
                  ListTile(
                    title: Text(
                      '${row['reference'] ?? tr(context, 'financePayout')} · ${moneyLabel(context, row['net'] as int, currency: currency)}',
                    ),
                    subtitle: Text(
                      [
                        if (row['reversed_by'] != null)
                          tr(context, 'financeStatusReversed')
                        else if (row['reverses'] != null)
                          tr(context, 'financeStatusReversal')
                        else if ((row['open_gap'] as int) > 0)
                          '${tr(context, 'financePayoutDifference')} ${moneyLabel(context, row['open_gap'] as int, currency: currency)}',
                        if ((row['unsupported_gross'] as int? ?? 0) > 0)
                          tr(context, 'financePayoutUnsupported'),
                        row['destination_name'] as String,
                        row['evidence'] as String,
                      ].join('\n'),
                    ),
                    onTap: () async {
                      await _open<void>(context, _PayoutDetail(row, currency));
                      if (mounted) _reload();
                    },
                  ),
                if (rows.length == 25)
                  TextButton(
                    onPressed: () => setState(() {
                      final last = rows.last;
                      historyAfter = (
                        at: last['source_at'] as int,
                        sequence: last['sequence'] as int,
                      );
                      history = app.finance.settlementHistory(
                        provider,
                        after: historyAfter,
                      );
                    }),
                    child: Text(tr(context, 'loadMore')),
                  ),
                if (historyAfter != null)
                  TextButton(
                    onPressed: _reload,
                    child: Text(tr(context, 'reload')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PayoutForm extends StatefulWidget {
  const _PayoutForm(this.provider, this.data, this.receipts);
  final Map<String, Object?> provider;
  final _SettlementOverview data;
  final List<Map<String, Object?>> receipts;
  @override
  State<_PayoutForm> createState() => _PayoutFormState();
}

class _PayoutFormState extends State<_PayoutForm> {
  late final app = context.read<AppServices>();
  late int at = app.management.clock.milliseconds;
  final id = const IdGenerator().next().value;
  final gross = MoneyEditingController(),
      net = MoneyEditingController(),
      mdr = MoneyEditingController(),
      fee = MoneyEditingController();
  final evidence = TextEditingController(), reference = TextEditingController();
  late final amounts = [
    for (final _ in widget.receipts) MoneyEditingController(),
  ];
  bool busy = false, initialized = false;
  Object? error;
  CurrencyPolicy get currency => widget.data.summary.currency;
  late final zone = app.finance.manualPolicy().then((policy) => policy.zone);
  late var deductionOptions = app.finance.settlementDeductionOptions(
    widget.provider['account_id'] as String,
    at,
  );
  final deductions = <(String, int?), SettlementDeduction>{};
  static const _allocationPageSize = 25;
  int allocationPage = 0;
  late final destinations = widget.data.summary.accounts
      .where(
        (row) =>
            row['archived'] == 0 && ['bank', 'wallet'].contains(row['kind']),
      )
      .toList(growable: false);
  late String? destination =
      destinations.any((row) => row['id'] == widget.provider['destination_id'])
      ? widget.provider['destination_id'] as String
      : destinations.firstOrNull?['id'] as String?;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    final codec = moneyCodec(context, currency: currency);
    var sum = 0;
    for (var index = 0; index < amounts.length; index++) {
      final remaining = widget.receipts[index]['remaining'] as int;
      amounts[index].text = codec.format(
        Money(remaining, currency.code, currency.scale),
        label: false,
      );
      sum += remaining;
    }
    if (sum <= manualFinanceLimit) {
      gross.text = codec.format(
        Money(sum, currency.code, currency.scale),
        label: false,
      );
    }
  }

  @override
  void dispose() {
    for (final controller in [
      gross,
      net,
      mdr,
      fee,
      evidence,
      reference,
      ...amounts,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      int parse(MoneyEditingController field) =>
          moneyCodec(context, currency: currency).parse(field.text).amountMinor;
      int? optional(MoneyEditingController field) =>
          field.text.trim().isEmpty ? null : parse(field);
      final timeZone = await zone;
      if (!mounted) return;
      final receiving = destination;
      if (receiving == null) throw const AppError('financeInvalid');
      final request = FinanceSettlementRequest(
        id: id,
        provider: widget.provider['account_id'] as String,
        revision: widget.provider['revision'] as int,
        destination: receiving,
        at: at,
        zone: timeZone,
        declared: parse(gross),
        net: parse(net),
        mdr: optional(mdr),
        otherFee: optional(fee),
        evidence: evidence.text,
        reference: reference.text,
        deductions: deductions.values.toList(),
        allocations: [
          for (var index = 0; index < amounts.length; index++)
            (
              entry: widget.receipts[index]['entry_id'] as String,
              leg: widget.receipts[index]['leg'] as String,
              amount: parse(amounts[index]),
              remaining: widget.receipts[index]['remaining'] as int,
            ),
        ],
      );
      if (!request.fitsDurablePayload) {
        throw const AppError('financePayoutPayloadBound');
      }
      final explained =
          request.net +
          (request.mdr ?? 0) +
          (request.otherFee ?? 0) +
          request.deductions.fold<int>(0, (sum, item) => sum + item.amount);
      if (explained > request.declared ||
          explained !=
              request.allocations.fold<int>(
                0,
                (sum, item) => sum + item.amount,
              )) {
        throw const AppError('financeInvalid');
      }
      final prior = await app.finance.payoutPriorMovements(
        receiving,
        at,
        request.net,
        (request.mdr ?? 0) + (request.otherFee ?? 0),
      );
      if (!mounted) return;
      if (prior.isNotEmpty && !await _reviewPrior(prior)) return;
      if (!mounted) return;
      final selected = request.allocations.fold(
        BigInt.zero,
        (sum, row) => sum + BigInt.from(row.remaining),
      );
      if (app.finance.settlementAuditEnabled &&
          BigInt.from(request.declared) > selected) {
        throw const AppError('financePayoutUnsupported');
      }
      var estimated = BigInt.zero;
      var unknownEstimate = false;
      for (var index = 0; index < request.allocations.length; index++) {
        final receipt = widget.receipts[index];
        if (receipt['estimated_fee'] case final int fee) {
          estimated +=
              BigInt.from(fee) *
              BigInt.from(request.allocations[index].amount) ~/
              BigInt.from(receipt['gross'] as int);
        } else {
          unknownEstimate = true;
        }
      }
      final summary = [
        destinations.singleWhere((row) => row['id'] == receiving)['name']
            as String,
        '${tr(context, 'financePayoutSelected')} ${request.allocations.length} · ${_balance(context, selected * _microsUnit, currency)}',
        '${tr(context, 'financePayoutAllocated')} ${moneyLabel(context, explained, currency: currency)}',
        '${tr(context, 'financePayoutEstimatedShare')} ${_balance(context, estimated * _microsUnit, currency)}',
        if (unknownEstimate)
          tr(context, 'financePayoutEstimatePartial')
        else if (request.mdr != null)
          '${tr(context, 'financePayoutEstimateDifference')} '
              '${_balance(context, (BigInt.from(request.mdr!) - estimated) * _microsUnit, currency)}',
        '${tr(context, 'financePayoutNet')} ${moneyLabel(context, request.net, currency: currency)}',
        for (final (label, amount) in [
          ('financePayoutMdr', request.mdr),
          ('financePayoutOtherFee', request.otherFee),
          for (final item in request.deductions)
            (
              item.feeRevision == null
                  ? 'financePayoutPostedRefund'
                  : 'financePayoutPostedFee',
              item.amount,
            ),
        ])
          '${tr(context, label)} · ${amount == null ? tr(context, 'financeUnknown') : moneyLabel(context, amount, currency: currency)}',
        '${tr(context, 'financePayoutDifference')} ${moneyLabel(context, request.declared - explained, currency: currency)}',
      ].join('\n');
      if (!await _confirmManual(
            context,
            tr(context, 'financePayoutNew'),
            summary,
          ) ||
          !mounted) {
        return;
      }
      if (!await _authorizeFinance(context) || !mounted) return;
      final generation = widget.data.summary.generation;
      await app.finance.prepareSettlement(request, generation: generation);
      await app.finance.submitSettlement(
        id,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (!mounted) return;
      await app.finance.finishSettlement(
        id,
        generation: generation,
        discard: false,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? const AppError('financeInvalid')
              : e,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _selectDeduction(Map<String, Object?> row, bool selected) async {
    final key = (row['refund_id'] as String, row['fee_revision'] as int?);
    if (!selected) {
      setState(() => deductions.remove(key));
      return;
    }
    final maximum = row['amount'] as int;
    int? amount = maximum;
    if (key.$2 == null && app.finance.settlementRefinementEnabled) {
      final codec = moneyCodec(context, currency: currency);
      final controller = MoneyEditingController(
        text: codec.format(
          Money(maximum, currency.code, currency.scale),
          label: false,
        ),
      );
      try {
        amount = await showDialog<int>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr(context, 'financePayoutPostedRefund')),
            content: MoneyField(
              controller: controller,
              currency: currency,
              label: tr(context, 'financePayoutAllocated'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () {
                  try {
                    final value = codec.parse(controller.text).amountMinor;
                    Navigator.pop(
                      context,
                      value > 0 && value <= maximum ? value : -1,
                    );
                  } on FormatException {
                    Navigator.pop(context, -1);
                  }
                },
                child: Text(tr(context, 'save')),
              ),
            ],
          ),
        );
      } finally {
        controller.dispose();
      }
    }
    if (!mounted || amount == null) return;
    final value = amount;
    setState(() {
      error = value < 1 ? const AppError('financeInvalid') : null;
      if (value > 0) {
        deductions[key] = (refund: key.$1, feeRevision: key.$2, amount: value);
      }
    });
  }

  Future<bool> _reviewPrior(List<Map<String, Object?>> rows) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'financePayoutPrior')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr(context, 'financePayoutPriorHelp')),
              for (final row in rows)
                ListTile(
                  title: Text(_name(context, row['kind'])),
                  subtitle: Text(
                    '${_balance(context, BigInt.from(row['minor'] as int) * _microsUnit, currency)} · '
                    '${app.management.clock.displayTime(row['source_at'] as int, row['time_zone'] as String)}',
                  ),
                  onTap: () => Navigator.pop(context, row['id'] as String),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ''),
            child: Text(tr(context, 'financeManualProceed')),
          ),
        ],
      ),
    );
    if (chosen != null && chosen.isNotEmpty && mounted) {
      await _open<void>(
        context,
        _FinanceDetail(chosen, widget.data.summary.generation),
      );
    }
    return chosen == '';
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayoutNew',
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(tr(context, 'financePayoutActualHelp')),
        if (app.finance.settlementAuditEnabled)
          DropdownButtonFormField<String>(
            initialValue: destination,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(context, 'financePayoutDestination'),
            ),
            items: [
              for (final row in destinations)
                DropdownMenuItem(
                  value: row['id'] as String,
                  child: Text(row['name'] as String),
                ),
            ],
            onChanged: busy
                ? null
                : (value) => setState(() => destination = value),
          ),
        _financeLoaded(
          zone,
          (value) => ListTile(
            title: Text(tr(context, 'financeEffectiveDate')),
            subtitle: Text(app.management.clock.displayTime(at, value)),
            onTap: busy
                ? null
                : () async {
                    try {
                      final next = await _financeTime(
                        context,
                        app.management.clock,
                        at,
                        value,
                      );
                      if (mounted && next != null) {
                        setState(() {
                          at = next;
                          deductions.clear();
                          deductionOptions = app.finance
                              .settlementDeductionOptions(
                                widget.provider['account_id'] as String,
                                at,
                              );
                        });
                      }
                    } on FormatException {
                      if (mounted) {
                        setState(
                          () => error = const AppError('financeInvalid'),
                        );
                      }
                    }
                  },
          ),
        ),
        for (final (key, controller) in [
          ('financePayoutDeclared', gross),
          ('financePayoutNet', net),
          ('financePayoutMdr', mdr),
          ('financePayoutOtherFee', fee),
        ])
          MoneyField(
            controller: controller,
            currency: currency,
            enabled: !busy,
            label: tr(context, key),
          ),
        if (widget.receipts.length > _allocationPageSize)
          Row(
            children: [
              IconButton(
                tooltip: tr(context, 'financePreviousPage'),
                onPressed: allocationPage == 0 || busy
                    ? null
                    : () => setState(() => allocationPage--),
                icon: const Icon(Icons.chevron_left),
              ),
              Text(
                '${allocationPage + 1} / ${(widget.receipts.length + _allocationPageSize - 1) ~/ _allocationPageSize}',
              ),
              IconButton(
                tooltip: tr(context, 'loadMore'),
                onPressed:
                    (allocationPage + 1) * _allocationPageSize >=
                            widget.receipts.length ||
                        busy
                    ? null
                    : () => setState(() => allocationPage++),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        for (final (index, row)
            in widget.receipts.indexed
                .skip(allocationPage * _allocationPageSize)
                .take(_allocationPageSize))
          ListTile(
            key: ValueKey((row['entry_id'], row['leg'])),
            title: Text(
              _payoutSource(context, row, widget.provider['name'] as String),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${app.management.clock.displayTime(row['source_at'] as int, widget.data.summary.opening!['time_zone'] as String)} · '
                  '${moneyLabel(context, row['gross'] as int, currency: currency)} / ${moneyLabel(context, row['remaining'] as int, currency: currency)}',
                ),
                MoneyField(
                  controller: amounts[index],
                  currency: currency,
                  enabled: !busy,
                  label: tr(context, 'financePayoutAllocated'),
                ),
              ],
            ),
          ),
        for (final (key, controller, max) in [
          ('financePayoutReference', reference, 120),
          ('financePayoutEvidence', evidence, 1000),
        ])
          ManagedTextField(
            controller: controller,
            enabled: !busy,
            maxLength: max,
            decoration: InputDecoration(labelText: tr(context, key)),
          ),
        ExpansionTile(
          title: Text(tr(context, 'financePayoutDeduction')),
          children: [
            _financeLoaded(
              deductionOptions,
              (rows) => Column(
                children: [
                  for (final row in rows)
                    CheckboxListTile(
                      title: Text(
                        tr(
                          context,
                          row['kind'] == 'refund'
                              ? 'financePayoutPostedRefund'
                              : 'financePayoutPostedFee',
                        ),
                      ),
                      subtitle: Text(
                        '${row['refund_id'].toString().substring(0, 8)} · '
                        '${moneyLabel(context, row['amount'] as int, currency: currency)}'
                        '${row['kind'] == 'refund' && row['original_amount'] is int ? ' / ${moneyLabel(context, row['original_amount'] as int, currency: currency)}' : ''}'
                        '${deductions.containsKey((row['refund_id'], row['fee_revision'])) ? ' · ${moneyLabel(context, deductions[(row['refund_id'], row['fee_revision'])]!.amount, currency: currency)}' : ''}',
                      ),
                      value: deductions.containsKey((
                        row['refund_id'] as String,
                        row['fee_revision'] as int?,
                      )),
                      onChanged: busy
                          ? null
                          : (selected) =>
                                _selectDeduction(row, selected == true),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (error != null) Text(_error(context, error)),
        ListTile(
          title: Text(tr(context, 'financeRecoveryTitle')),
          onTap: () => _open<void>(context, const _PayoutRecovery()),
        ),
        FilledButton(
          onPressed: busy ? null : _save,
          child: Text(tr(context, 'save')),
        ),
      ],
    ),
  );
}

Future<String?> _payoutReason(BuildContext context) async {
  final reason = TextEditingController();
  try {
    return await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(context, 'financePayoutReverse')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr(context, 'financePayoutReverseHelp')),
              ManagedTextField(
                controller: reason,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: tr(context, 'financeManualReason'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (reason.text.trim().isNotEmpty) {
                Navigator.pop(context, reason.text.trim());
              }
            },
            style: destructiveButtonStyle(context),
            child: Text(tr(context, 'financePayoutReverse')),
          ),
        ],
      ),
    );
  } finally {
    reason.dispose();
  }
}

class _PayoutDetail extends StatefulWidget {
  const _PayoutDetail(this.row, this.currency);
  final Map<String, Object?> row;
  final CurrencyPolicy currency;
  @override
  State<_PayoutDetail> createState() => _PayoutDetailState();
}

class _PayoutDetailState extends State<_PayoutDetail> {
  late final app = context.read<AppServices>();
  late var payout = widget.row;
  late var reviews = app.finance.settlementReviews(payout['id'] as String);
  late final flags = app.finance.settlementFlags();
  bool busy = false;
  Object? error;

  Future<void> _reverse() async {
    if (busy) return;
    final app = context.read<AppServices>();
    final generation = app.database.generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final reason = await _payoutReason(context);
      if (reason == null ||
          !mounted ||
          !await _authorizeFinance(context) ||
          !mounted) {
        return;
      }
      final request = FinanceSettlementRequest.reverse(
        id: const IdGenerator().next().value,
        original: widget.row['id'] as String,
        evidence: reason,
      );
      await app.finance.prepareSettlement(request, generation: generation);
      await app.finance.submitSettlement(
        request.id,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      await app.finance.finishSettlement(
        request.id,
        generation: generation,
        discard: false,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _review() async {
    await _open<void>(context, _PayoutGapReview(payout, widget.currency));
    if (!mounted) return;
    try {
      final current = await app.finance.settlementDetail(
        payout['id'] as String,
      );
      if (mounted) {
        setState(() {
          payout = current;
          reviews = app.finance.settlementReviews(payout['id'] as String);
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayout',
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final (label, key) in [
          ('financePayoutDeclared', 'declared'),
          ('financePayoutNet', 'net'),
          ('financePayoutMdr', 'mdr'),
          ('financePayoutOtherFee', 'other_fee'),
          ('financePayoutPostedRefund', 'prior_refund'),
          ('financePayoutPostedFee', 'prior_fee'),
          ('financePayoutDifference', 'gap'),
          ('financePayoutOpenDifference', 'open_gap'),
          if (app.finance.settlementAuditEnabled)
            ('financePayoutUnsupported', 'unsupported_gross'),
        ])
          ListTile(
            title: Text(tr(context, label)),
            subtitle: Text(
              payout[key] is int
                  ? moneyLabel(
                      context,
                      payout[key] as int,
                      currency: widget.currency,
                    )
                  : tr(context, 'financeUnknown'),
            ),
          ),
        ListTile(
          title: Text(tr(context, 'financePayoutEvidence')),
          subtitle: Text(payout['evidence'] as String),
        ),
        _financeLoaded(
          reviews,
          (rows) => Column(
            children: [
              for (final row in rows)
                ListTile(
                  title: Text(
                    tr(context, _gapClassification[row['classification']]!),
                  ),
                  subtitle: Text(row['reason'] as String),
                ),
            ],
          ),
        ),
        if ((payout['open_gap'] as int) > 0 ||
            payout['reversed_by'] == null &&
                (payout['unsupported_gross'] as int? ?? 0) > 0)
          _financeLoaded(
            flags,
            (value) =>
                app.finance.settlementAuditEnabled ||
                    value & FinanceSettlementCapability.discrepancy.bit != 0
                ? TextButton(
                    onPressed: busy ? null : _review,
                    child: Text(tr(context, 'financePayoutReview')),
                  )
                : const SizedBox.shrink(),
          ),
        if (error != null) Text(_error(context, error)),
        if (widget.row['reversed_by'] == null && widget.row['reverses'] == null)
          FilledButton(
            onPressed: busy ? null : _reverse,
            child: Text(tr(context, 'financePayoutReverse')),
          ),
      ],
    ),
  );
}

const _gapClassification = {
  'unknown': 'financeUnknown',
  'fee': 'financePayoutMdr',
  'refund': 'financePayoutPostedRefund',
  'partial': 'financePayoutPartial',
  'entry': 'financePayoutEntryError',
  'rounding': 'financePayoutRounding',
  'other': 'financePayoutOtherReason',
};

class _PayoutGapReview extends StatefulWidget {
  const _PayoutGapReview(this.payout, this.currency);
  final Map<String, Object?> payout;
  final CurrencyPolicy currency;
  @override
  State<_PayoutGapReview> createState() => _PayoutGapReviewState();
}

class _PayoutGapReviewState extends State<_PayoutGapReview> {
  late final app = context.read<AppServices>();
  late final generation = app.database.generation;
  String get original => widget.payout['id'] as String;
  bool get canLinkFollowup => (widget.payout['open_gap'] as int) > 0;
  late final candidates = app.finance.settlementFollowups(original);
  final id = const IdGenerator().next().value;
  final reason = TextEditingController(), amount = MoneyEditingController();
  String classification = 'unknown', followup = '';
  bool busy = false;
  Object? error;
  @override
  void dispose() {
    reason.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      final value = followup.isEmpty
          ? null
          : moneyCodec(
              context,
              currency: widget.currency,
            ).parse(amount.text).amountMinor;
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.reviewSettlementDifference(
        id: id,
        original: original,
        classification: classification,
        reason: reason.text,
        followup: followup.isEmpty ? null : followup,
        amount: value,
        expectedGap: widget.payout['open_gap'] as int,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? const AppError('financeInvalid')
              : e,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayoutReview',
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr(
            context,
            canLinkFollowup
                ? 'financePayoutReviewHelp'
                : 'financePayoutUnsupported',
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: classification,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr(context, 'financePayoutClassification'),
          ),
          items: [
            for (final entry in _gapClassification.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(tr(context, entry.value)),
              ),
          ],
          onChanged: busy
              ? null
              : (value) => setState(() => classification = value!),
        ),
        if (canLinkFollowup)
          _financeLoaded(
            candidates,
            (rows) => DropdownButtonFormField<String>(
              initialValue: followup,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: tr(context, 'financePayoutFollowup'),
              ),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(tr(context, 'financePayoutReviewOnly')),
                ),
                for (final row in rows)
                  DropdownMenuItem(
                    value: row['id'] as String,
                    child: Text(
                      '${row['reference'] ?? app.management.clock.displayTime(row['source_at'] as int, row['time_zone'] as String)} · '
                      '${moneyLabel(context, row['available'] as int, currency: widget.currency)}',
                    ),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (value) => setState(() => followup = value ?? ''),
            ),
          ),
        if (followup.isNotEmpty)
          MoneyField(
            controller: amount,
            currency: widget.currency,
            enabled: !busy,
            label: tr(context, 'financeStatementLinkAmount'),
          ),
        ManagedTextField(
          controller: reason,
          enabled: !busy,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: tr(context, 'financeManualReason'),
          ),
        ),
        if (error != null) Text(_error(context, error)),
        FilledButton(
          onPressed: busy ? null : _save,
          child: Text(tr(context, 'save')),
        ),
      ],
    ),
  );
}

class _PayoutRecovery extends StatefulWidget {
  const _PayoutRecovery();
  @override
  State<_PayoutRecovery> createState() => _PayoutRecoveryState();
}

class _PayoutRecoveryState extends State<_PayoutRecovery> {
  late final app = context.read<AppServices>();
  late final generation = app.database.generation;
  late var recovery = app.finance.settlementRecovery();
  bool busy = false;
  Object? error;

  Future<void> _act(
    String id, {
    bool retry = false,
    bool discard = false,
  }) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (retry) {
        if (!await _authorizeFinance(context) || !mounted) return;
        await app.finance.submitSettlement(
          id,
          generation: generation,
          proof: app.management.claimFresh(financePurpose),
        );
      } else {
        if (discard &&
            (!await _confirmManual(
                  context,
                  tr(context, 'financeRecoveryDiscard'),
                  tr(context, 'financeRecoveryDiscardHelp'),
                ) ||
                !mounted)) {
          return;
        }
        await app.finance.finishSettlement(
          id,
          generation: generation,
          discard: discard,
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          recovery = app.finance.settlementRecovery();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financeRecoveryTitle',
    _financeLoaded(
      recovery,
      (row) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) Text(_error(context, error)),
          if (row == null)
            Text(tr(context, 'financeRecoveryEmpty'))
          else ...[
            Text(
              tr(
                context,
                row.request.reverses == null
                    ? 'financePayout'
                    : 'financePayoutReverse',
              ),
            ),
            Text(row.request.evidence),
            Text(
              tr(context, switch (row.state) {
                'committed' => 'financeManualSaved',
                'failed' => 'financeRecoveryFailed',
                _ => 'financeRecoveryPending',
              }),
            ),
            if (row.state == 'committed')
              FilledButton(
                onPressed: busy ? null : () => _act(row.id),
                child: Text(tr(context, 'financeRecoveryAcknowledge')),
              )
            else ...[
              FilledButton(
                onPressed: busy ? null : () => _act(row.id, retry: true),
                child: Text(tr(context, 'financeRecoveryRetry')),
              ),
              TextButton(
                onPressed: busy ? null : () => _act(row.id, discard: true),
                child: Text(tr(context, 'financeRecoveryDiscard')),
              ),
            ],
          ],
        ],
      ),
    ),
  );
}

String _settlementCapabilityLabel(FinanceSettlementCapability capability) =>
    switch (capability) {
      FinanceSettlementCapability.settlement => 'financePayout',
      FinanceSettlementCapability.batch => 'financePayoutBatch',
      FinanceSettlementCapability.partial => 'financePayoutPartial',
      FinanceSettlementCapability.balance => 'financeReconciliation',
      FinanceSettlementCapability.matching => 'financePayoutMatching',
      FinanceSettlementCapability.discrepancy => 'financePayoutReview',
      FinanceSettlementCapability.expectation => 'financePayoutExpectation',
    };

class _SettlementSettings extends StatefulWidget {
  const _SettlementSettings();
  @override
  State<_SettlementSettings> createState() => _SettlementSettingsState();
}

class _SettlementSettingsState extends State<_SettlementSettings> {
  late final app = context.read<AppServices>();
  late var info = _settlementOverview(app);
  bool busy = false;
  Object? error;

  Future<void> _set(_SettlementOverview data, int flags) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.saveSettlementFlags(
        flags,
        expected: data.flags,
        generation: data.summary.generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) setState(() => info = _settlementOverview(app));
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayoutPolicy',
    _financeLoaded(
      info,
      (data) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final capability in FinanceSettlementCapability.values)
            SwitchListTile(
              title: Text(tr(context, _settlementCapabilityLabel(capability))),
              value: data.flags & capability.bit != 0,
              onChanged: busy
                  ? null
                  : (_) => _set(data, data.flags ^ capability.bit),
            ),
          if (error != null) Text(_error(context, error)),
          const Divider(),
          Text(tr(context, 'financePayoutProviders')),
          for (final account in data.summary.accounts.where(
            (a) => a['kind'] == 'pending' && a['archived'] == 0,
          ))
            ListTile(
              title: Text(account['name'] as String),
              onTap: () async {
                await _open<void>(context, _ProviderSettings(data, account));
                if (mounted) setState(() => info = _settlementOverview(app));
              },
            ),
          ListTile(
            title: Text(tr(context, 'financeAccounts')),
            onTap: () => _open<void>(
              context,
              const FinanceScreen(section: FinanceSection.accounts),
            ),
          ),
          ListTile(
            title: Text(tr(context, 'financeMapping')),
            onTap: () => _open<void>(
              context,
              const FinanceScreen(section: FinanceSection.mapping),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProviderSettings extends StatefulWidget {
  const _ProviderSettings(this.data, this.account);
  final _SettlementOverview data;
  final Map<String, Object?> account;
  @override
  State<_ProviderSettings> createState() => _ProviderSettingsState();
}

class _ProviderSettingsState extends State<_ProviderSettings> {
  late final previous = widget.data.providers
      .where((row) => row['account_id'] == widget.account['id'])
      .singleOrNull;
  late String? destination = previous?['destination_archived'] == 0
      ? previous!['destination_id'] as String
      : null;
  late final due = TextEditingController(
    text: previous?['due_days']?.toString(),
  );
  bool busy = false;
  Object? error;

  @override
  void dispose() {
    due.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.read<AppServices>();
    final target = destination;
    if (target == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final days = due.text.trim().isEmpty
          ? null
          : int.tryParse(due.text.trim());
      if (days == null && due.text.trim().isNotEmpty) {
        throw const AppError('financeInvalid');
      }
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.saveSettlementProvider(
        widget.account['id'] as String,
        target,
        dueDays: days,
        revision: previous?['revision'] as int? ?? 0,
        generation: widget.data.summary.generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayoutProvider',
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(widget.account['name'] as String),
        DropdownButtonFormField<String>(
          initialValue: destination,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(context, 'financeMapping')),
          items: [
            for (final a in widget.data.summary.accounts.where(
              (row) =>
                  row['archived'] == 0 &&
                  ['bank', 'wallet'].contains(row['kind']),
            ))
              DropdownMenuItem(
                value: a['id'] as String,
                child: Text(a['name'] as String),
              ),
          ],
          onChanged: busy
              ? null
              : (value) => setState(() => destination = value),
        ),
        ManagedTextField(
          controller: due,
          enabled: !busy,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: tr(context, 'financePayoutExpectation'),
          ),
        ),
        if (error != null) Text(_error(context, error)),
        FilledButton(
          onPressed: busy || destination == null ? null : _save,
          child: Text(tr(context, 'save')),
        ),
      ],
    ),
  );
}

class _ReconciliationScreen extends StatefulWidget {
  const _ReconciliationScreen();
  @override
  State<_ReconciliationScreen> createState() => _ReconciliationScreenState();
}

class _ReconciliationScreenState extends State<_ReconciliationScreen> {
  late final app = context.read<AppServices>();
  late final info = _settlementOverview(app);
  late var differences = app.finance.settlementDifferences();

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financeReconciliation',
    _financeLoaded(
      info,
      (data) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (data.summary.opening == null)
            Text(tr(context, 'financeSetupHint'))
          else
            for (final account in data.summary.accounts)
              ListTile(
                title: Text(account['name'] as String),
                subtitle: Text(_name(context, account['kind'])),
                onTap: () =>
                    _open<void>(context, _AccountReconciliation(data, account)),
              ),
          if (app.finance.settlementAuditEnabled)
            _PayoutDifferenceTile(
              differences,
              data.summary.currency,
              onTap: () async {
                await _open<void>(context, const _SettlementScreen());
                if (mounted) {
                  setState(
                    () => differences = app.finance.settlementDifferences(),
                  );
                }
              },
            ),
          ListTile(
            title: Text(tr(context, 'financePayoutPolicy')),
            onTap: () => _open<void>(context, const _SettlementSettings()),
          ),
        ],
      ),
    ),
  );
}

class _AccountReconciliation extends StatefulWidget {
  const _AccountReconciliation(this.data, this.account);
  final _SettlementOverview data;
  final Map<String, Object?> account;
  @override
  State<_AccountReconciliation> createState() => _AccountReconciliationState();
}

class _AccountReconciliationState extends State<_AccountReconciliation> {
  late final app = context.read<AppServices>();
  String get account => widget.account['id'] as String;
  late var history = app.finance.reconciliationHistory(account);
  static const _padding = EdgeInsets.all(16);

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financeReconciliation',
    ListView(
      padding: _padding,
      children: [
        Text(
          widget.account['name'] as String,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (widget.data.flags & FinanceSettlementCapability.balance.bit != 0)
          FilledButton(
            onPressed: () async {
              await _open<void>(context, _ReconciliationForm(widget.account));
              if (mounted) {
                setState(
                  () => history = app.finance.reconciliationHistory(account),
                );
              }
            },
            child: Text(tr(context, 'financeReconciliationObservation')),
          ),
        _financeLoaded(
          history,
          (rows) => Column(
            children: [
              if (rows.isEmpty) Text(tr(context, 'financeRecoveryEmpty')),
              for (final row in rows)
                ListTile(
                  title: Text(
                    app.management.clock.displayTime(
                      row['source_at'] as int,
                      row['time_zone'] as String,
                    ),
                  ),
                  subtitle: Text(
                    [
                      '${tr(context, 'financeReconciliationActual')} ${moneyLabel(context, row['actual'] as int, currency: widget.data.summary.currency)}',
                      if (row['recorded_micros'] case final String recorded)
                        '${tr(context, 'financePayoutDifference')} ${_balance(context, BigInt.from(row['actual'] as int) * _microsUnit - BigInt.parse(recorded), widget.data.summary.currency)}'
                      else
                        tr(context, 'financeReconciliationUnknown'),
                      if ((row['note'] as String).isNotEmpty)
                        row['note'] as String,
                    ].join('\n'),
                  ),
                  onTap: () async {
                    final comparison = app.finance.recompareReconciliation(
                      row['id'] as String,
                    );
                    await _open<void>(
                      context,
                      _financeWorkspace(
                        context,
                        'financeReconciliation',
                        _financeLoaded(
                          comparison,
                          (value) => ListView(
                            padding: _padding,
                            children: [
                              Text(
                                tr(context, 'financeReconciliationRecorded'),
                              ),
                              Text(
                                value.recorded == null
                                    ? tr(
                                        context,
                                        'financeReconciliationUnknown',
                                      )
                                    : _balance(
                                        context,
                                        value.recorded!,
                                        value.currency,
                                      ),
                              ),
                              if (value.recorded?.toString() !=
                                  row['recorded_micros']) ...[
                                Text(
                                  tr(context, 'financeReconciliationChanged'),
                                ),
                                if (row['recorded_micros']
                                    case final String stored)
                                  Text(
                                    _balance(
                                      context,
                                      BigInt.parse(stored),
                                      value.currency,
                                    ),
                                  ),
                              ],
                              if (app.finance.settlementRefinementEnabled ||
                                  widget.data.flags &
                                          FinanceSettlementCapability
                                              .matching
                                              .bit !=
                                      0)
                                ListTile(
                                  title: Text(
                                    tr(context, 'financeReconciliationLink'),
                                  ),
                                  onTap: () => _open<void>(
                                    context,
                                    _StatementScreen(
                                      widget.account,
                                      observation: row['id'] as String,
                                      fixedAt:
                                          widget.data.flags &
                                                  FinanceSettlementCapability
                                                      .matching
                                                      .bit ==
                                              0
                                          ? row['source_at'] as int
                                          : null,
                                      allowNew:
                                          widget.data.flags &
                                                  FinanceSettlementCapability
                                                      .matching
                                                      .bit !=
                                              0 ||
                                          row['recorded_micros'] is String &&
                                              row['recorded_micros'] !=
                                                  (BigInt.from(
                                                            row['actual']
                                                                as int,
                                                          ) *
                                                          _microsUnit)
                                                      .toString(),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              if (rows.length == 25)
                TextButton(
                  onPressed: () => setState(
                    () => history = app.finance.reconciliationHistory(
                      account,
                      beforeAt: rows.last['source_at'] as int,
                      beforeId: rows.last['id'] as String,
                    ),
                  ),
                  child: Text(tr(context, 'loadMore')),
                ),
            ],
          ),
        ),
        if (app.finance.settlementAuditEnabled ||
            widget.data.flags & FinanceSettlementCapability.matching.bit != 0)
          ListTile(
            title: Text(tr(context, 'financeStatementEvidence')),
            leading: const Icon(Icons.receipt_long_outlined),
            onTap: () => _open<void>(
              context,
              _StatementScreen(
                widget.account,
                allowNew:
                    widget.data.flags &
                        FinanceSettlementCapability.matching.bit !=
                    0,
              ),
            ),
          ),
        ListTile(
          title: Text(tr(context, 'financeReconciliationRecordMovement')),
          onTap: () => _open<void>(
            context,
            const FinanceScreen(section: FinanceSection.manual),
          ),
        ),
      ],
    ),
  );
}

class _ReconciliationForm extends StatefulWidget {
  const _ReconciliationForm(this.account);
  final Map<String, Object?> account;
  @override
  State<_ReconciliationForm> createState() => _ReconciliationFormState();
}

class _ReconciliationFormState extends State<_ReconciliationForm> {
  late final app = context.read<AppServices>();
  late final zone = app.finance.manualPolicy().then((p) => p.zone);
  late int at = app.management.clock.milliseconds;
  final id = const IdGenerator().next().value;
  final actual = TextEditingController(),
      note = TextEditingController(),
      reference = TextEditingController();
  FinanceComparison? comparison;
  String? session;
  late final counts = app.finance.reconciliationDrawerCounts();
  bool busy = false;
  Object? error;
  CurrencyPolicy get currency =>
      CurrencyPolicy.forCode(widget.account['currency_code'] as String);
  int _actual() {
    if (comparison?.physicalActual case final value?) return value;
    final raw = actual.text.trim();
    final minus = raw.startsWith('-');
    return (minus ? -1 : 1) *
        moneyCodec(
          context,
          currency: currency,
        ).parse(minus ? raw.substring(1) : raw).amountMinor;
  }

  @override
  void dispose() {
    actual.dispose();
    note.dispose();
    reference.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool save}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (save) {
        final value = _actual();
        final preview = comparison!;
        if (!await _authorizeFinance(context) || !mounted) return;
        await app.finance.saveReconciliation(
          id,
          preview,
          actual: value,
          reference: reference.text,
          note: note.text,
          proof: app.management.claimFresh(financePurpose),
        );
        if (mounted) Navigator.pop(context);
      } else {
        final preview = await app.finance.previewReconciliation(
          widget.account['id'] as String,
          at,
          drawerSession: session,
        );
        if (mounted) setState(() => comparison = preview);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? const AppError('financeInvalid')
              : e,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = comparison;
    BigInt? gap;
    if (preview?.recorded case final balance?) {
      try {
        gap = BigInt.from(_actual()) * _microsUnit - balance;
      } on FormatException {
        /* Amount still being entered. */
      }
    }
    return _financeWorkspace(
      context,
      'financeReconciliationObservation',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(context, 'financeReconciliationHelp')),
          if (session == null)
            _financeLoaded(
              zone,
              (value) => ListTile(
                title: Text(tr(context, 'financeEffectiveDate')),
                subtitle: Text(app.management.clock.displayTime(at, value)),
                onTap: busy
                    ? null
                    : () async {
                        try {
                          final picked = await _financeTime(
                            context,
                            app.management.clock,
                            at,
                            value,
                          );
                          if (mounted && picked != null) {
                            setState(() {
                              at = picked;
                              comparison = null;
                            });
                          }
                        } on FormatException {
                          if (mounted) {
                            setState(
                              () => error = const AppError('financeInvalid'),
                            );
                          }
                        }
                      },
              ),
            ),
          if (widget.account['kind'] == 'drawer')
            _financeLoaded(
              counts,
              (rows) => DropdownButtonFormField<String>(
                initialValue: session,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'financeReconciliationDrawerCount'),
                ),
                items: [
                  DropdownMenuItem(
                    value: null,
                    child: Text(tr(context, 'financeReconciliationActual')),
                  ),
                  for (final row in rows)
                    DropdownMenuItem(
                      value: row['session_id'] as String,
                      child: Text(
                        '${row['store_day']} · ${row['session_id'].toString().substring(0, 8)}',
                      ),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (value) => setState(() {
                        session = value;
                        comparison = null;
                        at = value == null
                            ? app.management.clock.milliseconds
                            : rows.singleWhere(
                                    (r) => r['session_id'] == value,
                                  )['created_at']
                                  as int;
                      }),
              ),
            ),
          if (session == null)
            ManagedTextField(
              controller: actual,
              enabled: !busy,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: tr(context, 'financeReconciliationActual'),
              ),
            ),
          if (preview != null) ...[
            if (preview.physicalActual case final value?)
              ListTile(
                title: Text(tr(context, 'financeReconciliationActual')),
                subtitle: Text(moneyLabel(context, value, currency: currency)),
              ),
            if (preview.physicalExpected case final value?)
              ListTile(
                title: Text(tr(context, 'financeReconciliationExpected')),
                subtitle: Text(moneyLabel(context, value, currency: currency)),
              ),
            ListTile(
              title: Text(tr(context, 'financeReconciliationRecorded')),
              subtitle: Text(
                preview.recorded == null
                    ? tr(context, 'financeReconciliationUnknown')
                    : _balance(context, preview.recorded!, currency),
              ),
            ),
            if (gap != null)
              Text(
                gap == BigInt.zero
                    ? tr(context, 'financeReconciliationSame')
                    : '${tr(context, 'financePayoutDifference')} ${_balance(context, gap, currency)}',
              ),
            for (final (key, controller, limit) in [
              ('financePayoutReference', reference, 120),
              ('financeManualNote', note, 1000),
            ])
              ManagedTextField(
                controller: controller,
                enabled: !busy,
                maxLength: limit,
                decoration: InputDecoration(labelText: tr(context, key)),
              ),
          ],
          if (error != null) Text(_error(context, error)),
          FilledButton(
            onPressed: busy ? null : () => _submit(save: preview != null),
            child: Text(
              tr(context, preview == null ? 'financeManualProceed' : 'save'),
            ),
          ),
        ],
      ),
    );
  }
}
