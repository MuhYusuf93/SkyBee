import '../../../experiment/product_photo_slot.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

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
    this.changes,
  });

  final CartSnapshot draft;
  final bool expanded;
  final VoidCallback onToggle;
  final Future<CashierFavoriteSelection> Function(EntityId) load;
  final ValueChanged<CashierProduct>? onAdd;
  final Stream<void>? changes;

  @override
  State<CashierFavoritesBar> createState() => _CashierFavoritesBarState();
}

class _CashierFavoritesBarState extends State<CashierFavoritesBar> {
  late Future<CashierFavoriteSelection> _items = widget.load(widget.draft.id);
  StreamSubscription<void>? _changes;
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _changes = widget.changes?.listen((_) {
      _refresh?.cancel();
      _refresh = Timer(const Duration(milliseconds: 100), _reload);
    });
  }

  void _reload() {
    final items = widget.load(widget.draft.id);
    setState(() {
      _items = items;
    });
  }

  @override
  void didUpdateWidget(CashierFavoritesBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.draft.id != widget.draft.id) {
      _refresh?.cancel();
      _items = widget.load(widget.draft.id);
    }
    if (oldWidget.changes != widget.changes) {
      unawaited(_changes?.cancel());
      _listen();
    }
  }

  @override
  void dispose() {
    _refresh?.cancel();
    unawaited(_changes?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _items,
    builder: (context, state) {
      final products = state.data?.items ?? const <CashierProduct>[];
      final theme = Theme.of(context);
      Widget tile(CashierProduct product) {
        final attributes = product.attributes;
        final language = Localizations.localeOf(context).languageCode;
        final price = operationalMoneyLabel(
          context,
          product.price.amountMinor,
          currency: widget.draft.currency,
        );
        final photo = productPhoto(context, product.id.value, size: 40);
        final content = Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.displayName,
                  style: theme.textTheme.titleSmall,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  semanticsLabel: product.displayName,
                ),
                if (attributes.sizeMilli != null)
                  Text(
                    '${attributes.sizeText(language)} ${attributes.unit}',
                    style: theme.textTheme.labelMedium,
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(price, style: theme.textTheme.labelMedium),
            ),
          ],
        );
        return Tooltip(
          message: product.displayName,
          excludeFromSemantics: true,
          child: OutlinedButton(
            key: ValueKey('cashier-favorite-${product.id.value}'),
            style: OutlinedButton.styleFrom(
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            ),
            onPressed: widget.onAdd == null
                ? null
                : () => widget.onAdd!(product),
            child: photo == null
                ? content
                : Row(
                    children: [
                      photo,
                      const SizedBox(width: 6),
                      Expanded(child: content),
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
          if (state.connectionState == ConnectionState.done && state.hasError)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(context, 'm572FavoritesFailed')),
              subtitle: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _reload,
                  child: Text(tr(context, 'tryAgain')),
                ),
              ),
            )
          else if (products.isEmpty &&
              state.connectionState != ConnectionState.done)
            Semantics(
              key: const ValueKey('cashier-favorites-loading'),
              label: tr(context, 'loading'),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 168,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else if (products.isEmpty && state.hasData)
            Semantics(
              liveRegion: true,
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const ExcludeSemantics(
                  child: Icon(Icons.shopping_basket_outlined),
                ),
                title: Text(
                  tr(
                    context,
                    state.data!.hasRankedHistory
                        ? 'm572FavoritesUnavailable'
                        : 'm572FavoritesEmpty',
                  ),
                ),
                subtitle: state.data!.hasRankedHistory
                    ? null
                    : Text(tr(context, 'm572FavoritesEmptyHelp')),
              ),
            )
          else if (products.isNotEmpty)
            if (widget.expanded)
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 8.0;
                  final large = MediaQuery.textScalerOf(context).scale(16) > 24;
                  final width = constraints.maxWidth;
                  final columns = large || width < 285 ? 1 : 2;
                  final tileWidth = (width - gap * (columns - 1)) / columns;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: gap,
                    children: [
                      for (
                        var start = 0;
                        start < products.length;
                        start += columns
                      )
                        _FavoriteRow(
                          width: tileWidth,
                          textDirection: Directionality.of(context),
                          children: [
                            for (final product
                                in products.skip(start).take(columns))
                              tile(product),
                          ],
                        ),
                    ],
                  );
                },
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _FavoriteRow(
                  width: math.max(
                    168,
                    MediaQuery.textScalerOf(context).scale(100),
                  ),
                  textDirection: Directionality.of(context),
                  children: products.map(tile).toList(),
                ),
              ),
        ],
      );
    },
  );
}

/// Equalizes a bounded row at its natural height. Only shorter cards need a
/// second layout, and the surrounding catalog is never measured.
class _FavoriteRow extends MultiChildRenderObjectWidget {
  const _FavoriteRow({
    required this.width,
    required this.textDirection,
    required super.children,
  });

  final double width;
  final TextDirection textDirection;

  @override
  _RenderFavoriteRow createRenderObject(BuildContext context) =>
      _RenderFavoriteRow(width, textDirection);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFavoriteRow renderObject,
  ) {
    if (renderObject.width == width &&
        renderObject.textDirection == textDirection) {
      return;
    }
    renderObject
      ..width = width
      ..textDirection = textDirection
      ..markNeedsLayout();
  }
}

class _FavoriteParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderFavoriteRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FavoriteParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FavoriteParentData> {
  _RenderFavoriteRow(this.width, this.textDirection);

  double width;
  TextDirection textDirection;
  static const _gap = 8.0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FavoriteParentData) {
      child.parentData = _FavoriteParentData();
    }
  }

  @override
  void performLayout() {
    final natural = BoxConstraints.tightFor(width: width);
    var height = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      child.layout(natural, parentUsesSize: true);
      height = math.max(height, child.size.height);
    }
    size = constraints.constrain(
      Size(childCount * width + math.max(0, childCount - 1) * _gap, height),
    );
    final stretched = natural.tighten(height: size.height);
    var offset = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (child.size.height != size.height) {
        child.layout(stretched, parentUsesSize: true);
      }
      final data = child.parentData! as _FavoriteParentData;
      data.offset = Offset(
        textDirection == TextDirection.ltr
            ? offset
            : size.width - width - offset,
        0,
      );
      offset += width + _gap;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
