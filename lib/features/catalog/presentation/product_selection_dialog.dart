import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_codec.dart';
import '../../../core/money/money_text_input_formatter.dart';
import '../../../l10n/localization.dart';
import '../../inventory/domain/product_attributes.dart';
import '../domain/product_selection_filter.dart';

typedef SelectionMasterLoader =
    Future<Map<String, dynamic>> Function(
      String kind,
      String query,
      Map<String, dynamic>? after, {
      String? selectedId,
    });

Future<ProductSelectionFilter?> showProductSelectionDialog(
  BuildContext context, {
  required ProductSelectionFilter current,
  required CurrencyPolicy currency,
  SelectionMasterLoader? loadMasters,
  UnitSelectionUse? unitUse,
}) => showDialog<ProductSelectionFilter>(
  context: context,
  builder: (_) => ProductSelectionDialog(
    current: current,
    currency: currency,
    loadMasters: loadMasters,
    unitUse: unitUse,
  ),
);

/// All edits stay inside this dialog. Only an explicit Apply returns a value.
class ProductSelectionDialog extends StatefulWidget {
  const ProductSelectionDialog({
    super.key,
    required this.current,
    required this.currency,
    this.loadMasters,
    this.unitUse,
  });
  final ProductSelectionFilter current;
  final CurrencyPolicy currency;
  final SelectionMasterLoader? loadMasters;
  final UnitSelectionUse? unitUse;
  @override
  State<ProductSelectionDialog> createState() => _ProductSelectionDialogState();
}

class _ProductSelectionDialogState extends State<ProductSelectionDialog> {
  final form = GlobalKey<FormState>();
  late final unitLabel = TextEditingController(
    text: widget.current.packagingName,
  );
  late bool unitPrice = widget.current.pricePerPackaging;
  final minimumSize = TextEditingController(),
      maximumSize = TextEditingController(),
      minimumPrice = TextEditingController(),
      maximumPrice = TextEditingController();
  EntityId? supplier, category;
  String? supplierName, categoryName, unit, error;
  SelectionDimension? dimension;
  MoneyCodec? codec;
  String? language;
  bool initialized = false;
  final reenter = <TextEditingController>{};
  @override
  void initState() {
    super.initState();
    supplier = widget.current.supplierId;
    category = widget.current.categoryId;
    dimension = widget.current.dimension;
    unit = widget.current.unit;
    unawaited(_labels());
  }

  Future<void> _labels() async {
    final load = widget.loadMasters;
    if (load == null) return;
    for (final item in [('supplier', supplier), ('category', category)]) {
      if (item.$2 == null) continue;
      try {
        final result = await load(
          item.$1,
          '',
          null,
          selectedId: item.$2!.value,
        );
        if (!mounted) return;
        if ((item.$1 == 'supplier' ? supplier : category) != item.$2) continue;
        final rows = result['items'] as List;
        setState(() {
          if (item.$1 == 'supplier' && supplier == item.$2) {
            supplierName = rows.isEmpty ? null : rows.single['name'] as String;
          }
          if (item.$1 == 'category' && category == item.$2) {
            categoryName = rows.isEmpty ? null : rows.single['name'] as String;
          }
          if (rows.isEmpty) error = 'selectionMasterUnavailable';
        });
      } catch (e) {
        if (mounted &&
            (item.$1 == 'supplier' ? supplier : category) == item.$2) {
          setState(() => error = e is AppError ? e.message : 'operationFailed');
        }
      }
    }
  }

  String _size(int? milli, String lang) => milli == null
      ? ''
      : milli == 0
      ? '0'
      : ProductAttributes(sizeMilli: milli, unit: 'g').sizeText(lang);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextLanguage = Localizations.localeOf(context).languageCode;
    final next = MoneyCodec(
      widget.currency,
      nextLanguage == 'id' ? 'id_ID' : 'en_US',
    );
    if (!initialized) {
      minimumSize.text = _size(widget.current.minimumSizeMilli, nextLanguage);
      maximumSize.text = _size(widget.current.maximumSizeMilli, nextLanguage);
      for (final item in [
        (minimumPrice, widget.current.minimumPriceMinor),
        (maximumPrice, widget.current.maximumPriceMinor),
      ]) {
        item.$1.text = item.$2 == null
            ? ''
            : next.format(
                Money(item.$2!, widget.currency.code, widget.currency.scale),
                label: false,
              );
      }
      initialized = true;
    } else if (language != nextLanguage) {
      for (final controller in [minimumPrice, maximumPrice]) {
        if (controller.text.isEmpty) continue;
        try {
          controller.text = next.format(
            codec!.parse(controller.text),
            label: false,
          );
        } catch (_) {
          reenter.add(controller);
        }
      }
      for (final controller in [minimumSize, maximumSize]) {
        try {
          controller.text = _size(
            ProductSelectionFilter.parseSize(controller.text, language!),
            nextLanguage,
          );
        } catch (_) {
          if (controller.text.isNotEmpty) reenter.add(controller);
        }
      }
    }
    language = nextLanguage;
    codec = next;
  }

  Future<void> _pick(String kind) async {
    final load = widget.loadMasters;
    if (load == null) return;
    final chosen = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _MasterPicker(kind: kind, load: load),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      final id = chosen['id'] as String?;
      if (kind == 'supplier') {
        supplier = id == null ? null : EntityId(id);
        supplierName = chosen['name'] as String?;
      } else {
        category = id == null ? null : EntityId(id);
        categoryName = chosen['name'] as String?;
      }
      error = null;
    });
  }

  String? _sizeError(String? value) {
    try {
      ProductSelectionFilter.parseSize(value ?? '', language!);
      return null;
    } catch (_) {
      return tr(context, 'selectionInvalid');
    }
  }

  String? _moneyError(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    try {
      codec!.parse(value.trim());
      return null;
    } catch (_) {
      return tr(context, 'selectionInvalid');
    }
  }

  void _apply() {
    setState(() => error = null);
    if (!form.currentState!.validate()) return;
    try {
      final minSize = dimension == null
          ? null
          : ProductSelectionFilter.parseSize(minimumSize.text, language!);
      final maxSize = dimension == null
          ? null
          : ProductSelectionFilter.parseSize(maximumSize.text, language!);
      final minPrice = minimumPrice.text.trim().isEmpty
          ? null
          : codec!.parse(minimumPrice.text.trim()).amountMinor;
      final maxPrice = maximumPrice.text.trim().isEmpty
          ? null
          : codec!.parse(maximumPrice.text.trim()).amountMinor;
      final value = ProductSelectionFilter(
        supplierId: supplier,
        categoryId: category,
        dimension: dimension,
        unit: unit,
        minimumSizeMilli: minSize,
        maximumSizeMilli: maxSize,
        minimumPriceMinor: minPrice,
        maximumPriceMinor: maxPrice,
        currencyCode: widget.currency.code,
        packagingName: widget.unitUse == null ? null : unitLabel.text,
        packagingUse: widget.unitUse,
        pricePerPackaging:
            widget.unitUse == UnitSelectionUse.sale &&
            unitPrice &&
            unitLabel.text.trim().isNotEmpty,
      );
      Navigator.pop(context, value);
    } on AppError catch (e) {
      setState(() => error = e.message);
    }
  }

  void _reset() {
    setState(() {
      form.currentState?.reset();
      supplier = null;
      category = null;
      supplierName = null;
      categoryName = null;
      dimension = null;
      unit = null;
      error = null;
      reenter.clear();
      unitLabel.clear();
      unitPrice = false;
      for (final c in [minimumSize, maximumSize, minimumPrice, maximumPrice]) {
        c.clear();
      }
    });
  }

  @override
  void dispose() {
    unitLabel.dispose();
    for (final c in [minimumSize, maximumSize, minimumPrice, maximumPrice]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'selectionTitle')),
    scrollable: true,
    content: SizedBox(
      width: 520,
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr(context, 'selectionHelp')),
            if (widget.loadMasters != null)
              OutlinedButton(
                onPressed: () => _pick('supplier'),
                child: Text(
                  '${tr(context, 'selectionSupplier')}: ${supplier == null ? tr(context, 'selectionAll') : supplierName ?? tr(context, 'selectionChosen')}',
                ),
              ),
            if (widget.loadMasters != null)
              OutlinedButton(
                onPressed: () => _pick('category'),
                child: Text(
                  '${tr(context, 'selectionCategory')}: ${category == null ? tr(context, 'selectionAll') : categoryName ?? tr(context, 'selectionChosen')}',
                ),
              ),
            DropdownButtonFormField<SelectionDimension?>(
              key: ValueKey('dimension-$dimension'),
              initialValue: dimension,
              isExpanded: true,
              hint: Text(tr(context, 'selectionAll')),
              decoration: InputDecoration(
                labelText: tr(context, 'selectionMeasure'),
              ),
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text(tr(context, 'selectionAll')),
                ),
                for (final kind in SelectionDimension.values)
                  DropdownMenuItem(
                    value: kind,
                    child: Text(
                      tr(
                        context,
                        kind == SelectionDimension.weight
                            ? 'selectionWeight'
                            : 'selectionVolume',
                      ),
                    ),
                  ),
              ],
              onChanged: (value) => setState(() {
                dimension = value;
                unit = value == null
                    ? null
                    : ProductSelectionFilter.unitsFor(value).first;
                minimumSize.clear();
                maximumSize.clear();
                reenter.removeAll([minimumSize, maximumSize]);
              }),
            ),
            if (dimension != null) ...[
              DropdownButtonFormField<String>(
                key: ValueKey('unit-$unit'),
                initialValue: unit,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'selectionUnit'),
                ),
                items: [
                  for (final value in ProductSelectionFilter.unitsFor(
                    dimension!,
                  ))
                    DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: (value) => setState(() => unit = value),
              ),
              for (final field in [
                (minimumSize, 'selectionMinimum'),
                (maximumSize, 'selectionMaximum'),
              ])
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: TextFormField(
                    controller: field.$1,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    validator: (value) => reenter.contains(field.$1)
                        ? tr(context, 'selectionInvalid')
                        : _sizeError(value),
                    onChanged: (_) => setState(() => reenter.remove(field.$1)),
                    decoration: InputDecoration(
                      labelText: '${tr(context, field.$2)} ($unit)',
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            if (widget.unitUse != null) ...[
              TextFormField(
                controller: unitLabel,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: tr(context, 'm511UnitFilter'),
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (widget.unitUse == UnitSelectionUse.sale &&
                  unitLabel.text.trim().isNotEmpty)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: unitPrice,
                  onChanged: (value) =>
                      setState(() => unitPrice = value ?? false),
                  title: Text(tr(context, 'm511PriceFilter')),
                ),
            ],
            if (!unitPrice || unitLabel.text.trim().isEmpty)
              Text(tr(context, 'selectionPriceHelp')),
            for (final field in [
              (minimumPrice, 'selectionMinimumPrice'),
              (maximumPrice, 'selectionMaximumPrice'),
            ])
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: TextFormField(
                  controller: field.$1,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  validator: (value) => reenter.contains(field.$1)
                      ? tr(context, 'selectionInvalid')
                      : _moneyError(value),
                  onChanged: (_) => setState(() => reenter.remove(field.$1)),
                  inputFormatters: [_RangeMoneyFormatter(codec!)],
                  decoration: InputDecoration(
                    labelText:
                        '${tr(context, field.$2)} (${widget.currency.code})',
                  ),
                ),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  tr(context, error!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      TextButton(onPressed: _reset, child: Text(tr(context, 'selectionReset'))),
      FilledButton(
        onPressed: _apply,
        child: Text(tr(context, 'selectionApply')),
      ),
    ],
  );
}

/// Reuse the application's grouping formatter for valid money. Retain invalid
/// input so a pasted negative/invalid range gets a field error instead of
/// silently turning into an unconstrained range.
class _RangeMoneyFormatter extends TextInputFormatter {
  _RangeMoneyFormatter(MoneyCodec codec)
    : delegate = MoneyTextInputFormatter(codec);
  final MoneyTextInputFormatter delegate;
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue next,
  ) {
    final result = delegate.formatEditUpdate(oldValue, next);
    return result == oldValue && next != oldValue ? next : result;
  }
}

class _MasterPicker extends StatefulWidget {
  const _MasterPicker({required this.kind, required this.load});
  final String kind;
  final SelectionMasterLoader load;
  @override
  State<_MasterPicker> createState() => _MasterPickerState();
}

class _MasterPickerState extends State<_MasterPicker> {
  final query = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  Map<String, dynamic>? cursor;
  bool busy = false;
  String? error;
  int generation = 0;
  Timer? debounce;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({bool more = false}) async {
    final ticket = ++generation;
    setState(() {
      busy = true;
      error = null;
      if (!more) {
        rows = [];
        cursor = null;
      }
    });
    try {
      final result = await widget.load(
        widget.kind,
        query.text,
        more ? cursor : null,
      );
      if (!mounted || generation != ticket) return;
      final combined = [
        if (more) ...rows,
        ...(result['items'] as List).cast<Map<String, dynamic>>(),
      ];
      setState(() {
        rows = combined
            .skip((combined.length - 75).clamp(0, combined.length))
            .toList();
        cursor = result['after'] as Map<String, dynamic>?;
      });
    } catch (e) {
      if (mounted && ticket == generation) {
        setState(() => error = e is AppError ? e.message : 'operationFailed');
      }
    } finally {
      if (mounted && ticket == generation) setState(() => busy = false);
    }
  }

  void _change(String text) {
    debounce?.cancel();
    generation++;
    cursor = null;
    setState(() {
      rows = [];
      busy = true;
    });
    debounce = Timer(const Duration(milliseconds: 275), () => _load());
  }

  @override
  void dispose() {
    generation++;
    debounce?.cancel();
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(
      tr(
        context,
        widget.kind == 'supplier' ? 'selectionSupplier' : 'selectionCategory',
      ),
    ),
    content: SizedBox(
      width: 500,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: query,
            onChanged: _change,
            decoration: InputDecoration(
              labelText: tr(context, 'searchNamePrefix'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, <String, dynamic>{}),
            child: Text(tr(context, 'selectionAll')),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null) ...[
            Text(tr(context, error!)),
            TextButton(
              onPressed: () => _load(),
              child: Text(tr(context, 'tryAgain')),
            ),
          ],
          if (!busy && error == null && rows.isEmpty)
            Text(tr(context, 'selectionNoResults')),
          for (final row in rows)
            ListTile(
              title: Text(row['name'] as String),
              onTap: () => Navigator.pop(context, row),
            ),
          if (cursor != null)
            TextButton(
              onPressed: busy ? null : () => _load(more: true),
              child: Text(tr(context, 'm53SearchMore')),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
    ],
  );
}
