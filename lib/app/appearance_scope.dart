import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../features/settings/application/appearance_store.dart';
import '../features/settings/presentation/appearance_controller.dart';
import '../features/settings/domain/appearance_preferences.dart';
import 'theme.dart';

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
    context.select((AppearanceController? controller) => controller?.mode) ??
    ThemeMode.system;

ThemeData appearanceTheme(BuildContext context, Brightness brightness) =>
    kasirTheme(
      brightness: brightness,
      palette: context.select(
        (AppearanceController? controller) =>
            controller?.preferences.palette ?? AppearancePalette.emerald,
      ),
    );

Widget appearanceBuilder(BuildContext context, Widget? child) {
  final factor = context.select(
    (AppearanceController? controller) => controller?.preferences.fontFactor,
  );
  if (factor == null) return child ?? const SizedBox.shrink();
  final media = MediaQuery.of(context);
  final source = media.textScaler;
  return MediaQuery(
    data: media.copyWith(
      textScaler: AppearanceTextScaler(
        source is AppearanceTextScaler ? source.system : source,
        factor,
      ),
    ),
    child: child ?? const SizedBox.shrink(),
  );
}
