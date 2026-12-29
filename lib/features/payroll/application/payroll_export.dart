import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../../core/money/money.dart';
import '../../../core/money/money_codec.dart';
import '../../../l10n/app_localizations_en.dart';
import '../../../l10n/app_localizations_id.dart';
import '../../../l10n/localization.dart';
import '../../printer/application/receipt_layout.dart';
import '../../printer/application/receipt_pdf.dart';
import '../../reports/application/inline_worksheet.dart';
import '../domain/payroll.dart';
import 'payroll_service.dart';

String payrollMoney(
  Map<String, Object?> snapshot,
  int amount,
  String language,
) {
  final policy = CurrencyPolicy.forCode(snapshot['currency'] as String);
  return MoneyCodec(
    policy,
    language == 'id' ? 'id_ID' : 'en_US',
  ).formatSignedMinor(BigInt.from(amount));
}

String payrollStateKey(Enum state) => 'payrollState_${state.name}';

String payrollSlipNumber(PayrollSlip slip) =>
    '${slip.id.toUpperCase()} / ${slip.revision}';

String payrollFormula(
  PayrollLine line,
  String amount,
  String separator,
  String Function(String) label,
) {
  final units = line.numerator;
  final divisor = line.denominator;
  final quantity = switch (divisor) {
    1 when units == 1 => null,
    1 => '$units',
    10000 when line.source.startsWith('component:') =>
      '${formatPayrollDecimal(units, 2, separator)}%',
    3600000 =>
      '${units ~/ 60000} min ${formatPayrollDecimal(units % 60000, 3, separator)} s',
    60 when line.source.startsWith('overtime:') =>
      '${label('payrollWorkMinutes')} $units',
    _ when divisor % 1000 == 0 =>
      '${label('payrollDayUnits')} ${formatPayrollDecimal(units, 3, separator)}'
          '${divisor == 1000 ? '' : ' / ${divisor ~/ 1000}'}',
    _ => '$units / $divisor ${label('payrollDayUnits')}',
  };
  return quantity == null ? amount : '$amount × $quantity';
}

Future<Uint8List> payrollPdf(
  PayrollSlip slip, {
  required String language,
  required String issuedOn,
  bool includeAttendance = false,
  ui.Image? logo,
}) {
  final labels = language == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
  String label(String key) => localizedMessage(labels, key);
  String money(int amount) => payrollMoney(slip.snapshot, amount, language);
  final data = slip.snapshot;
  final title = label('payrollSlip');
  final state = [
    if (slip.historical) label('payrollHistorical'),
    label(payrollStateKey(slip.state)),
  ].join(' · ');
  final status = slip.paymentState;
  final units = data['units'] as Map;
  final days = formatPayrollDecimal(
    units['days'] as int,
    3,
    language == 'id' ? ',' : '.',
  );
  final totals = slip.totals;
  return renderDocumentPdf(
    [
      ReceiptLine(data['store'] as String, bold: true),
      ReceiptLine(title, bold: true, large: true),
      ReceiptLine(state, bold: true),
      ReceiptLine(payrollSlipNumber(slip)),
      ReceiptLine(
        '${label('payrollPeriod')}  ${data['first']} / ${data['last']}',
      ),
      ReceiptLine('${data['name']}  ·  ${data['code']}', bold: true),
      if (data['job'] case final String job) ReceiptLine(job),
      ReceiptLine('${label('payrollIssuedOn')}  $issuedOn'),
      const ReceiptLine(' '),
      for (final line in slip.lines) ...[
        ReceiptLine(
          '${label(line.label)}  ·  ${label('payrollLine_${line.kind.name}')}  ·  ${money(line.amount)}',
          bold: true,
          keepWithNext: line.numerator != 1 || line.denominator != 1,
        ),
        if (line.numerator != 1 || line.denominator != 1)
          ReceiptLine(
            payrollFormula(
              line,
              money(line.rate),
              language == 'id' ? ',' : '.',
              label,
            ),
          ),
      ],
      const ReceiptLine(' '),
      ReceiptLine('${label('payrollGross')}  ${money(totals.gross)}'),
      ReceiptLine('${label('payrollDeductions')}  ${money(totals.deductions)}'),
      ReceiptLine(
        '${label('payrollNet')}  ${money(totals.net)}',
        bold: true,
        large: true,
      ),
      if (status != null) ...[
        ReceiptLine(
          '${label(payrollStateKey(status))}  ·  ${money(slip.paid)}',
        ),
        ReceiptLine('${label('payrollBalance')}  ${money(slip.outstanding!)}'),
      ],
      if (slip.reason.isNotEmpty) ReceiptLine(slip.reason),
      if (includeAttendance &&
          (units['days'] != 0 ||
              units['milliseconds'] != 0 ||
              units['shifts'] != 0)) ...[
        const ReceiptLine(' '),
        ReceiptLine(label('attendanceTitle'), bold: true),
        ReceiptLine('${label('payrollDayUnits')}  $days'),
        ReceiptLine(
          '${label('payrollWorkMinutes')}  ${(units['milliseconds'] as int) ~/ 60000}',
        ),
        ReceiptLine('${label('attendanceShifts')}  ${units['shifts']}'),
      ],
    ],
    width: 595,
    height: 842,
    margin: 38,
    continuationHeader: '$title  ·  $state',
    leadingHeight: logo == null ? 0 : 72,
    preserveImageShades: logo != null,
    drawLeading: logo == null
        ? null
        : (canvas) {
            final scale =
                64 / (logo.width > logo.height ? logo.width : logo.height);
            canvas.drawImageRect(
              logo,
              ui.Rect.fromLTWH(
                0,
                0,
                logo.width.toDouble(),
                logo.height.toDouble(),
              ),
              ui.Rect.fromLTWH(38, 38, logo.width * scale, logo.height * scale),
              ui.Paint(),
            );
          },
  );
}

Uint8List payrollWorkbook(List<PayrollSlip> slips, {required String language}) {
  final labels = language == 'id' ? AppLocalizationsId() : AppLocalizationsEn();
  String t(String key) => localizedMessage(labels, key);
  return inlineWorksheet(t('payrollTitle'), [
    [
      for (final key in [
        'payrollSlip',
        'employeeName',
        'employeeCode',
        'employeeJob',
        'payrollPeriod',
        'attendanceStateLabel',
        'payrollPayment',
        'payrollGross',
        'payrollDeductions',
        'payrollNet',
        'payrollPaid',
        'payrollBalance',
        'payrollCurrency',
        'payrollComponents',
      ])
        t(key),
    ],
    for (final slip in slips)
      [
        payrollSlipNumber(slip),
        slip.snapshot['name'],
        slip.snapshot['code'],
        slip.snapshot['job'],
        '${slip.snapshot['first']} / ${slip.snapshot['last']}',
        t(payrollStateKey(slip.state)),
        slip.paymentState == null
            ? null
            : t(payrollStateKey(slip.paymentState!)),
        if (slip.effective) ...[
          WorksheetMoney(
            slip.totals.gross,
            slip.snapshot['currencyScale'] as int,
          ),
          WorksheetMoney(
            slip.totals.deductions,
            slip.snapshot['currencyScale'] as int,
          ),
          WorksheetMoney(
            slip.totals.net,
            slip.snapshot['currencyScale'] as int,
          ),
          WorksheetMoney(slip.paid, slip.snapshot['currencyScale'] as int),
          WorksheetMoney(
            slip.outstanding!,
            slip.snapshot['currencyScale'] as int,
          ),
        ] else ...[
          null,
          null,
          null,
          null,
          null,
        ],
        slip.snapshot['currency'],
        if (slip.effective)
          slip.lines
              .map(
                (line) =>
                    '${t(line.label)} ${payrollMoney(slip.snapshot, line.amount, language)}',
              )
              .join(' · '),
      ],
  ]);
}
