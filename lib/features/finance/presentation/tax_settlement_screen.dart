part of 'finance_screen.dart';

class _TaxSettlementScreen extends StatefulWidget {
  const _TaxSettlementScreen();

  @override
  State<_TaxSettlementScreen> createState() => _TaxSettlementScreenState();
}

class _TaxSettlementScreenState extends State<_TaxSettlementScreen> {
  late final app = context.read<AppServices>();
  late Future<ManualFinanceOptions> options = app.finance
      .businessFundingOptions();
  final sources = <RecordedTaxSource>[];
  final history = <Map<String, Object?>>[];
  bool showingHistory = false, loading = false, more = true;
  Object? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool restart = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
      if (restart) {
        sources.clear();
        history.clear();
        more = true;
        options = app.finance.businessFundingOptions();
      }
    });
    try {
      if (showingHistory) {
        final last = history.lastOrNull;
        final rows = await app.finance.taxSettlementHistory(
          after: last == null
              ? null
              : (
                  at: last['effective_at'] as int,
                  sequence: last['sequence'] as int,
                ),
        );
        if (!mounted) return;
        history.addAll(rows);
        more = rows.length == 30;
      } else {
        final last = sources.lastOrNull;
        final rows = await app.finance.recordedTaxSources(
          after: last == null ? null : (last.at, last.sale, last.component),
        );
        if (!mounted) return;
        sources.addAll(rows);
        more = rows.length == 30;
      }
    } catch (e) {
      if (mounted) error = e;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit(
    ManualFinanceOptions options, {
    RecordedTaxSource? source,
    Map<String, Object?>? reversal,
  }) async {
    final changed = await _open<bool>(
      context,
      _TaxSettlementForm(options, source, reversal),
    );
    if (mounted && changed == true) await load(restart: true);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(labels.financeTaxSettlementTitle)),
        body: FutureBuilder(
          future: options,
          builder: (context, value) {
            if (value.hasError) {
              return Center(child: Text(_error(context, value.error)));
            }
            final funds = value.data;
            if (funds == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(labels.financeTaxSettlementHelp),
                if (app.finance.collectiveTaxSupported) ...[
                  _RecordedTaxOverpayment(funds.currency),
                  FilledButton.tonal(
                    onPressed: () async {
                      final changed = await _open<bool>(
                        context,
                        _TaxBatchPicker(funds),
                      );
                      if (mounted && changed == true) await load(restart: true);
                    },
                    child: Text(labels.financeTaxBatchTitle),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      final changed = await _open<bool>(
                        context,
                        _TaxBatchHistory(funds),
                      );
                      if (mounted && changed == true) await load(restart: true);
                    },
                    child: Text(labels.financeTaxBatchHistory),
                  ),
                ],
                SwitchListTile(
                  title: Text(labels.financeTaxSettlementHistory),
                  value: showingHistory,
                  onChanged: loading
                      ? null
                      : (value) {
                          setState(() => showingHistory = value);
                          load(restart: true);
                        },
                ),
                if (!showingHistory)
                  for (final source in sources)
                    ListTile(
                      title: Text(source.label),
                      subtitle: Text(
                        '${app.management.clock.displayTime(source.at, funds.zone)} · ${moneyLabel(context, source.remaining, currency: funds.currency)}',
                      ),
                      onTap: () => edit(funds, source: source),
                    ),
                if (showingHistory)
                  for (final row in history)
                    ListTile(
                      title: Text(row['reference'] as String),
                      subtitle: Text(
                        '${row['account_name']} · ${moneyLabel(context, row['amount'] as int, currency: funds.currency)} · ${row['reason']}',
                      ),
                      trailing:
                          row['reverses'] == null && row['outstanding'] == 1
                          ? TextButton(
                              onPressed: () => edit(funds, reversal: row),
                              child: Text(labels.financeTaxSettlementReverse),
                            )
                          : null,
                    ),
                if (loading) const LinearProgressIndicator(),
                if (error != null) Text(_error(context, error)),
                if (!loading &&
                    error == null &&
                    (showingHistory ? history.isEmpty : sources.isEmpty))
                  Text(labels.businessReportState_empty),
                if (!loading && more)
                  TextButton(
                    onPressed: load,
                    child: Text(labels.businessReportMore),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TaxSettlementForm extends StatefulWidget {
  const _TaxSettlementForm(
    this.options,
    this.source,
    this.reversal, {
    this.scope,
  });
  final ManualFinanceOptions options;
  final RecordedTaxSource? source;
  final Map<String, Object?>? reversal;
  final TaxBatchScope? scope;

  @override
  State<_TaxSettlementForm> createState() => _TaxSettlementFormState();
}

class _TaxSettlementFormState extends State<_TaxSettlementForm> {
  late final app = context.read<AppServices>();
  final amount = MoneyEditingController();
  final reference = TextEditingController(), reason = TextEditingController();
  final operation = const IdGenerator().next().value;
  late CalendarDate day = app.management.clock.today(widget.options.zone);
  late String? account = widget.reversal?['account_id'] as String?;
  CashPieces? pieces;
  Object? error;
  bool saving = false;
  TaxBatchPreview? batchPreview;

  Future<void> previewBatch() async {
    setState(() {
      saving = true;
      error = null;
      batchPreview = null;
    });
    try {
      final value = await app.finance.previewTaxBatch((
        identity: widget.scope!.identity,
        period: widget.scope!.period,
        day: day,
      ));
      if (mounted) setState(() => batchPreview = value);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  bool get drawer =>
      account == widget.options.drawer && widget.options.drawerTracking;

  Future<void> submit() async {
    if (saving || account == null) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final options = widget.options;
      final reversal = widget.reversal;
      final fixed = reversal?['amount'] as int?;
      final money = fixed == null
          ? amount.parseMoney(finish: true)
          : Money.fromStoredMinor(
              fixed,
              options.currency.code,
              options.currency.scale,
            );
      if (!await freshAuthentication(
            context,
            financePurpose,
            waitForExit: true,
          ) ||
          !mounted) {
        return;
      }
      final proof = app.management.claimFresh(financePurpose);
      if (widget.scope case final scope?) {
        await app.finance.settleTaxBatch(
          operation: operation,
          generation: options.generation,
          proof: proof,
          scope: (identity: scope.identity, period: scope.period, day: day),
          preview: batchPreview,
          account: account!,
          money: money,
          reference: reference.text,
          reason: reason.text,
          reverses: reversal?['id'] as String?,
        );
      } else {
        await app.finance.settleRecordedTax(
          operation: operation,
          generation: options.generation,
          proof: proof,
          sale: widget.source?.sale ?? reversal!['sale_id'] as String,
          component:
              widget.source?.component ?? reversal!['component'] as String,
          account: account!,
          money: money,
          day: day,
          reference: reference.text,
          reason: reason.text,
          reverses: reversal?['id'] as String?,
          session: drawer ? options.session : null,
          pieces: pieces,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          batchPreview = null;
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    amount.dispose();
    reference.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final fixed = widget.reversal?['amount'] as int?;
    final options = widget.options;
    final scope = widget.scope;
    final accounts = options.accounts.where(
      (row) => scope == null || row['kind'] != 'drawer',
    );
    final title = fixed == null
        ? scope == null
              ? labels.financeTaxSettlementTitle
              : labels.financeTaxBatchTitle
        : labels.financeTaxSettlementReverse;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (scope != null) ...[
              Text(
                '${scope.identity.label} · ${scope.period.first.iso} – ${scope.period.last.iso}',
              ),
              Text(labels.financeTaxBatchHelp),
            ],
            if (widget.source case final source?)
              Text(
                '${source.label} · ${moneyLabel(context, source.remaining, currency: options.currency)}',
              ),
            DropdownButtonFormField<String>(
              initialValue: accounts.any((a) => a['id'] == account)
                  ? account
                  : null,
              decoration: InputDecoration(labelText: labels.financeAccounts),
              isExpanded: true,
              items: [
                for (final row in accounts)
                  DropdownMenuItem(
                    value: row['id'] as String,
                    child: Text(row['name'] as String),
                  ),
              ],
              onChanged: saving || fixed != null
                  ? null
                  : (value) => setState(() {
                      account = value;
                      pieces = null;
                    }),
            ),
            if (fixed == null)
              MoneyField(
                controller: amount,
                label: labels.financeManualAmount,
                currency: options.currency,
                enabled: !saving,
              )
            else
              Text(moneyLabel(context, fixed, currency: options.currency)),
            OutlinedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: DateTime.parse(day.iso),
                        firstDate: DateTime(2000),
                        lastDate: DateTime.parse(
                          app.management.clock.today(options.zone).iso,
                        ),
                      );
                      if (mounted && selected != null) {
                        setState(() {
                          day = _calendar(selected);
                          batchPreview = null;
                        });
                      }
                    },
              child: Text(day.iso),
            ),
            TextField(
              controller: reference,
              enabled: !saving,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: labels.financeTaxSettlementReference,
              ),
            ),
            TextField(
              controller: reason,
              enabled: !saving,
              maxLength: 300,
              decoration: InputDecoration(labelText: labels.investorEvidence),
            ),
            if (drawer && scope == null)
              OutlinedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final value = await _open<CashPieces>(
                          context,
                          CashPiecesScreen(
                            currency: options.currency,
                            titleKey: 'm53CashJournalCounts',
                            initial: pieces,
                          ),
                        );
                        if (mounted && value != null) {
                          setState(() => pieces = value);
                        }
                      },
                child: Text(
                  pieces == null
                      ? labels.m53CashJournalCounts
                      : moneyLabel(
                          context,
                          pieces!.total.amountMinor,
                          currency: options.currency,
                        ),
                ),
              ),
            if (error != null) Text(_error(context, error)),
            if (scope != null && fixed == null) ...[
              OutlinedButton(
                onPressed: saving ? null : previewBatch,
                child: Text(labels.financeTaxBatchPreview),
              ),
              if (batchPreview case final preview?)
                Text(
                  labels.financeTaxBatchEligible(
                    moneyCodec(
                      context,
                      currency: options.currency,
                    ).formatSignedMinor(preview.available),
                    preview.count,
                    preview.excluded,
                  ),
                ),
            ],
            FilledButton(
              onPressed:
                  saving ||
                      account == null ||
                      (scope != null && fixed == null && batchPreview == null)
                  ? null
                  : submit,
              child: Text(labels.m5Confirm),
            ),
          ],
        ),
      ),
    );
  }
}
