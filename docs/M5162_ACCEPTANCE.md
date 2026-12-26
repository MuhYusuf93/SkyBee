# Penerimaan M5.16.2 · Keandalan operasional dan UX

Hasil berikut merupakan penerimaan awal +75. Bukti kandidat berikutnya
berada di [penerimaan penyempurnaan akhir](M5162_FINAL_REFINEMENT.md).

**Status CLOSED.** Basis `aaebb0745700c6894923089bed8f35f929b62cc9`
berasal dari `main`, versi `0.5.16+74 / V84` sesudah penyempurnaan
M5.16.1 CLOSED. Kode dari `codex/m5162-operational-reliability`
ditutup pada `main` sebagai `0.5.16+75 / V84`. Skema tetap V84.
Realme C11 menyelesaikan gerbang perangkat terakhir pada 27 Desember 2026
waktu host. Tahap induk M5.16 tetap OPEN.

## Kontrak, perubahan dan bukti

| Acuan | Pemeriksaan | Pelaksanaan |
| --- | --- | --- |
| §1.1–1.3 | `CashierStore` menyimpan penjualan, stok, pembayaran dan draf dalam transaksi yang sama. Pada baseline dengan injeksi kegagalan pascacommit, Provider lama mengembalikan null untuk penjualan yang sudah tersimpan. | `CheckoutService.checkoutResult` mengikat pemeriksaan ke draf dan generasi workspace asal. `CheckoutProvider` memulihkan penjualan yang sama, menawarkan pemeriksaan ulang jika hasil belum pasti, atau mempertahankan draf saat rollback terkonfirmasi. Teks tahap muncul setelah 400 ms. `m5_checkout_test.dart`, `cashier_sql_test.dart`, fixture proses Android dan Chromium. |
| §1.4 | Scheduler, consent, batas waktu dan lease sudah dipakai bersama oleh UI dan worker. | Scheduler tetap sama. Tambah pemeriksaan konfigurasi 1, 2 dan 3 jam. Fixture Android menjalankan dua checkout dan membuka sendiri arsip SQLCipher Aman dari lease snapshot, serta memeriksa arsip Sederhana. |
| §2 | Mesin harga kanonis menyelesaikan aturan bertumpuk, pajak dan biaya admin serta menyimpan alokasi historis. | Tinjauan yang sudah ada membuka total sebelum pembulatan, perubahan nominal dan nama aturan adaptif yang berubah bila tersedia. Penerimaan memvalidasi ulang usulan. Harga yang berubah lagi membatalkan penerimaan. Data nominal pembayaran tetap tersedia untuk dicocokkan, dengan review eksternal dan hitungan kembalian mengikuti revisi baru. `cashier_sql_test.dart`, `m510_pricing_test.dart`, `m510_pricing_stress_test.dart`, fixture UI Android. |
| §3 | Retur mengurangi piutang lebih dahulu, dengan transaksi refund sesuai pembayaran aktual. | Sumber yang sama memasok piutang sebelum dan sesudah serta kewajiban refund. Fixture satu mencatat Rp20.000 → Rp14.000 tanpa refund. Retur berikutnya mengurangi Rp14.000 menjadi Rp0 dan menghasilkan kewajiban refund Rp10.000. `m54_sale_returns_test.dart`, widget ID/EN pada lebar 320 dan teks 2×, `m54_checkout_settlement_test.dart`. |
| §4 | Stok bebas jual, FEFO, kuantitas historis dan Gudang LAN berasal dari service kanonis. | Regresi checkout, pesanan/reservasi, retur, sumber pajak dan retry LAN saat respons hilang. `cashier_sql_test.dart`, `m55_lan_test.dart`, `m582_store_profile_test.dart`. Verifikasi paket LAN yang sudah ada memakai perangkat sintetis di Windows. |
| §5 | Hak poin berdasarkan penjualan, pelunasan, retur dan versi program yang berlaku. | `m512_loyalty_test.dart`, `m512_loyalty_edges_test.dart` dengan pelunasan dan retur serta pakai ulang fakta historis. Label poin tersedia dan tertunda memakai layar Member yang sudah ada. |
| §6 | Struk berawal dari penjualan tersimpan. Status transport dan kertas tercetak dipisahkan dalam kebijakan struk. | `m53_receipt_policy_test.dart`, `m53_receipt_document_test.dart`, pemulihan sesuai ID penjualan pada fixture baru. Transport fisik dan keluaran kertas belum diobservasi dalam milestone ini. |
| §7 | Empat profil, katalog pengaturan, fokus pencarian, Filter/Scan Camera, serta satu Undo dengan batas waktu/revisi. | UI baru berada di Bayar, dialog tinjauan harga dan pratinjau retur. Uji `cashier_provider_test.dart`, `cashier_layout_test.dart`, `m5131_settings_search_index_test.dart`, `m582_store_profile_test.dart` dan rollback/Undo di `cashier_sql_test.dart`. Bukti teks besar dan keyboard memakai widget sintetis. |

## Gerbang backup §1.4

| Kasus | Hasil Windows dan cakupan fixture |
| --- | --- |
| Default 21.00, zona Asia/Jakarta | Pada 21.00, 22.00 dan 23.00, tunda tersimpan hingga satu jam berikutnya dengan deadline tetap 00.00. Pada 00.00, opsi tunda ditolak dan eksekusi berhasil sekali. |
| Batas yang dikonfigurasi | Target 21.00 dengan batas 1, 2 dan 3 jam berakhir berturut-turut pada 22.00, 23.00 dan 00.00. Aksi 30 menit sebelum tiap batas terpotong ke batas tersebut. Buka ulang DB dan pergantian boot mempertahankan penundaan. Uji zona waktu dan jadwal lain memakai jam toko. |
| 23.30 dan UI saat deadline | Tunda default berakhir pada 00.00. Jam mundur atau boot tidak memperpanjang deadline. Widget ID/EN memeriksa perubahan aksi di dialog yang masih terbuka. |
| Peran, consent, dan worker | Jadwal yang telah berizin dapat dipicu dari Kasir/Pemilik. Pengaturan jadwal memerlukan otorisasi Pemilik. Worker dan UI berebut klaim yang sama. Persetujuan dan retry memakai fixture. |
| Checkout dan lease | Windows menahan SQL checkout aktif saat jam bergeser dari 23.30 ke 00.00. Klaim worker menunggu, lalu hanya satu penjualan Rp125.000 diposting. Fixture Android menahan pekerjaan pembayaran yang sudah berizin, mengantrekan snapshot, lalu menahan lease sumber saat checkout kedua masuk. Setelah ekspor, checkout kedua selesai saat tahap verifikasi/unggah sintetis masih ditahan. Arsip berisi satu penjualan, workspace dua. Trigger ulang menyisakan satu hasil backup. |
| Gagal sementara | `m5101_backup_scheduler_test.dart` mensimulasikan kegagalan sementara, persistensi retry dan penolakan hasil yang kedaluwarsa. Drive tidak diakses. Waktu eksekusi WorkManager pada penjadwalan riil tidak diukur. |

Uji jam terkontrol berada di `test/m5101_backup_scheduler_test.dart`.
Uji perangkat memakai `integration_test/m5101_scheduled_backup_test.dart`
dengan `KASIR_M5162_BACKUP=true` untuk V84 dan database sintetis terpisah.

## Bukti lingkungan dan perangkat

Windows menjalankan batch checkout, SQL kasir, harga, dan scheduler, lalu
batch lintas pembayaran/refund, struk, harga, loyalitas, LAN, profil, dan
pengaturan. Uji ulang UI memverifikasi satu dialog untuk ketukan Bayar
berulang dan lokalisasi ID/EN untuk status checkout, tinjauan harga dan
retur. [Bukti Windows](evidence/m5162/windows.json).
Stress harga pada 10.003 SKU dan 503 aturan mengukur P95
8.685 µs untuk 20 kutipan harga, 18.942 µs untuk 60 scan dan tambah
serta 38.481 µs untuk checkout pada fixture yang sama. Ini pengukuran
Windows, sedangkan P95 ringkasan laporan V84 tetap bukti lama M5.16.1.

Chromium terisolasi menjalankan `m5162_checkout_web_flow.dart`. Rollback
mempertahankan draf, pengajuan berikutnya memulihkan respons yang hilang,
kemudian reload memverifikasi satu penjualan dan pergerakan stok yang sama.
Waktu skenario pertama 1.266 ms dan pembukaan kembali 259 ms, satu sampel
masing-masing. Putaran memakai profil Chromium sintetis.
[Bukti Chromium](evidence/m5162/chromium.json).

| Perangkat | Bukti penerimaan |
| --- | --- |
| DV8910 / AX810 / DV8947-KIX, Android 11 | Backup V84, pemulihan checkout dan UI kasir lulus. Salin APK pada percobaan awal melewati batas waktu. Retry memakai salinan lokal yang hash-nya cocok. Uji proses memulihkan penjualan asal sesudah dua penghentian terencana. UI memverifikasi fokus pencarian, tombol Filter/Scan Camera dan tinjauan Rp165.000 → Rp176.000. P95 tambah barang 181.252 µs (20 sampel), tinjauan ke Bayar 288.586 µs (satu sampel). Tidak ada ANR atau exit tak terduga pada proses terminal. Nilai stay-awake 0 terverifikasi tanpa perubahan. |
| Realme C11 / RMX3231, Android 11 ARM32 | Backup V84, pemulihan checkout dan UI kasir lulus dengan hash APK yang sama seperti dua perangkat lain. Backup memverifikasi arsip Aman dan Sederhana serta dua checkout. Dua penghentian proses terencana membuktikan rollback dan pemulihan satu penjualan asal. Pemulihan SQL dan rekonsiliasi akhir 6.527 ms sesudah proses dibuka kembali (satu sampel). UI membuktikan perubahan lebar fokus, tombol Filter/Scan Camera, satu tinjauan untuk ketukan berulang dan Rp165.000 → Rp176.000. P95 tambah barang 279.692 µs (20 sampel), scan tepat ke keranjang 358.382 µs dan tinjauan ke Bayar 385.121 µs (masing-masing satu sampel). UID dan data fixture awal cocok. Tidak ada ANR atau exit tak terduga pada proses terminal. [Backup](evidence/m5162/realme-backup.json) · [Pemulihan](evidence/m5162/realme-recovery.json) · [UI kasir](evidence/m5162/realme-cashier-ui.json) |
| Poco F6 / peridot, Android 16 | Backup V84, pemulihan checkout, dan UI kasir lulus. Dua penghentian terencana memverifikasi rollback dan pemulihan satu penjualan Rp125.000, HPP Rp50.000, stok 3 → 2. Tinjauan menampilkan Rp165.000 → Rp176.000 dengan selisih Rp11.000. P95 tambah barang 122.465 µs (20 sampel), tinjauan ke Bayar 163.124 µs (satu sampel). UID dan kedua paket terlindungi terverifikasi. Tidak ada ANR atau exit tak terduga pada proses terminal fixture. |

Fixture proses Android memakai `m5162_checkout_recovery_test.dart`, dengan
dua marker penghentian yang ditangani runner ADB khusus paket integrasi
`com.example.kasir_app.integration`. Hasil UI Android memakai input sintetis.
TalkBack, scanner fisik, pencetak kertas dan jaringan Drive pemilik
merupakan observasi perangkat terpisah dan belum diklaim di sini.

P95 UI Realme C11 yang terukur pada kandidat adalah 279.692 µs. Angka
historis 218.916 µs pada fixture 20 penambahan memakai build dan skema
M5.10 yang lebih lama. Jalur penambahan barang dan jumlah query di
dalamnya tetap sama dalam M5.16.2. Perbandingan lintas build ini belum
mengisolasi penyebab selisih. P95 ringkasan laporan M5.16.1 mengukur jalur
lain. [Bukti M5.10](evidence/m510/acceptance.json).

Artefak dan hasil terpilih dicatat pada [bukti sintetis](evidence/m5162).
Backup dan pemulihan proses memakai build dari checkpoint `c5a3234`.
Perubahan setelah itu menyentuh navigasi dialog dan lokalisasi UI. Fixture
UI dari `99f61c0` diuji ulang setelah perbaikan. Dua percobaan UI Poco
sebelumnya menemukan target ketukan fixture yang beririsan dengan kontrol
baris serta label mentah dari lookup lokalisasi. Keduanya diperbaiki
sebelum uji ulang. [Identitas APK](evidence/m5162/android-artifacts.json).
APK fixture dan log mentah disimpan lokal di `build/m5162`. Untuk
mengulang, siapkan APK melalui `tools/test_android.ps1 -PrepareOnly
-BuildMode profile` pada perangkat yang siap. Gunakan
`KASIR_FIXTURE_BACKGROUND_PAUSED=true` untuk seluruh fixture, dan
`KASIR_M5162_CASHIER_UI=true` untuk `m510_cashier_ui_test.dart`.
`tools/run_m510_android.py` memverifikasi pemasangan integrasi in-place dan
sidik jari paket terlindungi. Untuk uji proses gunakan marker hasil
`M5162_RECOVERY_RESULT` dan marker restart berurutan
`M5162_INTERRUPT_BEFORE_COMMIT`, `M5162_INTERRUPT_AFTER_COMMIT`.

## Pemasangan mandiri Poco F6

Satu pembaruan in-place `com.example.kasir_app.skybee` dari +74/V84 ke
+75/V84 dipasang dan terverifikasi setelah commit penutupan
`473beb5def0d7feba37f12badd69140fc0169b3c` pada `main`. APK terpasang
cocok dengan artefak build, dengan sertifikat yang sama, UID 10384 yang
tetap, dan checkpoint basis data terenkripsi yang diverifikasi sebelum
pemasangan. Sebanyak 157 berkas aplikasi cocok sebelum startup.

Startup membuka layar Kasir dan memverifikasi fakta pada 222 tabel,
foreign key, serta `quick_check=ok`. Skema terpasang tetap V84, sehingga
pembaruan tidak memerlukan migrasi. Enam berkas paket operasional
terverifikasi sama. Tidak ada penjualan yang diposting pada data Pemilik
untuk verifikasi ini. M5.16.3 dan M5.16.4 belum dimulai.
[Identitas APK mandiri](evidence/m5162/standalone-apk.json) · [Bukti pemasangan](evidence/m5162/poco-rollout.json).
