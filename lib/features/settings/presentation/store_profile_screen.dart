import '../../../data/database/manual_finance_schema.dart';
import '../../../data/database/employee_schema.dart';
import '../../../data/database/attendance_schema.dart';
import '../../../data/database/payroll_schema.dart';
import '../../../data/database/payroll_finance_schema.dart';
import '../../attendance/domain/work_attendance.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/settings_service.dart';
import '../domain/store_profile.dart';
import '../domain/expiry_preferences.dart';
import '../../../data/database/schema.dart';
import '../../pricing/domain/adaptive_pricing_features.dart';
import 'store_profile_simulation.dart';
import 'store_mode_comparison.dart';
import '../domain/settings_registry.dart';
import 'settings_focus.dart';

String profileTitle(BuildContext context, StoreProfileTemplate template) =>
    tr(context, switch (template) {
      StoreProfileTemplate.simple => 'storeProfileSimple',
      StoreProfileTemplate.growing => 'storeProfileGrowing',
      StoreProfileTemplate.advanced => 'storeProfileAdvanced',
      StoreProfileTemplate.custom => 'storeProfileCustom',
    });

String identityTitle(BuildContext context, MemberIdentityMode identity) =>
    tr(context, switch (identity) {
      MemberIdentityMode.legacyPhone => 'storeProfileLegacyPhone',
      MemberIdentityMode.uniqueName => 'storeProfileUniqueName',
      MemberIdentityMode.requiredPhone => 'storeProfileRequiredPhone',
    });

typedef ProfileToggle = (String, bool, StoreProfileValues Function(bool));

List<ProfileToggle> profileControls(
  StoreProfileValues config, {
  bool employees = true,
  bool attendance = false,
  bool payroll = false,
  bool payrollFinance = false,
}) {
  String optionTitle(StoreProfileFeature feature) => switch (feature) {
    StoreProfileFeature.categories => 'categories',
    StoreProfileFeature.suppliers => 'suppliers',
    StoreProfileFeature.singleSize => 'storeProfileSingleSize',
    StoreProfileFeature.purchaseCost => 'storeProfilePurchasing',
    StoreProfileFeature.initialStock => 'initialStock',
    StoreProfileFeature.promotions => 'm52Promo',
    StoreProfileFeature.shelves => 'm56ShelfTab',
    StoreProfileFeature.cashAudit => 'storeProfileCashAudit',
    StoreProfileFeature.advancedStocktake => 'm53Stocktakes',
    StoreProfileFeature.supplierFinance => 'storeProfileSupplierFinance',
  };
  return [
    if (employees)
      (
        'employeeManagement',
        config.employees,
        (value) => config.copyWith(employees: value),
      ),
    if (payroll && config.employees)
      (
        'payrollSettings',
        config.payroll,
        (value) => config.copyWith(payroll: value),
      ),
    if (payrollFinance && config.payroll)
      (
        'payrollFinanceTitle',
        config.payrollFinance,
        (value) => config.copyWith(payrollFinance: value),
      ),
    if (payrollFinance && config.employees)
      (
        'employeeAnalyticsTitle',
        config.employeeAnalytics,
        (value) => config.copyWith(employeeAnalytics: value),
      ),
    if (attendance && config.employees)
      for (final (flag, key) in [
        (AttendanceFlags.attendance, 'attendanceTitle'),
        (AttendanceFlags.schedule, 'attendanceSchedules'),
        (AttendanceFlags.shift, 'attendanceShifts'),
        (AttendanceFlags.breaks, 'attendanceBreaks'),
        (AttendanceFlags.leave, 'attendanceLeaveRequests'),
        (AttendanceFlags.overtime, 'attendanceOvertime'),
      ])
        (
          key,
          config.attendanceFlags & flag != 0,
          (value) => config.copyWith(
            attendanceFlags: value
                ? config.attendanceFlags |
                      flag |
                      (flag == AttendanceFlags.shift
                          ? AttendanceFlags.schedule
                          : 0)
                : config.attendanceFlags &
                      ~(flag |
                          (flag == AttendanceFlags.schedule
                              ? AttendanceFlags.shift
                              : 0)),
          ),
        ),
    (
      'm54CashierFavorites',
      config.ui.favorites,
      (value) => config.copyWith(ui: config.ui.copyWith(favorites: value)),
    ),
    (
      'm572ModeCreditShortcut',
      config.ui.debts,
      (value) => config.copyWith(ui: config.ui.copyWith(debts: value)),
    ),
    (
      'm572ModeReturnsShortcut',
      config.ui.returns,
      (value) => config.copyWith(ui: config.ui.copyWith(returns: value)),
    ),
    (
      'storeProfileWholesale',
      config.wholesale,
      (value) => config.copyWith(wholesale: value),
    ),
    (
      'storeProfilePackaging',
      config.packaging,
      (value) => config.copyWith(packaging: value),
    ),
    (
      'barcodeOptional',
      config.barcode,
      (value) => config.copyWith(barcode: value),
    ),
    ('m574Tracking', config.expiry, (value) => config.copyWith(expiry: value)),
    (
      'storeProfileWarranty',
      config.warranty,
      (value) => config.copyWith(warranty: value),
    ),
    ('m581Groups', config.groups, (value) => config.copyWith(groups: value)),
    (
      'm581Variants',
      config.variants,
      (value) => config.copyWith(variants: value),
    ),
    (
      'm581MultiSize',
      config.multipleSizes,
      (value) => config.copyWith(multipleSizes: value),
    ),
    for (final feature in StoreProfileFeature.values)
      (
        optionTitle(feature),
        config.allows(feature),
        (value) {
          final updated = config.features.toSet();
          value ? updated.add(feature) : updated.remove(feature);
          return config.copyWith(
            features: updated,
            ui: config.ui.copyWith(
              requirePurchaseCost:
                  !value && feature == StoreProfileFeature.purchaseCost
                  ? false
                  : null,
              requireInitialStock:
                  !value && feature == StoreProfileFeature.initialStock
                  ? false
                  : null,
            ),
          );
        },
      ),
    (
      'm56FormPreference',
      config.ui.detailedProductForm,
      (value) =>
          config.copyWith(ui: config.ui.copyWith(detailedProductForm: value)),
    ),
    (
      'm56RequireCost',
      config.ui.requirePurchaseCost,
      (value) => config.copyWith(
        features: {
          ...config.features,
          if (value) StoreProfileFeature.purchaseCost,
        },
        ui: config.ui.copyWith(requirePurchaseCost: value),
      ),
    ),
    (
      'm56RequireStock',
      config.ui.requireInitialStock,
      (value) => config.copyWith(
        features: {
          ...config.features,
          if (value) StoreProfileFeature.initialStock,
        },
        ui: config.ui.copyWith(requireInitialStock: value),
      ),
    ),
  ];
}

class StoreProfileOptions extends StatelessWidget {
  const StoreProfileOptions({
    super.key,
    required this.values,
    required this.onChanged,
    this.section,
    this.option,
  });
  final StoreProfileValues values;
  final ValueChanged<StoreProfileValues>? onChanged;
  final SettingsTarget? section;
  final String? option;

  bool includes(String label, SettingsTarget target) {
    if (section == null) return true;
    return section == target &&
        (option == null || option == label) &&
        settingsEntries.any(
          (entry) => entry.target == target && entry.label == label,
        );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (section == null || section == SettingsTarget.memberIdentity)
        DropdownButtonFormField<MemberIdentityMode>(
          key: ValueKey(values.identity),
          initialValue: values.identity,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr(context, 'storeProfileIdentity'),
          ),
          items: [
            for (final mode in MemberIdentityMode.values)
              if (mode != MemberIdentityMode.legacyPhone ||
                  mode == values.identity)
                DropdownMenuItem(
                  value: mode,
                  child: Text(
                    identityTitle(context, mode),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
          ],
          onChanged: onChanged == null
              ? null
              : (mode) {
                  if (mode != null) onChanged!(values.copyWith(identity: mode));
                },
        ),
      if (section == SettingsTarget.employees)
        Text(tr(context, 'employeeSettingsHelp')),
      if (section == SettingsTarget.payroll)
        Text(tr(context, 'payrollSettingsHelp')),
      for (final (label, enabled, change) in profileControls(
        values,
        employees:
            context.read<AppServices>().database.schemaVersion >=
            employeeManagementVersion,
        attendance:
            context.read<AppServices>().database.schemaVersion >=
            attendanceVersion,
        payroll:
            context.read<AppServices>().database.schemaVersion >=
            payrollVersion,
        payrollFinance:
            context.read<AppServices>().database.schemaVersion >=
            payrollFinanceVersion,
      ))
        if (includes(label, SettingsTarget.catalogOptions) ||
            includes(label, SettingsTarget.priceOptions) ||
            includes(label, SettingsTarget.employees) ||
            includes(label, SettingsTarget.payroll))
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, label)),
            subtitle: label == 'm574Tracking'
                ? Text(tr(context, 'm574TrackingHelp'))
                : null,
            value: enabled,
            onChanged: onChanged == null
                ? null
                : (value) => onChanged!(change(value)),
          ),
      if ((section == null || section == SettingsTarget.priceOptions) &&
          context.read<AppServices>().database.schemaVersion >= 66) ...[
        if (option == null) const Divider(),
        if (option == null)
          Text(
            tr(context, 'm510Adaptive'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        if (option == null) Text(tr(context, 'm510ActivationHelp')),
        for (final (index, feature) in AdaptivePricingFeature.values.indexed)
          if (includes(
            adaptiveSettingLabels[index],
            SettingsTarget.priceOptions,
          ))
            SwitchListTile(
              title: Text(tr(context, adaptiveSettingLabels[index])),
              value: feature.enabled(values.adaptivePricing),
              onChanged: onChanged == null
                  ? null
                  : (enabled) {
                      onChanged!(
                        values.copyWith(
                          adaptivePricing: enabled
                              ? values.adaptivePricing | feature.bit
                              : values.adaptivePricing & ~feature.bit,
                        ),
                      );
                    },
            ),
      ],
    ],
  );
}

/// This screen stages an immutable proposal and lets the service verify a fresh
/// copy of its revision and impact after confirmation.
class StoreProfileScreen extends StatefulWidget {
  const StoreProfileScreen({
    super.key,
    this.identityShortcut = false,
    this.section,
    this.option,
    this.title,
  });
  final bool identityShortcut;
  final SettingsTarget? section;
  final String? option, title;
  @override
  State<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _StoreProfileScreenState extends State<StoreProfileScreen> {
  StoreProfile? baseline;
  StoreProfileValues? draft;
  StoreProfileTemplate? choice;
  ExpiryPreferences? expiryBaseline, expiryDraft;
  bool get _hasExpiryControls =>
      widget.section == SettingsTarget.catalogOptions &&
      (widget.option == null || widget.option == 'm574Tracking') &&
      context.read<AppServices>().database.schemaVersion >=
          Schema.expiryHandlingVersion;
  String? error;
  bool busy = false;

  bool get dirty =>
      baseline != null &&
      draft != null &&
      (choice != null ||
          (draft!.expiry && expiryDraft != expiryBaseline) ||
          !mapEquals(baseline!.values.comparison, draft!.comparison));

  Map<String, bool> _previewControls(StoreProfileValues values) => {
    for (final (label, enabled, _) in profileControls(
      values,
      employees:
          context.read<AppServices>().database.schemaVersion >=
          employeeManagementVersion,
      attendance:
          context.read<AppServices>().database.schemaVersion >=
          attendanceVersion,
      payroll:
          context.read<AppServices>().database.schemaVersion >= payrollVersion,
      payrollFinance:
          context.read<AppServices>().database.schemaVersion >=
          payrollFinanceVersion,
    ))
      label: enabled,
    'm54PayQris': values.ui.qris,
    'm571CreditOption': values.ui.credit,
    'm53UseMember': values.ui.member,
    'm571CashRecording': values.ui.cashRecording,
    'm571RequireMember': values.ui.mandatoryMember,
  };

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final settings = context.read<AppServices>().settings;
      final value = await settings.storeProfile();
      final exp = _hasExpiryControls
          ? await settings.expiryPreferences()
          : null;
      if (!mounted) return;
      setState(() {
        baseline = value;
        draft = value.values;
        expiryBaseline = expiryDraft = exp;
        choice = null;
        error = null;
      });
    } on Object catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    }
  }

  Future<void> apply({bool reset = false}) async {
    if (busy || baseline == null || draft == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final settings = context.read<AppServices>().settings;
      final defaults = choice == null
          ? null
          : StoreProfileValues.defaults(
              choice!,
              currentUi: baseline!.values.ui,
            );
      final preview = await settings.previewStoreProfile(
        template: reset ? null : choice,
        reset: reset,
        changes:
            reset ||
                (defaults != null &&
                    mapEquals(defaults.comparison, draft!.comparison))
            ? null
            : draft,
      );
      if (preview.before.revision != baseline!.revision) {
        throw const AppError('m53PolicyChanged');
      }
      if (!mounted) return;
      final losingExpiry =
          preview.before.values.expiry &&
          !preview.values.expiry &&
          await settings.hasRecordedExpiry();
      if (!mounted) return;
      final before = _previewControls(preview.before.values);
      final after = _previewControls(preview.values);
      final confirmed = await showManagedDialog<bool>(
        context: context,
        builder: (context) => ProtectedDialog(
          child: AlertDialog(
            title: Text(tr(context, 'm53PolicyPreview')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(context, 'storeProfileKeepRecords')),
                  if (losingExpiry) Text(tr(context, 'm574KeepDates')),
                  Text(
                    '${tr(context, 'products')} · ${preview.impact.products}',
                  ),
                  if (preview.manualFinance case final finance?)
                    for (final kind in ManualFinanceKind.values.where(
                      (kind) =>
                          kind.flag != 32 || kind == ManualFinanceKind.asset,
                    ))
                      if ((finance.before & kind.flag) !=
                          (finance.after & kind.flag))
                        Text(
                          '${tr(context, kind.flag == 32 ? 'financeSpecial' : 'financeName_${kind.name}')} · ${(finance.after & kind.flag) == 0 ? 'OFF' : 'ON'}',
                        ),
                  if (preview.investors case final investors?)
                    if (investors.before != investors.after)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(tr(context, 'investorTitle')),
                        trailing: Icon(
                          investors.after ? Icons.check : Icons.remove,
                        ),
                      ),
                  Text(
                    '${tr(context, 'm581Groups')} · ${preview.impact.groups}',
                  ),
                  Text(
                    '${tr(context, 'storeProfileCostImpact')} · ${preview.impact.trackedWithoutKnownCost}',
                  ),
                  Text(
                    '${tr(context, 'storeProfileIdentityImpact')} · ${preview.impact.memberIdentityConflicts}',
                  ),
                  if (preview.before.values.identity != preview.values.identity)
                    Text(
                      '${identityTitle(context, preview.before.values.identity)} → ${identityTitle(context, preview.values.identity)}',
                    ),
                  for (final MapEntry(key: label, value: enabled)
                      in after.entries)
                    if (before[label] != enabled)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(tr(context, label)),
                        trailing: Icon(enabled ? Icons.check : Icons.remove),
                      ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr(context, 'save')),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
      await settings.applyStoreProfile(
        preview,
        preserveUnrelatedCost: widget.section != null,
        expiryPreferences:
            preview.values.expiry && expiryDraft != expiryBaseline
            ? (before: expiryBaseline!, after: expiryDraft!)
            : null,
      );
      if (mounted) {
        await load();
        if (mounted && _hasExpiryControls) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(tr(context, 'm574Saved'))));
        }
      }
    } on Object catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: FormExitGuard(
      dirty: dirty,
      busy: busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr(context, widget.title ?? 'settingsStorePreset')),
        ),
        body: ListView(
          scrollCacheExtent: SettingsFocus.of(context) == null
              ? null
              : const ScrollCacheExtent.pixels(1200),
          padding: const EdgeInsets.all(16),
          children: [
            if (error != null) Text(tr(context, error!)),
            if (busy || (draft == null && error == null))
              const LinearProgressIndicator(),
            if (baseline case final current?) ...[
              Text(
                current.origin == null
                    ? tr(context, 'storeProfileMigrated')
                    : '${profileTitle(context, current.origin!)}${current.status == StoreProfileStatus.customized ? ' · ${tr(context, 'storeProfileAdjusted')}' : ''}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (widget.section == null) ...[
                DropdownButtonFormField<StoreProfileTemplate>(
                  key: ValueKey(choice),
                  initialValue: choice,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'storeProfileTemplate'),
                  ),
                  items: [
                    for (final template in StoreProfileTemplate.values)
                      DropdownMenuItem(
                        value: template,
                        child: Text(
                          profileTitle(context, template),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (template) {
                          if (template == null) return;
                          setState(() {
                            choice = template;
                            draft = StoreProfileValues.defaults(
                              template,
                              currentUi: baseline!.values.ui,
                            );
                          });
                        },
                ),
                ExpansionTile(
                  initiallyExpanded: widget.identityShortcut,
                  title: Text(tr(context, 'm53Features')),
                  children: [
                    StoreProfileOptions(
                      values: draft!,
                      onChanged: busy
                          ? null
                          : (value) => setState(() => draft = value),
                    ),
                  ],
                ),
                SettingsAnchor(
                  id: 'store.preset.simulate',
                  child: OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  StoreProfileSimulation(profile: draft!),
                            ),
                          ),
                    child: Text(tr(context, 'storeProfileSimulation')),
                  ),
                ),
                const SettingsAnchor(
                  id: 'store.preset.compare',
                  child: StoreModeComparisonButton(),
                ),
              ] else
                StoreProfileOptions(
                  values: draft!,
                  section: widget.section,
                  option: widget.option,
                  onChanged: busy
                      ? null
                      : (value) => setState(() => draft = value),
                ),
              if (_hasExpiryControls &&
                  draft!.expiry &&
                  expiryDraft != null) ...[
                const Divider(),
                Text(
                  tr(context, 'm574Expired'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  key: ValueKey(expiryDraft!.days),
                  initialValue: expiryDraft!.days,
                  decoration: InputDecoration(
                    labelText: tr(context, 'm574WarningWindow'),
                  ),
                  items: [
                    for (final days in {
                      ...expiryWarningOptions,
                      expiryDraft!.days,
                    })
                      DropdownMenuItem(value: days, child: Text('$days')),
                  ],
                  onChanged: busy
                      ? null
                      : (days) {
                          if (days != null) {
                            setState(
                              () => expiryDraft = (
                                days: days,
                                reminders: expiryDraft!.reminders,
                              ),
                            );
                          }
                        },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr(context, 'm574ExpiryReminders')),
                  subtitle: Text(tr(context, 'm574ReminderHelp')),
                  value: expiryDraft!.reminders,
                  onChanged: busy
                      ? null
                      : (enabled) => setState(
                          () => expiryDraft = (
                            days: expiryDraft!.days,
                            reminders: enabled,
                          ),
                        ),
                ),
              ],
              FilledButton(
                onPressed: dirty && !busy ? apply : null,
                child: Text(tr(context, 'm53PolicyPreview')),
              ),
              if (widget.section == null && current.origin != null)
                SettingsAnchor(
                  id: 'store.preset.reset',
                  child: TextButton(
                    onPressed: busy ? null : () => apply(reset: true),
                    child: Text(tr(context, 'storeProfileReset')),
                  ),
                ),
            ],
            if (error != null && !busy)
              TextButton(onPressed: load, child: Text(tr(context, 'reload'))),
          ],
        ),
      ),
    ),
  );
}
