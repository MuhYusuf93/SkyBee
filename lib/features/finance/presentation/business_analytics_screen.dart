part of 'finance_screen.dart';

class BusinessAnalyticsScreen extends StatelessWidget {
  const BusinessAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _AnalyticsPage());
}

class _AnalyticsPage extends StatefulWidget {
  const _AnalyticsPage();

  @override
  State<_AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<_AnalyticsPage> {
  late final app = context.read<AppServices>();
  Future<AnalyticsSnapshot>? data;
  AnalyticsView view = AnalyticsView.overview;
  AnalyticsDate date = AnalyticsDate.month;
  BusinessPeriod? custom;
  bool priorYear = false;
  int? session;
  BusinessFilter filter = emptyBusinessFilter;
  AnalyticsGrouping grouping = AnalyticsGrouping.product;
  AnalyticsRank rank = AnalyticsRank.sales;
  String search = '', unit = 'pcs';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<ManagementSessionProvider>();
    if (auth.unlocked && auth.service.generation != session) {
      session = auth.service.generation;
      _load();
    }
  }

  void _load() => data = app.finance.analytics(
    view,
    date: date,
    custom: custom,
    priorYear: priorYear,
    filter: filter,
    grouping: grouping,
    rank: rank,
    search: search,
    unit: unit,
  );

  void _choose(AnalyticsView value) => setState(() {
    view = value;
    filter = emptyBusinessFilter;
    _load();
  });

  Future<void> _date(AnalyticsSnapshot snapshot, AnalyticsDate value) async {
    if (value == AnalyticsDate.custom) {
      final s = snapshot.current;
      final choice = await chooseFinancialDates(
        context,
        zone: s.zone,
        start: app.management.clock.dayStart(s.period.first, s.zone),
        end: app.management.clock.dayStart(
          s.period.last,
          s.zone,
          nextDay: true,
        ),
      );
      if (!mounted || choice == null) return;
      custom = (first: choice.$1, last: choice.$2);
    } else {
      custom = null;
    }
    setState(() {
      date = value;
      _load();
    });
  }

  String label(String key) =>
      tr(context, 'analytics${key[0].toUpperCase()}${key.substring(1)}');

  Future<void> _settings() async {
    await _open<void>(context, const BusinessAnalyticsSettingsScreen());
    if (mounted) _choose(AnalyticsView.overview);
  }

  void _source(
    AnalyticsSnapshot s,
    BusinessMetric metric, {
    BusinessGroup? group,
  }) {
    final report = switch (metric) {
      BusinessMetric.expense ||
      BusinessMetric.fee ||
      BusinessMetric.income => BusinessReport.income,
      BusinessMetric.operating ||
      BusinessMetric.investing ||
      BusinessMetric.financing ||
      BusinessMetric.netMovement => BusinessReport.cash,
      BusinessMetric.pending ||
      BusinessMetric.receivable ||
      BusinessMetric.supplierPayable ||
      BusinessMetric.payout ||
      BusinessMetric.supplierCredit => BusinessReport.obligations,
      _ => BusinessReport.overview,
    };
    if (!BusinessReports.enabled(report, s.current.flags)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(label('sourceUnavailable'))));
      return;
    }
    if (group != null ||
        s.current.report == report && businessDrillMetrics.contains(metric)) {
      _open<void>(context, _BusinessDetails(s.current, metric, group: group));
    } else {
      _open<void>(
        context,
        BusinessReportScreen(report: report, period: s.current.period),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(label('title')),
      actions: [
        IconButton(
          onPressed: () => setState(_load),
          icon: const Icon(Icons.refresh),
          tooltip: MaterialLocalizations.of(
            context,
          ).refreshIndicatorSemanticLabel,
        ),
        IconButton(
          onPressed: _settings,
          icon: const Icon(Icons.settings),
          tooltip: label('settings'),
        ),
      ],
    ),
    body: FutureBuilder<AnalyticsSnapshot>(
      future: data,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final s = result.data;
        if (s == null) {
          return Center(child: Text(_error(context, result.error)));
        }
        if (!s.enabled) return Center(child: Text(label('unavailable')));
        final text = AnalyticsText(
          AppLocalizations.of(context)!,
          app.management.clock,
          s,
        );
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              key: PageStorageKey('analytics-${s.view.name}'),
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final option in AnalyticsView.values)
                      if (BusinessAnalytics.viewAllowed(option, s.policy.flags))
                        ChoiceChip(
                          key: ValueKey('analytics-view-${option.name}'),
                          label: Text(label(option.name)),
                          selected: view == option,
                          onSelected: (_) => _choose(option),
                        ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButton<AnalyticsDate>(
                        value: date,
                        isExpanded: true,
                        items: [
                          for (final item in AnalyticsDate.values)
                            DropdownMenuItem(
                              value: item,
                              child: Text(
                                tr(context, 'businessReportDate_${item.name}'),
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) _date(s, value);
                        },
                      ),
                    ),
                    if (s.current.exportEnabled)
                      PopupMenuButton<BusinessReportFormat>(
                        tooltip: label('exportSummary'),
                        icon: const Icon(Icons.download),
                        onSelected: (format) => _open<void>(
                          context,
                          _BusinessExport.analytics(s, format),
                        ),
                        itemBuilder: (_) => [
                          for (final format in BusinessReportFormat.values)
                            PopupMenuItem(
                              value: format,
                              child: Text(
                                tr(
                                  context,
                                  format == BusinessReportFormat.pdf
                                      ? 'businessReportExportPdf'
                                      : 'businessReportExportCsv',
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                Text(
                  '${text.datePeriod(s.current.period)} · ${s.current.zone} · ${s.current.currency.code}',
                ),
                if (s.periods.prior case final prior?)
                  Text('${label('prior')} ${text.datePeriod(prior)}')
                else
                  Text(label('noComparison')),
                if (s.periods.excludedToday) Text(label('completedDays')),
                if (s.periods.unequalCalendarPeriods)
                  Text(label('unequalCalendarPeriods')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label('priorYear')),
                  value: priorYear,
                  onChanged: (value) => setState(() {
                    priorYear = value;
                    _load();
                  }),
                ),
                if (view == AnalyticsView.overview && s.insights.isNotEmpty)
                  ..._insights(text),
                for (final metric in text.metrics) _metric(text, metric),
                if (text.report.notes.isNotEmpty)
                  ExpansionTile(
                    key: const PageStorageKey('analytics-scope-notes'),
                    title: Text(label('scopeNotes')),
                    tilePadding: EdgeInsets.zero,
                    children: [
                      for (final note in text.report.notes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(note),
                        ),
                    ],
                  ),
                for (final ratio in text.ratios)
                  ListTile(
                    title: Text(ratio.label),
                    subtitle: Text(ratio.display),
                  ),
                for (final row in text.combinedCosts)
                  ListTile(title: Text(row.label), subtitle: Text(row.display)),
                if (view == AnalyticsView.cash ||
                    view == AnalyticsView.obligations)
                  Text(label('creditShareNote')),
                for (final fact in s.extra.entries)
                  ListTile(
                    title: Text(label(fact.key)),
                    subtitle: Text(text.money(fact.value)),
                  ),
                if (s.trend.isNotEmpty)
                  _AnalyticsTrend(
                    text,
                    onOpen: (period) => _open<void>(
                      context,
                      BusinessReportScreen(
                        report:
                            view == AnalyticsView.cash &&
                                BusinessReports.enabled(
                                  BusinessReport.cash,
                                  s.current.flags,
                                )
                            ? BusinessReport.cash
                            : BusinessReport.overview,
                        period: period,
                      ),
                    ),
                  ),
                if (view == AnalyticsView.profitability && s.profit != null)
                  ..._profit(text),
                if (view == AnalyticsView.expenses && s.current.activeAtCutoff)
                  ..._expenses(text),
                if (view == AnalyticsView.cash)
                  for (final balance in text.report.shownBalances)
                    ListTile(
                      title: Text(text.report.account(balance)),
                      subtitle: Text(
                        text.report.balanceLines(balance).join('\n'),
                      ),
                      onTap:
                          s.current.accounts.containsKey(balance.key) &&
                              businessAvailableFundsKind(balance.kind) &&
                              BusinessReports.enabled(
                                BusinessReport.cash,
                                s.current.flags,
                              )
                          ? () => _open<void>(
                              context,
                              _BusinessDetails(
                                s.current,
                                BusinessMetric.funds,
                                account: balance.key,
                              ),
                            )
                          : null,
                    ),
                if (view == AnalyticsView.obligations &&
                    s.current.activeAtCutoff)
                  ..._obligations(text),
                if (view == AnalyticsView.targets ||
                    view == AnalyticsView.overview && s.targets.isNotEmpty)
                  ..._targets(text),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _metric(AnalyticsText text, BusinessMetric metric) {
    final s = text.snapshot;
    final item = text.metricRow(metric);
    final prior = s.row(metric, previous: true);
    return ListTile(
      title: Text(item.label),
      subtitle: Text(
        [
          if (metric == BusinessMetric.observed)
            '${s.row(metric)?.count ?? 0}'
          else
            item.display,
          if (metric == BusinessMetric.gross &&
              s.summary.coverage?.coverageTenths != null)
            '${text.t('businessReportCoverage')} ${text.fraction(BigInt.from(s.summary.coverage!.coverageTenths!), 1)}%',
          if (prior != null && metric != BusinessMetric.observed)
            '${label('prior')} ${text.report.row(prior)}',
          if (prior != null && metric != BusinessMetric.observed)
            '${label('change')} ${text.change(metric)}',
        ].join('\n'),
      ),
      onTap: () => _source(s, metric),
    );
  }

  List<Widget> _insights(AnalyticsText text) => [
    Text(label('insights'), style: Theme.of(context).textTheme.titleMedium),
    for (final insight in text.snapshot.insights)
      Card(
        child: ListTile(
          title: Text(label(insight.name)),
          subtitle: Text(switch (insight) {
            AnalyticsInsight.risingSalesFallingResult =>
              '${text.change(BusinessMetric.sales)} · ${text.change(BusinessMetric.result)}',
            AnalyticsInsight.salesChange => text.change(BusinessMetric.sales),
            AnalyticsInsight.marginDecline =>
              '${label('marginPoints')} ${text.fraction(text.snapshot.marginChange!, 2)}',
            AnalyticsInsight.expenseIncrease => text.change(
              BusinessMetric.expense,
            ),
            AnalyticsInsight.operatingCash => text.money(
              text.snapshot.extra['operatingCash'],
            ),
            AnalyticsInsight.discrepancy =>
              text.metricRow(BusinessMetric.supportedDifference).display,
            _ => text.datePeriod(text.snapshot.current.period),
          }),
          onTap: () => switch (insight) {
            AnalyticsInsight.expenseIncrease => _choose(AnalyticsView.expenses),
            AnalyticsInsight.operatingCash => _choose(AnalyticsView.cash),
            AnalyticsInsight.discrepancy || AnalyticsInsight.overdueSuppliers =>
              _choose(AnalyticsView.obligations),
            AnalyticsInsight.budget => _choose(AnalyticsView.targets),
            _ => _source(text.snapshot, BusinessMetric.sales),
          },
        ),
      ),
  ];

  List<Widget> _profit(AnalyticsText text) => [
    Text(label('currentClassification')),
    Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        DropdownButton<AnalyticsGrouping>(
          value: grouping,
          items: [
            for (final item in AnalyticsGrouping.values)
              DropdownMenuItem(value: item, child: Text(label(item.name))),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                grouping = value;
                _load();
              });
            }
          },
        ),
        DropdownButton<AnalyticsRank>(
          value: rank,
          items: [
            for (final item in AnalyticsRank.values)
              DropdownMenuItem(
                value: item,
                child: Text(label('${item.name}Rank')),
              ),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() {
                rank = value;
                _load();
              });
            }
          },
        ),
      ],
    ),
    TextFormField(
      initialValue: search,
      decoration: InputDecoration(
        labelText: MaterialLocalizations.of(context).searchFieldLabel,
      ),
      onFieldSubmitted: (value) => setState(() {
        search = value;
        _load();
      }),
    ),
    if (rank == AnalyticsRank.quantity)
      TextFormField(
        initialValue: unit,
        decoration: InputDecoration(labelText: label('unitFilter')),
        onFieldSubmitted: (value) => setState(() {
          unit = value.trim();
          _load();
        }),
      ),
    _AnalyticsProfitRows(key: ObjectKey(text.snapshot), text: text),
  ];

  List<Widget> _expenses(AnalyticsText text) {
    final s = text.snapshot;
    final groups = s.current.groups;
    final previous = {
      for (final g in s.prior?.groups ?? const <BusinessGroup>[])
        (g.metric, g.account, g.category, g.name, g.seed): g,
    };
    final current = {
      for (final g in groups)
        (g.metric, g.account, g.category, g.name, g.seed): g,
    };
    final selected = {...previous, ...current}.values.toList();
    BigInt change(BusinessGroup g) {
      final key = (g.metric, g.account, g.category, g.name, g.seed);
      return (current[key]?.micros ?? BigInt.zero) -
          (previous[key]?.micros ?? BigInt.zero);
    }

    selected.sort((a, b) => change(b).abs().compareTo(change(a).abs()));
    return [
      DropdownButton<String>(
        value: filter.account ?? '',
        isExpanded: true,
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(tr(context, 'businessReportAccount')),
          ),
          for (final entry in s.current.accounts.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: (value) => setState(() {
          filter = (
            account: value == '' ? null : value,
            category: filter.category,
            kind: null,
            status: null,
          );
          _load();
        }),
      ),
      DropdownButton<String>(
        value: filter.category ?? '',
        isExpanded: true,
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(tr(context, 'businessReportCategory')),
          ),
          for (final entry in s.current.categories.entries)
            DropdownMenuItem(value: entry.key, child: Text(entry.value)),
        ],
        onChanged: (value) => setState(() {
          filter = (
            account: filter.account,
            category: value == '' ? null : value,
            kind: null,
            status: null,
          );
          _load();
        }),
      ),
      for (final group in selected)
        ListTile(
          title: Text(
            '${text.report.metric(group.metric)} · ${text.report.category(group.name, group.seed)}',
          ),
          subtitle: Text(
            [
              ?s.current.accounts[group.account],
              text.money(
                current[(
                          group.metric,
                          group.account,
                          group.category,
                          group.name,
                          group.seed,
                        )]
                        ?.micros ??
                    BigInt.zero,
              ),
              if (s.prior?.activeAtCutoff == true &&
                  !s.current.crossesCutover &&
                  !s.prior!.crossesCutover)
                '${label('change')} ${text.money(change(group))}',
            ].join('\n'),
          ),
          onTap:
              current.containsKey((
                group.metric,
                group.account,
                group.category,
                group.name,
                group.seed,
              ))
              ? () => _source(s, group.metric, group: group)
              : null,
        ),
    ];
  }

  List<Widget> _obligations(AnalyticsText text) => [
    Text(label('receivableAgeNote')),
    ExpansionTile(
      key: const PageStorageKey('analytics-supplier-aging'),
      title: Text(label('supplierAging')),
      children: [
        for (final bucket in AnalyticsAging.values)
          ListTile(
            title: Text(label(bucket.name)),
            subtitle: Text(
              text.money(text.snapshot.aging[bucket] ?? BigInt.zero),
            ),
          ),
      ],
    ),
    for (final provider in text.snapshot.providers)
      ExpansionTile(
        key: PageStorageKey(('analytics-provider', provider.key)),
        title: Text(provider.name),
        children: [
          ListTile(
            title: Text(text.report.metric(BusinessMetric.pending)),
            subtitle: Text(
              text.money(provider.pendingKnown ? provider.pending : null),
            ),
          ),
          ListTile(
            title: Text(text.report.metric(BusinessMetric.payout)),
            subtitle: Text(text.money(provider.received)),
          ),
          ListTile(
            title: Text(text.report.metric(BusinessMetric.fee)),
            subtitle: Text(text.money(provider.fees)),
          ),
          ListTile(
            title: Text(label('feeRatio')),
            subtitle: Text(
              text.percent(
                analyticsPercent(
                  provider.supportedFees,
                  provider.supportedFeeBasis,
                ),
              ),
            ),
          ),
          ListTile(
            title: Text(label('delay')),
            subtitle: Text(
              provider.delayTenthsDays == null
                  ? text.report.state(BusinessValueState.unknown)
                  : text.fraction(provider.delayTenthsDays!, 1),
            ),
          ),
          ListTile(
            title: Text(label('pendingWithoutDate')),
            subtitle: Text(
              text.money(
                provider.pendingKnown ? provider.expectedDateUnknown : null,
              ),
            ),
          ),
        ],
      ),
    Text(label('feeUnsupported')),
  ];

  List<Widget> _targets(AnalyticsText text) {
    final s = text.snapshot;
    return [
      if (s.targetMonth == null)
        Text(label('targetMonthOnly'))
      else
        Text(s.targetMonth!),
      if (s.targetMonth != null && view == AnalyticsView.targets)
        for (final metric in AnalyticsTarget.values)
          if (metric.option.inFlags(s.policy.flags))
            ListTile(
              title: Text(
                label(
                  'target${metric.name[0].toUpperCase()}${metric.name.substring(1)}',
                ),
              ),
              subtitle: Text(
                s.targets[metric] == null
                    ? label('targetUnset')
                    : text.money(s.targets[metric]!.target),
              ),
              trailing: const Icon(Icons.edit),
              onTap: () => _editTarget(text, metric),
            ),
      for (final row in text.targetRows)
        ListTile(title: Text(row.label), subtitle: Text(row.display)),
      if (AnalyticsOption.projection.inFlags(s.policy.flags) &&
          s.projection == null)
        Text(label('projectionUnavailable')),
    ];
  }

  Future<void> _editTarget(AnalyticsText text, AnalyticsTarget metric) async {
    final s = text.snapshot;
    final currency = s.current.currency;
    final codec = moneyCodec(context, currency: currency);
    final old = s.targets[metric]?.target;
    final amount = TextEditingController(
      text: old == null
          ? ''
          : codec.formatSignedMinor(old ~/ _microsUnit).split(' ').last,
    );
    final button = MaterialLocalizations.of(context);
    ({int? value})? change;
    try {
      change = await showDialog<({int? value})>(
        context: context,
        builder: (dialog) => StatefulBuilder(
          builder: (dialog, update) {
            int? read() {
              try {
                final minor = codec.parse(amount.text).amountMinor;
                return minor == 0 && !metric.allowsZero ? null : minor;
              } on Object {
                return null;
              }
            }

            return AlertDialog(
              title: Text('${label('setTarget')} · ${s.targetMonth}'),
              content: TextField(
                controller: amount,
                keyboardType: TextInputType.numberWithOptions(
                  decimal: currency.scale > 0,
                ),
                onChanged: (_) => update(() {}),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: Text(button.cancelButtonLabel),
                ),
                if (old != null)
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, (value: null)),
                    child: Text(label('targetUnset')),
                  ),
                FilledButton(
                  onPressed: read() == null
                      ? null
                      : () => Navigator.pop(dialog, (value: read())),
                  child: Text(button.okButtonLabel),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      amount.dispose();
    }
    if (change == null || !mounted) return;
    try {
      if (!await freshAuthentication(
            context,
            financePurpose,
            waitForExit: true,
          ) ||
          !mounted) {
        return;
      }
      await app.finance.saveAnalyticsTarget(
        snapshot: s,
        metric: metric,
        minor: change.value,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) setState(_load);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_error(context, error))));
      }
    }
  }
}

class _AnalyticsProfitRows extends StatefulWidget {
  const _AnalyticsProfitRows({super.key, required this.text});
  final AnalyticsText text;

  @override
  State<_AnalyticsProfitRows> createState() => _AnalyticsProfitRowsState();
}

class _AnalyticsProfitRowsState extends State<_AnalyticsProfitRows> {
  late final rows = widget.text.snapshot.profit!.rows.toList();
  late var next = widget.text.snapshot.profit!.next;
  bool busy = false;

  Future<void> _more() async {
    setState(() => busy = true);
    try {
      final page = await context
          .read<AppServices>()
          .finance
          .analyticsProfitPage(widget.text.snapshot, next!);
      if (mounted) {
        setState(() {
          rows.addAll(page.rows);
          next = page.next;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_error(context, error))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    return Column(
      children: [
        if (rows.isEmpty) Text(text.t('businessReportState_empty')),
        for (final row in rows)
          ExpansionTile(
            key: PageStorageKey(('analytics-group', row.key)),
            title: Text(row.label ?? '—'),
            subtitle: Text(
              '${text.money(row.sales)} · ${text.money(row.gross)}',
            ),
            children: [
              ListTile(
                title: Text(text.name('quantity')),
                subtitle: Text(
                  row.quantity == null ? '—' : '${row.quantity} ${row.unit}',
                ),
              ),
              ListTile(
                title: Text(text.report.metric(BusinessMetric.cost)),
                subtitle: Text(text.money(row.knownCost)),
              ),
              ListTile(
                title: Text(
                  text.report.metric(
                    BusinessMetric.gross,
                    state: row.partial ? BusinessValueState.partial : null,
                  ),
                ),
                subtitle: Text(text.money(row.gross)),
              ),
              ListTile(
                title: Text(
                  text.name(row.partial ? 'partialGrossMargin' : 'grossMargin'),
                ),
                subtitle: Text(text.percent(row.margin)),
              ),
              ListTile(
                title: Text(text.t('businessReportCoverage')),
                subtitle: Text(
                  row.coverageTenths == null
                      ? '—'
                      : '${text.fraction(BigInt.from(row.coverageTenths!), 1)}%',
                ),
              ),
            ],
          ),
        if (next != null)
          TextButton(
            onPressed: busy ? null : _more,
            child: Text(text.t('businessReportMore')),
          ),
      ],
    );
  }
}

class _AnalyticsTrend extends StatelessWidget {
  const _AnalyticsTrend(this.text, {required this.onOpen});
  final AnalyticsText text;
  final ValueChanged<BusinessPeriod> onOpen;

  @override
  Widget build(BuildContext context) {
    final cash = text.snapshot.view == AnalyticsView.cash;
    final points = text.snapshot.trend;
    BigInt? value(AnalyticsTrendPoint point) =>
        cash ? point.cashNet : point.sales.micros;
    final max = points.fold(BigInt.zero, (current, point) {
      final n = value(point)?.abs() ?? BigInt.zero;
      return n > current ? n : current;
    });
    final theme = Theme.of(context);
    return ExpansionTile(
      key: const PageStorageKey('analytics-trend'),
      title: Text(text.name('trend')),
      initiallyExpanded: true,
      children: [
        Text(text.name('chartAmount')),
        for (final point in points)
          ListTile(
            title: Text(text.datePeriod(point.period)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (value(point) case final n? when max > BigInt.zero)
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        for (final negative in [true, false])
                          Expanded(
                            child: Align(
                              alignment: negative
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: n.isNegative == negative
                                    ? ((n.abs() * BigInt.from(1000)) ~/ max)
                                              .toInt() /
                                          1000
                                    : 0,
                                child: ColoredBox(
                                  color: negative
                                      ? theme.colorScheme.tertiary
                                      : theme.colorScheme.primary,
                                  child: const SizedBox(height: 9),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (cash)
                  Text(
                    '${text.name('cashIn')} ${text.money(point.cashIn)} · ${text.name('cashOut')} ${text.money(point.cashOut)} · ${text.name('cashNet')} ${text.money(point.cashNet)}',
                  )
                else
                  Text(
                    '${text.report.row(point.sales)} · ${text.report.row(point.gross)}',
                  ),
              ],
            ),
            onTap: () => onOpen(point.period),
          ),
      ],
    );
  }
}

class BusinessAnalyticsSettingsScreen extends StatelessWidget {
  const BusinessAnalyticsSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _AnalyticsSettings());
}

class _AnalyticsSettings extends StatefulWidget {
  const _AnalyticsSettings();
  @override
  State<_AnalyticsSettings> createState() => _AnalyticsSettingsState();
}

class _AnalyticsSettingsState extends State<_AnalyticsSettings> {
  late final app = context.read<AppServices>();
  late Future<AnalyticsPolicy> policy = app.finance.analyticsPolicy();
  int? edit;
  bool reset = false, busy = false;

  Future<void> _save(AnalyticsPolicy current) async {
    final generation = app.database.generation;
    setState(() => busy = true);
    try {
      if (!await freshAuthentication(
            context,
            financePurpose,
            waitForExit: true,
          ) ||
          !mounted) {
        return;
      }
      await app.finance.saveAnalyticsPolicy(
        reset ? null : edit,
        expected: current,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) {
        setState(() {
          edit = null;
          reset = false;
          policy = app.finance.analyticsPolicy();
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_error(context, error))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'analyticsSettings'))),
    body: FutureBuilder<AnalyticsPolicy>(
      future: policy,
      builder: (context, result) {
        if (result.hasError) {
          return Center(child: Text(_error(context, result.error)));
        }
        final current = result.data;
        if (current == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final flags = reset ? current.defaults : edit ?? current.flags;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final option in AnalyticsOption.values)
              SwitchListTile(
                title: Text(
                  tr(
                    context,
                    'analytics${option.name[0].toUpperCase()}${option.name.substring(1)}Option',
                  ),
                ),
                value: option.inFlags(flags),
                onChanged: busy
                    ? null
                    : (enabled) => setState(() {
                        reset = false;
                        edit = enabled
                            ? flags | option.bit
                            : flags & ~option.bit;
                      }),
              ),
            if (current.override != null || edit != null)
              TextButton(
                onPressed: busy ? null : () => setState(() => reset = true),
                child: Text(tr(context, 'businessReportUsePreset')),
              ),
            FilledButton(
              onPressed: busy || edit == null && !reset
                  ? null
                  : () => _save(current),
              child: Text(MaterialLocalizations.of(context).saveButtonLabel),
            ),
          ],
        );
      },
    ),
  );
}
