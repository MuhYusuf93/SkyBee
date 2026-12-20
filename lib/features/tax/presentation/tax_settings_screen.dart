import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/presentation/form_exit_guard.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../../management/application/management_service.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../settings/presentation/settings_focus.dart';
import '../application/tax_store.dart';

String kindName(BuildContext context, TaxKind kind) => switch (kind) {
  TaxKind.ppn => 'PPN 12% × 11/12',
  TaxKind.fullPpn => 'PPN 12%',
  TaxKind.pbjt => 'PBJT',
  TaxKind.custom => tr(context, 'taxCustom'),
  _ => tr(context, 'tax${kind.name[0].toUpperCase()}${kind.name.substring(1)}'),
};
String ruleText(BuildContext c, TaxRule r) => [
  kindName(c, r.kind),
  if (r.kind == TaxKind.custom) r.label,
  if (r.bps > 0) r.effective,
].join(' · ');
String taxOriginLabel(BuildContext context, String key) =>
    tr(context, switch (key.split(':').first) {
      'category' => 'taxCategory',
      'group' => 'taxProductGroup',
      'product' => 'taxOverride',
      'admin' => 'taxFee',
      _ => 'taxDefault',
    });
String priceMode(BuildContext context, bool inclusive) =>
    tr(context, inclusive ? 'taxInclusive' : 'taxExclusive');

Widget _choice(
  String title,
  String? current,
  Map<String, String> values,
  ValueChanged<String?> change,
) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 8),
  child: DropdownButtonFormField<String>(
    key: ValueKey((title, current)),
    initialValue: values.containsKey(current) ? current : null,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: title,
      border: const OutlineInputBorder(),
    ),
    items: [
      for (final e in values.entries)
        DropdownMenuItem(
          value: e.key,
          child: Text(e.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: change,
  ),
);

class TaxSettingsScreen extends StatefulWidget {
  const TaxSettingsScreen({super.key, this.product});
  final String? product;
  @override
  State<TaxSettingsScreen> createState() => _TaxSettingsState();
}

class _TaxSettingsState extends State<TaxSettingsScreen> {
  late final service = TaxSettings(context.read<AppServices>().paymentSettings);
  TaxProfile? profile;
  late TaxSchedule dates;
  bool setupExpanded = false;
  final changes = <String, TaxAssignment>{};
  bool busy = false, failed = false;
  String? baseline;
  bool get dirty =>
      profile != null &&
      (jsonEncode(profile) != baseline || changes.isNotEmpty);
  String t(String key) => tr(context, key);
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final p = await service.load();
      final schedule = await service.schedule();
      if (!mounted) return;
      setState(() {
        profile = p;
        dates = schedule;
        setupExpanded =
            p.enabled ||
            widget.product != null ||
            !{
              null,
              'tax.title',
              'tax.enabled',
            }.contains(SettingsFocus.of(context));
        baseline = jsonEncode(p);
        failed = false;
      });
      if (widget.product != null) await classify(widget.product);
    } on Object {
      if (mounted) setState(() => failed = true);
    }
  }

  Future<void> preview() async {
    setState(() => busy = true);
    try {
      final p = profile!;
      final v = await service.preview(p, changes);
      if (!mounted) return;
      final ok = await showManagedDialog<bool>(
        context: context,
        builder: (c) => ProtectedDialog(
          child: AlertDialog(
            scrollable: true,
            title: Text(t('taxPreview')),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${t(p.enabled ? "taxEnabled" : "taxDisabled")} · ${p.pkp.name}',
                ),
                Text('${t("taxImpact")}  ${v.affected} / ${v.count}'),
                if (p.enabled) ...[
                  Text(
                    '${t("taxDefault")} · ${options[p.fallback]} · ${t(p.inclusive ? "taxInclusive" : "taxExclusive")}',
                  ),
                  Text(
                    '${t("taxFee")} · ${options[p.admin]} · ${t(p.adminInclusive ? "taxInclusive" : "taxExclusive")}',
                  ),
                ],
                Text(t('taxCatalogUnchanged')),
                for (final period in v.periods)
                  if (period.examples.isNotEmpty) ...[
                    const Divider(),
                    Text(
                      '${period.at == null ? t("taxImmediate") : "${t("taxUpcoming")} · ${dates.display(period.at!)}"} · ${t("taxImpact")} ${period.affected}',
                    ),
                    for (final example in period.examples) ...[
                      Text(
                        example.name,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      for (final price in example.prices)
                        Text(priceImpact(price, v.currency)),
                    ],
                  ],
                for (final issue in v.issues)
                  Text(
                    [
                      issue.name,
                      issue.rule ?? t('taxUnknown'),
                      if (issue.at != null) dates.display(issue.at!),
                      t('taxUnavailableRule'),
                    ].join(' · '),
                  ),
                const Divider(),
                Text(t('taxConfirm')),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(t('cancel')),
              ),
              FilledButton(
                onPressed: v.issues.any((i) => i.at == null)
                    ? null
                    : () => Navigator.pop(c, true),
                child: Text(t('taxApply')),
              ),
            ],
          ),
        ),
      );
      if (ok != true || !mounted) return;
      await service.confirm(p, changes, v.proof);
      if (mounted) {
        setState(() {
          baseline = jsonEncode(p);
          changes.clear();
          busy = false;
        });
        Navigator.pop(context);
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t('taxReviewRequired'))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String priceImpact(TaxPriceImpact price, String code) {
    String amount(int minor) =>
        moneyLabel(context, minor, currency: CurrencyPolicy.forCode(code));
    String facts(TaxPart? p, {bool proposed = false}) => p == null
        ? (proposed && profile!.enabled
              ? t('taxUnavailableRule')
              : amount(price.amount))
        : '${ruleText(context, p.rule)} · ${priceMode(context, p.inclusive)} · ${t("taxPayable")} ${amount(price.amount + p.added)} · ${t("taxValueNet")} ${amount(p.net)} · ${t("taxReport")} ${amount(p.included + p.added)}';
    final name = switch (price.price) {
      'retail' => t('sellingPrice'),
      'wholesale' => t('m31WholesalePrice'),
      'admin' => t('taxFee'),
      _ => price.price.substring('unit:'.length),
    };
    return '$name\n${facts(price.before)} → ${facts(price.after, proposed: true)}';
  }

  Map<String, String> get options {
    final groups = <String, List<TaxRule>>{};
    for (final rule in profile!.rules) {
      groups.putIfAbsent(rule.id, () => []).add(rule);
    }
    final now = dates.clock.milliseconds;
    return {
      for (final group in groups.entries)
        group.key: [
          if (group.value.where((r) => r.applies(now)).firstOrNull
              case final current?)
            ruleText(context, current)
          else
            t('taxUnavailableRule'),
          if ((group.value.where((r) => r.from > now).toList()
                    ..sort((a, b) => a.from.compareTo(b.from)))
                  .firstOrNull
              case final future?)
            '${t("taxUpcoming")} ${ruleText(context, future)} · ${dates.display(future.from)}',
        ].join(' → '),
    };
  }

  Future<void> classify([String? sku]) async {
    final p = profile!;
    final result = await Navigator.of(context).push<TaxChange>(
      MaterialPageRoute(
        builder: (_) =>
            _AssignmentScreen(service, p, Map.of(changes), options, sku),
      ),
    );
    if (mounted && result != null && profile == p) {
      setState(() => changes.addAll(result));
    }
  }

  Future<void> edit([TaxRule? old, bool schedule = false]) async {
    final r = await showManagedDialog<TaxRule>(
      context: context,
      builder: (_) => ProtectedDialog(child: _RuleDialog(old, schedule, dates)),
    );
    if (r == null || !mounted) return;
    setState(() {
      final rules = profile!.rules;
      if (old != null) {
        rules.remove(old);
        if (schedule) {
          rules.add(
            TaxRule(
              old.id,
              old.label,
              old.kind,
              old.bps,
              from: old.from,
              until: r.from,
              numerator: old.numerator,
              denominator: old.denominator,
              source: old.source,
            ),
          );
        }
      }
      rules.add(r);
    });
  }

  Widget anchor(String key, Widget child) =>
      SettingsAnchor(id: 'tax.$key', child: child);
  @override
  Widget build(BuildContext context) {
    final p = profile;
    return ManagementGate(
      child: FormExitGuard(
        dirty: dirty,
        dirtyCheck: () => dirty,
        busy: busy,
        child: Scaffold(
          appBar: AppBar(title: Text(t('taxTitle'))),
          body: SafeArea(
            child: p == null
                ? Center(
                    child: failed
                        ? TextButton(
                            onPressed: load,
                            child: Text(t('tryAgain')),
                          )
                        : const CircularProgressIndicator(),
                  )
                : AbsorbPointer(
                    absorbing: busy,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          anchor(
                            'title',
                            anchor(
                              'enabled',
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(t('taxEnabled')),
                                value: p.enabled,
                                onChanged: (v) => setState(() {
                                  p.enabled = v;
                                  if (v) setupExpanded = true;
                                }),
                              ),
                            ),
                          ),
                          if (!p.enabled) Text(t('taxPkpGuide')),
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => setupExpanded = !setupExpanded),
                            icon: Icon(
                              setupExpanded
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                            ),
                            label: Text(t('taxSetupOptions')),
                          ),
                          if (setupExpanded) ...[
                            anchor(
                              'profile',
                              _choice(
                                t('taxProfile'),
                                p.pkp.name,
                                {
                                  'unknown': t('taxUnknown'),
                                  'nonPkp': 'Non-PKP',
                                  'pkp': 'PKP',
                                },
                                (v) => setState(
                                  () => p.pkp = PkpStatus.values.byName(v!),
                                ),
                              ),
                            ),
                            Text(t('taxPkpGuide')),
                            anchor(
                              'local',
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(t('taxLocal')),
                                value: p.local,
                                onChanged: (v) => setState(() => p.local = v!),
                              ),
                            ),
                            const Divider(),
                            anchor(
                              'rules',
                              Text(
                                t('taxRules'),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            for (final r in p.rules)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(ruleText(context, r)),
                                      if (r.from != 0 || r.until != null)
                                        Text(
                                          '${t(r.applies(dates.clock.milliseconds)
                                              ? "taxCurrent"
                                              : r.from > dates.clock.milliseconds
                                              ? "taxUpcoming"
                                              : "taxArchive")} · ${dates.display(r.from)} → ${r.until == null ? "…" : dates.display(r.until!)}',
                                        ),
                                      if (r.source.isNotEmpty) Text(r.source),
                                      if (r.id != 'outside')
                                        Wrap(
                                          children: [
                                            IconButton(
                                              tooltip: t('edit'),
                                              onPressed: () => edit(r),
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                              ),
                                            ),
                                            if (r.until == null)
                                              IconButton(
                                                tooltip: t('taxSchedule'),
                                                onPressed: () => edit(r, true),
                                                icon: const Icon(
                                                  Icons.schedule,
                                                ),
                                              ),
                                            IconButton(
                                              tooltip: t('taxArchive'),
                                              onPressed: () => setState(() {
                                                p.rules.removeWhere(
                                                  (x) => x.id == r.id,
                                                );
                                                if (p.admin == r.id) {
                                                  p.admin = null;
                                                }
                                                if (p.fallback == r.id) {
                                                  p.fallback = null;
                                                }
                                              }),
                                              icon: const Icon(
                                                Icons.archive_outlined,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            OutlinedButton.icon(
                              onPressed: () => edit(),
                              icon: const Icon(Icons.add),
                              label: Text(t('taxNew')),
                            ),
                            anchor(
                              'default',
                              _choice(
                                t('taxDefault'),
                                p.fallback,
                                options,
                                (v) => setState(() => p.fallback = v),
                              ),
                            ),
                            anchor(
                              'mode',
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(t('taxMode')),
                                subtitle: Text(
                                  t(
                                    p.inclusive
                                        ? 'taxInclusive'
                                        : 'taxExclusive',
                                  ),
                                ),
                                value: p.inclusive,
                                onChanged: (v) =>
                                    setState(() => p.inclusive = v),
                              ),
                            ),
                            anchor(
                              'fee',
                              _choice(
                                t('taxFee'),
                                p.admin,
                                options,
                                (v) => setState(() => p.admin = v),
                              ),
                            ),
                            anchor(
                              'adminmode',
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(t('taxAdminMode')),
                                value: p.adminInclusive,
                                onChanged: (v) =>
                                    setState(() => p.adminInclusive = v),
                              ),
                            ),
                            anchor(
                              'products',
                              OutlinedButton(
                                onPressed: () => classify(),
                                child: Text(
                                  '${t("taxProducts")} (${changes.length})',
                                ),
                              ),
                            ),
                            anchor(
                              'receipt',
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(t('taxReceipt')),
                                value: p.detailed,
                                onChanged: (v) =>
                                    setState(() => p.detailed = v),
                              ),
                            ),
                            anchor('info', Text(t('taxNotice'))),
                            const SelectableText(
                              'https://jdih.kemenkeu.go.id/dok/pmk-131-tahun-2024\nhttps://jdih.kemenkeu.go.id/dok/uu-1-tahun-2022',
                            ),
                            anchor(
                              'history',
                              TextButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => _History(service, dates),
                                  ),
                                ),
                                child: Text(t('taxHistory')),
                              ),
                            ),
                          ],
                          if (busy) const LinearProgressIndicator(),
                          FilledButton(
                            onPressed: preview,
                            child: Text(t('taxPreview')),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _RuleDialog extends StatefulWidget {
  const _RuleDialog(this.old, this.schedule, this.dates);
  final TaxSchedule dates;
  final TaxRule? old;
  final bool schedule;
  @override
  State<_RuleDialog> createState() => _RuleState();
}

class _RuleState extends State<_RuleDialog> {
  late TaxKind kind = widget.old?.kind ?? TaxKind.ppn;
  late String
  label = widget.old?.label ?? '',
  source = widget.old?.source ?? '',
  rate = widget.old == null
      ? ''
      : '${widget.old!.bps ~/ 100}.${(widget.old!.bps % 100).toString().padLeft(2, "0")}',
  factor = widget.old == null
      ? '1/1'
      : '${widget.old!.numerator}/${widget.old!.denominator}',
  from = widget.old == null || widget.schedule
      ? widget.dates.date(
          widget.schedule
              ? widget.dates.clock
                    .dayStart(
                      widget.dates.clock.today(widget.dates.zone),
                      widget.dates.zone,
                      nextDay: true,
                    )
                    .milliseconds
              : widget.dates.clock.milliseconds,
        )
      : widget.dates.date(widget.old!.from),
  until = widget.schedule || widget.old?.until == null
      ? ''
      : widget.dates.date(widget.old!.until!);
  bool error = false;
  void save() {
    try {
      final custom = kind == TaxKind.custom,
          local = kind == TaxKind.pbjt,
          ppn = kind == TaxKind.ppn || kind == TaxKind.fullPpn;
      final parts = rate.replaceAll(',', '.').split('.');
      if ((local || custom) &&
          !RegExp(r'^\d{1,3}([.,]\d{1,2})?$').hasMatch(rate)) {
        throw invalidTax;
      }
      final bps = ppn
          ? 1200
          : (local || custom)
          ? int.parse(parts.first) * 100 +
                (parts.length > 1 ? int.parse(parts.last.padRight(2, '0')) : 0)
          : 0;
      final ratio = factor.split('/');
      if (custom && ratio.length != 2) throw invalidTax;
      final r = TaxRule(
        widget.old?.id ?? const IdGenerator().next().value,
        ppn
            ? 'PPN'
            : local
            ? 'PBJT'
            : custom
            ? label.trim()
            : kind.name,
        kind,
        bps,
        numerator: kind == TaxKind.ppn
            ? 11
            : custom
            ? int.parse(ratio.first)
            : 1,
        denominator: kind == TaxKind.ppn
            ? 12
            : custom
            ? int.parse(ratio.last)
            : 1,
        source: ppn ? 'PMK 131/2024 · v1' : source.trim(),
        from: widget.dates.midnight(
          from,
          original: widget.schedule ? null : widget.old?.from,
        ),
        until: until.trim().isEmpty
            ? null
            : widget.dates.midnight(
                until,
                original: widget.schedule ? null : widget.old?.until,
              ),
      );
      r.validate();
      if (widget.schedule &&
          (r.from <= widget.old!.from ||
              r.from <= widget.dates.clock.milliseconds)) {
        throw invalidTax;
      }
      Navigator.pop(context, r);
    } on Object {
      setState(() => error = true);
    }
  }

  Widget field(String key, String initial, ValueChanged<String> change) =>
      TextFormField(
        key: ValueKey(key),
        initialValue: initial,
        onChanged: change,
        decoration: InputDecoration(
          labelText: tr(context, key),
          hintText: key == 'taxStartLocal' || key == 'taxEndLocal'
              ? 'YYYY-MM-DD'
              : null,
        ),
      );
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(tr(context, widget.schedule ? 'taxSchedule' : 'taxRules')),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _choice(
          tr(context, 'taxRules'),
          kind.name,
          {
            for (final k in TaxKind.values)
              if (k != TaxKind.outside) k.name: kindName(context, k),
          },
          (v) => setState(() => kind = TaxKind.values.byName(v!)),
        ),
        if (kind == TaxKind.custom) field('taxLabel', label, (v) => label = v),
        if (kind == TaxKind.custom || kind == TaxKind.pbjt) ...[
          field('taxRate', rate, (v) => rate = v),
          field('taxSource', source, (v) => source = v),
        ],
        if (kind == TaxKind.custom)
          field('taxFactor', factor, (v) => factor = v),
        Text(widget.dates.zone),
        if (widget.old case final old?)
          Text(
            '${widget.dates.display(old.from)} → ${old.until == null ? '…' : widget.dates.display(old.until!)}',
          ),
        field('taxStartLocal', from, (v) => from = v),
        field('taxEndLocal', until, (v) => until = v),
        if (error) Text(tr(context, 'taxInvalidLocalDate')),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, 'cancel')),
      ),
      FilledButton(onPressed: save, child: Text(tr(context, 'taxApply'))),
    ],
  );
}

class _AssignmentScreen extends StatefulWidget {
  const _AssignmentScreen(
    this.service,
    this.profile,
    this.staged,
    this.options,
    this.sku,
  );
  final TaxSettings service;
  final TaxProfile profile;
  final TaxChange staged;
  final Map<String, String> options;
  final String? sku;
  @override
  State<_AssignmentScreen> createState() => _AssignmentState();
}

typedef _TargetDetail = ({TaxAssignment explicit, TaxSelection effective});

class _AssignmentState extends State<_AssignmentScreen> {
  late String target = widget.sku == null ? 'group' : 'product';
  late final selected = <String>{?widget.sku};
  String query = '', rule = ':keep', mode = ':keep';
  late Future<List<TaxRow>> rows = widget.service.search(false, '');
  late Future<Map<String, _TargetDetail>> details = _details();
  Future<Map<String, _TargetDetail>> _details() =>
      widget.service.assignmentDetails(widget.profile, {
        for (final id in selected) '$target:$id',
      }, widget.staged);
  void search([String after = '']) => setState(
    () =>
        rows = widget.service.search(target == 'category', query, after: after),
  );
  String t(String key) => tr(context, key);
  String ruleName(String? id) => id == null
      ? t('taxInherit')
      : widget.options[id] ?? t('taxUnavailableRule');
  String modeName(bool? value) =>
      value == null ? t('taxInherit') : priceMode(context, value);

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: FutureBuilder<Map<String, _TargetDetail>>(
      future: details,
      builder: (context, state) {
        final current = state.connectionState == ConnectionState.done
            ? state.data
            : null;
        final explicitRules = current?.values
            .map((d) => d.explicit.rule)
            .toSet();
        final explicitModes = current?.values
            .map((d) => d.explicit.inclusive)
            .toSet();
        final effective = current?.values.map((d) => d.effective).singleOrNull;
        return Scaffold(
          appBar: AppBar(title: Text(t('taxProducts'))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _choice(
                  t('taxOrigin'),
                  target,
                  {
                    'product': t('taxOverride'),
                    'group': t('taxProductGroup'),
                    if (widget.sku == null) 'category': t('taxCategory'),
                  },
                  (value) {
                    setState(() {
                      target = value!;
                      if (widget.sku == null) selected.clear();
                      rule = mode = ':keep';
                      details = _details();
                    });
                    search();
                  },
                ),
                if (state.hasError)
                  TextButton(
                    onPressed: () => setState(() => details = _details()),
                    child: Text(t('taxReviewRequired')),
                  ),
                if (current != null && current.isNotEmpty) ...[
                  Text(
                    '${t("taxExplicitRule")} · ${explicitRules!.length == 1 ? ruleName(explicitRules.single) : t("taxVaried")}',
                  ),
                  Text(
                    '${t("taxExplicitMode")} · ${explicitModes!.length == 1 ? modeName(explicitModes.single) : t("taxVaried")}',
                  ),
                ],
                if (effective != null) ...[
                  Text(
                    '${t("taxProposedRule")} · ${ruleName(effective.rule)} · ${taxOriginLabel(context, effective.ruleOrigin)}',
                  ),
                  Text(
                    '${t("taxProposedMode")} · ${modeName(effective.inclusive)} · ${taxOriginLabel(context, effective.modeOrigin)}',
                  ),
                ],
                _choice(t('taxRules'), rule, {
                  ':keep': t('taxKeep'),
                  '': t('taxInherit'),
                  ...widget.options,
                }, (v) => setState(() => rule = v!)),
                _choice(t('taxMode'), mode, {
                  ':keep': t('taxKeep'),
                  '': t('taxInherit'),
                  '1': t('taxInclusive'),
                  '0': t('taxExclusive'),
                }, (v) => setState(() => mode = v!)),
                if (widget.sku == null) ...[
                  ManagedTextField(
                    decoration: InputDecoration(
                      labelText: t('taxSearch'),
                      suffixIcon: IconButton(
                        onPressed: () => search(),
                        icon: const Icon(Icons.search),
                      ),
                    ),
                    onChanged: (v) => query = v,
                    onSubmitted: (_) => search(),
                  ),
                  Text(t('taxBulk')),
                  FutureBuilder<List<TaxRow>>(
                    future: rows,
                    builder: (context, s) {
                      if (s.hasError) return Text(t('taxReviewRequired'));
                      if (s.connectionState != ConnectionState.done) {
                        return const LinearProgressIndicator();
                      }
                      final list = s.data!;
                      return Column(
                        children: [
                          if (list.isEmpty) Text(t('taxNoData')),
                          for (final row in list)
                            CheckboxListTile(
                              title: Text(row['name'] as String),
                              value: selected.contains(row['id']),
                              onChanged: (checked) => setState(() {
                                if (checked == true) {
                                  selected.add(row['id'] as String);
                                } else {
                                  selected.remove(row['id']);
                                }
                                details = _details();
                              }),
                            ),
                          if (list.length == 30)
                            TextButton(
                              onPressed: () =>
                                  search(list.last['id'] as String),
                              child: Text(t('taxNext')),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton(
                onPressed:
                    current == null ||
                        current.isEmpty ||
                        (rule == ':keep' && mode == ':keep')
                    ? null
                    : () {
                        final patch = TaxAssignmentEdit(
                          replaceRule: rule != ':keep',
                          rule: rule.isEmpty ? null : rule,
                          replaceMode: mode != ':keep',
                          inclusive: mode.isEmpty ? null : mode == '1',
                        );
                        final changes = <String, TaxAssignment>{};
                        for (final entry in current.entries) {
                          final next = patch.apply(entry.value.explicit);
                          if (next != entry.value.explicit) {
                            changes[entry.key] = next;
                          }
                        }
                        Navigator.pop<TaxChange>(context, changes);
                      },
                child: Text('${t("taxApply")} (${selected.length})'),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _History extends StatefulWidget {
  const _History(this.service, this.dates);
  final TaxSchedule dates;
  final TaxSettings service;
  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  late Future<List<TaxRow>> page = widget.service.history();
  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'taxHistory'))),
      body: FutureBuilder<List<TaxRow>>(
        future: page,
        builder: (context, s) {
          if (s.hasError) return Text(tr(context, 'taxReviewRequired'));
          if (!s.hasData) return const LinearProgressIndicator();
          return ListView(
            children: [
              if (s.data!.isEmpty) Text(tr(context, 'taxNoData')),
              for (final row in s.data!)
                Builder(
                  builder: (context) {
                    final p = TaxProfile.read(
                      row['revision'] as int,
                      row['definition'] as String,
                    );
                    return ExpansionTile(
                      title: Text(
                        '#${p.revision} · ${widget.dates.display(row["created_at"] as int)}',
                      ),
                      subtitle: Text(
                        '${p.pkp.name} · ${tr(context, p.enabled ? "taxEnabled" : "taxDisabled")}',
                      ),
                      children: [
                        for (final rule in p.rules)
                          ListTile(
                            title: Text(ruleText(context, rule)),
                            subtitle: Text(
                              '${widget.dates.display(rule.from)} → ${rule.until == null ? '…' : widget.dates.display(rule.until!)}\n${rule.source}',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              if (s.data!.length == 20)
                TextButton(
                  onPressed: () => setState(
                    () => page = widget.service.history(
                      before: s.data!.last['revision'] as int,
                    ),
                  ),
                  child: Text(tr(context, 'taxNext')),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class ProductTaxTile extends StatefulWidget {
  const ProductTaxTile(this.id, {super.key});
  final String id;
  @override
  State<ProductTaxTile> createState() => _ProductTaxState();
}

class _ProductTaxState extends State<ProductTaxTile> {
  late final app = context.read<AppServices>();
  late Future<TaxPart?> current = TaxSettings(
    app.paymentSettings,
  ).product(widget.id);
  @override
  Widget build(BuildContext context) {
    if (app.database.schemaVersion < 72 ||
        app.management.role != ManagementRole.owner) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<TaxPart?>(
      future: current,
      builder: (context, s) {
        final p = s.data;
        if (p == null && !s.hasError) return const SizedBox.shrink();
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr(context, 'taxTitle')),
          subtitle: Text(
            p == null
                ? tr(context, 'taxReviewRequired')
                : '${ruleText(context, p.rule)} · ${taxOriginLabel(context, p.origin)}\n${priceMode(context, p.inclusive)} · ${taxOriginLabel(context, p.modeOrigin)}',
          ),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => TaxSettingsScreen(product: widget.id),
              ),
            );
            if (mounted) {
              setState(
                () => current = TaxSettings(
                  app.paymentSettings,
                ).product(widget.id),
              );
            }
          },
        );
      },
    );
  }
}
