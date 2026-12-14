import 'package:flutter/material.dart';

import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../domain/store_profile.dart';

/// Runs entirely in route-local memory. No service provider or product lookup
/// is used, so ending a simulation cannot write a transaction or learn aliases.
class StoreProfileSimulation extends StatefulWidget {
  const StoreProfileSimulation({super.key, required this.profile});
  final StoreProfileValues profile;

  @override
  State<StoreProfileSimulation> createState() => _StoreProfileSimulationState();
}

class _StoreProfileSimulationState extends State<StoreProfileSimulation> {
  static const _prices = [12000, 8500, 14000];
  static const _items = ['Rice 1 kg', 'Tea 250 ml', 'Soap 400 g'];
  static const _itemsId = ['Beras 1 kg', 'Teh 250 ml', 'Sabun 400 g'];
  final _basket = List.filled(_prices.length, 0);
  int _section = 0;
  int _sales = 0;
  int _revenue = 0;

  int get _total => Iterable<int>.generate(
    _basket.length,
    (i) => _basket[i] * _prices[i],
  ).fold(0, (sum, price) => sum + price);

  void _checkout() {
    setState(() {
      _sales++;
      _revenue += _total;
      _basket.fillRange(0, _basket.length, 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final items = Localizations.localeOf(context).languageCode == 'id'
        ? _itemsId
        : _items;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'storeProfileSimulation'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(context, 'storeProfileSimulationHelp')),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final (index, label) in [
                (0, 'addProduct'),
                (1, 'cashier'),
                (2, 'm4Reports'),
              ])
                ChoiceChip(
                  label: Text(tr(context, label)),
                  selected: index == _section,
                  onSelected: (_) => setState(() => _section = index),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_section == 0) ...[
            ListTile(
              title: Text(tr(context, 'name')),
              subtitle: Text(items.first),
            ),
            ListTile(
              title: Text(tr(context, 'sellingPrice')),
              subtitle: Text(operationalMoneyLabel(context, _prices.first)),
            ),
            for (final field in [
              if (profile.allows(StoreProfileFeature.singleSize))
                ('storeProfileSingleSize', false),
              if (profile.allows(StoreProfileFeature.categories))
                ('categories', false),
              if (profile.allows(StoreProfileFeature.suppliers))
                ('suppliers', false),
              if (profile.allows(StoreProfileFeature.purchaseCost))
                ('storeProfilePurchasing', profile.ui.requirePurchaseCost),
              if (profile.allows(StoreProfileFeature.initialStock))
                ('initialStock', profile.ui.requireInitialStock),
              if (profile.groups) ('m581Groups', false),
            ])
              ListTile(
                title: Text(tr(context, field.$1)),
                subtitle: Text(
                  tr(context, field.$2 ? 'm56RequiredField' : 'm56Optional'),
                ),
              ),
          ] else if (_section == 1) ...[
            Wrap(
              spacing: 8,
              children: [
                if (profile.ui.debts) Chip(label: Text(tr(context, 'debts'))),
                if (profile.ui.returns)
                  Chip(label: Text(tr(context, 'm54SaleReturnStock'))),
              ],
            ),
            ExpansionTile(
              title: Text(tr(context, 'm56More')),
              children: [
                ListTile(title: Text(tr(context, 'debts'))),
                ListTile(title: Text(tr(context, 'm54SaleReturnStock'))),
              ],
            ),
            for (var i = 0; i < items.length; i++)
              ListTile(
                title: Text(items[i]),
                leading: profile.ui.favorites && i == 0
                    ? const Icon(Icons.star)
                    : null,
                subtitle: Text(operationalMoneyLabel(context, _prices[i])),
                trailing: IconButton(
                  tooltip: tr(context, 'add'),
                  icon: const Icon(Icons.add_shopping_cart),
                  onPressed: () => setState(() => _basket[i]++),
                ),
              ),
            Text(operationalMoneyLabel(context, _total)),
            FilledButton(
              onPressed: _total == 0 ? null : _checkout,
              child: Text(tr(context, 'pay')),
            ),
          ] else ...[
            ListTile(
              title: Text(tr(context, 'storeProfileSimulationSales')),
              subtitle: Text('$_sales'),
            ),
            ListTile(
              title: Text(tr(context, 'total')),
              subtitle: Text(operationalMoneyLabel(context, _revenue)),
            ),
            if (profile.allows(StoreProfileFeature.cashAudit))
              ListTile(
                title: Text(tr(context, 'storeProfileCashAudit')),
                subtitle: Text(operationalMoneyLabel(context, _revenue)),
              ),
          ],
        ],
      ),
    );
  }
}
