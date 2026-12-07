import 'package:flutter/material.dart';

import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../domain/cashier_models.dart';

class CashierFavoritesBar extends StatefulWidget {
  const CashierFavoritesBar({
    super.key,
    required this.draft,
    required this.expanded,
    required this.onToggle,
    required this.load,
    required this.onAdd,
  });

  final CartSnapshot draft;
  final bool expanded;
  final VoidCallback onToggle;
  final Future<List<CashierProduct>> Function(EntityId) load;
  final ValueChanged<CashierProduct>? onAdd;

  @override
  State<CashierFavoritesBar> createState() => _CashierFavoritesBarState();
}

class _CashierFavoritesBarState extends State<CashierFavoritesBar> {
  late Future<List<CashierProduct>> _items = widget.load(widget.draft.id);

  @override
  void didUpdateWidget(CashierFavoritesBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.draft.id != widget.draft.id) {
      _items = widget.load(widget.draft.id);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _items,
    builder: (context, state) {
      final products = state.data ?? const <CashierProduct>[];
      final theme = Theme.of(context);
      Widget tile(CashierProduct product, double width) {
        final attributes = product.attributes;
        final language = Localizations.localeOf(context).languageCode;
        final price = operationalMoneyLabel(
          context,
          product.price.amountMinor,
          currency: widget.draft.currency,
        );
        final caption = attributes.sizeMilli == null
            ? price
            : '${attributes.sizeText(language)} ${attributes.unit} · $price';
        return SizedBox(
          width: width,
          child: OutlinedButton(
            key: ValueKey('cashier-favorite-${product.id.value}'),
            style: OutlinedButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            ),
            onPressed: widget.onAdd == null
                ? null
                : () => widget.onAdd!(product),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.displayName, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(caption, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  tr(context, 'm54CashierFavorites'),
                  style: theme.textTheme.titleLarge,
                ),
              ),
              if (products.isNotEmpty)
                TextButton(
                  key: const ValueKey('cashier-favorites-size'),
                  onPressed: widget.onToggle,
                  child: Text(
                    tr(context, widget.expanded ? 'm56Compact' : 'm56Expanded'),
                  ),
                ),
            ],
          ),
          if (state.hasError)
            TextButton(
              onPressed: () =>
                  setState(() => _items = widget.load(widget.draft.id)),
              child: Text(tr(context, 'tryAgain')),
            )
          else if (products.isNotEmpty)
            if (widget.expanded)
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 8.0;
                  final large = MediaQuery.textScalerOf(context).scale(16) > 24;
                  final width = constraints.maxWidth;
                  final tileWidth = large || width < 285
                      ? width
                      : (width - gap) / 2;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final product in products) tile(product, tileWidth),
                    ],
                  );
                },
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final product in products)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: tile(product, 168),
                      ),
                  ],
                ),
              ),
        ],
      );
    },
  );
}
