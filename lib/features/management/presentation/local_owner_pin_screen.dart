import 'package:flutter/material.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../l10n/localization.dart';
import '../application/management_service.dart';
import 'management_gate.dart';
import 'pin_boxes.dart';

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
  bool busy = false, acknowledged = false;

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
      });
    } on Object catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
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
                Text(tr(context, 'recoveryCode')),
                SelectableText(code),
                CheckboxListTile(
                  value: acknowledged,
                  title: Text(tr(context, 'storeProfileRecoverySaved')),
                  onChanged: busy
                      ? null
                      : (checked) =>
                            setState(() => acknowledged = checked ?? false),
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
              FilledButton(
                onPressed: busy || (proof != null && !acknowledged)
                    ? null
                    : save,
                child: Text(
                  tr(context, proof == null ? 'continueAction' : 'save'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
