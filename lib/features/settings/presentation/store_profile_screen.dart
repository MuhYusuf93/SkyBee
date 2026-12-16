import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../application/settings_service.dart';
import '../domain/store_profile.dart';
import '../../pricing/domain/adaptive_pricing_features.dart';
import 'store_profile_simulation.dart';
import 'store_mode_comparison.dart';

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

List<ProfileToggle> profileControls(StoreProfileValues config) {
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
    (
      'stockAndExpiryWarnings',
      config.expiry,
      (value) => config.copyWith(expiry: value),
    ),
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
  });
  final StoreProfileValues values;
  final ValueChanged<StoreProfileValues>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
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
      for (final (label, enabled, change) in profileControls(values))
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr(context, label)),
          value: enabled,
          onChanged: onChanged == null
              ? null
              : (value) => onChanged!(change(value)),
        ),
      if (context.read<AppServices>().database.schemaVersion >= 66) ...[
        const Divider(),
        Text(
          tr(context, 'm510Adaptive'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(tr(context, 'm510ActivationHelp')),
        for (final (index, feature) in AdaptivePricingFeature.values.indexed)
          SwitchListTile(
            title: Text(
              tr(
                context,
                [
                  'm510TieredWholesale',
                  'm510Categories',
                  'm510SpecialPrices',
                  'm510ProductPromos',
                  'm510TransactionPromos',
                  'm510PackagePromos',
                  'm510Scheduling',
                ][index],
              ),
            ),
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
  const StoreProfileScreen({super.key, this.identityShortcut = false});
  final bool identityShortcut;
  @override
  State<StoreProfileScreen> createState() => _StoreProfileScreenState();
}

class _StoreProfileScreenState extends State<StoreProfileScreen> {
  StoreProfile? baseline;
  StoreProfileValues? draft;
  StoreProfileTemplate? choice;
  String? error;
  bool busy = false;

  bool get dirty =>
      baseline != null &&
      draft != null &&
      (choice != null ||
          !mapEquals(baseline!.values.comparison, draft!.comparison));

  Map<String, bool> _previewControls(StoreProfileValues values) => {
    for (final (label, enabled, _) in profileControls(values)) label: enabled,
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
      final value = await context.read<AppServices>().settings.storeProfile();
      if (!mounted) return;
      setState(() {
        baseline = value;
        draft = value.values;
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
                  Text(
                    '${tr(context, 'products')} · ${preview.impact.products}',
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
      await settings.applyStoreProfile(preview);
      if (mounted) await load();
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
        appBar: AppBar(title: Text(tr(context, 'storeProfileTitle'))),
        body: ListView(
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
              OutlinedButton(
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
              const StoreModeComparisonButton(),
              FilledButton(
                onPressed: dirty && !busy ? apply : null,
                child: Text(tr(context, 'm53PolicyPreview')),
              ),
              if (current.origin != null)
                TextButton(
                  onPressed: busy ? null : () => apply(reset: true),
                  child: Text(tr(context, 'storeProfileReset')),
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
