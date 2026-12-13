import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/management/presentation/pin_boxes.dart';

final pinEditor = find.byKey(const ValueKey('management-pin-editor'));

Finder pinBoxesFor(Finder editor) =>
    find.ancestor(of: editor, matching: find.byType(PinBoxes));

/// Uses the same application keypad and hit targets as a real PIN entry.
Future<void> enterPin(WidgetTester tester, Finder editor, String value) async {
  final boxes = pinBoxesFor(editor);
  await tester.ensureVisible(editor);
  await tester.pump();
  await tester.tap(editor.hitTestable());
  await tester.pump();
  final current = tester.widget<PinBoxes>(boxes).controller.text;
  final delete = find.descendant(
    of: boxes,
    matching: find.byKey(const ValueKey('pin-key-delete')),
  );
  for (var index = 0; index < current.length; index++) {
    await tester.ensureVisible(delete);
    await tester.pump();
    await tester.tap(delete.hitTestable());
    await tester.pump();
  }
  for (final digit in value.split('')) {
    final button = find.descendant(
      of: boxes,
      matching: find.byKey(ValueKey('pin-key-$digit')),
    );
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button.hitTestable());
    await tester.pump();
  }
}
