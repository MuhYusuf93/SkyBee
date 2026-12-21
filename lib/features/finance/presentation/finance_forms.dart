part of 'finance_screen.dart';

Future<bool> _authorizeFinance(BuildContext context) =>
    freshAuthentication(context, financePurpose, waitForExit: true);

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.summary, this.account);
  final FinanceSummary summary;
  final Map<String, Object?>? account;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _openingAmount = MoneyEditingController();
  final _openingOperation = const IdGenerator().next().value;
  _AccountOpeningChoice? _openingChoice;
  bool get _newOpening =>
      widget.account == null &&
      widget.summary.opening != null &&
      context.read<AppServices>().database.schemaVersion >= 74;
  bool get _existingOpening =>
      widget.account?['can_confirm_opening'] == 1 &&
      _nameInput.text == widget.account?['name'];
  late final _nameInput = TextEditingController(
    text: widget.account?['name'] as String?,
  );
  late String _kind = widget.account?['kind'] as String? ?? 'reserve';
  bool _busy = false, _saved = false;
  Object? _failure;
  bool get _dirty =>
      !_saved &&
      (_nameInput.text != (widget.account?['name'] ?? '') ||
          widget.account == null && _kind != 'reserve' ||
          _openingChoice != null);

  @override
  void dispose() {
    _nameInput.dispose();
    _openingAmount.dispose();
    super.dispose();
  }

  Future<void> _submit({bool archive = false}) async {
    final app = context.read<AppServices>();
    final account = widget.account;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      if (archive && account != null) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(tr(context, 'financeArchive')),
            content: Text(account['name'] as String),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr(context, 'financeArchive')),
              ),
            ],
          ),
        );
        if (confirmed != true ||
            !mounted ||
            !await _authorizeFinance(context) ||
            !mounted) {
          return;
        }
        await app.finance.archive(
          id: account['id'] as String,
          revision: account['revision'] as int,
          generation: widget.summary.generation,
          proof: app.management.claimFresh(financePurpose),
        );
      } else if (_newOpening || _existingOpening && _openingChoice != null) {
        final amount = switch (_openingChoice!) {
          _AccountOpeningChoice.zero => 0,
          _AccountOpeningChoice.amount =>
            _openingAmount.parseMoney(finish: true).amountMinor,
          _AccountOpeningChoice.unknown => null,
        };
        final opening = (operation: _openingOperation, minor: amount);
        if (!await _authorizeFinance(context) || !mounted) return;
        final proof = app.management.claimFresh(financePurpose);
        if (_newOpening) {
          await app.finance.saveAccount(
            generation: widget.summary.generation,
            name: _nameInput.text,
            kind: _kind,
            opening: opening,
            proof: proof,
          );
        } else {
          await app.finance.confirmAccountOpening(
            generation: widget.summary.generation,
            id: account!['id'] as String,
            revision: account['revision'] as int,
            opening: opening,
            proof: proof,
          );
        }
      } else {
        await app.finance.saveAccount(
          generation: widget.summary.generation,
          name: _nameInput.text,
          kind: _kind,
          id: account?['id'] as String?,
          revision: account?['revision'] as int?,
        );
      }
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _saved = true;
        Navigator.pop(context);
      }
    } on Object catch (error) {
      if (mounted) setState(() => _failure = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FormExitGuard(
    dirty: _dirty,
    dirtyCheck: () => _dirty,
    busy: _busy,
    child: ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(tr(context, 'financeAccounts'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ManagedTextField(
                controller: _nameInput,
                enabled:
                    !_busy && !(_existingOpening && _openingChoice != null),
                maxLength: 64,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: tr(context, 'financeAccountName'),
                ),
              ),
              if (_newOpening || _existingOpening) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<_AccountOpeningChoice>(
                  initialValue: _openingChoice,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'financeOpening'),
                  ),
                  items: [
                    if (_existingOpening)
                      DropdownMenuItem(
                        child: Text(tr(context, 'financeKeepOpening')),
                      ),
                    for (final choice in _AccountOpeningChoice.values)
                      if (_newOpening ||
                          choice != _AccountOpeningChoice.unknown)
                        DropdownMenuItem(
                          value: choice,
                          child: Text(tr(context, choice.label)),
                        ),
                  ],
                  onChanged: _busy
                      ? null
                      : (choice) => setState(() => _openingChoice = choice),
                ),
                if (_openingChoice == _AccountOpeningChoice.amount)
                  MoneyField(
                    controller: _openingAmount,
                    currency: widget.summary.currency,
                    label: tr(context, 'financeOpeningAmount'),
                    enabled: !_busy,
                    onChanged: (_) => setState(() {}),
                    wrapLabel: true,
                  ),
              ],
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _kind,
                decoration: InputDecoration(
                  labelText: tr(context, 'financeAccountKind'),
                ),
                items: [
                  for (final kind in financeAccountKinds)
                    DropdownMenuItem(
                      value: kind,
                      child: Text(_name(context, kind)),
                    ),
                ],
                onChanged: widget.account != null || _busy
                    ? null
                    : (kind) {
                        if (kind != null) setState(() => _kind = kind);
                      },
              ),
              if (_failure != null) Text(_error(context, _failure)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed:
                    _dirty && !_busy && (!_newOpening || _openingChoice != null)
                    ? _submit
                    : null,
                child: Text(tr(context, 'save')),
              ),
              if (widget.account != null)
                TextButton(
                  onPressed: _busy ? null : () => _submit(archive: true),
                  child: Text(tr(context, 'financeArchive')),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

enum _AccountOpeningChoice {
  zero('financeOpeningZero'),
  amount('financeOpeningAmount'),
  unknown('financeUnknown');

  const _AccountOpeningChoice(this.label);
  final String label;
}

class _OpeningForm extends StatefulWidget {
  const _OpeningForm({
    super.key,
    required this.preview,
    required this.onDone,
    required this.onAccounts,
  });
  final FinanceOpeningPreview preview;
  final VoidCallback onDone, onAccounts;

  @override
  State<_OpeningForm> createState() => _OpeningFormState();
}

class _OpeningFormState extends State<_OpeningForm> {
  late final _fields = {
    for (final row in widget.preview.accounts)
      row['id'] as String: MoneyEditingController(),
  };
  bool _busy = false, _saved = false;
  Object? _failure;
  bool get _dirty =>
      !_saved && _fields.values.any((field) => field.text.isNotEmpty);

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _activate() async {
    final app = context.read<AppServices>();
    final amounts = <String, int?>{};
    final codec = moneyCodec(context, currency: widget.preview.currency);
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      for (final field in _fields.entries) {
        final value = field.value;
        amounts[field.key] = value.text.isEmpty
            ? null
            : (value.codec ?? codec).parse(value.text).amountMinor;
      }
      FocusScope.of(context).unfocus();
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.activate(
        widget.preview,
        amounts,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted) {
        _saved = true;
        widget.onDone();
      }
    } on Object catch (error) {
      if (mounted) setState(() => _failure = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppServices>();
    final preview = widget.preview;
    final asOf = app.management.clock.displayTime(preview.at, preview.zone);
    return FormExitGuard(
      dirty: _dirty,
      dirtyCheck: () => _dirty,
      busy: _busy,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${tr(context, 'financePreviewAt')} $asOf'),
          Text(tr(context, 'financeOpeningHint')),
          for (final position in preview.positions)
            ListTile(
              title: Text(_name(context, position.key)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_balance(context, position.value, preview.currency)),
                  ..._coverage(context, position.coverage),
                ],
              ),
            ),
          if (preview.accounts.isEmpty)
            ListTile(
              title: Text(tr(context, 'financeNewAccount')),
              onTap: widget.onAccounts,
            ),
          for (final row in preview.accounts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: MoneyField(
                controller: _fields[row['id']]!,
                enabled: !_busy,
                label: row['name'] as String,
                currency: preview.currency,
                onChanged: (_) => setState(() {}),
                wrapLabel: true,
              ),
            ),
          if (_failure != null) Text(_error(context, _failure)),
          FilledButton(
            onPressed: _busy ? null : _activate,
            child: Text(tr(context, 'financeConfirmOpening')),
          ),
        ],
      ),
    );
  }
}

class _MappingForm extends StatefulWidget {
  const _MappingForm(this.data, this.method);
  final FinanceSummary data;
  final Map<String, Object?> method;

  @override
  State<_MappingForm> createState() => _MappingFormState();
}

class _MappingFormState extends State<_MappingForm> {
  late final String _before = widget.method['account_id'] as String? ?? '';
  late String _account = _before;
  bool _busy = false, _saved = false;
  Object? _failure;

  bool get _dirty => !_saved && _account != _before;
  List<Map<String, Object?>> get _targets => [
    for (final account in widget.data.accounts)
      if (account['id'] == _before ||
          (widget.method['active'] == 1 &&
              account['archived'] == 0 &&
              FinanceService.canMap(
                widget.method['kind'] as String,
                account['kind'] as String,
              )))
        account,
  ];

  Future<void> _submit() async {
    final app = context.read<AppServices>();
    final target = _targets.where((row) => row['id'] == _account).singleOrNull;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      if (!await _authorizeFinance(context) || !mounted) return;
      await app.finance.map(
        generation: widget.data.generation,
        method: widget.method['id'] as String,
        methodRevision: widget.method['revision'] as int,
        previousEpoch: widget.method['epoch'] as int?,
        account: target?['id'] as String?,
        accountRevision: target?['revision'] as int?,
        proof: app.management.claimFresh(financePurpose),
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _saved = true;
        Navigator.pop(context);
      }
    } on Object catch (error) {
      if (mounted) setState(() => _failure = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FormExitGuard(
    dirty: _dirty,
    dirtyCheck: () => _dirty,
    busy: _busy,
    child: ManagementGate(
      child: Scaffold(
        appBar: AppBar(title: Text(widget.method['name'] as String)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(tr(context, 'financeMappingHint')),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _account,
                decoration: InputDecoration(
                  labelText: tr(context, 'financeDestination'),
                ),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(tr(context, 'financeUnassigned')),
                  ),
                  for (final target in _targets)
                    DropdownMenuItem(
                      value: target['id'] as String,
                      child: Text(target['name'] as String),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) setState(() => _account = value);
                      },
              ),
              if (_failure != null) Text(_error(context, _failure)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _dirty && !_busy ? _submit : null,
                child: Text(tr(context, 'save')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
