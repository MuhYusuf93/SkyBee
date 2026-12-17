import 'package:flutter/material.dart';

import '../../../core/domain/value_types.dart';
import '../../../core/domain/unit_search_terms.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../inventory/domain/product_unit.dart';
import '../../inventory/domain/stock_input.dart';
import '../../inventory/presentation/whole_quantity_formatter.dart';
import '../../catalog/domain/product_selection_filter.dart';
import '../domain/cashier_models.dart';
import '../domain/sale_unit_selection.dart';

/// A base SKU code or complete product title takes precedence over a suffix.
/// An explicit package suffix can preselect only one configured sellable unit.
List<ProductUnit> searchedUnits(
  CashierProduct product,
  String query,
  ProductSelectionFilter filter,
) {
  if (product.saleUnits.isEmpty) return const [];
  if (filter.packagingName case final label?) {
    final alternatives = unitSearchAlternatives(label);
    return product.saleUnits.where((unit) {
      if (!unitNameMatches(alternatives, unit.label, unit.alias)) {
        return false;
      }
      if (!filter.pricePerPackaging) return true;
      final price = _normalUnitMinor(product, unit);
      return (filter.minimumPriceMinor == null ||
              price >= BigInt.from(filter.minimumPriceMinor!)) &&
          (filter.maximumPriceMinor == null ||
              price <= BigInt.from(filter.maximumPriceMinor!));
    }).toList();
  }
  if (query.isEmpty) return const [];
  final code = query.trim();
  if (code == product.row['barcode'] || code == product.row['sku']) {
    return const [];
  }
  final exact = product.saleUnits
      .where((unit) => unit.barcode == code)
      .singleOrNull;
  if (exact != null) return [exact];
  final names = normalizeName(
    '${product.displayName} ${product.name} ${product.attributes.sizeText('en') ?? ''}',
  );
  final found = <EntityId, ProductUnit>{};
  for (final split in unitSearchSplits(query)) {
    if (split.prefix.isEmpty ||
        ' $names '.contains(' ${split.unit} ') ||
        !split.prefix.split(' ').every(names.contains)) {
      continue;
    }
    final suffix = unitSearchAlternatives(split.unit);
    for (final unit in product.saleUnits) {
      if (unitNameMatches(suffix, unit.label, unit.alias)) {
        found[unit.id] = unit;
      }
    }
  }
  return found.values.toList();
}

Future<ProductUnit?> chooseCashierUnit(
  BuildContext context,
  CashierProduct product,
  int inCart, {
  List<ProductUnit>? options,
}) => showModalBottomSheet<ProductUnit>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (sheet) => FractionallySizedBox(
    heightFactor: .65,
    child: ListView(
      children: [
        ListTile(
          title: Text(product.displayName),
          subtitle: Text(tr(sheet, 'm511SaleUnit')),
        ),
        for (final unit in options ?? product.saleUnits)
          ListTile(
            title: Text('${unit.label} × ${unit.factor}'),
            subtitle: Text(normalCashierUnitPrice(sheet, product, unit)),
            enabled: product.canSell(inCart + unit.factor),
            onTap: product.canSell(inCart + unit.factor)
                ? () => Navigator.pop(sheet, unit)
                : null,
          ),
      ],
    ),
  ),
);

String normalCashierUnitPrice(
  BuildContext context,
  CashierProduct product,
  ProductUnit unit,
) {
  final quoted = _normalUnitMinor(product, unit);
  if (quoted > BigInt.from(Money.maxAmountMinor)) {
    return tr(context, 'm510PricingRange');
  }
  return operationalMoneyLabel(
    context,
    quoted.toInt(),
    currency: CurrencyPolicy.forCode(product.price.currencyCode),
  );
}

BigInt _normalUnitMinor(CashierProduct product, ProductUnit unit) {
  final base =
      BigInt.from(product.price.amountMinor) * BigInt.from(unit.factor);
  final special = unit.priceMinor;
  return special == null || BigInt.from(special) >= base
      ? base
      : BigInt.from(special);
}

typedef CashierUnitMix = ({int base, List<SaleUnitSelection> selections});

/// The editor keeps base pieces and each package quantity independently. A
/// stale choice is shown in the original summary and must be entered again.
final class CashierUnitMixEditor extends StatefulWidget {
  const CashierUnitMixEditor({
    super.key,
    required this.line,
    required this.units,
  });
  final CartLine line;
  final List<ProductUnit> units;
  @override
  State<CashierUnitMixEditor> createState() => _CashierUnitMixEditorState();
}

class _CashierUnitMixEditorState extends State<CashierUnitMixEditor> {
  late final base = TextEditingController(
    text: widget.line.baseCount.toString(),
  );
  late final counts = {
    for (final unit in widget.units)
      unit.id: TextEditingController(
        text:
            widget.line.unitSelections
                .where((part) => part.matches(unit))
                .firstOrNull
                ?.count
                .toString() ??
            '',
      ),
  };
  bool valid = false;
  int? converted;

  CashierUnitMix _parse() {
    int count(TextEditingController field) =>
        field.text.isEmpty ? 0 : parseWholeQuantity(field.text);
    return (
      base: count(base),
      selections: [
        for (final unit in widget.units)
          if (count(counts[unit.id]!) case final value when value > 0)
            SaleUnitSelection(unit, value),
      ],
    );
  }

  void _update() {
    try {
      final mix = _parse();
      converted = checkedNonNegative(
        mix.selections.fold(
          BigInt.from(mix.base),
          (sum, part) => sum + BigInt.from(part.baseQuantity),
        ),
      );
      valid = converted! > 0 && widget.line.product.canSell(converted!);
    } on Object {
      valid = false;
      converted = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void dispose() {
    base.dispose();
    for (final controller in counts.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _count(
    TextEditingController controller,
    String label, {
    String? helper,
  }) => TextField(
    keyboardType: TextInputType.number,
    controller: controller,
    inputFormatters: const [WholeQuantityFormatter()],
    decoration: InputDecoration(labelText: label, helperText: helper),
    onChanged: (_) => setState(_update),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.line.product.displayName),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.line.unitsChanged) Text(tr(context, 'm511UnitChanged')),
        if (widget.line.unitSelections.isNotEmpty)
          Text(widget.line.unitSummary),
        _count(base, widget.line.product.baseUnit),
        for (final unit in widget.units)
          _count(
            counts[unit.id]!,
            '${unit.label} × ${unit.factor}',
            helper: normalCashierUnitPrice(context, widget.line.product, unit),
          ),
        const SizedBox(height: 12),
        Text(
          '${widget.line.quantity} → ${converted ?? '—'} ${widget.line.product.baseUnit}',
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed: valid ? () => Navigator.pop(context, _parse()) : null,
        child: Text(tr(context, 'save')),
      ),
    ],
  );
}
