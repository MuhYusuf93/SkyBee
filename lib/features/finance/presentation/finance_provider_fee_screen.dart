part of 'finance_screen.dart';

class _ProviderFeeReview extends StatefulWidget {
  const _ProviderFeeReview(this.provider, this.currency);
  final String provider;
  final CurrencyPolicy currency;

  @override
  State<_ProviderFeeReview> createState() => _ProviderFeeReviewState();
}

class _ProviderFeeReviewState extends State<_ProviderFeeReview> {
  late final app = context.read<AppServices>();
  late final generation = app.database.generation;
  late var positions = app.finance.settlementFeePositions(widget.provider);
  late var offsets = app.finance.providerFeeOffsets(widget.provider);
  ProviderFeeStatus? filter;
  ProviderFeeCursor? before;
  int? beforeOffset;
  Object? error;
  bool busy = false;

  int? _remaining(Map<String, Object?> row) {
    final confirmed = row['confirmed'] as int?;
    return confirmed == null
        ? null
        : confirmed - (row['deducted'] as int) + (row['offset_delta'] as int);
  }

  String _label(Map<String, Object?> row) {
    final remaining = _remaining(row);
    final id = (row['refund_id'] as String).substring(0, 8);
    final at = row['sold_at'] as int?;
    final receipt = at == null
        ? null
        : SaleReceipt.numberFor(
            EntityId(row['sale_transaction_id'] as String),
            at,
          );
    return '${receipt == null ? id : '$receipt · $id'} · ${remaining == null ? tr(context, 'financeUnknown') : moneyLabel(context, remaining.abs(), currency: widget.currency)}';
  }

  void _reload() {
    positions = app.finance.settlementFeePositions(
      widget.provider,
      before: before,
      status: filter,
    );
    offsets = app.finance.providerFeeOffsets(
      widget.provider,
      before: beforeOffset,
    );
  }

  Future<void> _offset(Map<String, Object?> credit) async {
    final target = await _open<Map<String, Object?>>(
      context,
      _PayableFeePicker(widget.provider, widget.currency),
    );
    if (target == null || !mounted) return;
    final amount = MoneyEditingController(), evidence = TextEditingController();
    try {
      final approved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr(context, 'financePayoutFeeOffset')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_label(credit)),
                Text(_label(target)),
                MoneyField(
                  controller: amount,
                  currency: widget.currency,
                  label: tr(context, 'financeStatementLinkAmount'),
                ),
                ManagedTextField(
                  controller: evidence,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: tr(context, 'financePayoutEvidence'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'save')),
            ),
          ],
        ),
      );
      if (approved != true || !mounted) return;
      final value = moneyCodec(
        context,
        currency: widget.currency,
      ).parse(amount.text).amountMinor;
      setState(() {
        busy = true;
        error = null;
      });
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.offsetProviderFee(
        id: const IdGenerator().next().value,
        provider: widget.provider,
        credit: credit['refund_id'] as String,
        creditRevision: credit['revision'] as int,
        payable: target['refund_id'] as String,
        payableRevision: target['revision'] as int,
        amount: value,
        evidence: evidence.text,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) {
        setState(_reload);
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
      amount.dispose();
      evidence.dispose();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _reverse(Map<String, Object?> row) async {
    final reason = TextEditingController();
    try {
      final approved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr(context, 'financeFeeOffsetUndo')),
          content: ManagedTextField(
            controller: reason,
            maxLength: 1000,
            decoration: InputDecoration(
              labelText: tr(context, 'financeManualReason'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'save')),
            ),
          ],
        ),
      );
      if (approved != true || !mounted) return;
      setState(() {
        busy = true;
        error = null;
      });
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.reverseProviderFeeOffset(
        id: const IdGenerator().next().value,
        provider: widget.provider,
        original: row['id'] as String,
        creditRevision: row['current_credit'] as int,
        payableRevision: row['current_payable'] as int,
        reason: reason.text,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) setState(_reload);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      reason.dispose();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayoutPostedFee',
    _financeLoaded(positions, (rows) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) Text(_error(context, error)),
          DropdownButtonFormField<ProviderFeeStatus>(
            initialValue: filter,
            isExpanded: true,
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(tr(context, 'financeFilterAll')),
              ),
              for (final (status, label) in [
                (ProviderFeeStatus.payable, 'financePayoutFeeDue'),
                (ProviderFeeStatus.recoverable, 'financePayoutFeeRecoverable'),
                (ProviderFeeStatus.unknown, 'financeUnknown'),
                (ProviderFeeStatus.settled, 'financeFeeSettled'),
              ])
                DropdownMenuItem(
                  value: status,
                  child: Text(tr(context, label)),
                ),
            ],
            onChanged: busy
                ? null
                : (value) => setState(() {
                    filter = value;
                    before = null;
                    _reload();
                  }),
          ),
          for (final row in rows)
            ListTile(
              title: Text(
                tr(context, switch (_remaining(row)) {
                  null => 'financeUnknown',
                  < 0 => 'financePayoutFeeRecoverable',
                  > 0 => 'financePayoutFeeDue',
                  _ => 'financeFeeSettled',
                }),
              ),
              subtitle: Text(_label(row)),
              onTap: !busy && (_remaining(row) ?? 0) < 0
                  ? () => _offset(row)
                  : null,
            ),
          if (rows.length == 25)
            TextButton(
              onPressed: () => setState(() {
                before = _feeCursor(rows.last);
                _reload();
              }),
              child: Text(tr(context, 'loadMore')),
            ),
          if (before != null)
            TextButton(
              onPressed: () => setState(() {
                before = null;
                _reload();
              }),
              child: Text(tr(context, 'reload')),
            ),
          if (app.finance.settlementRefinementEnabled)
            ExpansionTile(
              title: Text(tr(context, 'financeFeeOffsetHistory')),
              children: [
                _financeLoaded(
                  offsets,
                  (entries) => Column(
                    children: [
                      for (final row in entries)
                        ListTile(
                          title: Text(
                            '${moneyLabel(context, row['amount'] as int, currency: widget.currency)} · ${(row['credit_refund'] as String).substring(0, 8)} → ${(row['payable_refund'] as String).substring(0, 8)}',
                          ),
                          subtitle: Text(
                            '${row['evidence']}\n${row['reversal_reason'] ?? tr(context, 'financeFeeOffsetUndo')}',
                          ),
                          onTap: busy || row['reversal_reason'] != null
                              ? null
                              : () => _reverse(row),
                        ),
                      if (entries.length == 25)
                        TextButton(
                          onPressed: () => setState(() {
                            beforeOffset = entries.last['sequence'] as int;
                            _reload();
                          }),
                          child: Text(tr(context, 'loadMore')),
                        ),
                      if (beforeOffset != null)
                        TextButton(
                          onPressed: () => setState(() {
                            beforeOffset = null;
                            _reload();
                          }),
                          child: Text(tr(context, 'reload')),
                        ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      );
    }),
  );
}

ProviderFeeCursor _feeCursor(Map<String, Object?> row) =>
    (at: row['source_at'] as int, id: row['refund_id'] as String);

class _PayableFeePicker extends StatefulWidget {
  const _PayableFeePicker(this.provider, this.currency);
  final String provider;
  final CurrencyPolicy currency;

  @override
  State<_PayableFeePicker> createState() => _PayableFeePickerState();
}

class _PayableFeePickerState extends State<_PayableFeePicker> {
  late final finance = context.read<AppServices>().finance;
  late var positions = _load();
  Future<List<Map<String, Object?>>> _load([ProviderFeeCursor? cursor]) =>
      finance.settlementFeePositions(
        widget.provider,
        before: cursor,
        status: ProviderFeeStatus.payable,
      );

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayoutFeeDue',
    _financeLoaded(
      positions,
      (rows) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (rows.isEmpty) Text(tr(context, 'financeRecoveryEmpty')),
          for (final row in rows)
            ListTile(
              title: Text((row['refund_id'] as String).substring(0, 8)),
              subtitle: Text(
                moneyLabel(
                  context,
                  (row['confirmed'] as int) -
                      (row['deducted'] as int) +
                      (row['offset_delta'] as int),
                  currency: widget.currency,
                ),
              ),
              onTap: () => Navigator.pop(context, row),
            ),
          if (rows.length == 25)
            TextButton(
              onPressed: () =>
                  setState(() => positions = _load(_feeCursor(rows.last))),
              child: Text(tr(context, 'loadMore')),
            ),
        ],
      ),
    ),
  );
}
