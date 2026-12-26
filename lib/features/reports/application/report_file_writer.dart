import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:isolate';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

/// Flat CSV and typed SpreadsheetML. Rows flush every SQL page, not per book.
final class ReportFileWriter {
  ReportFileWriter(this.directory, this.xlsx, {List<String>? fieldKeys})
    : fieldKeys = List.unmodifiable(fieldKeys ?? columns),
      _csv = null;
  ReportFileWriter.browserCsv({List<String>? fieldKeys})
    : directory = null,
      xlsx = false,
      fieldKeys = List.unmodifiable(fieldKeys ?? columns),
      _csv = StringBuffer();

  final Directory? directory;
  final StringBuffer? _csv;

  final bool xlsx;
  final List<String> fieldKeys;
  final List<String> sheets = [];
  String? filename;
  String? firstSheet;
  List<ReportColumn>? _table;
  bool _filter = false;
  IOSink? _sink;
  int _row = 0;
  List<String> _sheetColumns = const [];
  static const columns = [
    'section',
    'event_id',
    'sale_id',
    'created_utc',
    'kind',
    'origin',
    'reversed',
    'currency',
    'scale',
    'amount_minor',
    'amount_decimal',
    'cost_micros',
    'cost_status',
    'customer',
    'reason',
    'product_id',
    'sku',
    'barcode',
    'name',
    'quantity',
    'price_minor',
    'pricing_mode',
    'stock_tracking',
    'cost_basis',
    'gross_minor',
    'discount_minor',
    'loyalty_discount_minor',
    'loyalty_points_redeemed',
    'loyalty_points',
    'member_id',
    'tier',
    'pending_points',
    'loyalty_balance',
    'promo_snapshot',
    'stock_pcs',
    'pcs_per_pack',
    'base_unit',
    'pack_label',
    'size_milli',
    'size_unit',
    'shelf',
    'note',
    'archived',
    'metric',
    'value',
    'unit',
    'zone',
    'period_start_utc',
    'period_end_exclusive_utc',
    'captured_utc',
    'bucket_first_local',
    'bucket_last_local',
    'gross_profit_micros',
    'write_down_micros',
    'known_sales_minor',
    'unknown_sales_minor',
    'known_cost_micros',
    'partial_profit_micros',
    'coverage_percent',
    'known_activity_minor',
    'sales_activity_minor',
    'group_id',
    'stock_base_quantity',
    'original_utc',
    'tax_classification',
    'tax_rule_id',
    'tax_revision',
    'tax_window_start',
    'tax_component',
    'tax_bps',
    'tax_numerator',
    'tax_denominator',
    'tax_net_minor',
    'tax_dpp_minor',
    'tax_included_minor',
    'tax_added_minor',
    'tax_rounding_minor',
    'tax_net_before_rounding_minor',
    'tax_proceeds_minor',
    'tax_payable_minor',
  ];
  static final _csvFormula = RegExp(r'^[\s\x00-\x1f]*[=+\-@]|^[\t\r\n]');
  static final _xmlControl = RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]');

  static String csv(Object? value) {
    var text = value?.toString() ?? '';
    // CSV has no cell types. Neutralize leading formula/control characters;
    // consumers must import identifier/money columns as text to retain zeros.
    if (value is String && _csvFormula.hasMatch(text)) {
      text = "'$text";
    }
    return '"${text.replaceAll('"', '""')}"';
  }

  static String xml(String value) => value
      .replaceAll(_xmlControl, '\uFFFD')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
  Future<void> start(
    String name, {
    List<ReportColumn>? table,
    bool filter = true,
  }) async {
    if (_csv case final buffer?) {
      if (buffer.isEmpty) {
        buffer.write('\uFEFF');
        _write(fieldKeys);
      }
      return;
    }
    if (xlsx) {
      await endSheet();
      sheets.add(name);
      _table = table;
      _filter = table != null && filter;
      _row = 0;
      _sheetColumns = List.generate(
        table?.length ?? fieldKeys.length,
        (index) => _columnName(index + 1),
      );
      _sink = File(
        p.join(directory!.path, 'sheet${sheets.length}.xml'),
      ).openWrite();
      _sink!.write(
        '<?xml version="1.0" encoding="UTF-8"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
      );
      if (table != null) {
        _sink!.write(
          '<sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><cols>',
        );
        for (var i = 0; i < table.length; i++) {
          final column = table[i];
          final width = (column.width ?? column.label.length + 4).clamp(15, 45);
          _sink!.write(
            '<col min="${i + 1}" max="${i + 1}" width="$width" customWidth="1"/>',
          );
        }
        _sink!.write('</cols>');
      }
      _sink!.write('<sheetData>');
      _write(table?.map((column) => column.label).toList() ?? fieldKeys);
    } else if (_sink == null) {
      _sink = File(p.join(directory!.path, 'report.csv')).openWrite();
      _sink!.write('\uFEFF');
      _write(fieldKeys);
    }
  }

  void add(Map<String, Object?> row) => _write(
    _table?.map((column) => row[column.key]).toList() ??
        fieldKeys.map((key) => row[key]).toList(),
  );

  static String _columnName(int index) {
    var column = '';
    while (index > 0) {
      index--;
      column = '${String.fromCharCode(65 + index % 26)}$column';
      index ~/= 26;
    }
    return column;
  }

  void _write(List<Object?> values) {
    if (!xlsx) {
      final line = '${values.map(csv).join(',')}\r\n';
      if (_csv case final buffer?) {
        if (buffer.length + line.length > 8 * 1024 * 1024) {
          throw StateError('browserCsvLimit');
        }
        buffer.write(line);
      } else {
        _sink!.write(line);
      }
      return;
    }
    if (++_row > 1048576) {
      throw StateError('reportSheetLimit');
    }
    // One bounded row per sink write avoids re-encoding and scheduling I/O
    // for each XML cell while keeping the protected snapshot paged.
    final line = StringBuffer('<row r="$_row">');
    for (var n = 0; n < values.length; n++) {
      final col = _sheetColumns[n];
      final value = values[n];
      if (value is ReportNumber) {
        line.write(
          '<c r="$col$_row" s="${value.style}" t="n"><v>${value.value}</v></c>',
        );
      } else if (value is int && value.abs() <= 999999999999999) {
        line.write('<c r="$col$_row" t="n"><v>$value</v></c>');
      } else if (value == null && _table != null) {
        continue;
      } else {
        final style = _table != null && _row == 1 ? ' s="4"' : '';
        line.write(
          '<c r="$col$_row"$style t="inlineStr"><is><t xml:space="preserve">${xml(value?.toString() ?? '')}</t></is></c>',
        );
      }
    }
    line.write('</row>');
    _sink!.write(line.toString());
  }

  Future<void> flush() async => _sink?.flush();
  Future<void> endSheet() async {
    if (_sink == null) return;
    if (xlsx) {
      _sink!.write('</sheetData>');
      if (_filter) {
        _sink!.write(
          '<autoFilter ref="A1:${_columnName(_table!.length)}$_row"/>',
        );
      }
      _sink!.write('</worksheet>');
    }
    await _sink!.flush();
    await _sink!.close();
    _sink = null;
  }

  Uint8List browserBytes() => utf8.encode(_csv!.toString());

  Future<File> finish() async {
    await endSheet();
    if (!xlsx) return File(p.join(directory!.path, 'report.csv'));
    final root = directory!.path, names = List<String>.of(sheets);
    final front = firstSheet;
    final order = <int>[
      if (front != null) names.indexOf(front) + 1,
      for (var i = 0; i < names.length; i++)
        if (names[i] != front) i + 1,
    ];
    final output = p.join(root, filename ?? 'report.xlsx');
    // Store streaming file entries: no complete XML/workbook is held in RAM.
    // ZIP runs off the UI isolate; OpenXML uses explicit cell types, no formulas.
    await Isolate.run(() async {
      const rel =
          'http://schemas.openxmlformats.org/package/2006/relationships';
      const office =
          'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
      final parts = <String, String>{
        '[Content_Types].xml':
            '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>${[for (var i = 1; i <= names.length; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}</Types>',
        '_rels/.rels':
            '<Relationships xmlns="$rel"><Relationship Id="r1" Type="$office/officeDocument" Target="xl/workbook.xml"/></Relationships>',
        'xl/workbook.xml':
            '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="$office"><bookViews><workbookView activeTab="0"/></bookViews><sheets>${[for (final i in order) '<sheet name="${xml(names[i - 1])}" sheetId="$i" r:id="r$i"/>'].join()}</sheets></workbook>',
        'xl/_rels/workbook.xml.rels':
            '<Relationships xmlns="$rel">${[for (var i = 1; i <= names.length; i++) '<Relationship Id="r$i" Type="$office/worksheet" Target="worksheets/sheet$i.xml"/>'].join()}<Relationship Id="styles" Type="$office/styles" Target="styles.xml"/></Relationships>',
        'xl/styles.xml': _styles,
      };
      final zip = ZipFileEncoder()..create(output, level: ZipFileEncoder.store);
      try {
        for (final part in parts.entries) {
          zip.addArchiveFile(ArchiveFile.string(part.key, part.value));
        }
        for (var i = 1; i <= names.length; i++) {
          await zip.addFile(
            File(p.join(root, 'sheet$i.xml')),
            'xl/worksheets/sheet$i.xml',
            ZipFileEncoder.store,
          );
        }
      } finally {
        await zip.close();
      }
    });
    return File(output);
  }

  static String get _styles {
    const prefixes = ['Rp', 'USD ', 'MYR ', 'EUR '];
    final currencyFormats = [
      for (final (index, prefix) in prefixes.indexed)
        '<numFmt numFmtId="${167 + index}" formatCode="${xml('"$prefix"#,##0.${index == 0 ? '######' : '00######'};-"$prefix"#,##0.${index == 0 ? '######' : '00######'}')}"/>',
    ].join();
    final currencyStyles = [
      for (var i = 0; i < prefixes.length; i++)
        '<xf numFmtId="${167 + i}" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>',
    ].join();
    return '''
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<numFmts count="7"><numFmt numFmtId="164" formatCode="yyyy-mm-dd hh:mm:ss"/><numFmt numFmtId="165" formatCode="yyyy-mm-dd"/><numFmt numFmtId="166" formatCode="#,##0.########"/>$currencyFormats</numFmts>
<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><color rgb="FFFFFFFF"/><sz val="11"/><name val="Calibri"/></font></fonts>
<fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FF165946"/><bgColor indexed="64"/></patternFill></fill></fills>
<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="9"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="166" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/>$currencyStyles</cellXfs>
<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';
  }
}

typedef ReportColumn = ({String key, String label, int? width});
typedef ReportNumber = ({String value, int style});
