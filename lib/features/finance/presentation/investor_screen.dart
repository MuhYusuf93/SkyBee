part of 'finance_screen.dart';

class InvestorScreen extends StatelessWidget {
  const InvestorScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _InvestorHome());
}

class InvestorSettingsScreen extends StatelessWidget {
  const InvestorSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _InvestorSettings());
}

class _InvestorSettings extends StatefulWidget {
  const _InvestorSettings();
  @override
  State<_InvestorSettings> createState() => _InvestorSettingsState();
}

class _InvestorSettingsState extends State<_InvestorSettings> {
  late final app = context.read<AppServices>();
  late Future<InvestorPolicy> policy = app.finance.investorPolicy();
  Object? error;
  bool busy = false;

  Future<void> _change(bool? enabled) async {
    final command = await app.finance.investorWrite();
    if (!mounted) return;
    if (!await _confirmManual(
          context,
          tr(context, 'investorSettings'),
          tr(context, 'investorOptional'),
        ) ||
        !mounted) {
      return;
    }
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
      await app.finance.saveInvestorPolicy(
        command,
        enabled,
        app.management.claimFresh(financePurpose),
      );
      if (mounted) setState(() => policy = app.finance.investorPolicy());
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'investorSettings'))),
    body: FutureBuilder<InvestorPolicy>(
      future: policy,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(_error(context, snapshot.error)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final value = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr(context, 'investorOptional')),
            if (!value.active) Text(tr(context, 'investorUnavailable')),
            for (final (choice, key) in <(bool?, String)>[
              (null, 'investorDefault'),
              (true, 'investorOn'),
              (false, 'investorDisable'),
            ])
              ListTile(
                title: Text(tr(context, key)),
                selected: choice == value.override,
                trailing: choice == value.override
                    ? const Icon(Icons.check)
                    : null,
                onTap: busy ? null : () => _change(choice),
              ),
            ListTile(
              title: Text(tr(context, 'investorTitle')),
              onTap: () => _open<void>(context, const InvestorScreen()),
            ),
            if (error != null) Text(_error(context, error)),
          ],
        );
      },
    ),
  );
}

class _InvestorHome extends StatefulWidget {
  const _InvestorHome();
  @override
  State<_InvestorHome> createState() => _InvestorHomeState();
}

class _InvestorHomeState extends State<_InvestorHome> {
  late final app = context.read<AppServices>();
  late Future<InvestorPolicy> policy = app.finance.investorPolicy();

  Future<void> _settings() async {
    await _open<void>(context, const InvestorSettingsScreen());
    if (mounted) setState(() => policy = app.finance.investorPolicy());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const ValueKey('investor-home'),
    appBar: AppBar(
      title: Text(tr(context, 'investorTitle')),
      actions: [
        IconButton(
          onPressed: _settings,
          icon: const Icon(Icons.settings),
          tooltip: tr(context, 'investorSettings'),
        ),
      ],
    ),
    body: FutureBuilder<InvestorPolicy>(
      future: policy,
      builder: (context, result) {
        if (result.hasError) {
          return Center(child: Text(_error(context, result.error)));
        }
        final state = result.data;
        if (state == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!state.active || !state.enabled && !state.hasHistory) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(tr(context, 'investorUnavailable')),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!state.hasHistory) Text(tr(context, 'investorOptional')),
            if (!state.enabled) Text(tr(context, 'investorOff')),
            for (final (label, icon, page) in <(String, IconData, Widget)>[
              (
                'investorReport_summary',
                Icons.dashboard_outlined,
                const _InvestorReports(InvestorReport.summary),
              ),
              (
                'investorParticipants',
                Icons.people_outline,
                _InvestorPeople(allowNew: state.enabled),
              ),
              (
                'investorCapital',
                Icons.account_balance_outlined,
                _InvestorCapital(allowNew: state.enabled),
              ),
              (
                'investorDecisions',
                Icons.pie_chart_outline,
                _InvestorReports(
                  InvestorReport.distributions,
                  allowNew: state.enabled,
                ),
              ),
              (
                'investorPayments',
                Icons.payments_outlined,
                const _InvestorReports(InvestorReport.unpaid),
              ),
              (
                'investorReports',
                Icons.description_outlined,
                const _InvestorReports(InvestorReport.summary, selector: true),
              ),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(tr(context, label)),
                trailing: const Icon(Icons.chevron_right),
                key: ValueKey(label),
                onTap: () => _open<void>(context, page),
              ),
          ],
        );
      },
    ),
  );
}

class _InvestorPeople extends StatefulWidget {
  const _InvestorPeople({this.pick = false, this.allowNew = false});
  final bool pick, allowNew;
  @override
  State<_InvestorPeople> createState() => _InvestorPeopleState();
}

class _InvestorPeopleState extends State<_InvestorPeople> {
  late final finance = context.read<AppServices>().finance;
  final rows = <Map<String, Object?>>[];
  ({String name, String id})? cursor;
  int? revision;
  bool busy = false;
  bool? archived;
  String query = '';
  Object? error;
  int request = 0;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (busy && !reset) return;
    final key = ++request;
    setState(() {
      if (reset) {
        rows.clear();
        cursor = null;
        revision = null;
      }
      busy = true;
      error = null;
    });
    try {
      final result = await finance.investorParticipants(
        search: query,
        archived: archived,
        after: cursor,
        revision: revision,
      );
      if (mounted && key == request) {
        setState(() {
          rows.addAll(result.rows);
          cursor = result.next;
          revision = result.revision;
        });
      }
    } catch (e) {
      if (mounted && key == request) setState(() => error = e);
    } finally {
      if (mounted && key == request) setState(() => busy = false);
    }
  }

  Future<void> _profile([Map<String, Object?>? row]) async {
    await _open<void>(context, _InvestorProfileForm(profile: row));
    if (mounted) await _load(reset: true);
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            context,
            widget.pick ? 'investorSelectPerson' : 'investorParticipants',
          ),
        ),
        actions: [
          if (widget.allowNew && !widget.pick)
            IconButton(
              onPressed: _profile,
              tooltip: tr(context, 'investorAddProfile'),
              icon: const Icon(Icons.person_add_alt),
            ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: rows.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              children: [
                TextField(
                  maxLength: 96,
                  decoration: InputDecoration(
                    labelText: tr(context, 'investorSearch'),
                  ),
                  onSubmitted: (value) {
                    query = value;
                    _load(reset: true);
                  },
                ),
                Wrap(
                  children: [
                    for (final (status, label) in <(bool?, String)>[
                      (null, 'investorStatusAll'),
                      (false, 'investorStatusActive'),
                      (true, 'investorStatusArchived'),
                    ])
                      ChoiceChip(
                        label: Text(tr(context, label)),
                        selected: status == archived,
                        onSelected: (_) {
                          archived = status;
                          _load(reset: true);
                        },
                      ),
                  ],
                ),
              ],
            );
          }
          if (index == rows.length + 1) {
            if (busy) return const Center(child: CircularProgressIndicator());
            if (error != null) return Text(_error(context, error));
            if (cursor != null) {
              return TextButton(
                onPressed: _load,
                child: Text(tr(context, 'businessReportMore')),
              );
            }
            return rows.isEmpty
                ? Text(tr(context, 'businessReportState_empty'))
                : const SizedBox.shrink();
          }
          final person = rows[index - 1];
          return ListTile(
            title: Text(person['name'] as String),
            subtitle: Text(
              [
                for (final role in InvestorRole.values)
                  if ((person['roles'] as int) & role.bit != 0)
                    tr(context, 'investorRole_${role.name}'),
                if (person['archived'] == 1)
                  tr(context, 'investorStatusArchived'),
              ].join(' · '),
            ),
            onTap: widget.pick
                ? () => Navigator.pop(context, person)
                : () => _open<void>(
                    context,
                    _InvestorReports(
                      InvestorReport.individual,
                      participant: person['participant'] as String,
                    ),
                  ),
            trailing: widget.pick
                ? null
                : IconButton(
                    tooltip: tr(context, 'investorEditProfile'),
                    onPressed: () => _profile(person),
                    icon: const Icon(Icons.edit_outlined),
                  ),
          );
        },
      ),
    ),
  );
}

class _InvestorCapital extends StatelessWidget {
  const _InvestorCapital({required this.allowNew});
  final bool allowNew;
  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'investorCapital'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (allowNew)
            ListTile(
              title: Text(tr(context, 'investorAttribution')),
              subtitle: Text(tr(context, 'investorAttributionHelp')),
              onTap: () => _open<void>(context, const _InvestorLegacySources()),
            ),
          for (final kind in [
            InvestorMovement.initial,
            InvestorMovement.additional,
            InvestorMovement.capitalReturn,
          ])
            if (allowNew || kind == InvestorMovement.capitalReturn)
              ListTile(
                title: Text(tr(context, 'investorRow_capital_${kind.name}')),
                onTap: () =>
                    _open<void>(context, _InvestorMovementForm(kind: kind)),
              ),
          if (allowNew)
            for (final kind in InvestorAgreementKind.values)
              ListTile(
                title: Text(tr(context, 'investorRow_share_${kind.name}')),
                onTap: () => _open<void>(context, _InvestorAgreementForm(kind)),
              ),
          for (final scope in [
            InvestorReport.capital,
            InvestorReport.ownership,
          ])
            ListTile(
              title: Text(tr(context, 'investorReport_${scope.name}')),
              onTap: () => _open<void>(context, _InvestorReports(scope)),
            ),
          ListTile(
            title: Text(tr(context, 'investorLoans')),
            onTap: () => _open<void>(
              context,
              const FinanceScreen(
                section: FinanceSection.manual,
                kind: ManualFinanceKind.loan,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _InvestorReports extends StatefulWidget {
  const _InvestorReports(
    this.initial, {
    this.participant,
    this.selector = false,
    this.allowNew = false,
  });
  final InvestorReport initial;
  final String? participant;
  final bool selector, allowNew;
  @override
  State<_InvestorReports> createState() => _InvestorReportsState();
}

class _InvestorReportsState extends State<_InvestorReports> {
  Map<InvestorAgreementKind, List<InvestorShare>> shares = {};
  bool? archived;
  late final app = context.read<AppServices>();
  late final finance = app.finance;
  late InvestorReport scope = widget.initial;
  late String? participant = widget.participant;
  InvestorReportSnapshot? snapshot;
  InvestorReportCursor? cursor;
  BusinessPeriod? period;
  bool busy = false;
  Object? error;
  final rows = <Map<String, Object?>>[];

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (busy) return;
    setState(() {
      if (reset) {
        snapshot = null;
        cursor = null;
        rows.clear();
      }
      busy = true;
      error = null;
    });
    try {
      if (period == null) {
        final options = await finance.investorFundsOptions();
        final day = app.management.clock.today(options.zone);
        period = (
          first: CalendarDate('${day.iso.substring(0, 7)}-01'),
          last: day,
        );
      }
      if (!mounted) return;
      if (scope == InvestorReport.individual && participant == null) return;
      final selection =
          snapshot ??
          await finance.investorReport(
            scope,
            period!,
            participant: scope == InvestorReport.individual
                ? participant
                : null,
            archived: scope == InvestorReport.individual ? null : archived,
          );
      final chart = reset && scope == InvestorReport.summary
          ? await finance.investorSummaryShares(selection)
          : shares;
      final page = await finance.investorReportPage(selection, after: cursor);
      if (mounted) {
        setState(() {
          snapshot = selection;
          shares = chart;
          cursor = page.next;
          rows.addAll(page.rows);
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _chooseScope(InvestorReport? value) async {
    if (value == null || value == scope) return;
    if (value == InvestorReport.individual && participant == null) {
      final person = await _open<Map<String, Object?>>(
        context,
        const _InvestorPeople(pick: true),
      );
      if (person == null || !mounted) return;
      participant = person['participant'] as String;
    }
    scope = value;
    await _load(reset: true);
  }

  Future<void> _dates() async {
    final current = snapshot;
    if (current == null) return;
    final range = await chooseFinancialDates(
      context,
      zone: current.zone,
      start: UtcInstant.fromMilliseconds(current.start),
      end: UtcInstant.fromMilliseconds(current.end),
    );
    if (mounted && range != null) {
      period = (first: range.$1, last: range.$2);
      await _load(reset: true);
    }
  }

  Future<void> _action(Widget action) async {
    await _open<void>(context, action);
    if (mounted) await _load(reset: true);
  }

  Future<void> _reverse(Map<String, Object?> row) async {
    try {
      if (row['role'] == 'determination') {
        await _action(_InvestorReverseDecision(row['source'] as String));
        return;
      }
      final attribution = row['role'] == 'capital_attribution';
      final source = await finance.investorMovementSource(
        row['id'] as String,
        attribution: attribution,
      );
      if (!mounted) return;
      await _action(
        attribution
            ? _InvestorAttributionForm(source, reverse: true)
            : _InvestorMovementForm(
                kind: InvestorMovement.values.byName(source['kind'] as String),
                participant: source['participant'] as String,
                decision: source['decision'] as String?,
                original: source,
              ),
      );
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = snapshot;
    final text = selected == null
        ? null
        : InvestorText(
            AppLocalizations.of(context)!,
            app.management.clock,
            selected,
          );
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, 'investorReport_${scope.name}')),
          actions: [
            IconButton(
              onPressed: busy ? null : () => _load(reset: true),
              tooltip: tr(context, 'reload'),
              icon: const Icon(Icons.refresh),
            ),
            if (widget.allowNew)
              IconButton(
                tooltip: tr(context, 'investorDecision'),
                onPressed: () => _action(const _InvestorDecisionForm()),
                icon: const Icon(Icons.add),
              ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: rows.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.selector)
                    DropdownButton<InvestorReport>(
                      isExpanded: true,
                      value: scope,
                      onChanged: busy ? null : _chooseScope,
                      items: [
                        for (final value in InvestorReport.values)
                          DropdownMenuItem(
                            value: value,
                            child: Text(
                              tr(context, 'investorReport_${value.name}'),
                            ),
                          ),
                      ],
                    ),
                  if (text != null) ...[
                    OutlinedButton.icon(
                      onPressed: busy ? null : _dates,
                      icon: const Icon(Icons.date_range),
                      label: Text(text.range),
                    ),
                    if (selected!.exportEnabled)
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final format in BusinessReportFormat.values)
                            TextButton(
                              onPressed: () => _open<void>(
                                context,
                                _BusinessExport.investor(selected, format),
                              ),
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
                    for (final line in text.header)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(line),
                      ),
                    if (widget.selector && scope != InvestorReport.individual)
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (status, label) in <(bool?, String)>[
                            (null, 'investorStatusAll'),
                            (false, 'investorStatusActive'),
                            (true, 'investorStatusArchived'),
                          ])
                            ChoiceChip(
                              selected: archived == status,
                              label: Text(tr(context, label)),
                              onSelected: busy
                                  ? null
                                  : (_) {
                                      archived = status;
                                      _load(reset: true);
                                    },
                            ),
                        ],
                      ),
                    if (scope == InvestorReport.summary)
                      for (final kind in InvestorAgreementKind.values)
                        _InvestorShareChart(
                          kind: kind,
                          shares: shares[kind] ?? const [],
                        ),
                    if (!text.individual) Text(text.detailScope),
                  ],
                ],
              );
            }
            if (index == rows.length + 1) {
              if (busy) return const Center(child: CircularProgressIndicator());
              if (error != null) return Text(_error(context, error));
              if (cursor != null) {
                return TextButton(
                  onPressed: _load,
                  child: Text(tr(context, 'businessReportMore')),
                );
              }
              return rows.isEmpty
                  ? Text(tr(context, 'businessReportState_empty'))
                  : const SizedBox.shrink();
            }
            final row = rows[index - 1],
                role = rows[index - 1]['role'] as String;
            final unpaid = row['unpaid'] as int?;
            return ExpansionTile(
              title: Text(
                '${row['name']} · ${tr(context, 'investorRow_$role')}',
              ),
              subtitle: Text(
                row['bps'] == null
                    ? text!.money(BigInt.from(row['amount'] as int))
                    : '${(row['bps'] as int) ~/ 100}.${((row['bps'] as int) % 100).toString().padLeft(2, '0')}%',
              ),
              children: [
                ListTile(title: Text(text!.row(row))),
                if (role == 'participant' && scope != InvestorReport.individual)
                  TextButton(
                    onPressed: () => _open<void>(
                      context,
                      _InvestorReports(
                        InvestorReport.individual,
                        participant: row['participant'] as String,
                      ),
                    ),
                    child: Text(tr(context, 'investorReport_individual')),
                  ),
                if (role == 'determination' && unpaid != null && unpaid > 0)
                  TextButton(
                    onPressed: () => _action(
                      _InvestorMovementForm(
                        kind: InvestorMovement.payment,
                        participant: row['participant'] as String,
                        decision: row['source'] as String,
                        suggested: unpaid,
                      ),
                    ),
                    child: Text(tr(context, 'investorRow_payment')),
                  ),
                if (row['reverses'] == null &&
                    (role.startsWith('capital_') ||
                        role == 'payment' ||
                        role == 'determination'))
                  TextButton(
                    onPressed: () => _reverse(row),
                    child: Text(tr(context, 'investorReverse')),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InvestorShareChart extends StatelessWidget {
  const _InvestorShareChart({required this.kind, required this.shares});
  final InvestorAgreementKind kind;
  final List<InvestorShare> shares;

  @override
  Widget build(BuildContext context) {
    final title = tr(context, 'investorRow_share_${kind.name}');
    if (shares.fold<int>(0, (sum, row) => sum + row.basisPoints) != 10000) {
      return ListTile(
        title: Text(title),
        subtitle: Text(tr(context, 'businessReportState_unknown')),
      );
    }
    final palette = SkyBeeColors.of(context).chart;
    final boundary = Theme.of(context).colorScheme.surface;
    return ExpansionTile(
      title: Text(title),
      subtitle: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                for (final (index, row) in shares.indexed)
                  if (row.basisPoints > 0)
                    Expanded(
                      flex: row.basisPoints,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette[index % palette.length],
                          border: BorderDirectional(
                            end: BorderSide(color: boundary),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
      children: [
        for (final (index, row) in shares.indexed)
          ListTile(
            dense: true,
            leading: Icon(
              Icons.circle,
              size: 12,
              color: palette[index % palette.length],
            ),
            title: Text(row.name),
            trailing: Text(
              '${row.basisPoints ~/ 100}${Localizations.localeOf(context).languageCode == 'id' ? ',' : '.'}${(row.basisPoints % 100).toString().padLeft(2, '0')}%',
            ),
          ),
      ],
    );
  }
}

class _InvestorLegacySources extends StatefulWidget {
  const _InvestorLegacySources();
  @override
  State<_InvestorLegacySources> createState() => _InvestorLegacySourcesState();
}

class _InvestorLegacySourcesState extends State<_InvestorLegacySources> {
  late final app = context.read<AppServices>();
  final rows = <Map<String, Object?>>[];
  ({int time, String id})? cursor;
  bool busy = false;
  Object? error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (busy) return;
    setState(() {
      if (reset) {
        rows.clear();
        cursor = null;
      }
      busy = true;
      error = null;
    });
    try {
      final page = await app.finance.investorCapitalSources(after: cursor);
      if (mounted) {
        setState(() {
          rows.addAll(page.rows);
          cursor = page.next;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'investorAttribution'))),
    body: ListView.builder(
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == rows.length) {
          if (busy) return const Center(child: CircularProgressIndicator());
          if (error != null) return Text(_error(context, error));
          if (cursor != null) {
            return TextButton(
              onPressed: _load,
              child: Text(tr(context, 'businessReportMore')),
            );
          }
          return rows.isEmpty
              ? Text(tr(context, 'businessReportState_empty'))
              : const SizedBox.shrink();
        }
        final source = rows[index],
            currency = CurrencyPolicy.forCode(
              source['currency_code'] as String,
            );
        return ListTile(
          title: Text(
            moneyLabel(context, source['remaining'] as int, currency: currency),
          ),
          subtitle: Text(
            '${app.management.clock.displayTime(source['effective_at'] as int, source['time_zone'] as String)} · ${source['id']}',
          ),
          onTap: () async {
            await _open<void>(context, _InvestorAttributionForm(source));
            if (mounted) await _load(reset: true);
          },
        );
      },
    ),
  );
}
