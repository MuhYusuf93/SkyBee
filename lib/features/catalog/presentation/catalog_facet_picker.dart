import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../domain/deep_search.dart';

/// Give a painted result a short window for Back, replacement, or scan input
/// before automatic facet SQL can occupy the serialized database connection.
const automaticFacetDelay = Duration(milliseconds: 150);

class CatalogFacetPicker extends StatefulWidget {
  const CatalogFacetPicker({
    super.key,
    required this.heading,
    required this.facet,
    required this.first,
    required this.selected,
    required this.label,
    required this.search,
    this.guardedSearch,
  });
  final String heading;
  final CatalogFacet facet;
  final CatalogFacetPage first;
  final Set<String> selected;
  final String Function(CatalogFacetOption) label;
  final Future<CatalogFacetPage> Function(String, CatalogFacetCursor?) search;

  final Future<CatalogFacetPage> Function(
    String,
    CatalogFacetCursor?,
    void Function(),
  )?
  guardedSearch;

  @override
  State<CatalogFacetPicker> createState() => _CatalogFacetPickerState();
}

class _CatalogFacetPickerState extends State<CatalogFacetPicker> {
  late CatalogFacetPage page = widget.first;
  Timer? wait;
  int version = 0;
  String? failure;
  String prefix = '';
  bool loading = false;

  void change(String text) {
    wait?.cancel();
    prefix = text;
    final request = ++version;
    setState(() {
      loading = true;
      failure = null;
    });
    wait = Timer(const Duration(milliseconds: 300), () => load(request));
  }

  Future<void> load(int request, {CatalogFacetCursor? after}) async {
    setState(() => loading = true);
    try {
      void requireCurrent() {
        if (!mounted || request != version) throw const DeepSearchSuperseded();
      }

      final result =
          await (widget.guardedSearch?.call(prefix, after, requireCurrent) ??
              widget.search(prefix, after));
      if (!mounted || request != version) return;
      setState(() {
        // Replace the bounded viewport. Explicit selections remain checked
        // when their page is visited again or the prefix is cleared.
        page = result;
        failure = null;
        loading = false;
      });
    } on Object catch (error) {
      if (!mounted || request != version) return;
      setState(() {
        failure = safeError(error);
        loading = false;
      });
    }
  }

  @override
  void dispose() {
    wait?.cancel();
    super.dispose();
  }

  Iterable<Widget> choices(BuildContext context) sync* {
    String? section;
    for (final option in page.options) {
      if (widget.facet == CatalogFacet.size && section != option.detail) {
        section = option.detail;
        final key = switch (section) {
          'weight' => 'selectionWeight',
          'volume' => 'selectionVolume',
          _ => null,
        };
        if (key != null) {
          yield Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                tr(context, key),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          );
        }
      }
      yield CheckboxListTile(
        value: widget.selected.contains(option.id),
        title: Text('${widget.label(option)} (${option.skuCount})'),
        onChanged: loading
            ? null
            : (value) => setState(() {
                if (value == true && widget.selected.length < 30) {
                  widget.selected.add(option.id);
                } else if (value == false) {
                  widget.selected.remove(option.id);
                }
              }),
      );
    }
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
          if (loading) Text(tr(context, 'loading')),
          ...choices(context),
          if (page.nextCursor case final after?)
            TextButton(
              onPressed: loading ? null : () => load(++version, after: after),
              child: Text(tr(context, 'loadMore')),
            )
          else if (page.hasMore)
            Text(tr(context, 'deepNarrowFacet')),
          if (failure != null)
            TextButton(
              onPressed: loading ? null : () => load(++version),
              child: Text(tr(context, 'm55Retry')),
            ),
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
