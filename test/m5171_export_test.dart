import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/features/attendance/application/attendance_export.dart';
import 'package:kasir_app/features/attendance/application/attendance_service.dart';
import 'package:kasir_app/features/attendance/domain/work_attendance.dart';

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
      final Uint8List workbook = await attendanceExport(
        rows,
        day,
        day,
        language: 'en',
        pdf: false,
      );
      final files = ZipDecoder().decodeBytes(workbook);
      final data = utf8.decode(
        files.findFile('xl/worksheets/sheet1.xml')!.content,
      );
      expect(data, contains('=Synthetic &lt;staff&gt;'));
      expect(data, contains('<v>28800000</v>'));
      expect(data, contains('t="inlineStr"'));
      expect(data, isNot(contains('<f>')));
      final pdf = await attendanceExport(
        rows,
        day,
        day,
        language: 'id',
        pdf: true,
      );
      expect(ascii.decode(pdf.take(8).toList()), '%PDF-1.4');
      const card = 'SB-A0123456789abcdef0123456789abcdef01234567';
      for (final barcode in [false, true]) {
        final bytes = await attendanceCardPdf(card, barcode: barcode);
        expect(ascii.decode(bytes.take(8).toList()), '%PDF-1.4');
      }
    },
  );
}
