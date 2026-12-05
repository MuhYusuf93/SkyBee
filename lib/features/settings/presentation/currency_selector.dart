import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/money/money.dart';
import '../../../l10n/localization.dart';
import '../../management/presentation/protected_dialog.dart';
import 'locale_provider.dart';
import 'settings_provider.dart';

/// The form displays the same currency lock rule that its service enforces.
class CurrencySelector extends StatelessWidget {
  const CurrencySelector({super.key});

  String _name(BuildContext context, String code) => tr(context, switch (code) {
    'IDR' => 'rupiahCurrency',
    'USD' => 'dollarCurrency',
    'MYR' => 'ringgitCurrency',
    _ => 'euroCurrency',
  });

  @override
  Widget build(BuildContext context) => Consumer<SettingsProvider>(
    builder: (context, state, _) {
      final code =
          state.values?['currency_code'] as String? ??
          context.read<LocaleProvider?>()?.currency.code ??
          'IDR';
      final locked = state.values?['currency_locked'] == true;
      final information = IconButton(
        tooltip: tr(context, 'm57CurrencyInfo'),
        icon: const Icon(Icons.info_outline),
        onPressed: () => showManagedDialog<void>(
          context: context,
          builder: (context) => ProtectedDialog(
            child: AlertDialog(
              title: Text(tr(context, 'm57CurrencyInfo')),
              content: SingleChildScrollView(
                child: Text(
                  [
                    tr(context, 'currencyScaleHelp'),
                    if (locked) tr(context, 'currencyConversionRequired'),
                  ].join('\n\n'),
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
        ),
      );
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: locked
                ? InputDecorator(
                    key: const ValueKey('currency-read-only'),
                    decoration: InputDecoration(
                      labelText: tr(context, 'currency'),
                    ),
                    child: Text(_name(context, code)),
                  )
                : DropdownButtonFormField<String>(
                    isExpanded: true,
                    key: ValueKey('$code-${state.currencySelectionVersion}'),
                    initialValue: code,
                    decoration: InputDecoration(
                      labelText: tr(context, 'currency'),
                    ),
                    items: [
                      for (final policy in CurrencyPolicy.catalog)
                        DropdownMenuItem(
                          value: policy.code,
                          child: Text(
                            _name(context, policy.code),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: state.busy || state.values == null
                        ? null
                        : (code) async {
                            if (code == null) return;
                            final preferences = context.read<LocaleProvider?>();
                            if (await state.changeCurrency(code)) {
                              preferences?.acceptCurrencySnapshot(
                                state.values!,
                              );
                            }
                          },
                  ),
          ),
          information,
        ],
      );
    },
  );
}
