import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:path/path.dart' as p;

import '../../../core/platform/browser_tools.dart';
import '../../../l10n/localization.dart';
import '../application/store_mode_pdf_assets.dart'
    if (dart.library.js_interop) '../application/store_mode_pdf_web.dart';

/// Both setup and settings open the same public PDF for the active locale.
class StoreModeComparisonButton extends StatefulWidget {
  const StoreModeComparisonButton({super.key});

  @override
  State<StoreModeComparisonButton> createState() =>
      _StoreModeComparisonButtonState();
}

class _StoreModeComparisonButtonState extends State<StoreModeComparisonButton> {
  static const _platform = KasirPlatform();
  static const _mime = 'application/pdf';
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;
    final locale = Localizations.localeOf(context).languageCode == 'en'
        ? 'en'
        : 'id';
    final labels = AppLocalizations.of(context)!;
    final route = ModalRoute.of(context);
    final name = 'skybee-store-modes-$locale.pdf';
    setState(() => _busy = true);
    String? token;
    try {
      final bytes = await loadStoreModePdf(locale);
      if (!mounted || route?.isCurrent == false) return;
      if (kIsWeb) {
        downloadBrowserFile(name, _mime, bytes);
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final opened = await _platform.call<bool>('openStoreModePdf', {
          'name': name,
          'bytes': bytes,
        });
        if (opened || !mounted || route?.isCurrent == false) return;
        final save = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(labels.m572ModeCompare),
            content: Text(labels.m5164ModePdfNoViewer),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(labels.m5164ModePdfSave),
              ),
            ],
          ),
        );
        if (save != true || !mounted || route?.isCurrent == false) return;
        token = await _platform.callNullable<String>('chooseReportExport', {
          'displayName': name,
          'mime': _mime,
        });
        // Android can lock Settings while the picker is in front. Complete
        // the confirmed save of this public document when the picker returns.
        if (token == null) return;
        if (!await _platform.call<bool>('writeRecoverySheet', {
          'token': token,
          'bytes': bytes,
        })) {
          throw StateError('modePdfSaveFailed');
        }
        token = null;
        if (mounted) _notice(labels.m5164ModePdfSaved);
      } else if (Platform.isWindows) {
        // A unique file avoids touching a document open in another session.
        final directory = await Directory.systemTemp.createTemp(
          'skybee-modes-',
        );
        final file = await File(
          p.join(directory.path, name),
        ).writeAsBytes(bytes);
        try {
          await Process.start('explorer.exe', [file.path]);
        } on ProcessException {
          if (mounted) _notice('${labels.m5164ModePdfSaved}\n${file.path}');
        }
      } else {
        throw UnsupportedError('modePdfViewer');
      }
    } catch (_) {
      if (mounted) _notice(labels.m5164ModePdfUnavailable);
    } finally {
      if (token != null) {
        try {
          await _platform.call<bool>('cancelReportExport', {'token': token});
        } catch (_) {
          // The picker also bounds and cleans up expired destinations.
        }
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: SelectableText(message)));

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _busy ? null : _open,
    icon: const Icon(Icons.picture_as_pdf_outlined),
    label: Text(tr(context, 'm572ModeCompare')),
  );
}
