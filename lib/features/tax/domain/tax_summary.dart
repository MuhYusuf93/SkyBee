import 'dart:convert';
import 'adaptive_tax_engine.dart';

/// Shared plain text for digital, thermal and transaction views. The
/// preference controls extra formula information, never tax disclosure.
Iterable<String> taxLines(
  Iterable<TaxRow> facts,
  bool id,
  String Function(int) money,
) sync* {
  final groups = <String, List<int>>{};
  for (final row in facts) {
    final key = row['snapshot'] as String;
    final info = jsonDecode(key) as TaxRow;
    final rule = TaxRule.read(info['rule'] as TaxRow);
    final mode = info['inclusive'] == true;
    final name = switch (rule.kind) {
      TaxKind.exempt => id ? 'Dibebaskan' : 'Exempt',
      TaxKind.outside => id ? 'Di luar objek' : 'Outside scope',
      TaxKind.zero => id ? 'Tarif nol' : 'Zero-rated',
      TaxKind.notCollected => id ? 'Tidak dipungut' : 'Not collected',
      _ => rule.label,
    };
    final label = rule.bps == 0
        ? name
        : "${mode ? (id ? 'Termasuk' : 'Included') : (id ? 'Tambahan' : 'Added')} $name${rule.effective}";
    final factor = info['detail'] == true && rule.denominator != 1
        ? ' (${rule.bps} bp × ${rule.numerator}/${rule.denominator})'
        : '';
    final admin = row['component'] == 'admin' ? ' · Admin' : '';
    final total = groups.putIfAbsent('$label$factor$admin', () => [0, 0, 0]);
    final embedded = row['included'] as int;
    total[0] += (row['basis'] as int) - embedded;
    total[1] += row['dpp'] as int;
    total[2] += embedded + (row['added'] as int);
  }
  for (final e in groups.entries) {
    yield '${e.key}  ${money(e.value[2])}';
    yield '${id ? "Neto" : "Net"} ${money(e.value[0])} · ${id ? "DPP" : "Base"} ${money(e.value[1])}';
  }
}
