import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/address/data/address_lookup.dart';
import 'package:kasir_app/features/address/domain/store_address.dart';
import 'package:kasir_app/features/address/presentation/address_editor.dart';
import 'package:kasir_app/features/address/presentation/store_address_card.dart';
import 'package:kasir_app/features/cashier/domain/cashier_models.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/management/application/management_service.dart';
import 'package:kasir_app/features/onboarding/domain/onboarding_draft.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const province = (id: '31', name: 'Jakarta');
const regency = (id: '31.71', name: 'Kota Jakarta Pusat');
const gambir = (id: '31.71.01', name: 'Gambir');
const sawah = (id: '31.71.02', name: 'Sawah Besar');
const village = (id: '31.71.01.1001', name: 'Gambir');
const otherVillage = (id: '31.71.01.1002', name: 'Cideng');
const otherProvince = (id: '32', name: 'Jawa Barat');

const districtPath = [province, regency, gambir];
const otherPath = [province, regency, sawah];

class _Lookup implements AddressLookup {
  final requests = <String>[];
  final slow = <String, Completer<List<List<AddressRegion>>>>{};
  Map<String, List<String>> postal = {
    village.id: ['10110'],
    otherVillage.id: ['10120', '10121'],
  };

  @override
  Future<List<List<AddressRegion>>> districtsForPostalCode(String code) async {
    requests.add(code);
    if (slow.containsKey(code)) return slow[code]!.future;
    return switch (code) {
      '10110' || '10120' => [districtPath],
      '10111' => [districtPath, otherPath],
      _ => [],
    };
  }

  @override
  Future<List<String>> postalCodesForVillage(String village) async =>
      postal[village] ?? [];

  @override
  Future<List<AddressRegion>> regions({
    String? parent,
    String query = '',
    String postalCode = '',
  }) async => [
    for (final region in switch (parent) {
      null => [province, otherProvince],
      '31' => [regency],
      '31.71' => [gambir, sawah],
      '31.71.01' => [village, otherVillage],
      _ => const <AddressRegion>[],
    })
      if (region.name.toLowerCase().contains(query.toLowerCase())) region,
  ];

  @override
  Future<List<AddressRegion>> villagesNamed(String name) async => [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test(
    'bundled SQL queries cover the hierarchy and filter within a parent',
    () async {
      final db = await databaseFactoryFfi.openDatabase(
        File('assets/address/indonesia.sqlite').absolute.path,
        options: OpenDatabaseOptions(readOnly: true),
      );
      try {
        final lookup = SqlAddressLookup(() async => db);
        expect(await lookup.regions(), hasLength(38));
        final regencies = await lookup.regions(
          parent: '32',
          query: 'Kabupaten Bandung',
        );
        expect(regencies.map((row) => row.name), contains('Kabupaten Bandung'));
        expect(
          await lookup.regions(parent: '31', query: 'Kabupaten Bandung'),
          isEmpty,
        );
        expect(
          (await lookup.districtsForPostalCode('10110')).single.last.id,
          gambir.id,
        );
        final villages = await lookup.regions(
          parent: gambir.id,
          postalCode: '10110',
        );
        expect(villages.first.id, village.id);
        expect(await lookup.postalCodesForVillage(village.id), ['10110']);
        expect(await lookup.districtsForPostalCode('00000'), isEmpty);
        expect(await lookup.districtsForPostalCode('1011'), isEmpty);
        expect(await lookup.villagesNamed('gambir'), contains(village));
        expect(
          (await db.rawQuery('PRAGMA quick_check')).single.values.single,
          'ok',
        );
      } finally {
        await db.close();
      }
    },
  );

  test(
    'postal ambiguity requests a district and village remains manual',
    () async {
      final lookup = _Lookup();
      final editor = AddressEditor(
        lookup,
        const StoreAddress(detail: 'Keep this detail'),
        (_) {},
      );
      addTearDown(editor.dispose);
      await editor.postalChanged('1011');
      expect(lookup.requests, isEmpty);
      await editor.postalChanged('10111');
      await editor.postalChanged('10111');
      expect(lookup.requests, ['10111']);
      expect(editor.value.regions, [province, regency]);
      expect(editor.districtChoices, [districtPath, otherPath]);
      editor.chooseDistrict(districtPath);
      expect(editor.value.regions, districtPath);
      expect(editor.value.postalCode, '10111');
      await editor.selectRegion(3, village);
      expect(editor.value.postalCode, '10110');
      expect(editor.issue, AddressLookupIssue.postalChanged);
      await editor.selectRegion(3, otherVillage);
      expect(editor.postalChoices, ['10120', '10121']);
      expect(editor.issue, AddressLookupIssue.conflict);
      editor.choosePostal('10121');
      expect(editor.value.postalCode, '10121');
      await editor.selectRegion(0, otherProvince);
      expect(editor.value.regions, [otherProvince]);
      expect(editor.value.postalCode, isEmpty);
      expect(editor.value.detail, 'Keep this detail');
    },
  );

  test(
    'stale postal results cannot replace a newer address and fallback stays writable',
    () async {
      final lookup = _Lookup();
      final pending = lookup.slow.putIfAbsent('10110', Completer.new);
      final editor = AddressEditor(lookup, const StoreAddress(), (_) {});
      addTearDown(editor.dispose);
      final first = editor.postalChanged('10110');
      await editor.postalChanged('99999');
      editor.detailChanged('Use manual address');
      pending.complete([districtPath]);
      await first;
      expect(editor.value.regions, isEmpty);
      expect(editor.value.postalCode, '99999');
      expect(editor.issue, AddressLookupIssue.postalMissing);
      expect(editor.value.detail, 'Use manual address');
      await editor.postalChanged('10120');
      expect(editor.value.regions, districtPath);
      expect(editor.value.regions, hasLength(3));
      expect(editor.value.detail, 'Use manual address');
    },
  );

  testWidgets(
    'optional card bounds postal input and searches only scoped choices',
    (tester) async {
      final lookup = _Lookup();
      var address = const StoreAddress(detail: 'Old free text');
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: StoreAddressCard(
                initialValue: address,
                lookup: lookup,
                onChanged: (value) => address = value,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Pilih provinsi terlebih dahulu'), findsOneWidget);
      expect(find.text('Pilih kabupaten/kota terlebih dahulu'), findsOneWidget);
      expect(find.text('Old free text'), findsOneWidget);

      final postal = find.descendant(
        of: find.byKey(const ValueKey('store-address-postal')),
        matching: find.byType(TextField),
      );
      await tester.enterText(postal, 'a10110b6');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(postal).controller!.text, '10110');
      expect(lookup.requests, ['10110']);
      expect(address.regions, districtPath);
      final picker = find.byKey(const ValueKey('store-address-region-3'));
      await tester.ensureVisible(picker);
      await tester.tap(picker);
      await tester.pumpAndSettle();
      final filter = find.byKey(const ValueKey('store-address-region-search'));
      await tester.enterText(filter, 'Cide');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Gambir'), findsNothing);
      await tester.tap(find.widgetWithText(ListTile, 'Cideng'));
      await tester.pumpAndSettle();
      expect(address.regions.last, otherVillage);
      expect(address.detail, 'Old free text');
      expect(find.text('Pilih kode pos yang sesuai'), findsOneWidget);
      await tester.tap(find.text('Pilih kode pos yang sesuai'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, '10121'));
      await tester.pumpAndSettle();
      expect(address.postalCode, '10121');
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'draft resumes a partial postal code and keeps legacy addresses intact',
    () {
      final draft = OnboardingDraft.decode(
        '{"version":1,"name":"Fixture","address":"Legacy string, exact"}',
      );
      expect(draft.storeAddress.detail, 'Legacy string, exact');
      final updated = draft.withAddress(
        const StoreAddress(detail: 'Legacy string, exact', postalCode: '10'),
      );
      expect(
        OnboardingDraft.decode(updated.encode()).storeAddress.postalCode,
        '10',
      );
      expect(updated.address, 'Legacy string, exact');
      expect(updated.storeAddress.persistedJson, throwsA(isA<Exception>()));
    },
  );

  test(
    'onboarding and settings keep the rendered address and backup metadata in sync',
    () async {
      final db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      final app = AppServices(db);
      addTearDown(db.close);
      const structured = StoreAddress(
        detail: 'Synthetic street',
        postalCode: '10110',
        regions: [...districtPath, village],
      );
      final initial = await app.onboarding.load(forWizard: true);
      final draft = await app.onboarding.save(
        initial.draft
            .copyWith(
              name: 'Synthetic store',
              profileTemplate: StoreProfileTemplate.simple,
            )
            .withAddress(structured),
        step: 2,
        revision: initial.revision,
      );
      await app.onboarding.finishWithoutPin(draft.revision);
      await app.management.enterLocalOwner();
      var stored = await app.settings.load();
      expect(stored['address'], structured.formatted);
      expect(
        StoreAddress.fromSettings(stored).persistedJson(),
        structured.persistedJson(),
      );

      final product = await app.inventory.create(
        ProductInput(name: 'Synthetic item', sellingPrice: Rupiah(1200)),
        stockTracking: false,
      );
      var cart = await app.cart.open();
      cart = await app.cart.add(cart.id, product);
      final receipt = await app.checkout.submit(
        cart.id,
        cart.revision,
        const CheckoutInput(),
      );

      await app.settings.save(
        name: 'Renamed synthetic store',
        zone: 'Asia/Jakarta',
        address: structured.formatted,
      );
      stored = await app.settings.load();
      expect(stored[StoreAddress.column], structured.persistedJson());
      await app.settings.save(
        name: 'Renamed synthetic store',
        zone: 'Asia/Jakarta',
        address: 'Manual correction',
        addressParts: const StoreAddress(detail: 'Manual correction'),
      );
      stored = await app.settings.load();
      expect(stored[StoreAddress.column], isNull);
      expect(stored['address'], 'Manual correction');
      final snapshot = await db.read(
        (sql) => sql.query(
          'print_receipts',
          where: 'sale_transaction_id=?',
          whereArgs: [receipt.id.value],
        ),
      );
      expect(
        (jsonDecode(snapshot.single['snapshot_json'] as String)
            as Map)['address'],
        structured.formatted,
      );
    },
  );

  test(
    'structured payload must match the human-readable store settings text',
    () {
      const value = StoreAddress(
        detail: 'Synthetic',
        postalCode: '10110',
        regions: districtPath,
      );
      expect(
        () => StoreAddress.fromSettings({
          'address': 'mismatched text',
          StoreAddress.column: value.persistedJson(),
        }),
        throwsA(isA<Exception>()),
      );
    },
  );
}
