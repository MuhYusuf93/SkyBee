import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as raster;
import 'package:qr/qr.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/app/kasir_app.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/core/domain/product_label_code.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';

/// Physical HID is exercised with the standard cashier and a disposable DB.
/// The orchestration checks committed quantities without injecting input.
Future<void> main() async {
  const name = String.fromEnvironment('KASIR_FIXTURE_DATABASE');
  final nonce = RegExp(
    r'^m5_acceptance_([0-9]{13})\.db$',
  ).firstMatch(name)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Named physical Cashcow fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: Scaffold(body: SizedBox.shrink())));
  await WidgetsBinding.instance.endOfFrame;
  final cache = Directory(
    '${Directory(await getDatabasesPath()).parent.path}/cache',
  );
  final evidence = File('${cache.path}/m583-cashcow-$nonce.json');
  final db = await DatabaseCoordinator.android();
  final app = AppServices(db);
  final progress = await app.onboarding.load(forWizard: true);
  final stored = await app.onboarding.save(
    progress.draft.copyWith(
      name: 'M5.8 Cashcow Fixture',
      profileTemplate: StoreProfileTemplate.simple,
      stockMode: StockMode.off,
    ),
    step: 2,
    revision: progress.revision,
  );
  await app.onboarding.finishWithoutPin(stored.revision);
  await app.management.enterLocalOwner();
  final sku = await app.inventory.create(
    ProductInput(
      name: 'Barang Uji Cashcow',
      barcode: '2100000005833',
      sellingPrice: Rupiah(3500),
    ),
    stockTracking: false,
    referenceCost: CostAmount.fromRupiah(Rupiah(2000)),
  );
  final qrSku = await app.inventory.create(
    ProductInput(name: 'Barang Uji Kode QR', sellingPrice: Rupiah(3900)),
    stockTracking: false,
    referenceCost: CostAmount.fromRupiah(Rupiah(2200)),
  );
  final qr = QrImage(
    QrCode(
      payload: QrPayload.fromString(ProductLabelCode.encode(qrSku)),
      errorCorrectLevel: QrErrorCorrectLevel.quartile,
    ),
  );
  const scale = 8;
  const quiet = 4;
  final side = (qr.moduleCount + quiet * 2) * scale;
  final label = raster.Image(width: side, height: side);
  raster.fill(label, color: raster.ColorRgb8(255, 255, 255));
  for (var y = 0; y < qr.moduleCount; y++) {
    for (var x = 0; x < qr.moduleCount; x++) {
      if (!qr.isDark(y, x)) continue;
      final left = (x + quiet) * scale;
      final top = (y + quiet) * scale;
      raster.fillRect(
        label,
        x1: left,
        y1: top,
        x2: left + scale - 1,
        y2: top + scale - 1,
        color: raster.ColorRgb8(0, 0, 0),
      );
    }
  }
  await File(
    '${cache.path}/m583-cashcow-$nonce.png',
  ).writeAsBytes(raster.encodePng(label), flush: true);
  runApp(KasirApp(services: app));
  await WidgetsBinding.instance.endOfFrame;
  // Record transient state inside the fixture cache. No store data or
  // private credentials enter the signal or external process output.
  (int, int)? previous;
  final window = Stopwatch()..start();
  while (window.elapsed < const Duration(minutes: 6)) {
    final rows = await db.read(
      (sql) => sql.rawQuery('''
      SELECT i.product_id,i.quantity FROM cart_draft_items i
      JOIN cashier_state s ON s.draft_id=i.draft_id WHERE s.id=1
    '''),
    );
    final counts = {
      for (final row in rows) row['product_id']: row['quantity'] as int,
    };
    final correct = counts.keys.every(
      (id) => id == sku.value || id == qrSku.value,
    );
    final value = (counts[sku.value] ?? 0, counts[qrSku.value] ?? 0);
    if (!correct || value != previous) {
      await evidence.writeAsString(
        jsonEncode({
          'ready': true,
          'expectedSkus': correct,
          'barcodeQuantity': value.$1,
          'qrQuantity': value.$2,
        }),
        flush: true,
      );
      previous = value;
    }
    if (!correct || value.$1 > 2 || value.$2 > 1) break;
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}
