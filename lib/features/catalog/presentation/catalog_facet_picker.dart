import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../domain/deep_search.dart';

class CatalogFacetPicker extends StatefulWidget {
  const CatalogFacetPicker({
    super.key,
    required this.heading,
    required this.first,
    required this.selected,
    required this.label,
    required this.search,
  });
  final String heading;
  final CatalogFacetPage first;
  final Set<String> selected;
  final String Function(CatalogFacetOption) label;
  final Future<CatalogFacetPage> Function(String) search;

  @override
  State<CatalogFacetPicker> createState() => _CatalogFacetPickerState();
}

class _CatalogFacetPickerState extends State<CatalogFacetPicker> {
  late CatalogFacetPage page = widget.first;
  Timer? wait;
  int version = 0;
  String? failure;
  void change(String text) {
    wait?.cancel();
    final request = ++version;
    wait = Timer(const Duration(milliseconds: 300), () async {
      try {
        final value = await widget.search(text);
        if (mounted && request == version) {
          setState(() {
            page = value;
            failure = null;
          });
        }
      } on Object catch (error) {
        if (mounted && request == version) {
          setState(() => failure = safeError(error));
        }
      }
    });
  }

  @override
  void dispose() {
    wait?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.heading),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            maxLength: 100,
            decoration: InputDecoration(
              labelText: tr(context, 'searchProducts'),
            ),
            onChanged: change,
          ),
          if (failure case final text?) Text(tr(context, text)),
          for (final option in page.options)
            CheckboxListTile(
              value: widget.selected.contains(option.id),
              title: Text('${widget.label(option)} (${option.skuCount})'),
              onChanged: (value) => setState(() {
                if (value == true && widget.selected.length < 30) {
                  widget.selected.add(option.id);
                } else if (value == false) {
                  widget.selected.remove(option.id);
                }
              }),
            ),
          if (page.hasMore) Text(tr(context, 'deepNarrowFacet')),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, widget.selected),
        child: Text(tr(context, 'save')),
      ),
    ],
  );
}
