import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/presentation/delayed_operation_status.dart';
import 'package:kasir_app/l10n/app_localizations.dart';

void main() {
  for (final language in ['id', 'en']) {
    testWidgets(
      'visible delayed status in $language at narrow width and 2× text',
      (tester) async {
        tester.view
          ..physicalSize = const Size(560, 1080)
          ..devicePixelRatio = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        late StateSetter update;
        late AppLocalizations labels;
        late BuildContext page;
        var active = false, writing = false, reducedMotion = true;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                page = context;
                labels = AppLocalizations.of(context)!;
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: reducedMotion,
                    textScaler: TextScaler.linear(2),
                  ),
                  child: Scaffold(
                    body: DelayedOperationStatus(
                      active: active,
                      label: writing
                          ? labels.operationWritingReport
                          : labels.operationPreparingReport,
                    ),
                  ),
                );
              },
            ),
          ),
        );
        update(() => active = true);
        await tester.pump();
        final live = tester.binding is LiveTestWidgetsFlutterBinding;
        await tester.pump(Duration(milliseconds: live ? 50 : 399));
        expect(find.text(labels.operationPreparingReport), findsNothing);
        await tester.pump(Duration(milliseconds: live ? 400 : 1));
        expect(find.text(labels.operationPreparingReport), findsOneWidget);
        expect(
          find.bySemanticsLabel(labels.operationPreparingReport),
          findsOneWidget,
        );
        expect(find.byType(LinearProgressIndicator), findsNothing);
        update(() {
          writing = true;
          reducedMotion = false;
        });
        await tester.pump();
        expect(find.text(labels.operationWritingReport), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        final cover = Navigator.of(page).push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Fixture cover')),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(labels.operationWritingReport, skipOffstage: false),
          findsNothing,
        );
        Navigator.of(page).pop();
        await cover;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        update(() => active = false);
        await tester.pump();
        expect(find.text(labels.operationWritingReport), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
