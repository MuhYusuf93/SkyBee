import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../l10n/localization.dart';
import 'locale_provider.dart';

/// Explicit Settings entry using the same locale selection as the public menu.
class SettingsLanguageScreen extends StatelessWidget {
  const SettingsLanguageScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'language'))),
    body: SafeArea(
      child: ListView(
        children: [
          for (final (code, label) in [
            ('id', 'indonesianLanguage'),
            ('en', 'englishLanguage'),
          ])
            ListTile(
              title: Text(tr(context, label)),
              selected: Localizations.localeOf(context).languageCode == code,
              onTap: () async {
                try {
                  await context.read<LocaleProvider>().selectLanguage(code);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(tr(context, 'operationFailed'))),
                    );
                  }
                }
              },
            ),
        ],
      ),
    ),
  );
}
