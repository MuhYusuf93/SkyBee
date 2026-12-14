import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kasir_platform/kasir_platform.dart';

import '../../../core/platform/browser_tools.dart';
import '../../../core/presentation/screen_privacy.dart';
import '../../../l10n/localization.dart';
import '../application/owner_pin_recovery_sheet.dart';

enum _Output {
  copy('Copy'),
  share('Share'),
  print('Print'),
  email('Email'),
  download('Download');

  const _Output(this.label);
  final String label;
}

/// Owns visibility and export intent for a single approved recovery result.
/// Going into the background invalidates outstanding intent and hides the code.
class OwnerPinRecovery extends StatefulWidget {
  const OwnerPinRecovery({
    super.key,
    required this.code,
    required this.store,
    required this.created,
    this.initiallyVisible = true,
    this.codeKey,
    this.platform = const KasirPlatform(),
    this.authorized,
    required this.acknowledgment,
  });

  final String code, store;
  final DateTime created;
  final bool initiallyVisible;
  final Key? codeKey;
  final KasirPlatform platform;
  final bool Function()? authorized;
  final Widget Function(bool revealed) acknowledgment;

  @override
  State<OwnerPinRecovery> createState() => _OwnerPinRecoveryState();
}

class _OwnerPinRecoveryState extends State<OwnerPinRecovery>
    with WidgetsBindingObserver {
  bool _active = true, _busy = false, _authorizedClipboard = false;
  late bool _shown = widget.initiallyVisible;
  int _intent = 0;
  String? _destination, _message;
  DateTime? _destinationExpiry;
  bool get _android => !kIsWeb && Platform.isAndroid;
  bool get _visible =>
      _active && _shown && ModalRoute.isCurrentOf(context) != false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _active = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState value) {
    if (!mounted) return;
    setState(() {
      _active = value == AppLifecycleState.resumed;
      if (!_active) {
        _intent++;
        _shown = false;
        _message = null;
      }
    });
    if (!_active) _clearClipboard();
  }

  void _clearClipboard() {
    if (!_authorizedClipboard || !_android) return;
    _authorizedClipboard = false;
    unawaited(_cleanup(widget.platform, 'clearOwnerPinRecoveryClipboard'));
  }

  static Future<void> _cleanup(
    KasirPlatform platform,
    String method, [
    String? token,
  ]) async {
    try {
      await platform.channelCall(method, {'token': ?token});
    } on Object {
      // Native owned targets also have a bounded lifetime.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clearClipboard();
    if (_destination case final token?) {
      unawaited(_cleanup(widget.platform, 'cancelReportExport', token));
    }
    super.dispose();
  }

  String _action(_Output output) =>
      tr(context, 'm572OwnerRecovery${output.label}');

  Future<bool> _confirm(_Output output, {bool write = false}) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => ScreenPrivacy(
        child: AlertDialog(
          title: Text(write ? tr(context, 'save') : _action(output)),
          content: SingleChildScrollView(
            child: Text(
              [
                tr(context, 'm572OwnerRecoveryWarning'),
                switch (output) {
                  _Output.copy => tr(
                    context,
                    'm572OwnerRecoveryClipboardNotice',
                  ),
                  _Output.email => tr(context, 'm572OwnerRecoveryEmailNotice'),
                  _ => tr(context, 'm572OwnerRecoveryFileWarning'),
                },
              ].join('\n\n'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'continueAction')),
            ),
          ],
        ),
      ),
    );
    return accepted == true;
  }

  Future<void> _output(_Output output, {bool write = false}) async {
    if (_busy || !_visible) return;
    final epoch = _intent;
    final platform = widget.platform;
    final strings = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _message = null;
    });
    Uint8List? bytes;
    String? writing;
    bool stillAuthorized() =>
        mounted &&
        epoch == _intent &&
        _visible &&
        (widget.authorized?.call() ?? true);
    try {
      if (!await _confirm(output, write: write) || !stillAuthorized()) return;
      final sheet = OwnerPinRecoverySheet(
        strings,
        widget.store,
        DateFormat.yMMMd(locale).add_Hm().format(widget.created),
        widget.code,
      );
      switch (output) {
        case _Output.copy:
          if (_android) {
            await platform.call<bool>('copyOwnerPinRecovery', {
              'code': sheet.code,
            });
            if (stillAuthorized()) {
              _authorizedClipboard = true;
            } else {
              await _cleanup(platform, 'clearOwnerPinRecoveryClipboard');
            }
          } else {
            await Clipboard.setData(ClipboardData(text: sheet.code));
          }
          if (stillAuthorized()) _message = 'm572OwnerRecoveryCopied';
        case _Output.email:
          if (kIsWeb) {
            composeBrowserEmail(sheet.subject, sheet.emailBody);
          } else {
            await platform.call<bool>('composeOwnerPinRecoveryEmail', {
              'subject': sheet.subject,
              'body': sheet.emailBody,
            });
          }
        case _Output.print when kIsWeb:
          printBrowserRecovery(sheet.title, sheet.printLines);
        case _Output.download when _android && !write:
          if (_destination case final previous?) {
            _destination = null;
            await _cleanup(platform, 'cancelReportExport', previous);
            if (!stillAuthorized()) return;
          }
          final token = await platform
              .callNullable<String>('chooseReportExport', {
                'displayName': OwnerPinRecoverySheet.filename,
                'mime': 'application/pdf',
              });
          if (token == null) return;
          // SAF intentionally changes focus. Retain only an opaque token and ask
          // the user to confirm the write after returning and revealing the sheet.
          if (!mounted || ModalRoute.isCurrentOf(context) == false) {
            await _cleanup(platform, 'cancelReportExport', token);
            return;
          }
          _destination = token;
          _destinationExpiry = DateTime.now().add(const Duration(minutes: 2));
        default:
          if (write) {
            writing = _destination;
            _destination = null;
            if (writing == null ||
                DateTime.now().isAfter(_destinationExpiry!)) {
              throw StateError('Expired destination');
            }
          }
          bytes = await sheet.pdf();
          if (!stillAuthorized()) return;
          if (kIsWeb) {
            if (output == _Output.share) {
              await shareBrowserRecoveryFile(
                OwnerPinRecoverySheet.filename,
                bytes,
              );
            } else {
              downloadBrowserFile(
                OwnerPinRecoverySheet.filename,
                'application/pdf',
                bytes,
              );
            }
          } else {
            await platform.call<bool>(
              switch (output) {
                _Output.share => 'shareOwnerPinRecovery',
                _Output.print => 'printOwnerPinRecovery',
                _ => 'writeRecoverySheet',
              },
              {'bytes': bytes, 'token': ?writing},
            );
          }
      }
    } on Object {
      if (mounted && _active) _message = 'm572OwnerRecoveryUnavailable';
    } finally {
      if (bytes != null) bytes.fillRange(0, bytes.length, 0);
      if (writing != null) {
        await _cleanup(platform, 'cancelReportExport', writing);
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final locale = Localizations.localeOf(context).languageCode;
    return ScreenPrivacy(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr(context, 'm572OwnerRecoveryTitle'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(widget.store, style: Theme.of(context).textTheme.titleMedium),
          Text(DateFormat.yMMMd(locale).add_Hm().format(widget.created)),
          const SizedBox(height: 8),
          Text(tr(context, 'm572OwnerRecoveryPurpose')),
          Text(tr(context, 'm572OwnerRecoveryPrivate')),
          if (visible) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  widget.code,
                  key: widget.codeKey,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final (action, supported) in [
                  (_Output.copy, true),
                  (
                    _Output.share,
                    _android || (kIsWeb && browserCanShareRecoveryFile),
                  ),
                  (_Output.print, _android || kIsWeb),
                  (_Output.email, _android || kIsWeb),
                  (_Output.download, _android || kIsWeb),
                ])
                  TextButton(
                    onPressed: _busy || !supported
                        ? null
                        : () => _output(action),
                    child: Text(_action(action)),
                  ),
              ],
            ),
            if (kIsWeb && !browserCanShareRecoveryFile)
              Text(tr(context, 'm572OwnerRecoveryWebShare')),
            if (_destination != null)
              FilledButton.tonal(
                onPressed: _busy
                    ? null
                    : () => _output(_Output.download, write: true),
                child: Text(tr(context, 'm572OwnerRecoverySavePdf')),
              ),
          ] else if (_active)
            TextButton(
              onPressed: _busy ? null : () => setState(() => _shown = true),
              child: Text(tr(context, 'm53SetupShowRecovery')),
            ),
          if (_message case final message?)
            Semantics(liveRegion: true, child: Text(tr(context, message))),
          if (_busy) const LinearProgressIndicator(),
          widget.acknowledgment(visible && !_busy),
        ],
      ),
    );
  }
}
