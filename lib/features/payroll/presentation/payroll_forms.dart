part of 'payroll_screen.dart';

typedef _Field = ({
  String label,
  String initial,
  bool number,
  bool date,
  bool future,
  Map<String, String>? choices,
});

_Field _field(
  String label, {
  String initial = '',
  bool number = false,
  bool date = false,
  bool future = false,
}) => (
  label: label,
  initial: initial,
  number: number,
  date: date,
  future: future,
  choices: null,
);

_Field _choices<T extends Enum>(String label, List<T> values, {T? selected}) =>
    _options(label, {
      for (final value in values) value.name: 'payrollOption_${value.name}',
    }, initial: (selected ?? values.first).name);

_Field _options(String label, Map<String, String> options, {String? initial}) =>
    (
      label: label,
      initial: initial ?? options.keys.first,
      number: false,
      date: false,
      future: false,
      choices: options,
    );

Future<List<String>?> _form(
  BuildContext context,
  String title,
  List<_Field> fields, {
  List<String> summary = const [],
  bool analytics = false,
  String? destructiveAction,
}) async {
  final payroll = context.read<AppServices>().payroll;
  final grant = payroll.grant;
  final form = await showManagedDialog<List<String>>(
    context: context,
    builder: (_) => ProtectedDialog(
      child: _PayrollDialog(title, fields, summary, destructiveAction),
    ),
  );
  if (form == null || !context.mounted) return null;
  if (analytics) {
    await payroll.recheckEmployeeAnalytics(grant);
  } else {
    await payroll.recheck(grant);
  }
  return form;
}

class _PayrollDialog extends StatefulWidget {
  const _PayrollDialog(
    this.title,
    this.fields,
    this.summary,
    this.destructiveAction,
  );
  final String title;
  final List<_Field> fields;
  final List<String> summary;
  final String? destructiveAction;
  @override
  State<_PayrollDialog> createState() => _PayrollDialogState();
}

class _PayrollDialogState extends State<_PayrollDialog> {
  late final _values = [
    for (final field in widget.fields)
      TextEditingController(text: field.initial),
  ];

  @override
  void dispose() {
    for (final value in _values) {
      value.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, widget.title)),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final line in widget.summary)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(line),
              ),
            for (final (index, field) in widget.fields.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: switch (field) {
                  (
                    choices: final options?,
                    :final label,
                    :final initial,
                    number: _,
                    date: _,
                    future: _,
                  ) =>
                    DropdownButtonFormField<String>(
                      initialValue: initial,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: tr(context, label),
                      ),
                      items: [
                        for (final option in options.entries)
                          DropdownMenuItem(
                            value: option.key,
                            child: Text(
                              tr(context, option.value),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          _values[index].text = value ?? initial,
                    ),
                  (
                    date: true,
                    :final label,
                    choices: _,
                    initial: _,
                    number: _,
                    :final future,
                  ) =>
                    EmployeeDateField(
                      label: label,
                      controller: _values[index],
                      lastCalendarDate: future ? DateTime(9999, 12, 31) : null,
                    ),
                  _ => TextField(
                    controller: _values[index],
                    maxLength: field.number ? 20 : 200,
                    decoration: InputDecoration(
                      labelText: tr(context, field.label),
                      counterText: '',
                    ),
                    keyboardType: field.number
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : TextInputType.text,
                  ),
                },
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr(context, widget.fields.isEmpty ? 'close' : 'cancel')),
      ),
      if (widget.fields.isNotEmpty)
        FilledButton(
          style: widget.destructiveAction == null
              ? null
              : destructiveButtonStyle(context),
          onPressed: () => Navigator.pop(
            context,
            _values.map((c) => c.text.trim()).toList(),
          ),
          child: Text(tr(context, widget.destructiveAction ?? 'save')),
        ),
    ],
  );
}

Future<MoneyCodec> _codec(BuildContext context) async {
  final language = _language(context);
  final values = await context.read<AppServices>().settings.load();
  return MoneyCodec(
    CurrencyPolicy.forCode(values['currency_code'] as String),
    language == 'id' ? 'id_ID' : 'en_US',
  );
}

Future<List<EmployeeListRow>> _chooseEmployees(
  BuildContext context, {
  bool multiple = false,
  bool analytics = false,
}) async {
  final app = context.read<AppServices>();
  final grant = app.payroll.grant;
  final result = await showManagedDialog<List<EmployeeListRow>>(
    context: context,
    builder: (_) => ProtectedDialog(child: _EmployeePicker(multiple: multiple)),
  );
  if (result == null || !context.mounted) return [];
  if (analytics) {
    await app.payroll.recheckEmployeeAnalytics(grant);
  } else {
    await app.payroll.recheck(grant);
  }
  return result;
}

class _EmployeePicker extends StatefulWidget {
  const _EmployeePicker({required this.multiple});
  final bool multiple;
  @override
  State<_EmployeePicker> createState() => _EmployeePickerState();
}

class _EmployeePickerState extends State<_EmployeePicker> {
  final _picked = <String, EmployeeListRow>{};
  List<EmployeeListRow> _rows = [];
  EmployeeCursor? _next;
  var _query = '';
  var _request = 0;
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch({bool more = false}) async {
    final request = ++_request;
    setState(() => _busy = true);
    try {
      final data = await context.read<AppServices>().employees.list(
        filter: EmployeeFilter.all,
        search: _query,
        after: more ? _next : null,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _rows = more ? [..._rows, ...data.rows] : data.rows;
        _next = data.next;
        _error = null;
      });
    } catch (error) {
      if (mounted && request == _request) {
        setState(() => _error = safeError(error));
      }
    } finally {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr(context, 'employeeManagement')),
    content: SizedBox(
      width: 480,
      height: 390,
      child: Column(
        children: [
          TextField(
            decoration: InputDecoration(
              labelText: tr(context, 'employeeSearch'),
            ),
            onSubmitted: (value) {
              _query = value;
              _fetch();
            },
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Text(tr(context, _error!)),
          Expanded(
            child: ListView(
              children: [
                for (final row in _rows)
                  if (widget.multiple)
                    CheckboxListTile(
                      title: Text(row.name),
                      subtitle: Text(row.code),
                      value: _picked.containsKey(row.id),
                      onChanged: (value) => setState(() {
                        if (value == true && _picked.length < 100) {
                          _picked[row.id] = row;
                        } else {
                          _picked.remove(row.id);
                        }
                      }),
                    )
                  else
                    ListTile(
                      title: Text(row.name),
                      subtitle: Text(row.code),
                      onTap: () => Navigator.pop(context, [row]),
                    ),
                if (_next != null)
                  TextButton(
                    onPressed: _busy ? null : () => _fetch(more: true),
                    child: Text(tr(context, 'attendanceMore')),
                  ),
              ],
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
      if (widget.multiple)
        FilledButton(
          onPressed: _picked.isEmpty
              ? null
              : () => Navigator.pop(context, _picked.values.toList()),
          child: Text('${tr(context, 'continueAction')} (${_picked.length})'),
        ),
    ],
  );
}

Future<String?> _pickPayrollRow(
  BuildContext context,
  String title,
  Future<List<_Row>> Function(String) load,
  String Function(_Row) label,
) async {
  final payroll = context.read<AppServices>().payroll;
  final grant = payroll.grant;
  final result = await showManagedDialog<String>(
    context: context,
    builder: (context) => ProtectedDialog(
      child: Dialog(
        child: SizedBox(
          width: 500,
          height: 520,
          child: _PayrollCatalog(
            title: title,
            load: (last) => load(last?['id'] as String? ?? ''),
            row: (context, item, _) => ListTile(
              title: Text(label(item)),
              onTap: () => Navigator.pop(context, item['id'] as String),
            ),
          ),
        ),
      ),
    ),
  );
  if (result != null) await payroll.recheck(grant);
  return result;
}
