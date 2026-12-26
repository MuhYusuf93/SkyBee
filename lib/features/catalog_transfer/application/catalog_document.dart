import 'dart:convert';
import 'dart:typed_data';

import '../../../core/domain/app_error.dart';

enum CatalogCellKind { text, number, date, boolean, error }

final class CatalogCell {
  const CatalogCell(
    this.value, {
    this.kind = CatalogCellKind.text,
    this.formula = false,
  });
  final String value;
  final CatalogCellKind kind;
  final bool formula;
}

final class CatalogRow {
  CatalogRow(this.number, List<CatalogCell?> cells)
    : cells = List.unmodifiable(cells);
  final int number;
  final List<CatalogCell?> cells;

  CatalogCell? at(int index) => index < cells.length ? cells[index] : null;
}

final class CatalogSheet {
  CatalogSheet(this.name, List<CatalogRow> rows)
    : rows = List.unmodifiable(rows);
  final String name;
  final List<CatalogRow> rows;
}

final class CatalogWorkbook {
  const CatalogWorkbook(this.sheets, {this.delimiter});
  final List<CatalogSheet> sheets;
  final String? delimiter;
}

abstract final class CatalogLimits {
  static const fileBytes = 8 * 1024 * 1024;
  static const xmlBytes = 32 * 1024 * 1024;
  static const zipEntries = 192;
  static const sheets = 16;
  static const rows = 50001;
  static const columns = 128;
  static const cells = 700000;
  static const cellLength = 8192;
}

Never invalidCatalog() => throw const AppError('m59InvalidFile');
Never catalogLimit() => throw const AppError('m59FileLimit');

/// A strict delimited reader. The delimiter probe uses the same quote rules
/// as the full pass so separators in multiline text cannot skew the probe.
abstract final class CatalogDelimited {
  static const delimiters = [',', ';', '\t'];

  static CatalogWorkbook read(Uint8List bytes, {String? delimiter}) {
    if (bytes.length > CatalogLimits.fileBytes) catalogLimit();
    final String decoded;
    try {
      decoded = utf8.decode(bytes);
    } on FormatException {
      throw const AppError('m59Encoding');
    }
    final content = decoded.startsWith('\ufeff')
        ? decoded.substring(1)
        : decoded;
    if (content.contains('\u0000')) invalidCatalog();
    if (delimiter != null && !delimiters.contains(delimiter)) invalidCatalog();
    final selected = delimiter ?? _detect(content);
    return CatalogWorkbook([
      CatalogSheet('CSV / TSV', _rows(content, selected)),
    ], delimiter: selected);
  }

  static String _detect(String content) {
    var chosen = ',';
    var best = -1;
    for (final delimiter in delimiters) {
      try {
        final rows = _rows(content, delimiter, sample: true);
        final widths = <int, int>{};
        for (final row in rows) {
          final width = row.cells.length;
          if (width > 1) {
            widths.update(width, (count) => count + 1, ifAbsent: () => 1);
          }
        }
        final score = widths.values.fold(
          0,
          (best, hits) => hits > best ? hits : best,
        );
        if (score > best) {
          chosen = delimiter;
          best = score;
        }
      } on AppError {
        // An incorrect delimiter can make a legal quote appear mid-field.
      }
    }
    return chosen;
  }

  static List<CatalogRow> _rows(
    String content,
    String delimiter, {
    bool sample = false,
  }) {
    final result = <CatalogRow>[];
    var fields = <CatalogCell?>[];
    var field = StringBuffer();
    var quoted = false;
    var closedQuote = false;
    var line = 1;
    var rowLine = 1;
    var count = 0;
    final separator = delimiter.codeUnitAt(0);

    void cell() {
      if (fields.length >= CatalogLimits.columns) catalogLimit();
      final value = field.toString();
      if (++count > CatalogLimits.cells) catalogLimit();
      fields.add(value.isEmpty ? null : CatalogCell(value));
      field = StringBuffer();
      closedQuote = false;
    }

    void row() {
      cell();
      if (fields.any((value) => value?.value.trim().isNotEmpty == true)) {
        if (result.length >= CatalogLimits.rows) catalogLimit();
        result.add(CatalogRow(rowLine, fields));
      }
      fields = <CatalogCell?>[];
    }

    for (var i = 0; i < content.length; i++) {
      final value = content.codeUnitAt(i);
      if (quoted && value == 34) {
        if (i + 1 < content.length && content.codeUnitAt(i + 1) == 34) {
          field.writeCharCode(34);
          i++;
        } else {
          quoted = false;
          closedQuote = true;
        }
      } else if (value == 10 || value == 13) {
        if (value == 13 &&
            i + 1 < content.length &&
            content.codeUnitAt(i + 1) == 10) {
          i++;
        }
        if (quoted) {
          field.writeCharCode(10);
        } else {
          row();
          if (sample && result.length == 24) return result;
          rowLine = line + 1;
        }
        line++;
      } else if (quoted) {
        field.writeCharCode(value);
      } else if (value == separator) {
        cell();
      } else if (value == 34 && field.isEmpty && !closedQuote) {
        quoted = true;
      } else if (closedQuote || value == 34) {
        invalidCatalog();
      } else {
        field.writeCharCode(value);
      }
      if (field.length > CatalogLimits.cellLength) catalogLimit();
    }
    if (quoted) invalidCatalog();
    if (field.isNotEmpty || fields.isNotEmpty || closedQuote) row();
    return result;
  }
}
