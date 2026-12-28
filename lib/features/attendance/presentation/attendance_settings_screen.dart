import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../application/attendance_service.dart';
import '../domain/work_attendance.dart';
import 'attendance_management_screen.dart';

class AttendanceSettingsScreen extends StatelessWidget {
  const AttendanceSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ManagementGate(child: _AttendanceSettings());
}

class _AttendanceSettings extends StatefulWidget {
  const _AttendanceSettings();
  @override
  State<_AttendanceSettings> createState() => _AttendanceSettingsState();
}

class _AttendanceSettingsState extends State<_AttendanceSettings> {
  late final AttendanceService service;
  AttendanceConfiguration? baseline;
  var flags = 0, cashierFlags = 0;
  var mode = WorkMode.free;
  var cardPin = true, busy = true, employeeEnabled = false;
  String? error;

  @override
  void initState() {
    super.initState();
    service = context.read<AppServices>().attendance;
    _load();
  }

  Future<void> _load() async {
    try {
      final app = context.read<AppServices>();
      final employees = await app.employees.enabled();
      final policy = await service.configuration();
      if (!mounted) return;
      setState(() {
        baseline = policy;
        flags = policy.flags;
        mode = policy.mode;
        cardPin = policy.cardPin;
        cashierFlags = policy.cashierFlags;
        employeeEnabled = employees;
        busy = false;
      });
    } catch (failure) {
      if (mounted) {
        setState(() {
          error = safeError(failure);
          busy = false;
        });
      }
    }
  }

  Future<void> _save() async {
    final expected = baseline;
    if (busy || expected == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await service.configure(
        expected,
        flags: flags,
        mode: mode,
        cardPin: cardPin,
        cashierFlags: cashierFlags,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (failure) {
      if (mounted) {
        setState(() {
          error = safeError(failure);
          busy = false;
        });
      }
    }
  }

  void _changeFlag(int flag, bool on) => setState(() {
    if (on) {
      flags |= flag;
      if (flag == AttendanceFlags.shift) flags |= AttendanceFlags.schedule;
    } else {
      flags &= ~flag;
      if (flag == AttendanceFlags.schedule) flags &= ~AttendanceFlags.shift;
      if (flags & AttendanceFlags.schedule == 0) mode = WorkMode.free;
      if (flags & AttendanceFlags.shift == 0 && mode == WorkMode.shift) {
        mode = WorkMode.fixed;
      }
    }
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'attendanceSettings'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (error != null) Text(tr(context, error!)),
        if (busy) const LinearProgressIndicator(),
        if (baseline != null && !employeeEnabled)
          Text(tr(context, 'attendanceEmployeeRequired')),
        if (baseline != null)
          OutlinedButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => const AttendanceManagementScreen(history: true),
              ),
            ),
            child: Text(tr(context, 'attendanceHistory')),
          ),
        if (baseline != null && employeeEnabled) ...[
          for (final (bit, key) in [
            (AttendanceFlags.attendance, 'attendanceTitle'),
            (AttendanceFlags.schedule, 'attendanceSchedules'),
            (AttendanceFlags.shift, 'attendanceShifts'),
            (AttendanceFlags.breaks, 'attendanceBreaks'),
            (AttendanceFlags.leave, 'attendanceLeaveRequests'),
            (AttendanceFlags.overtime, 'attendanceOvertime'),
          ])
            SwitchListTile(
              title: Text(tr(context, key)),
              value: flags & bit != 0,
              onChanged: busy ? null : (value) => _changeFlag(bit, value),
            ),
          DropdownButtonFormField<WorkMode>(
            key: ValueKey(mode),
            initialValue: mode,
            decoration: InputDecoration(
              labelText: tr(context, 'attendanceMode'),
            ),
            items: [
              for (final item in WorkMode.values)
                if (item == WorkMode.free ||
                    item == WorkMode.fixed &&
                        flags & AttendanceFlags.schedule != 0 ||
                    item == WorkMode.shift &&
                        flags & AttendanceFlags.shift != 0)
                  DropdownMenuItem(
                    value: item,
                    child: Text(tr(context, 'attendanceMode_${item.name}')),
                  ),
            ],
            onChanged: busy ? null : (value) => setState(() => mode = value!),
          ),
          if (flags & AttendanceFlags.attendance != 0) ...[
            SwitchListTile(
              title: Text(tr(context, 'attendanceCardPin')),
              subtitle: Text(tr(context, 'attendanceCardHelp')),
              value: cardPin,
              onChanged: busy
                  ? null
                  : (value) => setState(() => cardPin = value),
            ),
            for (final (bit, key) in [
              (AttendanceService.cashierShortcut, 'attendanceCashierShortcut'),
              (AttendanceService.cashierWarning, 'attendanceCashierWarning'),
              (AttendanceService.cashierRequired, 'attendanceCashierRequired'),
            ])
              SwitchListTile(
                title: Text(tr(context, key)),
                value: cashierFlags & bit != 0,
                onChanged: busy
                    ? null
                    : (value) => setState(
                        () => cashierFlags = value
                            ? cashierFlags | bit
                            : cashierFlags & ~bit,
                      ),
              ),
            Text(tr(context, 'attendanceSharedRole')),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Text(tr(context, 'save')),
          ),
        ],
      ],
    ),
  );
}
