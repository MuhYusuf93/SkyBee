import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/platform/browser_tools.dart';
import '../../../l10n/localization.dart';
import '../domain/store_profile.dart';
import 'store_mode_comparison_values.dart';

class StoreModeComparisonButton extends StatelessWidget {
  const StoreModeComparisonButton({super.key});

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const StoreModeComparison()),
    ),
    icon: const Icon(Icons.compare_arrows),
    label: Text(tr(context, 'm572ModeCompare')),
  );
}

class StoreModeComparison extends StatelessWidget {
  const StoreModeComparison({super.key});

  /// Set only after a deployment URL has been verified for a native build.
  static final _nativeWebsite = Uri.tryParse(
    const String.fromEnvironment('KASIR_SKYBEE_MODE_WEBSITE'),
  );

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final website = _nativeWebsite;
    final nativeWebsite =
        !kIsWeb &&
        Platform.isAndroid &&
        website?.scheme == 'https' &&
        website!.host.isNotEmpty &&
        website.userInfo.isEmpty;
    final modes = StoreProfileTemplate.values.map(storeModeComparisonValues);
    final title = tr(context, 'm572ModeCompare');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tr(context, 'm572ModeChanging')),
          const SizedBox(height: 12),
          for (final mode in modes)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      tr(context, mode.keys.first),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(tr(context, mode.values.first)),
                    const SizedBox(height: 8),
                    for (final value in mode.entries.skip(1))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '${tr(context, value.key)} · ${tr(context, value.value)}',
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Text(tr(context, 'm572PrimaryShortcutHelp')),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: !kIsWeb && !nativeWebsite
                ? null
                : () async {
                    try {
                      if (kIsWeb) {
                        openBrowserPage(
                          'operational-modes/index.html?lang=$language',
                        );
                      } else {
                        await const KasirPlatform().call<bool>(
                          'openModeWebsite',
                          {'url': website.toString()},
                        );
                      }
                    } on Object {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              tr(context, 'm572ModeWebsitePending'),
                            ),
                          ),
                        );
                      }
                    }
                  },
            icon: const Icon(Icons.open_in_new),
            label: Text(tr(context, 'm572ModeWebsite')),
          ),
          if (!kIsWeb && !nativeWebsite)
            Center(child: Text(tr(context, 'm572ModeWebsitePending'))),
        ],
      ),
    );
  }
}
