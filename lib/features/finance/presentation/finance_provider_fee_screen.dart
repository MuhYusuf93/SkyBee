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
    return '$id · ${remaining == null ? tr(context, 'financeUnknown') : moneyLabel(context, remaining.abs(), currency: widget.currency)}';
  }

  Future<void> _offset(
    Map<String, Object?> credit,
    List<Map<String, Object?>> payables,
  ) async {
    final amount = MoneyEditingController(), evidence = TextEditingController();
    Map<String, Object?>? payable;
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
                DropdownButtonFormField<Map<String, Object?>>(
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'financePayoutFeeDue'),
                  ),
                  items: [
                    for (final row in payables)
                      DropdownMenuItem(value: row, child: Text(_label(row))),
                  ],
                  onChanged: (value) => payable = value,
                ),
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
      final target = payable;
      if (target == null) throw const AppError('financeInvalid');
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
        setState(
          () => positions = app.finance.settlementFeePositions(widget.provider),
        );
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

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financePayoutPostedFee',
    _financeLoaded(positions, (rows) {
      final payables = rows
          .where((row) => (_remaining(row) ?? 0) > 0)
          .toList(growable: false);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) Text(_error(context, error)),
          for (final row in rows)
            ListTile(
              title: Text(
                tr(context, switch (_remaining(row)) {
                  null => 'financeUnknown',
                  < 0 => 'financePayoutFeeRecoverable',
                  > 0 => 'financePayoutFeeDue',
                  _ => 'financePayoutPostedFee',
                }),
              ),
              subtitle: Text(_label(row)),
              onTap: !busy && (_remaining(row) ?? 0) < 0 && payables.isNotEmpty
                  ? () => _offset(row, payables)
                  : null,
            ),
        ],
      );
    }),
  );
}
