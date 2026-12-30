part of 'cashier_screen.dart';

class _Basket extends StatelessWidget {
  const _Basket();
  @override
  Widget build(BuildContext context) {
    final provider = context.read<CartProvider>();
    final (cart, busy) = context.select(
      (CartProvider provider) => (provider.snapshot, provider.busy),
    );
    if (cart == null) return const SizedBox.shrink();
    Future<void> remove({CartLine? line}) async {
      if (line == null) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(tr(context, 'm3ClearCart')),
            content: Text(tr(context, 'm3ClearCartExplanation')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr(context, 'm3ClearCart')),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
      if (await provider.remove(productId: line?.product.id) &&
          context.mounted) {
        final removedToken = provider.undoToken;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            content: LocalizedNotice(
              messageKey: 'm3CartRemoved',
              onUndo: removedToken == null
                  ? null
                  : () => provider.undo(token: removedToken),
              undoChanges: provider,
              canUndo: removedToken == null
                  ? null
                  : () => provider.canUndo(removedToken),
              expiresIn: removedToken == null
                  ? null
                  : provider.undoRemaining(removedToken),
            ),
          ),
        );
      }
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final detailStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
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
                tr(context, 'shoppingList'),
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (cart.lines.isNotEmpty)
              TextButton(
                onPressed: busy ? null : () => remove(),
                child: Text(tr(context, 'm3ClearCart')),
              ),
          ],
        ),
        if (cart.showMemberPicker || !cart.supportsPriceChoice && cart.adaptive)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(Icons.person_outline),
              label: Text(
                [
                  cart.input.customer.id == null && !cart.input.memberPrepared
                      ? tr(context, 'm510MemberChoose')
                      : cart.input.customer.name,
                  ?cart.adaptiveQuote?.category?.name,
                  ?cart.loyalty?.member?.tier?.tier?.name,
                  if (cart.loyalty?.program.points.enabled == true &&
                      cart.loyalty?.member != null)
                    '${tr(context, 'm512Available')} ${cart.loyalty!.member!.balance.clamp(0, 9007199254740991)}',
                ].join(' · '),
              ),
              onPressed: busy
                  ? null
                  : () async {
                      final choice = await pickCashierMember(context, cart);
                      if (choice != null && context.mounted) {
                        await provider.selectMember(choice);
                      }
                    },
            ),
          ),
        if (cart.adaptive) ...[
          if (cart.adaptiveQuote case final quote? when cart.priceChanged)
            Text(
              '${tr(context, 'm510UpdatePrice')} · ${operationalMoneyLabel(context, quote.net, currency: cart.currency)}',
            ),
          for (final suggestion in cart.giftSuggestions)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.card_giftcard),
                label: Text(
                  '${tr(context, 'm510AddGift')} · ${suggestion.units} × ${suggestion.product} · ${suggestion.label}',
                ),
                onPressed: busy
                    ? null
                    : () => provider.gift(
                        EntityId(suggestion.sku),
                        suggestion.units,
                      ),
              ),
            ),
        ],
        if (cart.lines.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(tr(context, 'm56EmptyBasket'), style: detailStyle),
          ),
        for (final line in cart.lines)
          _CashierCartRow(
            key: ValueKey(line.product.id),
            line: line,
            cart: cart,
            busy: busy,
            remove: () => remove(line: line),
          ),
      ],
    );
  }
}

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog(this.quantity);
  final int quantity;
  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final controller = TextEditingController(
    text: widget.quantity.toString(),
  );
  String? error;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'm3Quantity')),
    content: ManagedTextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: tr(context, 'm3Quantity'),
        errorText: error == null ? null : tr(context, error!),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(
        onPressed: () {
          final quantity = int.tryParse(controller.text);
          if (quantity != null && quantity > 0) {
            Navigator.pop(context, quantity);
          } else {
            setState(() => error = 'checkQuantityAmountAndDateUseWhole');
          }
        },
        child: Text(tr(context, 'save')),
      ),
    ],
  );
}

/// A product row renders one line with the cart's current pricing context.
class _CashierCartRow extends StatelessWidget {
  const _CashierCartRow({
    super.key,
    required this.line,
    required this.cart,
    required this.busy,
    required this.remove,
  });

  final CartLine line;
  final CartSnapshot cart;
  final bool busy;
  final VoidCallback remove;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<CartProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final detailStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: InkWell(
        key: ValueKey('cart-row-${line.product.id.value}'),
        borderRadius: BorderRadius.circular(15),
        onTap: busy ? null : () => provider.add(line.product.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  ProductPhotoTitle(
                    line.product.id.value,
                    size: 38,
                    child: Text(
                      line.product.displayName,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    operationalMoneyLabel(
                      context,
                      line.total.amountMinor,
                      currency: cart.currency,
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              ProductAttributesView(
                currency: cart.currency,
                attributes: line.product.attributes,
                showShelf: false,
              ),
              Row(
                children: [
                  Expanded(
                    child: _CartPriceLabel(
                      line: line,
                      cart: cart,
                      provider: provider,
                      style: detailStyle,
                    ),
                  ),
                  _RackInfo(line.product),
                ],
              ),
              if (line.adaptive && line.discountMinor > 0)
                Text(
                  [
                    ...line.adaptiveLabels,
                    if (line.adaptiveSources.contains(
                      AdaptivePriceSource.wholesale,
                    ))
                      tr(context, 'm510TieredWholesale'),
                    '${tr(context, 'm510Savings')} ${operationalMoneyLabel(context, line.discountMinor, currency: cart.currency)}',
                  ].join(' · '),
                  style: detailStyle?.copyWith(color: colors.primary),
                ),
              if (line.acceptedPromotion case final promotion?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${promotion.name} · ${tr(context, 'm52Gross')} ${operationalMoneyLabel(context, line.gross.amountMinor, currency: cart.currency)} · ${tr(context, 'm52Discount')} ${operationalMoneyLabel(context, line.discountMinor, currency: cart.currency)}',
                    style: detailStyle?.copyWith(color: colors.primary),
                  ),
                ),
              if (line.missingWholesale) ...[
                Text(tr(context, 'm31WholesaleUnavailable')),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () => cart.supportsPriceChoice
                              ? provider.priceChoice(
                                  line.product.id,
                                  CartPriceChoice.retail,
                                )
                              : provider.pricing(
                                  line.product.id,
                                  PricingMode.retail,
                                ),
                    child: Text(tr(context, 'm31UseRetail')),
                  ),
                ),
              ] else if (line.priceChanged)
                Text(
                  '${tr(context, 'm3PricesChanged')}: ${operationalMoneyLabel(context, line.currentPrice!.amountMinor, currency: cart.currency)}',
                ),
              if (line.product.archived)
                Text(tr(context, 'productIsArchivedRestoreItFirst'))
              else if (line.unitsChanged)
                Text(tr(context, 'm511UnitChanged'))
              else if (line.unavailable)
                Text(tr(context, 'insufficientSaleableStock')),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!cart.supportsPriceChoice &&
                      !line.adaptive &&
                      line.product.wholesalePrice != null)
                    Tooltip(
                      message: tr(context, 'm31WholesalePerBase'),
                      child: FilterChip(
                        label: Text(tr(context, 'm31Wholesale')),
                        selected: line.pricingMode == PricingMode.wholesale,
                        onSelected: busy
                            ? null
                            : (selected) => provider.pricing(
                                line.product.id,
                                selected
                                    ? PricingMode.wholesale
                                    : PricingMode.retail,
                              ),
                      ),
                    ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (line.unitSelections.isEmpty)
                        IconButton(
                          tooltip: tr(context, 'm3Decrease'),
                          onPressed: busy
                              ? null
                              : () {
                                  if (line.quantity == 1) {
                                    remove();
                                  } else {
                                    provider.quantity(
                                      line.product.id,
                                      line.quantity - 1,
                                    );
                                  }
                                },
                          icon: const Icon(Icons.remove),
                        ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final units = line.product.saleUnits;
                                if (units.isNotEmpty ||
                                    line.unitSelections.isNotEmpty) {
                                  final mix = await showDialog<CashierUnitMix>(
                                    context: context,
                                    builder: (_) => CashierUnitMixEditor(
                                      line: line,
                                      units: units,
                                    ),
                                  );
                                  if (mix != null) {
                                    await provider.setComposition(
                                      line.product.id,
                                      cart.revision,
                                      mix.base,
                                      mix.selections,
                                    );
                                  }
                                  return;
                                }
                                final value = await showDialog<int>(
                                  context: context,
                                  builder: (_) =>
                                      _QuantityDialog(line.quantity),
                                );
                                if (value != null) {
                                  await provider.quantity(
                                    line.product.id,
                                    value,
                                  );
                                }
                              },
                        child: Text(
                          line.product.saleUnits.isNotEmpty ||
                                  line.unitSelections.isNotEmpty
                              ? tr(context, 'm511EditUnit')
                              : line.quantity.toString(),
                        ),
                      ),
                      if (line.unitSelections.isEmpty)
                        IconButton(
                          tooltip: tr(context, 'm3Increase'),
                          onPressed: busy
                              ? null
                              : () => provider.quantity(
                                  line.product.id,
                                  line.quantity + 1,
                                ),
                          icon: const Icon(Icons.add),
                        ),
                      TextButton(
                        onPressed: busy ? null : () => remove(),
                        child: Text(tr(context, 'delete')),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartPriceLabel extends StatelessWidget {
  const _CartPriceLabel({
    required this.line,
    required this.cart,
    required this.provider,
    this.style,
  });
  final CartLine line;
  final CartSnapshot cart;
  final CartProvider provider;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final wholesale =
        cart.legacyWholesale && line.product.wholesalePrice != null;
    final priced = cart.adaptiveQuote?.lines[line.product.id.value];
    final hasMenu =
        cart.supportsPriceChoice &&
        (wholesale ||
            cart.adaptiveQuote?.category != null ||
            line.priceChoice != CartPriceChoice.automatic ||
            (priced?.discount ?? 0) > 0 ||
            (priced?.item.tiers.isNotEmpty ?? false) ||
            line.unitSelections.any((part) => part.unit.priceMinor != null) ||
            line.product.promotion != null ||
            cart.giftSuggestions.any(
              (gift) => gift.sku == line.product.id.value,
            ));
    final active = switch (line.priceChoice) {
      CartPriceChoice.general => tr(context, 'm512General'),
      CartPriceChoice.retail => tr(context, 'm512Retail'),
      CartPriceChoice.automatic
          when line.pricingMode == PricingMode.wholesale =>
        tr(context, 'm31Wholesale'),
      CartPriceChoice.automatic
          when line.adaptiveSources.contains(AdaptivePriceSource.category) =>
        cart.adaptiveQuote?.category?.name ?? tr(context, 'm512Automatic'),
      CartPriceChoice.automatic
          when line.adaptiveSources.contains(AdaptivePriceSource.wholesale) =>
        tr(context, 'm510TieredWholesale'),
      CartPriceChoice.automatic => tr(context, 'm512Automatic'),
    };
    final label = line.unitSelections.isNotEmpty
        ? line.unitSummary
        : '${line.quantity} × ${operationalMoneyLabel(context, line.adaptive ? line.product.price.amountMinor : line.acceptedPrice.amountMinor, currency: cart.currency)}';
    if (!hasMenu) return Text(label, style: style);
    return PopupMenuButton<({CartPriceChoice choice, bool wholesale})>(
      key: ValueKey('cart-price-choice-${line.product.id.value}'),
      enabled: !provider.busy,
      tooltip: tr(context, 'm512PriceChoice'),
      onSelected: (option) => provider.priceChoice(
        line.product.id,
        option.choice,
        wholesale: option.wholesale,
      ),
      itemBuilder: (context) => [
        for (final (choice, key) in [
          (CartPriceChoice.automatic, 'm512Automatic'),
          (CartPriceChoice.general, 'm512General'),
          (CartPriceChoice.retail, 'm512Retail'),
        ])
          PopupMenuItem(
            value: (choice: choice, wholesale: false),
            child: Text(tr(context, key)),
          ),
        if (wholesale)
          PopupMenuItem(
            value: (choice: CartPriceChoice.automatic, wholesale: true),
            child: Text(tr(context, 'm31Wholesale')),
          ),
        if (cart.loyalty?.program.points.enabled == true)
          PopupMenuItem(
            enabled: false,
            child: Text(tr(context, 'm512RetailHelp')),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text('$label · $active', style: style)),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
    );
  }
}
