import 'whole_quantity_formatter.dart';
import 'package:flutter/material.dart';
import '../../../l10n/localization.dart';
import '../domain/stock_input.dart';
import '../domain/product_unit.dart';
import '../../../core/domain/value_types.dart';
import '../../management/presentation/managed_text_field.dart';

/// Form-local ownership, shared by initial stock, receipts and physical count.
/// This controller holds input only; conversion rules live in StockInput.
final class StockInputController {
  StockInputController({String count = '0', int? packSize, String? packLabel})
    : quantity = TextEditingController(text: count),
      size = TextEditingController(text: packSize?.toString() ?? ''),
      packLabel = packLabel ?? 'box';
  final TextEditingController quantity;
  final TextEditingController size;
  String packLabel;
  StockInputUnit unit = StockInputUnit.base;
  EntityId? productUnitId;
  int? productUnitRevision;

  String get unitKey => productUnitId == null
      ? unit.name
      : '${productUnitId!.value}:$productUnitRevision';

  void restore(StockInput input) {
    quantity.text = input.count.toString();
    unit = input.unit;
    productUnitId = input.productUnitId;
    productUnitRevision = input.productUnitRevision;
    packLabel = input.packLabel ?? packLabel;
    if (input.packSize != null) size.text = input.packSize.toString();
  }

  /// Optional starting stock may be blank while retaining its input basis.
  StockInput parse({bool positive = false, bool allowBlank = false}) =>
      StockInput(
        allowBlank && !positive && quantity.text.isEmpty
            ? 0
            : parseWholeQuantity(quantity.text, positive: positive),
        unit: unit,
        packSize: unit == StockInputUnit.pack
            ? parseWholeQuantity(size.text, positive: true)
            : null,
        packLabel: unit == StockInputUnit.pack ? packLabel : null,
        productUnitId: productUnitId,
        productUnitRevision: productUnitRevision,
      );

  void dispose() {
    quantity.dispose();
    size.dispose();
  }
}

/// ValueListenableBuilder rebuilds previews, without rebuilding siblings during
/// locale/IME updates. Invalid edits are rejected whole, never digit-stripped.
class StockInputFields extends StatelessWidget {
  const StockInputFields({
    super.key,
    required this.controller,
    required this.onUnitChanged,
    required this.quantityLabel,
    this.enabled = true,
    this.quantityFirst = false,
    this.showQuantityHelp = true,
    this.quantityHelper,
    this.errorText,
    this.packErrorText,
    this.quantityFocus,
    this.packFocus,
    this.packFieldKey,
    this.units = const [],
    this.baseLabel,
    this.manualPackSize,
    this.manualPackLabel,
  });
  final StockInputController controller;
  final VoidCallback onUnitChanged;
  final String quantityLabel;
  final bool enabled, quantityFirst, showQuantityHelp;
  final String? quantityHelper;
  final String? errorText;
  final String? packErrorText;
  final FocusNode? quantityFocus, packFocus;
  final Key? packFieldKey;
  final List<ProductUnit> units;
  final String? baseLabel, manualPackLabel;
  final int? manualPackSize;

  String _key(ProductUnit unit) => '${unit.id.value}:${unit.revision}';
  @override
  Widget build(BuildContext context) {
    final configured = controller.productUnitId != null;
    final current = controller.unitKey;
    final stale = configured && !units.any((unit) => _key(unit) == current);
    final quantity = ManagedTextField(
      controller: controller.quantity,
      focusNode: quantityFocus,
      enabled: enabled,
      keyboardType: TextInputType.number,
      inputFormatters: const [WholeQuantityFormatter()],
      decoration: InputDecoration(
        labelText: configured
            ? '$quantityLabel (${controller.packLabel})'
            : controller.unit == StockInputUnit.base
            ? quantityLabel
            : tr(context, 'm31PackCount'),
        helperText:
            quantityHelper ??
            (showQuantityHelp ? tr(context, 'm31DigitsHelp') : null),
        errorText: errorText,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (quantityFirst) ...[quantity, const SizedBox(height: 8)],
        DropdownButtonFormField<String>(
          key: ValueKey(current),
          initialValue: current,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(context, 'm31InputUnit')),
          items: [
            for (final unit in StockInputUnit.values)
              DropdownMenuItem(
                value: unit.name,
                child: Text(
                  (unit == StockInputUnit.base ? baseLabel : null) ??
                      tr(
                        context,
                        unit == StockInputUnit.base
                            ? 'm31BaseUnit'
                            : 'm31PackUnit',
                      ),
                ),
              ),
            for (final unit in units)
              DropdownMenuItem(
                value: _key(unit),
                child: Text(
                  '${unit.label} × ${unit.factor}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (stale)
              DropdownMenuItem(
                value: current,
                enabled: false,
                child: Text(
                  '${controller.packLabel} × ${controller.size.text}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: !enabled
              ? null
              : (value) {
                  if (value == null) return;
                  final selected = units
                      .where((unit) => _key(unit) == value)
                      .firstOrNull;
                  if (selected != null) {
                    controller.unit = StockInputUnit.pack;
                    controller.productUnitId = selected.id;
                    controller.productUnitRevision = selected.revision;
                    controller.packLabel = selected.label;
                    controller.size.text = selected.factor.toString();
                  } else {
                    controller.unit = StockInputUnit.values.byName(value);
                    controller.productUnitId = null;
                    controller.productUnitRevision = null;
                    if (configured) {
                      controller.packLabel = manualPackLabel ?? 'box';
                      controller.size.text = manualPackSize?.toString() ?? '';
                    }
                  }
                  onUnitChanged();
                },
        ),
        if (!quantityFirst) quantity,
        if (controller.unit == StockInputUnit.pack) ...[
          if (!configured)
            ManagedTextField(
              controller: controller.size,
              key: packFieldKey,
              focusNode: packFocus,
              enabled: enabled,
              keyboardType: TextInputType.number,
              inputFormatters: const [WholeQuantityFormatter()],
              decoration: InputDecoration(
                labelText: tr(context, 'm31PackSize'),
                helperText: tr(context, 'm31ReceiptOverride'),
                errorText: packErrorText,
              ),
            ),
          ListenableBuilder(
            listenable: Listenable.merge([
              controller.quantity,
              controller.size,
            ]),
            builder: (context, _) {
              String preview;
              try {
                final input = controller.parse();
                preview = configured && baseLabel != null
                    ? '${input.count} × ${input.packSize} = ${input.quantityBase} $baseLabel'
                    : AppLocalizations.of(context)!.m31ConversionPreview(
                        input.count.toString(),
                        input.packSize.toString(),
                        input.quantityBase.toString(),
                      );
              } on Object {
                preview = tr(context, 'm31PreviewInvalid');
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(preview),
              );
            },
          ),
          if (stale) Text(tr(context, 'm511UnitChanged')),
        ],
      ],
    );
  }
}
