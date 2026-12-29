part of 'attendance_management_screen.dart';

Widget _attendancePageControls(
  BuildContext context, {
  VoidCallback? back,
  VoidCallback? next,
}) => Wrap(
  spacing: 8,
  children: [
    if (back != null)
      OutlinedButton(
        onPressed: back,
        child: Text(tr(context, 'attendancePrevious')),
      ),
    if (next != null)
      OutlinedButton(
        onPressed: next,
        child: Text(tr(context, 'attendanceMore')),
      ),
  ],
);

class _WorkPlansScreen extends StatelessWidget {
  const _WorkPlansScreen();
  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _WorkPlans());
}

class _WorkPlans extends StatefulWidget {
  const _WorkPlans();
  @override
  State<_WorkPlans> createState() => _WorkPlansState();
}

class _WorkPlansState extends State<_WorkPlans> {
  final _from = TextEditingController(),
      _to = TextEditingController(),
      _reason = TextEditingController();
  final _staff = <String, EmployeeListRow>{};
  String _requester = 'owner';
  final _shiftPages = <String?>[null];
  final _shiftSearch = TextEditingController();
  List<Map<String, Object?>> _shifts = [];
  List<WorkOccurrence> _week = [];
  Map<String, Object?>? _shift;
  WorkAssignmentKind _kind = WorkAssignmentKind.pattern;
  int _days = 31;
  bool _busy = false;
  String? _error;
  late final AppServices _app;
  DateTime get _lastDate => DateTime(DateTime.now().year + 5, 12, 31);

  @override
  void initState() {
    super.initState();
    _app = context.read<AppServices>();
    _load();
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _reason.dispose();
    _shiftSearch.dispose();
    super.dispose();
  }

  Future<void> _perform(Future<void> Function() apply) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await apply();
      if (mounted) setState(() => _error = null);
    } catch (failure) {
      if (mounted) setState(() => _error = safeError(failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() => _perform(() async {
    final day = await _app.attendance.storeDay();
    final rows = await _app.attendance.shifts(
      after: _shiftPages.last,
      search: _shiftSearch.text,
    );
    if (!mounted) return;
    setState(() {
      if (_from.text.isEmpty) _from.text = day.iso;
      _shifts = rows;
      final refreshed = rows
          .where((row) => row['id'] == _shift?['id'])
          .firstOrNull;
      if (refreshed != null) {
        _shift = refreshed['archived'] == 0 ? refreshed : null;
      }
    });
  });

  Future<void> _editShift([Map<String, Object?>? row]) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ManagementGate(child: _ShiftEditor(row: row)),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _preview() => _perform(() async {
    final first = _staff.values.firstOrNull;
    if (first == null) throw const AppError('attendanceChooseEmployee');
    final day = CalendarDate(_from.text);
    final week = <WorkOccurrence>[];
    for (var i = 0; i < 7; i++) {
      week.addAll(
        await _app.attendance.schedule(first.id, moveWorkDay(day, i)),
      );
    }
    if (mounted) setState(() => _week = week);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'attendanceSchedules')),
      actions: [
        IconButton(
          tooltip: tr(context, 'attendanceNewShift'),
          onPressed: _busy ? null : () => _editShift(),
          icon: const Icon(Icons.add),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_busy) const LinearProgressIndicator(),
        if (_error != null) Text(tr(context, _error!)),
        TextField(
          controller: _shiftSearch,
          enabled: !_busy,
          decoration: InputDecoration(
            labelText: tr(context, 'attendanceFindShift'),
            suffixIcon: IconButton(
              tooltip: tr(context, 'm53SearchRefresh'),
              onPressed: _busy
                  ? null
                  : () {
                      _shiftPages.replaceRange(0, _shiftPages.length, [null]);
                      _load();
                    },
              icon: const Icon(Icons.search),
            ),
          ),
          onSubmitted: (_) {
            _shiftPages.replaceRange(0, _shiftPages.length, [null]);
            _load();
          },
        ),
        _attendancePageControls(
          context,
          back: !_busy && _shiftPages.length > 1
              ? () {
                  _shiftPages.removeLast();
                  _load();
                }
              : null,
          next: !_busy && _shifts.length == 50
              ? () {
                  _shiftPages.add(_shifts.last['id'] as String);
                  _load();
                }
              : null,
        ),
        if (_shifts.isNotEmpty)
          ExpansionTile(
            title: Text(tr(context, 'attendanceShifts')),
            children: [
              for (final row in _shifts)
                ListTile(
                  title: Text(row['label'] as String),
                  subtitle: Text(
                    row['archived'] == 1
                        ? tr(context, 'employeeArchived')
                        : 'v${row['revision']}',
                  ),
                  leading: CircleAvatar(
                    backgroundColor: Color(row['color'] as int),
                    radius: 8,
                  ),
                  onTap: _busy ? null : () => _editShift(row),
                ),
            ],
          ),
        OutlinedButton(
          onPressed: _busy
              ? null
              : () async {
                  final employee = await pickAttendanceEmployee(context);
                  if (mounted && employee != null) {
                    setState(() => _staff[employee.id] = employee);
                  }
                },
          child: Text(tr(context, 'attendanceChooseEmployee')),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final employee in _staff.values)
              InputChip(
                label: Text(employee.name),
                onDeleted: _busy
                    ? null
                    : () => setState(() {
                        _staff.remove(employee.id);
                        if (_requester == employee.id) _requester = 'owner';
                      }),
              ),
          ],
        ),
        DropdownButtonFormField<WorkAssignmentKind>(
          initialValue: _kind,
          decoration: InputDecoration(
            labelText: tr(context, 'attendanceAssignment'),
          ),
          items: [
            for (final kind in WorkAssignmentKind.values)
              DropdownMenuItem(
                value: kind,
                child: Text(tr(context, 'attendanceAssign_${kind.name}')),
              ),
          ],
          onChanged: _busy ? null : (value) => setState(() => _kind = value!),
        ),
        if (_kind != WorkAssignmentKind.holiday)
          DropdownButtonFormField<String>(
            key: ValueKey(_shift?['id']),
            initialValue: _shift?['id'] as String?,
            decoration: InputDecoration(
              labelText: tr(context, 'attendanceShifts'),
            ),
            items: [
              if (_shift != null &&
                  !_shifts.any((row) => row['id'] == _shift!['id']))
                DropdownMenuItem(
                  value: _shift!['id'] as String,
                  child: Text(_shift!['label'] as String),
                ),
              for (final row in _shifts.where((row) => row['archived'] == 0))
                DropdownMenuItem(
                  value: row['id'] as String,
                  child: Text(row['label'] as String),
                ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(
                    () => _shift =
                        _shifts
                            .where((row) => row['id'] == value)
                            .firstOrNull ??
                        _shift,
                  ),
          ),
        EmployeeDateField(
          label: 'attendanceFrom',
          controller: _from,
          enabled: !_busy,
          lastCalendarDate: _lastDate,
        ),
        EmployeeDateField(
          label: 'attendanceTo',
          controller: _to,
          enabled: !_busy,
          clearable: true,
          lastCalendarDate: _lastDate,
        ),
        if (_kind == WorkAssignmentKind.pattern)
          Wrap(
            spacing: 6,
            children: [
              for (var index = 0; index < 7; index++)
                FilterChip(
                  label: Text(
                    MaterialLocalizations.of(
                      context,
                    ).narrowWeekdays[(index + 1) % 7],
                  ),
                  selected: _days & (1 << index) != 0,
                  onSelected: _busy
                      ? null
                      : (value) => setState(
                          () => _days = value
                              ? _days | (1 << index)
                              : _days & ~(1 << index),
                        ),
                ),
            ],
          ),
        TextField(
          controller: _reason,
          maxLength: 500,
          decoration: InputDecoration(
            labelText: tr(context, 'attendanceReason'),
          ),
        ),
        if (_staff.length == 2)
          DropdownButtonFormField<String>(
            initialValue: _requester,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(context, 'attendanceSwapRequestedBy'),
            ),
            items: [
              DropdownMenuItem(
                value: 'owner',
                child: Text(tr(context, 'attendanceSwapOwnerInitiative')),
              ),
              DropdownMenuItem(
                value: 'unknown',
                child: Text(tr(context, 'attendanceSwapUnknownRequester')),
              ),
              for (final employee in _staff.values)
                DropdownMenuItem(
                  value: employee.id,
                  child: Text(employee.name),
                ),
            ],
            onChanged: _busy
                ? null
                : (value) => setState(() => _requester = value!),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _perform(() async {
                      final day = CalendarDate(_from.text);
                      final holiday = _kind == WorkAssignmentKind.holiday;
                      await _app.attendance.assign([
                        for (final employee in _staff.keys)
                          (
                            employee: employee,
                            shiftId: holiday ? null : _shift?['id'] as String?,
                            shiftRevision: holiday
                                ? null
                                : _shift?['revision'] as int?,
                            start: day,
                            end: _kind != WorkAssignmentKind.pattern
                                ? day
                                : (_to.text.isEmpty
                                      ? null
                                      : CalendarDate(_to.text)),
                            weekdays: _kind == WorkAssignmentKind.pattern
                                ? _days
                                : workWeekdayBit(day),
                            kind: _kind,
                          ),
                      ], reason: _reason.text);
                    }),
              child: Text(tr(context, 'save')),
            ),
            OutlinedButton(
              onPressed: _busy ? null : _preview,
              child: Text(tr(context, 'attendanceWeek')),
            ),
            if (_staff.length == 1)
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _perform(() async {
                        final target = CalendarDate(_from.text);
                        final source = _to.text.isEmpty
                            ? moveWorkDay(target, -7)
                            : CalendarDate(_to.text);
                        final employee = _staff.keys.single;
                        final preview = await _app.attendance.copyWeekPreview(
                          employee,
                          source,
                          target,
                        );
                        if (!mounted) return;
                        final confirmed = await showManagedDialog<bool>(
                          context: this.context,
                          builder: (context) => ProtectedDialog(
                            child: AlertDialog(
                              title: Text(tr(context, 'attendanceCopyWeek')),
                              content: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(tr(context, 'attendanceReplaceWeek')),
                                    for (final row in preview)
                                      ListTile(
                                        title: Text(row.day.iso),
                                        subtitle: Text(
                                          [
                                            for (final values in [
                                              row.target,
                                              row.source,
                                            ])
                                              values.isEmpty
                                                  ? tr(
                                                      context,
                                                      'attendanceNoData',
                                                    )
                                                  : values
                                                        .map(
                                                          (v) =>
                                                              v.label.startsWith(
                                                                'attendance',
                                                              )
                                                              ? tr(
                                                                  context,
                                                                  v.label,
                                                                )
                                                              : v.label,
                                                        )
                                                        .join(' + '),
                                          ].join(' → '),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: Text(tr(context, 'cancel')),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text(tr(context, 'save')),
                                ),
                              ],
                            ),
                          ),
                        );
                        if (!mounted || confirmed != true) return;
                        await _app.attendance.copyWeek(
                          employee,
                          source,
                          target,
                          _reason.text,
                          expected: preview,
                        );
                      }),
                child: Text(tr(context, 'attendanceCopyWeek')),
              ),
            if (_staff.length == 2)
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _perform(
                        () => _app.attendance.swap(
                          _staff.keys.first,
                          _staff.keys.last,
                          CalendarDate(_from.text),
                          _reason.text,
                          requestedBy: switch (_requester) {
                            'owner' => ShiftSwapSource.owner,
                            'unknown' => ShiftSwapSource.unknown,
                            _ => ShiftSwapSource.employee,
                          },
                          requestingEmployee: _staff.containsKey(_requester)
                              ? _requester
                              : null,
                        ),
                      ),
                child: Text(tr(context, 'attendanceSwap')),
              ),
          ],
        ),
        for (final occurrence in _week)
          ListTile(
            leading: CircleAvatar(
              radius: 8,
              backgroundColor: Color(occurrence.shift.color),
            ),
            title: Text('${occurrence.day.iso} · ${occurrence.shift.label}'),
            subtitle: Text(
              '${_wall(context, occurrence.shift.startMinute)}–${_wall(context, occurrence.shift.endMinute)}'
              '${occurrence.shift.crossesMidnight ? ' (+1)' : ''}',
            ),
            trailing: IconButton(
              tooltip: tr(context, 'attendanceRetireAssignment'),
              onPressed: _busy
                  ? null
                  : () => _perform(
                      () => _app.attendance.retireAssignment(
                        occurrence.id,
                        occurrence.revision,
                        _reason.text,
                      ),
                    ),
              icon: const Icon(Icons.event_busy),
            ),
          ),
      ],
    ),
  );
}

String _wall(BuildContext context, int minute) =>
    TimeOfDay(hour: minute ~/ 60, minute: minute % 60).format(context);

int _parseWall(String text) {
  final parts = RegExp(r'^([0-9]{1,2}):([0-9]{2})$').firstMatch(text.trim());
  if (parts == null) throw const AppError('attendanceInvalidTime');
  final hour = int.parse(parts[1]!), minute = int.parse(parts[2]!);
  if (hour > 23 || minute > 59) throw const AppError('attendanceInvalidTime');
  return hour * 60 + minute;
}

class _ShiftEditor extends StatefulWidget {
  const _ShiftEditor({this.row});
  final Map<String, Object?>? row;
  @override
  State<_ShiftEditor> createState() => _ShiftEditorState();
}

class _ShiftEditorState extends State<_ShiftEditor> {
  final _name = TextEditingController(),
      _break = TextEditingController(),
      _late = TextEditingController(),
      _early = TextEditingController(),
      _reason = TextEditingController();
  int _start = 480, _end = 1020, _color = 0xff36726e;
  WorkBreak _mode = WorkBreak.none;
  bool _overtime = false, _busy = false, _archived = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.row case final row?) {
      final shift = WorkShift.fromRow(row);
      _name.text = shift.label;
      _start = shift.startMinute;
      _end = shift.endMinute;
      _color = shift.color;
      _mode = shift.breakMode;
      _break.text = '${shift.breakMinutes}';
      _late.text = '${shift.lateGrace}';
      _early.text = '${shift.earlyGrace}';
      _overtime = shift.overtime;
      _archived = shift.archived;
    }
  }

  @override
  void dispose() {
    for (final item in [_name, _break, _late, _early, _reason]) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _time(bool start) async {
    final app = context.read<AppServices>(), minute = start ? _start : _end;
    final owner = app.management.generation, db = app.database.generation;
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      builder: (_, child) => ProtectedDialog(child: child!),
    );
    if (!mounted ||
        result == null ||
        owner != app.management.generation ||
        db != app.database.generation) {
      return;
    }
    final value = result.hour * 60 + result.minute;
    setState(() {
      if (start) {
        _start = value;
      } else {
        _end = value;
      }
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final app = context.read<AppServices>();
      await app.attendance.saveShift(
        WorkShift(
          label: _name.text,
          startMinute: _start,
          endMinute: _end,
          color: _color,
          breakMode: _mode,
          breakMinutes: _mode == WorkBreak.fixed ? _number(_break) : 0,
          lateGrace: _number(_late),
          earlyGrace: _number(_early),
          overtime: _overtime,
          archived: _archived,
        ),
        id: widget.row?['id'] as String?,
        expectedRevision: widget.row?['revision'] as int?,
        reason: _reason.text,
      );
      if (mounted) Navigator.pop(context);
    } catch (failure) {
      if (mounted) setState(() => _error = safeError(failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'attendanceShifts'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _name,
          maxLength: 80,
          decoration: InputDecoration(
            labelText: tr(context, 'attendanceShiftName'),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              onPressed: _busy ? null : () => _time(true),
              child: Text(
                '${tr(context, 'attendanceFrom')} ${_wall(context, _start)}',
              ),
            ),
            OutlinedButton(
              onPressed: _busy ? null : () => _time(false),
              child: Text(
                '${tr(context, 'attendanceTo')} ${_wall(context, _end)}',
              ),
            ),
          ],
        ),
        if (_end < _start) Text(tr(context, 'attendanceOvernight')),
        Wrap(
          spacing: 8,
          children: [
            for (final color in [
              0xff36726e,
              0xff4665ac,
              0xff95465c,
              0xff866124,
            ])
              ChoiceChip(
                label: CircleAvatar(backgroundColor: Color(color), radius: 10),
                selected: _color == color,
                onSelected: (value) {
                  if (value) setState(() => _color = color);
                },
              ),
          ],
        ),
        DropdownButtonFormField<WorkBreak>(
          initialValue: _mode,
          decoration: InputDecoration(
            labelText: tr(context, 'attendanceBreaks'),
          ),
          onChanged: (value) => setState(() => _mode = value!),
          items: [
            for (final mode in WorkBreak.values)
              DropdownMenuItem(
                value: mode,
                child: Text(tr(context, 'attendanceBreak_${mode.name}')),
              ),
          ],
        ),
        if (_mode == WorkBreak.fixed)
          _numberField(context, _break, 'attendanceBreakMinutes'),
        _numberField(context, _late, 'attendanceLateGrace'),
        _numberField(context, _early, 'attendanceEarlyGrace'),
        SwitchListTile(
          value: _overtime,
          title: Text(tr(context, 'attendanceOvertimeCandidate')),
          onChanged: (value) => setState(() => _overtime = value),
        ),
        if (widget.row != null) ...[
          SwitchListTile(
            value: _archived,
            title: Text(tr(context, 'employeeArchived')),
            onChanged: (value) => setState(() => _archived = value),
          ),
          TextField(
            controller: _reason,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: tr(context, 'attendanceReason'),
            ),
          ),
        ],
        if (_error != null) Text(tr(context, _error!)),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(tr(context, 'save')),
        ),
      ],
    ),
  );
}

int _number(TextEditingController value) =>
    value.text.trim().isEmpty ? 0 : int.parse(value.text.trim());

Widget _numberField(
  BuildContext context,
  TextEditingController controller,
  String key,
) => TextField(
  controller: controller,
  keyboardType: TextInputType.number,
  inputFormatters: [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(6),
  ],
  decoration: InputDecoration(labelText: tr(context, key)),
);

class _RequestsScreen extends StatelessWidget {
  const _RequestsScreen({required this.overtime});
  final bool overtime;
  @override
  Widget build(BuildContext context) =>
      ManagementGate(child: _RequestsForm(overtime: overtime));
}

class _RequestsForm extends StatefulWidget {
  const _RequestsForm({required this.overtime});
  final bool overtime;
  @override
  State<_RequestsForm> createState() => _RequestsFormState();
}

class _RequestsFormState extends State<_RequestsForm> {
  final _from = TextEditingController(),
      _to = TextEditingController(),
      _reason = TextEditingController(),
      _amount = TextEditingController(),
      _typeName = TextEditingController(),
      _year = TextEditingController(),
      _typeSearch = TextEditingController(),
      _overtimeStart = TextEditingController(),
      _overtimeEnd = TextEditingController();
  late final AppServices _app;
  EmployeeListRow? _staff;
  AttendanceReportRow? _session;
  String? _type, _error;
  bool _busy = false, _paid = true, _limited = false, _draft = false;
  LeaveCategory _category = LeaveCategory.leave;
  LeavePortion _portion = LeavePortion.full;
  List<Map<String, Object?>> _types = [], _requests = [];
  final _typePages = <String?>[null];
  final _requestPages = <({int priority, String id})?>[null];
  WorkDecision? _requestDecision;
  bool _limitRequestDates = false;

  @override
  void initState() {
    super.initState();
    _app = context.read<AppServices>();
    _run(() async {});
  }

  @override
  void dispose() {
    for (final item in [
      _from,
      _to,
      _reason,
      _amount,
      _typeName,
      _year,
      _typeSearch,
      _overtimeStart,
      _overtimeEnd,
    ]) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {bool more = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (!more) _requestPages.replaceRange(0, _requestPages.length, [null]);
      final day = await _app.attendance.storeDay();
      final types = widget.overtime
          ? <Map<String, Object?>>[]
          : await _app.attendance.leaveTypes(
              after: _typePages.last,
              search: _typeSearch.text,
            );
      final rows = await _app.attendance.requests(
        overtime: widget.overtime,
        employee: _staff?.id,
        after: _requestPages.last,
        decision: _requestDecision,
        from: _limitRequestDates && _from.text.isNotEmpty
            ? CalendarDate(_from.text)
            : null,
        to: _limitRequestDates && _to.text.isNotEmpty
            ? CalendarDate(_to.text)
            : null,
      );
      if (mounted) {
        setState(() {
          if (_from.text.isEmpty) _from.text = day.iso;
          if (_to.text.isEmpty) _to.text = day.iso;
          if (_year.text.isEmpty) _year.text = day.iso.substring(0, 4);
          _types = types;
          _requests = rows;
        });
      }
    } catch (failure) {
      if (mounted) setState(() => _error = safeError(failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _op() => const IdGenerator().next().value;
  Future<void> _create() => _run(() async {
    final employee = _staff?.id;
    if (employee == null) throw const AppError('attendanceChooseEmployee');
    final from = CalendarDate(_from.text);
    if (widget.overtime) {
      WorkInterval? interval;
      if (_session == null &&
          (_overtimeStart.text.isNotEmpty || _overtimeEnd.text.isNotEmpty)) {
        final clock = _app.management.clock;
        final calendar = await _app.attendance.calendarContext();
        final start = _parseWall(_overtimeStart.text),
            end = _parseWall(_overtimeEnd.text);
        interval = (
          start: clock
              .localMinute(from, calendar.zone, start ~/ 60, start % 60)
              .milliseconds,
          end: clock
              .localMinute(
                end < start ? moveWorkDay(from, 1) : from,
                calendar.zone,
                end ~/ 60,
                end % 60,
              )
              .milliseconds,
        );
      }
      await _app.attendance.requestOvertime(
        employee: employee,
        day: from,
        sessionId: _session?.id,
        manualMinutes: _session == null && interval == null
            ? _number(_amount)
            : null,
        manualInterval: interval,
        operation: _op(),
        reason: _reason.text,
      );
    } else {
      if (_type == null) throw const AppError('attendanceInvalidLeave');
      await _app.attendance.requestLeave(
        employee: employee,
        type: _type!,
        start: from,
        end: CalendarDate(_to.text),
        portion: _portion,
        operation: _op(),
        reason: _reason.text,
        draft: _draft,
      );
    }
  });

  Future<void> _decide(Map<String, Object?> row, WorkDecision decision) => _run(
    () async {
      if (widget.overtime) {
        await _app.attendance.decideOvertime(
          row['id'] as String,
          row['revision'] as int,
          decision,
          _op(),
          _reason.text,
          minutes: decision == WorkDecision.approved ? _number(_amount) : null,
        );
      } else {
        await _app.attendance.decideLeave(
          row['id'] as String,
          row['revision'] as int,
          decision,
          _op(),
          _reason.text,
        );
      }
    },
  );

  Future<void> _pickSession() async {
    final employee = _staff?.id;
    if (employee == null) {
      setState(() => _error = 'attendanceChooseEmployee');
      return;
    }
    try {
      final date = CalendarDate(_from.text);
      final rows = await _app.attendance.report(date, date, employee: employee);
      if (!mounted) return;
      final row = await showDialog<AttendanceReportRow>(
        context: context,
        builder: (context) => ProtectedDialog(
          child: SimpleDialog(
            title: Text(tr(context, 'attendanceHistory')),
            children: [
              for (final entry in rows.rows.where(
                (item) =>
                    !item.reversed && item.totals.overtimeCandidate != null,
              ))
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, entry),
                  child: Text(
                    '${entry.name} · ${_duration(entry.totals.overtimeCandidate!)}',
                  ),
                ),
            ],
          ),
        ),
      );
      if (mounted && _app.management.isUnlocked) setState(() => _session = row);
    } catch (failure) {
      if (mounted) setState(() => _error = safeError(failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final limit = DateTime(DateTime.now().year + 5, 12, 31);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(
            context,
            widget.overtime ? 'attendanceOvertime' : 'attendanceLeaveRequests',
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          OutlinedButton(
            onPressed: _busy
                ? null
                : () async {
                    final staff = await pickAttendanceEmployee(context);
                    if (mounted && staff != null) {
                      setState(() {
                        _staff = staff;
                        _session = null;
                      });
                      await _run(() async {});
                    }
                  },
            child: Text(
              _staff?.name ?? tr(context, 'attendanceChooseEmployee'),
            ),
          ),
          EmployeeDateField(
            label: 'attendanceFrom',
            controller: _from,
            enabled: !_busy,
            lastCalendarDate: widget.overtime ? null : limit,
          ),
          if (widget.overtime) ...[
            OutlinedButton(
              onPressed: _busy ? null : _pickSession,
              child: Text(
                _session == null
                    ? tr(context, 'attendanceUseSession')
                    : '${_session!.name} · ${_duration(_session!.totals.overtimeCandidate!)}',
              ),
            ),
            _numberField(context, _amount, 'attendanceMinutes'),
            if (_session == null) ...[
              TextField(
                controller: _overtimeStart,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: tr(context, 'attendanceIntervalStart'),
                ),
              ),
              TextField(
                controller: _overtimeEnd,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: tr(context, 'attendanceIntervalEnd'),
                ),
              ),
            ],
          ] else ...[
            EmployeeDateField(
              label: 'attendanceTo',
              controller: _to,
              enabled: !_busy,
              lastCalendarDate: limit,
            ),
            DropdownButtonFormField<LeavePortion>(
              initialValue: _portion,
              decoration: InputDecoration(
                labelText: tr(context, 'attendanceLeavePortion'),
              ),
              items: [
                for (final part in LeavePortion.values)
                  DropdownMenuItem(
                    value: part,
                    child: Text(tr(context, 'attendancePortion_${part.name}')),
                  ),
              ],
              onChanged: (value) => setState(() => _portion = value!),
            ),
            DropdownButtonFormField<String>(
              key: ValueKey((_type, _typePages.last, _typeSearch.text)),
              initialValue:
                  _types.any((row) => row['id'] == _type && row['active'] == 1)
                  ? _type
                  : null,
              decoration: InputDecoration(
                labelText: tr(context, 'attendanceLeaveType'),
              ),
              items: [
                for (final row in _types.where((row) => row['active'] == 1))
                  DropdownMenuItem(
                    value: row['id'] as String,
                    child: Text(row['label'] as String),
                  ),
              ],
              onChanged: (value) => setState(() => _type = value),
            ),
            TextField(
              controller: _typeSearch,
              enabled: !_busy,
              decoration: InputDecoration(
                labelText: tr(context, 'attendanceFindLeaveType'),
                suffixIcon: IconButton(
                  tooltip: tr(context, 'm53SearchRefresh'),
                  onPressed: _busy
                      ? null
                      : () {
                          _typePages.replaceRange(0, _typePages.length, [null]);
                          _run(() async {});
                        },
                  icon: const Icon(Icons.search),
                ),
              ),
              onSubmitted: (_) {
                _typePages.replaceRange(0, _typePages.length, [null]);
                _run(() async {});
              },
            ),
            _attendancePageControls(
              context,
              back: !_busy && _typePages.length > 1
                  ? () {
                      _typePages.removeLast();
                      _run(() async {}, more: true);
                    }
                  : null,
              next: !_busy && _types.length == 50
                  ? () {
                      _typePages.add(_types.last['id'] as String);
                      _run(() async {}, more: true);
                    }
                  : null,
            ),
            SwitchListTile(
              value: _draft,
              title: Text(tr(context, 'attendanceDecision_draft')),
              onChanged: (value) => setState(() => _draft = value),
            ),
            ExpansionTile(
              title: Text(tr(context, 'attendanceLeavePolicy')),
              children: [
                TextField(
                  controller: _typeName,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: tr(context, 'attendanceLeaveType'),
                  ),
                ),
                DropdownButtonFormField<LeaveCategory>(
                  initialValue: _category,
                  items: [
                    for (final category in LeaveCategory.values)
                      DropdownMenuItem(
                        value: category,
                        child: Text(
                          tr(context, 'attendanceCategory_${category.name}'),
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _category = value!),
                ),
                SwitchListTile(
                  value: _paid,
                  title: Text(tr(context, 'attendanceLeavePaid')),
                  onChanged: (value) => setState(() => _paid = value),
                ),
                SwitchListTile(
                  value: _limited,
                  title: Text(tr(context, 'attendanceQuota')),
                  onChanged: (value) => setState(() => _limited = value),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() async {
                          final id = await _app.attendance.saveLeaveType(
                            label: _typeName.text,
                            category: _category,
                            paid: _paid,
                            limited: _limited,
                          );
                          if (mounted) setState(() => _type = id);
                        }),
                  child: Text(tr(context, 'attendanceSaveType')),
                ),
                _numberField(context, _year, 'attendanceYear'),
                _numberField(context, _amount, 'attendanceHalfDays'),
                OutlinedButton(
                  onPressed: _busy || _type == null || _staff == null
                      ? null
                      : () => _run(
                          () => _app.attendance.setLeaveQuota(
                            _staff!.id,
                            _type!,
                            _number(_year),
                            _number(_amount),
                            _reason.text,
                          ),
                        ),
                  child: Text(tr(context, 'attendanceQuota')),
                ),
              ],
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
          FilledButton(
            onPressed: _busy ? null : _create,
            child: Text(tr(context, 'attendanceRequest')),
          ),
          DropdownButtonFormField<WorkDecision?>(
            initialValue: _requestDecision,
            decoration: InputDecoration(
              labelText: tr(context, 'attendanceStateLabel'),
            ),
            items: [
              DropdownMenuItem(
                value: null,
                child: Text(tr(context, 'attendanceAllStates')),
              ),
              for (final state in WorkDecision.values)
                DropdownMenuItem(
                  value: state,
                  child: Text(tr(context, 'attendanceDecision_${state.name}')),
                ),
            ],
            onChanged: _busy
                ? null
                : (state) {
                    setState(() => _requestDecision = state);
                    _run(() async {});
                  },
          ),
          SwitchListTile(
            value: _limitRequestDates,
            title: Text(tr(context, 'attendanceFilterRequests')),
            onChanged: _busy
                ? null
                : (value) {
                    setState(() => _limitRequestDates = value);
                    _run(() async {});
                  },
          ),
          if (widget.overtime && _limitRequestDates)
            EmployeeDateField(
              label: 'attendanceTo',
              controller: _to,
              enabled: !_busy,
              clearable: true,
            ),
          OutlinedButton(
            onPressed: _busy ? null : () => _run(() async {}),
            child: Text(tr(context, 'm53SearchRefresh')),
          ),
          _attendancePageControls(
            context,
            back: !_busy && _requestPages.length > 1
                ? () {
                    _requestPages.removeLast();
                    _run(() async {}, more: true);
                  }
                : null,
            next: !_busy && _requests.length == 50
                ? () {
                    final last = _requests.last;
                    _requestPages.add((
                      priority: last['priority'] as int,
                      id: last['id'] as String,
                    ));
                    _run(() async {}, more: true);
                  }
                : null,
          ),
          if (!_busy && _requests.isEmpty)
            Text(tr(context, 'attendanceNoData')),
          for (final request in _requests)
            ExpansionTile(
              title: Text(
                [
                  if (widget.overtime)
                    request['work_day'] as String
                  else
                    '${request['start_day']} · ${request['end_day']}',
                  tr(context, 'attendanceDecision_${request['state']}'),
                ].join(' · '),
              ),
              subtitle: Text(request['reason'] as String),
              children: [
                if (widget.overtime)
                  ListTile(
                    title: Text(
                      '${tr(context, 'attendanceOvertimeCandidate')} ${_duration(request['candidate_ms'] as int)}',
                    ),
                    subtitle: request['approved_minutes'] == null
                        ? null
                        : Text(
                            '${tr(context, 'attendanceOvertimeApproved')} ${request['approved_minutes']}',
                          ),
                  ),
                for (final decision in WorkDecision.values.where(
                  (next) => validWorkDecision(
                    WorkDecision.values.byName(request['state'] as String),
                    next,
                  ),
                ))
                  TextButton(
                    onPressed: _busy ? null : () => _decide(request, decision),
                    child: Text(
                      tr(context, 'attendanceDecision_${decision.name}'),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
