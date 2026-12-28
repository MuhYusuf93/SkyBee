import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/management_gate.dart';
import '../domain/employee.dart';
import 'employee_directory_screen.dart';
import 'employee_date_field.dart';

class EmployeeFormScreen extends StatelessWidget {
  const EmployeeFormScreen({super.key, this.employee});
  final Employee? employee;

  @override
  Widget build(BuildContext context) =>
      ManagementGate(child: _EmployeeForm(employee));
}

class _EmployeeForm extends StatefulWidget {
  const _EmployeeForm(this.employee);
  final Employee? employee;

  @override
  State<_EmployeeForm> createState() => _EmployeeFormState();
}

class _EmployeeFormState extends State<_EmployeeForm> {
  final _form = GlobalKey<FormState>();
  final _operation = const IdGenerator().next();
  late final _name = TextEditingController(text: widget.employee?.name);
  late final _code = TextEditingController(text: widget.employee?.code);
  late final _phone = TextEditingController(text: widget.employee?.phone);
  late final _job = TextEditingController(text: widget.employee?.job);
  late final _notes = TextEditingController(text: widget.employee?.notes);
  late final _start = TextEditingController(text: widget.employee?.startsOn);
  final _effective = TextEditingController();
  final _reason = TextEditingController();
  EmploymentType? _type;
  late final int _generation;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _type = widget.employee?.type;
    final app = context.read<AppServices>();
    _generation = app.database.generation;
    if (widget.employee == null) _defaultStart(app);
  }

  Future<void> _defaultStart(AppServices app) async {
    try {
      final day = await app.employees.today();
      if (mounted && _start.text.isEmpty) _start.text = day;
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _code,
      _phone,
      _job,
      _notes,
      _start,
      _effective,
      _reason,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final app = context.read<AppServices>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (app.database.generation != _generation) {
        throw const AppError('employeeChanged');
      }
      final input = EmployeeInput(
        name: _name.text,
        code: _code.text,
        phone: _phone.text,
        job: _job.text,
        notes: _notes.text,
        type: _type,
        startsOn: _start.text.trim(),
        effectiveOn: _effective.text.trim(),
        reason: _reason.text,
      );
      if (widget.employee case final employee?) {
        await app.employees.edit(employee.id, employee.revision, input);
      } else {
        await app.employees.create(_operation, input);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr(context, 'employeeSaved'))));
      Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    int max, {
    TextInputType? keyboard,
    String? hint,
    String? Function(String?)? validator,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      maxLength: max,
      maxLines: lines,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: tr(context, label),
        hintText: hint,
        counterText: '',
      ),
      validator: validator,
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          tr(context, widget.employee == null ? 'employeeAdd' : 'employeeEdit'),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _field(
                    'employeeName',
                    _name,
                    120,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? tr(context, 'employeeNameInvalid')
                        : null,
                  ),
                  ExpansionTile(
                    initiallyExpanded: widget.employee != null,
                    tilePadding: EdgeInsets.zero,
                    title: Text(tr(context, 'employeeOptionalDetails')),
                    children: [
                      _field(
                        widget.employee == null
                            ? 'employeeCodeOptional'
                            : 'employeeCode',
                        _code,
                        32,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: EmployeeDateField(
                          label: 'employeeStartDate',
                          controller: _start,
                          enabled: !_busy,
                        ),
                      ),
                      _field(
                        'employeePhone',
                        _phone,
                        40,
                        keyboard: TextInputType.phone,
                      ),
                      _field(
                        'employeeJob',
                        _job,
                        80,
                        hint: tr(context, 'employeeJobExamples'),
                      ),
                      DropdownButtonFormField<EmploymentType?>(
                        initialValue: _type,
                        decoration: InputDecoration(
                          labelText: tr(context, 'employeeWorkType'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(tr(context, 'employeeUnspecified')),
                          ),
                          for (final type in EmploymentType.values)
                            DropdownMenuItem(
                              value: type,
                              child: Text(tr(context, employeeTypeLabel(type))),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (type) => setState(() => _type = type),
                      ),
                      const SizedBox(height: 12),
                      _field('employeeNotes', _notes, 1000, lines: 3),
                      if (widget.employee != null) ...[
                        EmployeeDateField(
                          label: 'employeeProfileEffectiveDate',
                          controller: _effective,
                          enabled: !_busy,
                          clearable: true,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            tr(context, 'employeeDateCorrectionHelp'),
                          ),
                        ),
                        _field(
                          'employeeDateCorrectionReason',
                          _reason,
                          500,
                          lines: 2,
                        ),
                      ],
                    ],
                  ),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        tr(context, error),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(tr(context, _busy ? 'employeeSaving' : 'save')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
