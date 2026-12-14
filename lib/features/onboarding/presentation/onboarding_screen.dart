import 'package:flutter/foundation.dart';
import '../../../core/presentation/bottom_action_bar.dart';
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
import '../../management/presentation/owner_pin_recovery.dart';
import '../../printer/presentation/printer_settings_screen.dart';
import '../../settings/domain/store_feature_policy.dart';
import '../../settings/domain/store_profile.dart';
import '../../settings/presentation/store_profile_screen.dart';
import '../../settings/presentation/store_profile_simulation.dart';
import '../../settings/presentation/store_mode_comparison.dart';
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
  bool _restoring = false;
  int? _lastEditedPin;
  String? _recoveryCode;
  DateTime? _recoveryCreated;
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
    if (_restoring) {
      setState(() => _restoring = false);
      return;
    }
    if (state.step > 1) {
      if (state.step == 3) {
        for (final pin in _pins) {
          pin.clear();
        }
        _redo = false;
        _visible = false;
      }
      await state.move(switch (state.step) {
        3 when !adaptive => 1,
        4 when adaptive && state.draft.deferOwnerPin => 2,
        _ => state.step - 1,
      });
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
      _recoveryCreated = DateTime.now();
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
      _recoveryCreated = null;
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

  Future<void> _reviewWithoutPin() async {
    if (state.draft.profileTemplate == null) {
      _chooseTemplate(StoreProfileTemplate.simple);
    }
    state.update(state.draft.copyWith(deferOwnerPin: true));
    await state.move(4);
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (state.step == 7 || (adaptive && state.step == 4)) {
      await state.run(() async {
        if (adaptive && state.draft.deferOwnerPin) {
          await state.finishWithoutPin();
        } else {
          await state.finish();
        }
        if (mounted) widget.onCompleted();
      });
    } else if (state.step == 3 && !(state.progress?.pinsReady ?? false)) {
      await _prepare();
    } else {
      if (adaptive && state.step == 2 && state.draft.profileTemplate == null) {
        _chooseTemplate(StoreProfileTemplate.simple);
      }
      if (adaptive && state.step == 2 && state.draft.deferOwnerPin) {
        state.update(state.draft.copyWith(deferOwnerPin: false));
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
        OwnerPinRecovery(
          code: _recoveryCode!,
          store: state.draft.name,
          created: _recoveryCreated!,
          initiallyVisible: _showRecovery,
          codeKey: const ValueKey('setup-recovery-code'),
          platform: context.read<AppServices>().backupPlatform,
          authorized: () =>
              _proof?.databaseGeneration == state.service.database.generation,
          acknowledgment: (revealed) => FilledButton(
            key: const ValueKey('setup-recovery-ack'),
            onPressed: state.busy || !revealed ? null : _acknowledge,
            child: Text(tr(context, 'iHaveSavedIt')),
          ),
        ),
      ];
    }
    if ((state.progress?.pinsReady ?? false) && !_redo) {
      return [
        Text(tr(context, 'm572SetupPinReady')),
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
      const StoreModeComparisonButton(),
      if (state.draft.taskPattern == 1) ...[
        Text(tr(context, 'm572DeferPinHelp')),
        Text(tr(context, 'storeProfileLocalOwnerHelp')),
        FilledButton.tonal(
          onPressed: state.busy ? null : _reviewWithoutPin,
          child: Text(tr(context, 'storeProfileUseWithoutPin')),
        ),
      ],
    ];
  }

  Widget _entryCard(bool restore, String title, String subtitle) => Card(
    child: ListTile(
      selected: _restoring == restore,
      leading: Icon(
        _restoring == restore
            ? Icons.radio_button_checked
            : Icons.radio_button_off,
      ),
      title: Text(tr(context, title)),
      subtitle: Text(tr(context, subtitle)),
      onTap: state.busy
          ? null
          : () {
              FocusScope.of(context).unfocus();
              setState(() {
                if (_restoring != restore) {
                  _restoring = restore;
                  _addressLookupBusy = false;
                }
              });
            },
    ),
  );

  List<Widget> _restoreSources() => [
    if (!kIsWeb && Platform.isAndroid)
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
    if (kIsWeb)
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
    if (!kIsWeb && !Platform.isAndroid)
      Text(tr(context, 'm572SetupRestoreUnavailable')),
  ];

  Widget _reviewRow(String label, String value, {int? edit}) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(tr(context, label)),
    subtitle: Text(
      value.trim().isEmpty ? tr(context, 'm572SetupUnset') : value,
    ),
    trailing: edit == null
        ? null
        : IconButton(
            tooltip: '${tr(context, 'edit')} · ${tr(context, label)}',
            onPressed: state.busy ? null : () => state.move(edit),
            icon: const Icon(Icons.edit_outlined),
          ),
  );

  List<Widget> _review() {
    final draft = state.draft;
    final template = draft.profileTemplate;
    final values = template == null
        ? null
        : draft.profileValues ?? StoreProfileValues.defaults(template);
    return [
      _reviewRow('storeName', draft.name, edit: 1),
      _reviewRow('m53SetupAddress', draft.address, edit: 1),
      _reviewRow('m53SetupContact', draft.contact, edit: 1),
      if (template != null)
        _reviewRow(
          'storeProfileTitle',
          profileTitle(context, template),
          edit: 2,
        ),
      _reviewRow(
        'm53TaskPattern',
        tr(context, 'm53Pattern${draft.taskPattern}'),
        edit: adaptive ? 2 : null,
      ),
      _reviewRow(
        'm53StockMode',
        tr(context, 'm53Stock${draft.stockMode.name}'),
        edit: adaptive ? 2 : 4,
      ),
      _reviewRow(
        'm53SetupSecurity',
        tr(
          context,
          draft.deferOwnerPin
              ? 'm572SetupPinDeferred'
              : draft.taskPattern == 3
              ? 'm572SetupBothPinsReady'
              : 'm572SetupPinReady',
        ),
        edit: draft.deferOwnerPin ? 2 : 3,
      ),
      if (values != null) ...[
        _reviewRow(
          'storeProfileIdentity',
          identityTitle(context, values.identity),
        ),
        ExpansionTile(
          title: Text(tr(context, 'm53Features')),
          children: [
            for (final (label, enabled, _) in profileControls(values))
              _reviewRow(
                label,
                tr(context, enabled ? 'm572SetupOn' : 'm572SetupOff'),
              ),
          ],
        ),
      ] else ...[
        ..._features(review: true),
        if (!kIsWeb)
          _reviewRow(
            'm53SetupPrinter',
            tr(
              context,
              draft.wantsPrinter ? 'm572SetupPrinterOpened' : 'm572SetupUnset',
            ),
            edit: 6,
          ),
      ],
    ];
  }

  List<Widget> _body() => switch (state.step) {
    1 => [
      _entryCard(false, 'm572SetupNew', 'm572SetupNewHelp'),
      _entryCard(true, 'm572SetupExisting', 'm572SetupExistingHelp'),
      const SizedBox(height: 12),
      if (_restoring)
        ..._restoreSources()
      else ...[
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
      ],
    ],
    2 => _adaptiveProfile(),
    3 => _security(),
    4 when adaptive => _review(),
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
    _ => _review(),
  };
  String _title(int step) => switch (step) {
    1 => 'm53SetupIdentity',
    2 => 'm572SetupChooseMode',
    3 => 'm53SetupSecurity',
    4 when adaptive => 'm53SetupReview',
    4 => 'm53StockMode',
    5 => 'm53SetupFeatures',
    6 => 'm53SetupPrinter',
    _ => 'm53SetupReview',
  };

  Widget _stepper() {
    final steps = adaptive
        ? [1, 2, if (!state.draft.deferOwnerPin) 3, 4]
        : [1, 3, 4, 5, 6, 7];
    final current = state.step;
    final colors = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (index, step) in steps.indexed)
          Semantics(
            selected: step == current,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: step == current
                    ? colors.primaryContainer
                    : colors.surfaceContainer,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: Text(
                  '${index + 1} · ${tr(context, _title(step))}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
          ),
      ],
    );
  }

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
              actions: [_languages()],
            ),
            body: !_active && _proof == null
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
                                  if (!_restoring) ...[
                                    _stepper(),
                                    const SizedBox(height: 12),
                                  ],
                                  Text(
                                    tr(
                                      context,
                                      _restoring
                                          ? 'm572SetupRestoreSource'
                                          : _title(state.step),
                                    ),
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
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
            bottomNavigationBar:
                !_active ||
                    state.progress == null ||
                    _proof != null ||
                    _restoring
                ? null
                : BottomActionBar(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.showSaved)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              tr(context, 'm572SetupSaved'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        Wrap(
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
                                  state.step == 7 ||
                                          (adaptive && state.step == 4)
                                      ? 'm53SetupFinish'
                                      : adaptive && state.step == 2
                                      ? 'storeProfileContinueWithPin'
                                      : state.step == 6 &&
                                            !state.draft.wantsPrinter
                                      ? 'm53SetupSkipPrinter'
                                      : 'm53SetupNext',
                                ),
                              ),
                            ),
                          ],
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
