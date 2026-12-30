import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/appearance_scope.dart';
import 'package:kasir_app/features/settings/application/appearance_store.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:kasir_app/features/settings/presentation/appearance_screen.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:provider/provider.dart';

/// Opens the real device settings directly for the focused physical check.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isAndroid ||
      !const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED')) {
    throw StateError('Isolated Android package required');
  }
  final serial = DateTime.now().microsecondsSinceEpoch;
  final controller = AppearanceController(
    PlatformAppearanceStore(
      KasirPlatform(fixtureNamespace: 'test-m51-$serial'),
    ),
  );
  await controller.load();
  runApp(
    ChangeNotifierProvider.value(
      value: controller,
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: appearanceTheme(context, Brightness.light),
          darkTheme: appearanceTheme(context, Brightness.dark),
          themeMode: appearanceMode(context),
          builder: appearanceBuilder,
          debugShowCheckedModeBanner: false,
          home: const AppearanceScreen(),
        ),
      ),
    ),
  );
}
