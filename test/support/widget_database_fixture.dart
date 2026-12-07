import 'package:flutter_test/flutter_test.dart';

/// Keep both real SQLite replies and widget-zone continuations moving until
/// fixture work finishes. Awaiting either clock alone can deadlock the fixture.
Future<void> drainWidgetDatabase(
  WidgetTester tester,
  Future<void> Function() action,
) async {
  var finished = false;
  Object? failure;
  StackTrace? stackTrace;
  action().then<void>(
    (_) => finished = true,
    onError: (Object error, StackTrace stack) {
      failure = error;
      stackTrace = stack;
      finished = true;
    },
  );
  final elapsed = Stopwatch()..start();
  while (!finished && elapsed.elapsed < const Duration(seconds: 15)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(finished, isTrue, reason: 'Complete widget fixture database work');
  if (failure != null) Error.throwWithStackTrace(failure!, stackTrace!);
}
