import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'report_file_writer.dart';

/// Encode minor units directly as SpreadsheetML decimals without binary rounding.
final class WorksheetMoney {
  const WorksheetMoney(this.minor, this.scale);
  final int minor, scale;

  String get decimal {
    final value = minor.abs().toString().padLeft(scale + 1, '0');
    final sign = minor < 0 ? '-' : '';
    if (scale == 0) return '$sign$value';
    final point = value.length - scale;
    return '$sign${value.substring(0, point)}.${value.substring(point)}';
  }
}

Uint8List inlineWorksheet(String title, List<List<Object?>> rows) {
  const openXml = 'http://schemas.openxmlformats.org';
  const rel = '$openXml/package/2006/relationships';
  const office = '$openXml/officeDocument/2006/relationships';
  const sheet = '$openXml/spreadsheetml/2006/main';
  final data = StringBuffer('<worksheet xmlns="$sheet"><sheetData>');
  for (final (index, row) in rows.indexed) {
    data.write('<row r="${index + 1}">');
    for (final (column, value) in row.indexed) {
      final ref = '${String.fromCharCode(65 + column)}${index + 1}';
      data.write(switch (value) {
        Duration() =>
          '<c r="$ref" s="1"><v>${value.inMilliseconds / Duration.millisecondsPerDay}</v></c>',
        WorksheetMoney() =>
          '<c r="$ref" s="${value.scale == 0 ? 2 : 3}"><v>${value.decimal}</v></c>',
        num() => '<c r="$ref"><v>$value</v></c>',
        null => '',
        _ =>
          '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">${ReportFileWriter.xml(value.toString())}</t></is></c>',
      });
    }
    data.write('</row>');
  }
  data.write('</sheetData></worksheet>');
  final archive = Archive();
  for (final part in {
    '[Content_Types].xml':
        '<Types xmlns="$openXml/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>',
    '_rels/.rels':
        '<Relationships xmlns="$rel"><Relationship Id="r1" Type="$office/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml':
        '<workbook xmlns="$sheet" xmlns:r="$office"><sheets><sheet name="${ReportFileWriter.xml(title)}" sheetId="1" r:id="r1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '<Relationships xmlns="$rel"><Relationship Id="r1" Type="$office/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="r2" Type="$office/styles" Target="styles.xml"/></Relationships>',
    'xl/styles.xml':
        '<styleSheet xmlns="$sheet"><numFmts count="1"><numFmt numFmtId="164" formatCode="[h]:mm:ss"/></numFmts><fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="4"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="3" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="4" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs></styleSheet>',
    'xl/worksheets/sheet1.xml': data.toString(),
  }.entries) {
    archive.addFile(ArchiveFile.string(part.key, part.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}
