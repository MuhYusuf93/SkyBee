import 'package:flutter/material.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import '../domain/product_unit.dart';
import '../domain/stock_input.dart';
import 'whole_quantity_formatter.dart';

/// Keeps in-progress edits inside the dialog until the operator confirms them.
final class ProductUnitEditor extends StatefulWidget {
  const ProductUnitEditor({
    super.key,
    this.unit,
    required this.baseLabel,
    this.allowBarcode = true,
  });

  final ProductUnitInput? unit;
  final String baseLabel;
  final bool allowBarcode;

  @override
  State<ProductUnitEditor> createState() => _ProductUnitEditorState();
}

class _ProductUnitEditorState extends State<ProductUnitEditor> {
  late final label = TextEditingController(text: widget.unit?.label);
  late final alias = TextEditingController(text: widget.unit?.alias);
  late final factor = TextEditingController(
    text: widget.unit?.factor.toString(),
  );
  late final barcode = TextEditingController(text: widget.unit?.barcode);
  final price = MoneyEditingController();
  late bool purchase = widget.unit?.purchase ?? true;
  late bool sale = widget.unit?.sale ?? true;
  late bool active = widget.unit?.active ?? true;
  String? error;
  bool initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    if (widget.unit?.price case final value?) {
      price.text = moneyCodec(context).format(value, label: false);
    }
  }

  @override
  void dispose() {
    for (final controller in [label, alias, factor, barcode, price]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    try {
      final name = ProductUnit.validateLabel(label.text);
      final multiplier = parseWholeQuantity(factor.text, positive: true);
      if (!purchase && !sale) throw const AppError('m511UnitInvalid');
      Navigator.pop(
        context,
        ProductUnitInput(
          id: widget.unit?.id,
          label: name,
          alias: alias.text.trim(),
          factor: multiplier,
          price: price.text.isEmpty ? null : price.parseMoney(finish: true),
          barcode: !widget.allowBarcode || barcode.text.trim().isEmpty
              ? null
              : barcode.text.trim(),
          active: active,
          purchase: purchase,
          sale: sale,
        ),
      );
    } on AppError catch (failure) {
      setState(() => error = tr(context, failure.message));
    } on FormatException {
      setState(() => error = tr(context, 'm511UnitInvalid'));
    } on RangeError {
      setState(() => error = tr(context, 'm511UnitInvalid'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final unitLabel = label.text.trim();
    final multiplier = int.tryParse(factor.text) ?? 0;
    return AlertDialog(
      scrollable: true,
      title: Text(
        tr(context, widget.unit == null ? 'm511AddUnit' : 'm511EditUnit'),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ManagedTextField(
            controller: label,
            decoration: InputDecoration(labelText: tr(context, 'm511UnitName')),
            maxLength: 80,
            onChanged: (_) => setState(() {}),
          ),
          ManagedTextField(
            controller: factor,
            decoration: InputDecoration(labelText: tr(context, 'm511Factor')),
            keyboardType: TextInputType.number,
            inputFormatters: const [WholeQuantityFormatter()],
            onChanged: (_) => setState(() {}),
          ),
          if (unitLabel.isNotEmpty && multiplier > 0)
            Text('1 $unitLabel = $multiplier ${widget.baseLabel}'),
          ManagedTextField(
            controller: alias,
            decoration: InputDecoration(
              labelText: tr(context, 'm511UnitAlias'),
            ),
            maxLength: 80,
          ),
          if (widget.allowBarcode)
            ManagedTextField(
              controller: barcode,
              decoration: InputDecoration(
                labelText: tr(context, 'barcodeOptional'),
              ),
              maxLength: 256,
            ),
          MoneyField(controller: price, label: tr(context, 'm511UnitPrice')),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: purchase,
            title: Text(tr(context, 'm511PurchaseUnit')),
            onChanged: (value) => setState(() => purchase = value!),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: sale,
            title: Text(tr(context, 'm511SaleUnit')),
            onChanged: (value) => setState(() => sale = value!),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: active,
            title: Text(tr(context, 'm511ActiveUnit')),
            onChanged: (value) => setState(() => active = value),
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(tr(context, 'save'))),
      ],
    );
  }
}
