part of 'product_form.dart';

/// The form retains controllers, focus and validation while these sections
/// render the disclosed size and packaging fields.
class _ProductFormAttributes extends StatelessWidget {
  const _ProductFormAttributes({
    required this.controller,
    required this.expanded,
    required this.onExpansionChanged,
    required this.sizeFields,
    required this.unitFields,
    required this.packaging,
  });

  final ExpansibleController controller;
  final bool expanded;
  final ValueChanged<bool> onExpansionChanged;
  final _ProductSizeFields? sizeFields;
  final _ProductUnitFields? unitFields;
  final List<Widget> packaging;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: const ValueKey('product-attributes'),
    controller: controller,
    initiallyExpanded: expanded,
    onExpansionChanged: onExpansionChanged,
    title: Text(tr(context, 'm56SizePackaging')),
    tilePadding: EdgeInsets.zero,
    children: [
      ?sizeFields,
      if (unitFields != null) ...[const SizedBox(height: 16), unitFields!],
      if (packaging.isNotEmpty) ...[
        const SizedBox(height: 16),
        ...packaging,
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(tr(context, 'm31PackConfigHelp')),
        ),
      ],
      Text(tr(context, 'm51AttributesHelp')),
    ],
  );
}

class _ProductSizeFields extends StatelessWidget {
  const _ProductSizeFields({
    required this.anchor,
    required this.size,
    required this.sizeFocus,
    required this.language,
    required this.sizeUnit,
    required this.sizeError,
    required this.busy,
    required this.onSizeUnitChanged,
  });

  final GlobalKey anchor;
  final TextEditingController size;
  final FocusNode sizeFocus;
  final String language;
  final String? sizeUnit, sizeError;
  final bool busy;
  final ValueChanged<String?> onSizeUnitChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      KeyedSubtree(
        key: anchor,
        child: ManagedTextField(
          controller: size,
          key: const ValueKey('product-size-input'),
          inputFormatters: [SizeInputFormatter(language)],
          enabled: !busy,
          focusNode: sizeFocus,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            label: Text(tr(context, 'm51Size'), maxLines: 2),
            helperText: tr(context, 'm51SizeHelp'),
            errorText: sizeError,
          ),
        ),
      ),
      DropdownButtonFormField<String>(
        initialValue: sizeUnit,
        isExpanded: true,
        itemHeight: null,
        key: const ValueKey('product-size-unit'),
        decoration: InputDecoration(labelText: tr(context, 'm51Unit')),
        items: [
          DropdownMenuItem<String>(
            value: null,
            child: Text(
              tr(context, 'm51NoUnit'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (final unit in ProductAttributes.units)
            DropdownMenuItem(
              value: unit,
              child: Text(
                unit == 'l'
                    ? tr(context, 'm51Liter')
                    : unit == 'ons'
                    ? tr(context, 'm53Ons')
                    : unit,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: busy ? null : onSizeUnitChanged,
      ),
    ],
  );
}

class _ProductUnitFields extends StatelessWidget {
  const _ProductUnitFields({
    required this.baseUnit,
    required this.units,
    required this.busy,
    required this.onBaseUnitChanged,
    required this.editUnit,
  });

  final TextEditingController baseUnit;
  final List<ProductUnitInput> units;
  final bool busy;
  final ValueChanged<String> onBaseUnitChanged;
  final ValueChanged<int?> editUnit;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(tr(context, 'm511Units')),
    children: [
      ManagedTextField(
        controller: baseUnit,
        enabled: !busy,
        maxLength: 80,
        decoration: InputDecoration(labelText: tr(context, 'm511BaseUnit')),
        onChanged: onBaseUnitChanged,
      ),
      for (var i = 0; i < units.length; i++)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(units[i].label),
          subtitle: Text(
            '1 ${units[i].label} = ${units[i].factor} ${baseUnit.text}',
          ),
          trailing: units[i].active
              ? const Icon(Icons.edit_outlined)
              : Text(tr(context, 'm511InactiveUnit')),
          onTap: busy ? null : () => editUnit(i),
        ),
      TextButton.icon(
        onPressed: busy ? null : () => editUnit(null),
        icon: const Icon(Icons.add),
        label: Text(tr(context, 'm511AddUnit')),
      ),
    ],
  );
}
