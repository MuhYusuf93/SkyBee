import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../data/database/database_gate.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../printer/application/receipt_layout.dart';
import '../../printer/application/receipt_pdf.dart';
import '../../reports/application/report_export_service.dart';
import '../../reports/application/report_file_writer.dart';
import 'business_analytics_models.dart';
import 'business_analytics_text.dart';
import 'business_report_models.dart';
import 'business_report_text.dart';
import 'finance_service.dart';
import 'investor_models.dart';
import 'investor_text.dart';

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
  ) {
    final text = BusinessReportText(labels, finance.access.clock, snapshot);
    return _prepareArtifact(
      format,
      control,
      session: snapshot.session,
      generation: snapshot.generation,
      authorize: () =>
          finance.requireBusinessSnapshot(snapshot, exporting: true),
      pdf: () => _pdf(text),
      csv: (writer) => _csv(text, writer, control),
    );
  }

  Future<ReportArtifact> prepareAnalytics(
    AnalyticsSnapshot snapshot,
    BusinessReportFormat format,
    AppLocalizations labels,
    ReportExportControl control,
  ) {
    final text = AnalyticsText(labels, finance.access.clock, snapshot);
    return _prepareArtifact(
      format,
      control,
      session: snapshot.current.session,
      generation: snapshot.current.generation,
      authorize: () =>
          finance.requireAnalyticsSnapshot(snapshot, exporting: true),
      pdf: () => renderDocumentPdf(
        analyticsPdfLines(text),
        width: 595,
        height: 842,
        margin: 40,
        continuationHeader:
            '${text.name(snapshot.view.name)} · ${text.report.period}',
      ),
      csv: (writer) => _analyticsCsv(text, writer, control),
    );
  }

  /// Investor statements share the financial export destination and sandbox.
  /// Each cursor page uses the same permission and frozen revision.
  Future<ReportArtifact> prepareInvestor(
    InvestorReportSnapshot snapshot,
    BusinessReportFormat format,
    AppLocalizations labels,
    ReportExportControl control,
  ) {
    final text = InvestorText(labels, finance.access.clock, snapshot);
    Future<void> rows(void Function(Map<String, Object?>) visit) async {
      InvestorReportCursor? cursor;
      do {
        control.check();
        final page = await finance.investorReportPage(snapshot, after: cursor);
        for (final row in page.rows) {
          visit(row);
        }
        cursor = page.next;
      } while (cursor != null);
    }

    return _prepareArtifact(
      format,
      control,
      session: snapshot.session,
      generation: snapshot.generation,
      authorize: () => finance.requireInvestorReport(snapshot, exporting: true),
      pdf: () async {
        final lines = <ReceiptLine>[
          ReceiptLine(text.title, bold: true, large: true),
          for (final line in text.header) ReceiptLine(line),
          if (!text.individual) ReceiptLine(text.detailScope, bold: true),
        ];
        await rows((row) {
          if (lines.length >= 2000) throw const AppError('m59FileLimit');
          lines.add(ReceiptLine(text.row(row)));
        });
        return renderDocumentPdf(
          lines,
          width: 595,
          height: 842,
          margin: 40,
          continuationHeader: text.title,
        );
      },
      csv: (writer) async {
        await writer.start('investors');
        void write(Map<String, Object?> row) => writer.add({
          'currency': snapshot.currency.code,
          'minor_scale': snapshot.currency.scale,
          'amount_scale': snapshot.currency.scale + 6,
          ...row,
        });
        for (final row in text.metadata.entries) {
          write({
            'row_type': 'metadata',
            'metric': row.key,
            'value': row.value,
            'label': switch (row.key) {
              'cutoff_total_scope' => text.totalScope,
              'detail_status_filter' => text.detailScope,
              _ => null,
            },
          });
        }
        for (final row in snapshot.amounts.entries) {
          final covered =
              snapshot.cutover != null && snapshot.cutover! < snapshot.end;
          write({
            'row_type': 'cutoff_total',
            'metric': row.key,
            'label': text.t('investorMetric_${row.key}'),
            'amount_micros': covered ? row.value * BigInt.from(1000000) : null,
            'state': covered ? 'recorded' : 'unknown',
          });
        }
        await rows((row) {
          write({
            'row_type': row['role'],
            'metric': row['name'],
            'label': text.t('investorRow_${row['role']}'),
            'amount_micros': row['bps'] == null
                ? BigInt.from(row['amount'] as int) * BigInt.from(1000000)
                : null,
            'value': row['bps'],
            'reference_id': row['role'] == 'payment'
                ? row['id']
                : row['source'],
            'related_id':
                row['reverses'] ??
                (row['role'] == 'payment' ? row['source'] : null),
            'effective_utc': _utc(row['at'] as int),
            'account_name': row['account'],
            'source_kind': row['method'],
            'state': row['basis'],
            'status': text.allocationStatus(row),
          });
          for (final detail in ['paid', 'unpaid', 'approved', 'retained']) {
            if (row[detail] case final int amount) {
              write({
                'row_type': 'allocation_$detail',
                'metric': row['name'],
                'label': text.t('investorMetric_$detail'),
                'amount_micros': BigInt.from(amount) * BigInt.from(1000000),
                'reference_id': row['source'],
              });
            }
          }
          for (final detail in [
            'first_day',
            'last_day',
            'evidence',
            'agreement',
          ]) {
            if (row[detail] case final String value) {
              write({
                'row_type': 'source_$detail',
                'metric': row['name'],
                'value': value,
                'reference_id': row['source'],
              });
            }
          }
        });
        await writer.endSheet();
      },
    );
  }

  Future<ReportArtifact> _prepareArtifact(
    BusinessReportFormat format,
    ReportExportControl control, {
    required int session,
    required int generation,
    required Future<void> Function() authorize,
    required Future<Uint8List> Function() pdf,
    required Future<void> Function(ReportFileWriter) csv,
  }) => gate.run(() async {
    await authorize();
    control.check();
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
        bytes = await pdf();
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
        await csv(writer);
        if (dir == null) {
          bytes = writer.browserBytes();
        } else {
          file = await writer.finish();
        }
      }
      await authorize();
      control.check();
      success = true;
      return dir == null
          ? ReportArtifact.browser(
              bytes!,
              accessGeneration: session,
              databaseGeneration: generation,
            )
          : ReportArtifact(
              dir,
              file!,
              accessGeneration: session,
              databaseGeneration: generation,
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

  static Map<String, Object?> _analyticsMeta(AnalyticsText text) {
    final s = text.snapshot;
    return {
      ..._meta(text.report),
      'report': text.name(s.view.name),
      'scope': 'analytics_summary',
      'previous_period_local': s.periods.prior == null
          ? null
          : text.datePeriod(s.periods.prior!),
      'previous_start_utc': s.prior == null ? null : _utc(s.prior!.start),
      'previous_end_exclusive_utc': s.prior == null ? null : _utc(s.prior!.end),
      'completed_days_only': s.periods.excludedToday,
      'unequal_calendar_periods': s.periods.unequalCalendarPeriods,
      'target_month': s.targetMonth,
      'target_period_local': s.targetMonth == null
          ? null
          : text.datePeriod(s.periods.selected),
    };
  }

  static Iterable<ReceiptLine> analyticsPdfLines(AnalyticsText text) sync* {
    final s = text.snapshot;
    yield ReceiptLine(text.name('title'), large: true, bold: true);
    yield ReceiptLine(
      '${text.name(s.view.name)} · ${text.name('exportSummary')}',
      bold: true,
    );
    if (s.current.store.isNotEmpty) yield ReceiptLine(s.current.store);
    yield ReceiptLine(
      '${text.report.period} · ${s.current.zone} · ${s.current.currency.code}',
    );
    yield ReceiptLine(
      '${text.t('businessReportGenerated')} ${text.report.generated}',
    );
    yield ReceiptLine(
      '${text.t('businessReportEndExclusive')} ${_utc(s.current.end)}',
    );
    if (s.prior case final prior?) {
      yield ReceiptLine(
        '${text.name('prior')} ${text.datePeriod(prior.period)} · ${_utc(prior.end)}',
      );
    }
    if (s.periods.excludedToday) yield ReceiptLine(text.name('completedDays'));
    if (s.periods.unequalCalendarPeriods) {
      yield ReceiptLine(text.name('unequalCalendarPeriods'));
    }
    if (s.targetMonth != null) {
      yield ReceiptLine(
        '${text.name('targets')} · ${text.datePeriod(s.periods.selected)}',
      );
    }
    for (final entry in text.exportContext) {
      yield ReceiptLine('${entry.label} · ${entry.display}');
    }
    if (s.current.filter != emptyBusinessFilter) {
      yield ReceiptLine(
        '${text.t('businessReportFilters')} ${[?s.current.filter.account, ?s.current.filter.category, ?s.current.filter.kind, ?s.current.filter.status].join(' · ')}',
      );
    }
    for (final note in text.report.notes) {
      yield ReceiptLine(note);
    }
    for (final row in text.exportRows) {
      yield ReceiptLine('${row.label}   ${row.display}');
    }
  }

  static Future<void> _analyticsCsv(
    AnalyticsText text,
    ReportFileWriter writer,
    ReportExportControl control,
  ) async {
    final currency = text.snapshot.current.currency;
    await writer.start('analytics');
    void write(Map<String, Object?> row) => writer.add({
      'currency': currency.code,
      'minor_scale': currency.scale,
      'amount_scale': currency.scale + 6,
      ...row,
    });
    for (final entry in _analyticsMeta(text).entries) {
      write({
        'row_type': 'metadata',
        'metric': entry.key,
        'value': entry.value,
      });
    }
    for (final entry in text.exportContext) {
      write({
        'row_type': 'metadata',
        'metric': entry.key,
        'label': entry.label,
        'value': entry.exact,
      });
    }
    for (final note in text.report.notes) {
      write({'row_type': 'coverage_note', 'value': note});
    }
    for (final row in text.exportRows) {
      control.check();
      write({
        'row_type': row.kind,
        'metric': row.key,
        'label': row.label,
        'state': row.state,
        'amount_micros': row.micros,
        'value': row.exact,
      });
    }
    await writer.endSheet();
  }

  static String _utc(int millis) => DateTime.fromMillisecondsSinceEpoch(
    millis,
    isUtc: true,
  ).toIso8601String();

  static Map<String, Object?> _meta(BusinessReportText text) {
    final s = text.snapshot;
    return {
      'report_basis': s.closeId == null
          ? 'current'
          : 'at_close_v${s.closeBasis}',
      if (s.closeId != null) 'period_close_id': s.closeId,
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
    yield ReceiptLine(text.basis);
    yield ReceiptLine('${text.t('businessReportGenerated')} ${text.generated}');
    yield ReceiptLine('${text.t('businessReportEndExclusive')} ${_utc(s.end)}');
    if (s.filter != emptyBusinessFilter) {
      yield ReceiptLine(
        '${text.t('businessReportFilters')} ${[if (s.filter.account case final id?) s.accounts[id] ?? id, if (s.filter.category case final id?) id == 'payroll:labor' ? text.t('financeSeed_payrollLabor') : s.categories[id] ?? id, if (s.filter.kind case final kind?) text.t('financeName_$kind'), ?s.filter.status].join(' · ')}',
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
      for (final component in text.balanceComponents(b)) {
        write({
          'row_type': 'balance_component',
          'metric': component.field,
          'label': text.account(b),
          'state': component.state.name,
          'amount_micros': component.micros,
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
    if (s.closeId != null) return;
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
