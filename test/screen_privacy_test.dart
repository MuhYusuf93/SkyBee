import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/presentation/screen_privacy.dart';

void main() {
  testWidgets('background hides nested sensitive content and its semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ScreenPrivacy(sensitive: false, child: Text('Ordinary fixture')),
              ScreenPrivacy(
                child: ScreenPrivacy(child: Text('Synthetic invitation')),
              ),
            ],
          ),
        ),
      ),
    );

    final ordinary = find.text('Ordinary fixture');
    final secret = find.text('Synthetic invitation');
    expect(ordinary, findsOneWidget);
    expect(secret, findsOneWidget);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(ordinary, findsOneWidget);
    expect(secret, findsNothing);
    expect(find.bySemanticsLabel('Synthetic invitation'), findsNothing);

    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(secret, findsOneWidget);
    semantics.dispose();
  });

  testWidgets('redaction preserves the recovery editor when returning', (
    tester,
  ) async {
    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SensitiveInputPrivacy(
            controllers: [controller],
            child: TextField(controller: controller, obscureText: true),
          ),
        ),
      ),
    );
    final editor = find.byType(TextField);
    await tester.enterText(editor, 'public-fixture-code');
    await tester.pump();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(editor, findsNothing);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(editor, findsOneWidget);
    expect(controller.text, 'public-fixture-code');
    await tester.pumpWidget(const SizedBox());
  });
}
