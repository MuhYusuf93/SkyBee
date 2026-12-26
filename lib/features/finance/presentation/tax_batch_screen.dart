part of 'finance_screen.dart';

class _TaxBatchPicker extends StatefulWidget {
  const _TaxBatchPicker(this.options);
  final ManualFinanceOptions options;

  @override
  State<_TaxBatchPicker> createState() => _TaxBatchPickerState();
}

class _TaxBatchPickerState extends State<_TaxBatchPicker> {
  late final app = context.read<AppServices>();
  final identities = <TaxIdentity>[];
  TaxIdentity? selected;
  BusinessPeriod? period;
  bool more = true, loading = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final last = identities.lastOrNull;
      final rows = await app.finance.recordedTaxIdentities(
        after: last == null ? null : (last.id, last.componentKind),
      );
      if (mounted) {
        setState(() {
          identities.addAll(rows);
          more = rows.length == 40;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final options = widget.options;
    final today = app.management.clock.today(options.zone);
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(labels.financeTaxBatchTitle)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<TaxIdentity>(
              isExpanded: true,
              initialValue: selected,
              decoration: InputDecoration(
                labelText: labels.financeTaxBatchIdentity,
              ),
              items: [
                for (final value in identities)
                  DropdownMenuItem(
                    value: value,
                    child: Text(
                      '${value.label} · ${value.componentKind == 'admin' ? labels.businessReportMetric_administration : labels.businessReportMetric_sales}',
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => selected = value),
            ),
            if (more && !loading)
              TextButton(
                onPressed: load,
                child: Text(labels.businessReportMore),
              ),
            if (loading) const LinearProgressIndicator(),
            if (error != null) Text(_error(context, error)),
            OutlinedButton(
              onPressed: () async {
                final end = DateTime.parse(today.iso);
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2000),
                  lastDate: end,
                  initialDateRange: period == null
                      ? DateTimeRange(
                          start: DateTime(end.year, end.month),
                          end: end,
                        )
                      : DateTimeRange(
                          start: DateTime.parse(period!.first.iso),
                          end: DateTime.parse(period!.last.iso),
                        ),
                );
                if (mounted && picked != null) {
                  setState(
                    () => period = (
                      first: _calendar(picked.start),
                      last: _calendar(picked.end),
                    ),
                  );
                }
              },
              child: Text(
                period == null
                    ? labels.financeTaxBatchPeriod
                    : '${period!.first.iso} – ${period!.last.iso}',
              ),
            ),
            FilledButton(
              onPressed: selected == null || period == null
                  ? null
                  : () async {
                      final done = await _open<bool>(
                        context,
                        _TaxSettlementForm(
                          options,
                          null,
                          null,
                          scope: (
                            identity: selected!,
                            period: period!,
                            day: today,
                          ),
                        ),
                      );
                      if (context.mounted && done == true) {
                        Navigator.pop(context, true);
                      }
                    },
              child: Text(labels.financeTaxSettlementTitle),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaxBatchHistory extends StatefulWidget {
  const _TaxBatchHistory(this.options, {this.batch});
  final ManualFinanceOptions options;
  final String? batch;

  @override
  State<_TaxBatchHistory> createState() => _TaxBatchHistoryState();
}

class _TaxBatchHistoryState extends State<_TaxBatchHistory> {
  late final app = context.read<AppServices>();
  final rows = <Map<String, Object?>>[];
  bool loading = false, more = true;
  Object? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final page = widget.batch == null
          ? await app.finance.taxBatchHistory(
              after: rows.lastOrNull?['sequence'] as int?,
            )
          : await app.finance.taxBatchDetails(
              widget.batch!,
              after: rows.lastOrNull?['position'] as int?,
            );
      if (mounted) {
        setState(() {
          rows.addAll(page);
          more = page.length == 30;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> reverse(Map<String, Object?> row) async {
    final id = row['rule_id'] as String;
    final changed = await _open<bool>(
      context,
      _TaxSettlementForm(
        widget.options,
        null,
        row,
        scope: (
          identity: (
            id: id,
            label: id,
            componentKind: row['component_kind'] as String,
          ),
          period: (
            first: CalendarDate(row['first_day'] as String),
            last: CalendarDate(row['last_day'] as String),
          ),
          day: app.management.clock.today(widget.options.zone),
        ),
      ),
    );
    if (mounted && changed == true) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    final options = widget.options;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(labels.financeTaxBatchHistory)),
        body: ListView.builder(
          itemCount: rows.length + 1,
          itemBuilder: (context, index) {
            if (index == rows.length) {
              return Column(
                children: [
                  if (error != null) Text(_error(context, error)),
                  if (loading) const LinearProgressIndicator(),
                  if (more && !loading)
                    TextButton(
                      onPressed: load,
                      child: Text(labels.businessReportMore),
                    ),
                  if (rows.isEmpty && !loading && error == null)
                    Text(labels.businessReportState_empty),
                ],
              );
            }
            final row = rows[index];
            final amount = moneyLabel(
              context,
              row['amount'] as int,
              currency: options.currency,
            );
            if (widget.batch != null) {
              return ListTile(
                title: Text(amount),
                subtitle: Text(
                  '${app.management.clock.displayTime(row['source_at'] as int, options.zone)} · ${row['sale_id']} · ${row['component']}',
                ),
              );
            }
            return ListTile(
              title: Text(row['reference'] as String),
              subtitle: Text(
                '$amount · ${row['account_name']} · ${row['source_count']}\n${row['reason']}',
              ),
              onTap: () => _open<void>(
                context,
                _TaxBatchHistory(options, batch: row['id'] as String),
              ),
              trailing: row['reverses'] == null && row['outstanding'] == 1
                  ? TextButton(
                      onPressed: () => reverse(row),
                      child: Text(labels.financeTaxSettlementReverse),
                    )
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class _RecordedTaxOverpayment extends StatelessWidget {
  const _RecordedTaxOverpayment(this.currency);
  final CurrencyPolicy currency;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: context.read<AppServices>().finance.recordedTaxOverpayment(),
    builder: (context, snapshot) {
      final total = snapshot.data;
      return total == null || total == BigInt.zero
          ? const SizedBox.shrink()
          : Text(
              AppLocalizations.of(context)!.financeTaxOverpayment(
                moneyCodec(
                  context,
                  currency: currency,
                ).formatSignedMinor(total),
              ),
            );
    },
  );
}
