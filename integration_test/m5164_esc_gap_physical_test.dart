import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/repositories/product_code_resolver.dart';
import 'package:kasir_app/features/barcode/application/native_barcode_camera.dart';
import 'package:kasir_app/features/barcode/domain/barcode_camera.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/labels/domain/product_label.dart';
import 'package:kasir_app/features/printer/domain/printer_profile.dart';
import 'package:kasir_platform/kasir_platform.dart';

import 'support/encrypted_fixture_factory.dart';

const _probe = MethodChannel('kasir_app/window_probe');
const _widthMm = int.fromEnvironment(
  'KASIR_M5164_LABEL_WIDTH_MM',
  defaultValue: 50,
);
const _heightMm = int.fromEnvironment(
  'KASIR_M5164_LABEL_HEIGHT_MM',
  defaultValue: 40,
);
const _gapMm = int.fromEnvironment('KASIR_M5164_LABEL_GAP_MM', defaultValue: 2);
const _barcode = _widthMm == 50 && _heightMm == 40 && _gapMm == 2
    ? '0015162432'
    : '0015162468';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_M5164_ESC_GAP_PHYSICAL')) {
    throw StateError('Isolated ESC/POS label printer fixture required');
  }
  testWidgets(
    'ESC/POS gap label and real camera from an isolated database',
    (tester) async {
      final stage = await _probe.invokeMethod<String>('m5164GapStage');
      expect(['one', 'scan', 'three'], contains(stage));
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: Text('SkyBee label test'))),
      );
      await tester.pumpAndSettle();
      final factory = EncryptedFixtureFactory();
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath:
            '${Directory.systemTemp.path}/m5_regression_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      try {
        final prepared = await tester.runAsync(() async {
          final app = AppServices(db);
          await app.management.configure(
            'PUBLIC ESC/POS LABEL',
            '0001',
            '0001',
          );
          await app.management.unlock('0001');
          final product = await app.inventory.create(
            ProductInput(
              name: 'SKYBEE GAP TEST',
              sellingPrice: Rupiah(12000),
              barcode: _barcode,
            ),
            stockTracking: false,
            referenceCost: CostAmount.fromMoney(Rupiah(1000)),
          );
          final copies = stage == 'three' ? 3 : (stage == 'one' ? 1 : 0);
          if (copies > 0) {
            const hardware = PrinterProfile();
            const media = ProductLabelProfile(
              protocol: PrinterProtocol.escPosRaster,
              widthMm: _widthMm,
              heightMm: _heightMm,
              printableWidthMm: _widthMm > 48 ? 48 : null,
              gap: true,
              gapMm: _gapMm,
              gapConfirmed: true,
              codeFormat: ProductLabelFormat.code128,
            );
            final devices = await const KasirPlatform().call<List<Object?>>(
              'btPaired',
            );
            final printers = devices.whereType<Map>().where(
              (device) =>
                  device['name'] == 'RPP02N' && device['paired'] == true,
            );
            expect(printers, hasLength(1));
            final device = printers.single['id'] as String;
            await app.printers.save(device, 'PUBLIC TEST PRINTER', hardware);
            await app.labels.saveProfile(device, media, 0);
            final configured = await app.labels.printer(device);
            expect(configured.hardware.toJson(), hardware.toJson());
            expect(configured.media.toJson(), media.toJson());
            final snapshot = await app.labels.snapshot(product);
            final job = await app.labels.prepare(
              product,
              snapshot.productRevision,
              device,
              media,
              copies,
              operationKey: 'esc-pos-gap-$stage',
            );
            expect(
              await _probe.invokeMethod<bool>('consumeM5164GapPrint'),
              true,
            );
            expect(await app.printing.send(job), 'submitted');
            debugPrint('M5164_ESC_GAP_SUBMITTED $copies');
          }
          final matches = await db.read(
            (sql) => ProductCodeResolver.lookup(sql, _barcode),
          );
          expect(matches.single['id'], product.value);
          await db.read((sql) async {
            for (final table in [
              'sale_transactions',
              'stock_history',
              'stock_receipts',
              'finance_journal_entries',
            ]) {
              expect(await sql.query(table), isEmpty);
            }
          });
          return true;
        });
        final setupError = tester.takeException();
        if (setupError != null) throw setupError;
        expect(
          prepared,
          isTrue,
          reason: 'Complete label setup before scanning',
        );
        if (stage != 'three') {
          await _scanLabel(tester);
        }
        debugPrint(
          'M5164_ESC_GAP_RESULT ${jsonEncode({'stage': stage, 'widthMm': _widthMm, 'heightMm': _heightMm, 'gapMm': _gapMm, 'copies': stage == 'three' ? 3 : (stage == 'one' ? 1 : 0), 'physicalCameraDecodedExact': stage != 'three'})}',
        );
      } finally {
        await tester.runAsync(() async {
          await db.close();
          await factory.deleteDatabase(db.databasePath);
        });
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}

Future<void> _scanLabel(WidgetTester tester) async {
  final camera = NativeBarcodeCamera();
  final found = Completer<void>();
  final permission = await camera.probe();
  expect(permission.available && permission.permission, true);
  final listener = camera.events.listen((event) {
    if (event is BarcodeDecoded && !found.isCompleted) {
      if (event.value.text == _barcode && event.value.format == 'CODE_128') {
        found.complete();
      } else {
        unawaited(camera.arm());
      }
    }
  });
  try {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('Pindai label uji')),
          body: AndroidView(
            viewType: 'kasir_app/barcode_camera',
            creationParamsCodec: const StandardMessageCodec(),
            onPlatformViewCreated: (id) async {
              await camera.attach(id);
              await camera.arm();
              debugPrint('M5164_ESC_GAP_CAMERA_READY');
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => found.future.timeout(const Duration(seconds: 180)),
    );
    final scanError = tester.takeException();
    if (scanError != null) throw scanError;
  } finally {
    await listener.cancel();
    await camera.dispose();
    await tester.pumpWidget(const SizedBox());
  }
}
