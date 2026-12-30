import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/features/settings/application/appearance_store.dart';
import 'package:kasir_app/features/settings/domain/appearance_preferences.dart';
import 'package:kasir_app/features/settings/presentation/appearance_controller.dart';

class AppearanceMemory implements AppearanceStore {
  AppearancePreferences? value;
  final writes = <AppearancePreferences>[];
  Completer<AppearancePreferences?>? pendingRead;
  Completer<void>? pendingWrite;
  bool fail = false;
  @override
  Future<AppearancePreferences?> read() async =>
      pendingRead == null ? value : await pendingRead!.future;
  @override
  Future<void> write(AppearancePreferences next) async {
    final gate = pendingWrite;
    pendingWrite = null;
    if (gate != null) await gate.future;
    if (fail) throw StateError('Synthetic storage failure');
    value = next;
    writes.add(next);
  }
}

class NonlinearScaler extends TextScaler {
  const NonlinearScaler();
  @override
  double scale(double size) => size * (size < 18 ? 2 : 1.5);
  @override
  double get textScaleFactor => 2;
}

Future<void> drain() async {
  for (var n = 0; n < 5; n++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('legacy and unknown palettes preserve the rest of the snapshot', () {
    final controller = AppearanceController(AppearanceMemory());
    addTearDown(controller.dispose);
    const preferences = AppearancePreferences(
      theme: AppearanceTheme.scheduled,
      font: AppearanceFont.large,
      lightStart: 1320,
      darkStart: 360,
      zone: 'Asia/Makassar',
      documentationScreenshots: true,
    );
    final legacy = preferences.toJson()..remove('palette');
    expect(AppearancePreferences.fromJson(legacy), preferences);
    for (final palette in ['futurePalette', 8, null]) {
      expect(
        AppearancePreferences.fromJson({...legacy, 'palette': palette}),
        preferences,
      );
    }
    final changed = preferences.copyWith(palette: AppearancePalette.plum);
    expect(AppearancePreferences.fromJson(changed.toJson()), changed);
  });

  setUpAll(() => StoreClock());
  test(
    'store-zone schedule uses inclusive start/exclusive end, crossing midnight and DST fold',
    () {
      const normal = AppearancePreferences(theme: AppearanceTheme.scheduled);
      expect(normal.lightAt(DateTime.utc(2026, 11, 29, 22, 59)), isFalse);
      expect(normal.lightAt(DateTime.utc(2026, 11, 29, 23)), isTrue);
      expect(normal.lightAt(DateTime.utc(2026, 11, 29, 10, 59)), isTrue);
      expect(normal.lightAt(DateTime.utc(2026, 11, 29, 11)), isFalse);
      final crossed = normal.copyWith(lightStart: 1080, darkStart: 360);
      expect(crossed.lightAt(DateTime.utc(2026, 11, 29, 11)), isTrue);
      expect(crossed.lightAt(DateTime.utc(2026, 11, 29, 23)), isFalse);
      final fold = normal.copyWith(
        zone: 'America/New_York',
        lightStart: 60,
        darkStart: 120,
      );
      expect(fold.lightAt(DateTime.utc(2026, 11, 1, 5, 30)), isTrue);
      expect(fold.lightAt(DateTime.utc(2026, 11, 1, 6, 30)), isTrue);
      expect(fold.lightAt(DateTime.utc(2026, 11, 1, 7)), isFalse);
      expect(
        () => normal.copyWith(lightStart: 360, darkStart: 360).validate(),
        throwsA(isA<AppError>()),
      );
    },
  );
  test(
    'device-local choices survive controller restart and remain independent',
    () async {
      final a = AppearanceMemory(), b = AppearanceMemory();
      final first = AppearanceController(a), other = AppearanceController(b);
      await first.load();
      await other.load();
      await first.save(
        first.preferences.copyWith(
          theme: AppearanceTheme.dark,
          font: AppearanceFont.large,
        ),
      );
      expect(other.preferences.font, AppearanceFont.medium);
      first.dispose();
      other.dispose();
      final restarted = AppearanceController(a);
      await restarted.load();
      expect(restarted.preferences.font, AppearanceFont.large);
      expect(restarted.mode, ThemeMode.dark);
      expect(
        AppearancePreferences.fromJson(restarted.preferences.toJson()).font,
        AppearanceFont.large,
      );
      restarted.dispose();
    },
  );
  test(
    'clock/resume re-evaluation and repeated navigation choices own at most one timer',
    () async {
      var now = DateTime.utc(2026, 11, 29, 10, 59);
      final controller = AppearanceController(
        AppearanceMemory(),
        now: () => now,
      );
      try {
        await controller.load();
        for (var n = 0; n < 12; n++) {
          await controller.save(
            controller.preferences.copyWith(theme: AppearanceTheme.scheduled),
          );
          expect(controller.timerCount, 1);
        }
        expect(controller.mode, ThemeMode.light);
        var notices = 0;
        controller.addListener(() => notices++);
        now = DateTime.utc(2026, 11, 29, 11);
        controller.refreshClock();
        expect(controller.mode, ThemeMode.dark);
        expect(notices, 1);
        controller.setActive(false);
        expect(controller.timerCount, 0);
        now = DateTime.utc(2026, 11, 29, 23);
        controller.setActive(true);
        expect(controller.timerCount, 1);
        expect(controller.mode, ThemeMode.light);
        await controller.save(
          controller.preferences.copyWith(theme: AppearanceTheme.system),
        );
        expect(controller.timerCount, 0);
      } finally {
        controller.dispose();
        expect(controller.timerCount, 0);
      }
    },
  );
  test(
    'a zone refresh cannot overwrite an in-flight font/theme choice',
    () async {
      final memory = AppearanceMemory();
      final active = AppearanceController(memory);
      await active.load();
      final gate = Completer<void>();
      memory.pendingWrite = gate;
      final saved = active.save(
        active.preferences.copyWith(
          theme: AppearanceTheme.dark,
          font: AppearanceFont.large,
        ),
      );
      await drain();
      active.setStoreZone('Asia/Makassar');
      gate.complete();
      await saved;
      await drain();
      expect(active.preferences.font, AppearanceFont.large);
      expect(active.preferences.zone, 'Asia/Makassar');
      expect(memory.value!.font, AppearanceFont.large);
      expect(memory.value!.zone, 'Asia/Makassar');
      active.dispose();
    },
  );
  test(
    'startup metadata waits for valid saved preferences before persisting',
    () async {
      final memory = AppearanceMemory()
        ..pendingRead = Completer<AppearancePreferences?>();
      final controller = AppearanceController(memory);
      final loaded = controller.load();
      controller.setStoreZone('Asia/Jakarta');
      expect(memory.writes, isEmpty);
      memory.pendingRead!.complete(
        const AppearancePreferences(
          theme: AppearanceTheme.dark,
          font: AppearanceFont.large,
          zone: 'Asia/Makassar',
        ),
      );
      await loaded;
      await drain();
      expect(controller.preferences.font, AppearanceFont.large);
      expect(controller.preferences.zone, 'Asia/Jakarta');
      expect(
        memory.writes.every((p) => p.font == AppearanceFont.large),
        isTrue,
      );
      controller.dispose();
    },
  );
  test(
    'failed persistence keeps the committed choice and permits a later retry',
    () async {
      final memory = AppearanceMemory();
      final active = AppearanceController(memory);
      await active.load();
      memory.fail = true;
      await expectLater(
        active.save(active.preferences.copyWith(font: AppearanceFont.large)),
        throwsStateError,
      );
      expect(active.preferences.font, AppearanceFont.medium);
      expect(active.busy, isFalse);
      expect(active.error, 'appearanceSaveFailed');
      memory.fail = false;
      await active.save(
        active.preferences.copyWith(font: AppearanceFont.large),
      );
      expect(active.preferences.font, AppearanceFont.large);
      active.dispose();
    },
  );
  test(
    'font preference composes the nonlinear system scaler without clamping',
    () {
      const scaled = AppearanceTextScaler(NonlinearScaler(), 1.15);
      expect(scaled.scale(16), closeTo(36.8, .00001));
      expect(scaled.scale(20), closeTo(34.5, .00001));
      expect(scaled.scale(16), greaterThan(16 * 1.15));
    },
  );
}
