# Eskalasi regresi Windows · siklus hidup fixture LAN

## Eskalasi ditutup · 9 Desember 2026

Cleanup kini terikat pada sumber daya yang diperoleh kasus aktif. Probe gagal sebelum alokasi host membuktikan bahwa teardown melewati host kasus sebelumnya. Dua tes pergantian sumber daya lulus pada sumber akhir. Putaran penuh pada `c09a5f6623e83f80e5d330e3b3f24fc5a2d85ff9` selesai normal: 1.075 PASS, 0 FAIL, 6 SKIP, exit 0. [Laporan akhir dan lokasi bukti](M58_WINDOWS_REGRESSION.md).

## Hasil investigasi terarah · 9 Desember 2026

**Koreksi fixture terverifikasi; gate penuh menunggu Astra Medium.** HEAD lokal `108bac3455006fabc09420829ae8353bc42fb16f` merupakan penerus `133bdec` dengan delta awal hanya dokumentasi. Sebelum perubahan, tiga file dijalankan bersama pada Windows: `flutter test --no-pub --machine --concurrency=3 test/m55_lan_test.dart test/management_inventory_test.dart test/m5_settings_ui_test.dart`. Hasil instrumentasi: **67 PASS, 2 FAIL karena timeout, 0 SKIP**, exit 1. Dua kegagalan diikuti pembacaan DB tertutup seperti pada putaran penuh sebelumnya.

### Tahap pertama yang melewati tenggat

Waktu monotonik berikut dalam detik sejak awal setup masing-masing fixture. Kolom tahap menunjukkan durasi. Angka mulai unlock terakhir menunjukkan waktu kumulatif.

| Kasus / ID fixture | Konfigurasi | Unlock awal | Autentikasi ulang | Pola tugas | Mulai unlock terakhir | Isi tes dan cleanup |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Harga/reservasi · 7 | 3,084 | 2,304 | 4,113 | 14,000 | 23,503 | Unlock 5,234; host mulai 0,010; pairing 0,022; isi tes 0,372; selesai 29,162 |
| Katalog/pencabutan · 8 | 5,176 | 4,783 | 4,832 | 13,941 | 28,734 | Timeout saat unlock. Cleanup mulai 30,014; penutupan DB 3,451 |
| Listener/lease · 9 | 5,065 | 5,076 | 5,045 | 14,114 | 29,303 | Timeout saat unlock. Cleanup mulai 30,012; penutupan DB 3,998 |

**Penyebab yang direproduksi** adalah akumulasi biaya provisioning kredensial nyata di setiap setup. Tahap tunggal terlama adalah `setTaskPattern`, yang memverifikasi perbedaan PIN, membentuk kredensial gudang, dan memeriksa kembali PIN dalam transaksi. Pada fixture 8 dan 9, verifikasi PIN pemilik di unlock terakhir masih berlangsung saat batas 30 detik tercapai. Pembuatan produk, startup host untuk fixture tersebut, pairing, dan badan tes belum dimulai. Setup membaca dan menulis lewat koordinator asli. Durasi KDF bervariasi antarkasus di host yang sama; kontribusi spesifik penjadwalan CPU/IO Windows tidak diukur. Untuk kasus harga/reservasi, uji terarah mencapai batas dengan sisa kurang dari satu detik dan lulus. Tahap persis timeout pada putaran historisnya tidak terekam.

**Urutan cleanup.** Probe mengikat ID fixture dan stopwatch pada objek koordinator serta memberi nomor pada operasi antrean. Pada kedua timeout, operasi 10 (transaksi verifikasi unlock) sudah berjalan. Operasi 11 (close) mengantre di belakangnya. Setelah transaksi selesai dan close memasang flag tertutup, kelanjutan unlock mencoba operasi 12 (read) pada koordinator fixture **yang sama**. Urutan ini sesuai dengan `ManagementService._verify → _grant` dan `DatabaseCoordinator.close/_serialize/_open`. Antrean close menunggu 3,449 dan 3,996 detik. Panggilan cleanup host kembali dalam kurang dari 1 ms; host untuk kasus yang gagal belum dibuat dan variabel suite masih menunjuk host kasus sebelumnya. Tidak ditemukan kebuntuan listener atau antrean DB sebagai pemicu. Tidak ada bukti untuk mengubah kode transaksi, otorisasi, atau shutdown produksi.

### Perubahan lokal dan verifikasi

- `test/support/m55_lan_suite.dart` memisahkan provisioning melalui layanan asli. Kasus tetap membuka sesi baru dengan PIN pemilik dan memasangkan klien. Pemanggil tanpa penyedia fixture siap pakai, termasuk integration test Android, tetap menjalankan provisioning per kasus.
- `test/m55_lan_test.dart` menyiapkan satu toko sintetis terkunci. SQLite membuat snapshot mandiri melalui `VACUUM INTO` sebelum stok, listener, atau pemasangan klien dibuat. Setiap kasus menggunakan salinan tersendiri dan penyimpanan rahasia tiruan yang dikosongkan antar kasus; restart di dalam satu kasus mempertahankan data. Pembukaan ulang dengan path eksplisit serta fixture migrasi versi lama tetap melalui jalur semula.
- Tanpa probe: filter tiga kasus dengan satu worker **3 PASS**. Perintah tiga file persis seperti sebelum koreksi **69 PASS, 0 FAIL, 0 SKIP**, exit 0, `done.success=true`. Durasi awal tes sampai hasil akhir pada tiga worker: harga/reservasi 2,494 dtk, katalog/pencabutan 2,810 dtk, dan listener/lease 2,308 dtk. Seluruh file LAN mencakup kehilangan respons, idempotensi, pencabutan akses, pelepasan lease serta migrasi 54/55.
- Analisis statis pada kedua file tes lulus tanpa temuan (`analyze.log`).
- Bukti lokal: `build/m58-lan-lifecycle/{traced,verified-cases,verified-context}.jsonl`, beserta `*.finish.json`, `*.timings.json`, stderr dan status pelepasan permintaan daya. Trace memuat identitas numerik fixture/operasi, tahap, status antrean dan waktu; seluruh instrumentasi sementara telah dilepas dari sumber. Putaran penuh tambahan **belum dijalankan**.

**Serah terima.** Branch `codex/m58-c3`: dua file tes di atas dan laporan ini berubah lokal, belum di-stage atau di-commit. Lanjutkan verifikasi rutin dengan satu putaran Windows penuh pada tiga worker dan pencegahan tidur sementara. Rekonsiliasi hasil/skip dan perbarui laporan akhir sebelum commit/push. Untuk pemeliharaan fixture berikutnya, cakup jalur kegagalan setup sebelum alokasi host agar teardown hanya menangani sumber daya yang telah diperoleh oleh kasus tersebut.

## Bukti awal sebelum investigasi terarah

**Status 9 Desember 2026: penutupan regresi Windows terhambat.** SHA yang diuji `133bdecbddb91f7b249204d97852628ab4387b09`. F01 lulus. Pada putaran penuh, tiga tes LAN berturut-turut mengalami timeout 30 detik lalu pembacaan database tertutup. Pola berulang dalam satu putaran. Reproduksi mandiri yang deterministik belum ditemukan.

| Tes pada `test/support/m55_lan_suite.dart` | Baris | ID event | Jeda timeout sampai galat DB |
| --- | ---: | ---: | ---: |
| price drift and supplier reservation remain authoritative across LAN receiving | 518 | 1440 | 3,079 detik |
| local and paired catalog share exact filters and revoked master access | 601 | 1447 | 3,100 detik |
| failed host lifetime activation releases the listener and lease | 730 | 1453 | 2,832 detik |

**Stack bersama.** `TimeoutException after 0:00:30.000000` pada `dart:isolate _RawReceivePort._handleMessage`. Berikutnya `Bad state: Database sudah ditutup.` pada `DatabaseCoordinator._open:149 ← read.<fn>:177 ← _serialize.perform:131 ← _serialize.<fn>:142` di `lib/data/database/database_coordinator.dart`. Semua tes mendapat `testDone`. Tidak ada bukti hang teardown. Stack lengkap per ID ada pada `build/m58-f01-closure/full.summary.json`.

**Fakta dan batas bukti.** Fixture Windows menggunakan direktori sementara, SQLite FFI dan TLS loopback (`test/m55_lan_test.dart`). Setup bersama (`test/support/m55_lan_suite.dart:72`) mengonfigurasi akses, membuka sesi, membuat produk, mengaktifkan host dan memasangkan gudang. Teardown (baris 100–104) menutup host dan database. Dugaan yang perlu dibedakan ialah pekerjaan asinkron masih berjalan ketika timeout memicu cleanup, atau operasi yang tertahan sebelum cleanup. Stack tidak menunjukkan tahap yang menghabiskan 30 detik ataupun pemilik pembacaan. Belum ada temuan korupsi atau pelanggaran otorisasi. Risikonya ialah putaran penuh belum membuktikan ketiga kontrak bisnis pada beban tersebut.

**Reproduksi dan kontrol.** Perintah yang menghasilkan gejala ialah `flutter test --no-pub --machine --concurrency=3` untuk seluruh suite. Pada SHA yang sama:

- Filter minimal: `flutter test --no-pub --machine --concurrency=1 --name "price drift and supplier reservation|local and paired catalog share|failed host lifetime activation" test/m55_lan_test.dart` → 3 PASS.
- Filter tiga worker bersama kasus antrean cetak dan pengaturan Drive yang aktif sekitar timeout pertama → 6 PASS. Argumen persis pada `lan-three.finish.json`.
- Tiga file lengkap: `flutter test --no-pub --machine --concurrency=3 test/m55_lan_test.dart test/m5_print_queue_test.dart test/m5_settings_ui_test.dart` → 62 PASS. Pada timeout ketiga di putaran penuh, worker lain juga mulai setup `management_inventory_test.dart`. Urutan putaran penuh berbeda.

**Langkah berikutnya.** Pada investigasi High, ukur waktu awal/akhir setup, pairing, badan tes, host.close dan db.close dengan ID fixture dan jam monotonik. Kaitkan operasi pembacaan yang masih aktif dengan fixture asalnya tanpa mencatat PIN, token, atau payload. Tentukan tahap pertama yang melewati batas sebelum memilih perubahan. Uji ulang tiga kasus dengan fixture terisolasi, lalu verifikasi satu putaran penuh yang selesai sukses. Bukti setempat di `build/m58-f01-closure/` meliputi JSONL, stderr, metadata proses, ringkasan dan pelepasan permintaan daya. Hasil terarah tidak menggantikan gate penuh.
