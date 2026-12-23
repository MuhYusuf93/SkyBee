part of 'finance_screen.dart';

enum _BusinessDate {
  today,
  yesterday,
  week,
  month,
  previousMonth,
  year,
  custom,
}

CalendarDate _calendar(DateTime date) =>
    CalendarDate(date.toIso8601String().substring(0, 10));

BusinessPeriod _businessPeriod(CalendarDate today, _BusinessDate preset) {
  final now = DateTime.parse('${today.iso}T00:00:00Z');
  final first = switch (preset) {
    _BusinessDate.yesterday => now.subtract(const Duration(days: 1)),
    _BusinessDate.week => now.subtract(Duration(days: now.weekday - 1)),
    _BusinessDate.month => DateTime.utc(now.year, now.month),
    _BusinessDate.previousMonth => DateTime.utc(now.year, now.month - 1),
    _BusinessDate.year => DateTime.utc(now.year),
    _ => now,
  };
  final last = switch (preset) {
    _BusinessDate.yesterday => first,
    _BusinessDate.previousMonth => DateTime.utc(now.year, now.month, 0),
    _ => now,
  };
  return (first: _calendar(first), last: _calendar(last));
}

class BusinessReportScreen extends StatelessWidget {
  const BusinessReportScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _BusinessReportPage());
}

class _BusinessReportPage extends StatefulWidget {
  const _BusinessReportPage();

  @override
  State<_BusinessReportPage> createState() => _BusinessReportPageState();
}

class _BusinessReportPageState extends State<_BusinessReportPage> {
  late final app = context.read<AppServices>();
  late Future<BusinessReportSnapshot> _data;
  BusinessReport _report = BusinessReport.overview;
  _BusinessDate _preset = _BusinessDate.month;
  BusinessPeriod? _period;
  BusinessFilter _filter = emptyBusinessFilter;
  int? _session;
  bool _showFilters = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = context.watch<ManagementSessionProvider>();
    if (session.unlocked && _session != session.service.generation) {
      _session = session.service.generation;
      _load();
    }
  }

  void _load() {
    final report = _report, preset = _preset, filter = _filter;
    final period = _period;
    _data = app.finance.businessReportContext().then((info) {
      final selected = period ?? _businessPeriod(info.today, preset);
      return app.finance.businessReport(
        report,
        report == BusinessReport.position
            ? (first: selected.last, last: selected.last)
            : selected,
        filter: filter,
      );
    });
  }

  void _select(BusinessReport report) => setState(() {
    _report = report;
    _filter = emptyBusinessFilter;
    _showFilters = false;
    _load();
  });

  Future<void> _date(BusinessReportSnapshot data, _BusinessDate value) async {
    if (value != _BusinessDate.custom) {
      setState(() {
        _preset = value;
        _period = null;
        _load();
      });
      return;
    }
    final clock = app.management.clock;
    final dates = await chooseFinancialDates(
      context,
      zone: data.zone,
      start: clock.dayStart(data.period.first, data.zone),
      end: clock.dayStart(data.period.last, data.zone, nextDay: true),
    );
    if (mounted && dates != null) {
      setState(() {
        _preset = value;
        _period = (first: dates.$1, last: dates.$2);
        _load();
      });
    }
  }

  Future<void> _asOf(BusinessReportSnapshot data) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(data.period.last.iso),
      firstDate: DateTime(1900),
      lastDate: DateTime(app.management.clock.now.year + 20, 12, 31),
    );
    if (mounted && date != null) {
      setState(() {
        _period = (first: _calendar(date), last: _calendar(date));
        _preset = _BusinessDate.custom;
        _load();
      });
    }
  }

  void _setFilter(BusinessFilter filter) => setState(() {
    _filter = filter;
    _load();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'businessReportTitle')),
      actions: [
        IconButton(
          onPressed: _session == null ? null : () => setState(_load),
          tooltip: MaterialLocalizations.of(
            context,
          ).refreshIndicatorSemanticLabel,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: _session == null
        ? const Center(child: CircularProgressIndicator())
        : FutureBuilder(
            future: _data,
            builder: (context, result) {
              if (result.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (result.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error(context, result.error)),
                      if (_report != BusinessReport.overview)
                        TextButton(
                          onPressed: () => _select(BusinessReport.overview),
                          child: Text(tr(context, 'businessReport_overview')),
                        ),
                    ],
                  ),
                );
              }
              final data = result.requireData;
              final text = BusinessReportText(
                AppLocalizations.of(context)!,
                app.management.clock,
                data,
              );
              return _reportBody(text);
            },
          ),
  );

  Widget _reportBody(BusinessReportText text) {
    final d = text.snapshot;
    final rows = text.rows;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          key: PageStorageKey('business-report-${d.report.name}'),
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final report in BusinessReport.values)
                  if (BusinessReports.enabled(report, d.flags) &&
                      (report == BusinessReport.overview || d.cutover != null))
                    ChoiceChip(
                      key: ValueKey('business-report-${report.name}'),
                      label: Text(tr(context, 'businessReport_${report.name}')),
                      selected: report == _report,
                      onSelected: (_) => _select(report),
                    ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (d.report == BusinessReport.position)
                  OutlinedButton.icon(
                    onPressed: () => _asOf(d),
                    icon: const Icon(Icons.event),
                    label: Text(tr(context, 'businessReportDate_asOf')),
                  )
                else
                  PopupMenuButton<_BusinessDate>(
                    onSelected: (date) => _date(d, date),
                    tooltip: tr(context, 'm4SelectPeriod'),
                    itemBuilder: (_) => [
                      for (final date in _BusinessDate.values)
                        PopupMenuItem(
                          value: date,
                          child: Text(
                            tr(context, 'businessReportDate_${date.name}'),
                          ),
                        ),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.event_outlined),
                      label: Text(
                        tr(context, 'businessReportDate_${_preset.name}'),
                      ),
                    ),
                  ),
                if (d.activeAtCutoff && d.report == BusinessReport.income)
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _showFilters = !_showFilters),
                    icon: const Icon(Icons.filter_list),
                    label: Text(tr(context, 'businessReportFilters')),
                  ),
                if (d.exportEnabled && d.activeAtCutoff)
                  for (final format in BusinessReportFormat.values)
                    OutlinedButton.icon(
                      onPressed: () =>
                          _open<void>(context, _BusinessExport(d, format)),
                      icon: const Icon(Icons.download_outlined),
                      label: Text(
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
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('${text.period} · ${d.zone} · ${d.currency.code}'),
            ),
            if (_showFilters && d.activeAtCutoff) _filters(d),
            for (final note in text.notes.take(d.activeAtCutoff ? 0 : 1))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(note),
              ),
            for (final asOf in [false, true])
              if (rows.any((r) => businessAsOfMetric(r.metric) == asOf)) ...[
                _section(
                  asOf
                      ? '${tr(context, 'businessReportAsOf')} ${d.period.last.iso}'
                      : tr(context, 'businessReportPeriod'),
                ),
                for (final row in rows.where(
                  (r) => businessAsOfMetric(r.metric) == asOf,
                ))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(text.metric(row.metric, state: row.state)),
                    subtitle: Text(
                      text.row(row),
                      key: ValueKey('business-metric-${row.metric.name}'),
                    ),
                    trailing:
                        businessDrillMetrics.contains(row.metric) &&
                            row.count > 0
                        ? const Icon(Icons.chevron_right)
                        : null,
                    onTap:
                        businessDrillMetrics.contains(row.metric) &&
                            row.count > 0
                        ? () => _open<void>(
                            context,
                            _BusinessDetails(d, row.metric),
                          )
                        : null,
                  ),
              ],
            if (d.report == BusinessReport.income && d.groups.isNotEmpty)
              _BusinessGroups(text),
            if (text.shownBalances.isNotEmpty) _BusinessBalances(text),
            ExpansionTile(
              key: const PageStorageKey('business-coverage'),
              tilePadding: EdgeInsets.zero,
              title: Text(tr(context, 'businessReportCoverage')),
              initiallyExpanded: d.crossesCutover,
              children: [
                for (final note in text.notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(note),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );

  Widget _filters(BusinessReportSnapshot data) {
    Widget field(
      String label,
      String? value,
      Map<String, String> options,
      ValueChanged<String?> changed,
    ) => SizedBox(
      width: 265,
      child: DropdownButtonFormField<String>(
        key: ValueKey((label, value)),
        initialValue: value ?? '',
        decoration: InputDecoration(labelText: tr(context, label)),
        isExpanded: true,
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(tr(context, 'businessReportAll')),
          ),
          if (value != null && !options.containsKey(value))
            DropdownMenuItem(value: value, child: Text(value)),
          for (final entry in options.entries)
            DropdownMenuItem(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => changed(v?.isEmpty == true ? null : v),
      ),
    );
    final f = _filter;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        field(
          'businessReportAccount',
          f.account,
          data.accounts,
          (v) => _setFilter((
            account: v,
            category: f.category,
            kind: f.kind,
            status: f.status,
          )),
        ),
        field(
          'businessReportCategory',
          f.category,
          data.categories,
          (v) => _setFilter((
            account: f.account,
            category: v,
            kind: f.kind,
            status: f.status,
          )),
        ),
        field(
          'businessReportType',
          f.kind,
          {
            for (final kind in [
              'income',
              'expense',
              'sale',
              'saleReturn',
              'saleReversal',
              'settlement',
              'settlementReversal',
              'refundFee',
            ])
              kind: _name(context, kind),
          },
          (v) => _setFilter((
            account: f.account,
            category: f.category,
            kind: v,
            status: f.status,
          )),
        ),
        field(
          'businessReportStatus',
          f.status,
          {
            for (final s in ['active', 'corrected', 'reversed', 'reversal'])
              s: _businessStatus(context, s),
          },
          (v) => _setFilter((
            account: f.account,
            category: f.category,
            kind: f.kind,
            status: v,
          )),
        ),
        TextButton(
          onPressed: () => _setFilter(emptyBusinessFilter),
          child: Text(tr(context, 'businessReportClear')),
        ),
      ],
    );
  }
}

String _businessStatus(BuildContext context, String status) => tr(
  context,
  'financeStatus${status[0].toUpperCase()}${status.substring(1)}',
);

class _BusinessGroups extends StatefulWidget {
  const _BusinessGroups(this.text);
  final BusinessReportText text;

  @override
  State<_BusinessGroups> createState() => _BusinessGroupsState();
}

class _BusinessGroupsState extends State<_BusinessGroups> {
  int _limit = 25;
  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final data = text.snapshot;
    return ExpansionTile(
      key: const PageStorageKey('business-income-groups'),
      tilePadding: EdgeInsets.zero,
      title: Text(tr(context, 'businessReportCategory')),
      children: [
        for (final group in data.groups.take(_limit))
          ListTile(
            title: Text(
              '${text.metric(group.metric)} · ${text.category(group.name, group.seed)}',
            ),
            subtitle: Text(
              '${data.accounts[group.account] ?? '—'} · ${group.count}\n${text.amount(group.micros)}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open<void>(
              context,
              _BusinessDetails(
                data,
                group.metric,
                account: group.account,
                category: group.category,
                categoryName: group.name,
              ),
            ),
          ),
        if (_limit < data.groups.length)
          TextButton(
            onPressed: () => setState(() => _limit += 25),
            child: Text(tr(context, 'businessReportMore')),
          ),
      ],
    );
  }
}

class _BusinessBalances extends StatefulWidget {
  const _BusinessBalances(this.text);
  final BusinessReportText text;

  @override
  State<_BusinessBalances> createState() => _BusinessBalancesState();
}

class _BusinessBalancesState extends State<_BusinessBalances> {
  int _limit = 20;
  @override
  Widget build(BuildContext context) {
    final text = widget.text;
    final balances = text.shownBalances;
    return ExpansionTile(
      key: const PageStorageKey('business-account-balances'),
      tilePadding: EdgeInsets.zero,
      title: Text(
        tr(
          context,
          text.snapshot.report == BusinessReport.obligations
              ? 'businessReport_obligations'
              : 'businessReportAccount',
        ),
      ),
      initiallyExpanded: true,
      children: [
        for (final balance in balances.take(_limit))
          Builder(
            builder: (context) {
              final position = balance.kind == 'position';
              final metric = position
                  ? BusinessMetric.values.firstWhere(
                      (m) => m.name == balance.name,
                    )
                  : balance.kind == 'pending'
                  ? BusinessMetric.pending
                  : BusinessMetric.funds;
              return ListTile(
                title: Text(text.account(balance)),
                subtitle: Text(
                  text.snapshot.report == BusinessReport.position
                      ? text.balanceAmount(
                          balance.closing,
                          balance.closingKnown,
                        )
                      : text.balanceLines(balance).join('\n'),
                ),
                onTap:
                    balance.kind == 'other' ||
                        !businessDrillMetrics.contains(metric)
                    ? null
                    : () => _open<void>(
                        context,
                        _BusinessDetails(
                          text.snapshot,
                          metric,
                          account: position || balance.kind == 'aggregate'
                              ? null
                              : balance.key,
                        ),
                      ),
              );
            },
          ),
        if (_limit < balances.length)
          TextButton(
            onPressed: () => setState(() => _limit += 20),
            child: Text(tr(context, 'businessReportMore')),
          ),
      ],
    );
  }
}
