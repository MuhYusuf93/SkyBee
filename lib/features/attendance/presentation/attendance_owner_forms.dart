part of 'attendance_management_screen.dart';

class _AttendanceManualScreen extends StatelessWidget {
  const _AttendanceManualScreen({this.session});
  final AttendanceReportRow? session;
  @override
  Widget build(BuildContext context) =>
      ManagementGate(child: _ManualForm(session: session));
}

class _ManualForm extends StatefulWidget {
  const _ManualForm({this.session});
  final AttendanceReportRow? session;
  @override
  State<_ManualForm> createState() => _ManualFormState();
}

class _ManualFormState extends State<_ManualForm> {
  final _date = TextEditingController(),
      _reason = TextEditingController(),
      _endDate = TextEditingController();
  EmployeeListRow? _person;
  AttendanceAction _action = AttendanceAction.arrive;
  TimeOfDay? _time, _endTime;
  int? _event;
  bool _busy = false, _completeInterval = false;
  String? _error;
  late final AppServices _app;
  List<Map<String, Object?>> _history = [];

  @override
  void initState() {
    super.initState();
    _app = context.read<AppServices>();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final item = widget.session;
      final date = item?.day ?? await _app.attendance.storeDay();
      final rows = item == null
          ? <Map<String, Object?>>[]
          : await _app.attendance.attendanceHistory(item.id);
      if (!mounted) return;
      setState(() {
        _date.text = date.iso;
        _endDate.text = date.iso;
        _history = rows;
        if (item != null) {
          _action = item.totals.state == AttendanceState.resting
              ? AttendanceAction.breakEnd
              : AttendanceAction.leave;
        }
      });
    } catch (failure) {
      if (mounted) setState(() => _error = safeError(failure));
    }
  }

  @override
  void dispose() {
    _date.dispose();
    _reason.dispose();
    _endDate.dispose();
    super.dispose();
  }

  Future<void> _selectTime({bool end = false}) async {
    final owner = _app.management.generation, db = _app.database.generation;
    final result = await showTimePicker(
      context: context,
      initialTime: end
          ? _endTime ?? const TimeOfDay(hour: 17, minute: 0)
          : _time ?? const TimeOfDay(hour: 8, minute: 0),
      builder: (_, child) => ProtectedDialog(child: child!),
    );
    if (mounted &&
        result != null &&
        owner == _app.management.generation &&
        db == _app.database.generation &&
        _app.management.isUnlocked) {
      setState(() {
        if (end) {
          _endTime = result;
        } else {
          _time = result;
        }
      });
    }
  }

  Future<void> _commit({bool reverse = false}) async {
    if (_busy) return;
    setState(() {
      _error = null;
      _busy = true;
    });
    final item = widget.session;
    try {
      final key = const IdGenerator().next().value;
      if (reverse && item != null) {
        await _app.attendance.reverseSession(
          item.id,
          item.revision,
          key,
          _reason.text,
        );
      } else {
        final time = _time;
        final employee = item?.employee ?? _person?.id;
        if (time == null || employee == null) {
          throw const AppError('attendanceInvalidTime');
        }
        final calendar = await _app.attendance.calendarContext();
        final day = CalendarDate(_date.text);
        final actual = workMinute(
          _app.management.clock,
          day,
          item?.zone ?? calendar.zone,
          time.hour * 60 + time.minute,
        );
        if (_completeInterval && item == null) {
          final end = _endTime;
          if (end == null) throw const AppError('attendanceInvalidTime');
          await _app.attendance.recordManualInterval(
            employee: employee,
            start: actual,
            end: workMinute(
              _app.management.clock,
              CalendarDate(_endDate.text),
              calendar.zone,
              end.hour * 60 + end.minute,
            ),
            operationKey: key,
            reason: _reason.text,
          );
        } else if (_event != null && item != null) {
          await _app.attendance.correctEvent(
            sessionId: item.id,
            expectedRevision: item.revision,
            eventNo: _event!,
            actualAt: actual,
            operationKey: key,
            reason: _reason.text,
          );
        } else {
          await _app.attendance.recordManual(
            employee: employee,
            action: _action,
            operationKey: key,
            actualAt: actual,
            reason: _reason.text,
            sessionId: item?.id,
          );
        }
      }
      if (mounted) Navigator.pop(context);
    } catch (failure) {
      if (mounted) setState(() => _error = safeError(failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.session;
    final editable = item?.reversed != true;
    final closed = item?.totals.state == AttendanceState.closed;
    final eventNumbers = _history.map((row) => row['event_no'] as int).toSet();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(context, item == null ? 'attendanceManual' : 'attendanceHistory'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (item == null)
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      final employee = await pickAttendanceEmployee(context);
                      if (mounted && employee != null) {
                        setState(() => _person = employee);
                      }
                    },
              child: Text(
                _person?.name ?? tr(context, 'attendanceChooseEmployee'),
              ),
            )
          else ...[
            Text(
              '${item.name} · ${item.day.iso}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (item.conflict || item.approvalNeedsReview)
              Text(tr(context, 'attendanceOwnerReview')),
            if (item.totals.presence case final presence?)
              Text(
                '${tr(context, 'attendancePresence')} ${_duration(presence)}',
              ),
            if (item.totals.breakTime case final rest?)
              Text('${tr(context, 'attendanceBreaks')} ${_duration(rest)}'),
            if (item.totals.net case final net?)
              Text('${tr(context, 'attendanceNet')} ${_duration(net)}'),
            for (final entry in _history)
              ListTile(
                title: Text(
                  '${entry['event_no']}/${entry['version']} · ${tr(context, attendanceActionKey(AttendanceAction.values.byName(entry['action'] as String)))}',
                ),
                subtitle: Text(
                  [
                    _app.management.clock.displayTime(
                      entry['actual_at'] as int,
                      item.zone,
                    ),
                    tr(context, 'attendanceMethod_${entry['method']}'),
                    if (entry['reason'] != null) entry['reason'] as String,
                  ].join(' · '),
                ),
              ),
          ],
          if (editable) ...[
            if (item == null)
              SwitchListTile(
                title: Text(tr(context, 'attendanceManualInterval')),
                value: _completeInterval,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _completeInterval = value),
              ),
            if (item != null && eventNumbers.isNotEmpty)
              DropdownButtonFormField<int>(
                initialValue: _event,
                decoration: InputDecoration(
                  labelText: tr(context, 'attendanceCorrectEvent'),
                ),
                items: [
                  for (final value in eventNumbers)
                    DropdownMenuItem(value: value, child: Text('$value')),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _event = value),
              ),
            if (_event == null && !closed && !_completeInterval)
              DropdownButtonFormField<AttendanceAction>(
                key: ValueKey(_action),
                initialValue: _action,
                decoration: InputDecoration(
                  labelText: tr(context, 'attendanceAction'),
                ),
                items: [
                  for (final action in AttendanceAction.values)
                    DropdownMenuItem(
                      value: action,
                      child: Text(tr(context, attendanceActionKey(action))),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _action = value!),
              ),
            EmployeeDateField(
              label: 'attendanceActualDate',
              controller: _date,
              enabled: !_busy,
            ),
            OutlinedButton(
              onPressed: _busy ? null : _selectTime,
              child: Text(
                _time?.format(context) ?? tr(context, 'attendanceActualTime'),
              ),
            ),
            if (_completeInterval) ...[
              EmployeeDateField(
                label: 'attendanceTo',
                controller: _endDate,
                enabled: !_busy,
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _selectTime(end: true),
                child: Text(
                  _endTime?.format(context) ?? tr(context, 'attendanceLeave'),
                ),
              ),
            ],
            TextField(
              controller: _reason,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: tr(context, 'attendanceReason'),
              ),
            ),
            if (_error != null) Text(tr(context, _error!)),
            if (_busy) const LinearProgressIndicator(),
            if (!closed || _event != null)
              FilledButton(
                onPressed: _busy ? null : () => _commit(),
                child: Text(tr(context, 'save')),
              ),
            if (item != null)
              OutlinedButton(
                onPressed: _busy ? null : () => _commit(reverse: true),
                child: Text(tr(context, 'attendanceReverse')),
              ),
          ],
        ],
      ),
    );
  }
}

class _AttendanceCredentialScreen extends StatelessWidget {
  const _AttendanceCredentialScreen();
  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _CredentialForm());
}

class _CredentialForm extends StatefulWidget {
  const _CredentialForm();
  @override
  State<_CredentialForm> createState() => _CredentialFormState();
}

class _CredentialFormState extends State<_CredentialForm> {
  final _pin = TextEditingController();
  EmployeeListRow? _employee;
  String? _card, _notice;
  bool _busy = false, _barcode = false;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _update({
    bool rotate = false,
    bool revokePin = false,
    bool revokeCard = false,
  }) async {
    if (_busy || _employee == null) return;
    final pin = _pin.text;
    _pin.clear();
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final result = await context.read<AppServices>().attendance.setCredential(
        _employee!.id,
        pin: rotate || revokePin || revokeCard ? null : pin,
        rotateCard: rotate,
        revokePin: revokePin,
        revokeCard: revokeCard,
      );
      if (mounted) {
        setState(() {
          if (rotate || revokeCard) _card = result;
          _notice = 'attendanceCredentialSaved';
        });
      }
    } catch (failure) {
      if (mounted) setState(() => _notice = safeError(failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveCard() async {
    final card = _card;
    if (card == null || _busy) return;
    final app = context.read<AppServices>();
    final owner = app.management.generation, db = app.database.generation;
    setState(() => _busy = true);
    try {
      final bytes = await attendanceCardPdf(card, barcode: _barcode);
      await _saveAttendanceFile(
        app,
        'skybee-attendance-card',
        bytes,
        'pdf',
        owner,
        db,
      );
    } catch (failure) {
      if (mounted) setState(() => _notice = safeError(failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'attendanceCredentials'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton(
          onPressed: _busy
              ? null
              : () async {
                  final employee = await pickAttendanceEmployee(context);
                  if (mounted && employee != null) {
                    setState(() {
                      _employee = employee;
                      _card = null;
                      _pin.clear();
                    });
                  }
                },
          child: Text(
            _employee?.name ?? tr(context, 'attendanceChooseEmployee'),
          ),
        ),
        if (_employee != null) ...[
          TextField(
            controller: _pin,
            enabled: !_busy,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 10,
            decoration: InputDecoration(
              labelText: tr(context, 'attendancePin'),
            ),
          ),
          FilledButton(
            onPressed: _busy ? null : () => _update(),
            child: Text(tr(context, 'attendanceSavePin')),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _update(revokePin: true),
            child: Text(tr(context, 'attendanceRevokePin')),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _update(rotate: true),
            child: Text(tr(context, 'attendanceRotateCard')),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _update(revokeCard: true),
            child: Text(tr(context, 'attendanceRevokeCard')),
          ),
        ],
        if (_card case final card?) ...[
          SwitchListTile(
            title: const Text('Code 128'),
            value: _barcode,
            onChanged: (value) => setState(() => _barcode = value),
          ),
          if (!_barcode)
            Center(
              child: CustomPaint(
                size: const Size(200, 170),
                painter: _CardPreview(card),
              ),
            ),
          OutlinedButton(
            onPressed: _busy ? null : _saveCard,
            child: Text(tr(context, 'attendanceSaveCard')),
          ),
        ],
        if (_busy) const LinearProgressIndicator(),
        if (_notice != null) Text(tr(context, _notice!)),
      ],
    ),
  );
}

class _CardPreview extends CustomPainter {
  const _CardPreview(this.token);
  final String token;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    drawAttendanceCard(
      canvas,
      token,
      barcode: false,
      width: size.width.toInt(),
    );
  }

  @override
  bool shouldRepaint(covariant _CardPreview oldDelegate) =>
      token != oldDelegate.token;
}
