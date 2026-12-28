import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:qr/qr.dart';

import '../../../core/domain/value_types.dart';
import '../../../l10n/app_localizations_en.dart';
import '../../../l10n/app_localizations_id.dart';
import '../../../l10n/localization.dart';
import '../../printer/application/receipt_layout.dart';
import '../../printer/application/receipt_pdf.dart';
import '../../printer/domain/code128_modules.dart';
import '../../reports/application/report_file_writer.dart';
import 'attendance_service.dart';

/// Complete filtered detail and the total share a single report selection.
/// Excel durations are numeric day fractions. Employee text is inline data.
Future<Uint8List> attendanceExport(
  List<AttendanceReportRow> rows,
  CalendarDate from,
  CalendarDate to, {
  required String language,
  required bool pdf,
  List<AttendanceAdministrativeRow> administrative = const [],
  List<AttendanceDayRow> days = const [],
}) async {
  final labels = language == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
  String t(String key) => localizedMessage(labels, key);
  Duration? duration(int? value) =>
      value == null ? null : Duration(milliseconds: value);
  final keys = [
    'attendanceFrom',
    'employeeName',
    'employeeJob',
    'attendanceStateLabel',
    'attendancePresence',
    'attendanceBreaks',
    'attendanceNet',
    'attendanceLate',
    'attendanceEarly',
    'attendanceOvertimeCandidate',
    'attendanceReviewLabel',
  ];
  final items = <List<Object?>>[];
  final aggregate = attendanceAggregate(rows);
  for (final row in rows) {
    final total = row.totals;
    items.add([
      row.day.iso,
      row.name,
      row.job,
      t(
        row.reversed
            ? 'attendanceState_reversed'
            : 'attendanceState_${total.state.name}',
      ),
      duration(total.presence),
      duration(total.breakTime),
      duration(total.net),
      duration(total.late),
      duration(total.early),
      duration(total.overtimeCandidate),
      [
        if (row.conflict || row.approvalNeedsReview || total.anomaly)
          t('attendanceOwnerReview'),
        if (row.outsideSchedule) t('attendanceOutsideSchedule'),
      ].join(' · '),
    ]);
  }
  final title = t('attendanceHistory');
  final summary = [
    t('attendanceTotal'),
    null,
    null,
    null,
    duration(aggregate.presence),
    duration(aggregate.breaks),
    duration(aggregate.net),
  ];
  final administrativeHeaders = [
    'attendanceFrom',
    'attendanceTo',
    'employeeName',
    'attendanceLeaveType',
    'attendanceStateLabel',
    'attendanceLeavePortion',
    'attendanceLeavePaid',
    'attendanceOvertimeCandidate',
    'attendanceOvertimeApproved',
    'attendanceReviewLabel',
    'attendanceLeaveDays',
    'attendanceSource',
    'attendanceSourceRevision',
  ];
  final administrativeCells = [
    for (final item in administrative)
      <Object?>[
        item.start.iso,
        item.end.iso,
        item.name,
        t(
          item.kind == 'overtime'
              ? 'attendanceOvertime'
              : 'attendanceCategory_${item.kind}',
        ),
        t('attendanceDecision_${item.decision.name}'),
        item.portion == null
            ? null
            : t('attendancePortion_${item.portion!.name}'),
        item.paid == null
            ? null
            : t(item.paid! ? 'attendancePaid' : 'attendanceUnpaid'),
        duration(item.candidate),
        duration(item.approved == null ? null : item.approved! * 60000),
        item.conflict ? t('attendanceOwnerReview') : null,
        attendanceLeaveDays(item, from, to),
        if (item.kind == 'overtime') ...[
          item.sessionId == null
              ? t(
                  item.manualInterval == null
                      ? 'attendanceManualDuration'
                      : 'attendanceManualIntervalLabel',
                )
              : '${t('attendanceUseSession')} ${item.sessionId}',
          'v${item.sessionRevision ?? item.revision}',
        ] else ...[
          item.id,
          'v${item.revision}',
        ],
      ],
  ];
  final calendar = [
    for (final day in days)
      <Object?>[
        day.day.iso,
        day.name,
        day.shifts.map((s) => s.shift.label).join(' · '),
        day.statuses.map(t).join(' · '),
      ],
  ];
  if (!pdf) {
    return _xlsx(title, [
      keys.map(t).toList(),
      ...items,
      summary,
      if (calendar.isNotEmpty) ...[
        [],
        [
          t('attendanceFrom'),
          t('employeeName'),
          t('attendanceShifts'),
          t('attendanceStateLabel'),
        ],
        ...calendar,
      ],
      if (administrativeCells.isNotEmpty) ...[
        [],
        administrativeHeaders.map(t).toList(),
        ...administrativeCells,
      ],
    ]);
  }
  String display(Object? value) => value is Duration
      ? '${value.inHours}:${(value.inMinutes % 60).toString().padLeft(2, '0')}:${(value.inSeconds % 60).toString().padLeft(2, '0')}'
      : value?.toString() ?? '–';
  return renderDocumentPdf(
    [
      ReceiptLine(title, bold: true, large: true),
      ReceiptLine('${from.iso} / ${to.iso}'),
      for (final row in [...items, summary]) ...[
        ReceiptLine(row.take(4).whereType<String>().join(' · '), bold: true),
        ReceiptLine(
          [
            for (var i = 4; i < row.length; i++)
              if (row[i] != null && row[i] != '')
                '${t(keys[i])} ${display(row[i])}',
          ].join(' · '),
        ),
      ],
      if (calendar.isNotEmpty)
        ReceiptLine(t('attendanceToday'), bold: true, large: true),
      for (final row in calendar)
        ReceiptLine(
          row.whereType<String>().where((v) => v.isNotEmpty).join(' · '),
        ),
      if (administrativeCells.isNotEmpty)
        ReceiptLine(t('attendanceAdministration'), bold: true, large: true),
      for (final row in administrativeCells) ...[
        ReceiptLine(row.take(5).whereType<String>().join(' · '), bold: true),
        ReceiptLine(
          [
            for (var i = 5; i < row.length; i++)
              if (row[i] != null)
                '${t(administrativeHeaders[i])} ${display(row[i])}',
          ].join(' · '),
        ),
      ],
    ],
    width: 595,
    height: 842,
    margin: 24,
    continuationHeader: title,
  );
}

Uint8List _xlsx(String title, List<List<Object?>> rows) {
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
        '<styleSheet xmlns="$sheet"><numFmts count="1"><numFmt numFmtId="164" formatCode="[h]:mm:ss"/></numFmts><fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs></styleSheet>',
    'xl/worksheets/sheet1.xml': data.toString(),
  }.entries) {
    archive.addFile(ArchiveFile.string(part.key, part.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Integer module widths and existing QR/Code 128 encoders preserve quiet
/// zones in both preview and the exported PDF.
void drawAttendanceCard(
  ui.Canvas canvas,
  String token, {
  required bool barcode,
  required int width,
}) {
  final ink = ui.Paint()..color = const ui.Color(0xff000000);
  if (barcode) {
    final modules = Code128Modules.text(token);
    final step = width ~/ (modules.length + Code128Modules.quiet * 2);
    final origin = (width - modules.length * step) ~/ 2;
    for (final (i, dark) in modules.indexed) {
      if (dark) {
        canvas.drawRect(
          ui.Rect.fromLTWH(
            (origin + i * step).toDouble(),
            16,
            step.toDouble(),
            86,
          ),
          ink,
        );
      }
    }
    return;
  }
  final qr = QrImage(
    QrCode(
      payload: QrPayload.fromString(token),
      errorCorrectLevel: QrErrorCorrectLevel.quartile,
    ),
  );
  final step = 160 ~/ (qr.moduleCount + 8);
  final origin = (width - qr.moduleCount * step) ~/ 2;
  for (var row = 0; row < qr.moduleCount; row++) {
    for (var column = 0; column < qr.moduleCount; column++) {
      if (qr.isDark(row, column)) {
        canvas.drawRect(
          ui.Rect.fromLTWH(
            (origin + column * step).toDouble(),
            (16 + row * step).toDouble(),
            step.toDouble(),
            step.toDouble(),
          ),
          ink,
        );
      }
    }
  }
}

Future<Uint8List> attendanceCardPdf(String token, {required bool barcode}) =>
    renderDocumentPdf(
      [ReceiptLine(token, align: ui.TextAlign.center)],
      width: 595,
      height: 220,
      margin: 12,
      leadingHeight: barcode ? 105 : 180,
      drawLeading: (canvas) =>
          drawAttendanceCard(canvas, token, barcode: barcode, width: 595),
    );
