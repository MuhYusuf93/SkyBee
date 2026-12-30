part of 'payroll_screen.dart';

class PayrollAdvanceDetailScreen extends StatelessWidget {
  const PayrollAdvanceDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => _PayrollAdvanceView(id: id));
}

class _PayrollAdvanceView extends StatefulWidget {
  const _PayrollAdvanceView({required this.id});
  final String id;

  @override
  State<_PayrollAdvanceView> createState() => _PayrollAdvanceViewState();
}

class _PayrollAdvanceViewState extends State<_PayrollAdvanceView> {
  late final _read = context.read<AppServices>().payroll.payrollAdvanceDetail;
  late var _detail = _read(widget.id);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'payrollAdvance'))),
    body: FutureBuilder(
      future: _detail,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return Center(
            child: CircularProgressIndicator(
              semanticsLabel: tr(context, 'loading'),
            ),
          );
        }
        if (result.error case final failure?) {
          final missing =
              failure is AppError && failure.message == 'payrollInvalid';
          final retry = canRetryRead(failure, {
            'payrollInvalid',
            'payrollChanged',
            'payrollDisabled',
            'storeProfileSensitiveNeedsPin',
            'm53OwnerRequired',
            'managementSessionLockedEnterPinAgain',
            'sessionLockedEnterPinAgain',
          });
          return _contents([
            LoadFailure(
              message: tr(
                context,
                missing ? 'payrollAdvanceMissing' : safeError(failure),
              ),
              onAction: retry
                  ? () {
                      final detail = _read(widget.id);
                      setState(() {
                        _detail = detail;
                      });
                    }
                  : () => Navigator.maybePop(context),
              action: retry ? 'tryAgain' : 'goBack',
            ),
          ]);
        }
        final row = result.data!.advance;
        return _contents([
          Text(
            row['name'] as String,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(row['day'] as String),
          Text(row['reason'] as String),
          for (final (key, value) in [
            ('payrollAmount', row['amount'] as int),
            ('payrollInstallment', row['installment'] as int),
            ('payrollAllocated', row['allocated'] as int),
            (
              'payrollBalance',
              (row['amount'] as int) - (row['allocated'] as int),
            ),
          ])
            ListTile(
              title: Text(tr(context, key)),
              subtitle: Text(_money(context, row, value)),
            ),
          for (final entry in result.data!.journal)
            ListTile(
              title: Text(tr(context, 'financeName_${entry['kind']}')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _push(
                context,
                FinanceJournalEntryScreen(id: 'payroll:${entry['id']}'),
              ),
            ),
        ]);
      },
    ),
  );
}

class PayrollFinanceScreen extends StatelessWidget {
  const PayrollFinanceScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => const _PayrollFinanceView());
}

Future<void> _withPayrollProof(
  BuildContext context,
  Future<void> Function(FreshActionProof) apply,
) async {
  final app = context.read<AppServices>();
  final grant = app.payroll.grant;
  final ready = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const PinScreen(freshPurpose: 'payroll')),
  );
  if (ready != true || !context.mounted) return;
  await app.payroll.recheck(grant);
  final proof = app.management.claimFresh('payroll');
  try {
    await apply(proof);
  } finally {
    app.management.releaseClaim(proof);
  }
}

Future<PayrollFunds?> _choosePayrollFunds(
  BuildContext context,
  int amount, {
  bool incoming = false,
  bool batch = false,
}) async {
  final app = context.read<AppServices>();
  final accounts = (await app.payroll.payrollFundAccounts())
      .where((row) => !batch || row['kind'] != 'drawer')
      .toList();
  if (!context.mounted) return null;
  if (accounts.isEmpty) throw const AppError('payrollFinanceFundsRequired');
  final codec = await _codec(context);
  if (!context.mounted) return null;
  final form = await _form(
    context,
    'payrollFinanceFunds',
    [
      _options('payrollFinanceFunds', {
        for (final row in accounts) row['id'] as String: row['name'] as String,
      }),
      _options('payrollFinanceOccurred', {
        'no': 'm572SetupOff',
        'yes': 'm572SetupOn',
      }),
    ],
    summary: [
      tr(
        context,
        incoming ? 'payrollFinanceActualReturn' : 'payrollFinanceActualPayment',
      ),
      codec.formatSignedMinor(BigInt.from(amount)),
    ],
  );
  if (form == null || !context.mounted || form[1] != 'yes') return null;
  final account = accounts.singleWhere((row) => row['id'] == form.first);
  final id = account['id'] as String;
  final revision = account['revision'] as int;
  if (account['kind'] != 'drawer') {
    return (account: id, revision: revision, session: null, pieces: null);
  }
  final state = await app.cashDrawerHistory.policyState();
  if (!context.mounted) return null;
  final session = state.currentSession;
  if (session == null) throw const AppError('financeManualDrawer');
  final denominations = CashDenominations.forCurrency(codec.policy);
  final counts = await _form(context, 'payrollFinanceDrawerPieces', [
    for (final denomination in denominations)
      _field(
        codec.formatSignedMinor(BigInt.from(denomination)),
        initial: '0',
        number: true,
      ),
  ]);
  if (counts == null || !context.mounted) return null;
  final pieces = CashPieces(codec.policy, {
    for (final (index, value) in denominations.indexed)
      value: int.parse(counts[index]),
  });
  if (pieces.total.amountMinor != amount) {
    throw const AppError('financeManualDrawer');
  }
  return (
    account: id,
    revision: revision,
    session: session.id.value,
    pieces: pieces,
  );
}

class _PayrollFinanceView extends StatefulWidget {
  const _PayrollFinanceView();
  @override
  State<_PayrollFinanceView> createState() => _PayrollFinanceViewState();
}

class _PayrollFinanceViewState extends State<_PayrollFinanceView> {
  late Future<({bool financeOpen, int? cutover})> _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _status = context.read<AppServices>().payroll.financeStatus();
  }

  Future<void> _activate() async {
    setState(() => _busy = true);
    final payroll = context.read<AppServices>().payroll;
    try {
      final preview = await payroll.previewPayrollCutover();
      if (!mounted) return;
      final codec = await _codec(context);
      if (!mounted) return;
      String positionLabel(PayrollOpeningPosition row) => switch (row.type) {
        'advance' => 'businessReportMetric_employeeAdvanceReceivable',
        _ when row.amount < 0 => 'businessReportMetric_payrollOverpaid',
        _ => 'businessReportMetric_payrollPayable',
      };
      final groups = <String, BigInt>{};
      for (final row in preview.positions) {
        groups.update(
          positionLabel(row),
          (prior) => prior + BigInt.from(row.amount.abs()),
          ifAbsent: () => BigInt.from(row.amount.abs()),
        );
      }
      if (preview.positions.isNotEmpty) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => _SecurePayroll(
              (listContext) => Scaffold(
                appBar: AppBar(
                  title: Text(
                    tr(listContext, 'payrollFinanceOpeningPositions'),
                  ),
                ),
                body: ListView.builder(
                  itemCount: preview.positions.length,
                  itemBuilder: (rowContext, index) {
                    final row = preview.positions[index];
                    return ListTile(
                      title: Text(row.employee),
                      subtitle: Text(tr(rowContext, positionLabel(row))),
                      trailing: Text(
                        codec.formatSignedMinor(BigInt.from(row.amount.abs())),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        if (!mounted) return;
      }
      final form = await _form(
        context,
        'payrollFinanceCutover',
        [
          _field('payrollReason'),
          _options('payrollFinanceOpeningConfirmed', {
            'no': 'm572SetupOff',
            'yes': 'm572SetupOn',
          }),
        ],
        summary: [
          tr(context, 'payrollFinanceOpeningHelp'),
          for (final entry in groups.entries)
            '${tr(context, entry.key)} · ${codec.formatSignedMinor(entry.value)}',
          if (preview.priorExpenses.isNotEmpty)
            '${tr(context, 'payrollFinancePriorExpenses')} ${preview.priorExpenses.length}',
        ],
      );
      if (form == null || !mounted || form[1] != 'yes') return;
      final operation = _ids.next().value;
      await _withPayrollProof(
        context,
        (proof) => payroll.confirmPayrollCutover(
          preview,
          operation,
          form.first,
          proof,
        ),
      );
      if (mounted) setState(() => _status = payroll.financeStatus());
    } catch (error) {
      if (mounted) _notify(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'payrollFinanceTitle'))),
    body: FutureBuilder(
      future: _status,
      builder: (context, state) {
        if (state.hasError) {
          return _contents([Text(tr(context, safeError(state.error!)))]);
        }
        if (!state.hasData || _busy) {
          return const Center(child: CircularProgressIndicator());
        }
        final status = state.data!;
        return _contents([
          Text(
            tr(
              context,
              status.cutover == null
                  ? 'payrollOperational'
                  : 'payrollFinancePosted',
            ),
          ),
          if (status.cutover case final int cutover)
            Text(
              MaterialLocalizations.of(
                context,
              ).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(cutover)),
            )
          else if (status.financeOpen)
            FilledButton(
              onPressed: _activate,
              child: Text(tr(context, 'payrollFinanceCutover')),
            )
          else
            Text(tr(context, 'payrollFinanceSetupRequired')),
        ]);
      },
    ),
  );
}

class EmployeeAnalyticsScreen extends StatelessWidget {
  const EmployeeAnalyticsScreen({super.key}) : load = null;

  @visibleForTesting
  const EmployeeAnalyticsScreen.withLoader(this.load, {super.key});

  final Future<EmployeeAnalyticsResult> Function(EmployeeAnalyticsQuery)? load;

  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => _EmployeeAnalyticsView(load: load));
}

class _EmployeeAnalyticsView extends StatefulWidget {
  const _EmployeeAnalyticsView({this.load});
  final Future<EmployeeAnalyticsResult> Function(EmployeeAnalyticsQuery)? load;
  @override
  State<_EmployeeAnalyticsView> createState() => _EmployeeAnalyticsViewState();
}

enum _EmployeeAnalyticsTab { labor, attendance, payments }

typedef _AnalyticsSnapshot = ({
  EmployeeAnalyticsQuery query,
  EmployeeAnalyticsResult data,
  PayrollGrant grant,
});

class _EmployeeAnalyticsViewState extends State<_EmployeeAnalyticsView> {
  Future<_AnalyticsSnapshot>? _result;
  EmployeeAnalyticsQuery? _query;
  Object? _initialError;
  bool _exporting = false;
  var _tab = _EmployeeAnalyticsTab.labor;
  var _report = EmployeeAnalyticsReportKind.summary;

  @override
  void initState() {
    super.initState();
    _initial();
  }

  Future<void> _initial() async {
    final app = context.read<AppServices>();
    try {
      final today = await app.employees.today();
      if (!mounted) return;
      _load((
        first: CalendarDate('${today.substring(0, 7)}-01'),
        last: CalendarDate(today),
        employee: null,
        employeeName: null,
        job: null,
        source: null,
      ));
    } catch (error) {
      if (mounted) setState(() => _initialError = error);
    }
  }

  void _load(EmployeeAnalyticsQuery query) {
    final app = context.read<AppServices>();
    final grant = app.payroll.grant;
    setState(() {
      _query = query;
      _result = () async {
        final data =
            await (widget.load?.call(query) ??
                app.payroll.employeeAnalyticsReport(query, app.finance, grant));
        if (app.payroll.grant != grant) throw const AppError('payrollChanged');
        return (query: query, data: data, grant: grant);
      }();
    });
  }

  Future<void> _filter() async {
    final query = _query!;
    try {
      final form = await _form(context, 'employeeAnalyticsTitle', [
        _field('attendanceFrom', date: true, initial: query.first.iso),
        _field('attendanceTo', date: true, initial: query.last.iso),
        _field('employeeJob', initial: query.job ?? ''),
        _options('payrollSource', {
          'all': 'employeeAll',
          'manual': 'payrollOption_manual',
          'attendance': 'payrollOption_attendance',
        }, initial: query.source?.name ?? 'all'),
      ], analytics: true);
      if (form == null || !mounted) return;
      _load((
        first: CalendarDate(form[0]),
        last: CalendarDate(form[1]),
        employee: query.employee,
        employeeName: query.employeeName,
        job: form[2].isEmpty ? null : form[2],
        source: form[3] == 'all' ? null : PayrollSource.values.byName(form[3]),
      ));
    } catch (error) {
      if (mounted) _notify(context, error);
    }
  }

  Future<void> _filterEmployee() async {
    try {
      final employee = (await _chooseEmployees(
        context,
        analytics: true,
      )).singleOrNull;
      if (!mounted || employee == null) return;
      final query = _query!;
      _load((
        first: query.first,
        last: query.last,
        employee: employee.id,
        employeeName: employee.name,
        job: query.job,
        source: query.source,
      ));
    } catch (error) {
      if (mounted) _notify(context, error);
    }
  }

  List<(String, String)> _rows(
    _AnalyticsSnapshot snapshot, [
    _EmployeeAnalyticsTab? tab,
  ]) {
    final (result, ratios) = snapshot.data;
    final codec = MoneyCodec(
      CurrencyPolicy.forCode(result.currency),
      _language(context) == 'id' ? 'id_ID' : 'en_US',
    );
    String money(BigInt? value) => value == null
        ? tr(context, 'businessReportState_unknown')
        : codec.formatSignedMinor(value);
    String percentage(int? value) => value == null
        ? tr(context, 'businessReportState_unknown')
        : '${formatPayrollDecimal(value, 1, _language(context) == 'id' ? ',' : '.')}%';
    final labor = [
      (
        'employeeAnalyticsActive',
        result.activeEmployees?.toString() ??
            tr(context, 'businessReportState_unknown'),
      ),
      ('employeeAnalyticsEmployees', '${result.employees}'),
      ('payrollGross', money(result.gross)),
      ('payrollDeductions', money(result.deductions)),
      ('payrollNet', money(result.net)),
      ('employeeAnalyticsDraftNet', money(result.draftNet)),
      (
        'employeeAnalyticsLabor',
        result.laborPartial
            ? '${money(result.recordedLabor)} · ${tr(context, 'businessReportState_partial')}'
            : money(result.recordedLabor),
      ),
      ('employeeAnalyticsPreviousLabor', money(result.previousLabor)),
      for (final period in result.trend)
        (
          '${tr(context, 'employeeAnalyticsLabor')} · ${period.first.iso} / ${period.last.iso}',
          '${money(period.labor)}${period.partial ? ' · ${tr(context, 'businessReportState_partial')}' : ''}',
        ),
      ('employeeAnalyticsLaborSales', percentage(ratios.sales)),
      ('employeeAnalyticsLaborGross', percentage(ratios.gross)),
      ('employeeAnalyticsAverage', money(result.averageGross)),
      (
        'employeeAnalyticsLaborEmployees',
        result.laborEmployees?.toString() ??
            tr(context, 'businessReportState_unknown'),
      ),
      ('employeeAnalyticsPostedAverage', money(result.averageLabor)),
      (
        'employeeAnalyticsLaborHour',
        result.laborPerHour == null
            ? '${money(null)} · ${tr(context, 'employeeAnalyticsLaborHourUnknown')}'
            : money(result.laborPerHour),
      ),
      (
        'employeeAnalyticsLaborHourCoverage',
        result.laborCohortMilliseconds == null
            ? tr(context, 'businessReportState_unknown')
            : '${result.laborCohortMilliseconds! ~/ 60000}',
      ),
      for (final component in result.components)
        (
          component['label'] as String,
          money(readExactSqlSum(component, 'amount')),
        ),
      if (result.componentsLimited)
        (
          'employeeAnalyticsComponents',
          tr(context, 'employeeAnalyticsNarrowReport'),
        ),
    ];
    final payments = [
      (
        'employeeAnalyticsLabor',
        result.laborPartial
            ? '${money(result.recordedLabor)} · ${tr(context, 'businessReportState_partial')}'
            : money(result.recordedLabor),
      ),
      ('employeeAnalyticsActualPaid', money(result.paid)),
      ('businessReportMetric_payrollPayable', money(result.unpaid)),
      ('businessReportMetric_payrollOverpaid', money(result.overpaid)),
      (
        'businessReportMetric_employeeAdvanceReceivable',
        money(result.advances),
      ),
      ('payrollAdvance', tr(context, 'employeeAnalyticsAdvanceScope')),
    ];
    final attendance = snapshot.query.source == PayrollSource.manual
        ? [
            (
              'employeeAnalyticsAttendanceTab',
              tr(context, 'businessReportState_unknown'),
            ),
          ]
        : [
            (
              'payrollDayUnits',
              result.workMilliseconds == null
                  ? tr(context, 'businessReportState_unknown')
                  : '${result.workedDays}',
            ),
            (
              'payrollWorkMinutes',
              result.workMilliseconds == null
                  ? tr(context, 'businessReportState_unknown')
                  : '${result.workMilliseconds! ~/ 60000}',
            ),
            ('employeeAnalyticsOvertime', '${result.approvedOvertime}'),
            ('employeeAnalyticsOvertimePending', '${result.pendingOvertime}'),
            for (final item in result.approvedLeave)
              (
                'attendanceCategory_${item.category}',
                formatPayrollDecimal(item.halfDays * 5, 1, codec.decimal),
              ),
            (
              'employeeAnalyticsAttendanceRate',
              result.scheduledDays == null
                  ? tr(
                      context,
                      result.calendarRangeLimit
                          ? 'employeeAnalyticsNarrowCalendar'
                          : 'employeeAnalyticsNoCalendar',
                    )
                  : '${result.presentScheduled} / ${result.scheduledDays} · '
                        '${formatPayrollDecimal(result.presentScheduled! * 1000 ~/ result.scheduledDays!, 1, _language(context) == 'id' ? ',' : '.')}%'
                        '${(result.unassessedDays ?? 0) > 0 ? ' · ${tr(context, 'businessReportState_partial')}' : ''}',
            ),
            (
              'employeeAnalyticsScheduledMinutes',
              result.scheduledMilliseconds == null
                  ? tr(context, 'businessReportState_unknown')
                  : '${result.scheduledMilliseconds! ~/ 60000}',
            ),
            (
              'employeeAnalyticsUnassessed',
              result.unassessedDays?.toString() ??
                  tr(context, 'businessReportState_unknown'),
            ),
            (
              'employeeAnalyticsAverageLate',
              result.late == 0
                  ? tr(context, 'businessReportState_unknown')
                  : '${result.lateMilliseconds ~/ (result.late * 60000)}',
            ),
            ('employeeAnalyticsIncomplete', '${result.incomplete}'),
            ('employeeAnalyticsConflicts', '${result.conflicts}'),
            ('employeeAnalyticsLate', '${result.late}'),
            ('employeeAnalyticsEarly', '${result.early}'),
          ];
    return switch (tab) {
      _EmployeeAnalyticsTab.labor => labor,
      _EmployeeAnalyticsTab.attendance => attendance,
      _EmployeeAnalyticsTab.payments => payments,
      null => [...labor, ...attendance, ...payments],
    };
  }

  Future<void> _export(_AnalyticsSnapshot snapshot, bool pdf) async {
    final app = context.read<AppServices>();
    if (_exporting ||
        app.payroll.grant != snapshot.grant ||
        _query != snapshot.query) {
      return;
    }
    final report = _report;
    final labels = AppLocalizations.of(context)!;
    final data = snapshot.data.$1;
    final codec = MoneyCodec(
      CurrencyPolicy.forCode(data.currency),
      _language(context) == 'id' ? 'id_ID' : 'en_US',
    );
    final rows = _rows(snapshot, switch (report) {
      EmployeeAnalyticsReportKind.payroll => _EmployeeAnalyticsTab.labor,
      EmployeeAnalyticsReportKind.attendance =>
        _EmployeeAnalyticsTab.attendance,
      EmployeeAnalyticsReportKind.reconciliation =>
        _EmployeeAnalyticsTab.payments,
      EmployeeAnalyticsReportKind.summary => null,
    }).map((row) => (tr(context, row.$1), row.$2)).toList();
    final title = tr(context, _analyticsReportLabel(report));
    final span = _span(snapshot.query);
    final scope = _scopeLabel(snapshot.query);
    final contextLine = _storeContext(snapshot.data.$1);
    final filename =
        'skybee-employee-analytics-${report.name}-${snapshot.query.first.iso}-${snapshot.query.last.iso}';
    setState(() => _exporting = true);
    try {
      final details = report == EmployeeAnalyticsReportKind.summary
          ? const <EmployeeAnalyticsDetail>[]
          : await app.payroll.employeeAnalyticsDetails(
              snapshot.query,
              data,
              report,
              snapshot.grant,
            );
      if (!mounted || app.payroll.grant != snapshot.grant) return;
      final entries = [
        for (final detail in details) ...[
          (_analyticsDetailHeading(detail, labels), ''),
          if (detail.note?.isNotEmpty == true) (detail.note!, ''),
          for (final status in detail.statuses)
            (localizedMessage(labels, status), ''),
          for (final amount in detail.amounts)
            (
              localizedMessage(labels, amount.label),
              _analyticsDetailValue(codec, amount),
            ),
        ],
      ];
      final coverage = localizedMessage(labels, 'employeeAnalyticsCoverage');
      final bytes = pdf
          ? await renderDocumentPdf(
              [
                ReceiptLine(title, bold: true),
                ReceiptLine(span),
                ReceiptLine(contextLine),
                if (scope.isNotEmpty) ReceiptLine(scope),
                ReceiptLine(coverage),
                for (final row in [...rows, ...entries])
                  ReceiptLine('${row.$1}  ${row.$2}'),
              ],
              width: 595,
              height: 842,
              margin: 38,
            )
          : inlineWorksheet(title, [
              [title, span],
              [contextLine],
              if (scope.isNotEmpty) [scope],
              [coverage],
              for (final row in [...rows, ...entries]) [row.$1, row.$2],
            ]);
      if (!mounted) {
        bytes.fillRange(0, bytes.length, 0);
        return;
      }
      await _savePayrollFile(
        app,
        filename,
        pdf ? 'pdf' : 'xlsx',
        bytes,
        snapshot.grant,
        analytics: true,
      );
    } catch (error) {
      if (mounted) _notify(context, error);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String _span(EmployeeAnalyticsQuery query) =>
      '${query.first.iso} / ${query.last.iso}';

  String _storeContext(EmployeeAnalytics data) =>
      '${tr(context, 'businessReportTimeZone')} ${data.zone} · ${data.currency}';

  String _scopeLabel(EmployeeAnalyticsQuery query) => [
    ?query.employeeName,
    ?query.job,
    if (query.source case final source?)
      tr(context, 'payrollOption_${source.name}'),
  ].join(' · ');

  Future<void> _details(_AnalyticsSnapshot snapshot) async {
    final kind = switch (_tab) {
      _EmployeeAnalyticsTab.labor => EmployeeAnalyticsReportKind.payroll,
      _EmployeeAnalyticsTab.attendance =>
        EmployeeAnalyticsReportKind.attendance,
      _EmployeeAnalyticsTab.payments =>
        EmployeeAnalyticsReportKind.reconciliation,
    };
    final app = context.read<AppServices>();
    final selected = await showManagedDialog<EmployeeAnalyticsDetail>(
      context: context,
      builder: (_) => ProtectedDialog(
        child: _EmployeeAnalyticsDetailsDialog(snapshot: snapshot, kind: kind),
      ),
    );
    if (!mounted || selected == null) return;
    try {
      await app.payroll.recheckEmployeeAnalytics(snapshot.grant);
      if (!mounted) return;
      if (selected.journal case final id?) {
        await _push(context, FinanceJournalEntryScreen(id: id));
      } else if (selected.advance case final id?) {
        await _push(context, PayrollAdvanceDetailScreen(id: id));
      } else if (selected.slip case final id?) {
        await _push(context, PayrollSlipDetailScreen(id: id));
      } else if (kind == EmployeeAnalyticsReportKind.attendance) {
        final employee = selected.employee;
        await _push(
          context,
          AttendanceManagementScreen(
            history: true,
            initialDay: CalendarDate(selected.date),
            initialEmployee: employee == null
                ? null
                : (id: employee, name: selected.name),
          ),
        );
      }
      if (mounted &&
          _query == snapshot.query &&
          app.database.revision != snapshot.data.$1.revision) {
        _load(snapshot.query);
      }
    } catch (error) {
      if (mounted) _notify(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'employeeAnalyticsTitle')),
      actions: [
        if (_query != null)
          IconButton(
            tooltip: tr(context, 'payrollFilterEmployee'),
            icon: const Icon(Icons.person_search),
            onPressed: _filterEmployee,
          ),
        if (_query != null)
          IconButton(
            tooltip: tr(context, 'selectionTitle'),
            icon: const Icon(Icons.filter_list),
            onPressed: _filter,
          ),
      ],
    ),
    body: FutureBuilder(
      key: ObjectKey(_result),
      future: _result,
      builder: (context, state) {
        final error = state.error ?? (_result == null ? _initialError : null);
        if (error != null) {
          return _contents([
            Text(tr(context, safeError(error))),
            TextButton(
              onPressed: () {
                if (_query case final query?) {
                  _load(query);
                } else {
                  setState(() => _initialError = null);
                  _initial();
                }
              },
              child: Text(tr(context, 'tryAgain')),
            ),
          ]);
        }
        if (state.connectionState != ConnectionState.done || !state.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final snapshot = state.data!;
        final scope = _scopeLabel(snapshot.query);
        return _contents([
          Text(_span(snapshot.query)),
          Text(_storeContext(snapshot.data.$1)),
          if (scope.isNotEmpty) Text(scope),
          if (snapshot.query.employee != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => _load((
                  first: snapshot.query.first,
                  last: snapshot.query.last,
                  employee: null,
                  employeeName: null,
                  job: snapshot.query.job,
                  source: snapshot.query.source,
                )),
                child: Text(tr(context, 'attendanceAllEmployees')),
              ),
            ),
          Text(tr(context, 'employeeAnalyticsCoverage')),
          Wrap(
            spacing: 6,
            children: [
              for (final tab in _EmployeeAnalyticsTab.values)
                ChoiceChip(
                  label: Text(
                    tr(context, switch (tab) {
                      _EmployeeAnalyticsTab.labor =>
                        'employeeAnalyticsLaborTab',
                      _EmployeeAnalyticsTab.attendance =>
                        'employeeAnalyticsAttendanceTab',
                      _EmployeeAnalyticsTab.payments =>
                        'employeeAnalyticsPaymentsTab',
                    }),
                  ),
                  selected: _tab == tab,
                  onSelected: (_) => setState(() => _tab = tab),
                ),
            ],
          ),
          Wrap(
            children: [
              TextButton(
                onPressed: _exporting ? null : () => _export(snapshot, true),
                child: const Text('PDF'),
              ),
              TextButton(
                onPressed: _exporting ? null : () => _export(snapshot, false),
                child: const Text('Excel'),
              ),
              TextButton(
                onPressed: () => _details(snapshot),
                child: Text(tr(context, 'employeeAnalyticsDetails')),
              ),
            ],
          ),
          DropdownButtonFormField<EmployeeAnalyticsReportKind>(
            initialValue: _report,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(context, 'employeeAnalyticsReportType'),
            ),
            items: [
              for (final kind in EmployeeAnalyticsReportKind.values)
                DropdownMenuItem(
                  value: kind,
                  child: Text(
                    tr(context, _analyticsReportLabel(kind)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _report = value);
            },
          ),
          for (final row in _rows(snapshot, _tab))
            ListTile(title: Text(tr(context, row.$1)), subtitle: Text(row.$2)),
        ]);
      },
    ),
  );
}

String _analyticsReportLabel(EmployeeAnalyticsReportKind kind) =>
    switch (kind) {
      EmployeeAnalyticsReportKind.summary => 'employeeAnalyticsTitle',
      EmployeeAnalyticsReportKind.payroll => 'employeeAnalyticsPayrollReport',
      EmployeeAnalyticsReportKind.attendance =>
        'employeeAnalyticsAttendanceReport',
      EmployeeAnalyticsReportKind.reconciliation =>
        'employeeAnalyticsReconciliationReport',
    };

String _analyticsDetailHeading(
  EmployeeAnalyticsDetail row,
  AppLocalizations labels,
) => [
  row.date,
  row.name,
  ?row.job,
  localizedMessage(labels, row.type),
].where((value) => value.isNotEmpty).join(' · ');

String _analyticsDetailValue(
  MoneyCodec codec,
  ({String label, BigInt amount}) amount,
) =>
    amount.label == 'payrollWorkMinutes' ||
        amount.label == 'employeeAnalyticsScheduledMinutes'
    ? '${amount.amount}'
    : codec.formatSignedMinor(amount.amount);

class _EmployeeAnalyticsDetailsDialog extends StatefulWidget {
  const _EmployeeAnalyticsDetailsDialog({
    required this.snapshot,
    required this.kind,
  });
  final _AnalyticsSnapshot snapshot;
  final EmployeeAnalyticsReportKind kind;

  @override
  State<_EmployeeAnalyticsDetailsDialog> createState() =>
      _EmployeeAnalyticsDetailsDialogState();
}

class _EmployeeAnalyticsDetailsDialogState
    extends State<_EmployeeAnalyticsDetailsDialog> {
  var _page = 0;
  late final _details = context
      .read<AppServices>()
      .payroll
      .employeeAnalyticsDetails(
        widget.snapshot.query,
        widget.snapshot.data.$1,
        widget.kind,
        widget.snapshot.grant,
      );

  @override
  Widget build(BuildContext context) {
    const pageSize = 20;
    final labels = AppLocalizations.of(context)!;
    final codec = MoneyCodec(
      CurrencyPolicy.forCode(widget.snapshot.data.$1.currency),
      _language(context) == 'id' ? 'id_ID' : 'en_US',
    );
    return AlertDialog(
      title: Text(tr(context, _analyticsReportLabel(widget.kind))),
      content: SizedBox(
        width: 520,
        height: 430,
        child: FutureBuilder(
          future: _details,
          builder: (context, state) {
            if (state.hasError) {
              return Text(tr(context, safeError(state.error!)));
            }
            if (!state.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = state.data!;
            if (rows.isEmpty) {
              return Text(tr(context, 'employeeAnalyticsNoDetails'));
            }
            return ListView(
              shrinkWrap: true,
              children: [
                for (final row in rows.skip(_page * pageSize).take(pageSize))
                  ListTile(
                    title: Text(_analyticsDetailHeading(row, labels)),
                    subtitle: Text(
                      [
                        if (row.note?.isNotEmpty == true) row.note!,
                        for (final amount in row.amounts)
                          '${localizedMessage(labels, amount.label)} ${_analyticsDetailValue(codec, amount)}',
                        for (final status in row.statuses)
                          localizedMessage(labels, status),
                      ].join('\n'),
                    ),
                    onTap:
                        row.journal != null ||
                            row.slip != null ||
                            row.advance != null ||
                            widget.kind ==
                                EmployeeAnalyticsReportKind.attendance
                        ? () => Navigator.pop(context, row)
                        : null,
                  ),
                Wrap(
                  children: [
                    if (_page > 0)
                      TextButton(
                        onPressed: () => setState(() => _page--),
                        child: Text(
                          tr(context, 'payrollFinanceExpensePrevious'),
                        ),
                      ),
                    if ((_page + 1) * pageSize < rows.length)
                      TextButton(
                        onPressed: () => setState(() => _page++),
                        child: Text(tr(context, 'loadMore')),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'close')),
        ),
      ],
    );
  }
}
