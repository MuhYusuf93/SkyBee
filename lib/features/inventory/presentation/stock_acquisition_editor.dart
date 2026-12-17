import 'package:flutter/material.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import '../domain/product_unit.dart';
import '../domain/stock_input.dart';
import 'confirm_free_cost.dart';
import 'expiry_date_field.dart';
import 'whole_quantity_formatter.dart';

typedef StockUnitOption = ({String label, int factor, ProductUnit? configured});

/// Edits one extra acquisition line without assigning its cost, quantity or
/// expiry to the other units being received.
final class StockAcquisitionEditor extends StatefulWidget {
  const StockAcquisitionEditor({
    super.key,
    required this.options,
    required this.baseLabel,
    required this.showCost,
    required this.requireCost,
    this.allowExpiry = false,
  });
  final List<StockUnitOption> options;
  final String baseLabel;
  final bool showCost, requireCost, allowExpiry;

  @override
  State<StockAcquisitionEditor> createState() => _StockAcquisitionEditorState();
}

class _StockAcquisitionEditorState extends State<StockAcquisitionEditor> {
  final count = TextEditingController();
  final expiry = TextEditingController();
  final cost = MoneyEditingController();
  StockUnitOption? unit;
  String? error;
  bool saving = false;

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      final quantity = parseWholeQuantity(count.text, positive: true);
      final selection = unit;
      final input = selection == null
          ? StockInput(quantity)
          : selection.configured == null
          ? StockInput(
              quantity,
              unit: StockInputUnit.pack,
              packLabel: selection.label,
              packSize: selection.factor,
            )
          : StockInput.configured(quantity, selection.configured!);
      final price = cost.text.isEmpty
          ? null
          : CostAmount.fromMoney(cost.parseMoney(finish: true));
      if (widget.requireCost && price == null) {
        throw const AppError('m53ReceiptCostRequired');
      }
      final date = expiry.text.isEmpty ? null : CalendarDate(expiry.text);
      final free = price?.micros == 0 && await confirmFreeCost(context, 0);
      if (!mounted || (price?.micros == 0 && !free)) return;
      Navigator.pop(
        context,
        StockAcquisitionPart(
          input,
          price,
          confirmedFree: free,
          expiry: date,
          requireConfigured: selection != null,
        ),
      );
    } catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    count.dispose();
    expiry.dispose();
    cost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = unit;
    final basis = selected?.label ?? widget.baseLabel;
    return AlertDialog(
      scrollable: true,
      title: Text(tr(context, 'm511AddCount')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<StockUnitOption>(
            initialValue: selected,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr(context, 'm31InputUnit')),
            items: [
              DropdownMenuItem(value: null, child: Text(widget.baseLabel)),
              for (final option in widget.options)
                DropdownMenuItem(
                  value: option,
                  child: Text(
                    '${option.label} × ${option.factor}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: saving
                ? null
                : (next) => setState(() {
                    if (unit != next) cost.clear();
                    unit = next;
                  }),
          ),
          ManagedTextField(
            controller: count,
            inputFormatters: const [WholeQuantityFormatter()],
            enabled: !saving,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: '${tr(context, 'unitQuantity')} ($basis)',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (int.tryParse(count.text) case final quantity? when quantity > 0)
            Text(
              '$quantity × ${selected?.factor ?? 1} = ${BigInt.from(quantity) * BigInt.from(selected?.factor ?? 1)} ${widget.baseLabel}',
            ),
          if (widget.showCost || widget.requireCost)
            MoneyField(
              controller: cost,
              enabled: !saving,
              label: '${tr(context, 'purchasePricePerUnit')} ($basis)',
            ),
          if (widget.allowExpiry)
            ExpiryDateField(controller: expiry, enabled: !saving),
          if (error != null)
            Text(
              tr(context, error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: Text(tr(context, 'save')),
        ),
      ],
    );
  }
}
