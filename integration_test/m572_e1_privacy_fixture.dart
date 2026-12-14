import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kasir_app/core/presentation/screen_privacy.dart';

const _window = MethodChannel('kasir_app/window_probe');
const _ordinary = Color(0xff157d57);
const _credential = Color(0xffb019a5);
const _overlay = Color(0xffe36a22);
final _navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      await _window.invokeMethod<bool>('secureFlag') != false) {
    throw StateError('Expected a capturable isolated integration window');
  }
  runApp(
    MaterialApp(
      navigatorKey: _navigator,
      home: const _FixturePage(label: 'Ordinary fixture', color: _ordinary),
    ),
  );
  var stage = 0;
  var busy = false;
  Timer.periodic(const Duration(milliseconds: 120), (_) async {
    if (busy || stage == 5 || _navigator.currentState == null) return;
    busy = true;
    try {
      final target = await _window.invokeMethod<int>('privacyFixtureStage');
      if (target != stage + 1) return;
      final navigator = _navigator.currentState!;
      if (!navigator.mounted) return;
      switch (++stage) {
        case 1:
          _openCredential(navigator);
        case 2:
          _openOverlay(navigator.context);
        case 3:
        case 4:
          navigator.pop();
        case 5:
          unawaited(
            navigator.push(
              MaterialPageRoute<void>(builder: (_) => const _FixtureEditor()),
            ),
          );
      }
      debugPrint('E1_PRIVACY_STAGE $stage');
    } finally {
      busy = false;
    }
  });
}

void _openCredential(NavigatorState navigator) => unawaited(
  navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => const _FixturePage(
        label: 'Synthetic recovery credential',
        color: _credential,
      ),
    ),
  ),
);

void _openOverlay(BuildContext context) => unawaited(
  showDialog<void>(
    context: context,
    builder: (_) => const ScreenPrivacy(
      child: AlertDialog(
        backgroundColor: _overlay,
        title: Text('Synthetic invitation overlay'),
        content: CloseButton(),
      ),
    ),
  ),
);

class _FixturePage extends StatelessWidget {
  const _FixturePage({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => ScreenPrivacy(
    sensitive: color != _ordinary,
    child: Scaffold(
      backgroundColor: color,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label),
              if (color == _ordinary)
                FilledButton(
                  onPressed: () => _openCredential(Navigator.of(context)),
                  child: const Text('Open synthetic credential'),
                )
              else ...[
                if (color == _credential)
                  FilledButton(
                    onPressed: () => _openOverlay(context),
                    child: const Text('Open synthetic overlay'),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Leave synthetic credential'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _FixtureEditor extends StatefulWidget {
  const _FixtureEditor();

  @override
  State<_FixtureEditor> createState() => _FixtureEditorState();
}

class _FixtureEditorState extends State<_FixtureEditor> {
  final _focus = FocusNode();
  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_whenFocused);
  }

  void _whenFocused() {
    if (!_focus.hasFocus) return;
    _focus.removeListener(_whenFocused);
    unawaited(_verifyFirstInput());
  }

  Future<void> _verifyFirstInput() async {
    final binding = WidgetsBinding.instance;
    await binding.endOfFrame;
    if (!mounted || !_focus.hasFocus) throw StateError('Editor never focused');
    _input.text = '7';
    await binding.endOfFrame;
    if (!mounted || !_focus.hasFocus || _input.text != '7') {
      throw StateError('Protection interrupted active input');
    }
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (await _window.invokeMethod<bool>('secureFlag') == true) {
        if (!mounted || !_focus.hasFocus) throw StateError('Editor lost focus');
        debugPrint('E1_PRIVACY_EDITOR PASS');
        return;
      }
    }
    throw StateError('Editor protection was not activated');
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SensitiveInputPrivacy(
        controllers: [_input],
        child: TextField(
          autofocus: true,
          focusNode: _focus,
          controller: _input,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Synthetic editor'),
        ),
      ),
    ),
  );
}
