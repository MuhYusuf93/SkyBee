# Checkpoint M5.7.1 · Sesi 1

Cabang `codex/m571-session1` dimulai dari main lokal dan GitHub
`ee936506b5c6a2a6e4f5cca2ccbe49bad8a1a3b4`. Baseline rilis
0.5.8+30 memakai skema 61. [Penerimaan M5.8](M58_FINAL_ACCEPTANCE.md)
mencatat 1.092 PASS, 0 FAIL, dan 6 skip beralasan pada Windows, serta
rollout Poco F6 Owner dan Web lokal. M5.8 CLOSED, uji toko fisik READY,
dan soak M5.5 tetap dijeda.

Commit implementasi yang diperiksa ialah
`295c03b5d07a2662c92917f8d8ae1d4b2ddf9fe1`. Commit dokumentasi
setelahnya merekam bukti untuk sumber tersebut.

## Implementasi

- `lib/features/settings/` dan `lib/data/database/` menyimpan visibilitas
  checkout dan member wajib dalam revisi profil. Skema 62 menambah dua
  kolom, dengan nilai bawaan bagi profil dan draf lama. Pratinjau serta
  reset menggunakan jalur profil yang sama. Perubahan pintasan tidak
  mengubah epoch keanggotaan pencarian. [Skema](SCHEMA.md)
- `lib/features/cashier/` mempertahankan dropdown, tinjauan manual QRIS,
  komposisi kas dan pergantian Kasbon semua ke Tunai. Draf dengan QRIS
  tetap dapat ditinjau saat pintasan disembunyikan. Konfirmasi eksternal
  tetap terikat pada sesi layar dan revisi draf sesuai kontrak sebelumnya.
  `lib/features/cash_drawer/` memaksa visibilitas aktif bila audit
  diwajibkan. Sesi kas dan aturan pecahan tetap mengikuti ledger yang ada.
- Pemilihan member memakai pencarian terbatas yang sudah ada. Form
  terpisah menyiapkan draf tanpa menulis pelanggan. Checkout memvalidasi
  kebijakan serta identitas kembali ketika penjualan di-commit. Retry
  merujuk pada transaksi yang sudah tersimpan.
- `lib/features/receivables/` menampilkan saldo resmi, agregat seluruh
  riwayat, dan saldo sesudah tiap kejadian dengan cursor. Riwayat memakai
  fakta alokasi pembayaran, retur, dan pembatalan. Urutan audit membedakan
  kejadian pada milidetik yang sama. Pelunasan tetap
  mengikuti alokasi utang tertua terlebih dahulu. Teks baru tersedia
  dalam Bahasa Indonesia dan Inggris melalui `lib/l10n/`.
- Cakupan terarah ada di `test/m571_checkout_test.dart`, suite widget
  member, regresi pencarian M5.8, retur dan koreksi, serta
  `integration_test/m571_native_fixture.dart`.

## Bukti

Bukti lokal tersimpan di `build/m571-session1/`. APK fixture dibangun
melalui `tools/test_android.ps1 -PrepareOnly` dengan nama basis data
bernonce dan pekerjaan latar ditangguhkan. Runner ADB memakai verifikasi
Android normal dan pemasangan in-place. Hanya paket
`com.example.kasir_app.integration` yang dipasang atau dikembalikan.
APK checkpoint Profil 0.5.8+30 dengan skema 62 memiliki SHA-256
`205bf83ac2cd473bbb97b747c9035bb0bbd31ffc2f29bc1fc09cb233a6ee7b0b`.

Windows pada sumber akhir menghasilkan 94 PASS, 0 FAIL, 0 SKIP dalam
sembilan suite terarah, exit 0. Log `session1-windows.log` mencakup
checkout, drawer, widget member, profil, pencarian dalam, pembayaran
gabungan, retur, dan koreksi. Uji ulang ledger dan checkout secara
terpisah menghasilkan 30 PASS, 0 FAIL. Bukti mencakup validasi snapshot
V61 sebelum dan sesudah migrasi,
integritas basis data, retensi konfigurasi dan QRIS, penguncian kedua
preferensi, rollback, retry, pemisahan pelanggan transaksi berikutnya,
dan urutan saldo retur serta koreksi. Lihat `ledger-verified.log`.
`flutter analyze --no-pub`, formatter, dan `git diff --check` bersih.

| Perangkat | Uji SQLCipher | APK fixture awal dan data |
| --- | --- | --- |
| Poco F6 | PASS skema 62, member wajib, retry, dan saldo kasbon 5.000 | APK awal identik, 1.800 sidik jari fixture cocok. Paket reguler dan Owner lolos perbandingan sidik jari. |
| Realme C11 | PASS skema 62 pada ARM32 setelah layar terbuka | APK awal identik dan 21 sidik jari fixture cocok. |
| DV8910 | PASS skema 62 pada ARM32 | APK awal identik dan 1.574 sidik jari fixture cocok. |

Log perangkat akhir ialah `poco-verified.log`, `realme-verified.log`,
dan `dv-verified.log`. Cakupannya adalah operasi SQLCipher, bukan uji
gestur, pemindai fisik, atau pengukuran performa katalog.

Putaran awal menemukan urutan UUID yang dapat menukar dua retur dengan
waktu sama. Sumber akhir menggunakan urutan audit. Realme pada percobaan
awal tertahan penguncian layar dan lulus setelah pengguna membukanya.
Fixture awal juga meninggalkan material kunci tersendiri untuk basis data
uji bernonce. Fixture berikutnya menghapus basis data dan kuncinya sendiri
sebelum pemeriksaan sidik jari. Tidak ada reset paket atau data lama.

## Sesi 2A · Kompatibilitas profil

Dasar cabang `codex/m571-session2a` ialah checkpoint Sesi 1
`71ba7ccf8e1961fe73b233b13ca3dc1ed3107e46`. Audit mengonfirmasi dua
masalah. Penulisan pintasan atau pemaksaan pintasan kas bisa mengubah
status toko tanpa preset asal menjadi Disesuaikan. Pengaturan memakai mode
sesi, sedangkan penyimpanan memakai mode terkonfigurasi. Perbedaan itu
muncul ketika konfigurasi berlaku mulai sesi berikutnya.

- Toko migrasi tanpa preset asal mempertahankan status dan nilai biaya
  lama saat mengubah pintasan. Pratinjau yang hanya mengubah pintasan
  juga mempertahankan asal dan versi preset. Toko dengan preset tetap
  mencatat penyesuaian pada asal yang sama.
- Ledger kas menentukan kewajiban visibilitas berdasarkan audit
  terkonfigurasi atau sesi audit terbuka, termasuk sesi hari sebelumnya.
  Pengaturan, pratinjau, menu kasir, dan checkout menggunakan aturan itu.
  Pratinjau OFF ditolak jika kewajiban muncul sebelum diterapkan.
  Pintasan tetap ON ketika kewajiban terakhir berakhir.
- Keempat preset M5.8, nilai bit UI 3/7/63/63, nilai awal checkout 15,
  identitas member, skema 62, serta aturan kas dan pencarian tetap berlaku.
  Pengujian widget juga memeriksa pintasan tersembunyi sebelum audit
  dijadwalkan dan perpindahan menu saat pintasan menjadi wajib.

Sumber yang diuji ialah `7a9ea36351751992cd3a4447dd23b04506a01c38`.
Windows lulus 46 kasus pada lima suite dan satu kasus widget terarah,
total 47 PASS, 0 FAIL, 0 SKIP. Regresi mencakup penyimpanan ulang
preferensi setelah restart, pratinjau yang kedaluwarsa setelah audit
dijadwalkan, serta checkout dan penerimaan selama pencarian mengantre.
Analyzer dan formatter bersih. Percobaan widget awal menemukan menu
yang sempat membaca nilai bawaan saat pemuatan. Menu sekarang membaca
preferensi yang tersimpan ketika dibuka. Uji ulang lulus.

Poco F6 lulus SQLCipher pada skema 62, termasuk transisi konfigurasi
audit, penurunan preset, penutupan, serta checkout dan saldo kasbon.
APK fixture dibangun dengan `tools/test_android.ps1 -PrepareOnly` untuk
ARM64, SHA-256
`201a27eb9096dc4e47049a8d7755b08e9dbe73e8ea72a909cdadb8b8d35b6a32`.
Runner ADB memulihkan APK fixture awal dan mencocokkan 1.800 sidik jari
fixture serta sidik jari paket reguler dan Owner. Bukti Realme C11 dan
DV8910 dari Sesi 1 dipakai kembali. Log Sesi 2A berada di
`build/m571-session2a/`, terutama `final-windows.log`, `final-widget.log`,
`final-analyze.log`, `final-native-build.log`, dan `poco.log`.

## Sesi 2B · Penyempurnaan uji toko

Sumber kandidat `9e398faa2f712dcbe0d5138d23969b2206842140`,
versi 0.5.8+31, skema 62. Keempat preset M5.8 dan kontrak pencarian
tetap berlaku. Status M5.8 tetap CLOSED dan soak M5.5 tetap dijeda.

- Penambahan barang berhasil memberi tanda visual dan getaran singkat.
  Penolakan dan kode tidak dikenal memiliki tanda galat, sedangkan
  checkout sukses diberi umpan balik sesudah commit. Tombol suara dan
  getaran independen disimpan di perangkat melalui preferensi native
  atau penyimpanan lokal browser. Uji logis tidak membuktikan kekuatan
  getaran atau keterdengaran perangkat.
- Label kasbon dibedakan dari label piutang pelanggan dan hutang
  supplier. Riwayat sale, snapshot struk, dan aturan keuangan tetap
  menggunakan fakta sebelumnya. Tombol Urungkan berhenti berlaku saat
  token kedaluwarsa, draft berganti, atau revisi berubah.
- Uji reproduksi mengirim Enter saat empat digit sementara masih
  dapat berubah dan sebelumnya memicu submit langsung. Enter kini
  mengikuti jendela 200 ms yang sama, menunggu komposisi IME selesai
  dan menolak input panjang secara utuh. Uji sintetis ini tidak
  merekam urutan IME OEM pada laporan awal pengguna.
- Ekspor manual Android menyarankan nama `backup-skybee-kasir`
  dengan waktu snapshot dalam zona yang tercatat pada manifest.
  Dialog edit dan pemilih dokumen tetap berlaku. Web menggunakan
  pola yang sama dan ekstensi yang sebelumnya dipakai Web,
  `.skybee-web`. Format, ID internal, dan kunci arsip tidak berubah.

### Bukti checkpoint

Log di `build/m571-session2b/`. Putaran terarah temuan tambahan
56 PASS, 0 FAIL, 3 skip guard native. Render struk ID dan EN lulus
2 kasus pada pengujian ulang. Analyzer bersih. Putaran Windows awal
pada `1dc603d` berakhir 1.094 PASS, 9 FAIL, 6 SKIP. Penyebab
termasuk locator teks lama, menu kasir yang menunggu pembacaan preferensi
sebelum muncul, dan fixture checkout yang belum memakai draf member
tervalidasi. Uji terarah yang terkena telah diperbarui atau diperbaiki.
Regresi Windows kandidat akhir dicatat terpisah di `windows-acceptance/`.

Probe Poco lulus pemulihan SQLCipher untuk arsip V57, V61, dan V62.
Uji ulang berkas ekspor bernama baru juga lulus fungsi. Pada uji ulang
itu APK fixture awal kembali, tetapi perbandingan paket yang dilindungi
mendeteksi sidik jari berubah saat data Owner sedang diakses. Verifikasi
isolasi putaran itu tidak dinyatakan lulus. Arsip operasional baru sedang
divalidasi oleh pengguna lewat pratinjau tanpa mengganti basis data Owner.

Chrome terisolasi membuka fixture +30 dengan kandidat +31, menambah
produk, menyimpan kedua sakelar secara independen, memuat ulang, dan
mengunduh arsip terenkripsi dengan pola nama baru. APK +31 melewati
verifikasi paket, sertifikat, tiga ABI, dan alignment 16 KiB. SHA-256 APK
`9e9e70aec430172cea0d073d5f4596ea22ad137de72edff500cf26997792c8c4`.
Pemasangan Owner, promosi Web standar, integrasi main, dan penutupan
menunggu seluruh syarat penerimaan. Impor/ekspor katalog tetap M5.9.
