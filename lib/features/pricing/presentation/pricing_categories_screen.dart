import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/pricing_admin.dart';
import '../domain/pricing_models.dart';
import 'pricing_controls.dart';

class PricingCategoriesScreen extends StatefulWidget {
  const PricingCategoriesScreen({super.key});
  @override
  State<PricingCategoriesScreen> createState() =>
      _PricingCategoriesScreenState();
}

class _PricingCategoriesScreenState extends State<PricingCategoriesScreen> {
  final items = <PricingCategoryEntry>[];
  PricingCategoryCursor? after;
  bool archive = false, loading = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load(reset: true);
  }

  Future<void> load({bool reset = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await context.read<AppServices>().pricing.categories(
        after: reset ? null : after,
        archived: archive,
      );
      if (!mounted) return;
      setState(() {
        if (reset) items.clear();
        items.addAll(result.items);
        after = result.nextCursor;
      });
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit([PricingCategoryEntry? category]) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => _CategoryEditor(category)),
    );
    if (mounted) await load(reset: true);
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm510Categories'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text(tr(context, 'm510Archived')),
            value: archive,
            onChanged: loading
                ? null
                : (value) {
                    setState(() => archive = value);
                    load(reset: true);
                  },
          ),
          FilledButton.icon(
            onPressed: loading ? null : () => edit(),
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'add')),
          ),
          if (loading) const LinearProgressIndicator(),
          if (error case final problem?) Text(message(context, problem)),
          for (final item in items)
            ListTile(
              title: Text(item.name),
              subtitle: Text('${basisText(item.basisPoints)}%'),
              onTap: () => edit(item),
            ),
          if (after != null)
            TextButton(
              onPressed: loading ? null : load,
              child: Text(tr(context, 'loadMore')),
            ),
        ],
      ),
    ),
  );
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor(this.entry);
  final PricingCategoryEntry? entry;
  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final name = TextEditingController(text: widget.entry?.name);
  late final percent = TextEditingController(
    text: basisText(widget.entry?.basisPoints ?? 0),
  );
  late final position = TextEditingController(
    text: '${widget.entry?.position ?? 0}',
  );
  late PricingCategoryEntry? entry = widget.entry;
  List<Map<String, Object?>> rules = [];
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    if (widget.entry != null) refresh();
  }

  Future<void> refresh() async {
    try {
      final result = await context.read<AppServices>().pricing.overrides(
        entry!.id,
      );
      if (mounted) setState(() => rules = result);
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    }
  }

  @override
  void dispose() {
    name.dispose();
    percent.dispose();
    position.dispose();
    super.dispose();
  }

  Future<void> write(
    Future<void> Function(PricingAdmin) action, {
    bool close = false,
  }) async {
    final service = context.read<AppServices>().pricing;
    if (busy || !await confirmPricingWrite(context) || !mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action(service);
      if (!mounted) return;
      if (close) {
        Navigator.pop(context);
      } else {
        final current = entry!;
        entry = (
          id: current.id,
          name: current.name,
          basisPoints: current.basisPoints,
          position: current.position,
          revision: current.revision + 1,
          archived: current.archived,
        );
        await refresh();
      }
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> editOverride({required bool category}) async {
    final product = await choosePricingProduct(context);
    if (!mounted || product == null) return;
    final productId = category
        ? product.row['category_id'] as String?
        : product.id.value;
    if (productId == null) {
      setState(() => error = 'm52PromoInvalid');
      return;
    }
    final scope = category ? 'category' : 'sku';
    final rule = category
        ? const CategoryPrice(CategoryPriceKind.excluded, 0)
        : await showDialog<CategoryPrice>(
            context: context,
            builder: (_) => _OverrideChoice(
              product.displayName,
              supportsMinimum:
                  context.read<AppServices>().database.schemaVersion >= 69,
            ),
          );
    if (!mounted || rule == null) return;
    await write(
      (service) => service.saveOverride(entry!, scope, productId, rule),
    );
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm510Categories'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (error case final problem?) Text(message(context, problem)),
          pricingField(context, name, 'name', enabled: !busy),
          pricingField(
            context,
            percent,
            'm510CategoryDiscount',
            numeric: true,
            enabled: !busy,
          ),
          pricingField(
            context,
            position,
            'm510Position',
            numeric: true,
            enabled: !busy,
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () => write(
                    (service) => service.saveCategory(
                      name.text,
                      basisInput(percent.text),
                      priceInput(position.text),
                      existing: entry,
                      archived: entry?.archived ?? false,
                    ),
                    close: true,
                  ),
            child: Text(tr(context, 'save')),
          ),
          if (entry case final existing?) ...[
            OutlinedButton(
              onPressed: busy
                  ? null
                  : () => write(
                      (service) => service.saveCategory(
                        existing.name,
                        existing.basisPoints,
                        existing.position,
                        existing: existing,
                        archived: !existing.archived,
                      ),
                      close: true,
                    ),
              child: Text(
                tr(context, existing.archived ? 'm510RestoreRule' : 'archive'),
              ),
            ),
            Text(
              tr(context, 'm510Overrides'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final rule in rules)
              ListTile(
                title: Text(rule['label'] as String),
                subtitle: Text(switch (rule['kind']) {
                  'percent' => '${basisText(rule['value'] as int)}%',
                  'price' =>
                    '${tr(context, 'm510FixedPrice')} · ${rule['value']}',
                  _ => tr(context, 'm510Excluded'),
                }),
                trailing: existing.archived
                    ? null
                    : IconButton(
                        tooltip: tr(context, 'remove'),
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: busy
                            ? null
                            : () => write(
                                (service) => service.saveOverride(
                                  existing,
                                  rule['scope'] as String,
                                  rule['scope_id'] as String,
                                  null,
                                ),
                              ),
                      ),
              ),
            if (!existing.archived) ...[
              OutlinedButton(
                onPressed: busy ? null : () => editOverride(category: false),
                child: Text(tr(context, 'm510BySku')),
              ),
              OutlinedButton(
                onPressed: busy ? null : () => editOverride(category: true),
                child: Text(tr(context, 'm510ByCategory')),
              ),
            ],
          ],
        ],
      ),
    ),
  );
}

class MemberPricingCategory extends StatefulWidget {
  const MemberPricingCategory({super.key, required this.member});
  final EntityId member;
  @override
  State<MemberPricingCategory> createState() => _MemberPricingCategoryState();
}

class _MemberPricingCategoryState extends State<MemberPricingCategory> {
  PricingCategoryEntry? current;
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final category = await context.read<AppServices>().pricing.memberCategory(
        widget.member,
      );
      if (mounted) {
        setState(() {
          current = category;
          loading = false;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = safeError(e);
        });
      }
    }
  }

  Future<void> change({required bool remove}) async {
    final service = context.read<AppServices>().pricing;
    final next = remove ? null : await choosePricingCategory(context);
    if (!mounted || (!remove && next == null)) return;
    if (!await confirmPricingWrite(context) || !mounted) return;
    setState(() => loading = true);
    try {
      await service.assignCategory(widget.member, current?.id, next?.id);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = safeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm510Categories'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (loading) const LinearProgressIndicator(),
          if (error case final problem?) Text(message(context, problem)),
          Text(current?.name ?? tr(context, 'm510General')),
          if (current?.archived == true) Text(tr(context, 'm510Archived')),
          FilledButton(
            onPressed: loading ? null : () => change(remove: false),
            child: Text(tr(context, 'm510Categories')),
          ),
          if (current != null)
            TextButton(
              onPressed: loading ? null : () => change(remove: true),
              child: Text(tr(context, 'm510General')),
            ),
        ],
      ),
    ),
  );
}

class _OverrideChoice extends StatefulWidget {
  const _OverrideChoice(this.product, {required this.supportsMinimum});
  final String product;
  final bool supportsMinimum;
  @override
  State<_OverrideChoice> createState() => _OverrideChoiceState();
}

class _OverrideChoiceState extends State<_OverrideChoice> {
  CategoryPriceKind kind = CategoryPriceKind.price;
  final entry = TextEditingController();
  final minimum = TextEditingController();
  String? error;

  @override
  void dispose() {
    entry.dispose();
    minimum.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProtectedDialog(
    child: AlertDialog(
      title: Text(widget.product),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<CategoryPriceKind>(
            initialValue: kind,
            isExpanded: true,
            items: [
              for (final item in CategoryPriceKind.values)
                DropdownMenuItem(
                  value: item,
                  child: Text(
                    tr(context, switch (item) {
                      CategoryPriceKind.price => 'm510FixedPrice',
                      CategoryPriceKind.percent => 'm510Percent',
                      CategoryPriceKind.excluded => 'm510Excluded',
                    }),
                  ),
                ),
            ],
            onChanged: (value) => setState(() {
              if (value != null) kind = value;
            }),
          ),
          if (kind != CategoryPriceKind.excluded)
            pricingField(
              context,
              entry,
              kind == CategoryPriceKind.price
                  ? 'm510AmountMinor'
                  : 'm510Percent',
              numeric: true,
            ),
          if (widget.supportsMinimum && kind != CategoryPriceKind.excluded)
            pricingField(
              context,
              minimum,
              'm512CategoryMinimum',
              numeric: true,
            ),
          if (error case final problem?) Text(tr(context, problem)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(
          onPressed: () {
            try {
              final value = switch (kind) {
                CategoryPriceKind.percent => basisInput(entry.text),
                CategoryPriceKind.price => priceInput(entry.text),
                CategoryPriceKind.excluded => 0,
              };
              final baseMinimum =
                  widget.supportsMinimum &&
                      kind != CategoryPriceKind.excluded &&
                      minimum.text.trim().isNotEmpty
                  ? priceInput(minimum.text)
                  : null;
              Navigator.pop(
                context,
                CategoryPrice(kind, value, minimumUnits: baseMinimum),
              );
            } catch (e) {
              setState(() => error = safeError(e));
            }
          },
          child: Text(tr(context, 'save')),
        ),
      ],
    ),
  );
}
