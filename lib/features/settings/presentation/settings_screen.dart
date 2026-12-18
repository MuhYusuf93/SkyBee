import '../../../experiment/product_photos.dart';
import '../application/settings_service.dart';
import 'dart:convert';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../app/app_version.dart';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../../core/presentation/form_exit_guard.dart';
import '../../../data/database/database_coordinator.dart';
import '../../../l10n/localization.dart';
import '../../../l10n/localized_notice.dart';
import '../../address/domain/store_address.dart';
import '../../address/presentation/store_address_card.dart';
import '../../management/application/management_service.dart';
import '../../management/presentation/managed_text_field.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/operating_model_tour.dart';
import '../../management/presentation/task_pattern_screen.dart';
import '../domain/appearance_preferences.dart';
import '../domain/store_feature_policy.dart';
import '../domain/store_profile.dart';
import 'appearance_controller.dart';
import 'currency_selector.dart';
import 'language_button.dart';
import 'settings_destinations.dart';
import 'settings_provider.dart';
import 'settings_quick_search.dart';
import '../domain/settings_registry.dart';
import 'store_profile_screen.dart';

/// Leading symbols belong to the Settings menu presentation.
IconData _groupIcon(SettingsGroup group) => switch (group) {
  SettingsGroup.store => Icons.storefront_outlined,
  SettingsGroup.payments => Icons.point_of_sale_outlined,
  SettingsGroup.catalog => Icons.inventory_2_outlined,
  SettingsGroup.pricing => Icons.local_offer_outlined,
  SettingsGroup.customers => Icons.groups_outlined,
  SettingsGroup.receipts => Icons.print_outlined,
  SettingsGroup.devices => Icons.devices_outlined,
  SettingsGroup.security => Icons.shield_outlined,
};

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.completeOperatingModelTour});
  final Future<bool> Function()? completeOperatingModelTour;

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: ChangeNotifierProvider(
      create: (_) =>
          SettingsProvider(context.read<AppServices>().settings)..load(),
      child: _SettingsForm(completeOperatingModelTour),
    ),
  );
}

class _SettingsForm extends StatefulWidget {
  const _SettingsForm(this.completeOperatingModelTour);
  final Future<bool> Function()? completeOperatingModelTour;

  @override
  State<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends State<_SettingsForm> {
  final _name = TextEditingController(),
      _zone = TextEditingController(),
      _address = TextEditingController(),
      _contact = TextEditingController(),
      _phoneRegion = TextEditingController(text: 'ID');
  List<String>? baseline;
  StoreAddress? _addressParts;
  bool _addressLookupBusy = false, _loaded = false;
  List<String> snapshot() => [
    _name.text,
    _zone.text,
    _address.text,
    jsonEncode(
      _addressParts?.hasStructure == true ? _addressParts?.toJson() : null,
    ),
    _contact.text,
    _phoneRegion.text,
  ];
  bool get dirty => baseline != null && !listEquals(snapshot(), baseline);
  late bool _tour;
  final _tourAnchor = GlobalKey();
  final _normalScroll = ScrollController();
  final _groups = {
    for (final group in SettingsGroup.values) group: ExpansibleController(),
  };
  final _identity = {
    for (final entry in settingsEntries.where(
      (entry) => entry.target == SettingsTarget.identity,
    ))
      entry.id: GlobalKey(),
  };
  StoreFeaturePolicy? _features;
  StoreProfile? _profile;
  bool? _receiptRequired, _adminEnabled;
  late final StreamSubscription<DatabaseReplacement> _replacement;
  late final StreamSubscription<int> _authorization;
  bool _reloadAfterReplacement = false;
  ({bool open, double offset})? _inlineOrigin;

  void _inlineChanged(bool active) {
    final group = _groups[SettingsGroup.store]!;
    if (active) {
      setState(
        () => _inlineOrigin = (
          open: group.isExpanded,
          offset: _normalScroll.hasClients ? _normalScroll.offset : 0,
        ),
      );
    } else if (_inlineOrigin case final origin?) {
      if (!origin.open) group.collapse();
      setState(() => _inlineOrigin = null);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _normalScroll.hasClients) {
          _normalScroll.jumpTo(
            origin.offset.clamp(0, _normalScroll.position.maxScrollExtent),
          );
        }
      });
    }
  }

  bool _canSearch(SettingEntry entry) {
    if (!entry.available(_availability)) return false;
    if (entry.target == SettingsTarget.experimentalPhotos) {
      return context.read<ProductPhotos?>() != null;
    }
    if (entry.target == SettingsTarget.pin) {
      return !context.read<AppServices>().management.usesLocalOwnerGrant;
    }
    if (entry.id == 'store.preset.reset') return _profile?.origin != null;
    return true;
  }

  int _summaryRequest = 0;
  SettingsContext get _availability =>
      (schema: context.read<AppServices>().database.schemaVersion, web: kIsWeb);

  @override
  void initState() {
    super.initState();
    _tour = widget.completeOperatingModelTour != null;
    if (_tour) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final anchor = _tourAnchor.currentContext;
        if (mounted && anchor != null) {
          Scrollable.ensureVisible(anchor, alignment: 0.15);
        }
      });
    }
    final app = context.read<AppServices>();
    _authorization = app.management.sessionChanges.listen((_) {
      if (mounted) _reloadReplacement(app);
    });
    _replacement = app.database.replacements.listen((_) {
      if (!mounted) return;
      _reloadAfterReplacement = true;
      setState(() {
        _summaryRequest++;
        _loaded = false;
        baseline = null;
        _addressParts = null;
        _addressLookupBusy = false;
        _features = null;
        _profile = null;
      });
      final provider = context.read<SettingsProvider>();
      provider.clearValues();
      _reloadReplacement(app);
    });
    _refreshSummary();
  }

  void _reloadReplacement(AppServices app) {
    if (!_reloadAfterReplacement ||
        !app.management.isUnlocked ||
        app.management.role != ManagementRole.owner) {
      return;
    }
    _reloadAfterReplacement = false;
    unawaited(context.read<SettingsProvider>().load());
    unawaited(_refreshSummary());
  }

  Future<void> _refreshSummary() async {
    final request = ++_summaryRequest;
    final app = context.read<AppServices>();
    final generation = app.database.generation;
    try {
      final features = await app.settings.featurePolicy();
      final profile = _availability.schema >= 59
          ? await app.settings.storeProfile()
          : null;
      final receipt = await app.receiptPolicy.policy();
      final admin = _availability.schema >= 70
          ? await app.paymentSettings.readAdmin()
          : null;
      if (mounted &&
          request == _summaryRequest &&
          generation == app.database.generation) {
        setState(() {
          _features = features;
          _profile = profile;
          _receiptRequired = receipt.required;
          _adminEnabled = admin == null ? null : admin.rule?.enabled == true;
        });
      }
    } on Object {
      // The settings provider exposes failures for the identity form.
    }
  }

  Future<bool> _completeTour() async {
    final completed = await widget.completeOperatingModelTour!();
    if (mounted && completed) setState(() => _tour = false);
    return completed;
  }

  Future<void> _openModelTour() => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => TaskPatternScreen(completeTour: _completeTour),
    ),
  );

  Future<bool> _open(SettingEntry entry, {bool viaSearch = false}) async {
    final app = context.read<AppServices>();
    final generation = app.database.generation;
    final scope = app.management.generation;
    try {
      if (viaSearch) {
        await app.management.authorizeCurrent();
      } else {
        app.management.requireAccess();
      }
    } catch (_) {
      return false;
    }
    if (!mounted ||
        (viaSearch && !_canSearch(entry)) ||
        generation != app.database.generation ||
        scope != app.management.generation ||
        (!entry.available(_availability) &&
            !(entry.target == SettingsTarget.danger && !viaSearch))) {
      return false;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (entry.target == SettingsTarget.about) {
      await showDialog<void>(
        context: context,
        builder: (_) => const AboutDialog(
          applicationName: 'SkyBee',
          applicationVersion: appVersion,
        ),
      );
    } else if (entry.target == SettingsTarget.identity) {
      _groups[SettingsGroup.store]!.expand();
      await WidgetsBinding.instance.endOfFrame;
      final anchor = _identity[entry.id]?.currentContext;
      if (!mounted || anchor == null || !anchor.mounted) return false;
      await Scrollable.ensureVisible(anchor, alignment: 0.10);
      return mounted && generation == app.database.generation;
    } else if (_tour && entry.target == SettingsTarget.taskPattern) {
      await _openModelTour();
    } else {
      final availability = _availability;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => settingsDestination(entry, availability),
        ),
      );
    }
    if (mounted &&
        generation == app.database.generation &&
        app.management.isUnlocked) {
      if (entry.target == SettingsTarget.receiptContent) {
        await context.read<SettingsProvider>().load();
      }
      unawaited(_refreshSummary());
      return true;
    }
    return false;
  }

  String _summary(
    BuildContext context,
    SettingsGroup group,
    SettingsProvider state,
  ) {
    final appearance = context.watch<AppearanceController?>()?.preferences;
    final template = _profile?.origin;
    return switch (group) {
      SettingsGroup.store => [
        state.values?['name'],
        state.values?['currency_code'],
        state.values?['time_zone'],
      ].whereType<String>().where((value) => value.isNotEmpty).join(' · '),
      SettingsGroup.catalog when _features != null => [
        tr(context, 'm53Stock${_features!.stockMode.name}'),
        if (_profile case final profile?)
          tr(
            context,
            profile.values.ui.detailedProductForm
                ? 'm56Detailed'
                : 'm56Compact',
          ),
      ].join(' · '),
      SettingsGroup.pricing when template != null =>
        _profile?.status == StoreProfileStatus.customized
            ? tr(context, 'storeProfileAdjusted')
            : profileTitle(context, template),
      SettingsGroup.receipts when _receiptRequired != null => tr(
        context,
        _receiptRequired! ? 'm56ReceiptRequired' : 'm56ReceiptOptional',
      ),
      SettingsGroup.devices when appearance != null => tr(
        context,
        switch (appearance.theme) {
          AppearanceTheme.light => 'appearanceLight',
          AppearanceTheme.dark => 'appearanceDark',
          AppearanceTheme.system => 'appearanceSystem',
          AppearanceTheme.scheduled => 'appearanceScheduled',
        },
      ),
      _ => tr(context, group.summary),
    };
  }

  @override
  void dispose() {
    _authorization.cancel();
    _replacement.cancel();
    for (final c in [_name, _zone, _address, _contact, _phoneRegion]) {
      c.dispose();
    }
    _normalScroll.dispose();
    for (final controller in _groups.values) {
      controller.dispose();
    }
    super.dispose();
  }

  List<Widget> _identityFields(SettingsProvider state, bool structured) => [
    KeyedSubtree(
      key: _identity['store.currency'],
      child: const CurrencySelector(),
    ),
    for (final (id, controller, label) in [
      ('store.name', _name, 'storeName'),
      if (!structured) ('store.address', _address, 'addressOptional'),
      ('store.contact', _contact, 'whatsappOrPhoneOptional'),
      ('store.timezone', _zone, 'storeTimeZoneEGAsiaJakarta'),
      if (_availability.schema >= 14)
        ('store.phoneRegion', _phoneRegion, 'm52PhoneRegion'),
    ])
      Padding(
        key: _identity[id],
        padding: const EdgeInsets.only(bottom: 16),
        child: ManagedTextField(
          controller: controller,
          enabled: !state.busy,
          decoration: InputDecoration(labelText: tr(context, label)),
        ),
      ),
    if (structured && _loaded)
      KeyedSubtree(
        key: _identity['store.address'],
        child: StoreAddressCard(
          key: ValueKey(state.service.database.generation),
          postalAnchor: _identity['store.postal'],
          initialValue: _addressParts ?? StoreAddress(detail: _address.text),
          enabled: !state.busy,
          onLookupBusy: (busy) => setState(() => _addressLookupBusy = busy),
          onChanged: (value) => setState(() {
            _addressParts = value;
            _address.text = value.hasStructure ? value.formatted : value.detail;
          }),
        ),
      ),
  ];

  Widget _row(SettingEntry entry, SettingsProvider state) {
    final tile = ListTile(
      key: ValueKey(
        'settings-${entry.target == SettingsTarget.taskPattern ? 'm53TaskPattern' : entry.label}',
      ),
      title: Text(tr(context, entry.label)),
      subtitle:
          entry.target == SettingsTarget.administration && _adminEnabled != null
          ? Text(tr(context, _adminEnabled! ? 'm513Active' : 'm513Inactive'))
          : null,
      trailing: const Icon(Icons.chevron_right),
      selected: _tour && entry.target == SettingsTarget.taskPattern,
      onTap: state.busy ? null : () => _open(entry),
    );
    if (!_tour || entry.target != SettingsTarget.taskPattern) return tile;
    return OperatingModelCoachMark(
      key: _tourAnchor,
      heading: SettingsGroup.store.label,
      body: 'm57TourSettings',
      onDismiss: _completeTour,
      onNext: _openModelTour,
      target: tile,
    );
  }

  Widget _hierarchy(
    SettingsProvider state,
    bool structured,
  ) => SingleChildScrollView(
    controller: _normalScroll,
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        if (state.busy)
          LinearProgressIndicator(semanticsLabel: tr(context, 'loading')),
        for (final group in SettingsGroup.values)
          ExpansionTile(
            // PageStorage keys here collide with nested TextField scroll state.
            key: ValueKey('settings-group-${group.name}'),
            controller: _groups[group],
            expansionAnimationStyle: _inlineOrigin == null
                ? null
                : AnimationStyle.noAnimation,
            initiallyExpanded: _tour && group == SettingsGroup.store,
            maintainState: group == SettingsGroup.store,
            leading: Icon(_groupIcon(group), size: 24),
            title: Text(
              tr(context, group.label),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              _summary(context, group, state),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            children: [
              if (group == SettingsGroup.store)
                ..._identityFields(state, structured),
              for (final entry in settingsIn(group, _availability))
                if (entry.target != SettingsTarget.experimentalPhotos ||
                    context.read<ProductPhotos?>() != null)
                  _row(entry, state),
            ],
          ),
        ListTile(
          leading: const Icon(Icons.info_outline, size: 24),
          title: Text(tr(context, 'storeProfileAbout')),
          subtitle: Text(appVersion),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(
            settingsEntries.firstWhere(
              (entry) => entry.target == SettingsTarget.about,
            ),
          ),
        ),
        ListTile(
          key: const ValueKey('settings-m53ResetTitle'),
          leading: Icon(
            Icons.warning_amber_outlined,
            size: 24,
            color: Theme.of(context).colorScheme.error,
          ),
          title: Text(
            tr(context, 'm56Danger'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(tr(context, 'm53ResetTitle')),
          trailing: const Icon(Icons.chevron_right),
          onTap: state.busy
              ? null
              : () => _open(
                  settingsEntries.firstWhere(
                    (entry) => entry.target == SettingsTarget.danger,
                  ),
                ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Consumer<SettingsProvider>(
    builder: (context, state, _) {
      final structured = StoreAddress.supports(
        state.service.database.schemaVersion,
      );
      if (state.values != null && !_loaded) {
        final values = state.values!;
        _name.text = values['name'] as String? ?? '';
        _zone.text = values['time_zone'] as String;
        _address.text = values['address'] as String? ?? '';
        if (structured && values[StoreAddress.column] != null) {
          _addressParts = StoreAddress.fromSettings(values);
        }
        _contact.text = values['contact_number'] as String? ?? '';
        _phoneRegion.text = values['phone_region'] as String? ?? 'ID';
        _loaded = true;
        baseline = snapshot();
      }
      return ListenableBuilder(
        listenable: Listenable.merge([
          _name,
          _zone,
          _address,
          _contact,
          _phoneRegion,
        ]),
        builder: (context, _) => FormExitGuard(
          dirty: dirty,
          dirtyCheck: () => dirty,
          localBack: _inlineOrigin != null,
          busy: state.busy,
          child: Scaffold(
            appBar: AppBar(
              actions: const [LanguageButton()],
              title: Text(tr(context, 'storeSettings')),
            ),
            body: SafeArea(
              child: SettingsQuickSearch(
                hierarchy: _hierarchy(state, structured),
                enabled: !state.busy && _loaded && !_tour,
                available: _canSearch,
                open: (entry) => _open(entry, viaSearch: true),
                inlineChanged: _inlineChanged,
              ),
            ),
            bottomNavigationBar: BottomActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.error != null)
                    BottomActionMessage(message(context, state.error!)),
                  FilledButton(
                    onPressed:
                        state.busy || !_loaded || _addressLookupBusy || !dirty
                        ? null
                        : () async {
                            if (await state.save(
                                  _name.text,
                                  _zone.text,
                                  _address.text,
                                  _contact.text,
                                  null,
                                  _phoneRegion.text,
                                  _addressParts,
                                ) &&
                                context.mounted) {
                              setState(() => baseline = snapshot());
                              context
                                  .read<AppearanceController?>()
                                  ?.setStoreZone(_zone.text.trim());
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: LocalizedNotice(
                                    messageKey: 'settingsSaved',
                                  ),
                                ),
                              );
                            }
                          },
                    child: Text(tr(context, 'saveSettings')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
