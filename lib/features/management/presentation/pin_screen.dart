import 'pin_boxes.dart';
import 'owner_pin_recovery.dart';
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'managed_text_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import 'management_session_provider.dart';
import 'management_navigation.dart';
import '../domain/management_role.dart';
import '../../cashier_lock/presentation/cashier_lock_navigator.dart';
import '../../../core/presentation/screen_privacy.dart';

/// PIN setup/access/rotation form. No credentials or SQL in state/Provider.
class PinScreen extends StatefulWidget {
  const PinScreen({
    super.key,
    this.configure = false,
    this.rotate = false,
    this.freshPurpose,
    this.allowBiometrics = true,
    this.role = ManagementRole.owner,
  });
  final bool configure;
  final bool rotate;
  final String? freshPurpose;
  final bool allowBiometrics;
  final ManagementRole role;
  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final _name = TextEditingController(),
      _old = TextEditingController(),
      _pin = TextEditingController(),
      _confirm = TextEditingController();
  final _pinFocus = FocusNode(),
      _oldFocus = FocusNode(),
      _confirmationFocus = FocusNode();
  bool _visible = false, _busy = false, _recovery = false;
  String? _error;
  bool _focusScheduled = false;
  CashierLockNavigator? _cashierNavigator;
  ModalRoute<dynamic>? _route;
  bool get _useBiometrics =>
      widget.allowBiometrics && widget.role == ManagementRole.owner;
  bool get _ordinaryGate =>
      !widget.configure && !widget.rotate && widget.freshPurpose == null;
  void _focusPin() {
    if (mounted && !_busy && (ModalRoute.of(context)?.isCurrent ?? false)) {
      _pinFocus.requestFocus();
    }
  }

  Future<void> _cancelGate() => requestManagementExit(context);

  bool _biometricTried = false, _biometricAvailable = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final controller = context.read<CashierLockNavigator?>();
    if (route != _route || controller != _cashierNavigator) {
      if (_route != null) {
        _cashierNavigator?.unregisterManagementRoute(_route!, this);
      }
      _route = route;
      _cashierNavigator = controller;
      if (route != null) controller?.registerManagementRoute(route, this);
    }
    if (!_focusScheduled) {
      _focusScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!widget.configure && !widget.rotate && widget.allowBiometrics) {
          await _tryBiometrics();
        }
        _focusPin();
      });
    }
    if (!_biometricTried &&
        !widget.configure &&
        !widget.rotate &&
        widget.allowBiometrics) {
      _biometricTried = true;
    }
  }

  Future<void> _tryBiometrics({bool automatic = true}) async {
    if (!_useBiometrics) return;
    if (!mounted || _busy) return;
    try {
      if (await context.read<AppServices>().management.appPinRequired) {
        if (mounted) setState(() => _error = 'm53PinRequired72Hours');
        return;
      }
      if (!mounted) return;
      final status = await context
          .read<AppServices>()
          .management
          .biometricState();
      if (!mounted || !status.enabled || !status.available) return;
      setState(() {
        _busy = true;
        _biometricAvailable = true;
        _error = null;
      });
      final state = context.read<ManagementSessionProvider>();
      final title = tr(
        context,
        widget.freshPurpose == null
            ? 'managementAccess'
            : 'm51FreshAuthentication',
      );
      final alternative = tr(context, 'm51UseAppPin');
      final result = await state.unlockBiometric(
        title: title,
        pinAlternative: alternative,
        freshPurpose: widget.freshPurpose,
      );
      if (!mounted) return;
      if (result) {
        Navigator.pop(context, true);
      } else {
        setState(() => _error = state.error);
      }
    } catch (error) {
      if (mounted && !automatic) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    if (_route != null) {
      _cashierNavigator?.unregisterManagementRoute(_route!, this);
    }
    _name.dispose();
    _old.dispose();
    _pin.dispose();
    _confirm.dispose();
    _pinFocus.dispose();
    _oldFocus.dispose();
    _confirmationFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final pin = _pin.text;
    if (!widget.configure && !widget.rotate && !PinBoxes.isComplete(pin)) {
      _pinFocus.requestFocus();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final services = context.read<AppServices>();
    try {
      if (widget.configure || widget.rotate) {
        final store = widget.configure
            ? _name.text.trim()
            : await services.settings.storeName();
        if (!mounted) return;
        final code = widget.configure
            ? await services.management.configure(
                _name.text,
                _pin.text,
                _confirm.text,
              )
            : await services.management.changePin(
                _old.text,
                _pin.text,
                _confirm.text,
                useRecovery: _recovery,
              );
        if (!mounted) return;
        _pin.clear();
        _confirm.clear();
        _old.clear();
        final created = DateTime.now();
        final databaseGeneration = services.database.generation;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (context) => PinKeyIsolation(
            child: PopScope(
              canPop: false,
              child: AlertDialog(
                content: SizedBox(
                  width: 410,
                  child: SingleChildScrollView(
                    child: OwnerPinRecovery(
                      code: code,
                      store: store ?? tr(context, 'storeName'),
                      created: created,
                      platform: services.backupPlatform,
                      authorized: () =>
                          databaseGeneration == services.database.generation,
                      acknowledgment: (revealed) => FilledButton(
                        onPressed: revealed
                            ? () => Navigator.pop(context)
                            : null,
                        child: Text(tr(context, 'iHaveSavedIt')),
                      ),
                    ),
                  ),
                ),
                actions: const [LanguageButton()],
              ),
            ),
          ),
        );
        if (mounted) Navigator.pop(context, false);
      } else {
        final state = context.read<ManagementSessionProvider>();
        final result = widget.freshPurpose == null
            ? await state.unlock(pin, role: widget.role)
            : await state.reauthenticate(pin, widget.freshPurpose!);
        if (!mounted) return;
        if (result) {
          Navigator.pop(context, true);
        } else {
          setState(() => _error = state.error);
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) {
        if (!widget.configure && !widget.rotate) _pin.clear();
        setState(() => _busy = false);
      }
    }
  }

  Widget _pinField(
    TextEditingController controller,
    String label, {
    bool recovery = false,
  }) => !recovery
      ? PinBoxes(
          controller: controller,
          focusNode: identical(controller, _old)
              ? _oldFocus
              : identical(controller, _confirm)
              ? _confirmationFocus
              : _pinFocus,
          label: label,
          enabled: !_busy,
          visible: _visible,
          autoSubmit:
              !widget.configure &&
              !widget.rotate &&
              identical(controller, _pin),
          onChanged: (_) =>
              context.read<ManagementSessionProvider>().activity(),
          onSubmitted: (_) => _submit(),
        )
      : ManagedTextField(
          focusNode: _oldFocus,
          controller: controller,
          enabled: !_busy,
          obscureText: !_visible,
          keyboardType: TextInputType.text,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        );
  @override
  Widget build(BuildContext context) => ScreenPrivacy(
    child: PopScope(
      canPop: !_ordinaryGate,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _ordinaryGate) _cancelGate();
      },
      child: PinKeyIsolation(
        child: Scaffold(
          appBar: AppBar(
            leading: _ordinaryGate ? BackButton(onPressed: _cancelGate) : null,
            actions: const [LanguageButton()],
            title: Text(
              widget.configure
                  ? tr(context, 'createManagementPin')
                  : widget.rotate
                  ? tr(context, 'changePinOrRecovery')
                  : tr(
                      context,
                      widget.role == ManagementRole.warehouse
                          ? 'm53WarehouseRole'
                          : 'managementAccess',
                    ),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (widget.configure) ...[
                      Text(tr(context, 'createAPinForInventoryAndSettings')),
                      const SizedBox(height: 12),
                      ManagedTextField(
                        controller: _name,
                        decoration: InputDecoration(
                          labelText: tr(context, 'storeName'),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (widget.rotate) ...[
                      SwitchListTile(
                        title: Text(tr(context, 'useRecoveryCode')),
                        value: _recovery,
                        onChanged: _busy
                            ? null
                            : (value) => setState(() => _recovery = value),
                      ),
                      _pinField(
                        _old,
                        _recovery
                            ? tr(context, 'recoveryCode')
                            : tr(context, 'oldPin'),
                        recovery: _recovery,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_biometricAvailable) ...[
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _tryBiometrics(automatic: false),
                        icon: const Icon(Icons.fingerprint),
                        label: Text(tr(context, 'm51UseBiometric')),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _pinFocus.requestFocus(),
                        child: Text(tr(context, 'm51UseAppPin')),
                      ),
                    ],
                    _pinField(
                      _pin,
                      widget.configure || widget.rotate
                          ? tr(context, 'newPin')
                          : tr(context, 'pin'),
                    ),
                    if (widget.configure || widget.rotate) ...[
                      const SizedBox(height: 16),
                      _pinField(_confirm, tr(context, 'confirmNewPin')),
                    ],
                    CheckboxListTile(
                      value: _visible,
                      onChanged: _busy
                          ? null
                          : (value) =>
                                setState(() => _visible = value ?? false),
                      title: Text(tr(context, 'showPin')),
                    ),
                    if (_error != null)
                      Text(
                        message(context, _error!),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Text(
                        _busy
                            ? tr(context, 'checking')
                            : widget.configure || widget.rotate
                            ? tr(context, 'save')
                            : tr(context, 'openManagement'),
                      ),
                    ),
                    if (!widget.configure && !widget.rotate)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const PinScreen(rotate: true),
                                ),
                              ),
                        child: Text(
                          tr(context, 'forgotPinOrChangeRecoveryCode'),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(tr(context, 'theFourDigitPinRestrictsAccessWithin')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
