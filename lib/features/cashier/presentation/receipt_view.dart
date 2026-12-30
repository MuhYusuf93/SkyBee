import '../../tax/domain/tax_summary.dart';
import '../../pricing/domain/pricing_sale_facts.dart';
import 'package:flutter/material.dart';
import '../../../app/skybee_colors.dart';
import '../../inventory/presentation/product_attributes_view.dart';
import '../../inventory/domain/product_attributes.dart';
import '../../../core/money/money_field.dart';
import '../../../core/money/money.dart';
import '../../../core/presentation/contact_output_link.dart';
import '../../../l10n/localization.dart';
import '../domain/cashier_models.dart';
import '../domain/quantity_promotion.dart';
import '../../printer/presentation/receipt_print_actions.dart';
import '../../printer/presentation/digital_receipt_action.dart';

/// Read-only post-commit receipt. No printing transport or stock writes here.
class ReceiptView extends StatelessWidget {
  const ReceiptView({
    super.key,
    required this.receipt,
    required this.time,
    this.onNext,
    this.recovered = false,
    this.embedded = false,
    this.digitalOutput = false,
    this.operationalCurrency = false,
    this.nextError,
    this.guidance,
  });
  final SaleReceipt receipt;
  final String time;
  final VoidCallback? onNext;
  final bool recovered;
  final bool embedded, operationalCurrency;
  final bool digitalOutput;
  final String? nextError;
  final Widget? guidance;
  @override
  Widget build(BuildContext context) {
    final currency = CurrencyPolicy.forCode(receipt.total.currencyCode);
    final roles = SkyBeeColors.of(context);
    final status = receipt.reversed
        ? roles.neutral
        : recovered
        ? roles.information
        : roles.success;
    String amount(int value) => operationalCurrency
        ? operationalMoneyLabel(context, value, currency: currency)
        : moneyLabel(context, value, currency: currency);
    return ListView(
      shrinkWrap: embedded,
      physics: embedded ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkyBeeStatus(
                  label: tr(
                    context,
                    receipt.reversed
                        ? 'm4Cancelled'
                        : recovered
                        ? 'm3RecoveredSale'
                        : 'm3SaleSaved',
                  ),
                  icon: receipt.reversed
                      ? Icons.undo
                      : recovered
                      ? Icons.info_outline
                      : Icons.check_circle_outline,
                  colors: status,
                ),
                const SizedBox(height: 8),
                Text(
                  '${tr(context, 'total')}: ${amount(receipt.total.amountMinor)}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text('${tr(context, 'm3ReceiptNumber')}: ${receipt.number}'),
              ],
            ),
          ),
        ),
        ?guidance,
        Text(time),
        if (receipt.customerName != null)
          Text('${tr(context, 'm3Customer')}: ${receipt.customerName}'),
        if (receipt.customerPhone != null)
          ContactOutputLink.phone(receipt.customerPhone!),
        const Divider(),
        for (final item in receipt.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['product_name_snapshot'] as String),
                ProductAttributesView(
                  currency: currency,
                  attributes: ProductAttributes.fromRow(
                    item,
                    suffix: '_snapshot',
                  ),
                ),
                if (item['pricing_mode'] == 'wholesale')
                  Text(tr(context, 'm31Wholesale')),
                if (adaptiveReceiptUnits(item['adaptive_price_json'] as String?)
                    case final units when units.isNotEmpty)
                  for (final unit in units) Text(unit)
                else
                  Text(
                    '${item['quantity']} × ${amount(item['unit_price_rupiah'] as int)}',
                  ),
                Text(amount(item['total_rupiah'] as int)),
                if (item['adaptive_price_json'] case final String facts) ...[
                  for (final label in adaptiveReceiptLabels(facts)) Text(label),
                  if ((item['discount_minor'] as int? ?? 0) > 0)
                    Text(
                      '${tr(context, 'm52Discount')}: ${amount(item['discount_minor'] as int)}',
                    ),
                ],
                if (item['promo_snapshot_json'] != null) ...[
                  Text(
                    QuantityPromotion.parse(
                      item['promo_snapshot_json'] as String,
                    )!.name,
                  ),
                  Text(
                    '${tr(context, 'm52Gross')}: ${amount(item['gross_minor'] as int)}',
                  ),
                  Text(
                    '${tr(context, 'm52Discount')}: ${amount(item['discount_minor'] as int)}',
                  ),
                ],
              ],
            ),
          ),
        for (final line in taxLines(
          receipt.taxes,
          Localizations.localeOf(context).languageCode == 'id',
          amount,
        ))
          Text(line),
        if (receipt.adminAmount > 0)
          Text('${receipt.adminLabel} ${amount(receipt.adminAmount)}'),
        for (final part in receipt.paymentNames)
          Text(
            "${part.id == 'transfer' ? tr(context, 'm54PayTransfer') : part.name} ${amount(part.amount)}",
          ),
        if (receipt.roundingMinor > 0) ...[
          Text(
            '${tr(context, 'm54BeforeRounding')} ${amount(receipt.total.amountMinor + receipt.roundingMinor)}',
          ),
          Text(
            '${tr(context, 'm54CashRounding')} ${amount(receipt.roundingMinor)}',
          ),
        ],
        if (receipt.nonCash case final external?) ...[
          Text(
            '${tr(context, 'm54NetCash')} ${amount(receipt.cashTender?.applied.amountMinor ?? 0)}',
          ),
          Text(
            '${tr(context, external.method.name == 'qris' ? 'm54PayQris' : 'm54PayTransfer')} ${amount(external.amount.amountMinor)}',
          ),
          Text(
            tr(context, 'm54ManualPaymentRecorded'),
            style: embedded ? Theme.of(context).textTheme.titleLarge : null,
          ),
        ],
        if (receipt.cashTender != null) ...[
          Text(
            '${tr(context, 'm51Tender')}: ${amount(receipt.cashTender!.received.amountMinor)}',
          ),
          Text(
            '${tr(context, 'm51Change')}: ${amount(receipt.cashTender!.change.amountMinor)}',
            style: embedded ? null : Theme.of(context).textTheme.headlineMedium,
          ),
        ],
        Text('${tr(context, 'm3Paid')}: ${amount(receipt.paid.amountMinor)}'),
        Text(
          '${tr(context, 'm3RemainingDebt')}: ${amount(receipt.outstanding)}',
        ),
        const SizedBox(height: 16),
        ReceiptPrintActions(saleId: receipt.id, history: embedded),
        if (digitalOutput)
          DigitalReceiptAction(sale: receipt.id, history: embedded),
        if (nextError != null)
          Text(
            tr(context, nextError!),
            key: const ValueKey('receipt-next-error'),
          ),
        if (onNext != null)
          FilledButton(
            onPressed: onNext,
            child: Text(tr(context, 'm3NextSale')),
          ),
      ],
    );
  }
}
