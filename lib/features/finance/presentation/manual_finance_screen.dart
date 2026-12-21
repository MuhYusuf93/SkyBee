part of 'finance_screen.dart';

String _manualLabel(BuildContext context, ManualFinanceKind kind) =>
    _name(context, kind.name);

String _categoryLabel(BuildContext context, Map<String, Object?> row) {
  final seed = row['category_seed'] ?? row['seed'];
  final name = row['category_name'] ?? row['name'];
  return seed != null && seed == name
      ? tr(context, 'financeSeed_$seed')
      : name as String;
}

Future<bool> _confirmManual(
  BuildContext context,
  String title,
  String body,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'financeManualProceed')),
          ),
        ],
      ),
    ) ??
    false;

class ManualFinanceScreen extends StatefulWidget {
  const ManualFinanceScreen(this.kind, {super.key, this.cashier = false});
  final ManualFinanceKind kind;
  final bool cashier;

  @override
  State<ManualFinanceScreen> createState() => _ManualFinanceScreenState();
}

class _ManualFinanceScreenState extends State<ManualFinanceScreen> {
  late final _options = context.read<AppServices>().finance.manualOptions(
    widget.kind,
    cashier: widget.cashier,
  );
  late final _summary = widget.cashier
      ? null
      : context.read<AppServices>().finance.summary();

  @override
  Widget build(BuildContext context) {
    final content = _ManualFinanceRoute(
      kind: widget.kind,
      options: _options,
      summary: _summary,
      cashier: widget.cashier,
    );
    return widget.cashier ? content : ManagementGate(child: content);
  }
}

class _ManualFinanceRoute extends StatelessWidget {
  const _ManualFinanceRoute({
    required this.kind,
    required this.options,
    this.summary,
    this.cashier = false,
    this.residual,
    this.original,
    this.originalLines = const [],
  });

  final ManualFinanceKind kind;
  final Future<ManualFinanceOptions> options;
  final Future<FinanceSummary>? summary;
  final bool cashier;
  final Map<String, Object?>? residual, original;
  final List<Map<String, Object?>> originalLines;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_manualLabel(context, kind))),
    body: SafeArea(
      child: FutureBuilder(
        future: options,
        builder: (context, state) {
          if (state.hasError) {
            return Center(child: Text(_error(context, state.error)));
          }
          final data = state.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return _ManualFinanceForm(
            kind: kind,
            options: data,
            summary: summary,
            cashier: cashier,
            residual: residual,
            original: original,
            originalLines: originalLines,
          );
        },
      ),
    ),
  );
}

class _ManualFinanceForm extends StatefulWidget {
  const _ManualFinanceForm({
    required this.kind,
    required this.options,
    this.summary,
    required this.cashier,
    this.residual,
    this.original,
    this.originalLines = const [],
  });
  final ManualFinanceKind kind;
  final ManualFinanceOptions options;
  final Future<FinanceSummary>? summary;
  final bool cashier;
  final Map<String, Object?>? residual, original;
  final List<Map<String, Object?>> originalLines;

  @override
  State<_ManualFinanceForm> createState() => _ManualFinanceFormState();
}

class _ManualFinanceFormState extends State<_ManualFinanceForm> {
  final operation = const IdGenerator().next().value;
  final amount = MoneyEditingController();
  late final note = TextEditingController(
    text: widget.original?['note'] as String?,
  );
  final reason = TextEditingController();
  String? source, destination, category;
  int? effective;
  CashPieces? pieces;
  Object? error;
  bool busy = false;
  bool saved = false;

  ManualFinanceOptions get options => widget.options;
  ManualFinanceKind get kind => widget.kind;
  bool get transfer => kind == ManualFinanceKind.transfer;
  bool get requiresPieces =>
      options.drawerTracking &&
      options.drawer != null &&
      (source == options.drawer || destination == options.drawer);
  AppServices get app => context.read<AppServices>();

  @override
  void initState() {
    super.initState();
    final original = widget.original;
    source =
        original?['account_id'] as String? ??
        (options.accounts.length == 1 && !transfer
            ? options.accounts.single['id'] as String
            : null);
    destination = original?['destination_id'] as String?;
    category = original?['category_id'] as String?;
    effective = original?['effective_at'] as int?;
    amount.addListener(_edited);
  }

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final original = widget.original;
    if (original != null) {
      amount.text = moneyCodec(context, currency: options.currency).format(
        Money.fromStoredMinor(
          original['amount'] as int,
          options.currency.code,
          options.currency.scale,
        ),
        label: false,
      );
    }
  }

  void _edited() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final clock = app.management.clock;
    final current = clock.dateAt(effective ?? clock.milliseconds, options.zone);
    final now = DateTime.parse(clock.today(options.zone).iso);
    final day = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(current.iso),
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    final display = clock.displayTime(
      effective ?? clock.milliseconds,
      options.zone,
    );
    final clockText = display
        .split(' ')
        .last
        .split(':')
        .map(int.parse)
        .toList();
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: clockText[0], minute: clockText[1]),
    );
    if (time == null || !mounted) return;
    final date = CalendarDate(
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}',
    );
    try {
      final value = clock
          .localMinute(date, options.zone, time.hour, time.minute)
          .milliseconds;
      setState(() => effective = value);
    } on FormatException {
      setState(() => error = const AppError('financeInvalid'));
    }
  }

  Future<void> _pickPieces() async {
    final result = await _open<CashPieces>(
      context,
      CashPiecesScreen(
        currency: options.currency,
        titleKey: 'm53CashJournalCounts',
        initial: pieces,
      ),
    );
    if (mounted && result != null) setState(() => pieces = result);
  }

  Future<void> _submit(FinanceSummary? summary) async {
    if (busy) return;
    final service = app.finance, management = app.management;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final money = amount.parseMoney(finish: true);
      final id = source;
      if (id == null ||
          money.amountMinor <= 0 ||
          transfer && destination == null ||
          kind.categorized && category == null) {
        throw const AppError('financeInvalid');
      }
      final residual = widget.residual?['id'] as String?;
      final input = _input(
        money,
        id,
        summary,
        at: effective ?? app.management.clock.milliseconds,
      );
      final preview = summary == null
          ? null
          : previewManualFinance(summary, input, widget.originalLines);
      final negative =
          preview?.values.any(
            (effect) =>
                effect.before.known &&
                effect.change.isNegative &&
                effect.before.recorded + effect.change < BigInt.zero,
          ) ??
          false;
      final needsProof =
          !widget.cashier &&
          (!kind.categorized || widget.original != null || residual != null);
      if (needsProof || negative) {
        final key = residual != null
            ? 'financeResidualConfirm'
            : negative
            ? 'financeManualNegative'
            : 'financeManualConfirm';
        if (!await _confirmManual(
              context,
              _manualLabel(context, kind),
              tr(context, key),
            ) ||
            !mounted) {
          return;
        }
      }
      if (needsProof && (!await _authorizeFinance(context) || !mounted)) return;
      final replaces = widget.original?['id'] as String?;
      final correctionReason = widget.original == null ? null : reason.text;
      if (_durableFinance(app)) {
        final attempt = ManualFinanceAttempt.post(
          input,
          cashier: widget.cashier,
          replaces: replaces,
          reason: correctionReason,
          preview: preview?.map((key, value) => MapEntry(key, value.before)),
        );
        await service.prepareManualAttempt(
          attempt,
          generation: options.generation,
        );
        final result = await service.submitManualAttempt(
          operation,
          generation: options.generation,
          cashier: widget.cashier,
          proof: needsProof ? management.claimFresh(financePurpose) : null,
        );
        if (!mounted) return;
        await _acknowledgeManual(context, result, options.generation);
      } else {
        await service.postManual(
          input,
          generation: options.generation,
          cashier: widget.cashier,
          proof: needsProof ? management.claimFresh(financePurpose) : null,
          replaces: replaces,
          reason: correctionReason,
        );
      }
      if (mounted) {
        setState(() => saved = true);
        Navigator.pop(context, true);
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

  ManualFinanceInput _input(
    Money money,
    String account,
    FinanceSummary? summary, {
    int? at,
  }) {
    final residual = widget.residual?['id'] as String?;
    return ManualFinanceInput(
      operation: operation,
      kind: kind,
      account: account,
      destination: destination,
      category: category,
      money: money,
      zone: options.zone,
      effectiveAt: at ?? effective,
      note: note.text,
      residualAccount: residual,
      expectedResidual: residual == null ? null : summary?.balance[residual],
      confirmedMovement: residual != null,
      session: requiresPieces ? options.session : null,
      pieces: requiresPieces ? pieces : null,
    );
  }

  Widget _picker(
    String label,
    String? selected,
    List<Map<String, Object?>> rows,
    ValueChanged<String?> change, {
    bool categories = false,
  }) {
    final current = rows.any((item) => item['id'] == selected)
        ? selected
        : null;
    return DropdownButtonFormField<String>(
      key: ValueKey('$label:$current'),
      initialValue: current,
      isExpanded: true,
      decoration: InputDecoration(labelText: tr(context, label)),
      onChanged: busy ? null : change,
      items: [
        for (final row in rows)
          DropdownMenuItem(
            value: row['id'] as String,
            child: Text(
              categories ? _categoryLabel(context, row) : row['name'] as String,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }

  Widget _body(FinanceSummary? summary) {
    final residual = widget.residual;
    final residualAmount = summary?.balance[residual?['id']];
    final fixedSource = residualAmount != null && residualAmount > BigInt.zero;
    final fixedDestination =
        residualAmount != null && residualAmount < BigInt.zero;
    if (fixedSource) source = residual!['id'] as String;
    if (fixedDestination) destination = residual!['id'] as String;
    final money = amount.canonicalMoney;
    final preview =
        summary != null &&
            source != null &&
            money != null &&
            (!transfer || destination != null)
        ? previewManualFinance(
            summary,
            _input(money, source!, summary),
            widget.originalLines,
          )
        : const <String, ManualFinanceEffect>{};
    return FormExitGuard(
      dirty:
          !saved &&
          (amount.text.isNotEmpty ||
              note.text.isNotEmpty ||
              reason.text.isNotEmpty),
      busy: busy,
      managementProtected: !widget.cashier,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (kind.categorized)
            Text(
              tr(
                context,
                kind == ManualFinanceKind.income
                    ? 'financeIncomeHelp'
                    : 'financeExpenseHelp',
              ),
            ),
          MoneyField(
            controller: amount,
            label: tr(context, 'financeManualAmount'),
            currency: options.currency,
            enabled: !busy,
          ),
          if (kind.categorized)
            _picker(
              'financeManualCategory',
              category,
              options.categories,
              (value) => setState(() => category = value),
              categories: true,
            ),
          if (fixedSource)
            ListTile(
              title: Text(tr(context, 'financePaidFrom')),
              subtitle: Text(residual!['name'] as String),
            )
          else
            _picker(
              kind.direction > 0 ? 'financeReceivedTo' : 'financePaidFrom',
              source,
              options.accounts.where((a) => a['id'] != destination).toList(),
              (value) => setState(() {
                source = value;
                pieces = null;
              }),
            ),
          if (fixedDestination)
            ListTile(
              title: Text(tr(context, 'financeReceivedTo')),
              subtitle: Text(residual!['name'] as String),
            )
          else if (transfer)
            _picker(
              'financeReceivedTo',
              destination,
              options.accounts.where((a) => a['id'] != source).toList(),
              (value) => setState(() {
                destination = value;
                pieces = null;
              }),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'financeEffectiveDate')),
            subtitle: Text(
              app.management.clock.displayTime(
                effective ?? app.management.clock.milliseconds,
                options.zone,
              ),
            ),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: busy ? null : _pickTime,
          ),
          ManagedTextField(
            controller: note,
            maxLength: 1000,
            enabled: !busy,
            decoration: InputDecoration(
              labelText: tr(context, 'financeManualNote'),
            ),
          ),
          if (widget.original != null)
            ManagedTextField(
              controller: reason,
              maxLength: 1000,
              enabled: !busy,
              decoration: InputDecoration(
                labelText: tr(context, 'financeManualReason'),
              ),
            ),
          if (requiresPieces)
            OutlinedButton(
              onPressed: busy || options.session == null ? null : _pickPieces,
              child: Text(
                tr(
                  context,
                  options.session == null
                      ? 'm53CashSessionRequired'
                      : 'm53CashJournalCounts',
                ),
              ),
            ),
          if (pieces != null)
            Text(
              _balance(
                context,
                BigInt.from(pieces!.total.amountMinor) * _microsUnit,
                options.currency,
              ),
            ),
          for (final account
              in summary?.accounts ?? const <Map<String, Object?>>[])
            if (preview[account['id']] case final effect?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(account['name'] as String),
                subtitle: Text(
                  [
                    if (!effect.before.known) tr(context, 'financeUnknown'),
                    '${_balance(context, effect.before.recorded, options.currency)} → ${_balance(context, effect.before.recorded + effect.change, options.currency)}',
                  ].join('\n'),
                ),
              ),
          _ManualRecoveryControl(cashier: widget.cashier),
          if (error != null) Text(_error(context, error)),
          if (busy) const LinearProgressIndicator(),
          FilledButton(
            onPressed: busy || requiresPieces && options.session == null
                ? null
                : () => _submit(summary),
            child: Text(
              tr(
                context,
                widget.original != null ? 'financeManualEdit' : 'save',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: widget.summary,
    builder: (context, state) {
      if (state.hasError) {
        return Center(child: Text(_error(context, state.error)));
      }
      if (widget.summary != null && state.data == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return _body(state.data);
    },
  );
}

class _ManualFinancePolicyScreen extends StatefulWidget {
  const _ManualFinancePolicyScreen();
  @override
  State<_ManualFinancePolicyScreen> createState() =>
      _ManualFinancePolicyScreenState();
}

class _ManualFinancePolicyScreenState
    extends State<_ManualFinancePolicyScreen> {
  late final app = context.read<AppServices>();
  late final policy = app.finance.manualPolicy();
  int? flags, grants;
  bool busy = false;
  Object? error;

  Future<void> _save(ManualFinancePolicy baseline) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.saveManualPolicy(
        generation: app.database.generation,
        expected: baseline,
        flags: flags!,
        cashierFlags: grants!,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeManualSettings'))),
      body: FutureBuilder(
        future: policy,
        builder: (context, state) {
          if (state.hasError) {
            return Center(child: Text(_error(context, state.error)));
          }
          final data = state.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          flags ??= data.flags;
          grants ??= data.cashierFlags;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final kind in ManualFinanceKind.values.where(
                (k) => k.flag != 32 || k == ManualFinanceKind.asset,
              ))
                SwitchListTile(
                  title: Text(
                    kind.flag == 32
                        ? tr(context, 'financeSpecial')
                        : _manualLabel(context, kind),
                  ),
                  value: flags! & kind.flag != 0,
                  onChanged: busy
                      ? null
                      : (on) => setState(() {
                          flags = on ? flags! | kind.flag : flags! & ~kind.flag;
                        }),
                ),
              Text(tr(context, 'financeCashierGrantHelp')),
              for (final kind in ManualFinanceKind.values.where(
                (k) => k.categorized,
              ))
                CheckboxListTile(
                  title: Text(_manualLabel(context, kind)),
                  value: grants! & kind.flag != 0,
                  onChanged: busy
                      ? null
                      : (on) => setState(
                          () => grants = on == true
                              ? grants! | kind.flag
                              : grants! & ~kind.flag,
                        ),
                ),
              if (error != null) Text(_error(context, error)),
              FilledButton(
                onPressed: busy ? null : () => _save(data),
                child: Text(tr(context, 'save')),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _FinanceCategories extends StatefulWidget {
  const _FinanceCategories();
  @override
  State<_FinanceCategories> createState() => _FinanceCategoriesState();
}

class _FinanceCategoriesState extends State<_FinanceCategories> {
  late final service = context.read<AppServices>().finance;
  late Future<List<Map<String, Object?>>> rows = service.manualCategories();

  Future<void> _edit(
    ManualFinanceKind kind, [
    Map<String, Object?>? row,
  ]) async {
    await _open<void>(context, _FinanceCategoryForm(kind, row));
    if (mounted) setState(() => rows = service.manualCategories());
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeCategories'))),
      body: FutureBuilder(
        future: rows,
        builder: (context, state) {
          if (state.hasError) {
            return Center(child: Text(_error(context, state.error)));
          }
          final data = state.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final kind in ManualFinanceKind.values.where(
                (k) => k.categorized,
              ))
                ExpansionTile(
                  title: Text(_manualLabel(context, kind)),
                  children: [
                    ListTile(
                      leading: const Icon(Icons.add),
                      title: Text(tr(context, 'financeCategoryAdd')),
                      onTap: () => _edit(kind),
                    ),
                    for (final row in data.where(
                      (row) => row['kind'] == kind.name,
                    ))
                      ListTile(
                        title: Text(_categoryLabel(context, row)),
                        subtitle: row['archived'] == 1
                            ? Text(tr(context, 'financeArchived'))
                            : null,
                        onTap: () => _edit(kind, row),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _FinanceCategoryForm extends StatefulWidget {
  const _FinanceCategoryForm(this.kind, this.row);
  final ManualFinanceKind kind;
  final Map<String, Object?>? row;
  @override
  State<_FinanceCategoryForm> createState() => _FinanceCategoryFormState();
}

class _FinanceCategoryFormState extends State<_FinanceCategoryForm> {
  late final name = TextEditingController(
    text: widget.row == null ? '' : _categoryLabel(context, widget.row!),
  );
  late bool archived = widget.row?['archived'] == 1;
  bool busy = false;
  Object? error;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy) return;
    setState(() => busy = true);
    final app = context.read<AppServices>();
    final row = widget.row;
    try {
      await app.finance.saveManualCategory(
        generation: app.database.generation,
        kind: widget.kind,
        id: row?['id'] as String?,
        name: row != null && _categoryLabel(context, row) == name.text
            ? row['name'] as String
            : name.text,
        archived: archived,
        revision: row?['revision'] as int?,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeManualCategory'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ManagedTextField(
            controller: name,
            maxLength: 64,
            enabled: !busy,
            decoration: InputDecoration(
              labelText: tr(context, 'financeManualCategory'),
            ),
          ),
          if (widget.row != null)
            SwitchListTile(
              title: Text(tr(context, 'financeArchived')),
              value: archived,
              onChanged: busy
                  ? null
                  : (value) => setState(() => archived = value),
            ),
          if (error != null) Text(_error(context, error)),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Text(tr(context, 'save')),
          ),
        ],
      ),
    ),
  );
}
