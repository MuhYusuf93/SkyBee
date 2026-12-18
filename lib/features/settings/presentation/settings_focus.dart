import 'package:flutter/material.dart';

/// Holds one scroll request for the whole editor, including conditional
/// controls built later by the editor's own authorized state.
class SettingsFocus extends StatefulWidget {
  const SettingsFocus({super.key, required this.target, required this.child});
  final String target;
  final Widget child;

  static _FocusScope? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FocusScope>();

  static String? of(BuildContext context) => _of(context)?.target;

  @override
  State<SettingsFocus> createState() => _SettingsFocusState();
}

class _SettingsFocusState extends State<SettingsFocus> {
  bool _presented = false;

  @override
  void didUpdateWidget(SettingsFocus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _presented = false;
  }

  bool _claim(String target) {
    if (_presented || target != widget.target) return false;
    _presented = true;
    return true;
  }

  @override
  Widget build(BuildContext context) =>
      _FocusScope(widget.target, _claim, child: widget.child);
}

class _FocusScope extends InheritedWidget {
  const _FocusScope(this.target, this.claim, {required super.child});
  final String target;
  final bool Function(String) claim;

  @override
  bool updateShouldNotify(_FocusScope oldWidget) => target != oldWidget.target;
}

/// Exposes a real control or an explicit prerequisite inside a scrollable
/// editor. Navigation scrolls after layout and never requests input focus.
class SettingsAnchor extends StatefulWidget {
  const SettingsAnchor({
    super.key,
    required this.id,
    this.enabled = true,
    required this.child,
  });
  final String id;
  final bool enabled;
  final Widget child;

  @override
  State<SettingsAnchor> createState() => _SettingsAnchorState();
}

class _SettingsAnchorState extends State<SettingsAnchor> {
  void _schedule() {
    final scope = SettingsFocus._of(context);
    final id = widget.id;
    if (!widget.enabled || scope == null || scope.target != id) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.enabled || widget.id != id) return;
      if (context.findRenderObject() case final RenderBox box
          when box.attached && box.hasSize && box.size.height > 0) {
        if (scope.claim(id)) Scrollable.ensureVisible(context, alignment: 0.10);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(SettingsAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.enabled != widget.enabled) {
      _schedule();
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
