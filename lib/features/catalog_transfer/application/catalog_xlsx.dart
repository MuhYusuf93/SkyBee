import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import 'package:xml/xml_events.dart';

import '../../../core/domain/app_error.dart';
import 'catalog_document.dart';

/// Reads internal OOXML parts only. Nothing is extracted to disk, no formula
/// is evaluated and external relationships are never followed.
abstract final class CatalogXlsx {
  static CatalogWorkbook read(Uint8List source) {
    try {
      final budget = _zipBudget(source);
      final archive = ZipDecoder().decodeBytes(source);
      XmlElement xml(String name) {
        final file = archive.find(name);
        if (file == null || !file.isFile || file.isSymbolicLink) {
          invalidCatalog();
        }
        final bytes = file.content;
        if (bytes.length != budget[name] || getCrc32(bytes) != file.crc32) {
          invalidCatalog();
        }
        final input = utf8.decode(bytes);
        if (input.contains('<!DOCTYPE') || input.contains('<!ENTITY')) {
          invalidCatalog();
        }
        var depth = 0;
        var events = 0;
        for (final event in parseEvents(
          input,
          validateNesting: true,
          validateDocument: true,
        )) {
          if (++events > CatalogLimits.cells * 10) catalogLimit();
          if (event is XmlStartElementEvent && !event.isSelfClosing) {
            if (++depth > 48) catalogLimit();
          } else if (event is XmlEndElementEvent && --depth < 0) {
            invalidCatalog();
          }
        }
        if (depth != 0) invalidCatalog();
        return XmlDocument.parse(input).rootElement;
      }

      final book = xml('xl/workbook.xml');
      final paths = <String, String>{};
      for (final rel in _children(
        xml('xl/_rels/workbook.xml.rels'),
        'Relationship',
      )) {
        if (rel.getAttribute('Type')?.endsWith('/worksheet') != true ||
            rel.getAttribute('TargetMode') == 'External') {
          continue;
        }
        final target = rel.getAttribute('Target') ?? '';
        final path = target.startsWith('/')
            ? target.substring(1)
            : 'xl/$target';
        final id = rel.getAttribute('Id') ?? '';
        if (!_safeName(path) ||
            !path.startsWith('xl/') ||
            id.isEmpty ||
            paths.containsKey(id)) {
          invalidCatalog();
        }
        paths[id] = path;
      }
      final sheets = _children(
        _children(book, 'sheets').single,
        'sheet',
      ).toList();
      if (sheets.isEmpty) invalidCatalog();
      if (sheets.length > CatalogLimits.sheets) catalogLimit();
      final strings = <String>[];
      if (budget.containsKey('xl/sharedStrings.xml')) {
        for (final item in _children(xml('xl/sharedStrings.xml'), 'si')) {
          if (strings.length >= CatalogLimits.cells) catalogLimit();
          strings.add(_richText(item));
        }
      }
      final dates = budget.containsKey('xl/styles.xml')
          ? _dateStyles(xml('xl/styles.xml'))
          : const <int>{};
      final date1904 = _children(
        book,
        'workbookPr',
      ).firstOrNull?.getAttribute('date1904');
      var cellCount = 0;
      final result = <CatalogSheet>[];
      for (final sheet in sheets) {
        final relationship = sheet.attributes
            .where((attr) => attr.name.local == 'id')
            .single
            .value;
        final path = paths[relationship];
        if (path == null) invalidCatalog();
        final rows = <CatalogRow>[];
        var lastRow = 0;
        for (final row in _children(
          _children(xml(path), 'sheetData').single,
          'row',
        )) {
          final rowNumber = int.tryParse(
            row.getAttribute('r') ?? (lastRow + 1).toString(),
          );
          if (rowNumber == null ||
              rowNumber <= lastRow ||
              rowNumber > 1048576) {
            invalidCatalog();
          }
          lastRow = rowNumber;
          final cells = <CatalogCell?>[];
          for (final cell in _children(row, 'c')) {
            if (++cellCount > CatalogLimits.cells) catalogLimit();
            final ref = cell.getAttribute('r');
            final index = ref == null ? cells.length : _column(ref, rowNumber);
            if (index >= CatalogLimits.columns) catalogLimit();
            if (index < cells.length) invalidCatalog();
            while (cells.length < index) {
              if (++cellCount > CatalogLimits.cells) catalogLimit();
              cells.add(null);
            }
            cells.add(
              _cell(
                cell,
                strings,
                dates,
                date1904 == '1' || date1904 == 'true',
              ),
            );
          }
          if (cells.any((cell) => cell != null)) {
            if (rows.length >= CatalogLimits.rows) catalogLimit();
            rows.add(CatalogRow(rowNumber, List.unmodifiable(cells)));
          }
        }
        result.add(
          CatalogSheet(
            sheet.getAttribute('name') ?? '',
            List.unmodifiable(rows),
          ),
        );
      }
      return CatalogWorkbook(List.unmodifiable(result));
    } on AppError {
      rethrow;
    } on Exception {
      invalidCatalog();
    } on StateError {
      invalidCatalog();
    } on RangeError {
      invalidCatalog();
    }
  }

  static Iterable<XmlElement> _children(XmlElement node, String name) =>
      node.childElements.where((child) => child.name.local == name);

  static String _richText(XmlElement item) {
    final text = item.childElements
        .expand(
          (node) => switch (node.name.local) {
            't' => [node],
            'r' => _children(node, 't'),
            _ => <XmlElement>[],
          },
        )
        .map((node) => node.innerText)
        .join();
    if (text.length > CatalogLimits.cellLength) catalogLimit();
    return text;
  }

  static int _column(String address, int row) {
    final match = RegExp(
      r'^([A-Z]{1,3})([1-9][0-9]{0,6})$',
    ).firstMatch(address);
    if (match == null || int.parse(match[2]!) != row) invalidCatalog();
    var index = 0;
    for (final code in match[1]!.codeUnits) {
      index = index * 26 + code - 64;
    }
    return index - 1;
  }

  static Set<int> _dateStyles(XmlElement xml) {
    final formats = <int, String>{};
    final numFmts = _children(xml, 'numFmts').firstOrNull;
    if (numFmts != null) {
      for (final fmt in _children(numFmts, 'numFmt')) {
        final id = int.tryParse(fmt.getAttribute('numFmtId') ?? '');
        if (id != null) formats[id] = fmt.getAttribute('formatCode') ?? '';
      }
    }
    final xfs = _children(xml, 'cellXfs').firstOrNull;
    final result = <int>{};
    if (xfs == null) return result;
    var style = 0;
    for (final xf in _children(xfs, 'xf')) {
      final id = int.tryParse(xf.getAttribute('numFmtId') ?? '');
      final code = formats[id]?.toLowerCase().replaceAll(
        RegExp(r'"[^"]*"|\\.|\[[^\]]*\]'),
        '',
      );
      if (const {
            14,
            15,
            16,
            17,
            22,
            27,
            28,
            29,
            30,
            31,
            34,
            35,
            36,
            50,
            51,
            52,
            53,
            54,
            55,
            56,
            57,
            58,
          }.contains(id) ||
          (code != null && RegExp(r'[yd]').hasMatch(code))) {
        result.add(style);
      }
      style++;
    }
    return result;
  }

  static CatalogCell? _cell(
    XmlElement cell,
    List<String> strings,
    Set<int> dates,
    bool date1904,
  ) {
    final formula = _children(cell, 'f').isNotEmpty;
    final raw = _children(cell, 'v').singleOrNull?.innerText;
    final type = cell.getAttribute('t');
    if (raw == null && type != 'inlineStr') {
      return formula
          ? const CatalogCell('', kind: CatalogCellKind.error, formula: true)
          : null;
    }
    if ((raw?.length ?? 0) > CatalogLimits.cellLength) catalogLimit();
    switch (type) {
      case 'inlineStr':
        final inline = _children(cell, 'is').singleOrNull;
        if (inline == null) invalidCatalog();
        return CatalogCell(_richText(inline), formula: formula);
      case 's':
        final index = int.tryParse(raw!);
        if (index == null || index < 0 || index >= strings.length) {
          invalidCatalog();
        }
        return CatalogCell(strings[index], formula: formula);
      case 'str':
        return CatalogCell(raw!, formula: formula);
      case 'd':
        final match = RegExp(
          r'^(\d{4}-\d\d-\d\d)(?:T(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d{1,9})?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)?)?$',
        ).firstMatch(raw!);
        return CatalogCell(
          match?[1] ?? '',
          kind: match == null ? CatalogCellKind.error : CatalogCellKind.date,
          formula: formula,
        );
      case 'b':
        return CatalogCell(
          raw!,
          kind: CatalogCellKind.boolean,
          formula: formula,
        );
      case 'e':
        return CatalogCell('', kind: CatalogCellKind.error, formula: formula);
      case null || 'n':
        if (dates.contains(int.tryParse(cell.getAttribute('s') ?? '0'))) {
          final match = RegExp(r'^(\d{1,7})(?:\.\d{1,12})?$').firstMatch(raw!);
          final serial = match == null ? null : int.parse(match[1]!);
          if (serial == null ||
              serial < 0 ||
              serial > 2957000 ||
              (!date1904 && (serial == 0 || serial == 60))) {
            return CatalogCell(
              '',
              kind: CatalogCellKind.error,
              formula: formula,
            );
          }
          final epoch = date1904
              ? DateTime.utc(1904)
              : DateTime.utc(1899, 12, 31);
          final day = epoch.add(
            Duration(days: serial - (!date1904 && serial > 60 ? 1 : 0)),
          );
          return CatalogCell(
            day.toIso8601String().split('T').first,
            kind: CatalogCellKind.date,
            formula: formula,
          );
        }
        return CatalogCell(
          raw!,
          kind: CatalogCellKind.number,
          formula: formula,
        );
      default:
        return CatalogCell('', kind: CatalogCellKind.error, formula: formula);
    }
  }

  static bool _safeName(String path) =>
      RegExp(r'^[A-Za-z0-9_./\[\]-]+$').hasMatch(path) &&
      !path.startsWith('/') &&
      !path.split('/').any((segment) => segment == '..' || segment == '.');

  /// Reject excess expansion, duplicate paths, ZIP64, encryption and symlinks
  /// before the ZIP library can open or decompress an entry.
  static Map<String, int> _zipBudget(Uint8List source) {
    if (source.length > CatalogLimits.fileBytes) catalogLimit();
    final data = ByteData.sublistView(source);
    int word(int at) => data.getUint16(at, Endian.little);
    int dword(int at) => data.getUint32(at, Endian.little);
    var end = data.lengthInBytes - 22;
    while (end >= 0 && data.lengthInBytes - end <= 65557) {
      if (dword(end) == 0x06054b50 &&
          end + 22 + word(end + 20) == source.length) {
        break;
      }
      end--;
    }
    if (end < 0 ||
        end + 22 + word(end + 20) != source.length ||
        dword(end) != 0x06054b50 ||
        word(end + 4) != 0 ||
        word(end + 6) != 0) {
      invalidCatalog();
    }
    final count = word(end + 10);
    final central = dword(end + 16);
    if (count > CatalogLimits.zipEntries) catalogLimit();
    if (word(end + 8) != count || central + dword(end + 12) != end) {
      invalidCatalog();
    }
    final sizes = <String, int>{};
    final ranges = <(int, int)>[];
    var at = central;
    var total = 0;
    for (var i = 0; i < count; i++) {
      if (at + 46 > end || dword(at) != 0x02014b50) invalidCatalog();
      final flags = word(at + 8), method = word(at + 10);
      final compressed = dword(at + 20), size = dword(at + 24);
      final length = word(at + 28),
          extra = word(at + 30),
          comment = word(at + 32);
      final local = dword(at + 42);
      final next = at + 46 + length + extra + comment;
      if (next > end ||
          local + 30 > central ||
          dword(local) != 0x04034b50 ||
          flags & 0xf7f1 != 0 ||
          word(local + 6) != flags ||
          (method != 0 && method != 8) ||
          word(local + 8) != method ||
          word(at + 34) != 0 ||
          dword(at + 38) >>> 28 == 0xa ||
          word(local + 26) != length ||
          (method == 0 && size != compressed)) {
        invalidCatalog();
      }
      final body = local + 30 + length + word(local + 28);
      if (body + compressed > central) invalidCatalog();
      final name = utf8.decode(
        Uint8List.sublistView(source, at + 46, at + 46 + length),
      );
      final localName = utf8.decode(
        Uint8List.sublistView(source, local + 30, local + 30 + length),
      );
      if (!_safeName(name) || name != localName || sizes.containsKey(name)) {
        invalidCatalog();
      }
      if (name.toLowerCase().contains('vbaproject')) invalidCatalog();
      total += size;
      if (total > CatalogLimits.xmlBytes || size > 16 * 1024 * 1024) {
        catalogLimit();
      }
      sizes[name] = size;
      ranges.add((local, body + compressed));
      at = next;
    }
    if (at != end) invalidCatalog();
    ranges.sort((a, b) => a.$1.compareTo(b.$1));
    for (var i = 1; i < ranges.length; i++) {
      if (ranges[i - 1].$2 > ranges[i].$1) invalidCatalog();
    }
    return sizes;
  }
}
