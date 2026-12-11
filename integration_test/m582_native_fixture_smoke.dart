import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/data/database/schema.dart';
import 'package:kasir_app/features/cashier/application/deep_cashier_search.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/catalog/domain/deep_search.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/members/domain/member_models.dart';
import 'package:kasir_app/features/settings/domain/store_feature_policy.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:sqflite/sqflite.dart';

/// Runs the ordinary services and native SQLCipher in the fixture Activity
/// when the host Flutter VM test transport is unavailable.
Future<void> main() async {
  final nonce = RegExp(
    r'^m5_acceptance_([0-9]{13})\.db$',
  ).firstMatch(DatabaseCoordinator.androidDatabaseName)?.group(1);
  if (!const bool.fromEnvironment('KASIR_INTEGRATION_TEST') ||
      !const bool.fromEnvironment('KASIR_FIXTURE_BACKGROUND_PAUSED') ||
      nonce == null) {
    throw StateError('Named M5.8.2 isolation fixture required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(child: Text('M5.8 profile and catalogue fixture')),
      ),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  final cache = Directory(
    '${Directory(await getDatabasesPath()).parent.path}/cache',
  );
  final output = File('${cache.path}/m582-native-$nonce.json');
  final db = await DatabaseCoordinator.android();
  var stage = 'onboarding';
  try {
    final app = AppServices(db);
    final progress = await app.onboarding.load(forWizard: true);
    final draft = await app.onboarding.save(
      progress.draft.copyWith(
        name: 'Synthetic Android standalone store',
        profileTemplate: StoreProfileTemplate.simple,
        stockMode: StockMode.off,
      ),
      step: 2,
      revision: progress.revision,
    );
    await app.onboarding.finishWithoutPin(draft.revision);
    _require(await app.management.localOwnerMode);
    _require(!await app.management.isConfigured);
    await app.management.enterLocalOwner();
    stage = 'identity';
    final member = await app.members.create(
      const MemberInput(name: 'Public synthetic member', phone: ''),
    );
    _require(member.phone == null);
    Object? duplicate;
    try {
      await app.members.create(
        const MemberInput(name: 'Public synthetic MEMBER', phone: ''),
      );
    } on AppError catch (error) {
      duplicate = error.message;
    }
    _require(duplicate == 'storeProfileMemberNameUsed');
    stage = 'catalogue';
    final sku = await app.inventory.create(
      ProductInput(
        name: 'Beras Uji Istimewa',
        sellingPrice: Rupiah(8500),
        attributes: ProductAttributes(sizeMilli: 400000, unit: 'g'),
      ),
      stockTracking: false,
      referenceCost: CostAmount.fromRupiah(Rupiah(5000)),
    );
    final results = await app.search.deepPage(
      DeepSearchRequest(query: 'beras 0,4 kg'),
    );
    _require(results.items.single.id == sku);
    final facets = await app.search.deepFacet(
      DeepSearchRequest(query: 'beras'),
      CatalogFacet.size,
    );
    _require(facets.options.single.id == 'weight:400000');
    final legacy = await app.inventory.create(
      ProductInput(name: 'Minyak Demo (0,6-l)', sellingPrice: Rupiah(9500)),
      stockTracking: false,
      referenceCost: CostAmount.fromRupiah(Rupiah(6000)),
    );
    final legacyResults = await app.search.deepPage(
      DeepSearchRequest(query: 'minyak 600 ml'),
    );
    _require(legacyResults.items.single.id == legacy);
    stage = 'credit checkout';
    var cart = await app.cart.open();
    cart = await app.cart.add(cart.id, sku);
    final receipt = await app.checkout.submit(
      cart.id,
      cart.revision,
      CheckoutInput(
        mode: PaymentMode.debt,
        customer: CustomerChoice(id: member.id),
      ),
    );
    _require(receipt.total.amountMinor == 8500 && receipt.outstanding == 8500);
    _require(receipt.customerPhone == null);
    stage = 'database';
    await db.read((sql) async {
      _require((await sql.rawQuery('PRAGMA cipher_version')).isNotEmpty);
      _require(await sql.getVersion() == Schema.version);
      _require((await sql.query('management_credentials')).isEmpty);
      final sale = (await sql.query('sale_transactions')).single;
      _require(sale['customer_id'] == member.id.value);
      _require(
        sale['cost_micros'] == CostAmount.fromRupiah(Rupiah(5000)).micros,
      );
      _require((await sql.rawQuery('PRAGMA foreign_key_check')).isEmpty);
    });
    await output.writeAsString(
      jsonEncode({
        'result': 'PASS',
        'schema': Schema.version,
        'profile': 'simple',
        'checkout': 'credit',
        'legacyMeasure': true,
        'scanned': false,
      }),
      flush: true,
    );
  } catch (error) {
    await output.writeAsString(
      jsonEncode({
        'result': 'FAIL',
        'stage': stage,
        'error': error is AppError
            ? error.message
            : error.runtimeType.toString(),
      }),
      flush: true,
    );
  } finally {
    await db.close();
  }
}

void _require(bool matched) {
  if (!matched) throw StateError('Unexpected native fixture fact');
}
