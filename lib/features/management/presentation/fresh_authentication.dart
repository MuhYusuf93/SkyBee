import 'package:flutter/material.dart';
import 'pin_screen.dart';
import 'package:provider/provider.dart';
import '../../../l10n/localization.dart';
import '../application/management_service.dart';
import 'management_session_provider.dart';
import 'local_owner_pin_screen.dart';

/// Each sensitive action starts one explicit authentication flow. No widget
/// keeps a PIN or treats elapsed-session grace as fresh authorization.
Future<bool> freshAuthentication(
  BuildContext context,
  String purpose, {
  bool pinOnly = false,
  bool waitForExit = false,
}) async {
  final session = context.read<ManagementSessionProvider?>();
  if (session != null && await session.service.localOwnerMode) {
    if (!context.mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(tr(context, 'storeProfileSensitiveNeedsPin')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'storeProfileSetupPin')),
          ),
        ],
      ),
    );
    if (accepted == true && context.mounted) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => LocalOwnerPinScreen(service: session.service),
        ),
      );
    }
    return false;
  }
  if (!context.mounted) return false;
  final route = MaterialPageRoute<bool>(
    builder: (_) => PinScreen(freshPurpose: purpose, allowBiometrics: !pinOnly),
  );
  final accepted = await Navigator.push<bool>(context, route);
  if (waitForExit) await route.completed;
  return accepted == true;
}
