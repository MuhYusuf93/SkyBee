import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../l10n/localization.dart';
import '../application/management_service.dart';
import 'management_gate.dart';
import 'pin_boxes.dart';
import 'owner_pin_recovery.dart';

/// Prepares a verifier, then commits only after explicit recovery acknowledgement.
/// Exiting or losing the management session discards the preparation.
class LocalOwnerPinScreen extends StatefulWidget {
  const LocalOwnerPinScreen({super.key, required this.service});
  final ManagementService service;

  @override
  State<LocalOwnerPinScreen> createState() => _LocalOwnerPinScreenState();
}

class _LocalOwnerPinScreenState extends State<LocalOwnerPinScreen> {
  final pin = TextEditingController(), confirmation = TextEditingController();
  final pinFocus = FocusNode(), confirmationFocus = FocusNode();
  LocalOwnerPinPreparation? proof;
  String? recovery, error;
  String? _store;
  DateTime? _created;
  late final StreamSubscription<int> _session;
  bool busy = false, acknowledged = false;

  @override
  void initState() {
    super.initState();
    _session = widget.service.sessionChanges.listen((_) {
      if (!mounted) return;
      if (proof case final prepared?
          when !widget.service.hasLocalOwnerPinPreparation(prepared)) {
        setState(() {
          proof = null;
          recovery = null;
          acknowledged = false;
          error = 'sessionLockedEnterPinAgain';
        });
      }
    });
  }

  Future<void> save() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (proof case final prepared?) {
        if (!acknowledged) return;
        await widget.service.finishLocalOwnerPin(prepared);
        if (mounted) Navigator.pop(context);
        return;
      }
      final store = await context.read<AppServices>().settings.storeName();
      if (!mounted) return;
      final prepared = await widget.service.prepareLocalOwnerPin(
        pin.text,
        confirmation.text,
      );
      if (!mounted) {
        widget.service.discardLocalOwnerPin(prepared.proof);
        return;
      }
      pin.clear();
      confirmation.clear();
      setState(() {
        proof = prepared.proof;
        recovery = prepared.recoveryCode;
        _store = store;
        _created = DateTime.now();
      });
    } on Object catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    unawaited(_session.cancel());
    if (proof case final prepared?) {
      widget.service.discardLocalOwnerPin(prepared);
    }
    pin.dispose();
    confirmation.dispose();
    pinFocus.dispose();
    confirmationFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: ScreenPrivacy(
      sensitive: true,
      child: PinKeyIsolation(
        child: Scaffold(
          appBar: AppBar(title: Text(tr(context, 'storeProfileSetupPin'))),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (recovery case final code?) ...[
                OwnerPinRecovery(
                  code: code,
                  store: _store ?? tr(context, 'storeName'),
                  created: _created!,
                  platform: context.read<AppServices>().backupPlatform,
                  authorized: () =>
                      widget.service.isUnlocked &&
                      proof != null &&
                      widget.service.hasLocalOwnerPinPreparation(proof!),
                  acknowledgment: (revealed) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CheckboxListTile(
                        value: acknowledged,
                        title: Text(tr(context, 'storeProfileRecoverySaved')),
                        onChanged: busy || !revealed
                            ? null
                            : (checked) => setState(
                                () => acknowledged = checked ?? false,
                              ),
                      ),
                      FilledButton(
                        onPressed: busy || !revealed || !acknowledged
                            ? null
                            : save,
                        child: Text(tr(context, 'save')),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                PinBoxes(
                  controller: pin,
                  focusNode: pinFocus,
                  label: 'PIN',
                  enabled: !busy,
                  visible: false,
                  onChanged: (_) {},
                ),
                PinBoxes(
                  controller: confirmation,
                  focusNode: confirmationFocus,
                  label: tr(context, 'storeProfileConfirmPin'),
                  enabled: !busy,
                  visible: false,
                  onChanged: (_) {},
                ),
              ],
              if (error != null) Text(tr(context, error!)),
              if (busy) const LinearProgressIndicator(),
              if (proof == null)
                FilledButton(
                  onPressed: busy ? null : save,
                  child: Text(tr(context, 'continueAction')),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
