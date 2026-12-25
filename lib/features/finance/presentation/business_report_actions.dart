part of 'finance_screen.dart';

class _BusinessDetails extends StatelessWidget {
  const _BusinessDetails(
    this.snapshot,
    this.metric, {
    this.account,
    this.group,
  });

  final BusinessReportSnapshot snapshot;
  final BusinessMetric metric;
  final String? account;
  final BusinessGroup? group;

  @override
  Widget build(BuildContext context) =>
      ManagementGate(child: _BusinessDetailPage(this));
}

class _BusinessDetailPage extends StatefulWidget {
  const _BusinessDetailPage(this.selection);
  final _BusinessDetails selection;

  @override
  State<_BusinessDetailPage> createState() => _BusinessDetailPageState();
}

class _BusinessDetailPageState extends State<_BusinessDetailPage> {
  late final app = context.read<AppServices>();
  late final selection = widget.selection;
  final rows = <BusinessDetail>[];
  BusinessDetailCursor? cursor;
  bool busy = false, initialized = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    _next();
  }

  Future<void> _next() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final next = await app.finance.businessDetails(
        selection.snapshot,
        selection.metric,
        after: cursor,
        account: selection.account,
        group: selection.group,
      );
      if (mounted) {
        setState(() {
          initialized = true;
          rows.addAll(next.rows);
          cursor = next.next;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget? _source(BusinessDetail detail) {
    if (selection.metric == BusinessMetric.unresolvedReceiptFunding) {
      return ReceiptFundingHistoryScreen(receipt: EntityId(detail.source));
    }
    if (detail.kind == 'stock' &&
        detail.related != null &&
        const {
          BusinessMetric.stockLoss,
          BusinessMetric.unclassifiedStock,
        }.contains(selection.metric)) {
      return InventoryHistoryScreen(productId: EntityId(detail.related!));
    }
    if (detail.kind == 'observation') {
      return const FinanceScreen(section: FinanceSection.reconciliation);
    }
    if (detail.kind == 'difference') {
      return const FinanceScreen(section: FinanceSection.payouts);
    }
    if (detail.cursor.id != detail.source) {
      return _FinanceDetail(detail.cursor.id, selection.snapshot.generation);
    }
    return switch (detail.kind) {
      'sale' => SaleDetailScreen(id: EntityId(detail.source)),
      'saleReturn' => SaleReturnDetailScreen(id: EntityId(detail.source)),
      'saleReversal' when detail.related != null => SaleDetailScreen(
        id: EntityId(detail.related!),
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ManagementSessionProvider>();
    if (!session.unlocked ||
        session.service.generation != selection.snapshot.session) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(tr(context, 'businessReportChanged'))),
      );
    }
    final text = BusinessReportText(
      AppLocalizations.of(context)!,
      app.management.clock,
      selection.snapshot,
    );
    final totals = selection.snapshot.rows.where(
      (r) => r.metric == selection.metric,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          text.metric(selection.metric, state: totals.firstOrNull?.state),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: rows.length + 1,
        itemBuilder: (context, index) {
          if (index == rows.length) {
            if (busy) return const Center(child: CircularProgressIndicator());
            if (error != null) return Text(_error(context, error));
            if (cursor != null) {
              return TextButton(
                onPressed: _next,
                child: Text(tr(context, 'businessReportMore')),
              );
            }
            return initialized && rows.isEmpty
                ? Text(tr(context, 'businessReportState_empty'))
                : const SizedBox.shrink();
          }
          final detail = rows[index];
          final source = _source(detail);
          return ListTile(
            title: Text(
              '${_name(context, detail.kind)} · ${text.amount(detail.micros)}',
            ),
            subtitle: Text(
              [
                '${app.management.clock.displayTime(detail.cursor.at, selection.snapshot.zone)} · ${_businessStatus(context, detail.status)}',
                if (detail.accountName != null) detail.accountName!,
                if (detail.categoryName != null)
                  text.category(detail.categoryName, detail.categorySeed),
                if (selection.metric == BusinessMetric.stockLoss &&
                    detail.cursor.leg != 'waste')
                  text.t('stocktakeCause_${detail.cursor.leg}'),
                '${text.t('businessReportSource')} ${detail.source}',
                if (detail.related != null)
                  '${text.t('businessReportRelated')} ${detail.related}',
              ].join('\n'),
            ),
            trailing: source == null ? null : const Icon(Icons.chevron_right),
            onTap: source == null ? null : () => _open<void>(context, source),
          );
        },
      ),
    );
  }
}

class BusinessReportSettingsScreen extends StatelessWidget {
  const BusinessReportSettingsScreen({super.key, this.focus});
  final BusinessReportOption? focus;

  @override
  Widget build(BuildContext context) =>
      ManagementGate(child: _BusinessReportSettings(focus));
}

class _BusinessReportSettings extends StatefulWidget {
  const _BusinessReportSettings(this.focus);
  final BusinessReportOption? focus;

  @override
  State<_BusinessReportSettings> createState() =>
      _BusinessReportSettingsState();
}

class _BusinessReportSettingsState extends State<_BusinessReportSettings> {
  late final app = context.read<AppServices>();
  late Future<BusinessReportPolicy> data = app.finance.businessReportPolicy();
  int? edit;
  bool usePreset = false, busy = false;
  Object? error;

  Future<void> _save(BusinessReportPolicy policy) async {
    final generation = app.database.generation;
    final value = usePreset ? null : edit;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!await freshAuthentication(
            context,
            financePurpose,
            waitForExit: true,
          ) ||
          !mounted) {
        return;
      }
      await app.finance.saveBusinessReportPolicy(
        value,
        expected: policy,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (!mounted) return;
      setState(() {
        edit = null;
        usePreset = false;
        data = app.finance.businessReportPolicy();
      });
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'businessReportSettings'))),
    body: FutureBuilder(
      future: data,
      builder: (context, value) {
        if (value.hasError) {
          return Center(child: Text(_error(context, value.error)));
        }
        final policy = value.data;
        if (policy == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final flags = usePreset ? policy.defaults : edit ?? policy.flags;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr(context, 'businessReportSettingsHint')),
            for (final option in BusinessReportOption.values)
              Card(
                color: widget.focus == option
                    ? Theme.of(context).colorScheme.secondaryContainer
                    : null,
                child: SwitchListTile(
                  autofocus: widget.focus == option,
                  title: Text(
                    tr(context, 'businessReportOption_${option.name}'),
                  ),
                  value: flags & option.bit != 0,
                  onChanged: busy
                      ? null
                      : (value) => setState(() {
                          usePreset = false;
                          edit = value
                              ? flags | option.bit
                              : flags & ~option.bit;
                        }),
                ),
              ),
            if (policy.override != null || edit != null)
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        usePreset = true;
                        edit = null;
                      }),
                child: Text(tr(context, 'businessReportUsePreset')),
              ),
            if (error != null) Text(_error(context, error)),
            FilledButton(
              onPressed: busy || edit == null && !usePreset
                  ? null
                  : () => _save(policy),
              child: Text(tr(context, 'saveSettings')),
            ),
          ],
        );
      },
    ),
  );
}

class _BusinessExport extends StatelessWidget {
  const _BusinessExport(BusinessReportSnapshot this.report, this.format)
    : analytics = null,
      investor = null;
  const _BusinessExport.analytics(AnalyticsSnapshot this.analytics, this.format)
    : report = null,
      investor = null;
  const _BusinessExport.investor(
    InvestorReportSnapshot this.investor,
    this.format,
  ) : report = null,
      analytics = null;
  final BusinessReportSnapshot? report;
  final AnalyticsSnapshot? analytics;
  final InvestorReportSnapshot? investor;
  BusinessReportSnapshot get snapshot => report ?? analytics!.current;
  final BusinessReportFormat format;

  @override
  Widget build(BuildContext context) =>
      ManagementGate(child: _BusinessExportPage(this));
}

class _BusinessExportPage extends StatefulWidget {
  const _BusinessExportPage(this.request);
  final _BusinessExport request;

  @override
  State<_BusinessExportPage> createState() => _BusinessExportPageState();
}

class _BusinessExportPageState extends State<_BusinessExportPage> {
  late final app = context.read<AppServices>();
  late final destination = ReportDestinationService(app.management);
  late final request = widget.request;
  final control = ReportExportControl();
  String? token, message;
  ReportArtifact? artifact;
  bool busy = false;

  String get filename =>
      'skybee-finance-${request.investor?.scope.name ?? request.analytics?.view.name ?? request.snapshot.report.name}-${(request.investor?.period ?? request.snapshot.period).last.iso}.${request.format.name}';

  Future<void> _authorize({bool staged = false}) {
    if (request.investor case final investor?) {
      return app.finance.requireInvestorReport(
        investor,
        exporting: true,
        staged: staged,
      );
    }
    if (request.analytics case final analytics?) {
      return app.finance.requireAnalyticsSnapshot(
        analytics,
        exporting: true,
        staged: staged,
      );
    }
    return staged
        ? app.finance.authorizeBusinessExportRelease(request.snapshot)
        : app.finance.requireBusinessSnapshot(
            request.snapshot,
            exporting: true,
          );
  }

  Future<void> _clear() async {
    final previous = token;
    token = null;
    final result = artifact;
    artifact = null;
    try {
      if (previous != null) await destination.cancel(previous);
    } finally {
      await result?.dispose();
    }
  }

  Future<void> _start() async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final labels = AppLocalizations.of(context)!;
      final exporter = BusinessReportExporter(app.finance, app.reportGate);
      final analytics = request.analytics;
      final investor = request.investor;
      final result = await (investor != null
          ? exporter.prepareInvestor(investor, request.format, labels, control)
          : analytics == null
          ? exporter.prepare(request.snapshot, request.format, labels, control)
          : exporter.prepareAnalytics(
              analytics,
              request.format,
              labels,
              control,
            ));
      if (!mounted) {
        await result.dispose();
        return;
      }
      artifact = result;
      if (result.browserCsv case final bytes?) {
        try {
          await _authorize();
          if (!mounted) return;
          result.requireCurrent(app.management);
          downloadBrowserFile(filename, request.format.mime, bytes);
          message = 'm56WebDownloadStarted';
        } finally {
          bytes.fillRange(0, bytes.length, 0);
          await _clear();
        }
        return;
      }
      token = await destination.choose(
        xlsx: false,
        filename: filename,
        mime: request.format.mime,
      );
      if (!mounted || token == null) await _clear();
    } catch (e) {
      message = e is AppError ? e.message : 'businessReportExportFailed';
      await _clear();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _write() async {
    setState(() => busy = true);
    try {
      await _authorize(staged: true);
      if (!mounted) return;
      await destination.write(token!, artifact!);
      message = 'm51ExportVerified';
    } catch (e) {
      message = e is AppError ? e.message : 'businessReportExportFailed';
    } finally {
      await _clear();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    control.cancel();
    if (!busy) _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final investor = request.investor;
    final text = investor == null
        ? BusinessReportText(
            AppLocalizations.of(context)!,
            app.management.clock,
            request.snapshot,
          )
        : null;
    final label = tr(
      context,
      request.format == BusinessReportFormat.pdf
          ? 'businessReportExportPdf'
          : 'businessReportExportCsv',
    );
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            investor != null
                ? tr(context, 'investorReport_${investor.scope.name}')
                : request.analytics == null
                ? text!.title
                : tr(context, 'analyticsExportSummary'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            investor != null
                ? '${investor.period.first.iso} – ${investor.period.last.iso} · ${investor.zone}'
                : '${text!.period} · ${request.snapshot.zone}',
          ),
          if (busy) const LinearProgressIndicator(),
          if (message != null) Text(tr(context, message!)),
          FilledButton(
            onPressed: busy
                ? null
                : token == null
                ? _start
                : _write,
            child: Text(
              token == null ? label : tr(context, 'businessReportSaveFile'),
            ),
          ),
        ],
      ),
    );
  }
}
