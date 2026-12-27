import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Observes semantics on real app screens and leaves time for the fixture's
/// Android-only overlay capture. It sends no announcement and injects no OS
/// input. Assertions in the underlying tests continue to own business facts.
Future<void> talkBackCheckpoint(
  WidgetTester tester,
  String stage,
  Pattern spokenLabel,
) async {
  if (!const bool.fromEnvironment('KASIR_M5164_TALKBACK')) return;
  final handle = tester.ensureSemantics();
  try {
    await tester.pump();
    expect(find.bySemanticsLabel(spokenLabel), findsWidgets, reason: stage);
    debugPrint('M5164_TALKBACK_STAGE $stage');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 4)),
    );
  } finally {
    handle.dispose();
  }
}
