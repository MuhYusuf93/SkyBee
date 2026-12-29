import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/attendance/application/attendance_export.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';

import 'support/m5171_physical_cards.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'A07 A32 PDF and workbook render the same isolated attendance facts',
    () async {
      final day = CalendarDate('2026-12-15');
      final rows = <AttendanceReportRow>[
        (
          id: 'synthetic-session',
          employee: 'synthetic-employee',
          name: '=Synthetic <staff>',
          job: 'Dispatch',
          day: day,
          zone: 'Asia/Jakarta',
          revision: 2,
          conflict: false,
          outsideSchedule: false,
          approvedOvertime: null,
          approvalNeedsReview: false,
          reversed: false,
          totals: replayAttendance([
            (action: AttendanceAction.arrive, at: 0, clockAlert: false),
            (
              action: AttendanceAction.leave,
              at: 8 * 3600000,
              clockAlert: false,
            ),
          ], breakMode: WorkBreak.none),
        ),
      ];
      final administration = <AttendanceAdministrativeRow>[
        (
          name: 'Synthetic overtime',
          id: 'synthetic-overtime',
          revision: 2,
          sessionId: 'synthetic-session',
          sessionRevision: 2,
          manualInterval: null,
          kind: 'overtime',
          decision: WorkDecision.approved,
          start: day,
          end: day,
          portion: null,
          paid: null,
          candidate: 7200000,
          approved: 90,
          conflict: true,
        ),
      ];
      final longSelection = [
        for (var index = 0; index < 4; index++) rows.single,
        (
          id: 'incomplete',
          employee: 'second-employee',
          name: 'Incomplete',
          job: null,
          day: day,
          zone: 'Asia/Jakarta',
          revision: 1,
          conflict: false,
          outsideSchedule: false,
          approvedOvertime: null,
          approvalNeedsReview: false,
          reversed: false,
          totals: replayAttendance([
            (action: AttendanceAction.arrive, at: 0, clockAlert: false),
          ], breakMode: WorkBreak.none),
        ),
      ];
      final Uint8List workbook = await attendanceExport(
        longSelection,
        day,
        day,
        language: 'en',
        pdf: false,
        administrative: administration,
      );
      final files = ZipDecoder().decodeBytes(workbook);
      final data = utf8.decode(
        files.findFile('xl/worksheets/sheet1.xml')!.content,
      );
      expect(data, contains('=Synthetic &lt;staff&gt;'));
      expect(data, contains('<v>0.3333333333333333</v>'));
      expect(data, contains('<c r="F2" s="1"><v>0.0</v></c>'));
      expect(data, isNot(contains('r="F6"')));
      final total = double.parse(
        RegExp(r'<c r="G7" s="1"><v>([^<]+)').firstMatch(data)![1]!,
      );
      expect(total * 24, closeTo(32, 1e-9));
      expect(data, contains('Synthetic overtime'));
      expect(data, contains('<v>0.08333333333333333</v>'));
      expect(data, contains('<v>0.0625</v>'));
      expect(
        utf8.decode(files.findFile('xl/styles.xml')!.content),
        contains('[h]:mm:ss'),
      );
      expect(data, contains('t="inlineStr"'));
      expect(data, isNot(contains('<f>')));
      final pdf = await attendanceExport(
        rows,
        day,
        day,
        language: 'id',
        pdf: true,
        administrative: administration,
      );
      expect(ascii.decode(pdf.take(8).toList()), '%PDF-1.4');
      const evidence = String.fromEnvironment('M5171_PDF_EVIDENCE_DIRECTORY');
      final output = evidence.isEmpty
          ? null
          : await Directory(evidence).create(recursive: true);
      for (final (name, card, barcode) in [
        ('camera-qr', cameraFixtureCard, false),
        ('scanner-code128', scannerFixtureCard, true),
      ]) {
        final bytes = await attendanceCardPdf(card, barcode: barcode);
        expect(ascii.decode(bytes.take(8).toList()), '%PDF-1.4');
        if (output != null) {
          await File(
            '${output.path}/$name.pdf',
          ).writeAsBytes(bytes, flush: true);
        }
      }
      final base = rows.single;
      final weeks = [
        for (var index = 0; index < 42; index++)
          (
            id: 'multi-week-${index + 1}',
            employee: base.employee,
            name: 'Synthetic staff ${index + 1}',
            job: base.job,
            day: moveWorkDay(day, index),
            zone: base.zone,
            revision: base.revision,
            totals: base.totals,
            conflict: index % 7 == 0,
            outsideSchedule: false,
            approvedOvertime: null,
            approvalNeedsReview: false,
            reversed: false,
          ),
      ];
      final from = weeks.first.day;
      final to = weeks.last.day;
      final multipage = await attendanceExport(
        weeks,
        from,
        to,
        language: 'en',
        pdf: true,
        administrative: administration,
      );
      final pages = RegExp(
        r'/Type\s*/Page\b',
      ).allMatches(latin1.decode(multipage));
      expect(pages.length, greaterThan(1));
      if (output != null) {
        await File(
          '${output.path}/multi-week-attendance.pdf',
        ).writeAsBytes(multipage, flush: true);
      }
    },
  );
}
