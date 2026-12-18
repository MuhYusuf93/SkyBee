import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/localization.dart';
import '../../../core/money/money_field.dart';
import '../../cashier/presentation/cart_provider.dart';
import '../../management/presentation/managed_text_field.dart';

/// The requested points are written through CartProvider, which replaces
/// the payment revision and recalculates the final cash and non-cash amounts.
class CashierRedemption extends StatelessWidget {
  const CashierRedemption({super.key, required this.disabled});
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CartProvider>();
    final cart = provider.snapshot!;
    final quote = cart.loyalty;
    if (quote == null ||
        (quote.requested == 0 &&
            (!quote.program.points.enabled || quote.member == null))) {
      return const SizedBox.shrink();
    }
    final usable = !disabled && !provider.busy;
    final value = operationalMoneyLabel(
      context,
      quote.program.points.value,
      currency: cart.currency,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (quote.program.points.enabled && quote.member != null) ...[
          Text(
            '${tr(context, 'm512Available')} · ${quote.member!.balance.clamp(0, 9007199254740991)}',
          ),
          Text('${tr(context, 'm512PointsPerUnit')} · $value'),
        ],
        if (quote.discount > 0)
          Text(
            '${tr(context, 'm512Discount')} (${quote.requested}) · ${operationalMoneyLabel(context, quote.discount, currency: cart.currency)}',
          ),
        if (quote.blocked ||
            (quote.maximum == 0 && quote.program.points.enabled))
          Text(tr(context, 'm512RedemptionUnavailable')),
        Wrap(
          children: [
            if (quote.maximum > 0)
              TextButton(
                onPressed: usable && !cart.priceChanged
                    ? () async {
                        final points = await showDialog<int>(
                          context: context,
                          builder: (_) => _RedemptionInput(
                            quote.requested,
                            quote.program.points.minimum,
                            quote.maximum,
                          ),
                        );
                        if (context.mounted && points != null) {
                          await provider.redeem(cart.revision, points);
                        }
                      }
                    : null,
                child: Text(tr(context, 'm512Redeem')),
              ),
            if (quote.requested > 0)
              TextButton(
                onPressed: usable
                    ? () => provider.redeem(cart.revision, 0)
                    : null,
                child: Text(tr(context, 'remove')),
              ),
          ],
        ),
        if (provider.error case final error?)
          if (error == 'm512RedemptionUnavailable' || error == 'm3DraftChanged')
            Text(tr(context, error)),
      ],
    );
  }
}

class _RedemptionInput extends StatefulWidget {
  const _RedemptionInput(this.current, this.minimum, this.maximum);
  final int current, minimum, maximum;

  @override
  State<_RedemptionInput> createState() => _RedemptionInputState();
}

class _RedemptionInputState extends State<_RedemptionInput> {
  late final controller = TextEditingController(
    text: widget.current > 0 ? '${widget.current}' : '',
  );
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'm512Redeem')),
    scrollable: true,
    content: ManagedTextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: tr(context, 'm512Points'),
        helperText: '${widget.minimum}–${widget.maximum}',
        errorText: error == null ? null : tr(context, error!),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      TextButton(
        onPressed: () => setState(() => controller.text = '${widget.maximum}'),
        child: Text(tr(context, 'm512MaxRedeem')),
      ),
      FilledButton(
        onPressed: () {
          final value = int.tryParse(controller.text.trim());
          if (value == null ||
              value < widget.minimum ||
              value > widget.maximum) {
            setState(() => error = 'm512RedemptionUnavailable');
          } else {
            Navigator.pop(context, value);
          }
        },
        child: Text(tr(context, 'm512Redeem')),
      ),
    ],
  );
}
