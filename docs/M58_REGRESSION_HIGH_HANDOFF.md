# Eskalasi regresi Windows · siklus hidup fixture LAN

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
