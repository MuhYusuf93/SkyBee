import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../features/settings/application/appearance_store.dart';
import '../features/settings/presentation/appearance_controller.dart';

class AppearanceScope extends StatefulWidget {
  const AppearanceScope({super.key, required this.child});
  final Widget child;
  @override
  State<AppearanceScope> createState() => _AppearanceScopeState();
}

class _AppearanceScopeState extends State<AppearanceScope>
    with WidgetsBindingObserver {
  late final controller = AppearanceController(const PlatformAppearanceStore());
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(controller.load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    controller.setActive(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider.value(value: controller, child: widget.child);
}

ThemeMode appearanceMode(BuildContext context) =>
    context.watch<AppearanceController?>()?.mode ?? ThemeMode.dark;
Widget appearanceBuilder(BuildContext context, Widget? child) {
  final controller = context.watch<AppearanceController?>();
  if (controller == null) return child ?? const SizedBox.shrink();
  final media = MediaQuery.of(context);
  final source = media.textScaler;
  return MediaQuery(
    data: media.copyWith(
      textScaler: AppearanceTextScaler(
        source is AppearanceTextScaler ? source.system : source,
        controller.preferences.fontFactor,
      ),
    ),
    child: child ?? const SizedBox.shrink(),
  );
}
