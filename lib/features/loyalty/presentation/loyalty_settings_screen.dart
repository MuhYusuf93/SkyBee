import '../../settings/presentation/settings_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../../pricing/presentation/pricing_controls.dart';
import '../domain/loyalty_models.dart';

class LoyaltySettingsScreen extends StatefulWidget {
  const LoyaltySettingsScreen({super.key});

  @override
  State<LoyaltySettingsScreen> createState() => _LoyaltySettingsScreenState();
}

class _LoyaltySettingsScreenState extends State<LoyaltySettingsScreen> {
  static const inputs = [
    'Step',
    'Earn',
    'Value',
    'Minimum',
    'MaxPoints',
    'MaxAmount',
    'MaxPercent',
    'Grace',
    'Example',
  ];
  final fields = {for (final key in inputs) key: TextEditingController()};
  int? revision;
  bool points = false, tiers = false, allowPromo = false, history = false;
  int expiry = 0, months = 12;
  TierPeriod period = TierPeriod.rolling;
  final levels = <LoyaltyTier>[];
  bool busy = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final program = await context.read<AppServices>().loyalty.read();
      if (!mounted) return;
      setState(() {
        final rule = program.points;
        final tier = program.tiers;
        revision = program.revision;
        points = rule.enabled;
        allowPromo = rule.allowPromo;
        expiry = rule.expiryMonths;
        tiers = tier.enabled;
        history = tier.history;
        period = tier.period;
        months = tier.months;
        levels
          ..clear()
          ..addAll(tier.levels);
        final values = [
          rule.step,
          rule.earn,
          rule.value,
          rule.minimum,
          rule.maxPoints,
          rule.maxAmount,
          basisText(rule.maxBasisPoints),
          tier.graceDays,
          150000,
        ];
        for (var i = 0; i < inputs.length; i++) {
          fields[inputs[i]]!.text = values[i]?.toString() ?? '';
        }
        busy = false;
        error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          busy = false;
        });
      }
    }
  }

  int integer(String key) =>
      int.tryParse(fields[key]!.text.trim()) ?? (throw invalidLoyalty);
  int? optional(String key) =>
      fields[key]!.text.trim().isEmpty ? null : integer(key);

  Future<void> review() async {
    if (busy || revision == null) return;
    final service = context.read<AppServices>().loyalty;
    try {
      final rule = PointRules(
        enabled: points,
        step: integer('Step'),
        earn: integer('Earn'),
        value: integer('Value'),
        minimum: integer('Minimum'),
        maxPoints: optional('MaxPoints'),
        maxAmount: optional('MaxAmount'),
        maxBasisPoints: basisInput(fields['MaxPercent']!.text),
        expiryMonths: expiry,
        allowPromo: allowPromo,
      )..validate();
      final tierRules = TierRules(
        enabled: tiers,
        period: period,
        months: months,
        graceDays: integer('Grace'),
        history: history,
        levels: List.of(levels),
      )..validate();
      final example = integer('Example');
      if (example < 0) throw invalidLoyalty;
      final earned = earnedPoints(example, rule.step, rule.earn, 100);
      final maximum = rule.maximum(example, maxLoyaltyPoints);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => ProtectedDialog(
          child: AlertDialog(
            title: Text(tr(dialog, 'm512Simulate')),
            scrollable: true,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${tr(dialog, 'm512Earned')} · $earned'),
                for (final level in levels)
                  Text(
                    '${level.name} × ${basisText(level.multiplier)} · ${earnedPoints(example, rule.step, rule.earn, level.multiplier)}',
                  ),
                Text(
                  '${tr(dialog, 'm512MaxRedeem')} · $maximum (${maximum * rule.value})',
                ),
                const SizedBox(height: 12),
                Text(tr(dialog, 'm512ReviewHelp')),
                if (history) Text(tr(dialog, 'm512HistoryHelp')),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(tr(dialog, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(tr(dialog, 'save')),
              ),
            ],
          ),
        ),
      );
      if (!mounted || confirmed != true) return;
      setState(() {
        busy = true;
        error = null;
      });
      await service.save(revision!, rule, tierRules);
      if (mounted) await load();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          busy = false;
        });
      }
    }
  }

  Future<void> editTier([int? index]) async {
    final value = await showDialog<LoyaltyTier>(
      context: context,
      builder: (_) => _TierEditor(index == null ? null : levels[index]),
    );
    if (!mounted || value == null) return;
    setState(() {
      if (index == null) {
        levels.add(value);
      } else {
        levels[index] = value;
      }
    });
  }

  void moveTier(int index, int target) => setState(() {
    final item = levels.removeAt(index);
    levels.insert(target, item);
  });

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    final rolling = period == TierPeriod.rolling;
    final showRollingPrerequisite =
        !rolling &&
        SettingsFocus.of(context) == 'customers.loyalty.rollingMonths';
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'm512Title'))),
        body: ListView(
          scrollCacheExtent: SettingsFocus.of(context) == null
              ? null
              : const ScrollCacheExtent.pixels(2500),
          padding: const EdgeInsets.all(16),
          children: [
            if (busy) const LinearProgressIndicator(),
            if (error case final problem?) Text(message(context, problem)),
            if (revision != null) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tr(context, 'm512ControlsHelp')),
                  const SizedBox(height: 12),
                  SettingsAnchor(
                    id: 'customers.loyalty.points',
                    child: Text(tr(context, 'm512Points'), style: title),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: points,
                    title: Text(tr(context, 'm512EnablePoints')),
                    onChanged: busy
                        ? null
                        : (value) => setState(() => points = value),
                  ),
                  for (final key in inputs.takeWhile((key) => key != 'Grace'))
                    SettingsAnchor(
                      id: 'customers.loyalty.field.$key',
                      child: pricingField(
                        context,
                        fields[key]!,
                        'm512$key',
                        numeric: true,
                        enabled: !busy,
                      ),
                    ),
                  SettingsAnchor(
                    id: 'customers.loyalty.expiry',
                    child: DropdownButtonFormField<int>(
                      initialValue: expiry,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: tr(context, 'm512Expiry'),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 0,
                          child: Text(tr(context, 'm512NoExpiry')),
                        ),
                        for (final n in [3, 6, 12])
                          DropdownMenuItem(
                            value: n,
                            child: Text('$n ${tr(context, 'm512Months')}'),
                          ),
                      ],
                      onChanged: busy
                          ? null
                          : (n) {
                              if (n != null) setState(() => expiry = n);
                            },
                    ),
                  ),
                  SettingsAnchor(
                    id: 'customers.loyalty.promo',
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: allowPromo,
                      title: Text(tr(context, 'm512AllowPromo')),
                      onChanged: busy
                          ? null
                          : (value) => setState(() => allowPromo = value!),
                    ),
                  ),
                  const Divider(),
                  SettingsAnchor(
                    id: 'customers.loyalty.tiers',
                    child: Text(tr(context, 'm512Tiers'), style: title),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: tiers,
                    title: Text(tr(context, 'm512EnableTiers')),
                    onChanged: busy
                        ? null
                        : (value) => setState(() => tiers = value),
                  ),
                  SettingsAnchor(
                    id: showRollingPrerequisite
                        ? 'customers.loyalty.rollingMonths'
                        : 'customers.loyalty.period',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showRollingPrerequisite)
                          Text(tr(context, 'settingsLoyaltyNeedsRolling')),
                        DropdownButtonFormField<TierPeriod>(
                          initialValue: period,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: tr(context, 'm512Period'),
                          ),
                          items: [
                            for (final option in TierPeriod.values)
                              DropdownMenuItem(
                                value: option,
                                child: Text(
                                  tr(context, switch (option) {
                                    TierPeriod.lifetime => 'm512Lifetime',
                                    TierPeriod.rolling => 'm512Rolling',
                                    TierPeriod.calendarMonth =>
                                      'm512CalendarMonth',
                                    TierPeriod.calendarYear =>
                                      'm512CalendarYear',
                                  }),
                                ),
                              ),
                          ],
                          onChanged: busy
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => period = value);
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                  if (rolling)
                    SettingsAnchor(
                      id: 'customers.loyalty.rollingMonths',
                      child: DropdownButtonFormField<int>(
                        decoration: InputDecoration(
                          labelText: tr(
                            context,
                            'settingsLoyaltyRollingDuration',
                          ),
                        ),
                        initialValue: months,
                        isExpanded: true,
                        items: [
                          for (final n in [3, 6, 12])
                            DropdownMenuItem(
                              value: n,
                              child: Text('$n ${tr(context, 'm512Months')}'),
                            ),
                        ],
                        onChanged: busy
                            ? null
                            : (n) {
                                if (n != null) setState(() => months = n);
                              },
                      ),
                    ),
                  SettingsAnchor(
                    id: 'customers.loyalty.grace',
                    child: pricingField(
                      context,
                      fields['Grace']!,
                      'm512Grace',
                      numeric: true,
                      enabled: !busy,
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: history,
                    title: SettingsAnchor(
                      id: 'customers.loyalty.history',
                      child: Text(tr(context, 'm512HistoryOpt')),
                    ),
                    subtitle: Text(tr(context, 'm512HistoryHelp')),
                    onChanged: busy
                        ? null
                        : (value) => setState(() => history = value!),
                  ),
                ],
              ),
              for (final (i, level) in levels.indexed) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(level.name),
                  subtitle: Text(
                    '${tr(context, 'm512Spend')} ${level.spent} · ${tr(context, 'm512Sales')} ${level.sales} · ${tr(context, 'm512VisitDays')} ${level.days}',
                  ),
                  onTap: busy ? null : () => editTier(i),
                ),
                Wrap(
                  children: [
                    if (i > 0)
                      IconButton(
                        tooltip: tr(context, 'm3Decrease'),
                        onPressed: busy ? null : () => moveTier(i, i - 1),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                    if (i < levels.length - 1)
                      IconButton(
                        tooltip: tr(context, 'm3Increase'),
                        onPressed: busy ? null : () => moveTier(i, i + 1),
                        icon: const Icon(Icons.arrow_downward),
                      ),
                    IconButton(
                      tooltip: tr(context, 'remove'),
                      onPressed: busy
                          ? null
                          : () => setState(() => levels.removeAt(i)),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ],
              OutlinedButton(
                onPressed: busy || levels.length >= 30 ? null : editTier,
                child: Text(tr(context, 'm512AddTier')),
              ),
              pricingField(
                context,
                fields['Example']!,
                'm512Example',
                numeric: true,
                enabled: !busy,
              ),
              FilledButton(
                onPressed: busy ? null : review,
                child: Text(tr(context, 'm512Simulate')),
              ),
            ] else if (!busy)
              TextButton(onPressed: load, child: Text(tr(context, 'tryAgain'))),
          ],
        ),
      ),
    );
  }
}

class _TierEditor extends StatefulWidget {
  const _TierEditor(this.tier);
  final LoyaltyTier? tier;
  @override
  State<_TierEditor> createState() => _TierEditorState();
}

class _TierEditorState extends State<_TierEditor> {
  late final name = TextEditingController(text: widget.tier?.name ?? '');
  late final spent = TextEditingController(text: '${widget.tier?.spent ?? 0}');
  late final sales = TextEditingController(text: '${widget.tier?.sales ?? 0}');
  late final days = TextEditingController(text: '${widget.tier?.days ?? 0}');
  late final multiplier = TextEditingController(
    text: basisText(widget.tier?.multiplier ?? 100),
  );
  late String? category = widget.tier?.category;
  String? categoryName;
  String? error;

  @override
  void dispose() {
    for (final controller in [name, spent, sales, days, multiplier]) {
      controller.dispose();
    }
    super.dispose();
  }

  void save() {
    try {
      final next = LoyaltyTier(
        widget.tier?.id ?? const Uuid().v4(),
        name.text.trim(),
        spent: priceInput(spent.text),
        sales: priceInput(sales.text),
        days: priceInput(days.text),
        multiplier: basisInput(multiplier.text),
        category: category,
      );
      TierRules(levels: [next]).validate();
      Navigator.pop(context, next);
    } catch (e) {
      setState(() => error = safeError(e));
    }
  }

  @override
  Widget build(BuildContext context) => ProtectedDialog(
    child: AlertDialog(
      title: Text(tr(context, 'm512AddTier')),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (error case final problem?) Text(message(context, problem)),
          pricingField(context, name, 'm512TierName'),
          pricingField(context, spent, 'm512Spend', numeric: true),
          pricingField(context, sales, 'm512Sales', numeric: true),
          pricingField(context, days, 'm512VisitDays', numeric: true),
          pricingField(context, multiplier, 'm512Multiplier', numeric: true),
          TextButton(
            onPressed: () async {
              final selected = await choosePricingCategory(context);
              if (mounted && selected != null) {
                setState(() {
                  category = selected.id;
                  categoryName = selected.name;
                });
              }
            },
            child: Text(categoryName ?? tr(context, 'm512Category')),
          ),
          if (category != null)
            TextButton(
              onPressed: () => setState(() {
                category = null;
                categoryName = null;
              }),
              child: Text(tr(context, 'm512NoCategory')),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(onPressed: save, child: Text(tr(context, 'save'))),
      ],
    ),
  );
}
