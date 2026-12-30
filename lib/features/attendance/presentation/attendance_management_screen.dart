import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/platform/browser_tools.dart';
import '../../../l10n/localization.dart';
import '../../employees/domain/employee.dart';
import '../../employees/presentation/employee_date_field.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../../reports/application/report_destination_service.dart';
import '../../reports/application/report_export_service.dart';
import '../application/attendance_export.dart';
import '../application/attendance_service.dart';
import '../domain/work_attendance.dart';
import 'attendance_quick_screen.dart';
import 'attendance_settings_screen.dart';

part 'attendance_owner_forms.dart';
part 'attendance_plan_screens.dart';

class AttendanceManagementScreen extends StatelessWidget {
  const AttendanceManagementScreen({
    super.key,
    this.history = false,
    this.initialDay,
    this.initialEmployee,
  });
  final bool history;
  final CalendarDate? initialDay;
  final ({String id, String name})? initialEmployee;
  @override
  Widget build(BuildContext context) => ManagementGate(
    child: _AttendanceManagement(
      history: history,
      initialDay: initialDay,
      initialEmployee: initialEmployee,
    ),
  );
}

class _AttendanceManagement extends StatefulWidget {
  const _AttendanceManagement({
    required this.history,
    required this.initialDay,
    required this.initialEmployee,
  });
  final bool history;
  final CalendarDate? initialDay;
  final ({String id, String name})? initialEmployee;
  @override
  State<_AttendanceManagement> createState() => _AttendanceManagementState();
}

class _AttendanceManagementState extends State<_AttendanceManagement> {
  final from = TextEditingController(), to = TextEditingController();
  late final AppServices app;
  AttendanceConfiguration? policy;
  String? zone, error;
  ({String id, String name})? employee;
  EmployeeCursor? nextDay;
  AttendanceCursor? nextReport;
  List<AttendanceDayRow> people = [];
  List<AttendanceReportRow> sessions = [];
  bool report = false, loading = false, requested = false;

  @override
  void initState() {
    super.initState();
    app = context.read<AppServices>();
    report = widget.history;
    if (widget.initialDay case final day?) {
      from.text = to.text = day.iso;
    }
    employee = widget.initialEmployee;
    _load();
  }

  @override
  void dispose() {
    from.dispose();
    to.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final context = await app.attendance.calendarContext();
      final config = await app.attendance.configuration();
      if (!mounted) return;
      if (from.text.isEmpty) from.text = context.day.iso;
      if (to.text.isEmpty) to.text = context.day.iso;
      final day = CalendarDate(from.text);
      if (report) {
        final page = await app.attendance.report(
          day,
          CalendarDate(to.text),
          employee: employee?.id,
          after: append ? nextReport : null,
        );
        if (!mounted) return;
        setState(() {
          sessions = [if (append) ...sessions, ...page.rows];
          nextReport = page.next;
        });
      } else {
        final page = await app.attendance.dayOverview(
          day,
          employeeId: employee?.id,
          after: append ? nextDay : null,
        );
        if (!mounted) return;
        setState(() {
          people = [if (append) ...people, ...page.rows];
          nextDay = page.next;
        });
      }
      if (mounted) {
        setState(() {
          zone = context.zone;
          policy = config;
          requested = true;
        });
      }
    } catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => screen));
    if (mounted) await _load();
  }

  Future<void> _employee() async {
    final person = await pickAttendanceEmployee(context);
    if (person != null && mounted) {
      setState(() => employee = (id: person.id, name: person.name));
      await _load();
    }
  }

  Future<void> _export(bool pdf) async {
    if (loading) return;
    final language = Localizations.localeOf(context).languageCode;
    final owner = app.management.generation;
    final generation = app.database.generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final first = CalendarDate(from.text), last = CalendarDate(to.text);
      final all = await app.attendance.reportWithAdministration(
        first,
        last,
        employee: employee?.id,
        limit: pdf ? 2000 : 15000,
        includeDays: true,
      );
      final bytes = await attendanceExport(
        all.sessions,
        first,
        last,
        language: language,
        pdf: pdf,
        administrative: all.administrative,
        days: all.days,
      );
      if (!mounted) return;
      await _saveAttendanceFile(
        app,
        'skybee-attendance-${first.iso}-${last.iso}',
        bytes,
        pdf ? 'pdf' : 'xlsx',
        owner,
        generation,
      );
    } catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _summary() async {
    if (loading) return;
    final grant = app.management.generation;
    final database = app.database.generation;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final first = CalendarDate(from.text), last = CalendarDate(to.text);
      final result = await app.attendance.reportWithAdministration(
        first,
        last,
        employee: employee?.id,
        limit: 15000,
        includeDays: true,
      );
      if (!mounted ||
          grant != app.management.generation ||
          database != app.database.generation) {
        return;
      }
      final totals = attendanceAggregate(result.sessions);
      final approved = <String, int>{};
      final days = <String, num>{};
      for (final item in result.administrative.where(
        (item) => item.decision == WorkDecision.approved,
      )) {
        approved.update(item.kind, (count) => count + 1, ifAbsent: () => 1);
        final covered = attendanceLeaveDays(item, first, last);
        if (covered != null) {
          days.update(
            item.kind,
            (count) => count + covered,
            ifAbsent: () => covered,
          );
        }
      }
      await showManagedDialog<void>(
        context: context,
        builder: (context) => ProtectedDialog(
          child: AlertDialog(
            title: Text(tr(context, 'attendanceTotal')),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (key, value) in [
                    ('attendancePresence', _duration(totals.presence)),
                    ('attendanceBreaks', _duration(totals.breaks)),
                    ('attendanceNet', _duration(totals.net)),
                    ('attendancePresent', '${totals.present}'),
                    ('attendanceLate', '${totals.late}'),
                    ('attendanceIncomplete', '${totals.incomplete}'),
                    ('attendanceOwnerReview', '${totals.review}'),
                    (
                      'attendanceScheduledDays',
                      '${result.days.where((row) => row.shifts.isNotEmpty).length}',
                    ),
                    for (final status in [
                      'attendanceAbsent',
                      'attendancePartialAbsent',
                      'attendanceNotYet',
                      'attendanceLegacyPolicy',
                    ])
                      (
                        status,
                        '${result.days.where((row) => row.statuses.contains(status)).length}',
                      ),
                  ])
                    ListTile(
                      dense: true,
                      title: Text(tr(context, key)),
                      trailing: Text(value),
                    ),
                  if (approved.isNotEmpty)
                    Text(tr(context, 'attendanceAdministration')),
                  for (final entry in approved.entries)
                    ListTile(
                      dense: true,
                      title: Text(
                        tr(
                          context,
                          entry.key == 'overtime'
                              ? 'attendanceOvertime'
                              : 'attendanceCategory_${entry.key}',
                        ),
                      ),
                      trailing: Text(
                        [
                          '${entry.value} ${tr(context, 'attendanceApprovedRequests')}',
                          if (days[entry.key] case final covered?)
                            '$covered ${tr(context, 'attendanceLeaveDays')}',
                        ].join(' · '),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr(context, 'close')),
              ),
            ],
          ),
        ),
      );
    } catch (failure) {
      if (mounted) setState(() => error = safeError(failure));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final flags = policy?.flags ?? 0;
    final now = DateTime.now();
    final limit = DateTime(now.year + 5, 12, 31);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr(context, report ? 'attendanceHistory' : 'attendanceToday'),
        ),
        actions: [
          IconButton(
            tooltip: tr(context, 'attendanceSettings'),
            onPressed: () => _open(const AttendanceSettingsScreen()),
            icon: const Icon(Icons.settings_outlined),
          ),
          if (flags & AttendanceFlags.attendance != 0)
            const AttendanceShortcut(compact: true, owner: true),
          PopupMenuButton<String>(
            onSelected: (choice) async {
              if (choice == 'history' || choice == 'today') {
                setState(() => report = choice == 'history');
                await _load();
                return;
              }
              await _open(switch (choice) {
                'schedules' => const _WorkPlansScreen(),
                'leaves' => const _RequestsScreen(overtime: false),
                'overtime' => const _RequestsScreen(overtime: true),
                'manual' => const _AttendanceManualScreen(),
                _ => const _AttendanceCredentialScreen(),
              });
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: report ? 'today' : 'history',
                child: Text(
                  tr(context, report ? 'attendanceToday' : 'attendanceHistory'),
                ),
              ),
              if (flags & AttendanceFlags.schedule != 0)
                PopupMenuItem(
                  value: 'schedules',
                  child: Text(tr(context, 'attendanceSchedules')),
                ),
              if (flags & AttendanceFlags.attendance != 0) ...[
                PopupMenuItem(
                  value: 'credential',
                  child: Text(tr(context, 'attendanceCredentials')),
                ),
                PopupMenuItem(
                  value: 'manual',
                  child: Text(tr(context, 'attendanceManual')),
                ),
              ],
              if (flags & AttendanceFlags.leave != 0)
                PopupMenuItem(
                  value: 'leaves',
                  child: Text(tr(context, 'attendanceLeaveRequests')),
                ),
              if (flags & AttendanceFlags.overtime != 0)
                PopupMenuItem(
                  value: 'overtime',
                  child: Text(tr(context, 'attendanceOvertime')),
                ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmployeeDateField(
            label: 'attendanceFrom',
            controller: from,
            enabled: !loading,
            lastCalendarDate: limit,
          ),
          if (report)
            EmployeeDateField(
              label: 'attendanceTo',
              controller: to,
              enabled: !loading,
              lastCalendarDate: limit,
            ),
          ListTile(
            title: Text(
              employee?.name ?? tr(context, 'attendanceAllEmployees'),
            ),
            onTap: loading ? null : _employee,
            trailing: employee == null
                ? null
                : IconButton(
                    tooltip: tr(context, 'clearSelection'),
                    onPressed: loading
                        ? null
                        : () {
                            setState(() => employee = null);
                            _load();
                          },
                    icon: const Icon(Icons.close),
                  ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton(
                onPressed: loading ? null : _load,
                child: Text(tr(context, 'm53SearchRefresh')),
              ),
              if (report) ...[
                OutlinedButton(
                  onPressed: loading ? null : _summary,
                  child: Text(tr(context, 'attendanceTotal')),
                ),
                OutlinedButton(
                  onPressed: loading ? null : () => _export(true),
                  child: const Text('PDF'),
                ),
                OutlinedButton(
                  onPressed: loading ? null : () => _export(false),
                  child: const Text('Excel'),
                ),
              ],
            ],
          ),
          if (loading) const LinearProgressIndicator(),
          if (error != null) Text(tr(context, error!)),
          if (requested && (report ? sessions.isEmpty : people.isEmpty))
            Text(tr(context, 'attendanceNoData')),
          if (report)
            for (final row in sessions)
              ListTile(
                title: Text('${row.name} · ${row.day.iso}'),
                subtitle: Text(
                  [
                    tr(
                      context,
                      row.reversed
                          ? 'attendanceState_reversed'
                          : 'attendanceState_${row.totals.state.name}',
                    ),
                    if (row.totals.net != null)
                      '${tr(context, 'attendanceNet')} ${_duration(row.totals.net!)}',
                    if (row.conflict ||
                        row.totals.anomaly ||
                        row.approvalNeedsReview)
                      tr(context, 'attendanceOwnerReview'),
                  ].join(' · '),
                ),
                onTap: () => _open(_AttendanceManualScreen(session: row)),
              )
          else
            for (final row in people)
              ListTile(
                title: Text([row.name, ?row.job].join(' · ')),
                subtitle: Text(
                  [
                    ...row.statuses.map((status) => tr(context, status)),
                    ...row.shifts.map((shift) => shift.shift.label),
                    if (row.first != null && zone != null)
                      '${tr(context, 'attendanceFirstEvent')} ${app.management.clock.displayTime(row.first!, zone!)}',
                    if (row.last != null &&
                        row.last != row.first &&
                        zone != null)
                      '${tr(context, 'attendanceLastEvent')} ${app.management.clock.displayTime(row.last!, zone!)}',
                  ].join(' · '),
                ),
              ),
          if (report ? nextReport != null : nextDay != null)
            OutlinedButton(
              onPressed: loading ? null : () => _load(append: true),
              child: Text(tr(context, 'attendanceMore')),
            ),
        ],
      ),
    );
  }
}

String _duration(int milliseconds) =>
    '${milliseconds ~/ 3600000}:${(milliseconds ~/ 60000 % 60).toString().padLeft(2, '0')}';

Future<EmployeeListRow?> pickAttendanceEmployee(BuildContext context) =>
    Navigator.of(context).push<EmployeeListRow>(
      MaterialPageRoute(
        builder: (_) =>
            const ManagementGate(child: _AttendanceEmployeePicker()),
      ),
    );

class _AttendanceEmployeePicker extends StatefulWidget {
  const _AttendanceEmployeePicker();
  @override
  State<_AttendanceEmployeePicker> createState() =>
      _AttendanceEmployeePickerState();
}

class _AttendanceEmployeePickerState extends State<_AttendanceEmployeePicker> {
  final _search = TextEditingController();
  final _items = <EmployeeListRow>[];
  EmployeeCursor? _next;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context.read<AppServices>().employees.list(
        filter: EmployeeFilter.all,
        search: _search.text,
        after: append ? _next : null,
      );
      if (mounted) {
        setState(() {
          if (!append) _items.clear();
          _items.addAll(page.rows);
          _next = page.next;
        });
      }
    } catch (failure) {
      if (mounted) setState(() => _error = safeError(failure));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'employeeManagement'))),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: tr(context, 'employeeSearch'),
              suffixIcon: IconButton(
                onPressed: _load,
                icon: const Icon(Icons.search),
              ),
            ),
            onSubmitted: (_) => _load(),
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(tr(context, _error!)),
        Expanded(
          child: ListView(
            children: [
              for (final person in _items)
                ListTile(
                  title: Text(person.name),
                  subtitle: Text(person.code),
                  onTap: () => Navigator.pop(context, person),
                ),
              if (_next != null)
                TextButton(
                  onPressed: _loading ? null : () => _load(append: true),
                  child: Text(tr(context, 'attendanceMore')),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<void> _saveAttendanceFile(
  AppServices app,
  String name,
  Uint8List bytes,
  String extension,
  int grant,
  int generation,
) async {
  final mime = switch (extension) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    _ => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  };
  await app.management.authorizeCurrent();
  if (app.management.generation != grant ||
      app.database.generation != generation) {
    throw const AppError('attendanceChanged');
  }
  if (kIsWeb) {
    downloadBrowserFile('$name.$extension', mime, bytes);
    return;
  }
  final destination = ReportDestinationService(
    app.management,
    platform: app.backupPlatform,
  );
  final privateRoot = File(app.database.databasePath).parent;
  final directory = await privateRoot.createTemp('m51_report_attendance_');
  try {
    final file = await File(
      '${directory.path}/$name.$extension',
    ).writeAsBytes(bytes, flush: true);
    final token = await destination.choose(
      xlsx: extension == 'xlsx',
      filename: '$name.$extension',
      mime: mime,
    );
    if (token != null) {
      await destination.write(
        token,
        ReportArtifact(
          directory,
          file,
          accessGeneration: grant,
          databaseGeneration: generation,
        ),
      );
    }
  } finally {
    await directory.delete(recursive: true);
  }
}
