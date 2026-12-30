import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../app/theme.dart';
import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../data/database/exact_sql_sum.dart';
import '../../../core/money/money_codec.dart';
import '../../../core/platform/browser_tools.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../core/presentation/load_failure.dart';
import '../../../l10n/localization.dart';
import '../../attendance/presentation/attendance_management_screen.dart';
import '../../employees/domain/employee.dart';
import '../../employees/presentation/employee_date_field.dart';
import '../../finance/presentation/finance_screen.dart';
import '../../cash_drawer/domain/cash_pieces.dart';
import '../../management/application/management_service.dart';
import '../../management/presentation/management_gate.dart';
import '../../management/presentation/local_owner_pin_screen.dart';
import '../../management/presentation/management_session_provider.dart';
import '../../management/presentation/pin_screen.dart';
import '../../management/presentation/protected_dialog.dart';
import '../../printer/application/store_logo_service.dart';
import '../../reports/application/report_destination_service.dart';
import '../../reports/application/inline_worksheet.dart';
import '../../printer/application/receipt_layout.dart';
import '../../printer/application/receipt_pdf.dart';
import '../application/payroll_export.dart';
import '../application/payroll_service.dart';
import '../domain/payroll.dart';

part 'payroll_forms.dart';
part 'payroll_slip_screen.dart';
part 'payroll_finance_screen.dart';

const _ids = IdGenerator();

typedef _Row = Map<String, Object?>;

String _language(BuildContext context) =>
    Localizations.localeOf(context).languageCode;
String _money(BuildContext context, _Row data, int value) =>
    payrollMoney(data, value, _language(context));

void _notify(BuildContext context, Object error) {
  if (!context.mounted) return;
  final code =
      error is FormatException || error is RangeError || error is ArgumentError
      ? 'payrollInvalid'
      : safeError(error);
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(tr(context, code))));
}

Future<void> _push(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

/// A route owns its payroll state. A management generation change replaces
/// its subtree, so hidden pages cannot retain amounts or unfinished inputs.
class _SecurePayroll extends StatelessWidget {
  const _SecurePayroll(this.builder);
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ManagementSessionProvider>();
    final app = context.read<AppServices>();
    return ManagementGate(
      child: KeyedSubtree(
        key: ValueKey(app.payroll.grant),
        child:
            session.unlocked &&
                !session.obscured &&
                session.service.role == ManagementRole.owner
            ? ScreenPrivacy(
                child: session.service.usesLocalOwnerGrant
                    ? Scaffold(
                        appBar: AppBar(
                          title: Text(tr(context, 'payrollTitle')),
                        ),
                        body: _contents([
                          Text(tr(context, 'storeProfileSensitiveNeedsPin')),
                          FilledButton(
                            onPressed: () => _push(
                              context,
                              LocalOwnerPinScreen(service: app.management),
                            ),
                            child: Text(tr(context, 'enterPinAgain')),
                          ),
                        ]),
                      )
                    : Builder(builder: builder),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

class PayrollScreen extends StatelessWidget {
  const PayrollScreen({super.key, this.advances = false});
  final bool advances;

  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => _PayrollHome(advances: advances));
}

class PayrollSlipDetailScreen extends StatelessWidget {
  const PayrollSlipDetailScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context) => _SlipRoute(id: id);
}

class _PayrollHome extends StatelessWidget {
  const _PayrollHome({required this.advances});
  final bool advances;

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppServices>();
    final payroll = app.payroll;
    if (advances) {
      return _PayrollCatalog(
        title: 'payrollAdvance',
        load: (previous) =>
            payroll.advances(after: previous?['id'] as String? ?? ''),
        add: () async {
          final employee = (await _chooseEmployees(context)).singleOrNull;
          if (!context.mounted || employee == null) return;
          final today = await app.employees.today();
          if (!context.mounted) return;
          final form = await _form(context, 'payrollAdvance', [
            _field('payrollDate', date: true, initial: today),
            _field('payrollAmount', number: true),
            _field('payrollInstallment', initial: '0', number: true),
            _choices('payrollAdvanceType', PayrollAdvanceKind.values),
            _choices('payrollMethod', PayrollMethod.values),
            _field('payrollReference'),
            _field('payrollReason'),
          ]);
          if (form == null || !context.mounted) return;
          final codec = await _codec(context);
          final amount = codec.parse(form[1]).amountMinor;
          final integrated = (await payroll.financeStatus()).cutover != null;
          if (!context.mounted) return;
          final funds = integrated
              ? await _choosePayrollFunds(context, amount)
              : null;
          if (!context.mounted || integrated && funds == null) return;
          final operation = _ids.next().value;
          Future<void> record(FreshActionProof? proof) => payroll.recordAdvance(
            operation,
            employee.id,
            CalendarDate(form[0]),
            amount,
            installment: codec.parse(form[2]).amountMinor,
            kind: PayrollAdvanceKind.values.byName(form[3]),
            method: PayrollMethod.values.byName(form[4]),
            reference: form[5],
            reason: form[6],
            funds: funds,
            proof: proof,
          );
          if (integrated) {
            await _withPayrollProof(context, record);
          } else {
            await record(null);
          }
        },
        row: (context, entry, refresh) => ListTile(
          title: Text(entry['name'] as String),
          subtitle: Text('${entry['day']}  ·  ${entry['reason']}'),
          trailing: Text(
            _money(
              context,
              entry,
              (entry['amount'] as int) - (entry['allocated'] as int),
            ),
          ),
          onTap: () => _push(
            context,
            PayrollAdvanceDetailScreen(id: entry['id'] as String),
          ),
        ),
      );
    }
    return _PayrollCatalog(
      title: 'payrollTitle',
      actions: [
        if (payroll.financeSupported)
          IconButton(
            tooltip: tr(context, 'payrollFinanceTitle'),
            icon: const Icon(Icons.account_balance_outlined),
            onPressed: () => _push(context, const PayrollFinanceScreen()),
          ),
        IconButton(
          tooltip: tr(context, 'payrollRates'),
          icon: const Icon(Icons.badge_outlined),
          onPressed: () async {
            try {
              final employee = (await _chooseEmployees(context)).singleOrNull;
              if (employee != null && context.mounted) {
                await _push(context, PayrollRatesScreen(employee: employee.id));
              }
            } catch (error) {
              if (context.mounted) _notify(context, error);
            }
          },
        ),
        IconButton(
          tooltip: tr(context, 'payrollComponents'),
          icon: const Icon(Icons.tune),
          onPressed: () => _push(context, const _ComponentsScreen()),
        ),
      ],
      load: (previous) => payroll.periods(
        after: previous == null
            ? null
            : (previous['first_day'] as String, previous['id'] as String),
      ),
      add: () async {
        final today = await app.employees.today();
        if (!context.mounted) return;
        final form = await _form(context, 'payrollNewPeriod', [
          _field('attendanceFrom', date: true, initial: today),
          _field('attendanceTo', date: true, initial: today),
          _choices(
            'payrollFrequency',
            PayrollFrequency.values,
            selected: PayrollFrequency.custom,
          ),
          _choices('payrollSource', PayrollSource.values),
          _options('payrollPaidLeave', {
            'no': 'm572SetupOff',
            'yes': 'm572SetupOn',
          }),
        ]);
        if (form == null) return;
        await payroll.createPeriod(
          _ids.next().value,
          PayrollPeriod(
            first: CalendarDate(form[0]),
            last: CalendarDate(form[1]),
            frequency: PayrollFrequency.values.byName(form[2]),
            source: PayrollSource.values.byName(form[3]),
            paidLeaveDays: form[4] == 'yes',
          ),
          reuseEquivalent: true,
        );
      },
      row: (context, period, refresh) => ListTile(
        title: Text('${period['first_day']} / ${period['last_day']}'),
        subtitle: Text(
          '${tr(context, 'payrollOption_${period['frequency']}')} · ${tr(context, 'payrollOption_${period['source']}')}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await _push(context, _PeriodRoute(period: period));
          refresh();
        },
      ),
    );
  }
}

class _PayrollCatalog extends StatefulWidget {
  const _PayrollCatalog({
    super.key,
    required this.title,
    required this.load,
    required this.row,
    this.add,
    this.actions = const [],
  });
  final String title;
  final Future<List<_Row>> Function(_Row?) load;
  final Widget Function(BuildContext, _Row, VoidCallback) row;
  final Future<void> Function()? add;
  final List<Widget> actions;

  @override
  State<_PayrollCatalog> createState() => _PayrollCatalogState();
}

class _PayrollCatalogState extends State<_PayrollCatalog> {
  List<_Row> _rows = [];
  bool _busy = false, _more = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool append = false}) async {
    if (!mounted || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final rows = await widget.load(append ? _rows.last : null);
      if (!mounted) return;
      setState(() {
        _rows = append ? [..._rows, ...rows] : rows;
        _more = rows.length == 40;
      });
    } catch (error) {
      if (mounted) setState(() => _error = safeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    setState(() => _busy = true);
    try {
      await widget.add!();
    } catch (error) {
      if (mounted) _notify(context, error);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        await _load();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, widget.title)),
      actions: widget.actions,
    ),
    body: _contents([
      if (_busy) const LinearProgressIndicator(),
      if (_error != null)
        ListTile(
          title: Text(tr(context, _error!)),
          trailing: IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ),
      if (!_busy && _error == null && _rows.isEmpty)
        Text(tr(context, 'payrollEmpty')),
      for (final row in _rows) widget.row(context, row, _load),
      if (_more)
        TextButton(
          onPressed: _busy ? null : () => _load(append: true),
          child: Text(tr(context, 'attendanceMore')),
        ),
    ]),
    floatingActionButton: widget.add == null
        ? null
        : FloatingActionButton(
            onPressed: _busy ? null : _add,
            tooltip: tr(context, 'add'),
            child: const Icon(Icons.add),
          ),
  );
}

Widget _contents(List<Widget> children) => SafeArea(
  child: Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 840),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: children,
      ),
    ),
  ),
);

class PayrollRatesScreen extends StatelessWidget {
  const PayrollRatesScreen({super.key, required this.employee});
  final String employee;

  @override
  Widget build(BuildContext context) =>
      _SecurePayroll((context) => _Rates(employee: employee));
}

class _Rates extends StatefulWidget {
  const _Rates({required this.employee});
  final String employee;
  @override
  State<_Rates> createState() => _RatesState();
}

class _RatesState extends State<_Rates> {
  late final Future<Employee> _person;
  int? _period;

  @override
  void initState() {
    super.initState();
    _person = context.read<AppServices>().employees.detail(widget.employee);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppServices>();
    return FutureBuilder<Employee>(
      future: _person,
      builder: (context, data) {
        if (!data.hasData) {
          return Scaffold(
            appBar: AppBar(title: Text(tr(context, 'payrollRates'))),
            body: Center(
              child: data.hasError
                  ? Text(tr(context, safeError(data.error!)))
                  : const CircularProgressIndicator(),
            ),
          );
        }
        final person = data.data!;
        final period = _period ?? person.period;
        return _PayrollCatalog(
          key: ValueKey(period),
          title: 'payrollRates',
          actions: [
            DropdownButton<int>(
              value: period,
              items: [
                for (var i = 1; i <= person.period; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text('${tr(context, 'payrollEmployment')} $i'),
                  ),
              ],
              onChanged: (value) => setState(() {
                _period = value;
              }),
            ),
          ],
          load: (previous) => app.payroll.rates(
            person.id,
            period: period,
            after: previous?['revision'] as int? ?? 0,
          ),
          add: () async {
            final today = await app.employees.today();
            final revision = await app.payroll.rateRevision(person.id, period);
            if (!context.mounted) return;
            final form = await _form(
              context,
              'payrollRates',
              [
                _field('payrollDate', date: true, initial: today),
                _choices('payrollBasis', PayrollRateBasis.values),
                _field('payrollAmount', number: true, initial: '0'),
                _choices('payrollProration', PayrollProration.values),
                _field('payrollAgreedDays', number: true),
                _field('payrollReason'),
              ],
              summary: [person.name],
            );
            if (form == null || !context.mounted) return;
            final codec = await _codec(context);
            await app.payroll.saveRate(
              person.id,
              period,
              CalendarDate(form[0]),
              PayrollRate(
                PayrollRateBasis.values.byName(form[1]),
                codec.parse(form[2]).amountMinor,
                PayrollProration.values.byName(form[3]),
                agreedDays: int.tryParse(form[4]),
              ),
              form[5],
              expectedRevision: revision,
            );
          },
          row: (context, row, _) {
            final terms = PayrollRate.fromJson(payrollJson(row['terms']));
            return ListTile(
              title: Text(tr(context, 'payrollOption_${terms.basis.name}')),
              subtitle: Text('${row['effective_day']} · ${row['reason']}'),
              trailing: Text(_money(context, row, terms.amount)),
            );
          },
        );
      },
    );
  }
}

class _ComponentsScreen extends StatelessWidget {
  const _ComponentsScreen();

  @override
  Widget build(BuildContext context) => _SecurePayroll((context) {
    final app = context.read<AppServices>();
    final payroll = app.payroll;
    Future<void> classify(BuildContext context, _Row row) async {
      try {
        final id = row['id'] as String;
        final revision = row['revision'] as int;
        final prior = await payroll.payrollComponentClassification(
          id,
          revision,
        );
        if (!context.mounted) return;
        final terms = PayrollComponent.fromJson(payrollJson(row['terms']));
        final classes = [
          PayrollClassification.review,
          if (terms.kind == PayrollLineKind.income)
            PayrollClassification.labor
          else ...[
            PayrollClassification.expenseOffset,
            PayrollClassification.otherPayable,
          ],
        ];
        final form = await _form(
          context,
          'payrollFinanceClassification',
          [
            _choices(
              'payrollFinanceClassification',
              classes,
              selected: prior == null
                  ? null
                  : PayrollClassification.values.byName(
                      prior['classification'] as String,
                    ),
            ),
            _field('payrollReason'),
          ],
          summary: [
            terms.name,
            '#${row['revision']}',
            if (terms.kind == PayrollLineKind.income)
              tr(context, 'payrollFinanceReimbursementReview'),
          ],
        );
        if (form == null || !context.mounted) return;
        await _withPayrollProof(
          context,
          (proof) => payroll.classifyPayrollComponent(
            id,
            revision,
            prior?['revision'] as int? ?? 0,
            PayrollClassification.values.byName(form.first),
            form.last,
            proof,
          ),
        );
      } catch (error) {
        if (context.mounted) _notify(context, error);
      }
    }

    Future<void> edit([_Row? row]) async {
      final prior = row == null
          ? null
          : PayrollComponent.fromJson(payrollJson(row['terms']));
      final codec = await _codec(context);
      final today = await app.employees.today();
      if (!context.mounted) return;
      final percent =
          prior?.basis == PayrollBasis.basePercent ||
          prior?.basis == PayrollBasis.salesPercent;
      final form = await _form(context, 'payrollComponents', [
        _field('employeeName', initial: prior?.name ?? ''),
        _choices(
          'payrollLineType',
          PayrollLineKind.values,
          selected: prior?.kind,
        ),
        _choices('payrollBasis', PayrollBasis.values, selected: prior?.basis),
        _field(
          'payrollRateOrBps',
          initial: formatPayrollDecimal(
            prior?.rate ?? 0,
            percent ? 2 : codec.policy.scale,
            codec.decimal,
          ),
          number: true,
        ),
        _options('payrollFrequency', {
          'yes': 'payrollRecurring',
          'no': 'payrollOneTime',
        }, initial: prior?.recurring == false ? 'no' : 'yes'),
        _options('attendanceStateLabel', {
          'yes': 'employeeActive',
          'no': 'employeeArchived',
        }, initial: row?['active'] == 0 ? 'no' : 'yes'),
        _field('payrollReason'),
        _field(
          'payrollEffectiveDay',
          date: true,
          future: true,
          initial: row?['effective_day'] as String? ?? today,
        ),
      ]);
      if (form == null) return;
      final basis = PayrollBasis.values.byName(form[2]);
      await payroll.saveComponent(
        PayrollComponent(
          form[0],
          PayrollLineKind.values.byName(form[1]),
          basis,
          basis == PayrollBasis.basePercent ||
                  basis == PayrollBasis.salesPercent
              ? parsePayrollDecimal(form[3], 2, codec.decimal)
              : codec.parse(form[3]).amountMinor,
          recurring: form[4] == 'yes',
        ),
        form[6],
        id: row?['id'] as String?,
        expectedRevision: row?['revision'] as int? ?? 0,
        active: form[5] == 'yes',
        effectiveDay: CalendarDate(form[7]),
      );
    }

    return _PayrollCatalog(
      title: 'payrollComponents',
      load: (previous) =>
          payroll.components(after: previous?['id'] as String? ?? ''),
      add: edit,
      row: (context, row, refresh) {
        final terms = PayrollComponent.fromJson(payrollJson(row['terms']));
        return ListTile(
          title: Text(terms.name),
          subtitle: Text(
            [
              tr(context, 'payrollOption_${terms.basis.name}'),
              if (terms.basis == PayrollBasis.basePercent ||
                  terms.basis == PayrollBasis.salesPercent)
                '${formatPayrollDecimal(terms.rate, 2, _language(context) == 'id' ? ',' : '.')}%'
              else if (terms.basis != PayrollBasis.manual)
                _money(context, row, terms.rate),
              row['effective_day'] as String? ??
                  tr(context, 'payrollLegacyTerms'),
            ].join(' · '),
          ),
          trailing: IconButton(
            tooltip: tr(context, 'payrollComponentHistory'),
            icon: const Icon(Icons.history),
            onPressed: () => _push(
              context,
              _SecurePayroll(
                (context) => _PayrollCatalog(
                  title: 'payrollComponentHistory',
                  load: (previous) => payroll.componentHistory(
                    row['id'] as String,
                    before: previous?['revision'] as int?,
                  ),
                  row: (context, revision, _) => ListTile(
                    title: Text(
                      '#${revision['revision']} · ${revision['effective_day'] ?? tr(context, 'payrollLegacyTerms')}',
                    ),
                    subtitle: Text(
                      '${revision['reason']} · ${tr(context, revision['active'] == 1 ? 'employeeActive' : 'employeeArchived')}',
                    ),
                    trailing: !payroll.financeSupported
                        ? null
                        : IconButton(
                            tooltip: tr(
                              context,
                              'payrollFinanceClassification',
                            ),
                            icon: const Icon(Icons.account_balance_outlined),
                            onPressed: () => classify(context, revision),
                          ),
                  ),
                ),
              ),
            ),
          ),
          onTap: () async {
            try {
              await edit(row);
              refresh();
            } catch (error) {
              if (context.mounted) _notify(context, error);
            }
          },
        );
      },
    );
  });
}
