import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/app_services.dart';
import '../../../core/domain/app_error.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/protected_dialog.dart';

/// The dialog provides calendar and localized keyboard input. The controller
/// contains a date-only ISO value, assembled without a time zone conversion.
class EmployeeDateField extends StatelessWidget {
  const EmployeeDateField({
    super.key,
    required this.label,
    required this.controller,
    this.enabled = true,
    this.clearable = false,
    this.lastCalendarDate,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled, clearable;
  final DateTime? lastCalendarDate;

  static DateTime _calendar(String iso) {
    final parts = iso.split('-').map(int.parse).toList();
    return DateTime(parts[0], parts[1], parts[2]);
  }

  static String display(BuildContext context, String iso) =>
      MaterialLocalizations.of(context).formatMediumDate(_calendar(iso));

  Future<void> _pick(BuildContext context) async {
    final app = context.read<AppServices>();
    final grant = app.management.generation;
    final database = app.database.generation;
    bool authorized() =>
        app.management.isUnlocked &&
        app.management.generation == grant &&
        app.database.generation == database;
    try {
      final today = _calendar(await app.employees.today());
      if (!context.mounted || !authorized()) return;
      final last = lastCalendarDate ?? today;
      final old = controller.text.isEmpty ? today : _calendar(controller.text);
      final selection = await showDatePicker(
        context: context,
        initialDate: old.isAfter(last) ? last : old,
        currentDate: today,
        firstDate: DateTime(1),
        lastDate: last,
        helpText: tr(context, label),
        builder: (_, child) => ProtectedDialog(child: child!),
      );
      if (selection == null || !context.mounted || !authorized()) return;
      controller.text = [
        selection.year.toString().padLeft(4, '0'),
        selection.month.toString().padLeft(2, '0'),
        selection.day.toString().padLeft(2, '0'),
      ].join('-');
    } catch (error) {
      if (context.mounted && authorized()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr(context, safeError(error)))));
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: enabled ? () => _pick(context) : null,
            child: Row(
              children: [
                const Icon(Icons.calendar_month_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr(context, label)),
                        Text(
                          controller.text.isEmpty
                              ? tr(context, 'employeeDateDefaultToday')
                              : display(context, controller.text),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (clearable && controller.text.isNotEmpty)
          IconButton(
            tooltip: tr(context, 'clearSelection'),
            onPressed: enabled ? controller.clear : null,
            icon: const Icon(Icons.clear),
          ),
      ],
    ),
  );
}
