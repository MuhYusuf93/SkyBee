import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/skybee_colors.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';
import 'package:kasir_app/features/settings/presentation/appearance_screen.dart';
import 'package:kasir_app/features/settings/presentation/language_button.dart';
import 'package:kasir_app/l10n/localization.dart';

import 'support/m561_appearance_cases.dart';

double contrast(Color a, Color b) {
  final values = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (values.last + .05) / (values.first + .05);
}

void main() {
  const captureDirectory = String.fromEnvironment('M561_CAPTURE_DIR');
  const fontDirectory = String.fromEnvironment('M561_TEST_FONT_DIR');

  testWidgets('the standalone package alone does not enable sample screens', (
    tester,
  ) async {
    const channel = MethodChannel('kasir_app/skybee_demo');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {
        'package': 'com.example.kasir_app.skybee',
        'debuggable': true,
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await isDocumentationBuild(), isFalse);
  });

  testWidgets('capture the ten appearance previews', (tester) async {
    await tester.runAsync(() async {
      for (final (font, files) in [
        (
          'Roboto',
          ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf'],
        ),
        ('MaterialIcons', ['materialicons-regular.otf']),
      ]) {
        final loader = FontLoader(font);
        for (final file in files) {
          loader.addFont(
            File(
              '$fontDirectory/$file',
            ).readAsBytes().then(ByteData.sublistView),
          );
        }
        await loader.load();
      }
    });
    tester.view.physicalSize = const Size(420, 730);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    await exerciseDisplayMatrix(
      tester,
      language: 'id',
      wrap: (child) => RepaintBoundary(key: boundary, child: child),
      capture: (palette, brightness) async {
        final paint =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await paint.toImage();
          try {
            final png = (await image.toByteData(format: ImageByteFormat.png))!;
            await File(
              '$captureDirectory/${palette.name}-${brightness.name}.png',
            ).writeAsBytes(png.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      },
    );
  }, skip: captureDirectory.isEmpty);

  test('all ten themes pass text, status, focus, outline and chart checks', () {
    expect(AppearancePalette.values, hasLength(5));
    for (final brightness in Brightness.values) {
      final primary = <Color>{};
      for (final palette in AppearancePalette.values) {
        final theme = kasirTheme(brightness: brightness, palette: palette);
        final scheme = theme.colorScheme;
        final roles = theme.extension<SkyBeeColors>()!;
        expect(
          identical(
            theme,
            kasirTheme(brightness: brightness, palette: palette),
          ),
          isTrue,
        );
        primary.add(scheme.primary);
        final surfaces = [
          theme.scaffoldBackgroundColor,
          scheme.surfaceContainerLow,
          scheme.surface,
          scheme.surfaceContainerHigh,
          scheme.surfaceContainerHighest,
        ];
        expect(surfaces.toSet(), hasLength(5));
        for (final surface in surfaces) {
          expect(
            contrast(scheme.onSurface, surface),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            contrast(scheme.onSurfaceVariant, surface),
            greaterThanOrEqualTo(4.5),
          );
          expect(contrast(scheme.outline, surface), greaterThanOrEqualTo(3));
          expect(contrast(scheme.primary, surface), greaterThanOrEqualTo(3));
          expect(
            contrast(roles.warning.ink, surface),
            greaterThanOrEqualTo(4.5),
          );
          expect(contrast(scheme.error, surface), greaterThanOrEqualTo(4.5));
          for (final series in roles.chart) {
            expect(contrast(series, surface), greaterThanOrEqualTo(3));
          }
        }
        for (final pair in [
          (scheme.primary, scheme.onPrimary),
          (scheme.primaryContainer, scheme.onPrimaryContainer),
          (scheme.secondaryContainer, scheme.onSecondaryContainer),
          (scheme.inverseSurface, scheme.onInverseSurface),
          (scheme.inverseSurface, scheme.inversePrimary),
          (scheme.error, scheme.onError),
          for (final role in [
            roles.success,
            roles.warning,
            roles.danger,
            roles.information,
            roles.neutral,
          ])
            (role.surface, role.ink),
        ]) {
          expect(
            contrast(pair.$1, pair.$2),
            greaterThanOrEqualTo(4.5),
            reason: '$brightness $palette $pair',
          );
        }
        final backupWarning = Color.alphaBlend(
          scheme.error.withValues(
            alpha: brightness == Brightness.dark ? .14 : .10,
          ),
          scheme.surfaceContainerLow,
        );
        expect(
          contrast(scheme.onSurface, backupWarning),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          roles,
          same(kasirTheme(brightness: brightness).extension<SkyBeeColors>()),
        );
      }
      expect(primary, hasLength(5));
    }
  });

  for (final language in ['id', 'en']) {
    testWidgets(
      'ten appearance combinations at 320 logical px and 2x ($language)',
      (tester) async {
        tester.view.physicalSize = const Size(320, 760);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await exerciseDisplayMatrix(tester, language: language);
      },
    );
  }

  testWidgets(
    'public language shortcut discards drafts, retains a failed draft and saves once',
    (tester) async {
      final memory = DisplayMemory();
      final controller = AppearanceController(memory);
      await controller.load();
      addTearDown(controller.dispose);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(displayHarness(controller, 'en'));
      await tester.pumpAndSettle();
      final home = find.byKey(
        const ValueKey('appearance-test-home'),
        skipOffstage: false,
      );
      final before = tester.element(home);

      Future<void> fromLanguage() async {
        await tester.tap(find.byType(LanguageButton));
        await tester.pumpAndSettle();
        final button = tester.element(find.byType(LanguageButton));
        final label = tr(button, 'appearanceTitle');
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await fromLanguage();
      await tapVisible(tester, paletteTile(AppearancePalette.plum));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(memory.attempts, 0);
      await fromLanguage();
      expect(
        tester
            .widget<RadioListTile<AppearancePalette>>(
              paletteTile(AppearancePalette.emerald),
            )
            .selected,
        isTrue,
      );
      await tapVisible(tester, paletteTile(AppearancePalette.goldenHoney));
      final save = find.byKey(const ValueKey('appearance-save'));
      memory.fail = true;
      await tapVisible(tester, save);
      expect(memory.attempts, 1);
      expect(controller.preferences.palette, AppearancePalette.emerald);
      expect(
        tester
            .widget<RadioListTile<AppearancePalette>>(
              paletteTile(AppearancePalette.goldenHoney),
            )
            .selected,
        isTrue,
      );
      expect(
        find.text('Appearance could not be saved. Try again.'),
        findsOneWidget,
      );
      memory.fail = false;
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(memory.attempts, 2);
      expect(memory.value!.palette, AppearancePalette.goldenHoney);
      expect(
        Theme.of(
          tester.element(find.byType(AppearanceScreen)),
        ).colorScheme.primary,
        paletteColors(AppearancePalette.goldenHoney, Brightness.light).primary,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.element(home), same(before));
    },
  );
}
