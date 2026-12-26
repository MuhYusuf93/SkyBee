import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/database_gate.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/backup/application/backup_retry_store.dart';
import 'package:kasir_app/features/backup/application/backup_scheduler.dart';
import 'package:kasir_app/features/backup/application/drive_rest.dart';
import 'package:kasir_app/features/backup/application/scheduled_backup_signals.dart';
import 'package:kasir_app/features/backup/presentation/automatic_backup_status.dart';
import 'package:kasir_app/features/cashier/application/checkout_service.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'm5_retry_budget_test.dart' show QuietWorkmanager, ScheduledBackupStub;

class Attempts implements BackupRetryStore {
  final claims = <(String, int), int>{};
  @override
  Future<int?> claim(String generation, int target, int limit) async {
    final key = (generation, target);
    final previous = claims[key] ?? 0;
    if (previous >= limit) return null;
    return claims[key] = previous + 1;
  }
}

class PausedPayment implements DatabaseGate {
  final entered = Completer<void>();
  final finish = Completer<void>();
  @override
  Future<T> run<T>(Future<T> Function() action) async {
    if (!entered.isCompleted) entered.complete();
    await finish.future;
    return action();
  }
}

class HeldUpload extends ScheduledBackupStub {
  final started = Completer<void>();
  final finish = Completer<void>();
  @override
  Future<String> run({
    required String operationKey,
    bool headless = false,
    int? notBeforeTarget,
    String? expectedConsentGeneration,
    DatabaseGate? sourceActivity,
  }) async {
    expect(headless, true);
    expect(expectedConsentGeneration, (await policies.read()).generation);
    expect(sourceActivity, isNotNull);
    return sourceActivity!.run(() async {
      started.complete();
      await finish.future;
      return super.run(
        operationKey: operationKey,
        headless: headless,
        notBeforeTarget: notBeforeTarget,
      );
    });
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late Directory folder;
  late DatabaseCoordinator db;
  late DateTime now;
  late StoreClock clock;
  late Attempts attempts;
  late ScheduledBackupStub drive;
  late ScheduledBackupSignals signals;
  late int boot, ticks;
  DateTime at(int hour, [int minute = 0]) =>
      DateTime.utc(2026, 12, 17, hour, minute);
  DatabaseCoordinator open({int schema = 67}) => DatabaseCoordinator(
    factory: databaseFactoryFfi,
    databasePath: '${folder.path}/fixture.db',
    schemaVersion: schema,
  );
  BackupScheduler scheduler() => BackupScheduler(
    db,
    drive,
    clock: clock,
    retries: attempts,
    signals: signals,
    workmanager: QuietWorkmanager(),
  );
  int us(DateTime date) => date.millisecondsSinceEpoch;
  Future<Map<String, Object?>> row() =>
      db.read((sql) async => (await sql.query('backup_schedule')).single);

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('m5101_schedule_');
    db = open();
    now = at(14);
    ticks = 1000;
    boot = 1;
    clock = StoreClock(now: () => now);
    signals = ScheduledBackupSignals.local(
      bootClock: () async => (elapsed: ticks, boot: boot),
    );
    attempts = Attempts();
    drive = ScheduledBackupStub()..failure = null;
  });
  tearDown(() async {
    await db.close();
    await folder.delete(recursive: true);
  });

  test(
    '21–00 Jakarta, foreground worker waits and restart retains each snooze',
    () async {
      final foreground = await signals.enterForeground();
      final initial = (await scheduler().refresh())!;
      expect(initial.target, us(at(14)));
      expect(initial.deadline, us(at(17)));
      expect(await scheduler().executeDue(), true);
      expect(drive.calls, 0);

      for (var hour = 14; hour < 17; hour++) {
        now = at(hour);
        ticks = 1000 + Duration(hours: hour - 14).inMilliseconds;
        final visible = (await scheduler().currentOccurrence())!;
        expect(visible.shouldNotify, true);
        final result = await scheduler().choose(visible, postpone: true);
        expect(result?.snoozeEnd, us(at(hour + 1)));
        expect(await scheduler().choose(visible, postpone: true), isNull);
        await db.close();
        db = open();
        boot++;
        ticks = 0;
        expect((await scheduler().currentOccurrence())?.deferred, true);
        expect(await scheduler().executeDue(), true);
      }
      expect(drive.calls, 0);
      now = at(17);
      final expired = (await scheduler().currentOccurrence())!;
      expect(expired.shouldNotify, false);
      expect(await scheduler().choose(expired, postpone: true), isNull);
      expect(await scheduler().executeDue(), true);
      expect(await scheduler().executeDue(), true);
      expect(drive.calls, 1);
      expect((await row())['last_success'], us(at(17)));
      await signals.leaveForeground(foreground!);
    },
  );

  test(
    '23:30 snooze clamps and a backward clock across boot cannot extend it',
    () async {
      now = at(16, 30);
      final shown = (await scheduler().currentOccurrence())!;
      expect(shown.snoozeEnd, us(at(17)));
      expect(await scheduler().choose(shown, postpone: true), isNotNull);
      now = at(16, 15);
      ticks += const Duration(minutes: 30).inMilliseconds;
      expect((await scheduler().currentOccurrence())?.expired, true);
      boot++;
      ticks = 0;
      expect((await scheduler().currentOccurrence())?.expired, true);
      expect(await scheduler().choose(shown, postpone: true), isNull);
    },
  );

  for (final hours in [1, 2, 3]) {
    test(
      'owner-configured ${hours}h limit clips and runs at the deadline',
      () async {
        final owner = ManagementService(db, clock);
        await owner.configure('Synthetic schedule', '0001', '0001');
        await owner.unlock('0001');
        await scheduler().configure(
          owner,
          dailyMinute: 21 * 60,
          snoozeHours: hours,
        );
        now = at(14 + hours - 1, 30);
        final due = (await scheduler().currentOccurrence())!;
        expect(due.target, us(at(14)));
        expect(due.deadline, us(at(14 + hours)));
        expect(due.snoozeEnd, due.deadline);
        expect(await scheduler().choose(due, postpone: true), isNotNull);
        await db.close();
        db = open();
        boot++;
        expect((await scheduler().currentOccurrence())?.deferred, true);
        now = at(14 + hours);
        final expired = (await scheduler().currentOccurrence())!;
        expect(expired.expired, true);
        expect(await scheduler().choose(expired, postpone: true), isNull);
        expect(await scheduler().executeDue(), true);
        expect(await scheduler().executeDue(), true);
        expect(drive.calls, 1);
      },
    );
  }

  test('a missed deadline stays expired after the next daily target', () async {
    final due = (await scheduler().currentOccurrence())!;
    await scheduler().choose(due, postpone: true);
    await db.close();
    db = open();
    now = at(14, 30).add(const Duration(days: 1));
    boot++;
    ticks = 0;
    final overdue = (await scheduler().currentOccurrence())!;
    expect(overdue.target, due.target);
    expect(overdue.deadline, due.deadline);
    expect(overdue.expired, true);
    expect(await scheduler().choose(due, postpone: true), isNull);
    final marker = await signals.enterForeground();
    expect(await scheduler().executeDue(), true);
    expect(await scheduler().executeDue(), true);
    expect(drive.calls, 1);
    await signals.leaveForeground(marker!);
  });

  test(
    'immediate cashier and owner actions share the occurrence without PIN',
    () async {
      final cashierView = (await scheduler().currentOccurrence())!;
      final ownerView = (await scheduler().currentOccurrence())!;
      expect(cashierView.identity, ownerView.identity);
      expect(await scheduler().choose(cashierView, postpone: false), isNotNull);
      expect(await scheduler().choose(ownerView, postpone: false), isNull);
      expect(await scheduler().executeDue(foreground: true), true);
      expect(await scheduler().executeDue(), true);
      expect(drive.calls, 1);
      await expectLater(
        scheduler().configure(
          ManagementService(db, clock),
          dailyMinute: 1080,
          snoozeHours: 2,
        ),
        throwsA(isA<AppError>()),
      );
    },
  );

  test(
    'safe payment boundary and cross-engine winner show a running snapshot',
    () async {
      final payment = PausedPayment();
      signals = ScheduledBackupSignals.local(payment: payment);
      final upload = HeldUpload()..failure = null;
      drive = upload;
      await scheduler().currentOccurrence();
      now = at(17);
      final active = scheduler().executeDue();
      await payment.entered.future;
      expect(await scheduler().executeDue(foreground: true), true);
      expect(upload.started.isCompleted, false);
      payment.finish.complete();
      await upload.started.future;
      expect(await signals.running.tryRun(() async {}), false);
      expect(await signals.source.tryRun(() async {}), false);
      expect(await scheduler().executeDue(), true);
      upload.finish.complete();
      expect(await active, true);
      expect(upload.calls, 1);
      expect(await signals.source.tryRun(() async {}), true);
      expect(await scheduler().executeDue(), true);
    },
  );

  test(
    'a V84 checkout in its SQL transaction can cross the backup deadline',
    () async {
      await db.close();
      db = open(schema: Schema.version);
      final app = AppServices(db, clock: clock);
      await app.management.configure(
        'Synthetic checkout scheduler',
        '0001',
        '0001',
      );
      await app.management.unlock('0001');
      final item = await app.inventory.create(
        ProductInput(
          name: 'Synthetic scheduled item',
          sellingPrice: Rupiah(125000),
        ),
        initialQuantity: 3,
        unitCost: CostAmount.fromRupiah(Rupiah(50000)),
      );
      final draft = await app.cart.add((await app.cart.open()).id, item);
      final upload = HeldUpload()..failure = null;
      drive = upload;
      now = at(16, 30);
      final due = (await scheduler().currentOccurrence())!;
      expect(await scheduler().choose(due, postpone: true), isNotNull);
      final atAudit = Completer<void>(), allowCommit = Completer<void>();
      final service = CheckoutService(
        db,
        app.checkout.store,
        testStage: (stage) async {
          if (stage == 'audit') {
            atAudit.complete();
            await allowCommit.future;
          }
        },
      );
      final active = signals.payment.run(
        () => service.submit(draft.id, draft.revision, const CheckoutInput()),
      );
      Future<bool>? worker;
      try {
        await Future.any<void>([
          atAudit.future,
          active.then(
            (_) => fail('Checkout ended before the transaction barrier'),
          ),
        ]).timeout(const Duration(seconds: 15));
        now = at(17);
        worker = scheduler().executeDue();
        await Future<void>.delayed(Duration.zero);
        expect(await signals.execution.tryRun(() async {}), false);
        expect(upload.started.isCompleted, false);
        allowCommit.complete();
        final receipt = await active;
        await upload.started.future.timeout(const Duration(seconds: 15));
        expect(receipt.total.amountMinor, 125000);
        expect(
          (await service.checkoutResult(draft.id, db.generation))?.id,
          receipt.id,
        );
        await db.read((sql) async {
          expect(await sql.query('sale_transactions'), hasLength(1));
          expect((await sql.query('products')).single['stock_quantity'], 2);
          expect(
            (await sql.query('sale_transaction_items')).single['cost_micros'],
            50000000000,
          );
        });
        upload.finish.complete();
        expect(await worker, true);
        expect(upload.calls, 1);
      } finally {
        if (!allowCommit.isCompleted) allowCommit.complete();
        if (!upload.finish.isCompleted) upload.finish.complete();
        await active;
        await worker;
      }
    },
  );

  test(
    'real Drive success satisfies occurrence, failed or other account does not',
    () async {
      Future<void> log(String id, String account, String status) =>
          db.transaction((sql) async {
            await sql.insert('backup_runs', {
              'id': id,
              'operation_key': id,
              'origin_id': 'synthetic-install',
              'account_id': account,
              'status': status,
              'started_at': us(now),
              'completed_at': us(now),
            });
          });
      await log('wrong', 'other', 'success');
      final account = (await drive.policies.read()).permissionId!;
      await log('failed', account, 'failed');
      expect(await scheduler().currentOccurrence(), isNotNull);
      await log('manual', account, 'success');
      expect(await scheduler().currentOccurrence(), isNull);
      expect(await scheduler().executeDue(), true);
      expect(drive.calls, 0);
    },
  );

  test(
    'edit and zone change invalidate stale notice; V66 gains defaults in place',
    () async {
      await db.close();
      db = open(schema: 66);
      await db.transaction(
        (sql) async => sql.update('backup_schedule', {
          'next_target': us(at(14)),
          'zone': 'Asia/Jakarta',
        }),
      );
      await db.close();
      db = open();
      final old = (await scheduler().currentOccurrence())!;
      expect(old.deadline, us(at(17)));
      expect((await row())['daily_minute'], 1260);
      await db.transaction(
        (sql) async => sql.update('store_settings', {
          'time_zone': 'Asia/Makassar',
        }, where: 'id=1'),
      );
      expect(await scheduler().choose(old, postpone: true), isNull);
      final changed = (await scheduler().currentOccurrence())!;
      expect(changed.target, us(at(13)));
      expect(changed.deadline, us(at(16)));
    },
  );

  test(
    'storage failure keeps existing terminal semantics and success unchanged',
    () async {
      drive.failure = const DriveFailure('backupInsufficientSpace');
      expect(await scheduler().executeDue(), true);
      expect((await row())['error_code'], 'backupInsufficientSpace');
      expect((await row())['last_success'], isNull);
      expect(await scheduler().executeDue(), true);
      expect(drive.calls, 1);
    },
  );

  for (final locale in const [Locale('id'), Locale('en')]) {
    testWidgets('backup prompt on small screen in ${locale.languageCode}', (
      tester,
    ) async {
      final isId = locale.languageCode == 'id';
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      now = at(16, 30);
      final status = AutomaticBackupStatus(scheduler());
      status.notice = await tester.runAsync(
        () async => (await scheduler().currentOccurrence())!,
      );
      expect(status.notice?.shouldNotify, true);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: status,
          child: MaterialApp(
            locale: locale,
            theme: isId ? ThemeData.dark() : ThemeData.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.8)),
              child: child!,
            ),
            home: const Scaffold(
              body: AutomaticBackupPrompt(
                available: true,
                child: SizedBox.shrink(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.text(isId ? 'Tunda hingga 00:00' : 'Snooze until 00:00'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Advance the real controller through the deadline with the same dialog
      // still on screen. Do not wait on a fake-time WorkManager alarm.
      now = at(17);
      await tester.runAsync(() async {
        status.didChangeAppLifecycleState(AppLifecycleState.resumed);
        final seen = Completer<void>();
        void check() {
          if (status.notice == null && !seen.isCompleted) seen.complete();
        }

        status.addListener(check);
        check();
        await seen.future.timeout(const Duration(seconds: 10));
        status.removeListener(check);
        status.didChangeAppLifecycleState(AppLifecycleState.paused);
      });
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      status.dispose();
    });
  }
}
