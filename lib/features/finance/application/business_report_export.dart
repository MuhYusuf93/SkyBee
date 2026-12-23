import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../data/database/database_gate.dart';
import '../../../l10n/localization.dart';
import '../../printer/application/receipt_layout.dart';
import '../../printer/application/receipt_pdf.dart';
import '../../reports/application/report_export_service.dart';
import '../../reports/application/report_file_writer.dart';
import 'business_report_models.dart';
import 'business_report_text.dart';
import 'finance_service.dart';

enum BusinessReportFormat { pdf, csv }

extension BusinessReportFormatName on BusinessReportFormat {
  String get mime =>
      this == BusinessReportFormat.pdf ? 'application/pdf' : 'text/csv';
}

final class BusinessReportExporter {
  const BusinessReportExporter(this.finance, this.gate);

  final FinanceService finance;
  final DatabaseGate gate;

  static const csvColumns = [
    'row_type',
    'metric',
    'label',
    'state',
    'amount_micros',
    'count',
    'currency',
    'minor_scale',
    'amount_scale',
    'value',
    'account_id',
    'account_name',
    'category_id',
    'category_name',
    'reference_id',
    'related_id',
    'source_kind',
    'effective_utc',
    'status',
    'leg',
  ];

  Future<ReportArtifact> prepare(
    BusinessReportSnapshot snapshot,
    BusinessReportFormat format,
    AppLocalizations labels,
    ReportExportControl control,
  ) => gate.run(() async {
    await finance.requireBusinessSnapshot(snapshot, exporting: true);
    control.check();
    final text = BusinessReportText(labels, finance.access.clock, snapshot);
    final dir = kIsWeb
        ? null
        : await Directory(
            p.join(
              p.dirname(finance.access.database.databasePath),
              'm51_report_${const Uuid().v4()}',
            ),
          ).create();
    ReportFileWriter? writer;
    Uint8List? bytes;
    File? file;
    var success = false;
    try {
      if (format == BusinessReportFormat.pdf) {
        bytes = await _pdf(text);
        if (dir != null) {
          file = await File(
            p.join(dir.path, 'report.pdf'),
          ).writeAsBytes(bytes, flush: true);
          bytes.fillRange(0, bytes.length, 0);
          bytes = null;
        }
      } else {
        writer = dir == null
            ? ReportFileWriter.browserCsv(fieldKeys: csvColumns)
            : ReportFileWriter(dir, false, fieldKeys: csvColumns);
        await _csv(text, writer, control);
        if (dir == null) {
          bytes = writer.browserBytes();
        } else {
          file = await writer.finish();
        }
      }
      await finance.requireBusinessSnapshot(snapshot, exporting: true);
      control.check();
      success = true;
      return dir == null
          ? ReportArtifact.browser(
              bytes!,
              accessGeneration: snapshot.session,
              databaseGeneration: snapshot.generation,
            )
          : ReportArtifact(
              dir,
              file!,
              accessGeneration: snapshot.session,
              databaseGeneration: snapshot.generation,
            );
    } finally {
      if (!success) {
        await writer?.endSheet();
        if (bytes != null) bytes.fillRange(0, bytes.length, 0);
        if (dir != null && await dir.exists()) {
          await dir.delete(recursive: true);
        }
      }
    }
  });

  static String _utc(int millis) => DateTime.fromMillisecondsSinceEpoch(
    millis,
    isUtc: true,
  ).toIso8601String();

  static Map<String, Object?> _meta(BusinessReportText text) {
    final s = text.snapshot;
    return {
      'report': text.title,
      'store': s.store,
      'zone': s.zone,
      'generated_utc': _utc(s.generated),
      'period_start_utc': s.report == BusinessReport.position
          ? null
          : _utc(s.start),
      'period_end_exclusive_utc': _utc(s.end),
      'period_local': text.period,
      'finance_cutover_utc': s.cutover == null ? null : _utc(s.cutover!),
      'filter_account': s.filter.account,
      'filter_category': s.filter.category,
      'filter_kind': s.filter.kind,
      'filter_status': s.filter.status,
      'known_cost_activity_minor': s.coverage?.knownActivityMinor,
      'total_cost_activity_minor': s.coverage?.activityMinor,
    };
  }

  static Iterable<ReceiptLine> _pdfLines(BusinessReportText text) sync* {
    final s = text.snapshot;
    yield ReceiptLine(text.title, large: true, bold: true);
    if (s.store.isNotEmpty) yield ReceiptLine(s.store, bold: true);
    yield ReceiptLine('${text.period} · ${s.zone} · ${s.currency.code}');
    yield ReceiptLine('${text.t('businessReportGenerated')} ${text.generated}');
    yield ReceiptLine('${text.t('businessReportEndExclusive')} ${_utc(s.end)}');
    if (s.filter != emptyBusinessFilter) {
      yield ReceiptLine(
        '${text.t('businessReportFilters')} ${[if (s.filter.account case final id?) s.accounts[id] ?? id, if (s.filter.category case final id?) s.categories[id] ?? id, if (s.filter.kind case final kind?) text.t('financeName_$kind'), ?s.filter.status].join(' · ')}',
      );
    }
    final rows = text.rows;
    for (final asOf in [false, true]) {
      final section = rows.where(
        (row) => businessAsOfMetric(row.metric) == asOf,
      );
      if (section.isEmpty) continue;
      yield ReceiptLine(
        text.t(asOf ? 'businessReportAsOf' : 'businessReportPeriod'),
        bold: true,
      );
      for (final row in section) {
        yield ReceiptLine(
          '${text.metric(row.metric, state: row.state)}   ${text.row(row)}',
        );
      }
    }
    for (final b in text.shownBalances) {
      yield ReceiptLine(text.account(b), bold: true);
      for (final line in text.balanceLines(b)) {
        yield ReceiptLine(line);
      }
    }
    if (s.report == BusinessReport.income) {
      for (final g in s.groups) {
        final category = text.category(g.name, g.seed);
        yield ReceiptLine(
          '${text.metric(g.metric)}   $category   ${s.accounts[g.account] ?? '—'}   '
          '${text.amount(g.micros)}   (${g.count})',
        );
      }
    }
    for (final note in text.notes) {
      yield ReceiptLine(note);
    }
  }

  static Future<Uint8List> _pdf(BusinessReportText text) => renderDocumentPdf(
    _pdfLines(text),
    width: 595,
    height: 842,
    margin: 40,
    continuationHeader:
        '${text.title} · ${text.period} · ${text.snapshot.currency.code}',
  );

  Future<void> _csv(
    BusinessReportText text,
    ReportFileWriter writer,
    ReportExportControl control,
  ) async {
    final s = text.snapshot;
    await writer.start('report');
    void write(Map<String, Object?> row) => writer.add({
      'currency': s.currency.code,
      'minor_scale': s.currency.scale,
      'amount_scale': s.currency.scale + 6,
      ...row,
    });
    for (final entry in _meta(text).entries) {
      write({
        'row_type': 'metadata',
        'metric': entry.key,
        'value': entry.value,
      });
    }
    for (final note in text.notes) {
      write({'row_type': 'coverage_note', 'value': note});
    }
    for (final row in text.rows) {
      write({
        'row_type': businessAsOfMetric(row.metric)
            ? 'as_of_total'
            : 'period_total',
        'metric': row.metric.name,
        'label': text.metric(row.metric, state: row.state),
        'state': row.state.name,
        'count': row.count,
        'amount_micros': row.metric == BusinessMetric.observed
            ? null
            : row.micros,
      });
    }
    for (final b in text.shownBalances) {
      for (final (field, amount, known) in [
        if (s.report != BusinessReport.position) ...[
          ('opening', b.opening, b.openingKnown),
          ('increase', b.inflow, true),
          ('decrease', b.outflow, true),
          ('opening_adjustment', b.adjustment, true),
        ],
        ('closing', b.closing, b.closingKnown),
      ]) {
        write({
          'row_type': 'balance_component',
          'metric': field,
          'label': text.account(b),
          'state': known ? 'recorded' : 'unknown',
          'amount_micros': known ? amount : null,
          'value': known ? null : amount,
          'account_id': b.key,
          'source_kind': b.kind,
        });
      }
    }
    if (s.report == BusinessReport.income) {
      for (final g in s.groups) {
        write({
          'row_type': 'group',
          'metric': g.metric.name,
          'amount_micros': g.micros,
          'account_id': g.account,
          'account_name': s.accounts[g.account],
          'category_id': g.category,
          'category_name': text.category(g.name, g.seed),
          'count': g.count,
        });
      }
    }
    for (final row in text.rows.where(
      (row) => businessDrillMetrics.contains(row.metric),
    )) {
      BusinessDetailCursor? cursor;
      do {
        control.check();
        final page = await finance.businessDetails(
          s,
          row.metric,
          after: cursor,
          exporting: true,
        );
        for (final d in page.rows) {
          write({
            'row_type': 'detail',
            'metric': row.metric.name,
            'amount_micros': d.micros,
            'account_id': d.account,
            'account_name': d.accountName,
            'category_id': d.category,
            'category_name': text.category(d.categoryName, d.categorySeed),
            'reference_id': d.source,
            'related_id': d.related,
            'source_kind': d.kind,
            'effective_utc': _utc(d.cursor.at),
            'status': d.status,
            'leg': d.cursor.leg,
          });
          control.rows++;
        }
        await writer.flush();
        cursor = page.next;
      } while (cursor != null);
    }
  }
}
