import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/presentation/form_exit_guard.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/value_types.dart';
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
String dateText(int n) => DateTime.fromMillisecondsSinceEpoch(
  n,
  isUtc: true,
).toIso8601String().substring(0, 10);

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
      if (!mounted) return;
      setState(() {
        profile = p;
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
                Text(t('taxMinor')),
                for (final s in v.examples)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(s),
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
                onPressed: () => Navigator.pop(c, true),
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

  Map<String, String> get options => {
    for (final r in profile!.rules) r.id: ruleText(context, r),
  };
  Future<void> classify([String? sku]) async {
    final p = profile!;
    final result = await Navigator.of(context).push<TaxChange>(
      MaterialPageRoute(
        builder: (_) => _AssignmentScreen(service, options, sku),
      ),
    );
    if (mounted && result != null && profile == p) {
      setState(() => changes.addAll(result));
    }
  }

  Future<void> edit([TaxRule? old, bool schedule = false]) async {
    final r = await showManagedDialog<TaxRule>(
      context: context,
      builder: (_) => ProtectedDialog(child: _RuleDialog(old, schedule)),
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
                        ? TextButton(onPressed: load, child: Text(t('retry')))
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
                                onChanged: (v) => setState(() => p.enabled = v),
                              ),
                            ),
                          ),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ruleText(context, r)),
                                    if (r.from != 0 || r.until != null)
                                      Text(
                                        'UTC  ${dateText(r.from)} → ${r.until == null ? "…" : dateText(r.until!)}',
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
                                              icon: const Icon(Icons.schedule),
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
                                  p.inclusive ? 'taxInclusive' : 'taxExclusive',
                                ),
                              ),
                              value: p.inclusive,
                              onChanged: (v) => setState(() => p.inclusive = v),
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
                              onChanged: (v) => setState(() => p.detailed = v),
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
                                  builder: (_) => _History(service),
                                ),
                              ),
                              child: Text(t('taxHistory')),
                            ),
                          ),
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
  const _RuleDialog(this.old, this.schedule);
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
      ? dateText(DateTime.now().millisecondsSinceEpoch)
      : dateText(widget.old!.from),
  until = widget.old?.until == null ? '' : dateText(widget.old!.until!);
  bool error = false;
  int day(String text) {
    final d = DateTime.parse('${text.trim()}T00:00:00Z').millisecondsSinceEpoch;
    if (dateText(d) != text.trim()) throw invalidTax;
    return d;
  }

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
        from: day(from),
        until: until.trim().isEmpty ? null : day(until),
      );
      r.validate();
      if (widget.schedule &&
          (r.from <= widget.old!.from ||
              r.from <= DateTime.now().millisecondsSinceEpoch)) {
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
          hintText: key == 'taxFrom' || key == 'taxUntil' ? 'YYYY-MM-DD' : null,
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
        field('taxFrom', from, (v) => from = v),
        field('taxUntil', until, (v) => until = v),
        if (error) Text(tr(context, 'taxReviewRequired')),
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
  const _AssignmentScreen(this.service, this.options, this.sku);
  final TaxSettings service;
  final Map<String, String> options;
  final String? sku;
  @override
  State<_AssignmentScreen> createState() => _AssignmentState();
}

class _AssignmentState extends State<_AssignmentScreen> {
  late String target = widget.sku == null ? 'group' : 'product';
  late final selected = <String>{?widget.sku};
  String query = '', rule = '', mode = '';
  late Future<List<TaxRow>> rows = widget.service.search(false, '');
  void search([String after = '']) => setState(
    () =>
        rows = widget.service.search(target == 'category', query, after: after),
  );
  @override
  Widget build(BuildContext context) {
    String t(String k) => tr(context, k);
    return ManagementGate(
      child: Scaffold(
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
                (v) {
                  target = v!;
                  if (widget.sku == null) selected.clear();
                  search();
                },
              ),
              _choice(t('taxRules'), rule, {
                '': t('taxInherit'),
                ...widget.options,
              }, (v) => setState(() => rule = v!)),
              _choice(t('taxMode'), mode, {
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
                        for (final r in list)
                          CheckboxListTile(
                            title: Text(r['name'] as String),
                            value: selected.contains(r['id']),
                            onChanged: (v) => setState(() {
                              if (v!) {
                                selected.add(r['id'] as String);
                              } else {
                                selected.remove(r['id']);
                              }
                            }),
                          ),
                        if (list.length == 30)
                          TextButton(
                            onPressed: () => search(list.last['id'] as String),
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
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop<TaxChange>(context, {
                      for (final sku in selected)
                        '$target:$sku': (
                          rule: rule.isEmpty ? null : rule,
                          inclusive: mode.isEmpty ? null : mode == '1',
                        ),
                    }),
              child: Text('${t("taxApply")} (${selected.length})'),
            ),
          ),
        ),
      ),
    );
  }
}

class _History extends StatefulWidget {
  const _History(this.service);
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
                        '#${p.revision} · ${dateText(row["created_at"] as int)} UTC',
                      ),
                      subtitle: Text(
                        '${p.pkp.name} · ${tr(context, p.enabled ? "taxEnabled" : "taxDisabled")}',
                      ),
                      children: [
                        for (final rule in p.rules)
                          ListTile(
                            title: Text(ruleText(context, rule)),
                            subtitle: Text(rule.source),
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
        final origin = switch (p?.origin.split(':').first) {
          'product' => 'taxOverride',
          'group' => 'taxProductGroup',
          'category' => 'taxCategory',
          _ => 'taxDefault',
        };
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr(context, 'taxTitle')),
          subtitle: Text(
            p == null
                ? tr(context, 'taxReviewRequired')
                : '${tr(context, origin)} · ${ruleText(context, p.rule)} · ${tr(context, p.inclusive ? "taxInclusive" : "taxExclusive")}',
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
