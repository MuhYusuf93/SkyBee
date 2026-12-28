import 'dart:convert';
import 'dart:io';

import 'package:kasir_app/app/app_version.dart';
import 'package:kasir_app/data/database/investor_schema.dart';
import 'package:kasir_app/data/database/manual_finance_schema.dart';
import 'package:kasir_app/features/finance/application/business_analytics_models.dart';
import 'package:kasir_app/features/finance/application/business_report_models.dart';
import 'package:kasir_app/features/settings/domain/store_profile.dart';
import 'package:kasir_app/features/settings/presentation/store_mode_comparison_values.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Copy = (String id, String en);
typedef Mode = (StoreProfileTemplate, StoreProfileValues);

/// Produces the text and values for the public, bundled comparison document.
/// Existing labels and preset decisions are shared with the legacy web table.
void main() {
  test('read comparison defaults from the current app', () {
    final path = Platform.environment['SKYBEE_MODE_CATALOG_OUTPUT'];
    if (path == null) throw StateError('Run tools/generate_store_mode_pdf.py');
    File(path).writeAsStringSync(jsonEncode(_catalog()));
  });
}

Map<String, Object> _catalog() {
  final profiles = [
    for (final template in StoreProfileTemplate.values)
      (template, StoreProfileValues.defaults(template)),
  ];
  final legacy = {
    for (final (template, _) in profiles)
      template: storeModeComparisonValues(template),
  };
  final output = <String, Object>{};
  for (final (locale, id) in [('id', true), ('en', false)]) {
    final arb =
        jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
            as Map<String, Object?>;
    String tr(String key) => arb[key] as String;
    String text(Copy copy) => id ? copy.$1 : copy.$2;
    String state(bool enabled) =>
        enabled ? (id ? 'Aktif' : 'On') : (id ? 'Nonaktif' : 'Off');
    String requiredField(bool enabled, bool required) => enabled
        ? required
              ? (id ? 'Wajib' : 'Required')
              : (id ? 'Opsional' : 'Optional')
        : state(false);
    final separate = id ? 'Atur terpisah' : 'Separate setup';
    final conditional = id ? 'Bersyarat' : 'Conditional';
    final sections = <Map<String, Object>>[];
    var rows = <List<String>>[];
    void section(Copy title, Copy note) {
      rows = [];
      sections.add({'title': text(title), 'note': text(note), 'rows': rows});
    }

    void row(String label, String Function(Mode mode) value) =>
        rows.add([label, for (final profile in profiles) value(profile)]);
    void known(String key) =>
        row(tr(key), (mode) => tr(legacy[mode.$1]![key]!));
    void flag(Copy label, bool Function(StoreProfileValues value) enabled) =>
        row(text(label), (mode) => state(enabled(mode.$2)));
    void common(Copy label, String value) => row(text(label), (_) => value);

    section(
      ('Profil, peran, dan Kasir', 'Profiles, roles, and cashier'),
      (
        'Rekomendasi pola dan stok berlaku saat penyiapan. Akses Pemilik, Kasir dan Gudang mengikuti peran aktual. Tombol cepat hanya mengubah letak akses.',
        'Task and stock recommendations apply during setup. Owner, Cashier and Warehouse access follows the actual role. Shortcuts change where an action is found.',
      ),
    );
    known('m53TaskPattern');
    known('m53StockMode');
    common((
      'Kasir dan pencarian Cepat/Global/Grup',
      'Cashier and Quick/Global/Group search',
    ), id ? 'Tersedia' : 'Available');
    common((
      'Pencarian Mendalam (filter dan pengurutan)',
      'Deep Search (filters and sorting)',
    ), conditional);
    flag(('Favorit Kasir', 'Cashier favorites'), (v) => v.ui.favorites);
    known('barcodeOptional');
    common(('Pemindai kamera atau HID', 'Camera or HID scanner'), conditional);
    known('m572ModeCreditShortcut');
    known('m572ModeReturnsShortcut');

    section(
      ('Barang dan Gudang', 'Products and warehouse'),
      (
        'Pelacakan aktif menentukan stok fisik, batch, dan opname yang relevan. Arsip dan data historis tetap tersimpan ketika fitur disembunyikan.',
        'Tracking governs physical quantities, batches and applicable stocktakes. Archived and historical data remains when a feature is hidden.',
      ),
    );
    flag((
      'Kategori produk',
      'Product categories',
    ), (v) => v.allows(StoreProfileFeature.categories));
    flag((
      'Pemasok barang',
      'Product suppliers',
    ), (v) => v.allows(StoreProfileFeature.suppliers));
    flag(('Grup produk', 'Product groups'), (v) => v.groups);
    flag(('Varian produk', 'Product variants'), (v) => v.variants);
    flag((
      'Ukuran tunggal',
      'Single size',
    ), (v) => v.allows(StoreProfileFeature.singleSize));
    flag(('Beberapa ukuran', 'Multiple sizes'), (v) => v.multipleSizes);
    flag((
      'Kemasan dan multisatuan',
      'Packages and multiple selling units',
    ), (v) => v.packaging);
    row(
      text(('Harga beli awal', 'Initial purchase cost')),
      (m) => requiredField(
        m.$2.allows(StoreProfileFeature.purchaseCost),
        m.$2.ui.requirePurchaseCost,
      ),
    );
    row(
      text(('Stok awal', 'Opening stock')),
      (m) => requiredField(
        m.$2.allows(StoreProfileFeature.initialStock),
        m.$2.ui.requireInitialStock,
      ),
    );
    flag((
      'Form barang terperinci',
      'Detailed product form',
    ), (v) => v.ui.detailedProductForm);
    known('stockAndExpiryWarnings');
    common((
      'Penerimaan dan batch terlacak',
      'Receiving and tracked batches',
    ), conditional);
    flag((
      'Keterangan rak',
      'Shelf reference',
    ), (v) => v.allows(StoreProfileFeature.shelves));
    flag((
      'Opname lanjutan',
      'Advanced stocktake',
    ), (v) => v.allows(StoreProfileFeature.advancedStocktake));
    common((
      'Kerusakan, kehilangan dan penghapusan fisik',
      'Damage, loss and physical disposal',
    ), conditional);
    flag((
      'Tagihan, pembayaran dan retur pemasok',
      'Supplier invoices, payments and returns',
    ), (v) => v.allows(StoreProfileFeature.supplierFinance));
    known('storeProfileWarranty');

    section(
      ('Harga, pelanggan, dan loyalitas', 'Pricing, customers, and loyalty'),
      (
        'Pengaturan harga memerlukan aturan yang sah. Pilihan terbaik mengikuti kebijakan checkout. Kasbon, pelunasan dan retur mempertahankan fakta transaksi asal.',
        'Pricing needs an applicable rule. The best price follows checkout policy. Receivables, repayments and returns retain the original transaction facts.',
      ),
    );
    known('storeProfileWholesale');
    for (final key in [
      'm510TieredWholesale',
      'm510Categories',
      'm510SpecialPrices',
      'm510ProductPromos',
      'm510TransactionPromos',
      'm510PackagePromos',
      'm510Scheduling',
    ]) {
      known(key);
    }
    known('storeProfileIdentity');
    common((
      'Poin, tingkat dan penukaran',
      'Points, tiers and redemption',
    ), separate);
    common((
      'Pelunasan dan riwayat kasbon',
      'Repayments and credit history',
    ), conditional);
    common((
      'Retur, karantina dan refund',
      'Returns, quarantine and refunds',
    ), conditional);

    section(
      ('Pembayaran, pajak dan keuangan', 'Payments, tax and finance'),
      (
        'Metode dan biaya penyedia dikonfigurasi menurut kebutuhan toko. Penataan keuangan, laporan dan Investor mengikuti aktivasi, izin Pemilik, data dan periode yang berlaku.',
        'Set up payment methods and provider fees for the store. Finance, reports and Investor depend on activation, Owner permissions, facts and the applicable period.',
      ),
    );
    flag(('Pencatatan tunai', 'Cash recording'), (v) => v.ui.cashRecording);
    flag(('Pilihan QRIS manual', 'Manual QRIS option'), (v) => v.ui.qris);
    flag((
      'Kasbon dalam checkout',
      'Credit option in checkout',
    ), (v) => v.ui.credit);
    flag((
      'Pilihan member dalam checkout',
      'Member option in checkout',
    ), (v) => v.ui.member);
    row(
      text(('Member wajib dalam checkout', 'Member required in checkout')),
      (m) => requiredField(m.$2.ui.member, m.$2.ui.mandatoryMember),
    );
    common((
      'Metode khusus dan pembayaran campuran',
      'Custom methods and split payment',
    ), separate);
    common((
      'Estimasi MDR dan biaya admin',
      'MDR estimates and admin charges',
    ), separate);
    common((
      'Pajak inklusif/eksklusif dan setoran',
      'Inclusive/exclusive tax and remittance',
    ), separate);
    known('storeProfileCashAudit');
    known('employeeManagement');
    known('attendanceTitle');
    known('attendanceSchedules');
    known('attendanceShifts');
    known('attendanceBreaks');
    known('attendanceLeaveRequests');
    known('attendanceOvertime');
    row(
      text((
        'Pemasukan, pengeluaran, modal, penarikan dan transfer',
        'Income, expenses, capital, withdrawals and transfers',
      )),
      (m) => switch (manualFinanceDefaultFlags(m.$1.name)) {
        0 => state(false),
        31 || 63 => state(true),
        _ => throw StateError('Unknown manual finance defaults'),
      },
    );
    row(
      text((
        'Pembelian aset dan pinjaman pokok',
        'Asset purchase and loan principal',
      )),
      (m) => state(
        manualFinanceDefaultFlags(m.$1.name) & ManualFinanceKind.asset.flag !=
            0,
      ),
    );
    row(
      text((
        'Rincian, posisi dan ekspor Bisnis',
        'Business details, position and export',
      )),
      (m) => switch (BusinessReportOption.defaults(m.$1.name)) {
        0 => state(false),
        5 => id ? 'Rincian + ekspor' : 'Details + export',
        7 => id ? 'Ketiganya' : 'All three',
        _ => throw StateError('Unknown business report defaults'),
      },
    );
    row(
      text((
        'Rincian, target dan anggaran Analitik',
        'Analytics details, targets and budgets',
      )),
      (m) => switch (AnalyticsOption.defaults(m.$1.name)) {
        0 => state(false),
        1 => id ? 'Rincian' : 'Details',
        7 => id ? 'Ketiganya' : 'All three',
        _ => throw StateError('Unknown analytics defaults'),
      },
    );
    common((
      'Rekonsiliasi dan tutup periode',
      'Reconciliation and period close',
    ), conditional);
    row(
      text((
        'Investor setelah Keuangan aktif',
        'Investor after Finance activation',
      )),
      (m) => state(investorDefaultEnabled(m.$1.name)),
    );
    common((
      'Kesepakatan, hak periode dan distribusi Investor',
      'Investor agreements, period entitlements and distributions',
    ), conditional);

    section(
      ('Keamanan, perangkat dan backup', 'Security, devices and backup'),
      (
        'Hardware memerlukan dukungan perangkat, profil dan izin. LAN memakai satu host berwenang dan satu klien Gudang. Drive adalah cadangan opsional.',
        'Hardware requires compatible devices, profiles and permissions. LAN uses one authoritative host and one Warehouse client. Drive is optional backup storage.',
      ),
    );
    common((
      'PIN, peran dan biometrik opsional',
      'PIN, roles and optional biometrics',
    ), separate);
    common(('Backup Aman', 'Secure Backup'), id ? 'Bawaan' : 'Default');
    common((
      'Backup Sederhana',
      'Simple Backup',
    ), id ? 'Pilihan sadar' : 'Opt-in');
    common((
      'Jadwal backup, tunda dan Google Drive',
      'Backup schedule, snooze and Google Drive',
    ), separate);
    common(('Struk dan pencetakan ulang', 'Receipt and reprint'), conditional);
    common((
      'Label Code128/QR, kontinu atau gap',
      'Code128/QR labels, continuous or gap',
    ), conditional);
    common(('LAN host dan Gudang', 'LAN host and Warehouse'), separate);

    output[locale] = {
      'title': tr('m572ModeCompare'),
      'profileNames': [
        for (final (template, _) in profiles) tr(legacy[template]!.keys.first),
      ],
      'featureColumn': id ? 'Fitur dan aturan' : 'Feature and policy',
      'legend': text((
        'Aktif/Nonaktif menunjukkan bawaan. Atur terpisah memerlukan pengaturan sendiri. Bersyarat mengikuti peran, data, fitur terkait atau perangkat. Custom memakai template awal yang dapat disesuaikan.',
        'On/Off describes defaults. Separate setup means an independent setting. Conditional depends on role, data, related features or hardware. Custom starts from an editable template.',
      )),
      'version': 'SkyBee $appVersion',
      'sections': sections,
    };
  }
  return output;
}
