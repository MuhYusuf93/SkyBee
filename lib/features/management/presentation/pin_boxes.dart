import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import '../../../l10n/localization.dart';

/// One obscured logical editor supports paste/selection/backspace and native
/// accessibility. The four visual cells never expose individual digit semantics.
class PinBoxes extends StatefulWidget {
  const PinBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.enabled,
    required this.visible,
    required this.onChanged,
    required this.onSubmitted,
    this.autoSubmit = false,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final bool enabled, visible;
  final ValueChanged<String> onChanged, onSubmitted;
  final bool autoSubmit;
  static final _validPin = RegExp(r'^[0-9]{4}$');
  static bool isComplete(String value) => _validPin.hasMatch(value);
  @override
  State<PinBoxes> createState() => _PinBoxesState();
}

class _PinBoxesState extends State<PinBoxes> {
  Timer? _pending;
  String? _submitted;
  late TextEditingValue _previous;

  @override
  void initState() {
    super.initState();
    _previous = widget.controller.value;
    widget.controller.addListener(_editingChanged);
  }

  void _editingChanged() {
    final value = widget.controller.value;
    final textChanged = value.text != _previous.text;
    final compositionChanged = value.composing != _previous.composing;
    _previous = value;
    if (!textChanged && !compositionChanged) return;
    if (textChanged) _submitted = null;
    _pending?.cancel();
    // Wedges can deliver commitText or individual edits. Keep the WHOLE input:
    // length limiting would authenticate the first four digits of a barcode.
    // This settling interval is not source identification; a four-digit wedge
    // and a human PIN remain indistinguishable and use the same attempt limits.
    if (widget.autoSubmit) _schedule();
  }

  void _schedule() {
    final value = widget.controller.value;
    if (!widget.enabled ||
        !PinBoxes.isComplete(value.text) ||
        !value.composing.isCollapsed ||
        _submitted == value.text ||
        _pending?.isActive == true) {
      return;
    }
    _pending = Timer(const Duration(milliseconds: 200), () {
      if (mounted && widget.controller.text == value.text) _submit(value.text);
    });
  }

  void _submit(String value) {
    if (widget.enabled &&
        widget.controller.text == value &&
        widget.controller.value.composing.isCollapsed &&
        PinBoxes.isComplete(value) &&
        (!widget.autoSubmit || _submitted != value) &&
        (ModalRoute.of(context)?.isCurrent ?? true)) {
      if (widget.autoSubmit) _submitted = value;
      widget.onSubmitted(value);
    }
  }

  @override
  void didUpdateWidget(PinBoxes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || oldWidget.controller != widget.controller) {
      _pending?.cancel();
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_editingChanged);
      _previous = widget.controller.value;
      _submitted = null;
      widget.controller.addListener(_editingChanged);
    }
  }

  @override
  void dispose() {
    _pending?.cancel();
    widget.controller.removeListener(_editingChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.controller, widget.focusNode]),
    builder: (context, _) {
      final colors = Theme.of(context).colorScheme;
      final editor = widget.controller.value;
      final invalid =
          editor.text.isNotEmpty &&
          (editor.text.length > 4 || RegExp(r'\D').hasMatch(editor.text));
      final active =
          (editor.selection.extentOffset < 0
                  ? editor.text.length
                  : editor.selection.extentOffset)
              .clamp(0, 3);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: Text(widget.label)),
          const SizedBox(height: 6),
          SizedBox(
            height: 54,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Semantics(
                    label: widget.label,
                    child: TextField(
                      key: const ValueKey('management-pin-editor'),
                      controller: widget.controller,
                      focusNode: widget.focusNode,
                      enabled: widget.enabled,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      enableSuggestions: false,
                      autocorrect: false,
                      maxLength: 4,
                      maxLengthEnforcement: MaxLengthEnforcement.none,
                      style: const TextStyle(color: Colors.transparent),
                      cursorColor: Colors.transparent,
                      decoration:
                          const InputDecoration.collapsed(
                            hintText: '',
                            filled: false,
                          ).copyWith(
                            counterText: '',
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                      onTapOutside: (_) => widget.focusNode.unfocus(),
                      onChanged: widget.onChanged,
                      onEditingComplete: widget.autoSubmit ? () {} : null,
                      onSubmitted: widget.autoSubmit
                          ? (_) => _schedule()
                          : _submit,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          for (var i = 0; i < 4; i++)
                            Expanded(
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color:
                                      widget.focusNode.hasFocus && active == i
                                      ? Color.alphaBlend(
                                          colors.primary.withValues(alpha: .09),
                                          colors.surface,
                                        )
                                      : colors.surface,
                                  border: Border.all(
                                    color:
                                        widget.focusNode.hasFocus && active == i
                                        ? colors.primary
                                        : colors.outline,
                                    width:
                                        widget.focusNode.hasFocus && active == i
                                        ? 2
                                        : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  i >= editor.text.length
                                      ? ''
                                      : widget.visible
                                      ? editor.text[i]
                                      : '●',
                                  style: const TextStyle(fontSize: 24),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (invalid)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                tr(context, 'pinMustContainFourDigits'),
                style: TextStyle(color: colors.error),
              ),
            ),
        ],
      );
    },
  );
}
