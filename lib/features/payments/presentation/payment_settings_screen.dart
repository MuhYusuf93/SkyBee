import '../../settings/presentation/settings_focus.dart';
import '../../../core/money/money_codec.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/money/money_field.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../l10n/localization.dart';
import '../../inventory/domain/inventory_models.dart';
import '../../inventory/presentation/receipt_product_picker.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../reports/presentation/report_master_picker.dart';
import '../../settings/presentation/language_button.dart';
import '../../settings/presentation/qris_settings_screen.dart';
import '../application/payment_store.dart';
import '../domain/payment_rules.dart';

String paymentLabel(BuildContext context, PaymentInstrument method) =>
    method.builtIn ? tr(context, 'm513${method.kind.name}') : method.name;

IconData paymentIcon(PaymentInstrument method) => switch (method.icon) {
  'bank' => Icons.account_balance_outlined,
  'card' => Icons.credit_card,
  'wallet' => Icons.account_balance_wallet_outlined,
  'qr' => Icons.qr_code,
  _ =>
    method.kind == PaymentKind.cash ? Icons.payments_outlined : Icons.payment,
};

typedef _MethodSettings = ({
  List<PaymentInstrument> methods,
  bool custom,
  bool fees,
  int revision,
  CurrencyPolicy currency,
});

class PaymentSettingsScreen extends StatefulWidget {
  const PaymentSettingsScreen({super.key});

  @override
  State<PaymentSettingsScreen> createState() => _PaymentSettingsScreenState();
}

class _PaymentSettingsScreenState extends State<PaymentSettingsScreen> {
  late final settings = context.read<AppServices>().paymentSettings;
  late Future<_MethodSettings> data = settings.readMethods();
  bool busy = false;
  String? error;

  Future<void> update(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) error = safeError(e);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          data = settings.readMethods();
        });
      }
    }
  }

  Future<void> edit(_MethodSettings model, PaymentInstrument? method) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _MethodEditor(
          method: method,
          currency: model.currency,
          fees: model.fees,
        ),
      ),
    );
    if (!mounted) return;
    final refreshed = settings.readMethods();
    setState(() {
      data = refreshed;
    });
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'm513Methods')),
        actions: const [LanguageButton()],
      ),
      body: FutureBuilder(
        future: data,
        builder: (context, result) {
          if (result.hasError) {
            return Center(child: Text(tr(context, safeError(result.error!))));
          }
          final model = result.data;
          if (model == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (busy) const LinearProgressIndicator(),
              if (error != null) Text(tr(context, error!)),
              SwitchListTile(
                title: Text(tr(context, 'm513Custom')),
                value: model.custom,
                onChanged: busy
                    ? null
                    : (value) => update(
                        () => settings.saveCapabilities(
                          custom: value,
                          revision: model.revision,
                        ),
                      ),
              ),
              SwitchListTile(
                title: Text(tr(context, 'm513Fees')),
                value: model.fees,
                onChanged: busy
                    ? null
                    : (value) => update(
                        () => settings.saveCapabilities(
                          fees: value,
                          revision: model.revision,
                        ),
                      ),
              ),
              for (final method in model.methods)
                ListTile(
                  leading: Icon(paymentIcon(method)),
                  title: Text(paymentLabel(context, method)),
                  subtitle: !method.active || !method.builtIn && !model.custom
                      ? Text(tr(context, 'm513Inactive'))
                      : method.builtIn
                      ? null
                      : Text(tr(context, 'm513${method.kind.name}')),
                  onTap:
                      busy ||
                          method.kind == PaymentKind.cash ||
                          !model.custom && !method.builtIn
                      ? null
                      : () => edit(model, method),
                ),
              FilledButton(
                onPressed: model.custom && !busy
                    ? () => edit(model, null)
                    : null,
                child: Text(tr(context, 'm513New')),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _MethodEditor extends StatefulWidget {
  const _MethodEditor({
    this.method,
    required this.currency,
    required this.fees,
  });
  final PaymentInstrument? method;
  final CurrencyPolicy currency;
  final bool fees;

  @override
  State<_MethodEditor> createState() => _MethodEditorState();
}

class _MethodEditorState extends State<_MethodEditor> {
  late final generation = context.read<AppServices>().database.generation;
  late final name = TextEditingController(text: widget.method?.name);
  late final order = TextEditingController(
    text: (widget.method?.order ?? 2).toString(),
  );
  late final destination = TextEditingController(
    text: widget.method?.destination,
  );
  late final notes = TextEditingController(text: widget.method?.notes);
  late PaymentKind kind = widget.method?.kind ?? PaymentKind.transfer;
  late String icon = widget.method?.icon ?? 'default';
  late bool active = widget.method?.active ?? true;
  late ProcessingRule? rule = widget.method?.rule;
  bool busy = false, dirty = false;
  String? error;

  @override
  void initState() {
    super.initState();
    generation;
  }

  @override
  void dispose() {
    for (final controller in [name, order, destination, notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> editRule() async {
    final selected = await Navigator.of(context).push<({ProcessingRule? rule})>(
      MaterialPageRoute(
        builder: (_) => _ProcessingEditor(widget.currency, kind, rule),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        rule = selected.rule;
        dirty = true;
      });
    }
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await context.read<AppServices>().paymentSettings.saveMethod(
        PaymentInstrument(
          id: widget.method?.id ?? '',
          name: name.text.trim(),
          kind: kind,
          icon: icon,
          active: active,
          order: int.tryParse(order.text) ?? -1,
          destination: destination.text.trim(),
          notes: notes.text.trim(),
          rule: rule,
          revision: widget.method?.revision ?? 0,
        ),
        generation: generation,
      );
      if (!mounted) return;
      setState(() {
        busy = false;
        dirty = false;
      });
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = safeError(e);
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.method;
    final builtIn = original?.builtIn ?? false;
    return ManagementGate(
      child: FormExitGuard(
        dirty: dirty,
        busy: busy,
        dirtyCheck: () => dirty,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              original == null
                  ? tr(context, 'm513New')
                  : paymentLabel(context, original),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ManagedTextField(
                  controller: name,
                  enabled: !builtIn && !busy,
                  maxLength: 64,
                  decoration: InputDecoration(labelText: tr(context, 'name')),
                  onChanged: (_) => setState(() => dirty = true),
                ),
                DropdownButtonFormField<PaymentKind>(
                  initialValue: kind,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'm513Kind'),
                  ),
                  items: [
                    for (final value in PaymentKind.values.where(
                      (kind) => kind != PaymentKind.cash,
                    ))
                      DropdownMenuItem(
                        value: value,
                        child: Text(tr(context, 'm513${value.name}')),
                      ),
                  ],
                  onChanged: original != null || busy
                      ? null
                      : (value) => setState(() {
                          kind = value!;
                          dirty = true;
                          if (kind != PaymentKind.qris &&
                              rule?.template != null) {
                            rule = null;
                          }
                        }),
                ),
                DropdownButtonFormField<String>(
                  initialValue: icon,
                  decoration: InputDecoration(
                    labelText: tr(context, 'm513Icon'),
                  ),
                  items: [
                    for (final value in PaymentInstrument.icons)
                      DropdownMenuItem(
                        value: value,
                        child: Icon(
                          paymentIcon(
                            PaymentInstrument(
                              id: '',
                              name: '',
                              kind: kind,
                              icon: value,
                            ),
                          ),
                        ),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => setState(() {
                          icon = value!;
                          dirty = true;
                        }),
                ),
                SwitchListTile(
                  title: Text(tr(context, 'm513Active')),
                  value: active,
                  onChanged: builtIn || busy
                      ? null
                      : (value) => setState(() {
                          active = value;
                          dirty = true;
                        }),
                ),
                for (final (controller, key, length) in [
                  (order, 'm513Order', 4),
                  (destination, 'm513Destination', 100),
                  (notes, 'm513Notes', 300),
                ])
                  ManagedTextField(
                    controller: controller,
                    enabled: !busy,
                    maxLength: length,
                    keyboardType: key == 'm513Order'
                        ? TextInputType.number
                        : TextInputType.text,
                    decoration: InputDecoration(labelText: tr(context, key)),
                    onChanged: (_) => setState(() => dirty = true),
                  ),
                if (original?.kind == PaymentKind.qris)
                  ListTile(
                    title: Text(tr(context, 'm513Image')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: busy
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  QrisSettingsScreen(methodId: original!.id),
                            ),
                          ),
                  ),
                ListTile(
                  title: Text(tr(context, 'm513Mdr')),
                  subtitle: Text(
                    tr(
                      context,
                      !widget.fees
                          ? 'm513Inactive'
                          : rule == null
                          ? 'm513Unknown'
                          : 'm513Fees',
                    ),
                  ),
                  onTap: busy || !widget.fees ? null : editRule,
                  trailing: const Icon(Icons.chevron_right),
                ),
                if (error != null) Text(tr(context, error!)),
                FilledButton(
                  onPressed: busy || !dirty ? null : save,
                  child: Text(tr(context, 'save')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

int? _optionalMinor(MoneyEditingController controller) {
  if (controller.text.trim().isEmpty) return null;
  return controller.canonicalMoney?.amountMinor ?? (throw invalidPaymentRule);
}

int _parseRate(String input) {
  final value = input.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,3}(\.\d{1,4})?$').hasMatch(value)) {
    throw invalidPaymentRule;
  }
  final parts = value.split('.');
  return int.parse(parts.first) * 10000 +
      int.parse((parts.length == 2 ? parts.last : '').padRight(4, '0'));
}

String _rateLabel(int rate) {
  final fraction = (rate % 10000)
      .toString()
      .padLeft(4, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '${rate ~/ 10000}${fraction.isEmpty ? '' : '.$fraction'}';
}

MoneyEditingController _moneyController(CurrencyPolicy currency, Money? value) {
  final codec = MoneyCodec(currency, 'en_US');
  return MoneyEditingController(
    text: value == null ? '' : codec.format(value, label: false),
  )..codec = codec;
}

class _BandFields {
  _BandFields(CurrencyPolicy currency, ProcessingBand band)
    : through = _moneyController(
        currency,
        band.through == null
            ? null
            : Money(band.through!, currency.code, currency.scale),
      ),
      fixed = _moneyController(
        currency,
        Money(band.fixed, currency.code, currency.scale),
      ),
      rate = TextEditingController(text: _rateLabel(band.rate));
  final MoneyEditingController through, fixed;
  final TextEditingController rate;

  void dispose() {
    through.dispose();
    fixed.dispose();
    rate.dispose();
  }
}

class _ProcessingEditor extends StatefulWidget {
  const _ProcessingEditor(this.currency, this.kind, this.initial);
  final CurrencyPolicy currency;
  final PaymentKind kind;
  final ProcessingRule? initial;

  @override
  State<_ProcessingEditor> createState() => _ProcessingEditorState();
}

class _ProcessingEditorState extends State<_ProcessingEditor> {
  late List<_BandFields> bands = [
    for (final band in widget.initial?.bands ?? const [ProcessingBand()])
      _BandFields(widget.currency, band),
  ];
  late bool configured = widget.initial != null;
  late String? template = widget.initial?.template;
  final simulation = MoneyEditingController();
  bool dirty = false;

  ProcessingRule? get rule => !configured
      ? null
      : ProcessingRule([
          for (final (index, fields) in bands.indexed)
            ProcessingBand(
              through: index == bands.length - 1
                  ? null
                  : fields.through.canonicalMoney?.amountMinor ??
                        (throw invalidPaymentRule),
              rate: _parseRate(fields.rate.text),
              fixed: _optionalMinor(fields.fixed) ?? 0,
            ),
        ], template: template);

  void changed() => setState(() {
    template = null;
    dirty = true;
  });

  void useTemplate(bool micro) => setState(() {
    final selected = ProcessingRule.qrisTemplate(micro: micro);
    for (final fields in bands) {
      fields.dispose();
    }
    bands = [
      for (final band in selected.bands) _BandFields(widget.currency, band),
    ];
    template = selected.template;
    configured = true;
    dirty = true;
  });

  @override
  void dispose() {
    for (final fields in bands) {
      fields.dispose();
    }
    simulation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ProcessingRule? validRule;
    int? estimate;
    String? error;
    try {
      validRule = rule;
      final amount = simulation.canonicalMoney;
      if (amount != null && amount.amountMinor > 0) {
        estimate = rule?.estimate(amount);
      }
    } on AppError catch (e) {
      error = e.message;
    }
    return ManagementGate(
      child: FormExitGuard(
        dirty: dirty,
        busy: false,
        dirtyCheck: () => dirty,
        child: Scaffold(
          appBar: AppBar(title: Text(tr(context, 'm513Mdr'))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(tr(context, 'm513MerchantHelp')),
                SwitchListTile(
                  title: Text(
                    tr(context, configured ? 'm513Fees' : 'm513Unknown'),
                  ),
                  value: configured,
                  onChanged: (value) => setState(() {
                    configured = value;
                    dirty = true;
                  }),
                ),
                if (widget.kind == PaymentKind.qris &&
                    widget.currency.code == 'IDR') ...[
                  Text(tr(context, 'm513Templates')),
                  for (final micro in [true, false])
                    OutlinedButton(
                      onPressed: () => useTemplate(micro),
                      child: Text(
                        tr(
                          context,
                          micro ? 'm513TemplateMicro' : 'm513TemplateRegular',
                        ),
                      ),
                    ),
                ],
                if (configured) ...[
                  if (template != null)
                    Text(
                      tr(
                        context,
                        template!.endsWith('umi')
                            ? 'm513TemplateMicro'
                            : 'm513TemplateRegular',
                      ),
                    ),
                  for (final (index, fields) in bands.indexed)
                    Card(
                      key: ObjectKey(fields),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            if (index < bands.length - 1)
                              Row(
                                children: [
                                  Expanded(
                                    child: MoneyField(
                                      controller: fields.through,
                                      currency: widget.currency,
                                      label: tr(context, 'm513Through'),
                                      onChanged: (_) => changed(),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: tr(context, 'm513RemovePayment'),
                                    onPressed: () {
                                      setState(() => bands.removeAt(index));
                                      WidgetsBinding.instance
                                          .addPostFrameCallback(
                                            (_) => fields.dispose(),
                                          );
                                      changed();
                                    },
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                ],
                              )
                            else if (bands.length > 1)
                              Text(tr(context, 'm513FinalBand')),
                            ManagedTextField(
                              controller: fields.rate,
                              decoration: InputDecoration(
                                labelText: tr(context, 'm513Rate'),
                              ),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              onChanged: (_) => changed(),
                            ),
                            MoneyField(
                              controller: fields.fixed,
                              currency: widget.currency,
                              label: tr(context, 'm513Fixed'),
                              onChanged: (_) => changed(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (bands.length < 20)
                    OutlinedButton(
                      onPressed: () {
                        bands.insert(
                          bands.length - 1,
                          _BandFields(widget.currency, const ProcessingBand()),
                        );
                        changed();
                      },
                      child: Text(tr(context, 'm513Bands')),
                    ),
                  MoneyField(
                    controller: simulation,
                    currency: widget.currency,
                    label: tr(context, 'm513Simulate'),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (estimate != null)
                    Text(
                      "${tr(context, 'm513Mdr')} ${moneyLabel(context, estimate, currency: widget.currency)}\n"
                      "${tr(context, 'm513Net')} ${moneyLabel(context, simulation.canonicalMoney!.amountMinor - estimate, currency: widget.currency)}",
                    ),
                ],
                if (error != null) Text(tr(context, error)),
                FilledButton(
                  onPressed: error != null
                      ? null
                      : () {
                          setState(() => dirty = false);
                          Navigator.pop(context, (rule: validRule));
                        },
                  child: Text(tr(context, 'save')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdministrationSettingsScreen extends StatefulWidget {
  const AdministrationSettingsScreen({super.key});

  @override
  State<AdministrationSettingsScreen> createState() =>
      _AdministrationSettingsScreenState();
}

class _AdministrationSettingsScreenState
    extends State<AdministrationSettingsScreen> {
  late final generation = context.read<AppServices>().database.generation;
  late final PaymentSettings settings = context
      .read<AppServices>()
      .paymentSettings;
  final label = TextEditingController();
  final rate = TextEditingController(text: '0');
  late MoneyEditingController fixed, minimum, maximum;
  final basis = MoneyEditingController();
  CurrencyPolicy? currency;
  final products = <String, String>{}, categories = <String, String>{};
  int revision = 0;
  bool enabled = false,
      percent = false,
      selected = false,
      dirty = false,
      busy = true;
  String? error;

  @override
  void initState() {
    super.initState();
    generation;
    load();
  }

  Future<void> load() async {
    try {
      final state = await settings.readAdmin();
      final scopes = await settings.scopeLabels(state.rule);
      if (!mounted) return;
      final original = state.rule;
      final policy = state.currency;
      Money? value(int? amount) =>
          amount == null ? null : Money(amount, policy.code, policy.scale);
      setState(() {
        currency = policy;
        revision = original?.revision ?? 0;
        enabled =
            original?.enabled == true && original?.currency.code == policy.code;
        label.text = original?.label ?? tr(context, 'm513Admin');
        rate.text = _rateLabel(original?.rate ?? 0);
        percent = (original?.rate ?? 0) != 0;
        fixed = _moneyController(policy, value(original?.fixed));
        minimum = _moneyController(policy, value(original?.minimum));
        maximum = _moneyController(policy, value(original?.maximum));
        selected = original?.scope == AdminScope.selected;
        products.addAll(scopes.products);
        categories.addAll(scopes.categories);
        busy = false;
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

  @override
  void dispose() {
    label.dispose();
    rate.dispose();
    basis.dispose();
    if (currency != null) {
      fixed.dispose();
      minimum.dispose();
      maximum.dispose();
    }
    super.dispose();
  }

  AdminRule rule() => AdminRule(
    revision: revision,
    enabled: enabled,
    label: label.text.trim(),
    currency: currency!,
    fixed: percent ? 0 : _optionalMinor(fixed) ?? 0,
    rate: percent ? _parseRate(rate.text) : 0,
    minimum: _optionalMinor(minimum) ?? 0,
    maximum: _optionalMinor(maximum),
    scope: selected ? AdminScope.selected : AdminScope.all,
    products: products.keys.toSet(),
    categories: categories.keys.toSet(),
  );

  void changed() => setState(() => dirty = true);

  Future<void> pick(bool category) async {
    final navigator = Navigator.of(context);
    if (category) {
      final record = await navigator.push<MasterRecord>(
        MaterialPageRoute(
          builder: (_) => const ReportMasterPicker(kind: MasterKind.category),
        ),
      );
      if (record != null && mounted) {
        setState(() {
          categories[record.id.value] = record.name;
          dirty = true;
        });
      }
    } else {
      final product = await navigator.push<ReceiptProductSelection>(
        MaterialPageRoute(
          builder: (_) => const ReceiptProductPicker(chooseOnly: true),
        ),
      );
      if (product == null || !mounted) return;
      final name = await settings.productLabel(product.product.value);
      if (mounted) {
        setState(() {
          products[product.product.value] = name;
          dirty = true;
        });
      }
    }
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await settings.saveAdmin(rule(), generation: generation);
      if (!mounted) return;
      setState(() {
        busy = false;
        dirty = false;
      });
      Navigator.pop(context);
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
  Widget build(BuildContext context) {
    final focus = SettingsFocus.of(context);
    final missingRule = switch (focus) {
      'payments.admin.fixed' when percent => 'settingsAdminNeedsFixed',
      'payments.admin.rate' when !percent => 'settingsAdminNeedsPercent',
      _ => null,
    };
    final policy = currency;
    AdminCharge? charge;
    if (basis.canonicalMoney case final Money eligible when policy != null) {
      try {
        charge = rule().charge({'preview': eligible.amountMinor});
      } on AppError {
        // Save reports invalid inputs consistently with the service.
      }
    }
    return ManagementGate(
      child: FormExitGuard(
        dirty: dirty,
        busy: busy,
        dirtyCheck: () => dirty,
        child: Scaffold(
          appBar: AppBar(
            title: Text(tr(context, 'm513Admin')),
            actions: const [LanguageButton()],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(tr(context, 'm513AdminHelp')),
                if (busy) const LinearProgressIndicator(),
                if (error != null) Text(tr(context, error!)),
                if (policy == null && !busy)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        error = null;
                        busy = true;
                      });
                      load();
                    },
                    child: Text(tr(context, 'tryAgain')),
                  ),
                if (policy != null) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwitchListTile(
                        title: Text(
                          tr(context, enabled ? 'm513Active' : 'm513Inactive'),
                        ),
                        value: enabled,
                        onChanged: busy
                            ? null
                            : (value) {
                                enabled = value;
                                changed();
                              },
                      ),
                      SettingsAnchor(
                        id: 'payments.admin.label',
                        child: ManagedTextField(
                          controller: label,
                          maxLength: 64,
                          enabled: !busy,
                          decoration: InputDecoration(
                            labelText: tr(context, 'm513AdminLabel'),
                          ),
                          onChanged: (_) => changed(),
                        ),
                      ),
                      SettingsAnchor(
                        id: missingRule == null
                            ? 'payments.admin.rule'
                            : focus!,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (missingRule != null)
                              Text(tr(context, missingRule)),
                            DropdownButtonFormField<bool>(
                              initialValue: percent,
                              decoration: InputDecoration(
                                labelText: tr(context, 'settingsAdminType'),
                              ),
                              isExpanded: true,
                              items: [
                                DropdownMenuItem(
                                  value: false,
                                  child: Text(tr(context, 'm513Fixed')),
                                ),
                                DropdownMenuItem(
                                  value: true,
                                  child: Text(tr(context, 'm513Percent')),
                                ),
                              ],
                              onChanged: busy
                                  ? null
                                  : (value) {
                                      percent = value!;
                                      changed();
                                    },
                            ),
                          ],
                        ),
                      ),
                      if (percent)
                        SettingsAnchor(
                          id: 'payments.admin.rate',
                          child: ManagedTextField(
                            controller: rate,
                            enabled: !busy,
                            decoration: InputDecoration(
                              labelText: tr(context, 'm513Rate'),
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => changed(),
                          ),
                        )
                      else
                        SettingsAnchor(
                          id: 'payments.admin.fixed',
                          child: MoneyField(
                            controller: fixed,
                            currency: policy,
                            enabled: !busy,
                            label: tr(context, 'm513Fixed'),
                            onChanged: (_) => changed(),
                          ),
                        ),
                      SettingsAnchor(
                        id: 'payments.admin.minimum',
                        child: MoneyField(
                          controller: minimum,
                          currency: policy,
                          enabled: !busy,
                          label: tr(context, 'm513Minimum'),
                          onChanged: (_) => changed(),
                        ),
                      ),
                      SettingsAnchor(
                        id: 'payments.admin.maximum',
                        child: MoneyField(
                          controller: maximum,
                          currency: policy,
                          enabled: !busy,
                          label: tr(context, 'm513Maximum'),
                          onChanged: (_) => changed(),
                        ),
                      ),
                      SettingsAnchor(
                        id: 'payments.admin.scope',
                        child: DropdownButtonFormField<bool>(
                          initialValue: selected,
                          decoration: InputDecoration(
                            labelText: tr(context, 'settingsAdminScope'),
                          ),
                          isExpanded: true,
                          items: [
                            DropdownMenuItem(
                              value: false,
                              child: Text(
                                tr(context, 'm513All'),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: true,
                              child: Text(
                                tr(context, 'm513Selected'),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: busy
                              ? null
                              : (value) {
                                  selected = value!;
                                  changed();
                                },
                        ),
                      ),
                    ],
                  ),
                  if (selected) ...[
                    for (final list in [products, categories])
                      for (final entry in list.entries)
                        ListTile(
                          title: Text(entry.value),
                          trailing: IconButton(
                            tooltip: tr(context, 'm513RemovePayment'),
                            onPressed: busy
                                ? null
                                : () {
                                    list.remove(entry.key);
                                    changed();
                                  },
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                        ),
                    OutlinedButton(
                      onPressed: busy ? null : () => pick(false),
                      child: Text(tr(context, 'm513ChooseProduct')),
                    ),
                    OutlinedButton(
                      onPressed: busy ? null : () => pick(true),
                      child: Text(tr(context, 'selectCategory')),
                    ),
                  ],
                  MoneyField(
                    controller: basis,
                    currency: policy,
                    label: tr(context, 'm513Basis'),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (basis.canonicalMoney case final amount?) ...[
                    Text(
                      '${label.text} ${moneyLabel(context, charge?.amount ?? 0, currency: policy)}',
                    ),
                    Text(
                      "${tr(context, 'total')} ${moneyLabel(context, amount.amountMinor + (charge?.amount ?? 0), currency: policy)}",
                    ),
                  ],
                  FilledButton(
                    onPressed: busy || !dirty ? null : save,
                    child: Text(tr(context, 'save')),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
