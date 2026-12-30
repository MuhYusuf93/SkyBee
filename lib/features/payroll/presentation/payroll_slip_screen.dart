part of 'payroll_screen.dart';

class _PeriodRoute extends StatelessWidget {
  const _PeriodRoute({required this.period});
  final _Row period;
  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => _PeriodView(period: period));
}

class _PeriodView extends StatefulWidget {
  const _PeriodView({required this.period});
  final _Row period;

  @override
  State<_PeriodView> createState() => _PeriodViewState();
}

class _PeriodViewState extends State<_PeriodView> {
  List<PayrollSlip> _rows = [];
  String? _next, _error, _employee;
  PayrollState? _state;
  bool _busy = false;
  (int, int)? _batchProgress;
  String get _id => widget.period['id'] as String;
  AppServices get _app => context.read<AppServices>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    if (!mounted || _busy) return;
    await _run(() async {
      final page = await _app.payroll.slips(
        _id,
        after: more ? _next ?? '' : '',
        state: _state,
        employee: _employee,
      );
      if (!mounted) return;
      setState(() {
        _rows = more ? [..._rows, ...page.rows] : page.rows;
        _next = page.next;
      });
    });
  }

  Future<void> _run(Future<void> Function() work) async {
    if (!mounted || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _batchProgress = null;
        });
      }
    }
  }

  Future<void> _newDrafts() async {
    await _run(() async {
      final app = _app;
      final selected = await _chooseEmployees(context, multiple: true);
      if (!mounted || selected.isEmpty) return;
      final grant = app.payroll.grant;
      final requests =
          <String, ({String id, int employmentPeriod, PayrollInput input})>{};
      final names = <String, String>{};
      final opened = <String, String>{};
      for (final employee in selected) {
        final details = await app.employees.detail(employee.id);
        var period = details.period;
        if (selected.length == 1 && period > 1 && mounted) {
          final choice = await _form(
            context,
            'payrollNewDraft',
            [
              _options('payrollEmployment', {
                for (var i = 1; i <= details.period; i++) '$i': '$i',
              }, initial: '$period'),
            ],
            summary: [employee.name],
          );
          if (choice == null) return;
          period = int.parse(choice.single);
        }
        requests[employee.id] = (
          id: _ids.next().value,
          employmentPeriod: period,
          input: const PayrollInput(),
        );
        names[employee.id] = employee.name;
      }
      var pending = requests;
      final outcomes = <String, String?>{};
      while (mounted && pending.isNotEmpty) {
        final completedBefore = requests.length - pending.length;
        final attempt = await app.payroll.createDrafts(
          _id,
          pending,
          expected: grant,
          onProgress: (employee, slipId, completed, _) {
            if (slipId != null) opened[employee] = slipId;
            if (mounted) {
              setState(
                () => _batchProgress = (
                  completedBefore + completed,
                  requests.length,
                ),
              );
            }
          },
        );
        if (!mounted) return;
        setState(() => _batchProgress = null);
        outcomes.addAll(attempt);
        if (requests.length == 1 && outcomes.values.single == null) {
          await _push(context, _SlipRoute(id: opened.values.single));
          return;
        }
        final hasFailures = attempt.values.any((error) => error != null);
        final result = await _form(
          context,
          'payrollBatchResult',
          [
            if (hasFailures)
              _options('payrollBatchResult', {
                'close': 'close',
                'retry': 'retry',
              }),
          ],
          summary: [
            for (final outcome in outcomes.entries)
              '${names[outcome.key]} · ${tr(context, outcome.value ?? 'payrollDraftSaved')}',
          ],
        );
        if (result?.singleOrNull != 'retry') return;
        pending = {
          for (final item in pending.entries)
            if (attempt[item.key] != null) item.key: item.value,
        };
      }
    });
    await _load();
  }

  Future<void> _export() => _run(() async {
    final app = _app;
    final grant = app.payroll.grant;
    final language = _language(context);
    final slips = await app.payroll.exportPeriod(
      _id,
      state: _state,
      employee: _employee,
      expected: grant,
    );
    await _savePayrollFile(
      app,
      'skybee-payroll-${widget.period['first_day']}',
      'xlsx',
      payrollWorkbook(slips, language: language),
      grant,
    );
  });

  Future<void> _collectivePayment() async {
    await _run(() async {
      final app = _app;
      if ((await app.payroll.financeStatus()).cutover == null) {
        throw const AppError('payrollFinanceSetupRequired');
      }
      final batches = await app.payroll.payrollPaymentBatches(_id);
      if (!mounted) return;
      final remaining = batches.where(
        (row) => row['total'] != row['recorded'] && row['cancelled'] == 0,
      );
      final mode = await _form(
        context,
        'payrollFinancePayBatch',
        [
          _options('payrollFinancePayBatch', {
            'new': 'payrollFinancePayBatchNew',
            for (final row in remaining)
              row['id'] as String:
                  '${row['day']} · ${row['name']} · ${row['recorded']} / ${row['total']}',
          }),
        ],
        summary: [tr(context, 'payrollFinancePayBatchHelp')],
      );
      if (mode == null || !mounted) return;
      String batch = mode.single;
      Future<void> record(FreshActionProof proof) async {
        final result = await app.payroll.recordPayrollPayments(
          batch,
          proof,
          onProgress: (done, total) {
            if (mounted) setState(() => _batchProgress = (done, total));
          },
        );
        if (!mounted) return;
        await _form(
          context,
          'payrollFinancePayBatch',
          [],
          summary: [
            for (final row in result)
              '${row.employee} · ${tr(context, row.error ?? 'payrollFinancePaymentRecorded')}',
          ],
        );
      }

      if (batch != 'new') {
        final action = await _form(context, 'payrollFinancePayBatch', [
          _options('payrollFinancePayBatch', {
            'retry': 'payrollFinanceBatchRetry',
            'cancel': 'payrollFinanceBatchCancel',
          }),
        ]);
        if (action == null || !mounted) return;
        if (action.single == 'retry') {
          await _withPayrollProof(context, record);
          return;
        }
        final reason = await _form(context, 'payrollFinanceBatchCancel', [
          _field('payrollReason'),
        ]);
        if (reason == null || !mounted) return;
        await _withPayrollProof(
          context,
          (proof) => app.payroll.cancelRemainingPayrollPayments(
            batch,
            reason.single,
            proof,
          ),
        );
        return;
      }
      final selected = await app.payroll.payrollPayableSlips(_id);
      if (!mounted) return;
      if (selected.isEmpty) {
        await _form(
          context,
          'payrollFinancePayBatch',
          [],
          summary: [tr(context, 'payrollFinanceNoPayable')],
        );
        return;
      }
      final selection = await _form(context, 'payrollFinancePayBatch', [
        _options('payrollFinancePayBatch', {
          'manual': 'payrollFinanceSelectAmounts',
          'all': 'payrollFinanceSelectAll',
        }),
      ]);
      if (selection == null || !mounted) return;
      final all = selection.single == 'all';
      final today = await app.employees.today();
      if (!mounted) return;
      final codec = await _codec(context);
      if (!mounted) return;
      final form = await _form(
        context,
        'payrollFinancePayBatch',
        [
          _field('payrollDate', date: true, initial: today),
          _choices('payrollMethod', PayrollMethod.values),
          _field('payrollReference'),
          for (final slip in selected)
            _field(
              '${slip.snapshot['name']} · ${codec.formatSignedMinor(BigInt.from(slip.outstanding!))}',
              initial: all
                  ? codec.format(
                      Money(
                        slip.outstanding!,
                        codec.policy.code,
                        codec.policy.scale,
                      ),
                      label: false,
                    )
                  : '0',
              number: true,
            ),
        ],
        summary: [tr(context, 'payrollFinancePayBatchHelp')],
      );
      if (form == null || !mounted) return;
      final items = <PayrollBatchItem>[];
      for (final (i, slip) in selected.indexed) {
        final amount = codec.parse(form[i + 3]).amountMinor;
        if (amount > 0) {
          items.add((slip: slip.id, revision: slip.revision, amount: amount));
        }
      }
      if (items.isEmpty) return;
      final total = items.fold(
        BigInt.zero,
        (amount, item) => amount + BigInt.from(item.amount),
      );
      if (total > BigInt.from(payrollLimit)) invalidPayroll();
      final funds = await _choosePayrollFunds(
        context,
        total.toInt(),
        batch: true,
      );
      if (funds == null || !mounted) return;
      batch = _ids.next().value;
      await _withPayrollProof(context, (proof) async {
        await app.payroll.preparePayrollPayments(
          _id,
          batch,
          items,
          CalendarDate(form[0]),
          funds,
          PayrollMethod.values.byName(form[1]),
          form[2],
          proof,
        );
        await record(proof);
      });
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'payrollPeriod')),
      actions: [
        if (_app.payroll.financeSupported)
          IconButton(
            tooltip: tr(context, 'payrollFinancePayBatch'),
            icon: const Icon(Icons.payments_outlined),
            onPressed: _busy ? null : _collectivePayment,
          ),
        IconButton(
          tooltip: tr(context, 'payrollFilterEmployee'),
          icon: const Icon(Icons.person_search),
          onPressed: _busy
              ? null
              : () async {
                  try {
                    final rows = await _chooseEmployees(context);
                    if (mounted && rows.isNotEmpty) {
                      setState(() => _employee = rows.single.id);
                      await _load();
                    }
                  } catch (error) {
                    if (context.mounted) _notify(context, error);
                  }
                },
        ),
        IconButton(
          tooltip: 'XLSX',
          onPressed: _busy ? null : _export,
          icon: const Icon(Icons.download_outlined),
        ),
      ],
    ),
    body: _contents([
      Text(
        '${widget.period['first_day']} / ${widget.period['last_day']}',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      if (_batchProgress case (final completed, final total)) ...[
        LinearProgressIndicator(value: completed / total),
        Text('$completed / $total'),
      ] else if (_busy)
        const LinearProgressIndicator(),
      if (_error != null) Text(tr(context, _error!)),
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          DropdownButton<PayrollState?>(
            value: _state,
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(tr(context, 'employeeAll')),
              ),
              for (final state in PayrollState.values)
                DropdownMenuItem(
                  value: state,
                  child: Text(tr(context, payrollStateKey(state))),
                ),
            ],
            onChanged: _busy
                ? null
                : (value) {
                    setState(() => _state = value);
                    _load();
                  },
          ),
          if (_employee != null)
            ActionChip(
              label: Text(tr(context, 'payrollClearEmployee')),
              onPressed: _busy
                  ? null
                  : () {
                      setState(() => _employee = null);
                      _load();
                    },
            ),
        ],
      ),
      if (_rows.isEmpty && !_busy && _error == null)
        Text(tr(context, 'payrollEmpty')),
      for (final slip in _rows)
        ListTile(
          title: Text(slip.snapshot['name'] as String),
          subtitle: Text(
            [
              tr(context, payrollStateKey(slip.state)),
              if (slip.paymentState case final state?)
                tr(context, payrollStateKey(state)),
            ].join(' · '),
          ),
          trailing: Text(_money(context, slip.snapshot, slip.totals.net)),
          onTap: () async {
            await _push(context, _SlipRoute(id: slip.id));
            await _load();
          },
        ),
      if (_next != null)
        TextButton(
          onPressed: _busy ? null : () => _load(more: true),
          child: Text(tr(context, 'attendanceMore')),
        ),
    ]),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _busy ? null : _newDrafts,
      icon: const Icon(Icons.group_add_outlined),
      label: Text(tr(context, 'payrollNewDraft')),
    ),
  );
}

class _SlipRoute extends StatelessWidget {
  const _SlipRoute({required this.id, this.revision});
  final String id;
  final int? revision;
  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => _SlipView(id: id, revision: revision));
}

class _SlipView extends StatefulWidget {
  const _SlipView({required this.id, this.revision});
  final String id;
  final int? revision;
  @override
  State<_SlipView> createState() => _SlipViewState();
}

class _SlipViewState extends State<_SlipView> {
  PayrollSlip? _slip;
  List<_Row> _events = [];
  bool _busy = false;
  String? _error;
  List<_Row> _allocationHistory = [];
  List<_Row> _journal = [];
  List<_Row> _legacyExpenseLinks = [];
  bool _moreLegacyExpenseLinks = false;
  bool _legacyExpenseReview = false;
  bool _moreAllocations = false;
  bool _moreEvents = false;
  AppServices get _app => context.read<AppServices>();

  @override
  void initState() {
    super.initState();
    _run((app) async {
      _slip = await app.payroll.detail(widget.id, revision: widget.revision);
    });
  }

  Future<void> _run(Future<void> Function(AppServices) action) async {
    if (_busy || !mounted) return;
    final app = _app;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(app);
      final events = widget.revision == null
          ? await app.payroll.events(widget.id)
          : <_Row>[];
      final corrections = await app.payroll.allocationHistory(
        widget.id,
        through: widget.revision,
      );
      final journal = widget.revision == null
          ? await app.payroll.payrollJournal(widget.id)
          : <_Row>[];
      final financeCutover = widget.revision == null && _slip?.effective == true
          ? (await app.payroll.financeStatus()).cutover
          : null;
      final legacyReview =
          financeCutover != null && _slip!.recordedAt <= financeCutover;
      final expenseLinks = widget.revision == null
          ? await app.payroll.payrollHistoricalExpenseLinks(widget.id)
          : <_Row>[];
      if (mounted) {
        setState(() {
          _events = events;
          _allocationHistory = corrections;
          _journal = journal;
          _legacyExpenseReview = legacyReview;
          _legacyExpenseLinks = expenseLinks.take(40).toList();
          _moreLegacyExpenseLinks = expenseLinks.length > 40;
          _moreAllocations = corrections.length == 40;
          _moreEvents = events.length == 40;
        });
      }
    } catch (error) {
      if (mounted) {
        _notify(context, error);
        setState(() => _error = safeError(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fresh(
    AppServices app,
    Future<void> Function(FreshActionProof) action,
  ) async {
    final generation = app.database.generation;
    final ready = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const PinScreen(freshPurpose: 'payroll'),
      ),
    );
    if (ready != true || app.database.generation != generation) return;
    final proof = app.management.claimFresh('payroll');
    try {
      await action(proof);
    } finally {
      app.management.releaseClaim(proof);
    }
  }

  Future<void> _saveInput(
    PayrollSlip slip,
    PayrollInput input,
    AppServices app, {
    bool confirmChangedSources = false,
  }) async {
    _slip = await app.payroll.saveDraft(
      slip.id,
      slip.period,
      slip.employee,
      slip.employmentPeriod,
      input,
      operation: _ids.next().value,
      expectedRevision: slip.revision,
      confirmChangedSources: confirmChangedSources,
    );
  }

  Future<void> _editInput(PayrollSlip slip) => _run((app) async {
    final selected = await _form(context, 'payrollReview', [
      _options('payrollSource', {
        'day': 'payrollManualDay',
        'confirm': 'payrollConfirmUnits',
        'component': 'payrollComponents',
        'recurring': 'payrollRecurring',
        'advance': 'payrollAdvance',
        'overtime': 'payrollOvertime',
        'monthly': 'payrollMonthlyOverride',
        'remove': 'payrollRemoveInput',
      }),
    ]);
    if (selected == null || !mounted) return;
    final d = slip.input;
    final days = [...d.days];
    final components = [...d.components];
    final advances = [...d.advances];
    final overtime = [...d.overtime];
    final monthly = {...d.monthlyOverrides};
    final revisions = {...d.componentRevisions};
    var confirmed = false;
    final codec = await _codec(context);
    if (!mounted) return;
    switch (selected.single) {
      case 'confirm':
        final employment = slip.snapshot['employment'] as List;
        final choice = await _form(
          context,
          'payrollConfirmUnits',
          [
            _options('payrollConfirmUnits', {
              'no': 'm572SetupOff',
              'yes': 'm572SetupOn',
            }),
          ],
          summary: [
            '${(employment.first as List).first} / ${(employment.last as List).first}',
            for (final item in days)
              '${item.day.iso} · ${formatPayrollDecimal(item.units.dayThousandths, 3, codec.decimal)} · ${item.units.milliseconds ~/ 60000} min',
          ],
        );
        if (choice == null) return;
        confirmed = choice.single == 'yes';
      case 'day':
        final input = await _form(context, 'payrollManualDay', [
          _field(
            'payrollDate',
            date: true,
            initial: slip.snapshot['first'] as String,
          ),
          _field('payrollDayUnits', number: true, initial: '1'),
          _field('payrollWorkMinutes', number: true, initial: '0'),
          _field('attendanceShifts', number: true, initial: '0'),
          _field('payrollReason'),
        ]);
        if (input == null) return;
        final day = CalendarDate(input[0]);
        final minutes = int.parse(input[2]);
        if (minutes < 0 || minutes > 1440) invalidPayroll();
        days.removeWhere((value) => value.day == day);
        days.add((
          day: day,
          units: PayrollUnits(
            dayThousandths: parsePayrollDecimal(input[1], 3, codec.decimal),
            milliseconds: minutes * 60000,
            shifts: int.parse(input[3]),
          ),
          reason: input[4],
        ));
      case 'component':
        final id = await _pickPayrollRow(
          context,
          'payrollComponents',
          (after) => app.payroll.components(after: after),
          (row) => PayrollComponent.fromJson(payrollJson(row['terms'])).name,
        );
        if (id == null || !mounted) return;
        final options = await app.payroll.componentOptions(slip.id, id);
        final active = options.where((row) => row['active'] == 1).toList();
        if (active.isEmpty) invalidPayroll();
        if (!mounted) return;
        var version = active.first;
        if (options.length > 1 ||
            ((version['effective_day'] as String?)?.compareTo(
                      slip.snapshot['first'] as String,
                    ) ??
                    0) >
                0) {
          final selection = await _form(
            context,
            'payrollComponentEffectiveReview',
            [
              _options('payrollDate', {
                for (final row in active)
                  '${row['revision']}':
                      '${row['effective_day'] ?? tr(context, 'payrollLegacyTerms')} · #${row['revision']}',
              }),
            ],
          );
          if (selection == null || !mounted) return;
          version = active.singleWhere(
            (row) => '${row['revision']}' == selection.single,
          );
          revisions[id] = version['revision'] as int;
        } else {
          revisions.remove(id);
        }
        final terms = PayrollComponent.fromJson(payrollJson(version['terms']));
        final manual =
            terms.basis == PayrollBasis.manual ||
            terms.basis == PayrollBasis.salesPercent;
        final input = await _form(
          context,
          'payrollComponents',
          [
            if (manual)
              _field(
                terms.basis == PayrollBasis.salesPercent
                    ? 'payrollSalesBasis'
                    : 'payrollAmount',
                number: true,
              ),
            _field('payrollReason'),
          ],
          summary: [terms.name],
        );
        if (input == null) return;
        components.removeWhere((entry) => entry.id == id);
        components.add((
          id: id,
          amount: manual ? codec.parse(input.first).amountMinor : null,
          reason: input.last,
        ));
      case 'advance':
        final id = await _pickPayrollRow(
          context,
          'payrollAdvance',
          (after) =>
              app.payroll.advances(after: after, employee: slip.employee),
          (row) =>
              '${row['day']} · ${row['reason']} · ${_money(context, slip.snapshot, (row['amount'] as int) - (row['allocated'] as int))}',
        );
        if (id == null || !mounted) return;
        final input = await _form(context, 'payrollAdvance', [
          _field('payrollAmount', number: true),
        ]);
        if (input == null) return;
        advances.removeWhere((entry) => entry.id == id);
        advances.add((id: id, amount: codec.parse(input.single).amountMinor));
      case 'recurring':
        final carried = await app.payroll.recurringComponents(slip.id);
        final existing = components.map((row) => row.id).toSet();
        components.addAll(carried.where((row) => !existing.contains(row.id)));
      case 'overtime':
        final approvals = await app.payroll.approvedOvertime(slip.id);
        if (!mounted) return;
        final choices = {
          for (final row in approvals)
            row.id:
                '${row.start.iso} · ${row.approved} ${tr(context, 'payrollWorkMinutes')}',
        };
        if (choices.isEmpty) throw const AppError('payrollOvertimeReview');
        final input = await _form(context, 'payrollOvertime', [
          _options('payrollOvertime', choices),
          _field('payrollOvertimeRate', number: true),
          _field('payrollReason'),
        ]);
        if (input == null) return;
        overtime.removeWhere((entry) => entry.id == input[0]);
        overtime.add((
          id: input[0],
          rate: codec.parse(input[1]).amountMinor,
          reason: input[2],
        ));
      case 'monthly':
        final input = await _form(context, 'payrollMonthlyOverride', [
          _field(
            'payrollDate',
            date: true,
            initial: slip.snapshot['first'] as String,
          ),
          _field('payrollAmount', number: true),
          _field('payrollReason'),
        ]);
        if (input == null) return;
        monthly[input[0]] = (
          amount: codec.parse(input[1]).amountMinor,
          reason: input[2],
        );
      case 'remove':
        final entries = {
          for (final item in days)
            'day:${item.day.iso}': '${item.day.iso} · ${item.reason}',
          for (final item in components) 'component:${item.id}': item.reason,
          for (final item in advances)
            'advance:${item.id}':
                '${tr(context, 'payrollAdvance')} · ${_money(context, slip.snapshot, item.amount)}',
          for (final item in overtime) 'overtime:${item.id}': item.reason,
          for (final item in monthly.entries)
            'monthly:${item.key}': item.value.reason,
        };
        if (entries.isEmpty) return;
        final input = await _form(context, 'payrollRemoveInput', [
          _options('payrollSource', entries),
        ]);
        if (input == null) return;
        final parts = input.single.split(':');
        switch (parts.first) {
          case 'day':
            days.removeWhere((item) => item.day.iso == parts.last);
          case 'component':
            components.removeWhere((item) => item.id == parts.last);
            revisions.remove(parts.last);
          case 'advance':
            advances.removeWhere((item) => item.id == parts.last);
          case 'overtime':
            overtime.removeWhere((item) => item.id == parts.last);
          case 'monthly':
            monthly.remove(parts.last);
        }
    }
    await _saveInput(
      slip,
      PayrollInput(
        days: days,
        components: components,
        advances: advances,
        overtime: overtime,
        monthlyOverrides: monthly,
        componentRevisions: revisions,
        unitsConfirmed: confirmed,
      ),
      app,
      confirmChangedSources: confirmed,
    );
  });

  Future<void> _pay(PayrollSlip slip) => _run((app) async {
    final today = await app.employees.today();
    final integrated = (await app.payroll.financeStatus()).cutover != null;
    if (!mounted) return;
    final form = await _form(
      context,
      'payrollPayment',
      [
        _field('payrollDate', date: true, initial: today),
        _field('payrollAmount', number: true),
        _choices('payrollMethod', PayrollMethod.values),
        _field('payrollReference'),
      ],
      summary: [
        tr(
          context,
          integrated ? 'payrollFinanceActualPayment' : 'payrollOperational',
        ),
      ],
    );
    if (form == null || !mounted) return;
    final codec = await _codec(context);
    if (!mounted) return;
    final amount = codec.parse(form[1]).amountMinor;
    final funds = integrated
        ? await _choosePayrollFunds(context, amount)
        : null;
    if (!mounted || integrated && funds == null) return;
    final operation = _ids.next().value;
    Future<void> pay(FreshActionProof? proof) async {
      _slip = await app.payroll.pay(
        slip.id,
        slip.revision,
        operation,
        CalendarDate(form[0]),
        amount,
        method: PayrollMethod.values.byName(form[2]),
        reference: form[3],
        funds: funds,
        proof: proof,
      );
    }

    if (integrated) {
      await _fresh(app, pay);
    } else {
      await pay(null);
    }
  });

  Future<void> _finalize(PayrollSlip slip) => _run((app) async {
    final status = await app.payroll.financeStatus();
    if (!mounted) return;
    var today = false;
    if (status.cutover != null) {
      final choice = await _form(
        context,
        'payrollFinalize',
        [
          _options('payrollDate', {
            'end': 'payrollFinancePeriodEnd',
            'today': 'payrollFinanceRecognizeToday',
          }),
        ],
        summary: [
          '${tr(context, 'payrollGross')} · ${_money(context, slip.snapshot, slip.totals.gross)}',
          '${tr(context, 'payrollNet')} · ${_money(context, slip.snapshot, slip.totals.net)}',
        ],
      );
      if (choice == null || !mounted) return;
      today = choice.single == 'today';
    }
    await _fresh(app, (proof) async {
      _slip = await app.payroll.finalize(
        slip.id,
        slip.revision,
        _ids.next().value,
        proof,
        recognizeToday: today,
      );
    });
  });

  Future<void> _adjust(PayrollSlip slip) => _run((app) async {
    final integrated = (await app.payroll.financeStatus()).cutover != null;
    if (!mounted) return;
    final form = await _form(context, 'payrollAdjust', [
      _field('employeeName'),
      _field('payrollAmount', number: true),
      _choices('payrollLineType', PayrollLineKind.values),
      _field('payrollReason'),
      if (integrated)
        _choices('payrollFinanceClassification', PayrollClassification.values),
    ]);
    if (form == null || !mounted) return;
    final codec = await _codec(context);
    if (!mounted) return;
    await _fresh(app, (proof) async {
      _slip = await app.payroll.adjust(
        slip.id,
        slip.revision,
        _ids.next().value,
        proof: proof,
        label: form[0],
        amount: codec.parse(form[1]).amountMinor,
        kind: PayrollLineKind.values.byName(form[2]),
        reason: form[3],
        classification: integrated
            ? PayrollClassification.values.byName(form[4])
            : null,
      );
    });
  });

  Future<void> _reverse(PayrollSlip slip, {_Row? payment}) => _run((app) async {
    final draft = slip.state == PayrollState.draft;
    final action = draft
        ? 'payrollCancelDraftAction'
        : payment == null
        ? 'payrollReverse'
        : 'payrollReversePaymentAction';
    final form = await _form(
      context,
      action,
      [_field('payrollReason')],
      destructiveAction: action,
      summary: [
        tr(
          context,
          draft ? 'payrollCancelDraftNotice' : 'payrollReverseNotice',
        ),
      ],
    );
    if (form == null || !mounted) return;
    final operation = _ids.next().value;
    if (draft) {
      _slip = await app.payroll.cancelDraft(
        slip.id,
        slip.revision,
        operation,
        form.single,
      );
    } else {
      final integrated =
          payment != null &&
          (await app.payroll.financeStatus()).cutover != null;
      if (!mounted) return;
      final funds = integrated
          ? await _choosePayrollFunds(
              context,
              payment['amount'] as int,
              incoming: true,
            )
          : null;
      if (!mounted || integrated && funds == null) return;
      await _fresh(app, (proof) async {
        _slip = payment == null
            ? await app.payroll.reverse(
                slip.id,
                slip.revision,
                operation,
                form.single,
                proof,
              )
            : await app.payroll.reversePayment(
                slip.id,
                slip.revision,
                payment['id'] as String,
                operation,
                form.single,
                proof,
                funds: funds,
              );
      });
    }
  });

  Future<void> _pdf(PayrollSlip slip) => _run((app) async {
    final grant = app.payroll.grant;
    final language = _language(context);
    final options = await _form(context, 'payrollSlip', [
      _options('payrollIncludeAttendance', {
        'no': 'm572SetupOff',
        'yes': 'm572SetupOn',
      }),
    ]);
    if (options == null || !mounted) return;
    final today = await app.employees.today();
    ui.Image? logo;
    try {
      final bytes = await StoreLogoService(
        app.database,
        app.management,
      ).current();
      if (bytes != null) {
        final codec = await ui.instantiateImageCodec(bytes, targetWidth: 150);
        try {
          logo = (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
      }
      final pdf = await payrollPdf(
        slip,
        language: language,
        issuedOn: today,
        includeAttendance: options.single == 'yes',
        logo: logo,
      );
      await _savePayrollFile(
        app,
        'skybee-payroll-${slip.id}-${slip.revision}',
        'pdf',
        pdf,
        grant,
      );
    } finally {
      logo?.dispose();
    }
  });

  Future<void> _correctAdvance(PayrollSlip slip) => _run((app) async {
    final selected = await _form(context, 'payrollCorrectAdvance', [
      _options('payrollAdvance', {
        for (final line in slip.lines.where(
          (line) => line.source.startsWith('advance:'),
        ))
          line.source.substring(
            'advance:'.length,
          ): '${_money(context, slip.snapshot, line.amount)} · ${line.source.substring(line.source.length - 8)}',
      }),
      _field('payrollAmount', number: true),
      _field('payrollReason'),
    ]);
    if (selected == null || !mounted) return;
    final codec = await _codec(context);
    if (!mounted) return;
    await _fresh(app, (proof) async {
      _slip = await app.payroll.correctAllocation(
        slip.id,
        slip.revision,
        _ids.next().value,
        advanceId: selected[0],
        amount: codec.parse(selected[1]).amountMinor,
        reason: selected[2],
        proof: proof,
      );
    });
  });

  Future<void> _legacyExpense(PayrollSlip slip, {_Row? linked}) => _run((
    app,
  ) async {
    final grant = app.payroll.grant;
    _Row? expense;
    if (linked == null) {
      expense = await showManagedDialog<_Row>(
        context: context,
        builder: (_) => ProtectedDialog(
          child: _HistoricalExpensePicker(slip: slip, grant: grant),
        ),
      );
      if (!mounted || expense == null) return;
      await app.payroll.recheck(grant);
    }
    if (!mounted) return;
    final source = expense ?? linked!;
    final day = app.management.clock
        .dateAt(source['effective_at'] as int, source['time_zone'] as String)
        .iso;
    final form = await _form(
      context,
      linked == null ? 'payrollFinanceReconcile' : 'payrollFinanceReleaseLink',
      [_field('payrollReason')],
      summary: [
        tr(context, 'payrollFinanceReconcileHelp'),
        "$day · ${source['category_name']} · ${_money(context, slip.snapshot, (source['amount'] ?? source['matched_minor']) as int)}",
        '${source['note'] ?? source['expense_note']}',
        '${source['manual_id'] ?? source['id']}',
      ],
    );
    if (form == null || !mounted) return;
    final operation = _ids.next().value;
    await _fresh(
      app,
      (proof) => linked == null
          ? app.payroll.reconcileHistoricalPayroll(
              slip.id,
              slip.revision,
              source['id'] as String,
              operation,
              form.last,
              proof,
            )
          : app.payroll.releaseHistoricalPayrollExpenseLink(
              linked['id'] as String,
              operation,
              form.last,
              proof,
            ),
    );
  });

  Future<void> _olderLegacyExpenseLinks() async {
    if (_busy || !_moreLegacyExpenseLinks) return;
    final last = _legacyExpenseLinks.last;
    setState(() => _busy = true);
    try {
      final rows = await _app.payroll.payrollHistoricalExpenseLinks(
        widget.id,
        before: (date: last['recorded_at'] as int, id: last['id'] as String),
      );
      if (!mounted) return;
      setState(() {
        _legacyExpenseLinks.addAll(rows.take(40));
        _moreLegacyExpenseLinks = rows.length > 40;
      });
    } catch (error) {
      if (mounted) _notify(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _olderEvents() async {
    if (_busy || !_moreEvents) return;
    setState(() => _busy = true);
    try {
      final older = await _app.payroll.events(
        widget.id,
        before: _events.last['sequence'] as int,
      );
      if (mounted) {
        setState(() {
          _events = [..._events, ...older];
          _moreEvents = older.length == 40;
        });
      }
    } catch (error) {
      if (mounted) _notify(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _olderAllocations() async {
    if (_busy || !_moreAllocations) return;
    setState(() => _busy = true);
    try {
      final last = _allocationHistory.last;
      final page = await _app.payroll.allocationHistory(
        widget.id,
        through: widget.revision,
        before: (last['slip_revision'] as int, last['allocation_id'] as String),
      );
      if (mounted) {
        setState(() {
          _allocationHistory = [..._allocationHistory, ...page];
          _moreAllocations = page.length == 40;
        });
      }
    } catch (error) {
      if (mounted) _notify(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slip = _slip;
    final editable = widget.revision == null;
    String t(String key) => tr(context, key);
    return Scaffold(
      appBar: AppBar(
        title: Text(t('payrollSlip')),
        actions: [
          if (slip != null)
            IconButton(
              tooltip: 'PDF',
              onPressed: _busy ? null : () => _pdf(slip),
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
        ],
      ),
      body: _contents([
        if (_busy) const LinearProgressIndicator(),
        if (_error != null) Text(t(_error!)),
        if (slip != null) ...[
          Text(
            slip.snapshot['name'] as String,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(
            '${slip.snapshot['first']} / ${slip.snapshot['last']} · ${t(payrollStateKey(slip.state))}',
          ),
          Text(
            '${payrollSlipNumber(slip)} · ${MaterialLocalizations.of(context).formatMediumDate(DateTime.fromMillisecondsSinceEpoch(slip.recordedAt))}',
          ),
          if (slip.reason.isNotEmpty) Text(slip.reason),
          if (!editable) ...[
            Text(t('payrollHistorical')),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _push(context, _SlipRoute(id: slip.id)),
              child: Text(t('payrollLatestRevision')),
            ),
          ],
          if (slip.revision > 1)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _push(
                      context,
                      _SlipRoute(id: slip.id, revision: slip.revision - 1),
                    ),
              child: Text(t('payrollPrevious')),
            ),
          for (final warning in slip.review)
            ListTile(
              leading: const Icon(Icons.warning_amber),
              title: Text(warning.split('|').map(t).join(' · ')),
            ),
          for (final line in slip.lines)
            ListTile(
              title: Text(t(line.label)),
              subtitle: Text(
                '${t('payrollLine_${line.kind.name}')} · ${payrollFormula(line, _money(context, slip.snapshot, line.rate), _language(context) == 'id' ? ',' : '.', t)}',
              ),
              trailing: Text(_money(context, slip.snapshot, line.amount)),
            ),
          const Divider(),
          for (final (label, value) in [
            ('payrollGross', slip.totals.gross),
            ('payrollDeductions', slip.totals.deductions),
            ('payrollNet', slip.totals.net),
            if (slip.effective) ('payrollPaid', slip.paid),
            if (slip.outstanding case final balance?)
              ('payrollBalance', balance),
          ])
            ListTile(
              title: Text(t(label)),
              trailing: Text(_money(context, slip.snapshot, value)),
            ),
          if (slip.paymentState case final state?)
            Text(t(payrollStateKey(state))),
          if (slip.effective)
            Text(
              t(
                _journal.isEmpty
                    ? 'payrollOperational'
                    : 'payrollFinancePosted',
              ),
            ),
          for (final entry in _journal)
            ListTile(
              leading: const Icon(Icons.account_balance_outlined),
              title: Text(t('financeName_${entry['kind']}')),
              subtitle: Text('payroll:${entry['id']}'),
              onTap: _busy
                  ? null
                  : () => _push(
                      context,
                      FinanceJournalEntryScreen(id: 'payroll:${entry['id']}'),
                    ),
            ),
          if (_legacyExpenseReview)
            TextButton(
              onPressed: _busy ? null : () => _legacyExpense(slip),
              child: Text(t('payrollFinanceReconcile')),
            ),
          for (final link in _legacyExpenseLinks)
            ListTile(
              title: Text(
                _money(context, slip.snapshot, link['matched_minor'] as int),
              ),
              subtitle: Text(
                [
                  '${link['category_name']} · ${link['expense_note']}',
                  '${link['manual_id']}',
                  if (link['released'] == null)
                    '${t('payrollFinanceLinkActive')} · ${link['reason']}'
                  else
                    '${t('payrollFinanceLinkReleased')} · ${link['reason']} · ${link['release_reason']}',
                ].join('\n'),
              ),
              onTap: () => _push(
                context,
                FinanceJournalEntryScreen(id: 'manual:${link['manual_id']}'),
              ),
              trailing: link['released'] != null
                  ? null
                  : IconButton(
                      tooltip: t('payrollFinanceReleaseLink'),
                      icon: const Icon(Icons.link_off),
                      onPressed: _busy
                          ? null
                          : () => _legacyExpense(slip, linked: link),
                    ),
            ),
          if (_moreLegacyExpenseLinks)
            TextButton(
              onPressed: _busy ? null : _olderLegacyExpenseLinks,
              child: Text(t('loadMore')),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (editable && slip.state == PayrollState.draft) ...[
                OutlinedButton(
                  onPressed: _busy ? null : () => _editInput(slip),
                  child: Text(t('payrollReview')),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run((app) => _saveInput(slip, slip.input, app)),
                  child: Text(t('payrollRecalculate')),
                ),
                FilledButton(
                  onPressed: _busy || slip.review.isNotEmpty
                      ? null
                      : () => _finalize(slip),
                  child: Text(t('payrollFinalize')),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _reverse(slip),
                  child: Text(t('payrollCancelDraft')),
                ),
              ],
              if (editable && slip.effective) ...[
                if (slip.input.advances.isNotEmpty)
                  OutlinedButton(
                    onPressed: _busy ? null : () => _correctAdvance(slip),
                    child: Text(t('payrollCorrectAdvance')),
                  ),
                if (slip.outstanding! > 0)
                  FilledButton(
                    onPressed: _busy ? null : () => _pay(slip),
                    child: Text(t('payrollPayment')),
                  ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _adjust(slip),
                  child: Text(t('payrollAdjust')),
                ),
                if (slip.paid == 0)
                  TextButton(
                    onPressed: _busy ? null : () => _reverse(slip),
                    child: Text(t('payrollReverse')),
                  ),
              ],
            ],
          ),
          for (final fact in _allocationHistory)
            ListTile(
              title: Text(t('payrollCorrectAdvance')),
              subtitle: Text('${fact['day']} · ${fact['reason']}'),
              trailing: Text(
                '${_money(context, slip.snapshot, fact['previous_amount'] as int)} → ${_money(context, slip.snapshot, fact['amount'] as int)}',
              ),
            ),
          if (_moreAllocations)
            TextButton(
              onPressed: _busy ? null : _olderAllocations,
              child: Text(t('attendanceMore')),
            ),
          for (final entry in _events)
            if (entry['kind'] == 'payment' ||
                entry['kind'] == 'paymentReversal')
              ListTile(
                title: Text(
                  '${t(entry['kind'] == 'payment' ? 'payrollEvent_payment' : 'payrollEvent_paymentReversal')} · ${_money(context, slip.snapshot, entry['amount'] as int)}',
                ),
                subtitle: Text(
                  '${entry['day']} · ${entry['reference']} ${entry['reason']}',
                ),
                trailing:
                    editable &&
                        !_busy &&
                        slip.effective &&
                        entry['kind'] == 'payment' &&
                        entry['was_reversed'] != 1
                    ? IconButton(
                        tooltip: t('payrollReverse'),
                        icon: const Icon(Icons.undo),
                        onPressed: () => _reverse(slip, payment: entry),
                      )
                    : null,
              ),
          if (_moreEvents)
            TextButton(
              onPressed: _busy ? null : _olderEvents,
              child: Text(t('attendanceMore')),
            ),
        ],
      ]),
    );
  }
}

class _HistoricalExpensePicker extends StatefulWidget {
  const _HistoricalExpensePicker({required this.slip, required this.grant});

  final PayrollSlip slip;
  final PayrollGrant grant;

  @override
  State<_HistoricalExpensePicker> createState() =>
      _HistoricalExpensePickerState();
}

class _HistoricalExpensePickerState extends State<_HistoricalExpensePicker> {
  final _search = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _pages = <({int date, int sequence})?>[null];
  late Future<List<_Row>> _future;
  var _criteria = (
    search: '',
    first: null as CalendarDate?,
    last: null as CalendarDate?,
  );

  @override
  void initState() {
    super.initState();
    _read();
  }

  void _read() {
    _future = context
        .read<AppServices>()
        .payroll
        .payrollHistoricalExpenseCandidates(
          widget.slip.id,
          search: _criteria.search,
          first: _criteria.first,
          last: _criteria.last,
          before: _pages.last,
          expected: widget.grant,
        );
  }

  void _apply() {
    setState(() {
      _pages.removeRange(1, _pages.length);
      _criteria = (
        search: _search.text,
        first: _from.text.isEmpty ? null : CalendarDate(_from.text),
        last: _to.text.isEmpty ? null : CalendarDate(_to.text),
      );
      _read();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clock = context.read<AppServices>().management.clock;
    return AlertDialog(
      title: Text(tr(context, 'payrollFinanceReconcile')),
      content: SizedBox(
        width: 520,
        height: 430,
        child: FutureBuilder(
          key: ObjectKey(_future),
          future: _future,
          builder: (context, state) => ListView(
            shrinkWrap: true,
            children: [
              Text(tr(context, 'payrollFinanceReconcileHelp')),
              TextField(
                controller: _search,
                maxLength: 200,
                onSubmitted: (_) => _apply(),
                decoration: InputDecoration(
                  labelText: tr(context, 'payrollFinanceExpenseSearch'),
                  counterText: '',
                ),
              ),
              EmployeeDateField(
                label: 'attendanceFrom',
                controller: _from,
                clearable: true,
              ),
              EmployeeDateField(
                label: 'attendanceTo',
                controller: _to,
                clearable: true,
              ),
              TextButton(
                onPressed: _apply,
                child: Text(tr(context, 'selectionTitle')),
              ),
              if (state.hasError)
                Text(tr(context, safeError(state.error!)))
              else if (!state.hasData)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (state.data!.isEmpty)
                  Text(tr(context, 'payrollFinanceNoLegacyExpenses')),
                for (final expense in state.data!.take(40))
                  ListTile(
                    title: Text(
                      "${expense['category_name']} · ${_money(context, widget.slip.snapshot, expense['amount'] as int)}",
                    ),
                    subtitle: Text(
                      [
                        "${clock.dateAt(expense['effective_at'] as int, expense['time_zone'] as String).iso} · ${expense['account_name']}",
                        tr(context, 'payrollFinanceExpenseEligible'),
                        '${expense['note']}',
                        '${expense['id']}',
                      ].join('\n'),
                    ),
                    onTap: () => Navigator.pop(context, expense),
                  ),
                Wrap(
                  children: [
                    if (_pages.length > 1)
                      TextButton(
                        onPressed: () => setState(() {
                          _pages.removeLast();
                          _read();
                        }),
                        child: Text(
                          tr(context, 'payrollFinanceExpensePrevious'),
                        ),
                      ),
                    if (state.data!.length > 40)
                      TextButton(
                        onPressed: () => setState(() {
                          final last = state.data![39];
                          _pages.add((
                            date: last['effective_at'] as int,
                            sequence: last['sequence'] as int,
                          ));
                          _read();
                        }),
                        child: Text(tr(context, 'loadMore')),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
      ],
    );
  }
}

Future<void> _savePayrollFile(
  AppServices app,
  String name,
  String extension,
  Uint8List bytes,
  PayrollGrant grant, {
  bool analytics = false,
}) async {
  final mime = extension == 'pdf'
      ? 'application/pdf'
      : 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  try {
    Future<void> authorize() => analytics
        ? app.payroll.recheckEmployeeAnalytics(grant)
        : app.payroll.recheck(grant);
    await authorize();
    if (kIsWeb) {
      downloadBrowserFile('$name.$extension', mime, bytes);
      return;
    }
    final destination = ReportDestinationService(
      app.management,
      platform: app.backupPlatform,
    );
    final token = await destination.choose(
      xlsx: extension == 'xlsx',
      filename: '$name.$extension',
      mime: mime,
    );
    if (token == null) return;
    await destination.writeBytes(token, bytes, authorize: authorize);
  } finally {
    bytes.fillRange(0, bytes.length, 0);
  }
}
