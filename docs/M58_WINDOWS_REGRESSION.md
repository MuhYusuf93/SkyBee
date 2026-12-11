# Regresi Windows · Lanjutan M5.8

## Kandidat final lulus · 12 Desember 2026

`flutter test --no-pub --machine --concurrency=3` pada `e49b77d4a93b9cf13e00f62fe0f1d1a2dd2b2fb7` selesai normal dengan **1.092 PASS, 0 FAIL, 6 SKIP** di 172 file. Exit 0, `done.success=true`, nol timeout, nol kasus belum selesai dan nol teardown tertahan. Kasus role/PIN lulus dalam 21.679 ms. Putaran dimulai 11 Desember pukul 23.53 WIB dan berakhir 12 Desember pukul 00.25 WIB. Pencegah tidur dilepas. `flutter analyze --no-pub` lulus tanpa temuan.

Enam skip cocok dengan putaran pertama. Benchmark M4 1.000 dan 10.000 produk masing-masing mensyaratkan `KASIR_PERFORMANCE_FIXTURE=true`. Benchmark katalog M5.8 memakai `KASIR_M58_BENCH`. Tiga guard Android berlaku untuk mata uang dan tindakan berisiko M5.7, panduan Pemilik M5.7 dan pengembalian pelacakan produk M5.6. Bukti terpisah ketiga kasus native ada pada laporan Realme.

Bukti `build/m58-keyset-integrated/windows-retry/` memuat `full.jsonl`, `full.summary.json`, `full.finish.json`, `full.stderr.log` dan `power.json`. Kampanye gagal pertama tetap disimpan di `windows-final/`. Selisih delapan PASS dari baseline 1.084 berasal dari cakupan penerimaan tambahan. Koreksi autentikasi fixture mempertahankan jumlah kasus dan semua asersi.

## Checkpoint skema 61 · 11 Desember 2026

`flutter test --no-pub --machine --concurrency=3` pada `1638189d3bebc6e50f26aa98c33fa97d5d1441ea` selesai normal dengan **1.091 PASS, 1 FAIL, 6 SKIP**. Kasus role/PIN mencapai batas 30 detik dan operasi tertunda menyentuh koordinator tertutup. Tidak ada kasus belum selesai. Exit 1, `done.success=false` dan pencegah tidur dilepas. Keenam skip cocok dengan kandidat sebelumnya. Bukti `build/m58-keyset-integrated/windows-final/` mencakup `full.jsonl`, `full.summary.json` dan `power.json`. Tes memakai `reauthenticate` untuk unlock Owner dan bukti segar dalam satu verifikasi PIN. Asersi, verifikasi, KDF dan timeout tetap berlaku. Satu worker lulus 1 kasus dalam 18.403 ms untuk kasus terkait. Tiga worker lulus 6 kasus, dengan kasus terkait 18.496 ms. Kedua runner exit 0 dan `done.success=true`. `flutter analyze --no-pub` exit 0 tanpa temuan. Formatter memeriksa satu berkas dan tidak mengubah format. Bukti `build/m58-keyset-integrated/windows-foundation-targeted/`. [Handoff](M58_C4_HIGH_HANDOFF.md#regresi-akhir--timeout-pertama). Suite historis 1.084 PASS dan 6 SKIP tetap terikat pada sumber lama. Pada kandidat 200857f, Windows terarah menyelesaikan 48 PASS, 0 FAIL, 0 SKIP dan done.success=true. Tambahan posting retur setelah penurunan preset lulus satu uji terarah. Analyzer bersih, exit 0. Pengujian mencakup rollback migrasi V61, penulisan dari koneksi kedua, kesetaraan peringkat dua kata dan akses kas/retur. Bukti closure-resumed-targeted.jsonl, cashier-return-verified.jsonl dan closure-check-analyze.log pada build/m58-keyset-integrated/.

## Verifikasi fungsi penutupan · 11 Desember 2026

`flutter test --no-pub --machine --concurrency=3 test/cashier_layout_test.dart test/m582_store_profile_test.dart test/m583_search_feedback_test.dart test/m53_feature_widgets_test.dart test/m53_tracking_acceptance_test.dart` lulus **40 PASS, 0 FAIL, 0 SKIP**, exit 0 dan `done.success=true`. Kasus baru mencakup penurunan preset, overlap kedaluwarsa dan reservasi, serta Layers dan Back. Satu percobaan pengembangan dihentikan setelah test widget menunggu operasi FIFO dari zona waktu tes. Asersi kini membaca snapshot Provider yang dipakai UI. Pemanggilan baca dari luar zona dihapus dan proses tester tersisa ditutup sebelum retry. Output lokal ada di `build/m58-final-closure/functional-retry.jsonl`. Uji fokus Layers/Back lulus lagi sesudah perbaikan lint, exit 0 dan `done.success=true` (`back-final.jsonl`). `flutter analyze --no-pub` lulus tanpa temuan, exit 0 (`analyze-final.log`).

Suite penuh untuk sumber final terintegrasi **NOT RUN**. Kandidat masih memerlukan koreksi kinerja sebelum suite itu dapat memverifikasi sumber akhir. Hasil 1.084 PASS di bawah tetap terikat pada `1d9792a`. Keenam skip tetap dijustifikasi secara individual pada bagian tersebut.

## Verifikasi penuh kandidat +30 · 11 Desember 2026

`flutter test --no-pub --machine --concurrency=3` pada `1d9792aaf07324bffd94ff119693e98056f71577` menyelesaikan 172 file dengan **1.084 PASS, 0 FAIL, 6 SKIP**, exit 0 dan `done.success=true`. Tidak ada timeout, kasus belum selesai, atau teardown tertahan. Putaran berlangsung 05.58–06.29 WIB. Permintaan pencegahan tidur sementara dilepas. `flutter analyze --no-pub` lulus tanpa temuan. Sumber runtime sama dengan `19707bb` dan mencakup koreksi fixture `70cb6d4` pada suite Windows.

Keenam skip sama dengan baseline. Dua benchmark M4 memerlukan `KASIR_PERFORMANCE_FIXTURE=true`, dan benchmark katalog M5.8 memerlukan `KASIR_M58_BENCH`. Tiga kasus pengaturan mata uang dan tindakan berisiko M5.7, panduan Pemilik M5.7, serta pengembalian pelacakan produk M5.6 tetap memakai guard Android. Ketiganya punya bukti uji terpisah pada Realme dari putaran sebelumnya.

Direktori bukti `build/m58-prepare-final/` memuat `full.summary.json`, `full.jsonl`, `full.stderr.log`, `full.started.json`, `full.finish.json`, `power.json` dan `analyze-final.log`.

## Verifikasi terarah koreksi dropdown atribut

Sesudah regresi penuh `1d9792a`, Realme menemukan overflow horizontal di dropdown atribut edit massal. Koreksi UI `51715afed45273ed193cb03f36a0d3fe0bcfa7a9` diuji di Windows dengan `flutter test --no-pub --machine --concurrency=3 test/management_inventory_test.dart test/m58_availability_labels_test.dart`. Hasil 23 PASS, 0 FAIL, 0 SKIP, exit 0 dan `done.success=true`. `flutter analyze --no-pub` lulus tanpa temuan; `dart format` tidak memerlukan perubahan. Bukti `build/m58-prepare-final/narrow-bulk-targeted.jsonl`, `narrow-bulk-targeted.exit.txt` dan `narrow-bulk-analyze.log`.

Suite penuh sesudah perubahan UI **NOT RUN**. Ulangi suite penuh pada sumber akhir setelah gate performa menjadi layak, untuk menghindari dua kampanye ketika perbaikan ARM32 masih terbuka.

## Regresi akses Gudang pada kandidat +30

Suite penuh `19707bb` selesai dengan 1.083 PASS, 1 FAIL, 6 SKIP, exit 1 dan `done.success=false`. `M54 warehouse isolated and success resets before hard lock` mencapai timeout 30 detik, disusul galat koordinator tertutup. Runner berakhir normal dan daya dilepas. Bukti `build/m58-prepare-final/corrected-full-with-timeout/`.

Probe tiga worker dengan file checkout settlement dan PIN setup lulus 11 kasus. Fixture kasus yang dilaporkan memerlukan 14,198 detik sebelum badan tes dan selesai pada 21,918 detik. Tahap pola tugas memakai sekitar 7,946 detik. Timeout penuh belum direproduksi dalam probe; biaya provisioning berulang terukur besar. Perbaikan `70cb6d4` membuat satu snapshot FFI dari konfigurasi layanan nyata, lalu memakai salinan per kasus, unlock Pemilik aktual, serta teardown terikat koordinator. Seluruh asersi dan KDF tetap. Jalur Android tetap memakai provisioning per kasus. Kelompok uji relevan lulus 11 kasus dan `done.success=true` sesudah perbaikan. Bukti `employee-{timing,fixed}.jsonl` pada direktori persiapan. Kandidat runtime `19707bb` ekuivalen dengan `70cb6d4`.

## Correksi metadata kandidat +30

Putaran Windows awal `58dd820` menemukan satu kegagalan kontrak: `pubspec.yaml` menyatakan 0.5.8+30, sedangkan `appVersion` pada manifest backup dan layar Tentang masih +29. Putaran itu dihentikan setelah akar masalah terkonfirmasi. Exit 1, tanpa event `done` dan dengan sebagian tes belum berjalan. Permintaan daya dilepas. Bukti `build/m58-prepare-final/initial-full/`.

Sumber diperbaiki pada `19707bb6d8cd8287451b4f016f47af5a22ae5376`. `flutter test --no-pub --machine --concurrency=1 test/m51_backup_metadata_test.dart` lulus, exit 0, `done.success=true`. Log `build/m58-prepare-final/backup-metadata-corrected.jsonl`. Perubahan hanya konstanta versi; perilaku SQL, UI fungsional, skema dan validasi format arsip tetap. Bukti yang tidak membaca versi itu tetap berlaku. Artefak baru dibuat terpisah pada `build/m58-prepare-final/corrected/`.

## Kandidat audit lanjutan · 11 Desember 2026

Pada sumber `31a121266083de357bb824487cce3716052c08eb`, `flutter test --no-pub --machine --concurrency=3 test/m53_search_test.dart test/m583_deep_search_test.dart test/m583_search_feedback_test.dart test/m55_lan_test.dart test/m582_store_profile_test.dart` selesai normal dengan 40 PASS, 0 FAIL, 1 SKIP, exit 0 dan `done.success=true`. Skip adalah benchmark opt-in. `flutter analyze --no-pub` lulus tanpa temuan. Bukti `build/m58-closure/scheduling/continuation/targeted-hybrid-final.jsonl` dan `analyze-hybrid.log`. Suite penuh kandidat **NOT RUN**. Bukti kampanye penuh di bawah tetap terikat pada SHA masing-masing.

## Penerimaan kandidat · 10 Desember 2026

`flutter test --no-pub --machine --concurrency=3` pada `b4c358e780f0d7cedae6cb4777019b0254f8635d` selesai normal di 171 file dengan **1.076 PASS, 0 FAIL, 6 SKIP**, exit 0, `done.success=true`, tanpa timeout, kasus belum selesai, atau teardown tertahan. Satu tes baru memeriksa hasil Gudang tetap terlihat ketika facet gagal. Keenam skip sama dengan baseline. `flutter analyze --no-pub` lulus. Permintaan daya sementara dilepas.

Putaran pertama pada `f356b4c` mencatat 1.075 PASS, 1 FAIL dan 6 SKIP. Kasus jadwal EN berhenti di batas helper setup 30 detik sebelum asersi UI. Probe tiga file lulus 17 tes dan mengukur provisioning+unlock sebesar 16,238–16,667 detik pada kondisi terarah. Tahap pasti saat batas tercapai pada putaran pertama tidak terekam. Fixture FFI memakai snapshot terkunci per suite dan salinan per kasus. Unlock pemilik dan gudang tetap nyata. Tiga file lulus 17 tes lagi setelah koreksi. Bukti di `build/m58-final-acceptance/`: `first-full.summary.json`, `schedule-probe.jsonl`, `schedule-fixed.jsonl`, `analyze.log`, `full.summary.json` dan `power-True.json`.

## Penutupan terverifikasi · 9 Desember 2026

Pada `c09a5f6623e83f80e5d330e3b3f24fc5a2d85ff9`, `flutter test --no-pub --machine --concurrency=3` menyelesaikan 170 file dengan **1.075 PASS, 0 FAIL, 6 SKIP**, tanpa timeout, kasus menggantung atau teardown tertahan. Runner mengirim `done.success=true` dan keluar dengan kode 0. Permintaan daya sementara dilepas.

Keenam SKIP cocok dengan nama tes pada Putaran B. Benchmark M4 1.000 produk dan M4 10.000 produk masing-masing mensyaratkan `KASIR_PERFORMANCE_FIXTURE=true`. Benchmark katalog M5.8 mensyaratkan `KASIR_M58_BENCH`. Tiga kasus memiliki guard Android: pengaturan mata uang/reset memakai penyimpanan terlindungi, panduan Pemilik memakai preferensi instalasi, dan pengembalian pelacakan produk dibatasi ke Android oleh fixture.

Snapshot toko uji disalin per kasus sebelum unlock dan pairing nyata. Cleanup didaftarkan ketika sumber daya diperoleh. Dalam probe dengan kegagalan sengaja sebelum alokasi host, kasus kedua hanya melepas rahasia tiruan dan menutup DB miliknya. Probe dihapus sebelum verifikasi. Perintah `flutter test --no-pub --machine --concurrency=1 --name "failed host lifetime activation|response loss after commit" test/m55_lan_test.dart` menghasilkan 2 PASS. `flutter analyze --no-pub` lulus tanpa temuan. Bukti lokal di `build/m58-windows-final/`: `probe.jsonl`, `targeted.summary.json`, `analyze.log`, `full.jsonl`, `full.stderr.log`, `full.summary.json`, `full.finish.json` dan `power-True.json`.

## Uji penutupan F01 · 9 Desember 2026

Worktree integrasi `m58-c2/codex-kasir-kit`, branch `codex/m58-c3`. Baseline Putaran B `f3e5f5b` merupakan leluhur `cc5c9a7`; perbedaannya hanya dokumentasi. SHA koreksi yang diuji penuh ialah `133bdecbddb91f7b249204d97852628ab4387b09`.

Probe menemukan tiga ListTile sebelum layar daftar draf tampil. Saat draf tersedia, ada empat ListTile global dan satu target draf aktif yang bisa diketuk. Snapshot saat kegagalan lama tidak tersedia. Fixture kini menunggu baris aktif pada layar daftar dengan label yang memuat prefiks ID draf. Setelah membuka, tes juga mencocokkan ID lengkap. Seluruh asersi pemasok, penguncian, perubahan nama serta draf umum tetap diperiksa.

| Pemeriksaan | Hasil aktual |
| --- | --- |
| `flutter test --no-pub --machine --concurrency=1 --plain-name "Supplier shortcut binds the selected supplier across reopening" test/m53_receipt_document_widgets_test.dart` | 1 PASS pada masing-masing dari dua eksekusi |
| `flutter test --no-pub --machine --concurrency=3 test/m53_receipt_document_widgets_test.dart test/m53_receipt_document_test.dart test/m53_receipt_stock_guard_test.dart` | 15 PASS pada masing-masing dari dua eksekusi |
| `flutter analyze --no-pub` | PASS, tanpa temuan |
| `flutter test --no-pub --machine --concurrency=3` | 170 file, 1.072 PASS termasuk F01, 3 FAIL (semuanya timeout), 6 SKIP, 0 tanpa hasil akhir. Runner selesai, `done.success=false`, exit 1 |

Keenam nama SKIP cocok dengan Putaran B: dua benchmark M4, benchmark katalog sintetis M5.8, dua kasus M5.7 dan satu kasus M5.6 dengan guard Android. Bukti di `build/m58-f01-closure/`: `probe.jsonl`, `isolated-*`, `related-*`, `analyze.log`, `full.jsonl`, `full.stderr.log`, `full.summary.json`, `full.finish.json` dan `power-True.json` (permintaan daya dilepas). F01 selesai; penutupan Windows **terhambat** oleh tiga timeout LAN. [Eskalasi, stack dan uji pembanding](M58_REGRESSION_HIGH_HANDOFF.md).

## Verifikasi 9 Desember 2026

Kampanye lengkap pada `7c82072` selesai dengan 1.059 PASS, 6 skip bawaan
dan 3 FAIL. Dua fixture arsip perlu membuka **Tindakan stok**, termasuk
setelah revisi produk dimuat. Satu fixture 12 percobaan PIN melakukan
KDF nyata hingga melewati batas bawaan saat host sibuk. Ketiganya
lulus terarah pada `9a54335`. Semua asersi dipertahankan.

Putaran `9a54335` yang berikutnya berakhir tanpa peristiwa selesai setelah
877 PASS, 6 skip dan 4 FAIL. Keempat kegagalan mengandung timeout KDF
dan akses pada database yang telah ditutup saat cleanup. Dua suite
Windows sempat berjalan bersamaan. Putaran integrasi paralel dihentikan.
Dua kegagalan overflow pada kandidat integrasi merupakan regresi UI
terpisah. Panel saran kosong kini dapat digulir, dan kasus ID/EN 320 px
dengan skala teks 2× lulus ulang. Putaran integrasi baru memakai dua
worker dan satu runner. Putaran kandidat `738eea5` dihentikan
setelah 291 PASS, 2 skip dan 6 FAIL. Dua fixture sesi timed, dialog
perubahan belum disimpan, dan rekonsiliasi valuasi menunggu antrean
SQLite dalam zona widget. Perbaikan memompa clock dan IO selama cleanup
serta selama unlock. Kesalahan pemanggilan runAsync berulang pada
kasus setelah timeout adalah efek lanjutan. Satu regresi aplikasi
diperbaiki dengan mendaftarkan rute PIN pengelolaan sebelum observer
kunci Kasir dapat menutupinya. Kasus PIN dan no-PIN lulus terarah.
Putaran dengan tiga worker dimulai dari kandidat `23ee45a`.

## Uji ulang putaran penuh

Putaran penuh dari 5edaec3 melewati kelompok 18 kegagalan awal yang sudah
diperbaiki dan mengungkap dua jenis kegagalan tambahan. Kasus portable
separated melewati batas bawaan 30 detik pada Windows ketika suite dan
toolchain berjalan bersamaan. Empat kasus widget PIN (buat dan ganti,
ID/EN) mencari label dekorasi field yang telah diganti PinBoxes. Locator
sekarang memilih komponen berdasarkan label aksesibilitas dan memakai
viewport vertikal formulir. Batas dua menit hanya berlaku pada fixture
portable yang melakukan derivasi kredensial dan rekonsiliasi nyata.

Uji terarah pada worktree C2 menunjukkan sembilan PASS, termasuk empat
kasus PIN, dua mode portable, dan tiga skenario profil. Pemeriksaan input
barcode penuh, ketiadaan penulisan pada Enter, dan fakta arsip tetap sama.
Hasil penuh akhir mengikuti log runner pada putaran berikutnya.


Kampanye awal berhenti pada 235 lulus, 2 dilewati, dan 18 gagal.
Audit lanjutan mengambil source bersih `8ceee81` dari arsip Git ke
direktori build tersendiri dan menjalankan ulang suite bermasalah.
`cashier_layout_test.dart` juga direproduksi sendiri dari kandidat
`b3afc41`. Penomoran mengikuti kemunculan hasil gagal pada kampanye awal.

| No. | Kasus | Reproduksi dan klasifikasi |
| --- | --- | --- |
| 1 | Disposal pembayaran setelah commit | Lama. Fixture membuat member kredit tanpa nomor sesuai kontrak yang lebih lama. |
| 2 | Tiga scan berkode nol awal dan buka ulang draft | Lama. Scan dan pembukaan ulang berhasil. Ekspektasi lama mengharapkan nominal tetap ada setelah kuantitas berubah. Kasus kini memeriksa nominal semula pulih dan dihapus setelah revisi keranjang, dengan identitas member tetap. |
| 3 | Kasir 1024×768, skala 2× | Lama. Gagal juga saat suite dijalankan sendiri. IO SQLite belum tuntas saat `pumpAndSettle` menunggu spinner. |
| 4 | Disposal pembayaran setelah rollback | Lama. Akar fixture member sama dengan nomor 1. |
| 5 | Kasir 568×320, skala 2× | Lama. Akar sama dengan nomor 3. |
| 6 | Laporan sempit, pembatalan, ganti bahasa | Tambahan pada kampanye panjang. Source awal berhenti pada fixture member tanpa nomor. Asersi lanjutan tetap meliputi biaya, stok dan perubahan bahasa. |
| 7 | Tampilan dan scan, ID | Lama. Akses terlambat dari layar yang baru ditutup dapat membatalkan autentikasi PIN yang sedang berjalan, walaupun sesi sudah terkunci. |
| 8 | Harga grosir di atas eceran | Lama. Tes masih mencari alur konfirmasi lama. Kandidat memeriksa pesan penolakan, harga lama, dan harga valid setelah dikoreksi. |
| 9 | Laporan lebar, skala 2×, kunci | Tambahan. Source awal berhenti pada fixture member yang sama dengan nomor 6. |
| 10 | Metadata produk, draft, dan snapshot transaksi | Tambahan. Fixture mengisi rak dengan teks bebas pada skema yang mewajibkan relasi master. |
| 11 | Tampilan dan scan, EN | Lama. Akar sama dengan nomor 7. |
| 12 | Batalkan penulisan ekspor laporan | Tambahan. Cleanup bisa mengirim error ke completer yang belum dikonsumsi ketika penulisan belum dimulai. |
| 13 | Migrasi konfigurasi printer 10→11 | Tambahan. Tes membuka skema terkini lalu membandingkan fingerprint tabel yang memang berubah setelah versi 11. Target uji sekarang tepat versi 11. |
| 14 | Lepas fokus dan tampilkan arsip Gudang | Tambahan. Finder masih memakai label dan jenis kontrol sebelum pembaruan Gudang. |
| 15 | Biometrik batal dan PIN fallback | Tambahan. Muncul kegagalan widget dan timeout pada kasus yang sama. Menunggu fullscreen spinner dengan clock palsu serta ketergantungan pada tombol submit lama menghambat pemeriksaan. |
| 16 | Harga modal invalid dan peringatan harga rendah | Tambahan. Fixture membuka form tanpa memilih stok nonaktif, lalu menunggu field biaya referensi yang khusus mode nonaktif. Cleanup kegagalan juga dapat meninggalkan berkas fixture terbuka. |
| 17 | Checkout dengan produk tracked/untracked dan utang | Tambahan. Fixture member kredit tidak memiliki nomor. |
| 18 | Kamera barcode pada form produk | Tambahan. Locator judul panel memakai label sebelum reorganisasi form produk. |

Baris 1–5, 7–8, dan 11 adalah delapan kegagalan yang sudah muncul
pada pembanding M5.8 sebelumnya. Sepuluh kasus sisanya muncul dalam
checkout source sebelum C1. Kemunculan pada suite awal tidak membuktikan
regresi yang diperkenalkan oleh C1.

Putaran lanjutan mencapai 1.042 PASS dan enam skip. Sebanyak 17 hasil
gagal tercatat, termasuk satu timeout teardown Gudang. Bukti runner tidak
memiliki event selesai. Tujuh kasus awal putaran ini berkaitan dengan
batas waktu portable, locator PIN, dan dua fixture yang membuka versi
skema di luar migrasi yang diuji. Hasil uji terarah setelah koreksi tercatat
terpisah.

Pemeriksaan berikutnya mencakup:

- Fixture LAN 54/55 membandingkan setiap baris dan kolom lama dengan
  proyeksi kolom asal. Kolom baru tetap diperiksa sebagai bagian dari
  migrasi aditif. Fixture audit kredensial 37→38, kode struk 39→40, dan
  toko contoh 13→14 membuka versi tujuan yang memang diuji.
- Kasus PIN tambahan mengakses editor PinBoxes melalui label lokal.
  Fixture Gudang memakai tombol tab saat ini serta membersihkan file
  di akhir body test. Putaran terarah dua kasus selesai normal dan
  mencakup pemeriksaan batas stok kemasan.
- Skenario penjualan kredit memiliki telepon fixture yang valid. Uji
  kemasan memeriksa bahwa edit keranjang mengosongkan pembayaran lama
  dan mempertahankan identitas, lalu menyimpan input pembayaran baru.
  Harga grosir dalam skenario revisi tetap di bawah harga eceran.
- Seed toko contoh mendaftarkan rak melalui service, menyimpan telepon
  sintetis untuk transaksi kredit, dan menampilkan produk nol harga
  tanpa membuat pembelian stok nol biaya yang akan ditolak layanan.


Runner 7c82072 mengakhiri putaran secara normal dengan 1.059 PASS,
6 skip dan 3 gagal. Dua kasus layout arsip ID/EN gagal menemukan tombol
di bagian Tindakan stok yang baru dimuat ulang dan tertutup. Fixture kini
membuka bagian tersebut dan memverifikasi tombol arsip masih terkunci
saat ada stok. Uji akses pegawai paralel melewati batas 30 detik lalu
teardown menutup koneksi yang masih bekerja. Batas lokal dua menit
mempertahankan derivasi PIN dan pemeriksaan jumlah percobaan nyata.
Ketiga kasus lulus bersama pada uji ulang terarah Windows.


## Skema, paralelisme, dan teardown

Empat pesan duplikasi dapat ditelusuri ke injeksi yang disengaja pada uji
rollback migrasi. Fixture masing-masing membuat indeks
`sale_transactions_history`, tabel `cashier_state`, tabel
`checkout_payment_links`, atau kolom `products.currency_code` sebelum
migrasi terkait. Log menampilkan penolakan SQLite pada berkas sementara
berbeda. Pesan tersebut bukan bukti runner mengakses satu database bersama.
Kasus USB yang berubah fingerprint memiliki akar berbeda, yaitu target
versi beberapa migrasi di atas kontrak uji.

`cashier_layout_test.dart` tertahan saat `tearDownAll` menunggu antrean
database setelah tes gagal dan widget clock sudah tidak bisa dipompa.
Fixture sekarang dimiliki tiap kasus. Cleanup melepaskan widget dan
menutup coordinator sambil memompa clock widget dan IO nyata. Asersi
layout, ukuran viewport, skala teks, dan akses tombol Bayar dipertahankan.
Kelima kasus suite layout lulus.

Permintaan layar lama ketika sesi sudah terkunci tetap ditolak.
Penolakan itu tidak lagi membatalkan autentikasi baru. Lock eksplisit
tetap membatalkan percobaan PIN. Kasus domain baru dan kedua kasus
tampilan ID/EN lulus pada rangkaian terarah Windows.

## Pengujian ulang

Pemilihan nama kasus menjalankan ulang seluruh 18 kegagalan awal bersama
satu kasus ukuran layar lain dan satu kasus konfirmasi grosir di bawah HPP.
Hasilnya **20 lulus, 0 gagal**, dan runner keluar normal. Kegagalan suite
penuh masih dinilai pada kampanye tersendiri.

Putaran suite penuh berikutnya melewati kasus pelunasan dengan keyboard.
Sebelum dihentikan, laporan mencatat 119 lulus, 2 skip bawaan suite, dan
satu kegagalan baru pada locator harga grosir. Dua suite juga belum
menyelesaikan cleanup. Hal ini tidak mengubah hasil 20 kasus terarah.

- Form pelunasan sekarang melewati pemilihan sumber sebelum menegaskan
  pratinjau. Asersi penyimpanan dan ruang keyboard tetap diperiksa.
- Fixture harga grosir membaca `FilterChip` pilihan aktif. Perubahan stok
  dan harga dari service dipompa bersama clock widget sebelum memeriksa
  dialog dan status checkout. Integritas SQLite tetap diperiksa, termasuk
  bila asersi gagal.
- Enam kasus lokalisasi lulus pada putaran terarah baru. Fixture form
  sempit menutup SQLite di dalam siklus hidup tes. Pengujian locale,
  parsing, dan ukuran tampilan dipertahankan.

Putaran terarah pada salinan terisolasi kandidat selesai dengan 14 lulus
dan 0 gagal. Putaran ini mencakup dua kasus harga grosir pada draft aktif
yang sebelumnya tertahan, regresi layout lokalisasi, penerimaan C1, dan
laporan terkait.

Kampanye berikutnya menemukan satu fixture gestur Kasir yang tertahan
saat memanggil `CartProvider` dari zona real tanpa memompa antrean widget.
Kasus terpisah lulus setelah antrean dipompa dan locator diselaraskan
dengan kolom pencarian barcode, chip Grosir, dan tombol Hapus. Asersi
fokus, kuantitas, mode harga, penghapusan dan sesi tetap diperiksa.

Kampanye luas mencatat 726 lulus, 3 skip bawaan, dan 16 kasus dengan
status gagal sebelum proses berakhir tanpa peristiwa penyelesaian suite.
Angka itu merujuk pada kampanye luas, terpisah dari uji ulang 18 kasus
awal. Perbaikan locator Pengaturan toko dan field jumlah awal, serta
cleanup gestur Kasir, menghasilkan 4 lulus pada uji ulang terpisah.
Uji Back dari PIN bersarang ikut lulus setelah cleanup kasus
sebelumnya diperbaiki.

Seluruh 16 kasus gagal dari kampanye luas berikutnya lulus pada
pengujian terarah. Empat fixture migrasi kini menguji transisi
29→30, 30→31, 33→34, dan 45→46 sesuai kontrak aslinya. Empat
fixture widget Kasir dan Gudang menguji tampilan dan navigasi saat ini.
Dropdown format label diperbaiki karena overflow pada 320 px dan skala
teks 2×. Kasus ID dan EN lulus. Uji impor menyiapkan header yang sesuai
sebelum fault injection. Uji opname membawa kontrol hasil scroll
kembali ke viewport. Uji nominal cepat menunggu editor aktif sebelum
mengirim input melalui keyboard. Hasil ini terpisah dari suite penuh.

Pada checkpoint kandidat `23ee45a`, putaran penuh masih berjalan. Dua
kegagalan onboarding memakai allowlist V58. Allowlist V60 tetap eksak,
termasuk `adaptive_setup`, dan uji memeriksa nilai tersimpan serta resume.
Fixture dokumen Kasir menunggu indikator kesiapan kebijakannya sendiri.
Dua fixture Gudang kini memompa clock widget selama operasi database.
Uji terarah menghasilkan 2 PASS untuk onboarding, 2 PASS ID/EN untuk
Kasir, dan 8 PASS untuk suite widget Gudang. Perbaikan disimpan di
`411fff0` pada `codex/m58-c4-verification`. Asersi perilaku tetap berlaku.

Putaran `23ee45a` berakhir tanpa `done` dengan 794 PASS, 5 skip bawaan
serta 8 FAIL termasuk duplikasi fixture antara suite. Fixture tracking,
tracking acceptance, dan feature widgets lulus 33 kasus pada uji ulang
terpisah. Hasil awal dan uji ulang tetap dicatat terpisah. Putaran penuh
baru memakai `1d0fcf8` dengan tiga worker,
`build/m58-followup/windows-integrated-c4-resumed.jsonl` di `m58-c2`.

Putaran `1d0fcf8` menemukan seluruh 170 file tes. Runner dihentikan
setelah dua fixture tertahan saat melanjutkan route atau teardown.
Hasil parsial aktual adalah 1.034 PASS, 5 skip, dan 4 FAIL, serta dua
kasus dimulai tanpa `testDone`. Log asli disimpan. Tiga hasil gagal
pada Pengaturan backup berasal dari penguncian clock widget dan IO
saat reload. Satu hasil gagal pada fixture Gudang berasal dari
beberapa derivasi PIN sebelum widget dirender. Kedua bentuk masalah
terbukti terpisah. Penyelesaian fixture Gudang lulus dua kasus.

Uji ulang M56 memeriksa struk selesai dan membersihkan SQLite selama
clock widget masih dapat dipompa. Pemeriksaan preferensi dipertahankan
pada V58 dan ditambah V60. Pada V60 penulisan yang pertama memerlukan
Pemilik dan menaikkan revisi profil atomik. Uji M56 lulus 6 kasus dengan
3 skip bawaan. Pengujian ulang file Pengaturan backup tercatat terpisah.

File Pengaturan backup lulus **35 kasus** pada uji akhir. Fixture
memompa IO SQLite dan clock widget bersama, memakai asersi sinkron pada
callback HTTP tiruan, serta menunggu rute PIN sebelum menguji isinya.
Akses, versi data, integritas sesudah aksi, perilaku ekspor, pembatasan
rahasia dan asersi lokalisasi dipertahankan. Teardown M56 menutup dan
menghapus fixture di dalam siklus hidup widget. Dua uji preferensi
mempertahankan kontrak V58 dan mencakup revisi serta penyimpanan V60.

Hasil gabungan M5.8 mencakup 170 file. Di luar kedua file yang diulang
lengkap, 1.033 kasus lulus pada putaran luas dan satu fixture Gudang lulus
ulang. Kedua file menyumbang 35 dan 6 PASS. Gabungan menjadi 1.075 PASS
dan 6 skip bawaan. Bukti mentah ada pada `windows-integrated-c4-resumed.jsonl`,
`windows-m56-redesign-final.log`, `windows-m5-settings-final.log`, dan
`windows-m53-feature-kdf-setup.log` di kedua worktree pengujian.
