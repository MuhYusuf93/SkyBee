import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/localization.dart';

/// Hardware activation cannot distinguish a keyboard from a HID scanner. Leave
/// focus traversal, text editing in other fields, pointer and semantics intact.
class PinKeyIsolation extends StatelessWidget {
  const PinKeyIsolation({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: (_, event) {
      if (!enabled) return KeyEventResult.ignored;
      return switch (event.logicalKey) {
        // A name or recovery-phrase field can still receive a space via IME.
        LogicalKeyboardKey.space => KeyEventResult.skipRemainingHandlers,
        LogicalKeyboardKey.enter ||
        LogicalKeyboardKey.numpadEnter ||
        LogicalKeyboardKey.gameButtonA ||
        LogicalKeyboardKey.select => KeyEventResult.handled,
        _ => KeyEventResult.ignored,
      };
    },
    child: child,
  );
}

/// The four cells have no EditableText or IME connection. Only pointer and
/// accessibility activation of the app keypad can add or delete a digit.
class PinBoxes extends StatefulWidget {
  const PinBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.enabled,
    required this.visible,
    required this.onChanged,
    this.onSubmitted,
    this.autoSubmit = false,
  }) : assert(!autoSubmit || onSubmitted != null);

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final bool enabled, visible;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autoSubmit;

  static final _validPin = RegExp(r'^[0-9]{4}$');
  static bool isComplete(String value) => _validPin.hasMatch(value);

  @override
  State<PinBoxes> createState() => _PinBoxesState();
}

class _PinBoxesState extends State<PinBoxes> with WidgetsBindingObserver {
  Timer? _pending;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _active = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_cancelPending);
  }

  void _cancelPending() => _pending?.cancel();

  void _edit({String? digit}) {
    if (!_active ||
        !widget.enabled ||
        ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    final old = widget.controller.text;
    if (digit == null ? old.isEmpty : old.length >= 4) return;
    final pin = digit == null ? old.substring(0, old.length - 1) : '$old$digit';
    widget.controller.text = pin;
    widget.onChanged(pin);
    if (!widget.autoSubmit || !PinBoxes.isComplete(pin)) return;
    // Keep the correction window. A subsequent edit, route cover, background
    // transition, or disabled form invalidates this one automatic attempt.
    _pending = Timer(const Duration(milliseconds: 200), () {
      if (mounted &&
          _active &&
          widget.enabled &&
          widget.autoSubmit &&
          ModalRoute.of(context)?.isCurrent != false &&
          widget.controller.text == pin) {
        widget.onSubmitted!(pin);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) _cancelPending();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (!_active) _cancelPending();
  }

  @override
  void didUpdateWidget(PinBoxes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || !widget.autoSubmit) _cancelPending();
    if (oldWidget.controller != widget.controller) {
      _cancelPending();
      oldWidget.controller.removeListener(_cancelPending);
      widget.controller.addListener(_cancelPending);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelPending();
    widget.controller.removeListener(_cancelPending);
    super.dispose();
  }

  Widget _digit(int digit) => OutlinedButton(
    key: ValueKey('pin-key-$digit'),
    onPressed: widget.enabled ? () => _edit(digit: '$digit') : null,
    child: Text('$digit'),
  );

  @override
  Widget build(BuildContext context) => PinKeyIsolation(
    child: Focus(
      focusNode: widget.focusNode,
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.controller, widget.focusNode]),
        builder: (context, _) {
          final colors = Theme.of(context).colorScheme;
          final pin = widget.controller.text;
          final count = pin.length.clamp(0, 4);
          final expanded = widget.focusNode.hasFocus;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                label: widget.label,
                value: '$count/4',
                hint: tr(context, 'm572PinKeypadHint'),
                button: true,
                enabled: widget.enabled,
                expanded: expanded,
                child: InkWell(
                  key: const ValueKey('management-pin-editor'),
                  canRequestFocus: false,
                  excludeFromSemantics: false,
                  onTap: widget.enabled ? widget.focusNode.requestFocus : null,
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.label),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            for (var i = 0; i < 4; i++)
                              Expanded(
                                child: Container(
                                  height: 48,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: expanded && i == count.clamp(0, 3)
                                          ? colors.primary
                                          : colors.outline,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    i >= count
                                        ? ''
                                        : widget.visible
                                        ? pin[i]
                                        : '●',
                                    style: const TextStyle(fontSize: 24),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (expanded) ...[
                const SizedBox(height: 8),
                for (var row = 0; row < 4; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 3; col++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: row < 3
                                ? _digit(3 * row + col + 1)
                                : switch (col) {
                                    0 => const SizedBox.shrink(),
                                    1 => _digit(0),
                                    _ => IconButton.outlined(
                                      key: const ValueKey('pin-key-delete'),
                                      tooltip: tr(
                                        context,
                                        'm572PinDeleteDigit',
                                      ),
                                      onPressed: widget.enabled && count > 0
                                          ? () => _edit()
                                          : null,
                                      icon: const Icon(
                                        Icons.backspace_outlined,
                                      ),
                                    ),
                                  },
                          ),
                        ),
                    ],
                  ),
              ],
            ],
          );
        },
      ),
    ),
  );
}
