import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/printer/domain/receipt_content.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/m5131_settings_ui_fixture.dart';
import 'support/widget_database_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<({Directory root, AppServices app})> fixture() async {
    final root = await Directory.systemTemp.createTemp('m5131_settings_');
    final app = AppServices(
      DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/settings.db',
      ),
    );
    await app.management.configure('SYNTHETIC SETTINGS SEARCH', '0001', '0001');
    await app.management.unlock('0001');
    return (root: root, app: app);
  }

  testWidgets(
    'Settings search keeps hierarchy and dirty identity at 320 px and text 2',
    (tester) async {
      tester.view.physicalSize = const Size(320, 920);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final memory = <String, String>{};
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        KasirPlatform.channel,
        (call) async {
          final args = call.arguments as Map<Object?, Object?>?;
          final scope = args?['scope'] as String?;
          switch (call.method) {
            case 'settingsHistoryRead':
              return memory[scope];
            case 'settingsHistoryWrite':
              memory[scope!] = args!['value'] as String;
              return true;
            default:
              return null;
          }
        },
      );
      final (app: app, root: root) = (await tester.runAsync(fixture))!;
      try {
        await exerciseSettingsUi(tester, app, recordPerformance: false);
      } finally {
        await drainWidgetDatabase(tester, () async {
          await app.database.close();
          await root.delete(recursive: true);
        });
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          KasirPlatform.channel,
          null,
        );
      }
    },
  );

  test(
    'footer compare-and-swap preserves concurrent identity edits and visibility',
    () async {
      final (app: app, root: root) = await fixture();
      try {
        final before = await app.receiptContent.load();
        final visible = before.preferences.includes(
          ReceiptContentOption.footer,
        );
        await app.settings.save(
          name: 'Synthetic identity edit',
          zone: 'Asia/Jakarta',
          preserveReceiptFooter: true,
        );
        await app.receiptContent.save(
          before.preferences,
          expectedMask: before.preferences.mask,
          expectedGeneration: before.generation,
          footerChange: (expected: before.footer, value: 'Synthetic greeting'),
        );
        expect(await app.settings.storeName(), 'Synthetic identity edit');
        final after = await app.receiptContent.load();
        expect(after.footer, 'Synthetic greeting');
        expect(
          after.preferences.includes(ReceiptContentOption.footer),
          visible,
        );
        await expectLater(
          app.receiptContent.save(
            before.preferences,
            expectedMask: before.preferences.mask,
            expectedGeneration: before.generation,
            footerChange: (expected: before.footer, value: 'Stale greeting'),
          ),
          throwsA(isA<AppError>()),
        );
        await app.settings.save(
          name: 'Synthetic second edit',
          zone: 'Asia/Jakarta',
          preserveReceiptFooter: true,
        );
        expect((await app.receiptContent.load()).footer, 'Synthetic greeting');
        expect(app.database.schemaVersion, 71);
      } finally {
        await app.database.close();
        await root.delete(recursive: true);
      }
    },
  );
}
