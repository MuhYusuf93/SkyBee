part of 'cashier_screen.dart';

/// Subscribes only to the fields used by the total and tender action.
class _CashierPaymentActions extends StatelessWidget {
  const _CashierPaymentActions({required this.onPay});

  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final payment = context.select((CartProvider cart) {
      final draft = cart.snapshot;
      if (draft == null) return null;
      return (
        draft.taxIssue,
        draft.taxBlocked,
        draft.tax,
        draft.adminCharge,
        draft.total.amountMinor,
        draft.lines.isEmpty,
        draft.unavailable,
        cart.busy,
        cart.checkoutAttempt != null,
        cart.error,
      );
    });
    if (payment == null) return const SizedBox.shrink();
    final (
      taxIssue,
      taxBlocked,
      tax,
      adminCharge,
      total,
      empty,
      unavailable,
      busy,
      checking,
      error,
    ) = payment;
    return BottomActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                tr(context, error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final widgets = <Widget>[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (taxIssue case final issue?)
                      Text('${issue.label} · ${tr(context, issue.message)}')
                    else if (taxBlocked)
                      Text(tr(context, 'taxReviewRequired')),
                    if (tax case final tax?) TaxSummaryView(tax),
                    if (adminCharge case final charge?)
                      Text(
                        '${charge.rule.label}  ${operationalMoneyLabel(context, charge.amount)}',
                      ),
                    Text(tr(context, 'total')),
                    // Keep the chosen text scale and exact digits. Very
                    // long amounts can scroll horizontally, not shrink.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Text(
                        operationalMoneyLabel(context, total),
                        softWrap: false,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ],
                ),
                FilledButton(
                  onPressed:
                      busy ||
                          (!checking && (empty || unavailable || taxBlocked))
                      ? null
                      : onPay,
                  child: Text(
                    tr(
                      context,
                      busy
                          ? 'loading'
                          : checking
                          ? 'checkoutCheckResult'
                          : 'pay',
                    ),
                  ),
                ),
              ];
              return constraints.maxWidth >= 275 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 28
                  ? Row(
                      children: [
                        Expanded(child: widgets.first),
                        const SizedBox(width: 16),
                        widgets.last,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: widgets,
                    );
            },
          ),
        ],
      ),
    );
  }
}
