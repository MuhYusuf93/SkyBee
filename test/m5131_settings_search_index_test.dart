import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/features/settings/application/settings_search_history.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';

void main() {
  final index = SettingsSearchIndex();
  List<String> search(String query, {bool web = false}) => index
      .search(query, (entry) => entry.available((schema: 71, web: web)))
      .map((entry) => entry.id)
      .toList();

  test(
    'registry IDs, labels, parents and applicable destinations are coherent',
    () {
      final byId = {for (final entry in settingsEntries) entry.id: entry};
      expect(byId, hasLength(settingsEntries.length));
      for (final group in SettingsGroup.values) {
        expect(settingsIn(group, (schema: 71, web: false)), isNotEmpty);
      }
      for (final entry in settingsEntries) {
        expect(entry.aliases, isNotEmpty, reason: entry.id);
        for (final locale in [AppLocalizationsId(), AppLocalizationsEn()]) {
          expect(localizedMessage(locale, entry.label), isNot(entry.label));
          if (entry.group != null) {
            expect(
              localizedMessage(locale, entry.group!.label),
              isNot(entry.group!.label),
            );
          }
        }
        if (entry.parent case final parent?) {
          expect(byId[parent]?.group, entry.group, reason: entry.id);
        }
      }
      expect(search('restore', web: true), contains('backup.web.restore'));
      expect(search('restore', web: true), isNot(contains('backup.restore')));
      expect(
        search('label profil', web: true),
        isNot(contains('receipts.labels')),
      );
      expect(
        index.search(
          'MDR',
          (entry) => entry.available((schema: 69, web: false)),
        ),
        isEmpty,
      );
    },
  );

  test('bilingual exact, prefix, substring, token and typo ranking', () {
    final cases = {
      'restore': 'backup.restore',
      'pulihkan': 'backup.restore',
      'pemulihan': 'backup.restore',
      'rest': 'backup.restore',
      'tore': 'backup.restore',
      'restroe': 'backup.restore',
      'retore': 'backup.restore',
      'backpu': 'backup.android',
      'pemabayaran': 'payments.methods',
      'loyalti': 'customers.loyalty',
      'biometirk': 'security.biometric',
      'MDR': 'payments.methods.mdr',
      'admin fee': 'payments.admin',
      'member wajib': 'customers.required',
      'backup schedule': 'backup.schedule',
      'printer usb': 'receipts.printer',
      'supplier reminder': 'devices.notifications',
      'font size': 'devices.font',
      'logo': 'store.logo',
      'fingerprint': 'security.biometric',
      '  BACKUP--JÁDWAL  ': 'backup.schedule',
      'reset toko': 'app.danger',
    };
    for (final MapEntry(key: query, value: expected) in cases.entries) {
      final matches = search(query);
      expect(matches, isNotEmpty, reason: query);
      expect(matches.first, expected, reason: query);
      expect(matches.toSet().length, matches.length);
      expect(matches.length, lessThanOrEqualTo(settingsResultLimit));
      if (expected != 'app.danger') {
        expect(matches, isNot(contains('app.danger')));
      }
    }
    for (final prefix in ['r', 're', 'res']) {
      expect(search(prefix), isNotEmpty, reason: prefix);
    }
    expect(
      search('wholesale'),
      containsAll(['pricing.manualWholesale', 'pricing.tiered']),
    );
    expect(
      search('tier'),
      containsAll(['pricing.tiered', 'customers.loyalty.tiers']),
    );
    expect(
      search('barcode'),
      containsAll(['catalog.barcode', 'receipts.labels']),
    );
    expect(
      search('cash'),
      containsAll(['payments.quick', 'payments.cash', 'payments.rounding']),
    );
    for (final unrelated in [
      'zzzzzz',
      'qz',
      'photo',
      'foto produk',
      'tax',
      'pajak',
      'split bill',
      'join bill',
    ]) {
      expect(search(unrelated), isEmpty, reason: unrelated);
    }
    for (final input in ['restore', 'cash', 'admin fee', 'r', 'tore']) {
      expect(search(input), search(input));
    }
  });

  test(
    'bounded edit distance handles insertion, deletion, replacement and adjacent swaps',
    () {
      expect(boundedSettingsDistance('restore', 'retore', 1), 1);
      expect(boundedSettingsDistance('restore', 'resttore', 1), 1);
      expect(boundedSettingsDistance('restore', 'restorc', 1), 1);
      expect(boundedSettingsDistance('restore', 'restroe', 1), 1);
      expect(boundedSettingsDistance('restpre', 'resotre', 1), greaterThan(1));
    },
  );

  test('history validates size, privacy, ordering and corrupted values', () {
    final values = SettingsSearchHistory.decode(
      '["Restore"," restore ","PIN","123456","MDR","cash"]',
    );
    expect(values, ['Restore', 'PIN', 'MDR']);
    expect(SettingsSearchHistory.remember(values, ' cash  '), [
      'cash',
      'Restore',
      'PIN',
    ]);
    expect(SettingsSearchHistory.remember(values, ' RestoRe '), [
      'RestoRe',
      'PIN',
      'MDR',
    ]);
    for (final secret in [
      'PIN 1234',
      'any@example.com',
      '89',
      'rk-2934-ef',
      ' ',
    ]) {
      expect(SettingsSearchHistory.remember(values, secret), values);
    }
    expect(SettingsSearchHistory.decode('{invalid'), isEmpty);
    expect(SettingsSearchHistory.decode('{"version": 1}'), isEmpty);
  });
}
