import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m561_final_ui_cases.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  final history = <String, String>{};
  setUp(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      KasirPlatform.channel,
      (call) async {
        final scope = call.arguments is Map
            ? (call.arguments as Map)['scope'] as String?
            : null;
        return switch (call.method) {
          'settingsHistoryRead' => history[scope],
          'settingsHistoryWrite' =>
            (history[scope!] = (call.arguments as Map)['value'] as String)
                .isNotEmpty,
          _ => throw MissingPluginException(),
        };
      },
    );
  });
  tearDown(() {
    history.clear();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      KasirPlatform.channel,
      null,
    );
  });
  m561FinalUiCases(databaseFactoryFfi);
}
