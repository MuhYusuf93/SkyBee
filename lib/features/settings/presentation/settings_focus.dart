import 'package:flutter/material.dart';

/// Carries a one-time scroll target through an ordinary settings route.
class SettingsFocus extends InheritedWidget {
  const SettingsFocus({super.key, required this.target, required super.child});
  final String target;

  static String? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsFocus>()?.target;

  @override
  bool updateShouldNotify(SettingsFocus oldWidget) =>
      target != oldWidget.target;
}

/// Editors keep their ordinary state and can expose a stable section to search.
class SettingsAnchor extends StatefulWidget {
  const SettingsAnchor({super.key, required this.id, required this.child});
  final String id;
  final Widget child;

  @override
  State<SettingsAnchor> createState() => _SettingsAnchorState();
}

class _SettingsAnchorState extends State<SettingsAnchor> {
  bool presented = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (presented || SettingsFocus.of(context) != widget.id) return;
    presented = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.10);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
