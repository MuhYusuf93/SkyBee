import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/presentation/delayed_operation_status.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final class _SecondLeaseBarrier implements DatabaseGate {
  final waiting = Completer<void>();
  final release = Completer<void>();
  var calls = 0;

  @override
  Future<T> run<T>(Future<T> Function() action) async {
    if (++calls == 2) {
      waiting.complete();
      await release.future;
    }
    return action();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('process FIFO and file lease acquisition are separate phases', () async {
    final gate = _SecondLeaseBarrier();
    final samples = <DatabaseLeaseTiming>[];
    final database = DatabaseCoordinator(
      factory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
      gate: gate,
      onLeaseBreakdown: samples.add,
    );
    addTearDown(database.close);
    final working = Completer<void>();
    final release = Completer<void>();
    final first = database.read((_) async {
      working.complete();
      await release.future;
    });
    await working.future;
    final stages = <String>[];
    final second = database.transaction((db) async {
      stages.add('write');
      await db.rawQuery('SELECT 1');
    }, onLeaseAcquired: () => stages.add('acquired'));
    expect(stages, isEmpty);
    release.complete();
    await gate.waiting.future;
    expect(stages, isEmpty);
    expect(samples, hasLength(1));
    gate.release.complete();
    await Future.wait([first, second]);
    expect(stages, ['acquired', 'write']);
    expect(samples, hasLength(2));
    final transaction = samples.last;
    expect(transaction.queuedAhead, 1);
    expect(transaction.processWait, greaterThan(Duration.zero));
    expect(transaction.gateWait, greaterThan(Duration.zero));
    expect(transaction.held, greaterThan(Duration.zero));
    expect(transaction.revision, 1);
    expect(transaction.rejectedByReplacement, isFalse);
  });

  testWidgets('quick, prolonged, cancelled and disposed status', (
    tester,
  ) async {
    Future<void> show(bool active) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DelayedOperationStatus(
            active: active,
            label: 'Preparing report',
            detail: const Text('Rows prepared 3'),
          ),
        ),
      ),
    );
    await show(true);
    await tester.pump(const Duration(milliseconds: 399));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await show(false);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await show(true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Rows prepared 3'), findsOneWidget);
    await show(false);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await show(true);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });
}
