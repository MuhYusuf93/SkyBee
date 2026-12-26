import '../../../core/presentation/delayed_operation_status.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/platform/browser_tools.dart';
import 'package:path/path.dart' as p;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_services.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../domain/report_models.dart';
import '../domain/grouped_profit.dart';
import '../domain/report_profit.dart';
import '../domain/operational_report.dart';
import '../application/report_export_service.dart';
import '../application/report_destination_service.dart';

/// Only progress and bounded artifact handles live in the route, never SQL rows.
class ReportExportScreen extends StatefulWidget {
  const ReportExportScreen({
    super.key,
    this.filter,
    this.operational,
    this.profitPeriod,
    this.grouped,
  }) : assert((filter == null) != (operational == null));
  final ReportFilter? filter;
  final OperationalScope? operational;
  final ReportProfitPeriod? profitPeriod;
  final GroupProfitScope? grouped;
  @override
  State<ReportExportScreen> createState() => _ReportExportState();
}

class _ReportExportState extends State<ReportExportScreen> {
  ReportExportControl? control;
  ReportArtifact? artifact;
  ReportDestinationService? destination;
  String? token, message;
  bool busy = false, xlsx = !kIsWeb, writing = false;
  int rows = 0;
  void cancel() {
    control?.cancel();
    final selected = token;
    if (selected != null) unawaited(destination!.cancel(selected));
  }

  Future<void> generate() async {
    if (busy || artifact != null) return;
    final job = ReportExportControl();
    setState(() {
      control = job;
      busy = true;
      message = null;
      rows = 0;
    });
    final app = context.read<AppServices>();
    final generation = app.database.generation;
    final session = app.management.generation;
    final language = Localizations.localeOf(context).languageCode;
    if (!kIsWeb) destination = ReportDestinationService(app.management);
    try {
      void progress(int n) {
        if (mounted &&
            !job.cancelled &&
            ModalRoute.isCurrentOf(context) != false &&
            app.database.generation == generation &&
            app.management.generation == session &&
            n != rows) {
          setState(() => rows = n);
        }
      }

      final result = widget.operational != null
          ? await app.operationalReports.export(
              widget.operational!,
              xlsx: xlsx,
              language: language,
              control: job,
              progress: progress,
            )
          : await app.reportExport.create(
              widget.filter!,
              xlsx: xlsx,
              language: language,
              profitPeriod: widget.profitPeriod,
              grouped: widget.grouped,
              control: job,
              progress: progress,
            );
      if (!mounted) {
        await result.dispose();
        return;
      }
      if (job.cancelled) {
        await result.dispose();
        throw const ReportExportCancelled();
      }
      if (result.browserCsv case final bytes?) {
        result.requireCurrent(app.management);
        downloadBrowserFile(
          'skybee-kasir-report-${DateTime.now().millisecondsSinceEpoch}.csv',
          'text/csv;charset=utf-8',
          bytes,
        );
        message = 'm56WebDownloadStarted';
        return;
      }
      artifact = result;
      token = await destination!.choose(
        xlsx: xlsx,
        filename: xlsx ? p.basename(result.file.path) : null,
      );
      if (!mounted) {
        if (token != null) await destination!.cancel(token!);
        await result.dispose();
        return;
      }
      if (token == null || job.cancelled) {
        await _discardArtifact();
        message = 'm5Cancelled';
        return;
      }
      message = 'm51ExportSelected';
    } on ReportExportCancelled {
      message = 'm5Cancelled';
    } on Object {
      await _discardArtifact();
      message = 'm51ExportFailed';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _discardArtifact() async {
    final selected = token;
    final staged = artifact;
    token = null;
    artifact = null;
    try {
      if (selected != null) await destination!.cancel(selected);
    } finally {
      await staged?.dispose();
    }
  }

  Future<void> write() async {
    if (busy || token == null || artifact == null) return;
    setState(() => busy = writing = true);
    try {
      await destination!.write(token!, artifact!);
      // The destination service has verified the completed write. A late
      // cancel request cannot cancel bytes that have already been confirmed.
      message = 'm51ExportVerified';
    } on Object {
      message = control?.cancelled == true ? 'm5Cancelled' : 'm51ExportFailed';
    } finally {
      token = null;
      await artifact?.dispose();
      artifact = null;
      if (mounted) setState(() => busy = writing = false);
    }
  }

  @override
  void dispose() {
    control?.cancel();
    if (token != null) unawaited(destination!.cancel(token!));
    if (!busy) unawaited(artifact?.dispose() ?? Future<void>.value());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'm51Export'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!kIsWeb) Text(tr(context, 'm51ExportPolicy')),
          const SizedBox(height: 12),
          if (!kIsWeb)
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('CSV')),
                ButtonSegment(value: true, label: Text('XLSX')),
              ],
              selected: {xlsx},
              onSelectionChanged: busy || artifact != null
                  ? null
                  : (v) => setState(() => xlsx = v.single),
            ),
          DelayedOperationStatus(
            active: busy,
            label: tr(
              context,
              writing ? 'operationWritingReport' : 'operationPreparingReport',
            ),
            detail: rows == 0
                ? null
                : Text('${tr(context, 'm51ExportRows')}: $rows'),
          ),
          if (busy)
            TextButton(
              onPressed: control?.cancelled == true
                  ? null
                  : () => setState(cancel),
              child: Text(tr(context, 'cancel')),
            ),
          if (message != null)
            Text(
              tr(context, message!),
              key: const ValueKey('report-export-status'),
            ),
          FilledButton(
            onPressed: busy || artifact != null ? null : generate,
            child: Text(tr(context, kIsWeb ? 'm56WebCsv' : 'm51ExportCreate')),
          ),
          if (token != null)
            FilledButton(
              onPressed: busy ? null : write,
              child: Text(tr(context, 'm51ExportWrite')),
            ),
          if (artifact != null && !busy)
            TextButton(
              onPressed: () async {
                await _discardArtifact();
                if (mounted) setState(() => message = 'm5Cancelled');
              },
              child: Text(tr(context, 'cancel')),
            ),
        ],
      ),
    ),
  );
}
