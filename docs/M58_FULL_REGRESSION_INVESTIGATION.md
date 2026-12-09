# Investigasi regresi penuh Windows M5.8

## A. Ringkasan eksekutif

- Basis aplikasi `codex/m58-c3`, SHA `f3e5f5b86a2b0b49992b7588656b83977a1139c8`, versi 0.5.8+29, skema 60.
- Worktree integrasi bersih sebelum eksekusi. Acuan `8e9f7c2963ad75587276caa7785bcf76db2e38e9` adalah leluhur HEAD. Berkas Gemini yang belum terlacak berada di worktree `main` dan tidak dipakai.
- **Putaran A** berhenti setelah jeda besar event dan Windows sempat tidur. Snapshot terakhir berisi 733 PASS, 4 FAIL, 3 SKIP, 6 TIMEOUT (5 kasus dan 1 `setUpAll`), 3 kasus mulai tanpa hasil akhir, dan 107 dari 170 file ditemukan runner. Tidak ada event `done`.
- **Putaran B** berakhir normal pada 1.074 PASS, 1 FAIL, 6 SKIP, 0 TIMEOUT dan 0 kasus tanpa hasil akhir. Seluruh 170 file ditemukan. Event `done.success=false` dan exit code 1 mencerminkan satu kegagalan tes, tanpa hang runner.
- Satu kasus unik gagal di B, dengan **1 MEDIUM, 0 HIGH, 0 UNRESOLVED aktif**. Matriks A+B mencakup sembilan kasus gagal/timeout serta satu entri setup. Penugasan termasuk histori adalah **7 HIGH bersyarat, 1 MEDIUM, dan 2 UNRESOLVED**. Ada lima kelompok penyebab investigasi. Satu interupsi lingkungan terkonfirmasi dan empat mekanisme masih dugaan atau belum diketahui. Akar regresi produksi belum terkonfirmasi.

## B. Lingkungan dan metode pengujian

Windows 11 Home Single Language build 26300, 24 prosesor logis, RAM fisik 16.869.548.032 byte. Flutter stable 3.44.7 (framework `84fc5cbb223b`, engine `69c8c61792f0`), Dart 3.12.2 Windows x64. Kedua putaran memakai `flutter test --no-pub --machine --concurrency=3`, sesuai pengaturan tes yang sudah ada. Satu runner penuh aktif pada satu waktu. Tidak ada build atau benchmark tambahan yang sengaja dijalankan. CPU latar belakang tidak dikendalikan sepenuhnya.

Putaran A dimulai 08.29.36 WIB. Event Windows Kernel-Power 42 dan Power-Troubleshooter 1 mencatat tidur sekitar 09.12–14.28 WIB. Lompatan sebelumnya dari 1.048.637 ms ke 2.571.879 ms mendahului tidur dan menunjukkan sekitar 25 menit tanpa event baru. Lompatan dari 2.583.749 ke 21.529.108 ms konsisten dengan interval tidur. Putaran dihentikan setelah data yang tersedia disimpan. Putaran A berakhir 14.31.45 WIB, 21.729,275 detik wall clock termasuk tidur, exit code −1 setelah dihentikan. Putaran B berlangsung 14.31.47–15.03.05 WIB, 1.877,798 detik wall clock dan 1.873,772 detik menurut event `done`. Log Windows tidak menunjukkan resume baru selama B. Putaran B memakai `SetThreadExecutionState(ES_CONTINUOUS | ES_SYSTEM_REQUIRED)` untuk proses PowerShell runner saja. Pengaturan daya persisten tidak diubah. Permintaan dilepas pada blok `finally`. Log sesi dan waktu tersedia pada bagian H.

PASS/FAIL/SKIP dihitung dari `testDone` nonhidden. TIMEOUT dipisahkan menurut `TimeoutException`. Kasus yang mulai tetapi tanpa `testDone` dicatat terpisah. Timeout `setUpAll` dicatat sebagai kegagalan lifecycle, dan kasus anak tanpa `testStart` tidak dihitung sebagai skip. Nama tes diringkas hanya di luar kolom nama persis.

Uji ulang dijalankan berurutan sesudah B dengan Flutter snapshot yang sama, `--no-pub --machine --concurrency=1`, tanpa mengubah timeout. Seluruh proses uji ulang mengembalikan exit code 0 dan `done.success=true`.

| Uji ulang | Seleksi dan hasil | Durasi wall clock |
| --- | --- | --- |
| `supplier-shortcut-1`, `supplier-shortcut-2` | `--plain-name 'Supplier shortcut binds the selected supplier across reopening' test/m53_receipt_document_widgets_test.dart`, masing-masing 1 PASS | 111,596 s dan 10,300 s |
| `affected-cases` | `--name` dengan awalan nama F02–F06 dan F08–F10 pada lima file terkait, 8 PASS | 101,533 s |
| `supplier-returns-setup` | `test/m53_supplier_returns_test.dart`, setup dan 10 PASS | 45,911 s |

Argumen persis untuk setiap proses tersimpan dalam `*.args.json`. Regex `affected-cases` adalah `^(M53 supplier finance UI (id|en) atomic receiving payment|M53 supplier finance mandatory100 |M53 supplier finance optional receipt invoice initial payment|M53 credit UI en approval dirty lock|M54 warehouse prepares by barcode|M54 warehouse payment is atomic|M53 schedules next future date)`.

## C. Matriks seluruh kegagalan

Matriks mencakup sembilan kasus unik serta satu entri lifecycle. Hanya F01 gagal di Putaran B. Assignment pada F02–F10 berlaku jika gejala lama muncul lagi. Entri ini dipertahankan untuk melacak bukti awal.

| ID | File dan nama tes persis | Galat | Reproduksi | Akar | Kelas | Keparahan dan potensi dampak | Assignment |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F01 | `test/m53_receipt_document_widgets_test.dart` · Supplier shortcut binds the selected supplier across reopening | `Bad state: No element` saat tap `ListTile.first` | FAIL A dan B pada baris yang sama; PASS 2/2 tes mandiri dengan concurrency 1; dua kampanye terdahulu PASS | R01 | F/B | Sedang. Gap bukti pembukaan draf. Pemeriksaan supplier awal sudah dilewati sebelum galat | MEDIUM |
| F02 | `test/m53_supplier_finance_widgets_test.dart` · M53 supplier finance UI id atomic receiving payment, dirty lock Back, bounded invoice detail and warehouse restrictions at320px text2 | `Expected true, actual false` di helper `wait/io` | FAIL A sebelum tidur; PASS B dan rerun terisolasi | R02 | B/D | Tinggi bila relock atau akses Gudang ternyata terdampak | HIGH |
| F03 | `test/m53_supplier_finance_test.dart` · M53 supplier finance mandatory100 buy1m pay200k sell20 pay800k keeps HPP200k stock80 value800k and retry once | 30 s, kemudian database ditutup | TIMEOUT A sebelum tidur; PASS B dan rerun terisolasi | R03 | B/C/G | Tinggi bila atomisitas pembayaran atau HPP terdampak | HIGH |
| F04 | `test/m53_supplier_credits_widgets_test.dart` · M53 credit UI en approval dirty lock, explicit allocation, actual bank refund and full financial reversal before physical undo at320px text2 | `Expected true, actual false` di `wait/io` | FAIL A sebelum tidur; PASS B dan rerun terisolasi | R02 | B/D | Tinggi bila alokasi atau reversal gagal di UI nyata | HIGH |
| F05 | `test/m53_supplier_finance_widgets_test.dart` · M53 supplier finance UI en atomic receiving payment, dirty lock Back, bounded invoice detail and warehouse restrictions at320px text2 | 5 menit, kemudian `_parentZone != null` | TIMEOUT A sebelum tidur setelah F02; PASS B dan rerun terisolasi | R02 | B | Tinggi sampai batas antara cleanup dan aksi pengguna dipastikan | HIGH |
| F06 | `test/m53_supplier_finance_test.dart` · M53 supplier finance optional receipt invoice initial payment atomic failure rollback and stable retry fingerprint | 30 s, kemudian database ditutup | TIMEOUT A dalam gelombang sebelum tidur setelah F03; PASS B dan rerun terisolasi | R03 | B/C/G | Tinggi. Bukti rollback dan retry transaksi penerimaan belum terbaca pada interval itu | HIGH |
| F07 | `test/m53_supplier_returns_test.dart` · `(setUpAll)` | Timeout 12 menit sebelum kasus anak | TIMEOUT A sebelum tidur; gap event terukur; PASS setup dan kasus anak B serta 10 kasus pada rerun file | R04 | B/G | Tinggi untuk cakupan retur. Perilaku operasi nyata belum diamati pada setup ini | UNRESOLVED |
| F08 | `test/m53_supplier_returns_widgets_test.dart` · M54 warehouse prepares by barcode and records a partial handover | Helper `wait/io` gagal sesudah resume | A melintasi tidur; PASS B dan rerun terisolasi | R05 | B/G | Sedang–tinggi bila pemindaian dan serah terima parsial gagal saat perangkat aktif | HIGH |
| F09 | `test/m53_supplier_finance_test.dart` · M54 warehouse payment is atomic and limited to the receiving draft invoice | 30 s, kemudian database ditutup sesudah resume | A melintasi tidur; PASS B dan rerun terisolasi | R05 | G/C | Tinggi bila batas pembayaran invoice gagal pada data fixture tanpa interupsi | HIGH |
| F10 | `test/m53_supplier_schedules_test.dart` · M53 schedules next future date ignores past pages and respects supplier status and shop day | 30 s, kemudian database ditutup sesudah resume | A melintasi tidur; PASS B dan rerun terisolasi | R05 | G/B | Sedang bila jadwal pemasok nyata tidak menyaring status atau hari toko | UNRESOLVED |

Tiga kasus aktif saat dihentikan tanpa hasil terminal (belum terhitung gagal): `M54 3/5/8 persists through service recreation, owner clears only chosen target` pada `test/m54_employee_access_test.dart`, `M54 archive stock blocker and expired Undo stay visible en 320px text2` pada `test/m54_archive_test.dart`, dan `M53 tracking UI M53 store mode preview stages partial tracking without changing quantities then resumes target` pada `test/m53_tracking_acceptance_test.dart`.

## D. Analisis akar masalah

- **R01 · Locator draf tidak stabil, kemungkinan.** Stack `_FirstFinderMixin.filter → _AncestorFinderMixin.allCandidates → WidgetController.tap → m53_receipt_document_widgets_suite.dart:197`. Helper `wait` pada baris 27–40 menambah satu pump 300 ms setelah predicate benar. Baris 192–197 menunggu tipe layar lalu `ListTile` global dan mengetuk `first`. `ReceiptDraftsScreen.load` asinkron mengisi rows dan `ManagementGate` mengendalikan subtree (file produksi `lib/features/inventory/presentation/receipt_drafts_screen.dart:38–82,101–176`). Diharapkan draf berdasarkan ID yang telah dibuat bisa dibuka dan pemasok tetap terikat setelah rename. Yang diamati adalah kandidat finder kosong saat evaluasi ulang. Asersi supplier ID/lock sebelum tahap reopen sudah berjalan. Kedua stack penuh menunjukkan finder kosong pada evaluasi ulang, setelah predicate menunggu `ListTile` global. Dua rerun mandiri lulus. Bukti belum membedakan pergantian subtree saat transisi, gate, atau kegagalan load, dan belum membuktikan bahwa concurrency sendiri adalah pemicu. Koreksi minimal jika terkonfirmasi ialah menunggu daftar siap dan locator hit-testable yang di-scope ke layar dan ID draf. Pertahankan pemeriksaan terkunci, rename, dan form umum. Bila daftar benar-benar gagal dimuat, telusuri `receipt_draft_service.dart:39–80` dan akses sebelum mengubah finder.
- **R02 · Tunggu IO widget dan cleanup, kemungkinan.** F02 berhenti di `m53_supplier_finance_widgets_suite.dart:45,61,141`. F04 berhenti di `m53_supplier_credits_widgets_suite.dart:45,60,167`. Keduanya gagal menyelesaikan operasi yang ditunggu helper dalam batas, tanpa bukti langsung nilai invoice atau refund salah. F05 mencatat `_parentZone != null` setelah timeout, konsisten dengan pekerjaan widget berlanjut sesudah lifecycle berakhir. Callsite F02 dan F04 masih berada dalam persiapan fixture sebelum mount. Risiko aksi pengguna masih perlu bukti terpisah. Setup memanggil konfigurasi dan unlock melalui `management_service.dart:620,968`. Hubungan F02/F05 mungkin satu fixture; hubungan dengan F04 belum terverifikasi. Tandai langkah sebelum/selesai SQL, KDF/otorisasi, pump, dan close pada investigasi berikut. Pisahkan persiapan riil dari clock widget jika stage membuktikannya. Pertahankan relock, hak Gudang, alokasi, refund dan reversal.
- **R03 · Timeout transaksi atau persiapan, belum terkonfirmasi.** F03 dan F06 memunculkan `Bad state: Database sudah ditutup.` setelah timeout. Urutan ini menunjukkan gejala cleanup, belum menunjukkan sumber latensi. Titik masuk `m53_supplier_finance_suite.dart:51–117,119,189` dan antrean `database_coordinator.dart:122–147,274–282`. Diharapkan operasi lengkap menjaga kuantitas, biaya dan retry. Belum ada asersi fakta yang dinyatakan salah. Buktikan apakah tahap yang terlambat berada pada KDF, lease, SQLite, atau commit; jangan menaikkan timeout tanpa pengukuran stage. Jika reproduksi menyebabkan divergensi, jalankan asersi stok/HPP, rollback, ledger, dan idempotensi sebelum mengubah implementasi.
- **R04 · Setup suite/pipeline runner, belum terkonfirmasi.** `setUpAll` pada `test/support/m53_supplier_returns_suite.dart:38` mulai sebelum gap. Tidak ada stack frame aplikasi, hanya timeout 12 menit. Uji suite sendiri dengan default yang sama. Jika setup kembali tertahan, pisahkan pembukaan FFI, konfigurasi toko, dan setup kredensial; rekam proses anak dan heartbeat runner. Sleep berikutnya tidak dapat menjelaskan dimulainya gap yang lebih awal.
- **R05 · Sleep Windows terkonfirmasi, kausalitas per kasus belum lengkap.** F08/F09/F10 sudah mulai sebelum gap lintas sleep dan gagal segera setelah resume. Event sistem independen mengonfirmasi interupsi. F08 menunjukkan batas helper `m53_supplier_returns_widgets_suite.dart:41,57,123`. F09/F10 melaporkan timeout dan close sekunder; titik masuk `m53_supplier_finance_suite.dart:373` dan `m53_supplier_schedules_suite.dart:179`. Jalankan ulang ketika host tetap terjaga. Bila tetap gagal, pisahkan efek sleep dari akar operasional berdasarkan stage dan bukti transaksi.

## E. Pekerjaan Astra High

1. Tidak ada regresi produksi berisiko tinggi yang terkonfirmasi pada B. Jika R02/R03/R04 terulang pada host terjaga, selesaikan validasi lifecycle sebelum menilai akibat produksi. Terima hanya hasil dengan batas persiapan, aksi, dan cleanup yang dapat dibedakan.
2. Jika asersi transaksi gagal secara mandiri, prioritaskan atomisitas pembayaran/retur dan HPP. Scope ke jalur supplier/penerimaan yang ditunjukkan stack; terima rollback, retry idempoten, FK, dan fakta finansial yang cocok.
3. Validasi ulang relock dan batas hak Gudang pada R02 dengan fixture siap. Bukti keamanan memerlukan operasi ditolak pada kondisi yang dimaksud dan tidak ada efek samping.

## F. Pekerjaan Astra Medium

1. R01 menunggu keputusan apakah data daftar benar-benar tersedia. Jika tersedia, sempitkan locator draf dan tunggu satu target yang bisa diketuk. Ulangi kasus dengan konfigurasi terisolasi dan konfigurasi paralel penuh, karena saat ini bukti gagal hanya ada pada kedua putaran penuh baru. Pertahankan pemeriksaan isi dan supplier.
2. Rekonsiliasi skip Android dan benchmark, lalu jalankan ulang Windows dengan host terjaga setelah pekerjaan HIGH yang terkait dinyatakan selesai.

## G. Status pengujian yang dilewati

Putaran A mencatat tiga skip opt-in yang sah.

| Tes | File | Alasan |
| --- | --- | --- |
| M4 benchmark 1000 products / 2000 sales with items, batches and ledger | `test/dv8910_performance_test.dart` | Opt-in `KASIR_PERFORMANCE_FIXTURE=true` |
| M4 benchmark 10000 products / 100000 sales with items, batches and ledger | `test/m4_performance_test.dart` | Opt-in `KASIR_PERFORMANCE_FIXTURE=true` |
| M58 synthetic catalogue benchmark | `test/m53_search_test.dart` | Opt-in `KASIR_M58_BENCH` pada `test/support/m53_search_suite.dart:1069` |
| M57 locked currency and direct danger keep store data intact | `test/m56_redesign_test.dart` | Android saja, rute reset memakai protected store (suite baris 165). Sah untuk putaran host. |
| M57 owner coach mark reaches expanded setting and remembers completion | `test/m56_redesign_test.dart` | Android saja, memakai bridge preferensi instalasi (baris 235). Sah untuk putaran host. |
| M56 product form M56 reverting product tracking leaves the form pristine | `test/m56_redesign_test.dart` | Guard Android eksplisit (baris 602). Sah sebagai skip host yang sudah dikonfigurasi. Ketergantungan native tersendiri belum dibuktikan dari kasus ini. |

Tiga opt-in benchmark juga sah karena perintah regresi standar tidak memberi `dart-define` benchmark. Kasus yang belum berjalan karena interupsi A dibedakan dari skip eksplisit.

## H. Bukti dan keterbatasan

- `build/m58-full-investigation/f3e5f5b/full.jsonl`, `full.stderr.log`, `full.summary.json`, `flutter-version.json` dan `ledger.md` pada worktree integrasi. Putaran B dan uji ulang tersimpan di folder saudara `f3e5f5b-awake`. Setiap uji ulang menyimpan JSONL, stderr, ringkasan, argumen, dan durasi. Stderr putaran B kosong.
- Pembanding `7c82072` pada worktree utama, `build/m58-followup/windows-all-7c82072.jsonl`, selesai dengan 1.059 PASS, dua kegagalan asersi panel arsip ID/EN, satu timeout PIN cooldown dan enam skip. `9a54335` menyesuaikan pembukaan panel dan batas fixture historis sebelum HEAD saat ini. Putaran `1d0fcf8` di `build/m58-followup/windows-integrated-c4-resumed.jsonl` terinterupsi dengan 1.034 PASS, empat kegagalan dan lima skip. Angka gabungan historis 1.075 PASS pada STATUS merupakan hasil beberapa proses.
- Putaran B juga lulus kedua kasus panel arsip ID/EN dan satu kasus cooldown PIN dari pembanding tiga kegagalan.
- Kutipan di laporan berasal dari fixture sintetis dan event runner. Isi DB operasional, kode pemulihan, dan kredensial tidak digunakan sebagai bukti.

## I. Urutan eksekusi yang direkomendasikan

Gunakan Putaran B sebagai baseline. Pisahkan kegagalan pratidur dari kasus yang melintasi tidur pada A. Pecahkan lifecycle, lalu jalankan ulang asersi integritas dan kontrol akses. Tidak ada gate HIGH aktif untuk menunda investigasi F01. Jika gejala berisiko tinggi muncul lagi, gate HIGH→MEDIUM mensyaratkan stack atau tahap yang dapat dibuktikan dan satu jalur reproduksi yang dapat diulang. Mulai F01 dengan atribusi `ListTile` dan status gate, lalu pilih koreksi locator bila baris bisnis terbukti tersedia. Verifikasi isolasi, tiga worker, dan keseluruhan suite dengan pengaturan standar.
