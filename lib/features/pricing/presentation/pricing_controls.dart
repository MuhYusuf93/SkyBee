import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../catalog/domain/product_repository.dart';
import '../../inventory/domain/inventory_models.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/pricing_admin.dart';
import '../domain/pricing_models.dart';

Future<InventoryProduct?> choosePricingProduct(BuildContext context) =>
    showDialog<InventoryProduct>(
      context: context,
      builder: (_) => const _ProductChoice(),
    );

class _ProductChoice extends StatefulWidget {
  const _ProductChoice();
  @override
  State<_ProductChoice> createState() => _ProductChoiceState();
}

class _ProductChoiceState extends State<_ProductChoice> {
  List<InventoryProduct> matches = [];
  String? error;
  int request = 0;

  Future<void> search(String text) async {
    final attempt = ++request;
    try {
      final result = text.trim().isEmpty
          ? const <InventoryProduct>[]
          : (await context.read<AppServices>().inventory.page(
              CatalogFilter(namePrefix: text),
              null,
            )).items.take(15).toList();
      if (mounted && attempt == request) {
        setState(() {
          matches = result;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && attempt == request) setState(() => error = safeError(e));
    }
  }

  @override
  Widget build(BuildContext context) => ProtectedDialog(
    child: AlertDialog(
      title: Text(tr(context, 'products')),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ManagedTextField(
              autofocus: true,
              onChanged: search,
              decoration: InputDecoration(
                labelText: tr(context, 'searchNamePrefix'),
              ),
            ),
            if (error case final problem?) Text(message(context, problem)),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final item in matches)
                    ListTile(
                      title: Text(item.displayName),
                      subtitle: Text(item.sku),
                      onTap: () => Navigator.pop(context, item),
                    ),
                ],
              ),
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
    ),
  );
}

Future<PricingCategoryEntry?> choosePricingCategory(BuildContext context) =>
    showDialog<PricingCategoryEntry>(
      context: context,
      builder: (_) => const _CategoryChoice(),
    );

class _CategoryChoice extends StatefulWidget {
  const _CategoryChoice();
  @override
  State<_CategoryChoice> createState() => _CategoryChoiceState();
}

class _CategoryChoiceState extends State<_CategoryChoice> {
  final items = <PricingCategoryEntry>[];
  PricingCategoryCursor? after;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final result = await context.read<AppServices>().pricing.categories(
        after: after,
      );
      if (!mounted) return;
      setState(() {
        items.addAll(result.items);
        after = result.nextCursor;
        loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ProtectedDialog(
    child: AlertDialog(
      title: Text(tr(context, 'm510Categories')),
      content: SizedBox(
        width: 400,
        child: ListView(
          shrinkWrap: true,
          children: [
            if (loading) const LinearProgressIndicator(),
            if (error case final problem?) Text(message(context, problem)),
            for (final item in items)
              ListTile(
                title: Text(item.name),
                onTap: () => Navigator.pop(context, item),
              ),
            if (after != null)
              TextButton(
                onPressed: loading
                    ? null
                    : () {
                        setState(() => loading = true);
                        load();
                      },
                child: Text(tr(context, 'loadMore')),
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
    ),
  );
}

int priceInput(String text) {
  final input = text.trim();
  final value = int.tryParse(input);
  if (!RegExp(r'^\d+$').hasMatch(input) ||
      value == null ||
      value < 0 ||
      value > 9007199254740991) {
    throw const AppError('m52PromoInvalid');
  }
  return value;
}

int? optionalPriceInput(String text) =>
    text.trim().isEmpty ? null : priceInput(text);

int basisInput(String text) {
  final pieces = text.trim().split(RegExp('[.,]'));
  if (pieces.isEmpty ||
      pieces.length > 2 ||
      (pieces.length == 2 && pieces.last.length > 2)) {
    throw const AppError('m52PromoInvalid');
  }
  final whole = priceInput(pieces.first);
  if (whole > 100) throw const AppError('m52PromoInvalid');
  final basis =
      whole * 100 +
      (pieces.length == 1 ? 0 : priceInput(pieces.last.padRight(2, '0')));
  if (basis > 10000) throw const AppError('m52PromoInvalid');
  return basis;
}

String basisText(int basis) =>
    '${basis ~/ 100}.${(basis % 100).toString().padLeft(2, '0')}';

Widget pricingField(
  BuildContext context,
  TextEditingController controller,
  String label, {
  bool numeric = false,
  bool enabled = true,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: ManagedTextField(
    controller: controller,
    enabled: enabled,
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    decoration: InputDecoration(labelText: tr(context, label)),
  ),
);

Future<bool> confirmPricingWrite(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => ProtectedDialog(
        child: AlertDialog(
          content: Text(tr(dialog, 'm510PublishHelp')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(tr(dialog, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(tr(dialog, 'continueAction')),
            ),
          ],
        ),
      ),
    ) ??
    false;

/// One SKU tier list is saved atomically against the last observed product.
class WholesaleTierScreen extends StatefulWidget {
  const WholesaleTierScreen({super.key, required this.product});
  final InventoryProduct product;
  @override
  State<WholesaleTierScreen> createState() => _WholesaleTierScreenState();
}

class _WholesaleTierScreenState extends State<WholesaleTierScreen> {
  final rows = <(TextEditingController, TextEditingController)>[];
  final removed = <TextEditingController>[];
  bool loading = true, busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final tiers = await context.read<AppServices>().pricing.tiers(
        widget.product.id,
      );
      if (!mounted) return;
      setState(() {
        for (final tier in tiers) {
          rows.add((
            TextEditingController(text: '${tier.minimum}'),
            TextEditingController(text: '${tier.price}'),
          ));
        }
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    }
  }

  @override
  void dispose() {
    for (final (minimum, price) in rows) {
      minimum.dispose();
      price.dispose();
    }
    for (final controller in removed) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    try {
      final tiers = [
        for (final (qty, price) in rows)
          PricingTier(priceInput(qty.text), priceInput(price.text)),
      ];
      final service = context.read<AppServices>().pricing;
      if (!await confirmPricingWrite(context) || !mounted) return;
      setState(() {
        busy = true;
        error = null;
      });
      await service.saveTiers(
        widget.product.id,
        widget.product.revision,
        tiers,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = safeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm510TieredWholesale'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.product.displayName,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (widget.product.wholesaleMinor != null)
            Text(tr(context, 'm510LegacyTier')),
          if (loading || busy) const LinearProgressIndicator(),
          if (error case final problem?) Text(message(context, problem)),
          for (final row in rows)
            Card(
              key: ObjectKey(row.$1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    pricingField(
                      context,
                      row.$1,
                      'm510Minimum',
                      numeric: true,
                      enabled: !busy,
                    ),
                    pricingField(
                      context,
                      row.$2,
                      'm510AmountMinor',
                      numeric: true,
                      enabled: !busy,
                    ),
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              rows.remove(row);
                              removed.addAll([row.$1, row.$2]);
                            }),
                      icon: const Icon(Icons.remove),
                      label: Text(tr(context, 'remove')),
                    ),
                  ],
                ),
              ),
            ),
          TextButton.icon(
            onPressed: loading || busy || rows.length >= 20
                ? null
                : () {
                    setState(
                      () => rows.add((
                        TextEditingController(),
                        TextEditingController(),
                      )),
                    );
                  },
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'add')),
          ),
          FilledButton(
            onPressed: loading || busy ? null : save,
            child: Text(tr(context, 'save')),
          ),
        ],
      ),
    ),
  );
}
