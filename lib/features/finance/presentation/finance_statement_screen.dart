part of 'finance_screen.dart';

class _StatementScreen extends StatefulWidget {
  const _StatementScreen(
    this.account, {
    this.observation,
    this.fixedAt,
    this.allowNew = true,
  });
  final Map<String, Object?> account;
  final String? observation;
  final int? fixedAt;
  final bool allowNew;
  @override
  State<_StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends State<_StatementScreen> {
  late final app = context.read<AppServices>();
  String get account => widget.account['id'] as String;
  CurrencyPolicy get currency =>
      CurrencyPolicy.forCode(widget.account['currency_code'] as String);
  late var rows = app.finance.statementEvidence(
    account,
    observation: widget.observation,
  );

  void _reload() {
    if (mounted) {
      setState(
        () => rows = app.finance.statementEvidence(
          account,
          observation: widget.observation,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financeStatementEvidence',
    _financeLoaded(
      rows,
      (data) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.account['name'] as String),
          Text(tr(context, 'financeStatementNoJournal')),
          if (widget.allowNew)
            FilledButton(
              onPressed: () async {
                await _open<void>(
                  context,
                  _StatementForm(
                    account,
                    currency,
                    observation: widget.observation,
                    fixedAt: widget.fixedAt,
                  ),
                );
                _reload();
              },
              child: Text(tr(context, 'financeStatementAdd')),
            ),
          for (final evidence in data)
            ListTile(
              title: Text(
                moneyCodec(
                  context,
                  currency: currency,
                ).formatSignedMinor(BigInt.from(evidence['amount'] as int)),
              ),
              subtitle: Text(
                [
                  app.management.clock.displayTime(
                    evidence['source_at'] as int,
                    evidence['time_zone'] as String,
                  ),
                  if (evidence['reference'] case final String ref) ref,
                  tr(
                    context,
                    evidence['needs_review'] == 1
                        ? 'financeStatementReview'
                        : evidence['matched'] == 0
                        ? 'financeStatementUnmatched'
                        : evidence['matched'] ==
                              (evidence['amount'] as int).abs()
                        ? 'financeStatementMatched'
                        : 'financeStatementPartial',
                  ),
                ].join('\n'),
              ),
              onTap: () async {
                await _open<void>(
                  context,
                  _StatementDetail(evidence, currency),
                );
                _reload();
              },
            ),
          if (data.length == 25)
            TextButton(
              onPressed: () => setState(
                () => rows = app.finance.statementEvidence(
                  account,
                  observation: widget.observation,
                  beforeAt: data.last['source_at'] as int,
                  beforeId: data.last['id'] as String,
                ),
              ),
              child: Text(tr(context, 'loadMore')),
            ),
        ],
      ),
    ),
  );
}

class _StatementForm extends StatefulWidget {
  const _StatementForm(
    this.account,
    this.currency, {
    this.observation,
    this.fixedAt,
  });
  final String account;
  final String? observation;
  final int? fixedAt;
  final CurrencyPolicy currency;
  @override
  State<_StatementForm> createState() => _StatementFormState();
}

class _StatementFormState extends State<_StatementForm> {
  late final app = context.read<AppServices>();
  late final zone = app.finance.manualPolicy().then((row) => row.zone);
  late final generation = app.database.generation;
  late int at = widget.fixedAt ?? app.management.clock.milliseconds;
  final id = const IdGenerator().next().value;
  final amount = TextEditingController(),
      ref = TextEditingController(),
      note = TextEditingController();
  bool busy = false;
  Object? error;

  @override
  void dispose() {
    amount.dispose();
    ref.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => busy = true);
    try {
      final raw = amount.text.trim();
      final out = raw.startsWith('-');
      final value =
          (out ? -1 : 1) *
          moneyCodec(
            context,
            currency: widget.currency,
          ).parse(out ? raw.substring(1) : raw).amountMinor;
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.recordStatementEvidence(
        id: id,
        account: widget.account,
        at: at,
        amount: value,
        reference: ref.text,
        note: note.text,
        observation: widget.observation,
        generation: generation,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? const AppError('financeInvalid')
              : e,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financeStatementAdd',
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _financeLoaded(
          zone,
          (value) => ListTile(
            title: Text(tr(context, 'financeEffectiveDate')),
            subtitle: Text(app.management.clock.displayTime(at, value)),
            onTap: busy || widget.fixedAt != null
                ? null
                : () async {
                    try {
                      final picked = await _financeTime(
                        context,
                        app.management.clock,
                        at,
                        value,
                      );
                      if (mounted && picked != null) {
                        setState(() => at = picked);
                      }
                    } on FormatException {
                      if (mounted) {
                        setState(
                          () => error = const AppError('financeInvalid'),
                        );
                      }
                    }
                  },
          ),
        ),
        ManagedTextField(
          controller: amount,
          enabled: !busy,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          decoration: InputDecoration(
            labelText: tr(context, 'financeStatementAmount'),
          ),
        ),
        for (final (key, controller, max) in [
          ('financePayoutReference', ref, 120),
          ('financePayoutEvidence', note, 1000),
        ])
          ManagedTextField(
            controller: controller,
            enabled: !busy,
            maxLength: max,
            decoration: InputDecoration(labelText: tr(context, key)),
          ),
        if (error != null) Text(_error(context, error)),
        FilledButton(
          onPressed: busy ? null : _save,
          child: Text(tr(context, 'save')),
        ),
      ],
    ),
  );
}

class _StatementDetail extends StatefulWidget {
  const _StatementDetail(this.evidence, this.currency);
  final Map<String, Object?> evidence;
  final CurrencyPolicy currency;
  @override
  State<_StatementDetail> createState() => _StatementDetailState();
}

class _StatementDetailState extends State<_StatementDetail> {
  late final app = context.read<AppServices>();
  late final generation = app.database.generation;
  String get id => widget.evidence['id'] as String;
  int get at => widget.evidence['source_at'] as int;
  int get amount => (widget.evidence['amount'] as int).abs();
  late var matches = app.finance.statementMatches(id);
  late var candidates = _candidates();
  Object? error;
  bool busy = false;

  Future<List<Map<String, Object?>>> _candidates() =>
      app.finance.statementCandidates(
        id,
        from: at - const Duration(days: 14).inMilliseconds < 0
            ? 0
            : at - const Duration(days: 14).inMilliseconds,
        through: at + const Duration(days: 14).inMilliseconds,
      );

  Future<void> _act(
    Map<String, Object?> record, {
    required bool reopen,
    int? suggested,
  }) async {
    final reason = TextEditingController();
    final qty = TextEditingController(
      text: suggested == null
          ? null
          : moneyCodec(context, currency: widget.currency).format(
              Money(suggested, widget.currency.code, widget.currency.scale),
              label: false,
            ),
    );
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            tr(
              context,
              reopen ? 'financeStatementReopen' : 'financeStatementMatch',
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!reopen)
                  MoneyField(
                    controller: qty,
                    currency: widget.currency,
                    label: tr(context, 'financeStatementLinkAmount'),
                  ),
                ManagedTextField(
                  controller: reason,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: tr(context, 'financeManualReason'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'save')),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final value = reopen
          ? null
          : moneyCodec(
              context,
              currency: widget.currency,
            ).parse(qty.text).amountMinor;
      if (!await _authorizeFinance(context) || !mounted) return;
      final proof = app.management.claimFresh(financePurpose);
      if (reopen) {
        await app.finance.reopenStatementMatch(
          record['id'] as String,
          reason: reason.text,
          generation: generation,
          proof: proof,
        );
      } else {
        await app.finance.matchStatement(
          id: const IdGenerator().next().value,
          evidence: id,
          entry: record['id'] as String,
          amount: value!,
          reason: reason.text,
          generation: generation,
          proof: proof,
        );
      }
      if (mounted) {
        setState(() {
          matches = app.finance.statementMatches(id);
          candidates = _candidates();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? const AppError('financeInvalid')
              : e,
        );
      }
    } finally {
      reason.dispose();
      qty.dispose();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _financeWorkspace(
    context,
    'financeStatementEvidence',
    _financeLoaded(matches, (links) {
      final remaining =
          amount -
          links
              .where((r) => r['status'] != 'reopened')
              .fold(0, (sum, r) => sum + (r['amount'] as int));
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.evidence['note'] as String),
          if (error != null) Text(_error(context, error)),
          for (final row in links)
            ListTile(
              title: Text(
                moneyLabel(
                  context,
                  row['amount'] as int,
                  currency: widget.currency,
                ),
              ),
              subtitle: Text(
                tr(context, switch (row['status']) {
                  'reopened' => 'financeStatementReopened',
                  'review' => 'financeStatementReview',
                  _ => 'financeStatementMatched',
                }),
              ),
              onTap: busy || row['status'] == 'reopened'
                  ? null
                  : () => _act(row, reopen: true),
            ),
          if (remaining > 0) ...[
            Text(tr(context, 'financeStatementCandidates')),
            _financeLoaded(
              candidates,
              (rows) => Column(
                children: [
                  for (final row in rows)
                    ListTile(
                      title: Text(_name(context, row['kind'])),
                      subtitle: Text(
                        '${moneyLabel(context, (row['amount'] as int) - (row['allocated'] as int), currency: widget.currency)} · '
                        '${app.management.clock.displayTime(row['source_at'] as int, widget.evidence['time_zone'] as String)}',
                      ),
                      onTap: busy
                          ? null
                          : () => _act(
                              row,
                              reopen: false,
                              suggested:
                                  ((row['amount'] as int) -
                                          (row['allocated'] as int))
                                      .clamp(1, remaining)
                                      .toInt(),
                            ),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
    }),
  );
}
