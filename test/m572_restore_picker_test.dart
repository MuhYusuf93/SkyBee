import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/onboarding/presentation/onboarding_restore_screen.dart';
import 'package:kasir_app/l10n/localization.dart';

void main() {
  sqfliteFfiInit();
  testWidgets(
    'native restore asks for the credential selected by the archive',
    (tester) async {
      final directory = await tester.runAsync(
        () => Directory.systemTemp.createTemp('kasir_m572_picker_'),
      );
      final database = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${directory!.path}/fixture.db',
      );
      final app = AppServices(database);
      final messenger = tester.binding.defaultBinaryMessenger;
      const platform = MethodChannel('kasir_app/platform');
      File? imported;
      String? source = 'SKYBEE-KASIR/1/A\nsynthetic header only';
      messenger.setMockMethodCallHandler(platform, (call) async {
        if (call.method != 'pickImport') {
          throw PlatformException(code: 'unexpected_fixture_call');
        }
        final value = source;
        if (value == null) return null;
        final file = File(call.arguments['path'] as String);
        imported = await file.writeAsString(value);
        return file.path;
      });

      Future<void> settleUntil(bool Function() ready) async {
        final watch = Stopwatch()..start();
        while (!ready() && watch.elapsed < const Duration(seconds: 15)) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(ready(), isTrue);
      }

      try {
        await tester.runAsync(() => app.onboarding.load(forWizard: true));
        await tester.pumpWidget(
          Provider.value(
            value: app,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('id'),
              home: OnboardingRestoreScreen(
                onRestored: () =>
                    fail('A header-only fixture cannot be restored'),
                fromDrive: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final screen = tester.element(find.byType(OnboardingRestoreScreen));
        final choose = find.widgetWithText(
          OutlinedButton,
          tr(screen, 'm5ChooseArchive'),
        );
        final preview = find.widgetWithText(
          FilledButton,
          tr(screen, 'm572PreviewRestore'),
        );
        final input = find.byType(TextField);

        Future<void> select() async {
          await tester.tap(choose);
          await tester.pump();
          await settleUntil(
            () => tester.widget<OutlinedButton>(choose).onPressed != null,
          );
        }

        expect(input, findsNothing);
        await select();
        expect(input, findsOneWidget);
        expect(
          tester.widget<TextField>(input).decoration!.labelText,
          'Kode pemulihan Backup Aman',
        );
        expect(tester.widget<FilledButton>(preview).onPressed, isNull);
        final first = imported!;

        source = null;
        await select();
        expect(
          input,
          findsOneWidget,
          reason: 'Picker cancellation retains selection',
        );
        expect(await tester.runAsync(first.exists), isTrue);

        source = 'SKYBEE-KASIR/1/B\nsynthetic header only';
        await select();
        expect(input, findsNothing);
        expect(tester.widget<FilledButton>(preview).onPressed, isNotNull);
        expect(await tester.runAsync(first.exists), isFalse);

        source = 'unsupported archive';
        await select();
        expect(input, findsNothing);
        expect(preview, findsNothing);
        expect(
          find.text(tr(screen, 'archiveCannotBeValidated')),
          findsOneWidget,
        );
        expect(await tester.runAsync(() => app.onboarding.needed), isTrue);
      } finally {
        await tester.pumpWidget(const SizedBox());
        messenger.setMockMethodCallHandler(platform, null);
        await tester.runAsync(() async {
          await database.close();
          await directory.delete(recursive: true);
        });
      }
    },
  );
}
