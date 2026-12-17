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
  bool pendingUnit = false;

  String get unitKey => pendingUnit
      ? _pendingKey(packLabel, size.text)
      : productUnitId == null
      ? unit.name
      : '${productUnitId!.value}:$productUnitRevision';

  void restore(StockInput input) {
    quantity.text = input.count.toString();
    unit = input.unit;
    productUnitId = input.productUnitId;
    productUnitRevision = input.productUnitRevision;
    pendingUnit = false;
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

String _pendingKey(String label, Object factor) => 'pending:$factor:$label';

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
    this.pendingUnits = const [],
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
  final List<ProductUnitInput> pendingUnits;
  final String? baseLabel, manualPackLabel;
  final int? manualPackSize;

  String _key(ProductUnit unit) => '${unit.id.value}:${unit.revision}';
  String _label(BuildContext context, StockInputUnit unit) =>
      (unit == StockInputUnit.base ? baseLabel : null) ??
      tr(context, unit == StockInputUnit.base ? 'm31BaseUnit' : 'm31PackUnit');

  @override
  Widget build(BuildContext context) {
    final configured =
        controller.productUnitId != null || controller.pendingUnit;
    final current = controller.unitKey;
    final pending = {
      for (final unit in pendingUnits)
        _pendingKey(unit.label, unit.factor): unit,
    };
    final stale =
        configured &&
        !pending.containsKey(current) &&
        !units.any((unit) => _key(unit) == current);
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
        if (units.isEmpty && pending.isEmpty && !configured)
          DropdownButtonFormField<StockInputUnit>(
            initialValue: controller.unit,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr(context, 'm31InputUnit')),
            items: [
              for (final unit in StockInputUnit.values)
                DropdownMenuItem(
                  value: unit,
                  child: Text(_label(context, unit)),
                ),
            ],
            onChanged: !enabled
                ? null
                : (unit) {
                    if (unit == null) return;
                    controller.unit = unit;
                    onUnitChanged();
                  },
          )
        else
          DropdownButtonFormField<String>(
            key: ValueKey(current),
            initialValue: current,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr(context, 'm31InputUnit')),
            items: [
              for (final unit in StockInputUnit.values)
                DropdownMenuItem(
                  value: unit.name,
                  child: Text(_label(context, unit)),
                ),
              for (final unit in units)
                DropdownMenuItem(
                  value: _key(unit),
                  child: Text(
                    '${unit.label} × ${unit.factor}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              for (final entry in pending.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(
                    '${entry.value.label} × ${entry.value.factor}',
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
                    final unsaved = pending[value];
                    final label = selected?.label ?? unsaved?.label;
                    final factor = selected?.factor ?? unsaved?.factor;
                    controller.pendingUnit = unsaved != null;
                    controller.productUnitId = selected?.id;
                    controller.productUnitRevision = selected?.revision;
                    if (label != null && factor != null) {
                      controller.unit = StockInputUnit.pack;
                      controller.packLabel = label;
                      controller.size.text = factor.toString();
                    } else {
                      controller.unit = StockInputUnit.values.byName(value);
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
