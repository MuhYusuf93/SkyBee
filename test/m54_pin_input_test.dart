import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/management/presentation/pin_boxes.dart';

import 'support/pin_keypad.dart';

void main() {
  late TextEditingController pin;
  late FocusNode focus, submitFocus;
  late List<String> submitted;
  late int manualCalls;

  setUp(() {
    pin = TextEditingController();
    focus = FocusNode();
    submitFocus = FocusNode();
    submitted = [];
    manualCalls = 0;
  });
  tearDown(() {
    pin.dispose();
    focus.dispose();
    submitFocus.dispose();
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PinKeyIsolation(
          child: Scaffold(
            body: ListView(
              children: [
                PinBoxes(
                  controller: pin,
                  focusNode: focus,
                  label: 'PIN',
                  enabled: true,
                  visible: false,
                  autoSubmit: true,
                  onChanged: (_) {},
                  onSubmitted: submitted.add,
                ),
                FilledButton(
                  focusNode: submitFocus,
                  onPressed: () => manualCalls++,
                  child: const Text('Unlock'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(pinEditor);
    await tester.pump();
  }

  Future<void> tapKey(WidgetTester tester, String digit) async {
    await tester.tap(find.byKey(ValueKey('pin-key-$digit')));
    await tester.pump();
  }

  testWidgets('rapid repeated digits stay bounded and delete one cell', (
    tester,
  ) async {
    await open(tester);
    for (var i = 0; i < 9; i++) {
      await tapKey(tester, '7');
    }
    expect(pin.text, '7777');
    expect(find.text('●'), findsNWidgets(4));
    await tapKey(tester, 'delete');
    expect(pin.text, '777');
    expect(find.text('●'), findsNWidgets(3));
    await tester.pump(const Duration(milliseconds: 201));
    expect(submitted, isEmpty);
    await tapKey(tester, '7');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await tester.pump(const Duration(milliseconds: 201));
    expect(submitted, ['7777']);
    await tapKey(tester, '8');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 201));
    expect(submitted, ['7777']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('HID barcode and IME input cannot supply PIN or press submit', (
    tester,
  ) async {
    await open(tester);
    for (final keys in [
      List.filled(4, LogicalKeyboardKey.digit7),
      [
        ...List.filled(4, LogicalKeyboardKey.numpad7),
        LogicalKeyboardKey.numpad8,
      ],
    ]) {
      for (final key in keys) {
        await tester.sendKeyEvent(key);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
      await tester.pump(const Duration(milliseconds: 201));
    }
    expect(find.byType(EditableText), findsNothing);
    expect(tester.testTextInput.hasAnyClients, isFalse);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: '777789012'),
    );
    await tester.pump();
    expect(pin.text, isEmpty);
    expect(submitted, isEmpty);

    submitFocus.requestFocus();
    await tester.pump();
    expect(submitFocus.hasFocus, isTrue);
    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.numpadEnter,
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.select,
    ]) {
      await tester.sendKeyEvent(key);
    }
    expect(manualCalls, 0);
    await tester.tap(find.text('Unlock'));
    expect(manualCalls, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('accessibility action can enter a digit without a text client', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await open(tester);
      final digit = tester.getSemantics(
        find.byKey(const ValueKey('pin-key-7')),
      );
      digit.owner!.performAction(digit.id, SemanticsAction.tap);
      await tester.pump();
      expect(pin.text, '7');
      expect(find.text('●'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('a covered route cannot dispatch the pending PIN', (
    tester,
  ) async {
    await open(tester);
    await enterPin(tester, pinEditor, '7777');
    final controller = Navigator.of(tester.element(pinEditor));
    controller.push<void>(MaterialPageRoute(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 201));
    expect(submitted, isEmpty);
    controller.pop();
    await tester.pumpAndSettle();
    expect(submitted, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
