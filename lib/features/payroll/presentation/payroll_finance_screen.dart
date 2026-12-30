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
  late final _detail = context.read<AppServices>().payroll.payrollAdvanceDetail(
    widget.id,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'payrollAdvance'))),
    body: FutureBuilder(
      future: _detail,
      builder: (context, result) {
        if (result.hasError) {
          return _contents([Text(tr(context, safeError(result.error!)))]);
        }
        if (!result.hasData) {
          return const Center(child: CircularProgressIndicator());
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
  const EmployeeAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => const _EmployeeAnalyticsView());
}

class _EmployeeAnalyticsView extends StatefulWidget {
  const _EmployeeAnalyticsView();
  @override
  State<_EmployeeAnalyticsView> createState() => _EmployeeAnalyticsViewState();
}

enum _EmployeeAnalyticsTab { labor, attendance, payments }

class _EmployeeAnalyticsViewState extends State<_EmployeeAnalyticsView> {
  Future<(EmployeeAnalytics, ({int? sales, int? gross}))>? _result;
  CalendarDate? _first, _last;
  String? _employee, _employeeName, _job;
  PayrollSource? _source;
  bool _exporting = false;
  var _tab = _EmployeeAnalyticsTab.labor;

  @override
  void initState() {
    super.initState();
    _initial();
  }

  Future<void> _initial() async {
    final app = context.read<AppServices>();
    final today = await app.employees.today();
    if (mounted) {
      _load(CalendarDate('${today.substring(0, 7)}-01'), CalendarDate(today));
    }
  }

  void _load(CalendarDate first, CalendarDate last) {
    final app = context.read<AppServices>();
    final employee = _employee;
    final job = _job;
    final source = _source;
    setState(() {
      _first = first;
      _last = last;
      _result = () async {
        final result = await app.payroll.employeeAnalytics(
          first,
          last,
          employee: employee,
          job: job,
          source: source,
        );
        final ratios =
            employee == null &&
                job == null &&
                source == null &&
                result.recordedLabor != null &&
                !result.laborPartial
            ? await app.finance.payrollCostRatios((first: first, last: last))
            : (sales: null, gross: null);
        return (result, ratios);
      }();
    });
  }

  Future<void> _filter() async {
    final form = await _form(context, 'employeeAnalyticsTitle', [
      _field('attendanceFrom', date: true, initial: _first!.iso),
      _field('attendanceTo', date: true, initial: _last!.iso),
      _field('employeeJob', initial: _job ?? ''),
      _options('payrollSource', {
        'all': 'employeeAll',
        'manual': 'payrollOption_manual',
        'attendance': 'payrollOption_attendance',
      }, initial: _source?.name ?? 'all'),
    ], analytics: true);
    if (form == null || !mounted) return;
    _job = form[2].isEmpty ? null : form[2];
    _source = form[3] == 'all' ? null : PayrollSource.values.byName(form[3]);
    _load(CalendarDate(form[0]), CalendarDate(form[1]));
  }

  List<(String, String)> _rows(
    EmployeeAnalytics result,
    ({int? sales, int? gross}) ratios, [
    _EmployeeAnalyticsTab? tab,
  ]) {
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
      ('employeeAnalyticsLaborSales', percentage(ratios.sales)),
      ('employeeAnalyticsLaborGross', percentage(ratios.gross)),
      (
        'employeeAnalyticsAverage',
        result.employees == 0
            ? tr(context, 'businessReportState_unknown')
            : money(result.gross ~/ BigInt.from(result.employees)),
      ),
      (
        'employeeAnalyticsLaborHour',
        _source != PayrollSource.attendance ||
                result.laborPartial ||
                result.recordedLabor == null ||
                (result.workMilliseconds ?? 0) <= 0 ||
                result.conflicts > 0 ||
                result.incomplete > 0
            ? tr(context, 'businessReportState_unknown')
            : money(
                result.recordedLabor! *
                    BigInt.from(3600000) ~/
                    BigInt.from(result.workMilliseconds!),
              ),
      ),
      for (final component in result.components)
        (
          component['label'] as String,
          money(readExactSqlSum(component, 'amount')),
        ),
    ];
    final payments = [
      ('employeeAnalyticsActualPaid', money(result.paid)),
      ('businessReportMetric_payrollPayable', money(result.unpaid)),
      ('businessReportMetric_payrollOverpaid', money(result.overpaid)),
      (
        'businessReportMetric_employeeAdvanceReceivable',
        money(result.advances),
      ),
    ];
    final attendance = [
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
            ? tr(context, 'businessReportState_unknown')
            : '${result.presentScheduled} / ${result.scheduledDays} · '
                  '${formatPayrollDecimal(result.presentScheduled! * 1000 ~/ result.scheduledDays!, 1, _language(context) == 'id' ? ',' : '.')}%',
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

  Future<void> _export(
    EmployeeAnalytics result,
    ({int? sales, int? gross}) ratios,
    bool pdf,
  ) async {
    final app = context.read<AppServices>();
    final grant = app.payroll.grant;
    setState(() => _exporting = true);
    try {
      final rows = _rows(
        result,
        ratios,
      ).map((row) => (tr(context, row.$1), row.$2)).toList();
      final title = tr(context, 'employeeAnalyticsTitle');
      final span = '${_first!.iso} / ${_last!.iso}';
      final scope = _scopeLabel();
      final bytes = pdf
          ? await renderDocumentPdf(
              [
                ReceiptLine(title, bold: true),
                ReceiptLine(span),
                if (scope.isNotEmpty) ReceiptLine(scope),
                for (final row in rows) ReceiptLine('${row.$1}  ${row.$2}'),
              ],
              width: 595,
              height: 842,
              margin: 38,
            )
          : inlineWorksheet(title, [
              [title, span],
              if (scope.isNotEmpty) [scope],
              for (final row in rows) [row.$1, row.$2],
            ]);
      await _savePayrollFile(
        app,
        'skybee-employee-analytics-${_last!.iso}',
        pdf ? 'pdf' : 'xlsx',
        bytes,
        grant,
        analytics: true,
      );
    } catch (error) {
      if (mounted) _notify(context, error);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String _scopeLabel() => [
    ?_employeeName,
    ?_job,
    if (_source case final source?) tr(context, 'payrollOption_${source.name}'),
  ].join(' · ');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'employeeAnalyticsTitle')),
      actions: [
        if (_first != null)
          IconButton(
            tooltip: tr(context, 'payrollFilterEmployee'),
            icon: const Icon(Icons.person_search),
            onPressed: () async {
              final employee = (await _chooseEmployees(
                context,
                analytics: true,
              )).singleOrNull;
              if (!mounted) return;
              _employee = employee?.id;
              _employeeName = employee?.name;
              _load(_first!, _last!);
            },
          ),
        if (_first != null)
          IconButton(
            tooltip: tr(context, 'selectionTitle'),
            icon: const Icon(Icons.filter_list),
            onPressed: _filter,
          ),
      ],
    ),
    body: FutureBuilder(
      future: _result,
      builder: (context, state) {
        if (state.hasError) {
          return _contents([Text(tr(context, safeError(state.error!)))]);
        }
        if (!state.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final (result, ratios) = state.data!;
        return _contents([
          Text('${_first!.iso} / ${_last!.iso}'),
          if (_scopeLabel().isNotEmpty) Text(_scopeLabel()),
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
                onPressed: _exporting
                    ? null
                    : () => _export(result, ratios, true),
                child: const Text('PDF'),
              ),
              TextButton(
                onPressed: _exporting
                    ? null
                    : () => _export(result, ratios, false),
                child: const Text('Excel'),
              ),
            ],
          ),
          for (final row in _rows(result, ratios, _tab))
            ListTile(title: Text(tr(context, row.$1)), subtitle: Text(row.$2)),
        ]);
      },
    ),
  );
}
