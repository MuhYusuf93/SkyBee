import 'package:flutter/foundation.dart';
import '../../../core/presentation/bottom_action_bar.dart';
import '../../lan/presentation/lan_warehouse_screen.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../address/domain/store_address.dart';
import '../../address/presentation/store_address_card.dart';
import '../../../app/app_services.dart';
import '../../../l10n/localization.dart';
import '../../management/application/management_service.dart';
import '../../management/presentation/pin_boxes.dart';
import '../../printer/presentation/printer_settings_screen.dart';
import '../../settings/domain/store_feature_policy.dart';
import '../../settings/domain/store_profile.dart';
import '../../settings/presentation/store_profile_screen.dart';
import '../../settings/presentation/store_profile_simulation.dart';
import '../../settings/presentation/locale_provider.dart';
import 'onboarding_controller.dart';
import 'onboarding_restore_screen.dart';
import '../../../web/workspace_backup_screen.dart';
import '../../../core/presentation/screen_privacy.dart';

/// A route-local wizard. Only text controllers retain raw PINs, and recovery
/// plaintext exists solely until acknowledgement; neither enters draft state.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onCompleted});
  final VoidCallback onCompleted;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  late final OnboardingController state;
  final _name = TextEditingController(),
      _address = TextEditingController(),
      _contact = TextEditingController();
  final _pins = List.generate(4, (_) => TextEditingController());
  final _focus = List.generate(4, (_) => FocusNode());
  bool _active = true, _visible = false, _redo = false, _showRecovery = true;
  bool _addressLookupBusy = false;
  int? _lastEditedPin;
  String? _recoveryCode;
  OnboardingPinProof? _proof;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state = OnboardingController(context.read<AppServices>().onboarding);
    unawaited(_load());
  }

  Future<void> _load() async {
    await state.load();
    if (!mounted) return;
    _name.text = state.draft.name;
    _address.text = state.draft.address;
    _contact.text = state.draft.contact;
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState value) {
    if (!mounted) return;
    setState(() {
      _active = value == AppLifecycleState.resumed;
      if (!_active) {
        _visible = false;
        _showRecovery = false;
      }
    });
    if (!_active && _proof == null) unawaited(state.autosave());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    state.dispose();
    for (final controller in [_name, _address, _contact, ..._pins]) {
      controller.dispose();
    }
    for (final focus in _focus) {
      focus.dispose();
    }
    _recoveryCode = null;
    _proof = null;
    super.dispose();
  }

  Widget _languages() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final language in ['id', 'en'])
        TextButton(
          key: ValueKey('setup-language-$language'),
          onPressed: () => state.run(() async {
            await context.read<LocaleProvider>().selectLanguage(language);
          }),
          child: Text(language.toUpperCase()),
        ),
    ],
  );
  Future<void> _back() async {
    if (state.busy || _proof != null) return;
    if (state.step > 1) {
      await state.move(state.step == 3 && !adaptive ? 1 : state.step - 1);
    } else {
      await state.run(() async {
        await state.flush();
        await SystemNavigator.pop();
      });
    }
  }

  void _prepareIfComplete(int field) {
    if (_lastEditedPin != field) return;
    final count = state.draft.taskPattern == 3 ? 4 : 2;
    if (_pins.take(count).every((c) => PinBoxes.isComplete(c.text))) {
      _lastEditedPin = null;
      unawaited(_prepare());
    }
  }

  Future<void> _prepare() => state.run(() async {
    _lastEditedPin = null;
    final result = await state.prepare(
      ownerPin: _pins[0].text,
      confirmation: _pins[1].text,
      warehousePin: state.draft.taskPattern == 3 ? _pins[2].text : null,
      warehouseConfirmation: state.draft.taskPattern == 3
          ? _pins[3].text
          : null,
    );
    for (final pin in _pins) {
      pin.clear();
    }
    if (!mounted) return;
    setState(() {
      _recoveryCode = result.recoveryCode;
      _proof = result.proof;
      _showRecovery = _active;
      _visible = false;
    });
  });
  Future<void> _acknowledge() => state.run(() async {
    await state.acknowledge(_proof!);
    if (!mounted) return;
    setState(() {
      _proof = null;
      _recoveryCode = null;
      _redo = false;
    });
  });
  bool get adaptive => state.progress?.adaptiveSetup == true;

  void _chooseTemplate(StoreProfileTemplate template) {
    state.update(
      state.draft.copyWith(
        profileTemplate: template,
        stockMode: template.recommendedStock,
        taskPattern: template.recommendedTasks,
        selfManaged: template.recommendedTasks == 1,
      ),
    );
  }

  Future<void> _finishLocal() async {
    if (state.draft.profileTemplate == null) {
      _chooseTemplate(StoreProfileTemplate.simple);
    }
    await state.run(() async {
      await state.finishWithoutPin();
      if (mounted) widget.onCompleted();
    });
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (state.step == 7 || (adaptive && state.step == 4)) {
      await state.run(() async {
        await state.finish();
        if (mounted) widget.onCompleted();
      });
    } else if (state.step == 3 && !(state.progress?.pinsReady ?? false)) {
      await _prepare();
    } else {
      if (adaptive && state.step == 2 && state.draft.profileTemplate == null) {
        _chooseTemplate(StoreProfileTemplate.simple);
      }
      await state.move(!adaptive && state.step == 1 ? 3 : state.step + 1);
    }
  }

  Future<void> _printer() => state.run(() async {
    // Set only non-secret preference before opening the existing public route.
    await state.flush();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const PrinterSettingsScreen(publicAccess: true),
      ),
    );
  });
  Widget _help(String key) => IconButton(
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: SingleChildScrollView(child: Text(tr(context, key))),
        actions: [
          _languages(),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr(context, 'close')),
          ),
        ],
      ),
    ),
    icon: const Icon(Icons.help_outline),
  );
  Widget _text(
    TextEditingController controller,
    String key,
    ValueChanged<String> changed, {
    int lines = 1,
    int? maxLength,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextField(
      controller: controller,
      enabled: !state.busy,
      maxLines: lines,
      maxLength: maxLength,
      keyboardType: identical(controller, _contact)
          ? TextInputType.phone
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: tr(context, key),
        border: const OutlineInputBorder(),
      ),
      onChanged: changed,
    ),
  );
  Widget _feature(
    String label,
    String help,
    bool checked,
    ValueChanged<bool> change, {
    bool review = false,
  }) => CheckboxListTile(
    title: Text(tr(context, label)),
    secondary: review ? null : _help(help),
    value: checked,
    onChanged: review || state.busy ? null : (value) => change(value!),
  );
  List<Widget> _features({bool review = false}) => [
    _feature(
      'm53SetupWholesale',
      'm53WholesaleHelp',
      state.draft.wholesale,
      (v) => state.update(state.draft.copyWith(wholesale: v)),
      review: review,
    ),
    _feature(
      'm53SetupPackaging',
      'm53SetupPackagingHelp',
      state.draft.packaging,
      (v) => state.update(state.draft.copyWith(packaging: v)),
      review: review,
    ),
    _feature(
      'm53SetupCost',
      'm53CostHelp',
      state.draft.cost,
      (v) => state.update(state.draft.copyWith(cost: v)),
      review: review,
    ),
    _feature(
      'm53SetupBarcode',
      'm53BarcodeHelp',
      state.draft.barcode,
      (v) => state.update(state.draft.copyWith(barcode: v)),
      review: review,
    ),
    _feature(
      'm53SetupExpiry',
      'm53ExpiryHelp',
      state.draft.expiry,
      (v) => state.update(state.draft.copyWith(expiry: v)),
      review: review,
    ),
  ];
  List<Widget> _security() {
    if (_proof != null) {
      return [
        Text(tr(context, 'saveRecoveryCode')),
        Text(tr(context, 'writeThisCodeDownAndStoreIt')),
        if (_showRecovery)
          SelectableText(
            _recoveryCode!,
            key: const ValueKey('setup-recovery-code'),
          )
        else
          TextButton(
            onPressed: () => setState(() => _showRecovery = true),
            child: Text(tr(context, 'm53SetupShowRecovery')),
          ),
        FilledButton(
          key: const ValueKey('setup-recovery-ack'),
          onPressed: state.busy || !_showRecovery ? null : _acknowledge,
          child: Text(tr(context, 'iHaveSavedIt')),
        ),
      ];
    }
    if ((state.progress?.pinsReady ?? false) && !_redo) {
      return [
        Text(tr(context, 'm53SetupPinsReady')),
        TextButton(
          onPressed: state.busy ? null : () => setState(() => _redo = true),
          child: Text(tr(context, 'm53SetupRedoPin')),
        ),
      ];
    }
    final labels = [
      'm53SetupOwnerPin',
      'm53SetupOwnerConfirm',
      'm53WarehousePin',
      'm53SetupWarehouseConfirm',
    ];
    return [
      Text(tr(context, kIsWeb ? 'm56WebPinHelp' : 'm53SetupPinHelp')),
      for (var i = 0; i < (state.draft.taskPattern == 3 ? 4 : 2); i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: KeyedSubtree(
            key: ValueKey('setup-pin-$i'),
            child: PinBoxes(
              controller: _pins[i],
              focusNode: _focus[i],
              label: tr(context, labels[i]),
              enabled: !state.busy,
              visible: _visible,
              autoSubmit: true,
              onChanged: (_) => _lastEditedPin = i,
              onSubmitted: (_) => _prepareIfComplete(i),
            ),
          ),
        ),
      SwitchListTile(
        title: Text(tr(context, 'm53SetupVisiblePin')),
        value: _visible,
        onChanged: state.busy ? null : (v) => setState(() => _visible = v),
      ),
      FilledButton(
        key: const ValueKey('setup-prepare-pin'),
        onPressed: state.busy ? null : _prepare,
        child: Text(tr(context, 'm53SetupPreparePin')),
      ),
    ];
  }

  List<Widget> _adaptiveProfile() {
    final template = state.draft.profileTemplate ?? StoreProfileTemplate.simple;
    final values =
        state.draft.profileValues ?? StoreProfileValues.defaults(template);
    final stock = state.draft.profileTemplate == null
        ? template.recommendedStock
        : state.draft.stockMode;
    return [
      Text(tr(context, 'storeProfileOnboardingHelp')),
      for (final option in StoreProfileTemplate.values)
        ListTile(
          selected: template == option,
          title: Text(profileTitle(context, option)),
          trailing: template == option ? const Icon(Icons.check) : null,
          onTap: state.busy ? null : () => _chooseTemplate(option),
        ),
      DropdownButtonFormField<StockMode>(
        key: ValueKey(stock),
        initialValue: stock,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr(context, 'm53StockMode')),
        items: [
          for (final mode in StockMode.values)
            DropdownMenuItem(
              value: mode,
              child: Text(tr(context, 'm53Stock${mode.name}')),
            ),
        ],
        onChanged: state.busy || state.draft.taskPattern == 3
            ? null
            : (mode) {
                if (mode == null) return;
                state.update(
                  state.draft.copyWith(
                    profileTemplate: template,
                    profileValues: state.draft.profileValues,
                    stockMode: mode,
                  ),
                );
              },
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<int>(
        key: ValueKey(state.draft.taskPattern),
        initialValue: state.draft.taskPattern,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr(context, 'm53TaskPattern')),
        items: [
          for (final role in [1, 2, 3])
            DropdownMenuItem(
              value: role,
              child: Text(tr(context, 'm53Pattern$role')),
            ),
        ],
        onChanged: state.busy
            ? null
            : (role) async {
                if (role == null) return;
                if (role == 3 && stock != StockMode.all) {
                  final allowed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      content: Text(tr(context, 'm53SetupStockRequired')),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(tr(context, 'cancel')),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(tr(context, 'continueAction')),
                        ),
                      ],
                    ),
                  );
                  if (allowed != true || !mounted) return;
                }
                state.update(
                  state.draft.copyWith(
                    profileTemplate: template,
                    profileValues: state.draft.profileValues,
                    taskPattern: role,
                    selfManaged: role == 1,
                    stockMode: role == 3 ? StockMode.all : stock,
                  ),
                );
              },
      ),
      ExpansionTile(
        initiallyExpanded: template == StoreProfileTemplate.custom,
        key: ValueKey('setup-options-${template.name}'),
        title: Text(tr(context, 'm53Features')),
        children: [
          StoreProfileOptions(
            values: values,
            onChanged: state.busy
                ? null
                : (updated) {
                    state.update(
                      state.draft.copyWith(
                        profileTemplate: template,
                        profileValues: updated,
                        stockMode: stock,
                      ),
                    );
                  },
          ),
        ],
      ),
      OutlinedButton(
        onPressed: state.busy
            ? null
            : () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => StoreProfileSimulation(profile: values),
                ),
              ),
        child: Text(tr(context, 'storeProfileSimulation')),
      ),
      if (state.draft.taskPattern == 1) ...[
        Text(tr(context, 'm572DeferPinHelp')),
        Text(tr(context, 'storeProfileLocalOwnerHelp')),
        FilledButton.tonal(
          onPressed: state.busy ? null : _finishLocal,
          child: Text(tr(context, 'storeProfileUseWithoutPin')),
        ),
      ],
    ];
  }

  List<Widget> _body() => switch (state.step) {
    1 => [
      _text(
        _name,
        'storeName',
        (v) => state.update(state.draft.copyWith(name: v)),
        maxLength: 120,
      ),
      if (StoreAddress.supports(state.service.database.schemaVersion))
        StoreAddressCard(
          initialValue: state.draft.storeAddress,
          enabled: !state.busy,
          onChanged: (value) => state.update(state.draft.withAddress(value)),
          onLookupBusy: (busy) => setState(() => _addressLookupBusy = busy),
        )
      else
        _text(
          _address,
          'm53SetupAddress',
          (v) => state.update(state.draft.copyWith(address: v)),
          lines: 3,
          maxLength: StoreAddress.detailLimit,
        ),
      _text(
        _contact,
        'm53SetupContact',
        (v) => state.update(state.draft.copyWith(contact: v)),
        maxLength: 64,
      ),
      if (adaptive && !kIsWeb && Platform.isAndroid)
        for (final fromDrive in [true, false])
          OutlinedButton(
            onPressed: state.busy
                ? null
                : () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OnboardingRestoreScreen(
                        onRestored: widget.onCompleted,
                        fromDrive: fromDrive,
                      ),
                    ),
                  ),
            child: Text(
              tr(
                context,
                fromDrive
                    ? 'storeProfileRestoreDrive'
                    : 'storeProfileRestoreFile',
              ),
            ),
          ),
      if (adaptive && kIsWeb)
        OutlinedButton(
          onPressed: state.busy
              ? null
              : () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const WorkspaceBackupScreen(beforeSetup: true),
                  ),
                ),
          child: Text(tr(context, 'm56WebBackupRestore')),
        ),
    ],
    2 => _adaptiveProfile(),
    3 => _security(),
    4 when adaptive => [Text(tr(context, 'm53SetupPinsReady'))],
    4 => [
      if (state.draft.taskPattern == 3)
        Text(tr(context, 'm53SetupStockRequired'))
      else
        DropdownButtonFormField<StockMode>(
          key: const ValueKey('setup-stock-mode'),
          initialValue: state.draft.stockMode,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr(context, 'm53StockMode')),
          items: [
            for (final mode in StockMode.values)
              DropdownMenuItem(
                value: mode,
                child: Text(tr(context, 'm53Stock${mode.name}')),
              ),
          ],
          onChanged: state.busy
              ? null
              : (v) => state.update(state.draft.copyWith(stockMode: v)),
        ),
      const SizedBox(height: 16),
      Text(tr(context, 'm53StockHelp')),
      Text(tr(context, 'm53CostHelp')),
    ],
    5 => [Text(tr(context, 'm53SetupOptionalFeatures')), ..._features()],
    6 => [
      Text(tr(context, kIsWeb ? 'm56WebNativeOnly' : 'm53SetupPrinterHelp')),
      if (!kIsWeb)
        FilledButton.tonal(
          key: const ValueKey('setup-open-printer'),
          onPressed: state.busy
              ? null
              : () {
                  state.update(state.draft.copyWith(wantsPrinter: true));
                  unawaited(_printer());
                },
          child: Text(tr(context, 'm53SetupOpenPrinter')),
        ),
    ],
    _ => [
      ListTile(
        title: Text(tr(context, 'storeName')),
        subtitle: Text(state.draft.name),
      ),
      if (state.draft.address.trim().isNotEmpty)
        ListTile(
          title: Text(tr(context, 'm53SetupAddress')),
          subtitle: Text(state.draft.address),
        ),
      if (state.draft.contact.trim().isNotEmpty)
        ListTile(
          title: Text(tr(context, 'm53SetupContact')),
          subtitle: Text(state.draft.contact),
        ),
      ListTile(
        title: Text(tr(context, 'm53TaskPattern')),
        subtitle: Text(tr(context, 'm53Pattern${state.draft.taskPattern}')),
      ),
      ListTile(
        title: Text(tr(context, 'm53StockMode')),
        subtitle: Text(tr(context, 'm53Stock${state.draft.stockMode.name}')),
      ),
      Text(tr(context, 'm53SetupPinsReady')),
      ..._features(review: true),
      Text(tr(context, 'm53SetupOffline')),
    ],
  };
  String get _title => switch (state.step) {
    1 => 'm53SetupIdentity',
    2 => 'storeProfileTitle',
    3 => 'm53SetupSecurity',
    4 when adaptive => 'm53SetupReview',
    4 => 'm53StockMode',
    5 => 'm53SetupFeatures',
    6 => 'm53SetupPrinter',
    _ => 'm53SetupReview',
  };
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: state,
    builder: (context, _) => ScreenPrivacy(
      sensitive: state.step == 3 || _proof != null,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) unawaited(_back());
        },
        child: PinKeyIsolation(
          enabled: state.step == 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(tr(context, 'm53SetupTitle')),
              actions: [if (!kIsWeb) const LanWarehouseButton(), _languages()],
            ),
            body: !_active
                ? Center(child: Text(tr(context, 'm53SetupSecurityHidden')))
                : state.progress == null
                ? Center(
                    child: state.error == null
                        ? const CircularProgressIndicator()
                        : Text(tr(context, state.error!)),
                  )
                : Column(
                    children: [
                      if (state.busy) const LinearProgressIndicator(),
                      Expanded(
                        child: SingleChildScrollView(
                          key: ValueKey('setup-step-${state.step}'),
                          padding: const EdgeInsets.all(16),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 640),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    '${tr(context, 'm53SetupStep')} ${adaptive ? state.step : (state.step == 1 ? 1 : state.step - 1)}/${adaptive ? (state.step < 3 ? 2 : 4) : 6}',
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    tr(context, _title),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 16),
                                  ..._body(),
                                  if (state.error != null)
                                    Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Text(
                                        tr(context, state.error!),
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.error,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 16),
                                  if (state.saved)
                                    Text(tr(context, 'm53SetupSaved')),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
            bottomNavigationBar:
                !_active || state.progress == null || _proof != null
                ? null
                : BottomActionBar(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (state.step > 1)
                          TextButton(
                            key: const ValueKey('setup-back'),
                            onPressed: state.busy ? null : _back,
                            child: Text(tr(context, 'm53SetupBack')),
                          ),
                        FilledButton(
                          key: const ValueKey('setup-next'),
                          onPressed:
                              state.busy ||
                                  _addressLookupBusy ||
                                  (state.step == 3 && _redo)
                              ? null
                              : _next,
                          child: Text(
                            tr(
                              context,
                              state.step == 7 || (adaptive && state.step == 4)
                                  ? 'm53SetupFinish'
                                  : adaptive && state.step == 2
                                  ? 'storeProfileContinueWithPin'
                                  : state.step == 6 && !state.draft.wantsPrinter
                                  ? 'm53SetupSkipPrinter'
                                  : 'm53SetupNext',
                            ),
                          ),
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
