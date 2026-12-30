import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/appearance_scope.dart';
import 'package:kasir_app/app/skybee_colors.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/features/settings/application/appearance_store.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:kasir_app/features/settings/presentation/appearance_screen.dart';
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:provider/provider.dart';

const previewKey = ValueKey('appearance-draft-preview');

class DisplayMemory implements AppearanceStore {
  AppearancePreferences? value;
  bool fail = false;
  int attempts = 0;

  @override
  Future<AppearancePreferences?> read() async => value;

  @override
  Future<void> write(AppearancePreferences value) async {
    attempts++;
    if (fail) throw StateError('Synthetic disk failure');
    this.value = value;
  }
}

Widget displayHarness(AppearanceController controller, String language) =>
    ChangeNotifierProvider.value(
      value: controller,
      child: Builder(
        builder: (context) => MaterialApp(
          locale: Locale(language),
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: appearanceTheme(context, Brightness.light),
          darkTheme: appearanceTheme(context, Brightness.dark),
          themeMode: appearanceMode(context),
          themeAnimationDuration: Duration.zero,
          builder: appearanceBuilder,
          home: const Scaffold(
            key: ValueKey('appearance-test-home'),
            appBar: _AppearanceActions(),
          ),
        ),
      ),
    );

class _AppearanceActions extends StatelessWidget
    implements PreferredSizeWidget {
  const _AppearanceActions();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) =>
      AppBar(actions: const [AppearanceButton(), LanguageButton()]);
}

Finder paletteTile(AppearancePalette palette) =>
    find.byKey(ValueKey('appearance-palette-${palette.name}'));

Future<void> tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Checks ten themed renders using the actual settings route and its controls.
Future<void> exerciseDisplayMatrix(
  WidgetTester tester, {
  required String language,
  Widget Function(Widget)? wrap,
  Future<void> Function(AppearancePalette, Brightness)? capture,
}) async {
  final memory = DisplayMemory();
  final controller = AppearanceController(memory);
  await controller.load();
  addTearDown(controller.dispose);
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  final semantics = tester.ensureSemantics();
  try {
    final harness = displayHarness(controller, language);
    await tester.pumpWidget(wrap?.call(harness) ?? harness);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AppearanceButton));
    await tester.pumpAndSettle();
    expect(find.byType(AppearanceScreen), findsOneWidget);
    expect(find.byType(RadioListTile<AppearancePalette>), findsNWidgets(5));

    for (final brightness in Brightness.values) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await tester.pumpAndSettle();
      for (final palette in AppearancePalette.values) {
        final choice = paletteTile(palette);
        await tapVisible(tester, choice);
        expect(
          tester.widget<RadioListTile<AppearancePalette>>(choice).selected,
          isTrue,
        );
        expect(
          tester
              .getSemantics(choice)
              .getSemanticsData()
              .flagsCollection
              .isChecked,
          CheckedState.isTrue,
        );
        final preview = find.byKey(previewKey);
        await tester.ensureVisible(preview);
        await tester.pumpAndSettle();
        final previewBody = find.descendant(
          of: preview,
          matching: find.byType(SkyBeeStatus),
        );
        final applied = Theme.of(tester.element(previewBody));
        expect(applied.brightness, brightness);
        expect(
          applied.colorScheme.primary,
          paletteColors(palette, brightness).primary,
        );
        expect(
          tester.widget<SkyBeeStatus>(previewBody).colors,
          (brightness == Brightness.light
                  ? SkyBeeColors.light
                  : SkyBeeColors.dark)
              .success,
        );
        final example = find.descendant(
          of: preview,
          matching: find.text(
            language == 'id' ? 'Contoh tombol' : 'Example button',
          ),
        );
        expect(example, findsOneWidget);
        final data = tester.getSemantics(example).getSemanticsData();
        expect(data.flagsCollection.isButton, isFalse);
        expect(data.hasAction(SemanticsAction.tap), isFalse);
        expect(
          tester.takeException(),
          isNull,
          reason: '$language $brightness $palette',
        );
        await capture?.call(palette, brightness);
      }
    }
    final example = find.text(
      language == 'id' ? 'Contoh tombol' : 'Example button',
    );
    final originalScale = MediaQuery.textScalerOf(
      tester.element(example),
    ).scale(16);
    await tapVisible(
      tester,
      find.byType(DropdownButtonFormField<AppearanceFont>),
    );
    final large = find
        .text(
          localizedMessage(
            lookupAppLocalizations(Locale(language)),
            'appearanceLarge',
          ),
        )
        .last;
    await tapVisible(tester, large);
    expect(
      MediaQuery.textScalerOf(tester.element(example)).scale(16),
      closeTo(originalScale * 1.15, .01),
    );
    expect(memory.attempts, 0);
    expect(controller.preferences.palette, AppearancePalette.emerald);
    expect(find.byType(AppearanceScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  } finally {
    semantics.dispose();
  }
}
