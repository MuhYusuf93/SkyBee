part of 'finance_screen.dart';

abstract class _InvestorFormState<T extends StatefulWidget> extends State<T> {
  late final app = context.read<AppServices>();
  late final finance = app.finance;
  late final options = finance.investorFundsOptions();
  final fields = <String, TextEditingController>{};
  bool busy = false;
  Object? error;

  TextEditingController field(String key, {String? initial}) =>
      fields.putIfAbsent(key, () => TextEditingController(text: initial));
  MoneyEditingController moneyField(String key) =>
      fields.putIfAbsent(key, MoneyEditingController.new)
          as MoneyEditingController;

  Widget input(
    String key, {
    String? initial,
    int max = 120,
    TextInputType? keyboard,
  }) => TextField(
    controller: field(key, initial: initial),
    maxLength: max,
    enabled: !busy,
    keyboardType: keyboard,
    decoration: InputDecoration(labelText: tr(context, key)),
  );

  Widget date(String key, String initial) => TextField(
    controller: field(key, initial: initial),
    enabled: !busy,
    keyboardType: TextInputType.datetime,
    decoration: InputDecoration(
      labelText: tr(context, key),
      hintText: 'YYYY-MM-DD',
    ),
  );

  Widget shell(String title, List<Widget> children) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, title))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...children,
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(_error(context, error)),
            ),
        ],
      ),
    ),
  );

  Widget withOptions(
    String title,
    List<Widget> Function(ManualFinanceOptions) children,
  ) => FutureBuilder<ManualFinanceOptions>(
    future: options,
    builder: (context, snapshot) {
      final data = snapshot.data;
      return shell(title, [
        if (snapshot.hasError)
          Text(_error(context, snapshot.error))
        else if (data == null)
          const Center(child: CircularProgressIndicator())
        else
          ...children(data),
      ]);
    },
  );

  Future<Map<String, Object?>?> choosePerson() =>
      _open<Map<String, Object?>>(context, const _InvestorPeople(pick: true));

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> commit(
    Future<void> Function(FreshActionProof) action, {
    String? preview,
  }) async {
    if (!await _confirmManual(
          context,
          tr(context, 'investorTitle'),
          preview ?? tr(context, 'investorConfirmed'),
        ) ||
        !mounted) {
      return;
    }
    if (!await freshAuthentication(
          context,
          financePurpose,
          waitForExit: true,
        ) ||
        !mounted) {
      return;
    }
    await action(app.management.claimFresh(financePurpose));
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    for (final controller in fields.values) {
      controller.dispose();
    }
    super.dispose();
  }
}

class _InvestorProfileForm extends StatefulWidget {
  const _InvestorProfileForm({this.profile});
  final Map<String, Object?>? profile;
  @override
  State<_InvestorProfileForm> createState() => _InvestorProfileFormState();
}

class _InvestorProfileFormState
    extends _InvestorFormState<_InvestorProfileForm> {
  late final selected = <InvestorRole>{
    for (final role in InvestorRole.values)
      if (((widget.profile?['roles'] as int? ?? 0) & role.bit) != 0) role,
  };
  late bool archived = widget.profile?['archived'] == 1;

  @override
  Widget build(BuildContext context) => withOptions(
    widget.profile == null ? 'investorAddProfile' : 'investorEditProfile',
    (options) {
      final person = widget.profile;
      final changesRights =
          person != null &&
          (archived && person['archived'] == 0 ||
              selected.fold(0, (mask, role) => mask | role.bit) !=
                  person['roles']);
      return [
        Text(tr(context, 'investorDuplicateHint')),
        input('investorName', initial: person?['name'] as String?, max: 96),
        date(
          'investorJoined',
          person?['joined'] as String? ??
              app.management.clock.today(options.zone).iso,
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final role in InvestorRole.values)
              FilterChip(
                label: Text(tr(context, 'investorRole_${role.name}')),
                selected: selected.contains(role),
                onSelected: busy
                    ? null
                    : (value) => setState(() {
                        if (value) {
                          selected.add(role);
                        } else {
                          selected.remove(role);
                        }
                      }),
              ),
          ],
        ),
        input(
          'investorPhone',
          initial: person?['phone'] as String?,
          max: 48,
          keyboard: TextInputType.phone,
        ),
        input(
          'investorEmail',
          initial: person?['email'] as String?,
          max: 254,
          keyboard: TextInputType.emailAddress,
        ),
        input('investorNote', initial: person?['note'] as String?, max: 500),
        if (person != null)
          SwitchListTile(
            value: archived,
            onChanged: busy
                ? null
                : (value) => setState(() => archived = value),
            title: Text(tr(context, 'investorArchive')),
          ),
        if (changesRights) Text(tr(context, 'investorProfileRightsWarning')),
        FilledButton(
          onPressed: busy
              ? null
              : () => run(() async {
                  final command = await finance.investorWrite();
                  final joined = CalendarDate(
                    field('investorJoined').text.trim(),
                  );
                  String? warning;
                  if (changesRights) {
                    final rights = await finance.investorProfileRights(
                      person['participant'] as String,
                    );
                    if (!context.mounted) return;
                    if (rights.unpaid || rights.applicableAgreement) {
                      warning = [
                        if (rights.unpaid)
                          tr(context, 'investorUnpaidProfileWarning'),
                        if (rights.applicableAgreement)
                          tr(context, 'investorCurrentAgreementWarning'),
                      ].join('\n\n');
                    }
                  }
                  await commit(
                    (proof) => finance.saveInvestorProfile(
                      command,
                      proof,
                      participant: person?['participant'] as String?,
                      profileRevision: person?['revision'] as int?,
                      name: field('investorName').text,
                      roles: selected,
                      joined: joined,
                      archived: archived,
                      phone: field('investorPhone').text,
                      email: field('investorEmail').text,
                      note: field('investorNote').text,
                    ),
                    preview: warning,
                  );
                }),
          child: Text(tr(context, 'save')),
        ),
      ];
    },
  );
}

class _InvestorMovementForm extends StatefulWidget {
  const _InvestorMovementForm({
    required this.kind,
    this.participant,
    this.decision,
    this.original,
    this.suggested,
  });
  final InvestorMovement kind;
  final String? participant, decision;
  final Map<String, Object?>? original;
  final int? suggested;
  @override
  State<_InvestorMovementForm> createState() => _InvestorMovementFormState();
}

class _InvestorMovementFormState
    extends _InvestorFormState<_InvestorMovementForm> {
  late String? participant = widget.participant;
  late String? account = widget.original?['account_id'] as String?;
  String? name;
  CashPieces? pieces;
  bool actual = false;
  late final summary = finance.summary();

  Future<void> _pieces(ManualFinanceOptions data) async {
    final result = await _open<CashPieces>(
      context,
      CashPiecesScreen(
        currency: data.currency,
        titleKey: 'm53CashJournalCounts',
        initial: pieces,
      ),
    );
    if (mounted && result != null) setState(() => pieces = result);
  }

  @override
  Widget build(BuildContext context) => withOptions(
    widget.original != null
        ? 'investorReverse'
        : widget.kind == InvestorMovement.payment
        ? 'investorRow_payment'
        : 'investorRow_capital_${widget.kind.name}',
    (data) {
      final original = widget.original;
      final fixed = original?['amount'] as int?;
      final drawer =
          data.drawerTracking && data.drawer != null && account == data.drawer;
      final amount = moneyField('amount');
      if (widget.suggested != null &&
          amount.codec == null &&
          amount.text.isEmpty) {
        amount.text = moneyCodec(context, currency: data.currency).format(
          Money.fromStoredMinor(
            widget.suggested!,
            data.currency.code,
            data.currency.scale,
          ),
          label: false,
        );
      }
      return [
        if (original != null) Text(tr(context, 'investorReturned')),
        if (widget.participant == null)
          OutlinedButton(
            onPressed: busy
                ? null
                : () async {
                    final person = await choosePerson();
                    if (mounted && person != null) {
                      setState(() {
                        participant = person['participant'] as String;
                        name = person['name'] as String;
                      });
                    }
                  },
            child: Text(name ?? tr(context, 'investorSelectPerson')),
          ),
        DropdownButtonFormField<String>(
          initialValue: data.accounts.any((row) => row['id'] == account)
              ? account
              : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr(context, 'financeAccounts'),
          ),
          items: [
            for (final fund in data.accounts)
              DropdownMenuItem(
                value: fund['id'] as String,
                child: Text(
                  fund['name'] as String,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: busy || original != null
              ? null
              : (value) => setState(() {
                  account = value;
                  pieces = null;
                }),
        ),
        FutureBuilder<FinanceSummary>(
          future: summary,
          builder: (context, snapshot) {
            final current = snapshot.data, selected = account;
            if (current == null || selected == null) {
              return const SizedBox.shrink();
            }
            final recorded = current.accounts.any(
              (row) => row['id'] == selected && row['opening_known'] == 1,
            );
            return Text(
              '${tr(context, 'investorAvailable')} · ${recorded ? _balance(context, current.balance[selected] ?? BigInt.zero, data.currency) : tr(context, 'financeUnknown')}',
            );
          },
        ),
        if (fixed == null)
          MoneyField(
            controller: amount,
            label: tr(context, 'investorAmount'),
            currency: data.currency,
            enabled: !busy,
          )
        else
          Text(moneyLabel(context, fixed, currency: data.currency)),
        date('investorDate', app.management.clock.today(data.zone).iso),
        input('investorEvidence', max: 500),
        CheckboxListTile(
          title: Text(tr(context, 'investorActual')),
          value: actual,
          onChanged: busy ? null : (v) => setState(() => actual = v ?? false),
        ),
        if (drawer)
          OutlinedButton(
            onPressed: busy ? null : () => _pieces(data),
            child: Text(
              pieces == null
                  ? tr(context, 'm53CashJournalCounts')
                  : moneyLabel(
                      context,
                      pieces!.total.amountMinor,
                      currency: data.currency,
                    ),
            ),
          ),
        FilledButton(
          onPressed: busy || participant == null || account == null || !actual
              ? null
              : () => run(() async {
                  final money = fixed == null
                      ? amount.parseMoney(finish: true)
                      : Money.fromStoredMinor(
                          fixed,
                          data.currency.code,
                          data.currency.scale,
                        );
                  final day = CalendarDate(field('investorDate').text.trim());
                  final evidence = field('investorEvidence').text;
                  final preview =
                      '${moneyLabel(context, money.amountMinor, currency: data.currency)} · ${day.iso}\n$evidence';
                  final write = await finance.investorWrite();
                  if (!mounted) return;
                  await commit(
                    (proof) => finance.postInvestorMovement(
                      write,
                      proof,
                      kind: widget.kind,
                      participant: participant!,
                      account: account!,
                      amount: money,
                      day: day,
                      evidence: evidence,
                      decision: widget.decision,
                      reverses: original?['id'] as String?,
                      actualWhenBalanceUncertain: actual,
                      session: drawer ? data.session : null,
                      pieces: drawer ? pieces : null,
                    ),
                    preview: preview,
                  );
                }),
          child: Text(tr(context, 'save')),
        ),
      ];
    },
  );
}

class _InvestorAttributionForm extends StatefulWidget {
  const _InvestorAttributionForm(this.source, {this.reverse = false});
  final Map<String, Object?> source;
  final bool reverse;
  @override
  State<_InvestorAttributionForm> createState() =>
      _InvestorAttributionFormState();
}

class _InvestorAttributionFormState
    extends _InvestorFormState<_InvestorAttributionForm> {
  late String? participant = widget.reverse
      ? widget.source['participant'] as String
      : null;
  String? name;
  @override
  Widget build(
    BuildContext context,
  ) => withOptions(widget.reverse ? 'investorReverse' : 'investorAttribution', (
    options,
  ) {
    final fixed = widget.reverse ? widget.source['amount'] as int : null;
    return [
      Text(tr(context, 'investorAttributionHelp')),
      if (!widget.reverse) ...[
        OutlinedButton(
          onPressed: busy
              ? null
              : () async {
                  final person = await choosePerson();
                  if (mounted && person != null) {
                    setState(() {
                      participant = person['participant'] as String;
                      name = person['name'] as String;
                    });
                  }
                },
          child: Text(name ?? tr(context, 'investorSelectPerson')),
        ),
        Text(
          '${tr(context, 'investorMetric_unallocated')} · ${moneyLabel(context, widget.source['remaining'] as int, currency: options.currency)}',
        ),
        MoneyField(
          controller: moneyField('amount'),
          label: tr(context, 'investorAmount'),
          currency: options.currency,
          enabled: !busy,
        ),
      ] else
        Text(moneyLabel(context, fixed!, currency: options.currency)),
      date('investorDate', app.management.clock.today(options.zone).iso),
      input('investorEvidence', max: 500),
      FilledButton(
        onPressed: busy || participant == null
            ? null
            : () => run(() async {
                final amount = fixed == null
                    ? moneyField('amount').parseMoney(finish: true)
                    : Money.fromStoredMinor(
                        fixed,
                        options.currency.code,
                        options.currency.scale,
                      );
                final day = CalendarDate(field('investorDate').text.trim());
                final preview =
                    '${tr(context, 'investorAttributionHelp')}\n${moneyLabel(context, amount.amountMinor, currency: options.currency)} · ${day.iso}';
                final write = await finance.investorWrite();
                if (!mounted) return;
                await commit(
                  (proof) => finance.attributeInvestorCapital(
                    write,
                    proof,
                    source:
                        widget.source[widget.reverse ? 'source' : 'id']
                            as String,
                    participant: participant!,
                    amount: amount,
                    day: day,
                    evidence: field('investorEvidence').text,
                    reverses: widget.reverse
                        ? widget.source['id'] as String
                        : null,
                  ),
                  preview: preview,
                );
              }),
        child: Text(tr(context, 'save')),
      ),
    ];
  });
}

class _InvestorAgreementForm extends StatefulWidget {
  const _InvestorAgreementForm(this.kind);
  final InvestorAgreementKind kind;
  @override
  State<_InvestorAgreementForm> createState() => _InvestorAgreementFormState();
}

class _InvestorAgreementFormState
    extends _InvestorFormState<_InvestorAgreementForm> {
  final people = <String, String>{};
  bool basedOnCapital = false;
  int? total;
  Future<void> _person() async {
    final person = await choosePerson();
    if (mounted && person != null) {
      setState(() {
        people[person['participant'] as String] = person['name'] as String;
        basedOnCapital = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => withOptions(
    'investorRow_share_${widget.kind.name}',
    (options) => [
      date('investorDate', app.management.clock.today(options.zone).iso),
      input('investorEvidence', max: 500),
      for (final row in people.entries)
        TextField(
          controller: field(row.key),
          keyboardType: TextInputType.number,
          enabled: !busy,
          maxLength: 5,
          decoration: InputDecoration(
            labelText: '${row.value} · ${tr(context, 'investorPercent')}',
            suffixIcon: IconButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      people.remove(row.key);
                      basedOnCapital = false;
                      total = null;
                    }),
              tooltip: tr(context, 'cancel'),
              icon: const Icon(Icons.close),
            ),
          ),
          onChanged: (_) => setState(() {
            basedOnCapital = false;
            total = people.keys.fold<int>(
              0,
              (sum, key) => sum + (int.tryParse(field(key).text) ?? 0),
            );
          }),
        ),
      if (total != null) Text('$total / 10000'),
      OutlinedButton(
        onPressed: busy ? null : _person,
        child: Text(tr(context, 'investorAddAllocation')),
      ),
      if (widget.kind == InvestorAgreementKind.ownership)
        OutlinedButton(
          onPressed: busy || people.isEmpty
              ? null
              : () => run(() async {
                  final day = CalendarDate(field('investorDate').text.trim());
                  final proposed = await finance.investorProposeOwnership(
                    day,
                    people.keys.toSet(),
                  );
                  if (mounted) {
                    setState(() {
                      for (final row in proposed.entries) {
                        field(row.key).text = row.value.toString();
                      }
                      basedOnCapital = true;
                      total = 10000;
                    });
                  }
                }),
          child: Text(tr(context, 'investorProposal')),
        ),
      FilledButton(
        onPressed: busy || people.isEmpty
            ? null
            : () => run(() async {
                final amounts = {
                  for (final key in people.keys)
                    key: int.parse(field(key).text),
                };
                final day = CalendarDate(field('investorDate').text.trim()),
                    write = await finance.investorWrite();
                final reason = field('investorEvidence').text;
                await commit(
                  (proof) => finance.confirmInvestorAgreement(
                    write,
                    proof,
                    kind: widget.kind,
                    day: day,
                    points: amounts,
                    evidence: reason,
                    basedOnCapital: basedOnCapital,
                  ),
                  preview: [
                    day.iso,
                    reason,
                    for (final row in amounts.entries)
                      '${people[row.key]} · ${row.value ~/ 100}.${(row.value % 100).toString().padLeft(2, '0')}%',
                  ].join('\n'),
                );
              }),
        child: Text(tr(context, 'investorAgreement')),
      ),
    ],
  );
}

class _InvestorDecisionForm extends StatefulWidget {
  const _InvestorDecisionForm();
  @override
  State<_InvestorDecisionForm> createState() => _InvestorDecisionFormState();
}

class _InvestorDecisionFormState
    extends _InvestorFormState<_InvestorDecisionForm> {
  InvestorBasis basis = InvestorBasis.recorded;
  InvestorAllocationMethod method = InvestorAllocationMethod.profit;
  Map<String, Object?>? agreement;
  InvestorDecisionPreview? review;
  bool historicalConfirmed = false;
  final people = <String, String>{};

  BusinessPeriod get period => (
    first: CalendarDate(field('investorStart').text.trim()),
    last: CalendarDate(field('investorEnd').text.trim()),
  );

  Future<void> _chooseAgreement() => run(() async {
    final versions = await finance.investorAgreements(
      period,
      applicableOnly: true,
    );
    if (!mounted) return;
    final relevant = versions.where((row) => row['kind'] == method.name);
    final choice = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(tr(dialog, 'investorAgreementSelect')),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (relevant.isEmpty)
              Text(AppLocalizations.of(dialog)!.investorAgreementCoverage),
            for (final row in relevant)
              ListTile(
                title: Text(row['day'] as String),
                subtitle: Text(row['evidence'] as String),
                onTap: () => Navigator.pop(dialog, row),
              ),
          ],
        ),
      ),
    );
    if (mounted && choice != null) setState(() => agreement = choice);
  });

  Future<void> _preview(ManualFinanceOptions options) => run(() async {
    final retained = moneyField('retain'), approved = moneyField('approve');
    final request = InvestorDecision(
      period: period,
      day: CalendarDate(field('investorDate').text.trim()),
      basis: basis,
      method: method,
      approved: approved.parseMoney(finish: true),
      retained: retained.text.trim().isEmpty
          ? Money.fromStoredMinor(
              0,
              options.currency.code,
              options.currency.scale,
            )
          : retained.parseMoney(finish: true),
      source: field('investorPool').text,
      evidence: field('investorEvidence').text,
      agreement: method == InvestorAllocationMethod.manual
          ? null
          : agreement?['id'] as String?,
      manual: method == InvestorAllocationMethod.manual
          ? {
              for (final key in people.keys)
                key: moneyField(key).parseMoney(finish: true).amountMinor,
            }
          : const {},
    );
    final result = await finance.previewInvestorDecision(request);
    if (mounted) {
      setState(() {
        review = result;
        historicalConfirmed = false;
      });
    }
  });

  List<Widget> _review(
    InvestorDecisionPreview selection,
    ManualFinanceOptions options,
  ) {
    final report = selection.report;
    final text = BusinessReportText(
      AppLocalizations.of(context)!,
      app.management.clock,
      report,
    );
    final funds = report.rows
        .where((row) => row.metric == BusinessMetric.funds)
        .firstOrNull;
    final payable =
        BigInt.from(
          selection.input.approved.amountMinor -
              selection.input.retained.amountMinor,
        ) *
        _microsUnit;
    return [
      Text(tr(context, 'investorDraft')),
      Text('${text.period} · ${report.zone}'),
      for (final metric in [
        BusinessMetric.result,
        BusinessMetric.funds,
        BusinessMetric.pending,
        BusinessMetric.receivable,
        BusinessMetric.supplierPayable,
        BusinessMetric.refundPayable,
        BusinessMetric.tax,
        BusinessMetric.loan,
        BusinessMetric.investorDistributionPayable,
      ])
        for (final row in report.rows.where((r) => r.metric == metric))
          ListTile(
            title: Text(text.metric(metric)),
            subtitle: Text(text.row(row)),
          ),
      for (final note in text.notes) Text(note),
      if (selection.priorClose case final close?)
        ListTile(
          title: Text(
            '${text.labels.investorPriorClose} · ${close.first} – ${close.last}',
          ),
          subtitle: Text(text.row(close.result)),
        ),
      if (funds?.state == BusinessValueState.recorded &&
          funds!.micros! < payable)
        Text(text.labels.investorLiquidityWarning),
      Text(
        '${tr(context, 'investorCommitted')} · ${_balance(context, selection.committed * _microsUnit, options.currency)}',
      ),
      if (selection.agreementDay case final day?)
        Text('${tr(context, 'investorAgreementSelect')} · $day'),
      for (final row in selection.allocations.entries)
        ListTile(
          title: Text(selection.names[row.key]!),
          subtitle: Text(
            moneyLabel(context, row.value, currency: options.currency),
          ),
        ),
      if (selection.historicalChanges.isNotEmpty)
        CheckboxListTile(
          title: Text(tr(context, 'investorHistoricalConfirm')),
          subtitle: Text(
            [
              '${tr(context, 'investorEvidence')} · ${selection.input.evidence}',
              for (final entry in selection.historicalChanges.entries)
                '${selection.names[entry.key]} · ${entry.value}',
            ].join('\n'),
          ),
          value: historicalConfirmed,
          onChanged: busy
              ? null
              : (value) => setState(() => historicalConfirmed = value ?? false),
        ),
      if (!selection.available) Text(tr(context, 'investorDependency')),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed: busy ? null : () => setState(() => review = null),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed:
                busy ||
                    !selection.available ||
                    selection.historicalChanges.isNotEmpty &&
                        !historicalConfirmed
                ? null
                : () => run(() async {
                    await commit(
                      (proof) => finance.determineInvestorDistribution(
                        selection,
                        proof,
                        acknowledgeHistoricalRights: historicalConfirmed,
                      ),
                    );
                  }),
            child: Text(tr(context, 'investorConfirm')),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) =>
      withOptions('investorDecision', (options) {
        if (review case final value?) return _review(value, options);
        final today = app.management.clock.today(options.zone).iso;
        return [
          Text(tr(context, 'investorDraft')),
          date('investorStart', '${today.substring(0, 7)}-01'),
          date('investorEnd', today),
          date('investorDate', today),
          DropdownButtonFormField<InvestorBasis>(
            initialValue: basis,
            isExpanded: true,
            onChanged: busy ? null : (value) => setState(() => basis = value!),
            items: [
              for (final value in InvestorBasis.values)
                DropdownMenuItem(
                  value: value,
                  child: Text(tr(context, 'investorBasis_${value.name}')),
                ),
            ],
          ),
          if (basis == InvestorBasis.external)
            Text(tr(context, 'investorExternal')),
          MoneyField(
            controller: moneyField('approve'),
            label: tr(context, 'investorMetric_approved'),
            currency: options.currency,
            enabled: !busy,
          ),
          MoneyField(
            controller: moneyField('retain'),
            label: tr(context, 'investorMetric_retained'),
            currency: options.currency,
            enabled: !busy,
          ),
          input('investorPool'),
          input('investorEvidence', max: 500),
          DropdownButtonFormField<InvestorAllocationMethod>(
            initialValue: method,
            isExpanded: true,
            onChanged: busy
                ? null
                : (value) => setState(() {
                    method = value!;
                    agreement = null;
                  }),
            items: [
              for (final value in InvestorAllocationMethod.values)
                DropdownMenuItem(
                  value: value,
                  child: Text(tr(context, 'investorMethod_${value.name}')),
                ),
            ],
          ),
          if (method != InvestorAllocationMethod.manual)
            OutlinedButton(
              onPressed: busy ? null : _chooseAgreement,
              child: Text(
                agreement?['day'] as String? ??
                    tr(context, 'investorAgreementSelect'),
              ),
            )
          else ...[
            for (final person in people.entries)
              MoneyField(
                controller: moneyField(person.key),
                label: person.value,
                currency: options.currency,
                enabled: !busy,
              ),
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () async {
                      final person = await choosePerson();
                      if (mounted && person != null) {
                        setState(
                          () => people[person['participant'] as String] =
                              person['name'] as String,
                        );
                      }
                    },
              child: Text(tr(context, 'investorAddAllocation')),
            ),
          ],
          FilledButton(
            onPressed: busy ? null : () => _preview(options),
            child: Text(tr(context, 'investorPreview')),
          ),
        ];
      });
}

class _InvestorReverseDecision extends StatefulWidget {
  const _InvestorReverseDecision(this.id);
  final String id;
  @override
  State<_InvestorReverseDecision> createState() =>
      _InvestorReverseDecisionState();
}

class _InvestorReverseDecisionState
    extends _InvestorFormState<_InvestorReverseDecision> {
  @override
  Widget build(BuildContext context) => shell('investorReverse', [
    input('investorEvidence', max: 500),
    FilledButton(
      onPressed: busy
          ? null
          : () => run(() async {
              final write = await finance.investorWrite();
              await commit(
                (proof) => finance.reverseInvestorDecision(
                  write,
                  proof,
                  widget.id,
                  field('investorEvidence').text,
                ),
              );
            }),
      child: Text(tr(context, 'investorReverse')),
    ),
  ]);
}
