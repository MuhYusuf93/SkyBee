import '../../settings/presentation/settings_focus.dart';
import 'dart:async';

import '../../cashier_lock/presentation/cashier_lock_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../application/management_service.dart';
import '../application/employee_access_attempts.dart';
import '../application/strong_biometrics.dart';
import '../domain/session_policy.dart';
import 'fresh_authentication.dart';
import 'local_owner_pin_screen.dart';
import 'management_gate.dart';
import 'pin_screen.dart';
import '../../../core/presentation/form_exit_guard.dart';

final class SecuritySettingsProvider extends ChangeNotifier {
  SecuritySettingsProvider(this.service) {
    _sessions = service.sessionChanges.listen((_) => unawaited(_refreshMode()));
  }
  final ManagementService service;
  late final StreamSubscription<int> _sessions;
  SessionPolicy current = SessionPolicy.legacy,
      selected = SessionPolicy.immediate;
  BiometricState? biometric;
  bool busy = false, _disposed = false;
  bool? localOwner;
  PinFreeRoleSettings? pinFree;
  String? message;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() => run(() async {
    service.requireAccess();
    current = await service.loadSessionPolicy();
    await _refreshMode();
    selected = current == SessionPolicy.legacy
        ? SessionPolicy.immediate
        : current;
    if (service.database.schemaVersion < 59) {
      biometric = await service.biometricState();
    }
    service.requireAccess();
  });

  /// Credential changes revoke the old grant. Refresh under the next owner
  /// grant so both the label and available action follow persisted settings.
  Future<void> _refreshMode() async {
    localOwner = null;
    pinFree = null;
    if (_disposed || service.database.schemaVersion < 59) return;
    final generation = service.generation;
    final databaseGeneration = service.database.generation;
    _notify();
    if (!service.isUnlocked) return;
    try {
      final mode = await service.localOwnerMode;
      final roleSettings = !mode && service.supportsPinFreeRoleEntry
          ? await service.readPinFreeRoleSettings()
          : null;
      final biometricState = await service.biometricState();
      service.requireAccess();
      if (_disposed ||
          generation != service.generation ||
          databaseGeneration != service.database.generation) {
        return;
      }
      localOwner = mode;
      pinFree = roleSettings;
      biometric = biometricState;
    } on Object catch (error) {
      if (_disposed ||
          generation != service.generation ||
          databaseGeneration != service.database.generation) {
        return;
      }
      message = safeError(error);
    }
    _notify();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy || _disposed) return;
    busy = true;
    message = null;
    _notify();
    try {
      await action();
    } catch (e) {
      if (!_disposed) message = safeError(e);
    } finally {
      busy = false;
      _notify();
    }
  }

  void select(SessionPolicy value) {
    selected = value;
    _notify();
  }

  Future<void> save() => run(() async {
    await service.saveSessionPolicy(selected);
    current = selected;
    message = 'm5SettingsSaved';
  });
  Future<void> biometricChange(bool value, String title, String negative) =>
      run(() async {
        await service.setBiometrics(
          value,
          title: title,
          pinAlternative: negative,
        );
        biometric = await service.biometricState();
        message = 'm5SettingsSaved';
      });

  Future<void> changePinFreeEntry(ManagementRole role, bool enabled) async {
    await service.setPinFreeRoleEntry(role, enabled);
    await _refreshMode();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_sessions.cancel());
    super.dispose();
  }
}

class SecuritySettingsScreen extends StatelessWidget {
  const SecuritySettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) =>
        SecuritySettingsProvider(context.read<AppServices>().management)
          ..load(),
    child: const _SecuritySettingsBody(),
  );
}

class _SecuritySettingsBody extends StatelessWidget {
  const _SecuritySettingsBody();

  String _roleAction(ManagementRole role, bool enabled) => switch ((
    role,
    enabled,
  )) {
    (ManagementRole.owner, false) => 'managementOwnerStartWithoutPin',
    (ManagementRole.owner, true) => 'managementOwnerRequirePin',
    (ManagementRole.warehouse, false) => 'managementWarehouseStartWithoutPin',
    (ManagementRole.warehouse, true) => 'managementWarehouseRequirePin',
  };

  Future<void> _changePinFreeAccess(
    BuildContext context,
    SecuritySettingsProvider state,
    ManagementRole role,
    bool enabled,
  ) => state.run(() async {
    if (!enabled) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: Text(tr(dialog, _roleAction(role, enabled))),
          content: Text(tr(dialog, 'managementPinFreeConfirmation')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(tr(dialog, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(tr(dialog, 'continueAction')),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    if (!await freshAuthentication(
          context,
          PinFreeRoleAccess.freshPurpose,
          pinOnly: true,
          waitForExit: true,
        ) ||
        !context.mounted) {
      return;
    }
    await state.changePinFreeEntry(role, !enabled);
  });

  Widget _pinFreeTile(
    BuildContext context,
    SecuritySettingsProvider state,
    ManagementRole role,
    bool? enabled,
  ) => ListTile(
    title: Text(tr(context, _roleAction(role, enabled == true))),
    subtitle: switch (enabled) {
      true => Text(tr(context, 'managementPinFreeActive')),
      null => Text(tr(context, 'm53WarehouseNotConfigured')),
      false => null,
    },
    isThreeLine: enabled != false,
    enabled: enabled != null && !state.busy,
    onTap: enabled == null || state.busy
        ? null
        : () => _changePinFreeAccess(context, state, role, enabled),
  );

  String policyLabelKey(SessionPolicy policy) => switch (policy) {
    SessionPolicy.legacy || SessionPolicy.immediate => 'm51SessionImmediate',
    SessionPolicy.oneMinute => 'm51Session1',
    SessionPolicy.fiveMinutes => 'm51Session5',
    SessionPolicy.fifteenMinutes => 'm51Session15',
  };
  @override
  Widget build(BuildContext context) {
    final state = context.watch<SecuritySettingsProvider>();
    final ownerPinFocus =
        SettingsFocus.of(context) == 'security.owner.pinSetup';
    return ManagementGate(
      child: FormExitGuard(
        dirty:
            state.selected !=
            (state.current == SessionPolicy.legacy
                ? SessionPolicy.immediate
                : state.current),
        child: Scaffold(
          appBar: AppBar(title: Text(tr(context, 'm51Security'))),
          body: SafeArea(
            child: ListView(
              scrollCacheExtent: SettingsFocus.of(context) == null
                  ? null
                  : const ScrollCacheExtent.pixels(2000),
              padding: const EdgeInsets.all(20),
              children: [
                if (state.busy) const LinearProgressIndicator(),
                if (state.message != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(message(context, state.message!)),
                  ),
                if (ownerPinFocus &&
                    (state.localOwner == false ||
                        state.service.database.schemaVersion < 59))
                  SettingsAnchor(
                    id: 'security.owner.pinSetup',
                    child: ListTile(
                      title: Text(tr(context, 'changePinOrRenewRecoveryCode')),
                      subtitle: Text(tr(context, 'settingsOwnerPinConfigured')),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: state.busy
                          ? null
                          : () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const PinScreen(rotate: true),
                              ),
                            ),
                    ),
                  ),
                if (ownerPinFocus &&
                    state.localOwner == null &&
                    !state.busy &&
                    state.service.database.schemaVersion >= 59)
                  TextButton(
                    onPressed: state.load,
                    child: Text(tr(context, 'tryAgain')),
                  ),
                if (state.localOwner == true)
                  SettingsAnchor(
                    id: 'security.owner.pinSetup',
                    child: ListTile(
                      title: Text(tr(context, 'storeProfileSetupPin')),
                      subtitle: Text(tr(context, 'managementPinFreeActive')),
                      onTap: state.busy
                          ? null
                          : () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    LocalOwnerPinScreen(service: state.service),
                              ),
                            ),
                    ),
                  ),
                if (state.pinFree case final roles?) ...[
                  _pinFreeTile(
                    context,
                    state,
                    ManagementRole.owner,
                    roles.owner,
                  ),
                  _pinFreeTile(
                    context,
                    state,
                    ManagementRole.warehouse,
                    roles.warehouse,
                  ),
                ],
                ListTile(
                  title: Text(tr(context, 'm53CashierLockSettings')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: state.busy
                      ? null
                      : () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => const CashierLockSettingsScreen(),
                          ),
                        ),
                ),
                Text(tr(context, 'm51SessionHelp')),
                Text(
                  '${tr(context, 'm51CurrentPolicy')}: ${tr(context, policyLabelKey(state.current))}',
                ),
                if (state.current == SessionPolicy.legacy)
                  Text(tr(context, 'm51LegacyPolicy')),
                SettingsAnchor(
                  id: 'security.session',
                  child: DropdownButtonFormField<SessionPolicy>(
                    initialValue: state.selected,
                    decoration: InputDecoration(
                      labelText: tr(context, 'm51SessionPolicy'),
                    ),
                    isExpanded: true,
                    items: [
                      for (final policy in SessionPolicy.values.where(
                        (v) => v != SessionPolicy.legacy,
                      ))
                        DropdownMenuItem(
                          value: policy,
                          child: Text(
                            tr(context, policyLabelKey(policy)),
                            maxLines: 2,
                          ),
                        ),
                    ],
                    onChanged: state.busy
                        ? null
                        : (v) {
                            if (v != null) state.select(v);
                          },
                  ),
                ),
                FilledButton(
                  onPressed: state.busy
                      ? null
                      : () async {
                          if (await freshAuthentication(
                                context,
                                'security',
                                pinOnly: true,
                              ) &&
                              context.mounted) {
                            await state.save();
                          }
                        },
                  child: Text(tr(context, 'save')),
                ),
                const Divider(),
                for (final target in EmployeeAccessTarget.values)
                  OutlinedButton(
                    key: ValueKey('employee-unlock-${target.name}'),
                    onPressed: state.busy
                        ? null
                        : () async {
                            if (await freshAuthentication(
                                  context,
                                  'security',
                                  pinOnly: true,
                                ) &&
                                context.mounted) {
                              await state.run(
                                () =>
                                    state.service.unlockEmployeeAccess(target),
                              );
                            }
                          },
                    child: SettingsAnchor(
                      id: 'security.unblock.${target.name}',
                      child: Text(
                        tr(
                          context,
                          target == EmployeeAccessTarget.cashier
                              ? 'm54UnlockCashier'
                              : 'm54UnlockWarehouse',
                        ),
                      ),
                    ),
                  ),
                Text(tr(context, 'm51BiometricHelp')),
                if (state.biometric?.available == false)
                  Text(tr(context, 'm51BiometricUnavailable')),
                SwitchListTile(
                  title: SettingsAnchor(
                    id: 'security.biometric',
                    child: Text(tr(context, 'm51UseBiometric')),
                  ),
                  value:
                      state.localOwner != true &&
                      state.biometric?.enabled == true,
                  onChanged:
                      state.busy ||
                          state.localOwner == true ||
                          (state.biometric?.available != true &&
                              state.biometric?.enabled != true)
                      ? null
                      : (value) async {
                          if (value) {
                            final accepted = await showDialog<bool>(
                              context: context,
                              builder: (dialog) => AlertDialog(
                                title: Text(tr(context, 'm51UseBiometric')),
                                content: Text(tr(context, 'm51BiometricHelp')),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialog, false),
                                    child: Text(tr(context, 'cancel')),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(dialog, true),
                                    child: Text(tr(context, 'm5Confirm')),
                                  ),
                                ],
                              ),
                            );
                            if (accepted != true || !context.mounted) return;
                          }
                          if (!await freshAuthentication(
                                context,
                                'security',
                                pinOnly: true,
                              ) ||
                              !context.mounted) {
                            return;
                          }
                          await state.biometricChange(
                            value,
                            tr(context, 'm51UseBiometric'),
                            tr(context, 'm51UseAppPin'),
                          );
                        },
                ),
                Text(tr(context, 'm51UseAppPin')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
