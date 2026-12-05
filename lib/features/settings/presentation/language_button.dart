import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../l10n/localization.dart';
import 'locale_provider.dart';
import 'appearance_controller.dart';
import 'appearance_screen.dart';

/// Public language switch is also available inside protected forms/dialogs.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.includeAppearance = true});
  final bool includeAppearance;
  @override
  Widget build(BuildContext context) =>
      _LanguageMenu(includeAppearance: includeAppearance);
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.includeAppearance});
  final bool includeAppearance;
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    tooltip: tr(context, 'language'),
    onSelected: (value) async {
      if (value == 'appearance') {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: 'device-appearance'),
            builder: (_) => const AppearanceScreen(),
          ),
        );
        return;
      }
      try {
        await context.read<LocaleProvider?>()?.selectLanguage(value);
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr(context, 'operationFailed'))),
          );
        }
      }
    },
    itemBuilder: (_) => [
      PopupMenuItem(
        value: 'id',
        child: Text(tr(context, 'indonesianLanguage')),
      ),
      PopupMenuItem(value: 'en', child: Text(tr(context, 'englishLanguage'))),
      if (includeAppearance && context.read<AppearanceController?>() != null)
        PopupMenuItem(
          value: 'appearance',
          child: Text(tr(context, 'appearanceTitle')),
        ),
    ],
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(Localizations.localeOf(context).languageCode.toUpperCase()),
    ),
  );
}
