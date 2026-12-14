import 'package:flutter/material.dart';

import '../../barcode/domain/barcode_camera.dart';
import '../../barcode/presentation/barcode_scanner_screen.dart';

/// Recovery QR stays in the protected scan route until explicitly accepted.
Future<String?> scanBackupRecovery(
  BuildContext context, {
  bool beforeSetup = false,
}) {
  String? scanned;
  return Navigator.of(context).push<String>(
    MaterialPageRoute(
      builder: (scanner) => BarcodeScannerScreen(
        recoveryOnly: true,
        beforeSetupRecovery: beforeSetup,
        lookup: (value, requireIntent) async {
          requireIntent();
          scanned = value;
          return const BarcodeFeedback('m54RecoveryQrReady', success: true);
        },
        onAccepted: () => Navigator.of(scanner).pop(scanned),
      ),
    ),
  );
}
