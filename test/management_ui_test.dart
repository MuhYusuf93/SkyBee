import 'support/pin_keypad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/theme.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/management/presentation/pin_screen.dart';
import 'package:kasir_app/features/management/presentation/pin_boxes.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';

void main() {
  for (final size in [
    const Size(320, 568),
    const Size(1024, 768),
    const Size(568, 320),
  ]) {
    testWidgets(
      'PIN setup ${size.width}x${size.height} text 2x/keyboard/masked/string zero',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.viewInsets = const FakeViewPadding(bottom: 160);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        // Form layout never opens this coordinator. Real actions are covered by
        // SQL and Android UI suites, not by an in-memory success stub.
        final database = DatabaseCoordinator(
          factory: databaseFactoryFfi,
          databasePath: inMemoryDatabasePath,
        );
        final services = AppServices(database);
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<AppServices>.value(value: services),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(services.management),
              ),
            ],
            child: MaterialApp(
              theme: kasirTheme(),
              home: const PinScreen(configure: true),
            ),
          ),
        );
        final pin = find.descendant(
          of: find.byWidgetPredicate(
            (widget) => widget is PinBoxes && widget.label == 'PIN baru',
          ),
          matching: find.byKey(const ValueKey('management-pin-editor')),
        );
        await tester.scrollUntilVisible(
          pin,
          180,
          scrollable: find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await enterPin(tester, pin, '0001');
        await tester.pump();
        final boxes = find.ancestor(of: pin, matching: find.byType(PinBoxes));
        expect(tester.widget<PinBoxes>(boxes).controller.text, '0001');
        expect(
          find.descendant(of: boxes, matching: find.byType(EditableText)),
          findsNothing,
        );
        expect(
          find.descendant(of: boxes, matching: find.text('●')),
          findsNWidgets(4),
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        final toggle = find.text('Tampilkan PIN');
        await tester.scrollUntilVisible(
          toggle,
          180,
          scrollable: find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.tap(toggle);
        await tester.pump();
        await tester.scrollUntilVisible(
          pin,
          -180,
          scrollable: find
              .byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .first,
        );
        // Show PIN updates the cells. Their visual values are excluded from semantics.
        expect(
          find.descendant(of: boxes, matching: find.text('0')),
          findsNWidgets(3),
        );
        expect(
          find.descendant(of: boxes, matching: find.text('1')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await database.close();
      },
    );
  }
}
