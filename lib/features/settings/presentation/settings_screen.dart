import '../../payments/presentation/payment_settings_screen.dart';
import 'dart:convert';
import '../../loyalty/presentation/loyalty_settings_screen.dart';

import '../../address/domain/store_address.dart';
import '../../address/presentation/store_address_card.dart';
import '../../management/presentation/operating_model_tour.dart';
import '../../../web/workspace_backup_screen.dart';
import 'package:flutter/foundation.dart';
import '../../../core/presentation/native_feature_notice.dart';
import '../../../core/presentation/bottom_action_bar.dart';
import 'store_ui_preferences_screen.dart';
import 'store_profile_screen.dart';
import '../../lan/presentation/lan_host_screen.dart';
import '../../../core/presentation/form_exit_guard.dart';
import 'low_price_settings_screen.dart';
import '../../store_reset/presentation/store_reset_screen.dart';
import 'feature_settings_screen.dart';
import '../../../app/app_version.dart';
import 'package:kasir_app/l10n/localized_notice.dart';
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';
import '../../management/presentation/managed_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/pin_screen.dart';
import '../../management/presentation/security_settings_screen.dart';
import '../../management/presentation/task_pattern_screen.dart';
import 'settings_provider.dart';
import 'currency_selector.dart';
import '../../printer/presentation/printer_settings_screen.dart';
import '../../printer/presentation/receipt_policy_screen.dart';
import '../../printer/presentation/receipt_content_screen.dart';
import '../../printer/domain/receipt_content.dart';
import '../../backup/presentation/backup_settings_screen.dart';
import '../../alerts/presentation/alerts_screen.dart';
import '../../cash_drawer/presentation/cash_drawer_policy_screen.dart';
import 'qris_settings_screen.dart';
import '../../cashier/presentation/cash_rounding_screen.dart';
import 'appearance_screen.dart';
import 'operational_feedback_screen.dart';
import 'appearance_controller.dart';
import '../domain/appearance_preferences.dart';
import '../domain/store_ui_preferences.dart';
import '../domain/store_feature_policy.dart';
import '../domain/store_profile.dart';
import '../application/settings_service.dart';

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
      _footer = TextEditingController(),
      _phoneRegion = TextEditingController(text: 'ID');
  List<String>? baseline;
  StoreAddress? _addressParts;
  bool _addressLookupBusy = false;
  List<String> snapshot() => [
    _name.text,
    _zone.text,
    _address.text,
    jsonEncode(
      _addressParts?.hasStructure == true ? _addressParts?.toJson() : null,
    ),
    _contact.text,
    _footer.text,
    _phoneRegion.text,
  ];
  bool _loaded = false;
  bool _identityExpanded = true;
  bool _checkoutExpanded = false;
  final _footerFocus = FocusNode();
  late bool _tour;
  final _tourAnchor = GlobalKey();
  StoreUiPreferences? _storeUi;
  StoreFeaturePolicy? _features;
  StoreProfile? _profile;
  bool? _receiptRequired, _adminEnabled;
  int _summaryRequest = 0;

  @override
  void initState() {
    super.initState();
    _tour = widget.completeOperatingModelTour != null;
    if (_tour) _identityExpanded = false;
    if (_tour) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final anchor = _tourAnchor.currentContext;
        if (mounted && anchor != null) {
          Scrollable.ensureVisible(anchor, alignment: 0.15);
        }
      });
    }
    _refreshSummary();
  }

  Future<void> _refreshSummary() async {
    final request = ++_summaryRequest;
    final app = context.read<AppServices>();
    try {
      final features = await app.settings.featurePolicy();
      final profile = app.database.schemaVersion >= 59
          ? await app.settings.storeProfile()
          : null;
      final ui = profile?.values.ui ?? await app.settings.storeUiPreferences();
      final receipt = await app.receiptPolicy.policy();
      final admin = app.database.schemaVersion >= 70
          ? await app.paymentSettings.readAdmin()
          : null;
      if (mounted && request == _summaryRequest) {
        setState(() {
          _features = features;
          _storeUi = ui;
          _profile = profile;
          _receiptRequired = receipt.required;
          _adminEnabled = admin == null ? null : admin.rule?.enabled == true;
        });
      }
    } on Object {
      // The settings provider exposes load/write failures for the owner form.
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

  String _summary(BuildContext context, String section, String fallback) {
    final appearance = context.watch<AppearanceController?>()?.preferences;
    return switch (section) {
      'm56CheckoutSettings' when _receiptRequired != null => tr(
        context,
        _receiptRequired! ? 'm56ReceiptRequired' : 'm56ReceiptOptional',
      ),
      'm56CatalogSettings' when _features != null && _storeUi != null => [
        if (_profile?.origin case final template?)
          profileTitle(context, template),
        if (_profile?.status == StoreProfileStatus.customized)
          tr(context, 'storeProfileAdjusted'),
        tr(context, 'm53Stock${_features!.stockMode.name}'),
        tr(
          context,
          _storeUi!.detailedProductForm ? 'm56Detailed' : 'm56Compact',
        ),
      ].join(' Â· '),
      'm56DeviceSettings' when appearance != null => tr(
        context,
        switch (appearance.theme) {
          AppearanceTheme.light => 'appearanceLight',
          AppearanceTheme.dark => 'appearanceDark',
          AppearanceTheme.system => 'appearanceSystem',
          AppearanceTheme.scheduled => 'appearanceScheduled',
        },
      ),
      _ => tr(context, fallback),
    };
  }

  @override
  void dispose() {
    for (final c in [_name, _zone, _address, _contact, _footer, _phoneRegion]) {
      c.dispose();
    }
    _footerFocus.dispose();
    super.dispose();
  }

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
        _footer.text = values['receipt_footer'] as String? ?? '';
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
          _footer,
          _phoneRegion,
        ]),
        builder: (context, _) => FormExitGuard(
          dirty:
              baseline != null &&
              snapshot().join('\u0000') != baseline!.join('\u0000'),
          child: Scaffold(
            appBar: AppBar(
              actions: const [LanguageButton()],
              title: Text(tr(context, 'storeSettings')),
            ),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (state.busy)
                    LinearProgressIndicator(
                      semanticsLabel: tr(context, 'loading'),
                    ),
                  ExpansionTile(
                    // A PageStorageKey here would also key the text fields'
                    // scroll offsets with the tile's saved boolean.
                    key: const ValueKey('store-settings-identity'),
                    initiallyExpanded: _identityExpanded,
                    maintainState: structured,
                    onExpansionChanged: (expanded) =>
                        _identityExpanded = expanded,
                    title: Text(tr(context, 'm56Identity')),
                    subtitle: Text(
                      [
                            state.values?['name'],
                            state.values?['currency_code'],
                            state.values?['time_zone'],
                          ]
                          .whereType<String>()
                          .where((value) => value.isNotEmpty)
                          .join(' Â· '),
                    ),
                    children: [
                      const CurrencySelector(),
                      for (final field in [
                        (_name, tr(context, 'storeName')),
                        if (!structured)
                          (_address, tr(context, 'addressOptional')),
                        (_contact, tr(context, 'whatsappOrPhoneOptional')),
                        (_zone, tr(context, 'storeTimeZoneEGAsiaJakarta')),
                        (_phoneRegion, tr(context, 'm52PhoneRegion')),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ManagedTextField(
                            controller: field.$1,
                            enabled: !state.busy,
                            decoration: InputDecoration(labelText: field.$2),
                          ),
                        ),
                      if (structured && _loaded)
                        StoreAddressCard(
                          initialValue:
                              _addressParts ??
                              StoreAddress(detail: _address.text),
                          enabled: !state.busy,
                          onLookupBusy: (busy) =>
                              setState(() => _addressLookupBusy = busy),
                          onChanged: (value) => setState(() {
                            _addressParts = value;
                            _address.text = value.hasStructure
                                ? value.formatted
                                : value.detail;
                          }),
                        ),
                    ],
                  ),
                  for (final group in [
                    (
                      'm56CheckoutSettings',
                      'm53ReceiptPolicy',
                      <(Widget, String)>[
                        (const StoreUiPreferencesScreen(), 'm56Shortcuts'),
                        if (context
                                .read<AppServices>()
                                .database
                                .schemaVersion >=
                            62)
                          (
                            const StoreUiPreferencesScreen(memberPolicy: true),
                            'm571RequireMember',
                          ),
                        if (context
                                .read<AppServices>()
                                .database
                                .schemaVersion >=
                            59)
                          (
                            const StoreProfileScreen(identityShortcut: true),
                            'storeProfileIdentity',
                          ),
                        (const LowPriceSettingsScreen(), 'm52LowPriceSettings'),
                        if (state.service.database.schemaVersion >= 69)
                          (const LoyaltySettingsScreen(), 'm512Title'),
                        if (state.service.database.schemaVersion >= 70) ...[
                          (const PaymentSettingsScreen(), 'm513Methods'),
                          (const AdministrationSettingsScreen(), 'm513Admin'),
                        ],
                        (const CashDrawerPolicyScreen(), 'm53CashPolicy'),
                        if (context
                                .read<AppServices>()
                                .database
                                .schemaVersion >=
                            44)
                          (const CashRoundingScreen(), 'm54CashRounding'),
                        if (context
                                    .read<AppServices>()
                                    .database
                                    .schemaVersion >=
                                43 &&
                            state.service.database.schemaVersion < 70)
                          (const QrisSettingsScreen(), 'm54QrisImageTitle'),
                        if (ReceiptContentPreferences.supports(
                          state.service.database.schemaVersion,
                        ))
                          (const ReceiptContentScreen(), 'm572ReceiptContent'),
                        (
                          kIsWeb
                              ? const NativeFeatureNotice('m53ReceiptPolicy')
                              : const ReceiptPolicyScreen(),
                          'm53ReceiptPolicy',
                        ),
                      ],
                    ),
                    (
                      'm56CatalogSettings',
                      'm53Features',
                      <(Widget, String)>[
                        if (context
                                .read<AppServices>()
                                .database
                                .schemaVersion >=
                            59)
                          (const StoreProfileScreen(), 'storeProfileTitle'),
                        (const FeatureSettingsScreen(), 'm53Features'),
                        (
                          const StoreUiPreferencesScreen(productForm: true),
                          'm56FormPreference',
                        ),

                        (const AlertsScreen(), 'm5Alerts'),
                      ],
                    ),
                    (
                      'm56DeviceSettings',
                      'appearanceTitle',
                      <(Widget, String)>[
                        (const AppearanceScreen(), 'appearanceTitle'),
                        (const OperationalFeedbackScreen(), 'm571Feedback'),
                        (const PrinterSettingsScreen(), 'm5Printer'),
                        (
                          kIsWeb
                              ? const WorkspaceBackupScreen()
                              : const BackupSettingsScreen(),
                          kIsWeb ? 'm56WebBackupTitle' : 'm5Backup',
                        ),
                        (const SecuritySettingsScreen(), 'm51Security'),
                        (const TaskPatternScreen(), 'm53TaskPattern'),
                        if (context
                                .read<AppServices>()
                                .database
                                .schemaVersion >=
                            55)
                          (
                            kIsWeb
                                ? const NativeFeatureNotice('m55Host')
                                : const LanHostScreen(),
                            'm55Host',
                          ),
                      ],
                    ),
                  ])
                    ExpansionTile(
                      // Expansible stores a bool in PageStorage. The footer's
                      // nested Scrollable would restore that same entry as a
                      // double. Keep checkout expansion owned by this form.
                      key: group.$1 == 'm56CheckoutSettings'
                          ? const ValueKey('store-settings-checkout')
                          : PageStorageKey(
                              widget.completeOperatingModelTour != null
                                  ? '${group.$1}-tour'
                                  : group.$1,
                            ),
                      initiallyExpanded: group.$1 == 'm56CheckoutSettings'
                          ? _checkoutExpanded
                          : _tour && group.$1 == 'm56DeviceSettings',
                      onExpansionChanged: group.$1 == 'm56CheckoutSettings'
                          ? (expanded) {
                              _checkoutExpanded = expanded;
                              if (!expanded) _footerFocus.unfocus();
                            }
                          : null,
                      title: Text(
                        tr(context, group.$1),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        _summary(context, group.$1, group.$2),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      children: [
                        if (group.$1 == 'm56CheckoutSettings')
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: ManagedTextField(
                              controller: _footer,
                              focusNode: _footerFocus,
                              enabled: !state.busy,
                              decoration: InputDecoration(
                                labelText: tr(context, 'receiptFooterOptional'),
                              ),
                            ),
                          ),
                        for (final destination in group.$3)
                          if (_tour && destination.$2 == 'm53TaskPattern')
                            OperatingModelCoachMark(
                              key: _tourAnchor,
                              heading: 'm56DeviceSettings',
                              body: 'm57TourSettings',
                              onDismiss: _completeTour,
                              onNext: _openModelTour,
                              target: ListTile(
                                key: const ValueKey('settings-m53TaskPattern'),
                                selected: true,
                                title: Text(tr(context, 'm53TaskPattern')),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _openModelTour,
                              ),
                            )
                          else
                            ListTile(
                              key: ValueKey('settings-${destination.$2}'),
                              title: Text(tr(context, destination.$2)),
                              subtitle:
                                  destination.$2 == 'm513Admin' &&
                                      _adminEnabled != null
                                  ? Text(
                                      tr(
                                        context,
                                        _adminEnabled!
                                            ? 'm513Active'
                                            : 'm513Inactive',
                                      ),
                                    )
                                  : null,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: state.busy
                                  ? null
                                  : () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute<void>(
                                          builder: (_) => destination.$1,
                                        ),
                                      );
                                      if (mounted) await _refreshSummary();
                                    },
                            ),
                        if (group.$1 == 'm56DeviceSettings') ...[
                          ListTile(
                            onTap: () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PinScreen(rotate: true),
                              ),
                            ),
                            title: Text(
                              tr(context, 'changePinOrRenewRecoveryCode'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ListTile(
                    title: Text(tr(context, 'storeProfileAbout')),
                    subtitle: Text(appVersion),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'SkyBee',
                      applicationVersion: appVersion,
                    ),
                  ),
                  ListTile(
                    key: const ValueKey('settings-m53ResetTitle'),
                    title: Text(
                      tr(context, 'm56Danger'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      tr(context, 'm53ResetTitle'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: state.busy
                        ? null
                        : () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => kIsWeb
                                  ? const NativeFeatureNotice('m53ResetTitle')
                                  : const StoreResetScreen(),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: BottomActionBar(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (state.error != null)
                    BottomActionMessage(message(context, state.error!)),
                  FilledButton(
                    onPressed: state.busy || !_loaded || _addressLookupBusy
                        ? null
                        : () async {
                            if (await state.save(
                                  _name.text,
                                  _zone.text,
                                  _address.text,
                                  _contact.text,
                                  _footer.text,
                                  _phoneRegion.text,
                                  _addressParts,
                                ) &&
                                context.mounted) {
                              setState(() => baseline = snapshot());
                              context
                                  .read<AppearanceController?>()
                                  ?.setStoreZone(_zone.text.trim());
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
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
