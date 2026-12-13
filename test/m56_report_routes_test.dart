import 'support/pin_keypad.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/time/store_clock.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  testWidgets('both Reports menu routes write a localized business workbook', (
    tester,
  ) async {
    late Directory folder;
    late DatabaseCoordinator db;
    late AppServices app;
    final names = <String>[];
    final exports = <File>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    await tester.runAsync(() async {
      folder = await Directory.systemTemp.createTemp('public_report_routes_');
      db = DatabaseCoordinator(
        databasePath: '${folder.path}/m56_report_routes.db',
        factory: databaseFactoryFfi,
      );
      app = AppServices(
        db,
        clock: StoreClock(
          now: () => DateTime.utc(2026, 12, 3, 1, 20),
          elapsedMilliseconds: () => 0,
        ),
      );
      await app.management.configure('PUBLIC REPORT ROUTES', '0001', '0001');
      await app.management.unlock('0001');
      await app.settings.setLanguage('id');
      await db.transaction(
        (sql) => sql.update('store_feature_policy', {
          'onboarding_completed': 1,
        }, where: 'id=1'),
      );
      final product = await app.inventory.create(
        ProductInput(
          name: '=PUBLIC Sale',
          barcode: '000003',
          sellingPrice: Money(12000, 'IDR', 0),
        ),
        initialQuantity: 5,
        unitCost: CostAmount.fromMoney(Money(2000, 'IDR', 0)),
      );
      var draft = await app.cart.open();
      draft = await app.cart.add(draft.id, product);
      await app.checkout.submit(
        draft.id,
        draft.revision,
        const CheckoutInput(),
      );
      await app.cart.next(draft.id);
    });

    messenger.setMockMethodCallHandler(KasirPlatform.channel, (call) async {
      switch (call.method) {
        case 'chooseReportExport':
          names.add(call.arguments['displayName'] as String);
          return 'PUBLIC-${names.length}';
        case 'writeReportExport':
          final output = await File(
            call.arguments['path'] as String,
          ).copy('${folder.path}/${names.last}');
          exports.add(output);
          return true;
        case 'cancelReportExport':
          return true;
        default:
          return null;
      }
    });

    Future<void> until(bool Function() ready) async {
      final watch = Stopwatch()..start();
      while (!ready() && watch.elapsed < const Duration(seconds: 30)) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
        await tester.pump(const Duration(milliseconds: 33));
      }
      expect(ready(), true);
    }

    Future<void> press(Finder target) async {
      await until(() => target.evaluate().isNotEmpty);
      await tester.ensureVisible(target.first);
      await tester.pump();
      await tester.runAsync(() => tester.tap(target.hitTestable().first));
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> export() async {
      await press(find.text('Siapkan dan pilih lokasi'));
      await press(find.text('Tulis berkas'));
      final done = find.text('Laporan ditulis dan diverifikasi kembali.');
      await until(() => done.evaluate().isNotEmpty);
      Navigator.of(tester.element(done)).pop();
      await tester.pump(const Duration(milliseconds: 400));
    }

    try {
      await tester.pumpWidget(KasirApp(services: app));
      final more = find.byKey(const ValueKey('cashier-more'));
      await until(() => more.evaluate().isNotEmpty);
      final ctx = tester.element(more);
      await press(find.byTooltip(tr(ctx, 'manage')));
      final pin = find.byKey(const ValueKey('management-pin-editor'));
      await until(() => pin.evaluate().isNotEmpty);
      await enterPin(tester, pin, '0001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 400));
      await press(find.text(tr(ctx, 'm4Reports')));
      await press(find.text(tr(ctx, 'm51Export')));
      await export();
      await press(find.byKey(const ValueKey('reports-open-operational')));
      await press(find.byKey(const ValueKey('operational-export')));
      await export();
      expect(names, [
        startsWith(
          'Laporan-Penjualan_2026-12-01-sampai-2026-12-03_Semua-Pelanggan_',
        ),
        startsWith('Laporan-Stok-dan-Supplier_2026-12-03_Potensi_Per-produk_'),
      ]);
      await tester.runAsync(() async {
        final samples = await Directory(
          'build/m56-dec03/menu-samples',
        ).create(recursive: true);
        for (final (index, file) in exports.indexed) {
          await file.copy('${samples.path}/${names[index]}');
        }
      });
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox());
      messenger.setMockMethodCallHandler(KasirPlatform.channel, null);
      await tester.runAsync(() async {
        await db.close();
        await folder.delete(recursive: true);
      });
    }
  });
}
