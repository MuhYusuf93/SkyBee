part of 'finance_screen.dart';

bool _durableFinance(AppServices app) =>
    app.database.schemaVersion >= manualFinanceRecoveryVersion;

Future<void> _acknowledgeManual(
  BuildContext context,
  ManualFinanceAttempt saved,
  int generation,
) async {
  final app = context.read<AppServices>();
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Text(tr(context, 'financeManualSaved')),
      content: _attemptDescription(context, saved),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'close')),
        ),
      ],
    ),
  );
  await app.finance.finishManualAttempt(
    saved.id,
    generation: generation,
    cashier: saved.cashier,
  );
}

Widget _attemptDescription(BuildContext context, ManualFinanceAttempt attempt) {
  final kind = attempt.kind;
  final amount = attempt.amountMinor;
  final heading = kind == null
      ? tr(
          context,
          attempt.action == ManualFinanceAction.reverse
              ? 'financeManualReverse'
              : 'financeDrawerMetadata',
        )
      : _manualLabel(context, kind);
  final total = amount == null
      ? ''
      : ' · ${moneyLabel(context, amount, currency: attempt.currency)}';
  return Text('$heading$total');
}

class _ManualRecoveryControl extends StatelessWidget {
  const _ManualRecoveryControl({this.cashier = false, this.onFinished});
  final bool cashier;
  final VoidCallback? onFinished;

  @override
  Widget build(BuildContext context) {
    if (!_durableFinance(context.read<AppServices>())) {
      return const SizedBox.shrink();
    }
    return ListTile(
      leading: const Icon(Icons.restore),
      title: Text(tr(context, 'financeRecoveryTitle')),
      onTap: () async {
        await _open<void>(context, _ManualRecoveryPage(cashier: cashier));
        if (context.mounted) onFinished?.call();
      },
    );
  }
}

class _ManualRecoveryPage extends StatefulWidget {
  const _ManualRecoveryPage({required this.cashier});
  final bool cashier;
  @override
  State<_ManualRecoveryPage> createState() => _ManualRecoveryPageState();
}

class _ManualRecoveryPageState extends State<_ManualRecoveryPage> {
  late final app = context.read<AppServices>();
  late final generation = app.database.generation;
  late Future<ManualFinanceAttempt?> recovery = app.finance.manualRecovery(
    cashier: widget.cashier,
  );
  Object? error;
  bool busy = false;
  Future<void> _finish(
    ManualFinanceAttempt attempt, {
    bool discard = false,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (attempt.state == ManualFinanceAttemptState.committed || discard) {
        if (discard &&
            (!await _confirmManual(
                  context,
                  tr(context, 'financeRecoveryDiscard'),
                  tr(context, 'financeRecoveryDiscardHelp'),
                ) ||
                !mounted)) {
          return;
        }
        await app.finance.finishManualAttempt(
          attempt.id,
          generation: generation,
          cashier: widget.cashier,
          discard: discard,
        );
      } else {
        if (attempt.needsProof &&
            (!await _authorizeFinance(context) || !mounted)) {
          return;
        }
        await app.finance.submitManualAttempt(
          attempt.id,
          generation: generation,
          cashier: widget.cashier,
          proof: attempt.needsProof
              ? app.management.claimFresh(financePurpose)
              : null,
        );
      }
      if (mounted) {
        setState(
          () => recovery = app.finance.manualRecovery(cashier: widget.cashier),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e;
          recovery = app.finance.manualRecovery(cashier: widget.cashier);
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeRecoveryTitle'))),
      body: FutureBuilder(
        future: recovery,
        builder: (context, state) {
          if (state.hasError) {
            return Center(child: Text(_error(context, state.error)));
          }
          if (state.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final attempt = state.data;
          if (attempt == null) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [Text(tr(context, 'financeRecoveryEmpty'))],
            );
          }
          final done = attempt.state == ManualFinanceAttemptState.committed;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _attemptDescription(context, attempt),
              Text(
                tr(context, switch (attempt.state) {
                  ManualFinanceAttemptState.pending => 'financeRecoveryPending',
                  ManualFinanceAttemptState.failed => 'financeRecoveryFailed',
                  ManualFinanceAttemptState.committed => 'financeManualSaved',
                }),
              ),
              if (error != null) Text(_error(context, error)),
              if (done && !widget.cashier)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => _open<void>(
                          context,
                          _FinanceDetail(
                            'manual:${attempt.transactionId}',
                            generation,
                          ),
                        ),
                  child: Text(tr(context, 'financeHistory')),
                ),
              FilledButton(
                onPressed: busy ? null : () => _finish(attempt),
                child: Text(
                  tr(
                    context,
                    done
                        ? 'financeRecoveryAcknowledge'
                        : 'financeRecoveryRetry',
                  ),
                ),
              ),
              if (!done)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => _finish(attempt, discard: true),
                  child: Text(tr(context, 'financeRecoveryDiscard')),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar:
          !widget.cashier &&
              app.database.schemaVersion >= financeSettlementVersion
          ? SafeArea(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings_outlined),
                title: Text(tr(context, 'financeCashierResolution')),
                onTap: () =>
                    _open<void>(context, const _CashierResolutionPage()),
              ),
            )
          : null,
    );
    return widget.cashier ? page : ManagementGate(child: page);
  }
}

class _CashierResolutionPage extends StatefulWidget {
  const _CashierResolutionPage();

  @override
  State<_CashierResolutionPage> createState() => _CashierResolutionPageState();
}

class _CashierResolutionPageState extends State<_CashierResolutionPage> {
  late final app = context.read<AppServices>();
  late final generation = app.database.generation;
  final reason = TextEditingController();
  ManualFinanceAttempt? attempt;
  bool busy = false;
  String? message;

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> _run({required bool resolve}) async {
    final previous = attempt;
    final explanation = reason.text.trim();
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (resolve && explanation.isEmpty) {
        throw const AppError('financeInvalid');
      }
      if (!await _authorizeFinance(context) || !mounted) return;
      final proof = app.management.claimFresh(financePurpose);
      if (resolve && previous != null) {
        await app.finance.resolveBlockedCashierAttempt(
          generation: generation,
          id: previous.id,
          expectedState: previous.state,
          reason: explanation,
          proof: proof,
        );
        if (mounted) {
          setState(() {
            attempt = null;
            message = 'financeCashierResolved';
          });
        }
      } else {
        final result = await app.finance.inspectBlockedCashierAttempt(
          generation: generation,
          proof: proof,
        );
        if (mounted) {
          setState(() {
            attempt = result;
            if (result == null) message = 'financeRecoveryEmpty';
          });
        }
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          message = error is AppError ? error.message : 'm3OperationFailed';
          attempt = null;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = attempt;
    return ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'financeCashierResolution'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (message case final key?) Text(tr(context, key)),
            if (current == null)
              FilledButton(
                onPressed: busy ? null : () => _run(resolve: false),
                child: Text(tr(context, 'financeCashierInspect')),
              )
            else ...[
              _attemptDescription(context, current),
              Text(
                tr(context, switch (current.state) {
                  ManualFinanceAttemptState.pending => 'financeRecoveryPending',
                  ManualFinanceAttemptState.failed => 'financeRecoveryFailed',
                  ManualFinanceAttemptState.committed => 'financeManualSaved',
                }),
              ),
              Text(
                tr(
                  context,
                  current.state == ManualFinanceAttemptState.committed
                      ? 'financeCashierAcknowledgeHelp'
                      : 'financeRecoveryDiscardHelp',
                ),
              ),
              ManagedTextField(
                controller: reason,
                enabled: !busy,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: tr(context, 'financeManualReason'),
                ),
              ),
              FilledButton(
                onPressed: busy ? null : () => _run(resolve: true),
                child: Text(
                  tr(
                    context,
                    current.state == ManualFinanceAttemptState.committed
                        ? 'financeRecoveryAcknowledge'
                        : 'financeRecoveryDiscard',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DrawerMetadataScreen extends StatefulWidget {
  const _DrawerMetadataScreen(this.original, this.generation);
  final Map<String, Object?> original;
  final int generation;
  @override
  State<_DrawerMetadataScreen> createState() => _DrawerMetadataScreenState();
}

class _DrawerMetadataScreenState extends State<_DrawerMetadataScreen> {
  late final app = context.read<AppServices>();
  late final Future<List<Map<String, Object?>>> choices = app.finance
      .manualCategories();
  late String? category = widget.original['effective_category_id'] as String?;
  late final note = TextEditingController(
    text: widget.original['effective_note'] as String,
  );
  final reason = TextEditingController();
  final operation = const IdGenerator().next().value;
  bool busy = false;
  Object? error;

  @override
  void dispose() {
    note.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (reason.text.trim().isEmpty) throw const AppError('financeInvalid');
      if (!await _authorizeFinance(context) || !mounted) return;
      final attempt = ManualFinanceAttempt.metadata(
        operation,
        widget.original['id'] as String,
        revision: widget.original['metadata_revision'] as int,
        category: category,
        note: note.text,
        reason: reason.text,
      );
      await app.finance.prepareManualAttempt(
        attempt,
        generation: widget.generation,
      );
      final result = await app.finance.submitManualAttempt(
        operation,
        generation: widget.generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (!mounted) return;
      await _acknowledgeManual(context, result, widget.generation);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ManagementGate(
    child: Scaffold(
      appBar: AppBar(title: Text(tr(context, 'financeDrawerMetadata'))),
      body: FutureBuilder(
        future: choices,
        builder: (context, state) {
          if (state.hasError) {
            return Center(child: Text(_error(context, state.error)));
          }
          if (!state.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final original = widget.original;
          final categories = state.data!.where(
            (row) =>
                row['kind'] == original['kind'] &&
                (row['archived'] == 0 ||
                    row['id'] == original['effective_category_id']),
          );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(tr(context, 'financeDrawerMetadataHelp')),
              Text(
                moneyLabel(
                  context,
                  original['amount'] as int,
                  currency: CurrencyPolicy.forCode(
                    original['currency_code'] as String,
                  ),
                ),
              ),
              if (category != null)
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'financeManualCategory'),
                  ),
                  items: [
                    for (final row in categories)
                      DropdownMenuItem(
                        value: row['id'] as String,
                        child: Text(
                          _categoryLabel(context, row),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => setState(() => category = value),
                ),
              ManagedTextField(
                controller: note,
                maxLength: 1000,
                enabled: !busy,
                decoration: InputDecoration(
                  labelText: tr(context, 'financeManualNote'),
                ),
              ),
              ManagedTextField(
                controller: reason,
                maxLength: 1000,
                enabled: !busy,
                decoration: InputDecoration(
                  labelText: tr(context, 'financeManualReason'),
                ),
              ),
              if (error != null) Text(_error(context, error)),
              const _ManualRecoveryControl(),
              FilledButton(
                onPressed: busy ? null : _save,
                child: Text(tr(context, 'save')),
              ),
            ],
          );
        },
      ),
    ),
  );
}
