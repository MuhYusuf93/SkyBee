import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_M5164_READ_IWARE_IDENTITY')) {
    throw StateError('Isolated printer identity fixture required');
  }
  test('Reads optional identity or status from the paired Iware', () async {
    final identity = await const MethodChannel(
      'kasir_app/fixture_printer_identity',
    ).invokeMapMethod<String, String?>('readIwareIdentity');
    expect(
      identity?.keys,
      anyOf(
        unorderedEquals(['firmware', 'model']),
        unorderedEquals(['tsplStatus']),
      ),
    );
    debugPrint('M5164_PRINTER_IDENTITY ${jsonEncode(identity)}');
  });
}
