import 'dart:convert';
import 'dart:io';

import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison_values.dart';

/// Builds the public-page source from the app's mode defaults and translations.
void main(List<String> args) {
  final locales = <String, Object>{};
  final modes = StoreProfileTemplate.values.map(storeModeComparisonValues);
  for (final language in ['id', 'en']) {
    final strings =
        jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
            as Map<String, dynamic>;
    String text(String key) => strings[key] as String;
    locales[language] = {
      'title': text('m572ModeCompare'),
      'policy': text('m572ModePolicies'),
      'help': text('m572ModeChanging'),
      'shortcuts': text('m572PrimaryShortcutHelp'),
      'modes': [
        for (final mode in modes)
          [
            for (final entry in mode.entries)
              [text(entry.key), text(entry.value)],
          ],
      ],
    };
  }
  final output = File('web/operational-modes/data.js');
  final encoded =
      '// Dihasilkan oleh tools/generate_mode_comparison.dart.\n'
      'const modeComparison = ${const JsonEncoder.withIndent('  ').convert(locales)};\n';
  if (args.contains('--check')) {
    if (!output.existsSync() ||
        output.readAsStringSync().replaceAll('\r\n', '\n') != encoded) {
      stderr.writeln('Jalankan dart run tools/generate_mode_comparison.dart.');
      exitCode = 1;
    }
  } else {
    output.writeAsStringSync(encoded);
  }
}
