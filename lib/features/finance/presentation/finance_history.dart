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

class _FinanceHistory extends StatefulWidget {
  const _FinanceHistory();

  @override
  State<_FinanceHistory> createState() => _FinanceHistoryState();
}

class _FinanceHistoryState extends State<_FinanceHistory> {
  late Future<FinancePage> _page = context
      .read<AppServices>()
      .finance
      .journal();
  final _anchors = <FinanceCursor?>[null];

  void _go(FinanceCursor? next, int generation, {bool back = false}) {
    if (back) {
      _anchors.removeLast();
    } else {
      _anchors.add(next);
    }
    setState(
      () => _page = context.read<AppServices>().finance.journal(
        after: _anchors.last,
        generation: generation,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeHistory'))),
      body: SafeArea(
        child: FutureBuilder(
          future: _page,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(_error(context, snapshot.error)));
            }
            final page = snapshot.data;
            if (page == null ||
                snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = page.entries;
            if (rows.isEmpty && _anchors.length == 1) {
              return Center(child: Text(tr(context, 'financeEmptyHistory')));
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
                  onTap: () => _open<void>(
                    context,
                    _FinanceDetail(row['id'] as String, page.generation),
                  ),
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
  late final _data = context.read<AppServices>().finance.detail(
    widget.id,
    widget.generation,
  );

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
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeHistory'))),
      body: SafeArea(
        child: FutureBuilder(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(_error(context, snapshot.error)));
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
