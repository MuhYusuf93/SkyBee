import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/presentation/load_failure.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/protected_dialog.dart';
import '../domain/employee.dart';
import 'employee_date_field.dart';
import 'employee_directory_screen.dart';
import 'employee_form_screen.dart';

class EmployeeDetailScreen extends StatelessWidget {
  const EmployeeDetailScreen({super.key, required this.employeeId});
  final String employeeId;

  @override
  Widget build(BuildContext context) =>
      ManagementGate(child: _Detail(employeeId));
}

class _Detail extends StatefulWidget {
  const _Detail(this.employeeId);
  final String employeeId;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  late Future<Employee> _profile;
  late final StreamSubscription<Object> _replacements;
  late final StreamSubscription<int> _sessions;
  int _historyReset = 0;
  bool _changing = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppServices>();
    _profile = app.employees.detail(widget.employeeId);
    _replacements = app.database.replacements.listen((_) => _reload());
    _sessions = app.management.sessionChanges.listen((_) => _reload());
  }

  void _reload() => setState(() {
    _profile = context.read<AppServices>().employees.detail(widget.employeeId);
    _historyReset++;
  });

  @override
  void dispose() {
    unawaited(_replacements.cancel());
    unawaited(_sessions.cancel());
    super.dispose();
  }

  Future<void> _edit(Employee employee) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => EmployeeFormScreen(employee: employee)),
    );
    if (mounted) _reload();
  }

  Future<void> _change(
    Employee employee,
    String label, {
    EmploymentStatus? status,
    bool archived = false,
    bool date = false,
    bool? linked,
  }) async {
    if (_changing) return;
    final app = context.read<AppServices>();
    final generation = app.database.generation;
    setState(() => _changing = true);
    try {
      final review = await app.employees.accessReview(employee.id);
      final defaultDate = date
          ? status == EmploymentStatus.ended && employee.endsOn != null
                ? employee.endsOn
                : await app.employees.today()
          : null;
      if (!mounted) return;
      final confirmAccess =
          review.ownerLinked &&
          status != null &&
          status != EmploymentStatus.active;
      final changed = await showManagedDialog<bool>(
        context: context,
        builder: (_) => _ChangeDialog(
          label: label,
          date: defaultDate,
          review: confirmAccess ? review : null,
          linkAction: linked != null,
          apply: (reason, day) async {
            if (app.database.generation != generation) {
              throw const AppError('employeeChanged');
            }
            if (linked != null) {
              await app.employees.setOwnerLink(
                employee.id,
                employee.revision,
                linked: linked,
                reason: reason,
              );
            } else {
              await app.employees.lifecycle(
                employee.id,
                employee.revision,
                status: status!,
                reason: reason,
                date: day,
                archive: archived,
                acknowledgeAccess: confirmAccess,
              );
            }
          },
        ),
      );
      if (mounted && changed == true) {
        _reload();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr(context, 'employeeSaved'))));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr(context, safeError(error)))));
      }
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Widget _action(String label, VoidCallback action) => OutlinedButton(
    onPressed: _changing ? null : action,
    child: Text(tr(context, label)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'employeeDetail'))),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: FutureBuilder<Employee>(
            future: _profile,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text(tr(context, safeError(snapshot.error!))),
                );
              }
              final employee = snapshot.data!;
              final state = employee.status;
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    employee.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  _EmployeeFacts(employee),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _action('employeeEdit', () => _edit(employee)),
                      if (employee.archived)
                        _action(
                          'employeeUnarchive',
                          () => _change(
                            employee,
                            'employeeUnarchive',
                            status: state,
                          ),
                        )
                      else ...[
                        if (state == EmploymentStatus.active)
                          _action(
                            'employeeDeactivate',
                            () => _change(
                              employee,
                              'employeeDeactivate',
                              status: EmploymentStatus.inactive,
                            ),
                          ),
                        if (state == EmploymentStatus.inactive)
                          _action(
                            'employeeReactivate',
                            () => _change(
                              employee,
                              'employeeReactivate',
                              status: EmploymentStatus.active,
                            ),
                          ),
                        if (state != EmploymentStatus.ended)
                          _action(
                            'employeeEnd',
                            () => _change(
                              employee,
                              'employeeEnd',
                              status: EmploymentStatus.ended,
                              date: true,
                            ),
                          ),
                        if (state != EmploymentStatus.active)
                          _action(
                            'employeeArchive',
                            () => _change(
                              employee,
                              'employeeArchive',
                              status: state,
                              archived: true,
                            ),
                          ),
                      ],
                      if (state == EmploymentStatus.ended)
                        _action(
                          'employeeCorrectEnd',
                          () => _change(
                            employee,
                            'employeeCorrectEnd',
                            status: EmploymentStatus.ended,
                            archived: employee.archived,
                            date: true,
                          ),
                        ),
                      if (state == EmploymentStatus.ended)
                        _action(
                          'employeeRehire',
                          () => _change(
                            employee,
                            'employeeRehire',
                            status: EmploymentStatus.active,
                            date: true,
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 32),
                  Text(
                    tr(context, 'employeeAccount'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    tr(
                      context,
                      employee.ownerLinked
                          ? 'employeeOwnerLinked'
                          : 'employeeNoAccount',
                    ),
                  ),
                  Text(tr(context, 'employeeAccountHelp')),
                  if (state == EmploymentStatus.active && !employee.archived)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _action(
                        employee.ownerLinked
                            ? 'employeeUnlink'
                            : 'employeeLink',
                        () => _change(
                          employee,
                          employee.ownerLinked
                              ? 'employeeUnlink'
                              : 'employeeLink',
                          linked: !employee.ownerLinked,
                        ),
                      ),
                    ),
                  const Divider(height: 32),
                  Text(
                    tr(context, 'employeeHistory'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  _Timeline(
                    key: ValueKey(_historyReset),
                    employeeId: employee.id,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _EmployeeFacts extends StatelessWidget {
  const _EmployeeFacts(this.employee);
  final Employee employee;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('${tr(context, 'employeeCode')} · ${employee.code}'),
      Text(tr(context, employeeStatusLabel(employee.status))),
      if (employee.archived) Text(tr(context, 'employeeArchived')),
      if (employee.job case final job?)
        Text('${tr(context, 'employeeJob')} · $job'),
      if (employee.type case final type?)
        Text(tr(context, employeeTypeLabel(type))),
      Text(
        '${tr(context, 'employeeStartDate')} · ${EmployeeDateField.display(context, employee.startsOn)}',
      ),
      if (employee.endsOn case final end?)
        Text(
          '${tr(context, 'employeeEndDate')} · ${EmployeeDateField.display(context, end)}',
        ),
      if (employee.phone case final phone?)
        Text('${tr(context, 'employeePhone')} · $phone'),
      if (employee.notes case final notes?)
        Text('${tr(context, 'employeeNotes')} · $notes'),
    ],
  );
}

class _Timeline extends StatefulWidget {
  const _Timeline({super.key, required this.employeeId});
  final String employeeId;

  @override
  State<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends State<_Timeline> {
  final List<EmployeeRevision> _entries = [];
  int? _next;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = await context.read<AppServices>().employees.history(
        widget.employeeId,
        before: _next,
      );
      if (!mounted) return;
      setState(() {
        _entries.addAll(page.rows);
        _next = page.next;
      });
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _actionLabel(EmployeeRevision entry) {
    final previous = entry.previous;
    if (previous != null && previous.period == entry.snapshot.period) {
      if (previous.startsOn != entry.snapshot.startsOn) {
        return 'employeeHistoryStartCorrection';
      }
      if (previous.endsOn != null && entry.snapshot.endsOn != previous.endsOn) {
        return 'employeeCorrectEnd';
      }
    }
    return switch (entry.action) {
      EmployeeAction.created => 'employeeHistoryCreated',
      EmployeeAction.edited => 'employeeEdit',
      EmployeeAction.status => 'employeeHistoryStatus',
      EmployeeAction.archive => 'employeeHistoryArchive',
      EmployeeAction.rehire => 'employeeRehire',
      EmployeeAction.link => 'employeeLink',
      EmployeeAction.unlink => 'employeeUnlink',
    };
  }

  Widget _dateChange(String label, String previous, String current) => Text(
    '${tr(context, label)} · ${EmployeeDateField.display(context, previous)} → ${EmployeeDateField.display(context, current)}',
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final entry in _entries)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(
            '${entry.snapshot.revision} · ${tr(context, _actionLabel(entry))}',
          ),
          subtitle: Text(
            '${tr(context, 'employeeEffectiveDate')} · ${EmployeeDateField.display(context, entry.snapshot.effectiveOn)}',
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          expandedAlignment: Alignment.centerLeft,
          children: [
            Text(entry.snapshot.name),
            _EmployeeFacts(entry.snapshot),
            if (entry.previous case final previous?
                when previous.period == entry.snapshot.period) ...[
              if (previous.startsOn != entry.snapshot.startsOn)
                _dateChange(
                  'employeeStartDate',
                  previous.startsOn,
                  entry.snapshot.startsOn,
                ),
              if (previous.endsOn != null &&
                  entry.snapshot.endsOn != null &&
                  previous.endsOn != entry.snapshot.endsOn)
                _dateChange(
                  'employeeEndDate',
                  previous.endsOn!,
                  entry.snapshot.endsOn!,
                ),
            ],
            Text(
              tr(
                context,
                entry.snapshot.ownerLinked
                    ? 'employeeOwnerLinked'
                    : 'employeeNoAccount',
              ),
            ),
            Text(
              '${tr(context, 'employeeRecordedAt')} · ${DateTime.fromMillisecondsSinceEpoch(entry.recordedAt, isUtc: true).toIso8601String()}',
            ),
            Text(
              '${tr(context, 'employeeRecordedBy')} · ${tr(context, entry.actor)}',
            ),
            if (entry.reason case final reason?)
              Text('${tr(context, 'employeeReason')} · $reason'),
            const SizedBox(height: 12),
          ],
        ),
      if (_busy)
        LinearProgressIndicator(semanticsLabel: tr(context, 'loading')),
      if (_error case final error?)
        LoadFailure(message: tr(context, error), onAction: _busy ? null : _load)
      else if (_next != null && !_busy)
        TextButton(onPressed: _load, child: Text(tr(context, 'employeeMore'))),
    ],
  );
}

class _ChangeDialog extends StatefulWidget {
  const _ChangeDialog({
    required this.label,
    required this.date,
    required this.review,
    required this.linkAction,
    required this.apply,
  });
  final String label;
  final String? date;
  final EmployeeAccessReview? review;
  final bool linkAction;
  final Future<void> Function(String reason, String? day) apply;

  @override
  State<_ChangeDialog> createState() => _ChangeDialogState();
}

class _ChangeDialogState extends State<_ChangeDialog> {
  final _reason = TextEditingController();
  late final _day = TextEditingController(text: widget.date);
  bool _busy = false, _confirmed = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    _day.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.apply(_reason.text, widget.date == null ? null : _day.text);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ProtectedDialog(
    child: PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(tr(context, widget.label)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.linkAction) Text(tr(context, 'employeeAccountHelp')),
              if (widget.review case final review?) ...[
                Text(tr(context, 'employeeAccessWarning')),
                if (review.drawerOpen)
                  Text(tr(context, 'employeeDrawerWarning')),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr(context, 'employeeKeepOwnerAccess')),
                  value: _confirmed,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _confirmed = value ?? false),
                ),
              ],
              if (widget.date != null) ...[
                EmployeeDateField(
                  label: widget.label == 'employeeRehire'
                      ? 'employeeStartDate'
                      : 'employeeEndDate',
                  controller: _day,
                  enabled: !_busy,
                ),
                if (widget.label == 'employeeCorrectEnd')
                  Text(tr(context, 'employeeDateCorrectionHelp')),
              ],
              TextField(
                controller: _reason,
                enabled: !_busy,
                maxLength: 500,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: tr(context, 'employeeReason'),
                ),
              ),
              if (_error case final error?)
                Text(
                  tr(context, error),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: _busy || widget.review != null && !_confirmed
                ? null
                : _submit,
            child: Text(tr(context, 'save')),
          ),
        ],
      ),
    ),
  );
}
