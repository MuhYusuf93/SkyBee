import 'package:flutter_test/flutter_test.dart';
import 'package:kasir_app/core/domain/qwerty_correction.dart';
import 'package:kasir_app/features/settings/application/settings_search_history.dart';
import 'package:kasir_app/features/settings/application/settings_search_index.dart';
import 'package:kasir_app/features/settings/domain/settings_registry.dart';
import 'package:kasir_app/l10n/app_localizations_en.dart';
import 'package:kasir_app/l10n/app_localizations_id.dart';
import 'package:kasir_app/l10n/localization.dart';

void main() {
  final index = SettingsSearchIndex();
  List<String> search(String query, {bool web = false}) => index
      .search(query, (entry) => entry.available((schema: 72, web: web)))
      .map((entry) => entry.id)
      .toList();

  test(
    'registry IDs, labels, parents and applicable destinations are coherent',
    () {
      final byId = {for (final entry in settingsEntries) entry.id: entry};
      expect(byId, hasLength(settingsEntries.length));
      for (final group in SettingsGroup.values) {
        expect(settingsIn(group, (schema: 72, web: false)), isNotEmpty);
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
      'loyaltu': 'customers.loyalty',
      'biometirk': 'security.biometric',
      'MDR': 'payments.methods.mdr',
      'admin fee': 'payments.admin',
      'member wajib': 'customers.required',
      'backup schedule': 'backup.schedule',
      'printer usb': 'receipts.printer',
      'supplier reminder': 'devices.notifications',
      'font size': 'devices.font',
      'color palette': 'devices.palette',
      'palet warna': 'devices.palette',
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
    expect(search('tax activation').first, 'tax.enabled');
    for (final query in ['mode gelap', 'dark mode']) {
      final matches = search(query);
      expect(matches.first, 'devices.appearance');
      expect(matches, contains('devices.palette'));
    }
    for (final query in ['tax', 'pajak', 'PPN', 'inclusive', 'PBJT']) {
      expect(
        search(query).any((id) => id.startsWith('tax.')),
        isTrue,
        reason: query,
      );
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
    'corrected concepts rank in both languages and keep their real path',
    () {
      final cases = {
        'backup.schedule': [
          'jadwal backup',
          'jadwal cadangan',
          'scheduled backup',
          'auto backup',
          'backup schedul',
          'backup schedlue',
        ],
        'backup.drive.automatic': [
          'aktifkan backup drive',
          'automatic drive backup',
        ],
        'security.owner.pinSetup': [
          'PIN pemilik',
          'owner PIN',
          'buat PIN',
          'set up PIN',
          'tanpa PIN',
          'without PIN',
        ],
        'payments.admin': ['aktifkan biaya admin', 'service charge'],
        'payments.admin.rule': ['jenis biaya admin', 'fee calculation type'],
        'payments.admin.fixed': ['nominal biaya admin', 'fixed admin fee'],
        'payments.admin.rate': ['persen biaya admin', 'admin fee rate'],
        'payments.admin.minimum': ['minimum biaya admin', 'minimum admin fee'],
        'payments.admin.maximum': ['maksimum biaya admin', 'maximum admin fee'],
        'payments.admin.scope': [
          'biaya admin per kategori',
          'administration fee scope',
          'selected products',
        ],
        'payments.admin.label': [
          'nama biaya admin pada struk',
          'fee name on receipt',
        ],
        'customers.loyalty.promo': [
          'poin dan promo',
          'earn points with promotions',
        ],
        'customers.loyalty.grace': [
          'masa tenggang loyalitas',
          'tier grace period',
        ],
        'customers.loyalty.rollingMonths': [
          'durasi periode bergulir',
          'rolling tier duration',
        ],
        'customers.loyalty.field.MaxAmount': [
          'batas nilai tukar poin',
          'maximum redemption amount',
        ],
        'customers.loyalty.field.MaxPercent': [
          'persentase maksimum poin',
          'maximum redemption percentage',
        ],
        'receipts.labels': [
          'lebar label',
          'label width',
          'tinggi label',
          'label height',
          'ukuran label',
          'label size',
          'jarak antarlabel',
          'label spacing',
          'offset label',
          'print offset',
        ],
        'payments.methods.mdr': ['MDR', 'biaya transaksi'],
      };
      for (final MapEntry(key: id, value: queries) in cases.entries) {
        for (final query in queries) {
          final matches = search(query);
          expect(matches.firstOrNull, id, reason: query);
          expect(matches.toSet().length, matches.length, reason: query);
          expect(matches.length, lessThanOrEqualTo(settingsResultLimit));
          expect(matches, isNot(contains('app.danger')));
        }
      }
      expect(
        search('jadwal cadangan', web: true),
        isNot(contains('backup.schedule')),
      );
      expect(
        search('label dimensions', web: true),
        isNot(contains('receipts.labels')),
      );
      final schedule = settingsById['backup.schedule']!;
      final path = [
        schedule.group!.label,
        ...settingParents(schedule).map((entry) => entry.label),
        schedule.label,
      ];
      expect(path.map((key) => localizedMessage(AppLocalizationsId(), key)), [
        'Data & Keamanan',
        'Backup & Google Drive',
        'Jadwal backup otomatis',
      ]);
      expect(path.map((key) => localizedMessage(AppLocalizationsEn(), key)), [
        'Data & Security',
        'Backup & Google Drive',
        'Automatic backup schedule',
      ]);
      for (final query in [
        'rs',
        'rx',
        'ph',
        'tx',
        'financial management',
        'manajemen pajak',
      ]) {
        expect(search(query), isNot(contains('app.danger')));
      }
    },
  );

  test('QWERTY geometry is symmetric across all 676 pairs', () {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz';
    const keyboard = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
    const offsets = [0.0, 0.25, 0.75];
    for (final a in alphabet.split('')) {
      final aRow = keyboard.indexWhere((row) => row.contains(a));
      final aX = keyboard[aRow].indexOf(a) + offsets[aRow];
      for (final b in alphabet.split('')) {
        final bRow = keyboard.indexWhere((row) => row.contains(b));
        final bX = keyboard[bRow].indexOf(b) + offsets[bRow];
        final expected = switch ((aRow - bRow).abs()) {
          0 => (aX - bX).abs() == 1,
          1 => (aX - bX).abs() <= 1.25,
          _ => false,
        };
        expect(qwertyNeighbors(a).contains(b), expected, reason: '$a/$b');
        expect(isKeyboardCorrection('s${a}bun', 's${b}bun'), expected);
      }
    }
    expect(
      qwertyNeighbors('s').split(''),
      unorderedEquals('awdxzeq'.split('')),
    );
    expect(qwertyNeighbors('q').split(''), unorderedEquals('was'.split('')));
    expect(qwertyNeighbors('p').split(''), unorderedEquals('ol'.split('')));
    expect(qwertyNeighbors('3'), isEmpty);
    expect(qwertyNeighbors('é'), isEmpty);
  });

  test('settings one edit across real labels and aliases', () {
    for (final query in ['retore', 'resttore', 'restorr', 'restroe']) {
      expect(isKeyboardCorrection(query, 'restore'), isTrue, reason: query);
      expect(search(query), contains('backup.restore'), reason: query);
    }
    for (final query in [
      'restorc',
      'restprez',
      'restroe retore',
      'restroe restroe',
    ]) {
      expect(search(query), isNot(contains('backup.restore')), reason: query);
    }
    expect(search('loyalti'), isNot(contains('customers.loyalty')));
    expect(search('font szie'), contains('devices.font'));
    expect(search('fpnt szie'), isNot(contains('devices.font')));
    expect(search('pfh'), isNot(contains('app.danger')));
    expect(search('resrt toko'), isNot(contains('app.danger')));
    expect(isKeyboardCorrection('a11bc', 'a1bc'), isFalse);
  });

  test('settings length bounds and long terms allow one edit', () {
    final original = settingsById['backup.restore']!;
    for (final length in [4, 7, 8, 32, 33]) {
      final target = 's${'l' * (length - 1)}';
      final fixture = SettingsSearchIndex([
        SettingEntry(
          original.id,
          original.group,
          original.target,
          original.label,
          [...original.aliases, target],
        ),
      ]);
      expect(
        fixture.search('w${target.substring(1)}', (_) => true),
        hasLength(length <= 32 ? 1 : 0),
        reason: '$length',
      );
      expect(
        fixture.search('w${target.substring(1, length - 1)}k', (_) => true),
        isEmpty,
        reason: 'two edits at $length',
      );
    }
  });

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
