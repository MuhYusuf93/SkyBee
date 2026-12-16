import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../l10n/localization.dart';
import '../../inventory/domain/inventory_models.dart';
import '../../management/presentation/management_gate.dart';
import '../application/pricing_admin.dart';
import '../domain/pricing_models.dart';
import 'pricing_controls.dart';

String _type(AdaptivePromoKind value) => switch (value) {
  AdaptivePromoKind.percent => 'm510Percent',
  AdaptivePromoKind.amount => 'm510Amount',
  AdaptivePromoKind.price => 'm510FixedPrice',
  AdaptivePromoKind.buyGet => 'm510Gift',
  AdaptivePromoKind.minimum => 'm510Spend',
  AdaptivePromoKind.bundle => 'm510Bundle',
};

class AdaptivePromotionsScreen extends StatefulWidget {
  const AdaptivePromotionsScreen({super.key});
  @override
  State<AdaptivePromotionsScreen> createState() =>
      _AdaptivePromotionsScreenState();
}

class _AdaptivePromotionsScreenState extends State<AdaptivePromotionsScreen> {
  final items = <PricingPromotionEntry>[];
  PricingPromotionCursor? after;
  bool archived = false, loading = false;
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
      final page = await context.read<AppServices>().pricing.promotions(
        after: reset ? null : after,
        archived: archived,
      );
      if (!mounted) return;
      setState(() {
        if (reset) items.clear();
        items.addAll(page.items);
        after = page.nextCursor;
      });
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit({
    PricingPromotionEntry? entry,
    bool duplicate = false,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _PromotionEditor(entry: entry, duplicate: duplicate),
      ),
    );
    if (mounted) await load(reset: true);
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm510Adaptive'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: Text(tr(context, 'm510Archived')),
            value: archived,
            onChanged: loading
                ? null
                : (value) {
                    setState(() => archived = value);
                    load(reset: true);
                  },
          ),
          FilledButton.icon(
            onPressed: loading ? null : edit,
            icon: const Icon(Icons.add),
            label: Text(tr(context, 'add')),
          ),
          if (loading) const LinearProgressIndicator(),
          if (error case final problem?) Text(message(context, problem)),
          for (final item in items)
            ListTile(
              title: Text(item.rule.name),
              subtitle: Text(
                [
                  tr(context, _type(item.rule.kind)),
                  if (!item.enabled)
                    tr(
                      context,
                      item.archived ? 'm510Archived' : 'm510Disabled',
                    ),
                  if (item.rule.schedule.start != null ||
                      item.rule.schedule.end != null ||
                      item.rule.schedule.days != 127 ||
                      item.rule.schedule.fromMinute != null)
                    tr(context, 'm510Scheduled'),
                ].join(' · '),
              ),
              onTap: () => edit(entry: item),
              trailing: IconButton(
                icon: const Icon(Icons.copy),
                tooltip: tr(context, 'm510Duplicate'),
                onPressed: () => edit(entry: item, duplicate: true),
              ),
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

class _PromotionEditor extends StatefulWidget {
  const _PromotionEditor({this.entry, this.duplicate = false});
  final PricingPromotionEntry? entry;
  final bool duplicate;
  @override
  State<_PromotionEditor> createState() => _PromotionEditorState();
}

class _PromotionEditorState extends State<_PromotionEditor> {
  AdaptivePromotion? get old => widget.entry?.rule;
  late final id = widget.duplicate
      ? const IdGenerator().next().value
      : old?.id ?? const IdGenerator().next().value;
  late AdaptivePromoKind kind = old?.kind ?? AdaptivePromoKind.percent;
  late bool active = !widget.duplicate && (widget.entry?.enabled ?? false);
  late bool percent = old?.percent ?? false;
  late final name = TextEditingController(text: old?.name);
  late final minimum = TextEditingController(text: '${old?.minimum ?? 1}');
  late final value = TextEditingController(
    text: old == null
        ? ''
        : old!.kind == AdaptivePromoKind.percent || old!.percent
        ? basisText(old!.value)
        : '${old!.value}',
  );
  late final maxDiscount = TextEditingController(
    text: old?.maxDiscount?.toString(),
  );
  late final maxUses = TextEditingController(text: old?.maxUses?.toString());
  late final giftUnits = TextEditingController(text: '${old?.giftUnits ?? 1}');
  late final start = TextEditingController(text: old?.schedule.start);
  late final end = TextEditingController(text: old?.schedule.end);
  late final from = TextEditingController(
    text: _clock(old?.schedule.fromMinute),
  );
  late final until = TextEditingController(
    text: _clock(old?.schedule.untilMinute),
  );
  late int days = old?.schedule.days ?? 127;
  late final skus = <String, String>{
    for (final id in old?.skus ?? <String>{}) id: id,
  };
  late final groups = <String, String>{
    for (final id in old?.groups ?? <String>{}) id: id,
  };
  late final categories = <String, String>{
    for (final id in old?.categories ?? <String>{}) id: id,
  };
  late final customers = <String, String>{
    for (final id in old?.customers ?? <String>{}) id: id,
  };
  late final components = <String, int>{...?old?.components};
  late String? gift = old?.giftSku;
  final labels = <String, String>{};
  final matching = <String, int>{};
  int? exampleAt;
  String? simulateCategory;
  PricingSimulation? simulated;
  bool busy = false;
  String? error;
  bool get package =>
      kind == AdaptivePromoKind.bundle || kind == AdaptivePromoKind.buyGet;
  bool get transaction => kind == AdaptivePromoKind.minimum;
  bool get isPercent =>
      kind == AdaptivePromoKind.percent || (transaction && percent);
  String _clock(int? minute) => minute == null
      ? ''
      : '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
  int? _minute(String value) {
    if (value.trim().isEmpty) return null;
    final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value.trim());
    if (match == null) throw const AppError('m52PromoInvalid');
    final h = int.parse(match[1]!);
    final m = int.parse(match[2]!);
    if (h >= 24 || m >= 60) throw const AppError('m52PromoInvalid');
    return h * 60 + m;
  }

  @override
  void initState() {
    super.initState();
    if (old != null) loadLabels();
  }

  Future<void> loadLabels() async {
    final service = context.read<AppServices>().pricing;
    try {
      final result = await service.labels(old!);
      if (!mounted) return;
      setState(() {
        labels.addAll(result);
        for (final scope in [skus, groups, categories, customers]) {
          scope.updateAll((id, name) => result[id] ?? name);
        }
      });
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    }
  }

  AdaptivePromotion current() => AdaptivePromotion(
    id,
    widget.duplicate ? 1 : (old?.version ?? 0) + 1,
    name.text.trim(),
    kind,
    value: kind == AdaptivePromoKind.buyGet
        ? 0
        : isPercent
        ? basisInput(value.text)
        : priceInput(value.text),
    minimum: package ? 1 : priceInput(minimum.text),
    percent: transaction && percent,
    maxDiscount: transaction ? optionalPriceInput(maxDiscount.text) : null,
    maxUses: package ? optionalPriceInput(maxUses.text) : null,
    skus: package ? const {} : skus.keys.toSet(),
    groups: package ? const {} : groups.keys.toSet(),
    categories: package ? const {} : categories.keys.toSet(),
    customers: customers.keys.toSet(),
    components: package ? Map.of(components) : const {},
    giftSku: kind == AdaptivePromoKind.buyGet ? gift : null,
    giftUnits: kind == AdaptivePromoKind.buyGet
        ? priceInput(giftUnits.text)
        : 0,
    schedule: PricingSchedule(
      start: start.text.trim().isEmpty ? null : start.text.trim(),
      end: end.text.trim().isEmpty ? null : end.text.trim(),
      days: days,
      fromMinute: _minute(from.text),
      untilMinute: _minute(until.text),
    ),
  );

  Future<void> addScope(Map<String, String> scope, String field) async {
    final p = await choosePricingProduct(context);
    if (p == null || !mounted) return;
    final (id, name) = switch (field) {
      'group' => (p.row['product_group_id'] as String?, p.displayName),
      'category' => (
        p.row['category_id'] as String?,
        p.row['category_name'] as String? ?? p.displayName,
      ),
      _ => (p.id.value, p.displayName),
    };
    setState(() {
      if (id == null) {
        error = 'm52PromoInvalid';
      } else {
        labels[p.id.value] = p.displayName;
        scope[id] = name;
        error = null;
      }
      simulated = null;
    });
  }

  Future<void> addComponent({
    bool addGift = false,
    bool simulation = false,
  }) async {
    final p = await choosePricingProduct(context);
    if (p == null || !mounted) return;
    final key = p.id.value;
    if (addGift) {
      setState(() {
        gift = key;
        labels[key] = p.displayName;
        simulated = null;
      });
      return;
    }
    final units = await showDialog<int>(
      context: context,
      builder: (_) => _Units(p),
    );
    if (!mounted || units == null) return;
    setState(() {
      labels[key] = p.displayName;
      final target = simulation ? matching : components;
      if (!simulation && kind == AdaptivePromoKind.buyGet) target.clear();
      target[key] = units;
      simulated = null;
    });
  }

  Future<void> run({bool save = false, bool archive = false}) async {
    if (busy) return;
    final service = context.read<AppServices>().pricing;
    try {
      final rule = current();
      rule.validate();
      if (save && !await confirmPricingWrite(context)) return;
      if (!mounted) return;
      setState(() {
        busy = true;
        error = null;
        simulated = null;
      });
      if (save) {
        await service.savePromotion(rule, active: active, archive: archive);
        if (mounted) Navigator.pop(context);
        return;
      }
      final basket = <String, int>{
        if (package)
          ...rule.recipe
        else
          for (final sku in skus.keys) sku: transaction ? 1 : rule.minimum,
        ...matching,
      };
      final result = await service.simulate(
        rule,
        basket,
        category: simulateCategory,
        at: exampleAt,
      );
      if (mounted) setState(() => simulated = result);
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> useScheduledTime() async {
    try {
      final rule = current();
      final time = await context.read<AppServices>().pricing.scheduledExample(
        rule.schedule,
      );
      if (mounted) {
        setState(() {
          exampleAt = time;
          simulated = null;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = safeError(e));
    }
  }

  Future<void> chooseCustomer({bool simulation = false}) async {
    final category = await choosePricingCategory(context);
    if (!mounted || category == null) return;
    setState(() {
      if (simulation) {
        simulateCategory = category.id;
        labels[category.id] = category.name;
      } else {
        customers[category.id] = category.name;
      }
      simulated = null;
    });
  }

  Widget selection(String key, Map<String, String> values, VoidCallback add) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: busy ? null : add,
            icon: const Icon(Icons.add),
            label: Text(tr(context, key)),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in values.entries)
                InputChip(
                  label: Text(entry.value),
                  onDeleted: busy
                      ? null
                      : () => setState(() {
                          values.remove(entry.key);
                          simulated = null;
                        }),
                ),
            ],
          ),
        ],
      );

  Widget unitList(Map<String, int> values) => Column(
    children: [
      for (final row in values.entries)
        ListTile(
          title: Text(labels[row.key] ?? row.key),
          subtitle: Text('${row.value}'),
          trailing: IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            tooltip: tr(context, 'remove'),
            onPressed: busy
                ? null
                : () => setState(() {
                    values.remove(row.key);
                    simulated = null;
                  }),
          ),
        ),
    ],
  );

  @override
  void dispose() {
    for (final c in [
      name,
      minimum,
      value,
      maxDiscount,
      maxUses,
      giftUnits,
      start,
      end,
      from,
      until,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm52Promo'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (error case final problem?) Text(message(context, problem)),
          pricingField(context, name, 'm52PromoName', enabled: !busy),
          DropdownButtonFormField<AdaptivePromoKind>(
            initialValue: kind,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr(context, 'm510Rule')),
            items: [
              for (final type in AdaptivePromoKind.values)
                DropdownMenuItem(
                  value: type,
                  child: Text(tr(context, _type(type))),
                ),
            ],
            onChanged: busy
                ? null
                : (type) {
                    if (type == null) return;
                    setState(() {
                      kind = type;
                      simulated = null;
                    });
                  },
          ),
          const SizedBox(height: 12),
          if (!package)
            pricingField(
              context,
              minimum,
              transaction ? 'm510Spend' : 'm510Minimum',
              numeric: true,
              enabled: !busy,
            ),
          if (transaction)
            SwitchListTile(
              value: percent,
              title: Text(tr(context, 'm510Percent')),
              onChanged: busy
                  ? null
                  : (v) => setState(() {
                      percent = v;
                      simulated = null;
                    }),
            ),
          if (kind != AdaptivePromoKind.buyGet)
            pricingField(
              context,
              value,
              isPercent ? 'm510Percent' : 'm510AmountMinor',
              numeric: true,
              enabled: !busy,
            ),
          if (transaction)
            pricingField(
              context,
              maxDiscount,
              'm510MaximumDiscount',
              numeric: true,
              enabled: !busy,
            ),
          if (package) ...[
            TextButton.icon(
              icon: const Icon(Icons.add),
              onPressed: busy ? null : addComponent,
              label: Text(
                tr(
                  context,
                  kind == AdaptivePromoKind.buyGet ? 'm510Bought' : 'products',
                ),
              ),
            ),
            unitList(components),
            if (kind == AdaptivePromoKind.buyGet) ...[
              OutlinedButton(
                onPressed: busy ? null : () => addComponent(addGift: true),
                child: Text(
                  gift == null
                      ? tr(context, 'm510GiftItem')
                      : labels[gift] ?? gift!,
                ),
              ),
              pricingField(
                context,
                giftUnits,
                'quantity',
                numeric: true,
                enabled: !busy,
              ),
            ],
            pricingField(
              context,
              maxUses,
              'm510MaximumUses',
              numeric: true,
              enabled: !busy,
            ),
          ] else ...[
            Text(
              tr(context, 'm510Scope'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (transaction &&
                skus.isEmpty &&
                groups.isEmpty &&
                categories.isEmpty)
              Text(tr(context, 'm510AllProducts')),
            selection('m510BySku', skus, () => addScope(skus, 'sku')),
            selection('m510ByGroup', groups, () => addScope(groups, 'group')),
            selection(
              'm510ByCategory',
              categories,
              () => addScope(categories, 'category'),
            ),
          ],
          selection('m510Categories', customers, chooseCustomer),
          if (customers.isEmpty) Text(tr(context, 'm510General')),
          ExpansionTile(
            title: Text(tr(context, 'm510Scheduling')),
            children: [
              Text(tr(context, 'm510ScheduleHelp')),
              pricingField(context, start, 'm510StartDate', enabled: !busy),
              pricingField(context, end, 'm510EndDate', enabled: !busy),
              pricingField(context, from, 'm510StartTime', enabled: !busy),
              pricingField(context, until, 'm510EndTime', enabled: !busy),
              Text(tr(context, 'm510Weekdays')),
              Wrap(
                spacing: 8,
                children: [
                  for (final (index, day) in [
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                    'Sat',
                    'Sun',
                  ].indexed)
                    FilterChip(
                      label: Text(tr(context, 'm510$day')),
                      selected: days & (1 << index) != 0,
                      onSelected: busy
                          ? null
                          : (checked) => setState(() {
                              days = checked
                                  ? days | (1 << index)
                                  : days & ~(1 << index);
                              simulated = null;
                            }),
                    ),
                ],
              ),
            ],
          ),
          ExpansionTile(
            initiallyExpanded: true,
            title: Text(tr(context, 'm510Simulate')),
            children: [
              TextButton.icon(
                onPressed: busy ? null : () => addComponent(simulation: true),
                icon: const Icon(Icons.shopping_basket),
                label: Text(tr(context, 'm510PreviewBasket')),
              ),
              unitList(matching),
              OutlinedButton(
                onPressed: busy ? null : () => chooseCustomer(simulation: true),
                child: Text(
                  labels[simulateCategory] ?? tr(context, 'm510General'),
                ),
              ),
              if (simulateCategory != null)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          simulateCategory = null;
                          simulated = null;
                        }),
                  child: Text(tr(context, 'm510General')),
                ),
              FilterChip(
                label: Text(tr(context, 'm510SimAt')),
                selected: exampleAt != null,
                onSelected: busy
                    ? null
                    : (v) {
                        if (v) {
                          useScheduledTime();
                        } else {
                          setState(() {
                            exampleAt = null;
                            simulated = null;
                          });
                        }
                      },
              ),
              FilledButton.tonal(
                onPressed: busy ? null : run,
                child: Text(tr(context, 'm510Simulate')),
              ),
              if (simulated case final result?) _Simulation(result, id, labels),
            ],
          ),
          SwitchListTile(
            title: Text(tr(context, 'm52PromoActive')),
            value: active,
            onChanged: busy ? null : (v) => setState(() => active = v),
          ),
          FilledButton(
            onPressed: busy ? null : () => run(save: true),
            child: Text(tr(context, 'm510Publish')),
          ),
          if (widget.entry != null &&
              !widget.duplicate &&
              widget.entry!.archived == false)
            OutlinedButton(
              onPressed: busy ? null : () => run(save: true, archive: true),
              child: Text(tr(context, 'archive')),
            ),
        ],
      ),
    ),
  );
}

class _Units extends StatefulWidget {
  const _Units(this.product);
  final InventoryProduct product;
  @override
  State<_Units> createState() => _UnitsState();
}

class _UnitsState extends State<_Units> {
  final units = TextEditingController(text: '1');
  String? error;
  @override
  void dispose() {
    units.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product.displayName),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        pricingField(context, units, 'quantity', numeric: true),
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
            final parsed = priceInput(units.text);
            if (parsed < 1) throw const AppError('m52PromoInvalid');
            Navigator.pop(context, parsed);
          } catch (e) {
            setState(() => error = safeError(e));
          }
        },
        child: Text(tr(context, 'add')),
      ),
    ],
  );
}

class _Simulation extends StatelessWidget {
  const _Simulation(this.result, this.edited, this.labels);
  final PricingSimulation result;
  final String edited;
  final Map<String, String> labels;

  String profit(BigInt micros) {
    final whole = micros.abs() ~/ BigInt.from(1000000);
    final digits = (micros.abs() % BigInt.from(1000000)).toString().padLeft(
      6,
      '0',
    );
    return '${micros.isNegative ? '-' : ''}$whole.$digits';
  }

  String margin(BigInt profit, int revenue) => revenue == 0
      ? ''
      : ' (${profit * BigInt.from(100) ~/ (BigInt.from(revenue) * BigInt.from(1000000))}%)';

  @override
  Widget build(BuildContext context) {
    final q = result.quote;
    final selected = q.lines.values
        .expand((line) => line.allocations)
        .where((part) => part.id == edited)
        .isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in q.lines.values)
          ListTile(
            title: Text(
              '${labels[line.item.sku] ?? line.item.sku} × ${line.item.units}',
            ),
            subtitle: Text(
              [
                '${tr(context, 'm510Retail')} ${line.gross}',
                '${tr(context, 'm510Normal')} ${line.normal}',
                '${tr(context, 'm510Selected')} ${line.net}',
                for (final part in line.allocations)
                  if (part.label != null) '${part.label} × ${part.units}',
              ].join('\n'),
            ),
          ),
        Text('${tr(context, 'm510PromoSavings')} · ${q.promoSavings}'),
        if (!selected) Text(tr(context, 'm510Unqualified')),
        if (!result.complete) Text(tr(context, 'm510UnknownCost')),
        if (result.knownLines > 0) ...[
          Text(
            '${tr(context, 'm510KnownCost')} (${result.knownLines}/${q.lines.length}) · ${profit(result.costMicros)}',
          ),
          Text(
            '${tr(context, 'm510NormalProfit')} · ${profit(result.normalProfit)}${margin(result.normalProfit, result.knownNormal)}',
          ),
          Text(
            '${tr(context, 'm510PromoProfit')} · ${profit(result.promoProfit)}${margin(result.promoProfit, result.knownNet)}',
          ),
        ],
        if (result.equivalentVolume(100) case final volume?)
          Text('${tr(context, 'm510Volume')} · $volume')
        else
          Text(tr(context, 'm510UnavailableVolume')),
      ],
    );
  }
}
