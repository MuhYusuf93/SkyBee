import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../core/money/money_field.dart';
import '../../../l10n/localization.dart';
import '../domain/adaptive_tax_engine.dart';
import '../domain/tax_summary.dart';

class TaxSummaryView extends StatelessWidget {
  const TaxSummaryView(this.quote, {super.key});
  final TaxQuote quote;
  @override
  Widget build(BuildContext context) {
    final embedded = quote.parts.values.fold(0, (a, b) => a + b.included);
    String amount(int n) => operationalMoneyLabel(context, n);
    final text = [
      if (embedded > 0) '${tr(context, "taxIncluded")} ${amount(embedded)}',
      if (quote.added > 0) '${tr(context, "taxAdded")} ${amount(quote.added)}',
    ].join(' · ');
    return TextButton(
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(tr(context, 'taxTitle')),
          content: Text(
            taxLines(
              [
                for (final e in quote.parts.entries)
                  {
                    'component': e.key,
                    'snapshot': jsonEncode(e.value.facts(true)),
                    ...e.value.amounts(),
                  },
              ],
              Localizations.localeOf(context).languageCode == 'id',
              amount,
            ).join('\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
      child: Text(text.isEmpty ? tr(context, 'taxTitle') : text),
    );
  }
}
