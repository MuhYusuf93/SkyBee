# Referensi pembelajaran dan protokol pengujian

<a id="poco-f6-pengamatan-biometrik"></a>

## Poco F6 · Koreksi pengamatan biometrik

**Kronologi yang dilaporkan pengguna.** Pada pengujian sebelumnya Codex meminta
pembuatan pengguna Android terpisah bernama **SkyBee Test** untuk menyediakan
lingkungan uji terisolasi. Permintaan Codex sebatas pembuatan pengguna Android;
Codex tidak meminta pendaftaran sidik jari. Saat pembuatan atau setup awal
pengguna itu, Android/HyperOS menampilkan permintaan pendaftaran sidik jari.
Pengguna mendaftarkan sidik jari pada pengguna sekunder tersebut. Setelah
kembali ke profil Android Owner semula, pengguna menemukan bahwa sidik jari
Owner yang sebelumnya terdaftar tidak lagi tersedia dan kemudian
mendaftarkannya kembali pada profil Owner.

**Dampak yang dilaporkan.** SkyBee kehilangan ketersediaan atau registrasi
autentikasi biometrik sebelumnya. Login biometrik lama pada aplikasi
perbankan seluler juga tidak diterima setelah perubahan enrollment. Dampak
ini merupakan laporan pengguna dan belum direproduksi secara independen.

**Ketidakpastian dan bukti terpisah.** Pengguna tidak dapat menjelaskan sebab
hilangnya sidik jari Owner. Rangkaian peristiwa tidak menetapkan penyebab
atau cacat pada Codex, SkyBee, Android, maupun HyperOS, dan tidak menunjukkan
bahwa perangkat Android lain selalu meminta biometrik saat menyiapkan
pengguna kedua. Perubahan enrollment dapat membatalkan sebagian kredensial
yang terikat biometrik. Sifat keamanan umum itu tidak menjelaskan mengapa
enrollment Owner menghilang pada perangkat ini. Registrasi ulang tidak
membuktikan semua kredensial sebelumnya pulih.

Sidik jari biometrik berbeda dari hash berkas yang dipakai untuk verifikasi
fixture. Tidak ada bukti hubungan kausal dengan selisih hash putaran
Sesi 2B. Verifikasi isolasi putaran itu tetap tidak dinyatakan lulus.
Rollout in-place Owner dan verifikasi migrasi V61→V62 tetap lulus
berdasarkan bukti tersendiri. [Handoff dan bukti Sesi 2B](M571_HANDOFF.md#bukti-checkpoint).

**Pelajaran pencegahan.** Pakai fixture yang sudah terisolasi, hindari
perubahan pengguna atau keamanan perangkat pribadi sebagai bagian rutin
pengujian, dan lewati enrollment yang tidak dibutuhkan. Perubahan yang
betul-betul diperlukan mengikuti otorisasi eksplisit dan aturan penghentian
di [AGENTS.md](../AGENTS.md#keamanan-pengujian-android-setelah-insiden-m31).

Tambahan validasi M5 setelah reboot: hasil picker Android dapat tiba setelah route disposed; hapus salinan temporary milik aplikasi ketika tidak ada lagi pemilik, jangan file sumber pengguna. Preview logo harus memakai threshold/alpha composite yang sama dengan thermal encoder, bukan sekadar geometri yang sama. Driver SQLCipher dapat mengembalikan PRAGMA sebagai string; verifikasi kontrak nilai aktual dan plaintext-handle negatif. Safe exception aplikasi berbeda dari exception driver lama: adapter test boleh memetakan boundary yang tepat tanpa menghapus assertion rollback/data. Closed snapshot lintas nama DB memerlukan export ke key target, bukan asumsi key Keystore sama. Logcat dapat memotong JSON hasil benchmark; simpan private flushed result dan pulihkan artefak itu sebelum menyimpulkan pengukuran gagal. Reboot Realme oleh pengguna diikuti88 PASS hanya membuktikan retest, tidak membuktikan penyebab internal load sebelumnya. Angka PASS host/native/mock/manual/hardware dan lintas key/perangkat wajib tetap dipisah.

Tambahan M5 16 Oktober: bekukan satu kelompok source sebelum native build; perubahan renderer yang belum lengkap dapat membuat build berikut gagal dan tidak boleh disebut bug runtime. Verifikasi APK semua ABI yang diiklankan, bukan library custom saja: Flutter3.44 dapat menimpa ndk filter dan dependency AAR lalu memasukkan ABI tanpa engine. WorkManager bisa memakai proses foreground; catat PID sebelum/sesudah dan status native untuk bukti headless. Memanggil SystemNavigator.pop dapat mematikan Dart engine sebelum Timer exit dijalankan, sehingga callback tersebut bukan proof proses mati. APK fixture versi lama memerlukan install-r-d ketika kembali dari versionCode lebih tinggi; hanya target sandbox terverifikasi, jangan uninstall atau downgrade aplikasi operasional. DB manual lama tidak dimigrasikan untuk regresi M5; gunakan nama baru dan fingerprint DB/sidecar sebelum/sesudah. APK release non-debuggable membatasi pre-install run-as: sebutkan gap bukti, jangan mengarang hash.

13 Oktober 2026; pengalaman M1–M3.1. Acuan insiden: INCIDENT-M31-ANDROID-TEST. Dokumen ini berlaku untuk pekerjaan berikutnya; tidak berarti M4–M6 sudah dikerjakan.

## Konfirmasi terbaru pengguna

Pengguna menjelaskan data yang dimasukkan adalah dummy, mengizinkan menghapus DB yang tersisa dan membuat DB baru, serta belum akan mengisi data penting sampai M6 selesai. Reset kali ini diotorisasi, bukan pemulihan data lama. Tetap pisahkan package test dan ordinary app; status dummy bukan alasan memakai workflow yang dapat menghapus data produksi kelak. Reset berikutnya harus eksplisit dan scoped; jangan menerjemahkan catatan ini menjadi izin umum menghapus semua data/perangkat.

## Pelajaran yang harus diterapkan

1. Periksa default CLI pada SDK aktual. Flutter3.44.7 `flutter test` integration mempunyai `--uninstall=true`; `--no-uninstall` wajib, tetapi install-failure fallback masih dapat mencoba uninstall. Jangan berasumsi install-r atau DB fixture berbeda melindungi package.
2. Pisahkan applicationId/sandbox. APK test `com.example.kasir_app.integration`, label tests, flag KASIR_INTEGRATION_TEST=true; APK biasa `com.example.kasir_app`. Verifikasi aapt dan metadata installed package sebelum melakukan aksi berikutnya. Shared DB file names hanya memisahkan dataset di dalam satu sandbox.
3. Generated test listener membuat deteksi target-path tidak andal. Pakai flag eksplisit, fail-closed Gradle guard dan tools/test_android.ps1. Native suite berhenti pada error pertama agar failure instalasi tidak disusul cleanup/mutasi tak teramati.
4. Discovery perangkat bukan izin atau asumsi koneksi. Pilih ID HP fisik dari flutter devices/adb setelah user siap; unauthorized/offline/daftar kosong adalah blocked, bukan hasil test. Jangan diam-diam pindah emulator.
5. Reset dummy hanya file DB tepat dan sidecars, sesudah force-stop serta verifikasi sandbox. tools/reset_dummy_android_db.ps1 memerlukan ConfirmDummyData dan whitelist path, tanpa recursive delete/uninstall/pm clear. Database baru dibuat jalur startup/migration aplikasi, bukan SQL fixture palsu yang diklaim produksi.
6. Buktikan isolasi end-to-end: force-stop ordinary app, hash DB baseline konsisten sebelum full native run, hash ulang sesudahnya. Hash cocok membuktikan byte retention pada baseline tersebut; tidak mengesahkan backup/restore, seluruh dataset/migration, atau multi-device. Jangan menyalin DB aktif sambil mengabaikan WAL.
7. Test bermakna menilai invariant, bukan banyaknya file/count. Ulang satu suite aman/coherent untuk menggantikan hasil native yang terpotong/ambigu, tanpa menjumlahkan duplikasi sebagai kasus unik. Raw exit1/interruption tetap ada; expected SQL fault injection dibedakan dari assertion failure.
8. UI driver harus menangani lazy fields di atas maupun bawah, BackButton terlokalisasi, focus/caret scroll dan input Done. Perbaiki helper; jangan menambah debug copy pada UI atau mengurangi assertion bisnis hanya untuk membuat finder lulus. SQL/KDF di fake widget clock perlu real async drain; jangan dianggap berhasil sebelum commit teramati.
9. Snapshot log harus punya package/PID yang terbukti dan rentang yang disebut. Process selesai tidak berarti log hilang: exit-info dapat memberikan historical PID. Hindari global logcat berisi aplikasi pribadi. 0 fatal pada snapshot bukan semua log bersih; catat InputConnection/Spannable/vendor messages.
10. Input Flutter sintetis bukan keyboard/clipboard/scanner OEM atau TalkBack. Build release bukan release runtime/performa/Play signing. Copy DB tertutup/migration fixture bukan restore operasional. Nyatakan verified/partial/blocked/unverified terpisah.
11. Reset yang diizinkan sekarang tidak membuat insiden lama menjadi bukti preservation. Simpan histori dengan klarifikasi bahwa datanya dummy; database baru bukan recovery. Setelah M6, larangan reset tanpa instruksi eksplisit tetap berlaku.
12. Saat beralih debug/integration ke release, jalankan regenerasi dependency/plugin resmi Flutter. Build release dengan `--no-pub` sempat gagal karena registrant masih menyebut IntegrationTestPlugin; `flutter build apk --release` berhasil sesudah metadata mode release diperbarui. Sebaliknya debug native membutuhkan registrasi plugin integration kembali. Jangan mengedit GeneratedPluginRegistrant secara manual; tools/test_android.ps1 kini menjalankan pub otomatis tanpa meng-upgrade lockfile.
13. Jika tool berikutnya gagal karena peninjauan izin/kuota, periksa session dan raw exit sebelum mengulang test. Runner yang sudah disetujui dapat tetap berjalan: pada recheck ini seluruh84kasus selesai exit0 dan hash cocok saat sesi dilanjutkan. Tidak melewati approval review; probe metadata berikutnya baru dijalankan setelah review berhasil kembali.
14. Logcat adalah buffer terbatas. Snapshot PID UI terakhir setelah jeda hanya43baris/rentang28detik, walaupun suite47detik lulus; 0fatal pada snapshot tidak membuktikan seluruh fase bebas warning. Simpan rentang/baris dan batas cakupan. Startup release dicek pada package terpisah; probe awal salah mengharapkan judul Kasir padahal UI menampilkan nama toko. Perbaiki assertion berdasarkan UI aktual, simpan failure, jangan mengubah produk untuk memenuhi asumsi harness.

## Pembelajaran M4 — 14 Oktober 2026

15. Widget FakeAsync dengan FFI/KDF memerlukan real-IO drain. Finder dapat menemukan teks parent selama route transition; tunggu loading/frame selesai. Unmount dan close/delete fixture harus selesai dalam finally body ketika test binding masih aktif, bukan pumping dari global teardown setelah inTest false.
16. Timestamp sama diurutkan UUID BINARY, bukan urutan insert. Fixture FIFO yang memerlukan urutan tertentu memakai timestamp berbeda; kasus tie tetap diuji tersendiri. Hindari mengganti semua literal versi: quantity6 bukan schema6. Ubah assertion PRAGMA saja menjadi Schema.version.
17. Benchmark query production yang sama dengan EXPLAIN, bukan SQL disederhanakan. Fixture 10k/100k memperlihatkan continuation jauh ~9ms Windows karena broad period bound mengalahkan tuple seek. Dua batas redundan belum memperbaikinya; satu effective end=min(period end,cursor timestamp+tie allowance) menurunkan median jauh ~0.55–0.59ms. Assertion pagination/tie/boundary tetap dipertahankan dan diregresikan. Angka ini tidak menjamin semua perangkat/dataset atau SUM/ranking O(1).
18. Pisahkan waktu seed/index/anchor lookup dari latency query (warmup1/samples5). Fixture konsisten mencakup detail/batches/ledger/payments, bukan hanya header. Batch250 membatasi objek sementara tetapi tidak membuktikan peak RAM. Configure PIN tidak berarti unlock capability; benchmark harus unlock fixture eksplisit.
19. Migration biasa akan mengubah whole-file hash. Buktikan isolasi fixture dengan byte hash sebelum/sesudah native, lalu bukti upgrade dengan old-column row-multiset fingerprints, FK/quick_check dan versi. Hanya metadata/digest disimpan; jangan menulis PIN/customer row ke bukti. Main-file copy WAL ditolak, bukan diklaim konsisten. Ini bukan fitur backup/restore M5.

20. Header file rollback SQLite tidak membedakan DELETE/TRUNCATE/PERSIST. Native benchmark aktual memakai persist; probe ordinary tidak boleh menyimpulkan delete dari header01. Tolak WAL/nonzero rollback journal header pada pemeriksaan main-file dan simpan batasnya; salinan read-only tetap bukan fitur backup. UIAutomator Flutter perlu text serta content-desc; assertion text saja sempat gagal walau Kelola tersedia. Probe FTS5 Android dapat mencatat SQLiteLog no such module lalu fallback term-index bekerja; bedakan expected capability probe dari crash/query gagal.

## Pembelajaran pengujian DV8910 — 14 Oktober 2026

21. Target Android TV/ARM32 memerlukan pengukuran terpisah. KDF600k debug sekitar20,8detik membuat beberapa operasi credential melampaui timeout30detik. Perpanjang batas test secara eksplisit; jangan mengurangi KDF/assertion. Parameter mediumfixture1k/2k boleh ditambahkan pada helper test dengan mempertahankan default10k/100k dan menguji kedua ukuran.
22. `IntegrationTestWidgetsFlutterBinding.defaultTestTimeout` pada SDK ini adalah None. CLI `--timeout` saja tidak membatasi `testWidgets`; pasang batas5menit pada binding/UI. FullyLive dan real-IO drain membantu native frame/SQL, tetapi hasil wajib diretest. Ketika UI stuck, periksa visible/focused ownactivity dan Awake/Dreaming read-only; jangan mematikan sistem screensaver atau menyimpulkan diagnosis tanpa bukti. Konfirmasi user menyalakan layar hanya availability.
23. UIAutomator Android11 dapat mempunyai EditText tanpa label dan `dumpsys window windows` tidak menunjukkan currentfocus. Gunakan class/hint/observedbounds dan full dump dalam memory lalu filter ownfocus, tanpa menyimpan konten aplikasi lain. Screenshot ownapp tidak membuktikan input berfungsi. Enter ADB named/numeric pada Leanback yang menjadi `t` adalah temuan jalur tersebut; belum membuktikan sumber kesalahan atau scanner fisik.
24. Form yang pendek/keyboard terbuka memerlukan helper unfocus/ensureVisible/drain sebelum tap. Simpan miss/no-element dan overflow sebagai kegagalan; jangan menonaktifkan hit-test/error atau mengurangi assertion agar lulus. Bila productionlayout bermasalah, laporkan reproduksi dan tunggu scope perbaikan terpisah sesuai instruksi pengujian.
25. Ordinary package absent berarti tidak ada baseline DB untuk dihash. Buktikan absence awal/akhir serta sandbox fixture, bukan klaim preservation DB yang tidak ada. Restart PID nyata sebelum/setelah commit membuktikan skenario force-stop tersebut; tidak sama dengan reboot, powerloss, atau restore. Sample release/profile1sale bukan benchmark1k/2k atau releaseacceptance penuh.
26. Jika runner berhenti pada failure, jalankan suite independen berikutnya melalui safe runner baru dan simpan hasil perfile. Hitung uniquecase hanya dari suite assertions yang benar-benar pass; jangan menjumlahkan retry/partialcounts. Cleanup hanya nama fixture tepat dari sandbox uji setelah log disimpan, tanpa wildcard/pmclear/root/systemsetting; ledger dan keadaan APK akhir wajib dicatat.

27. Pada TV yang otomatis Dreaming, synthetic Flutter taps tidak selalu menjadi aktivitas input sistem. Window khusus APK.integration dapat memakai FLAG_KEEP_SCREEN_ON tanpa wake lock/permission/settings. Source class hanya masuk ketika flagisolasi, launcherordinary diverifikasi tetapMainActivity dan classuji tidak masuk DEXordinary. Userwakeup hanyalah availability; flag tidak boleh dijadikan alasan mengubah layanan screensaver. ADB masih bisa transientoffline walaupun Awake/flagaktif; simpan rawexit/finalizationfailure dan jangan mengarang sebab.
28. Saat memindahkan persiapan SQL sebelum lifecycleProvider, serviceunlock tidak mengisi stateUI Provider. Autentikasi Provider tetap melalui unlockasli; jangan setstate/bypassgate. PartialsetUp harus melacak provider mana yang benar-benar dibuat agar cleanup tidak double-dispose statekasus sebelumnya. Setelah helperbersama berubah, focusedWindows diperiksa lagi sebelumnative.
29. Selalu gunakan encodingUTF8 eksplisit untuk membaca/menulis dokumen Windows. Audit glyph/IDrequirement setelah patchberulang; jangan membiarkan mojibake atau renumber. Filter log severity pada kolomlog, bukan substring engine/Flutter dalamURL, dan tetap laporkan assertionfailures dari runner walaupun PIDbuffer tidakmemuatfatal.

30. Helper scroll harus menangani field lazy yang belum dibangun, bukan memanggil ensureVisible lebih dulu pada finder kosong. Tunggu frame sesudah scroll; jangan unfocus autocomplete sebelum option dipilih. Binding live tidak merender ketika lifecycle paused: periksa servicegate segera, resume, lalu periksa UI yang disembunyikan. Ini penjadwalan test, bukan perubahan kebijakan session atau bukti semua OEMbackground.
31. Native PID snapshot dapat tidak tersedia setelah runner sudah berhenti; simpan pesan absent dan pakai rawrunner, bukan hash/log kosong yang dianggap bersih. Bedakan bug foreground (dialogpelunasan51px terulang) dengan overflow underlay/disposedmasterlist yang masih butuh diagnosisvisual. Masalah testhelper, sourceproduksi, firmware/IME dan transport tidak boleh disamakan.

32. UIAutomator dapat hanya mengembalikan windowapp aktif dan tidak memuat nodeIME meskipun keyboard terlihat/viewportshrunk. Jangan menamai flag itu ime_visible; pisahkan ime_nodes_in_dump dan system mInputShown. SesudahBack, mIsInputViewShown pada service masihtrue walaupun mInputShownfalse/viewportpulih; jangan memakai staleviewflag untuk kesimpulan. Guard screenshot menolak mInputShowntrue/unknown, tanpa menyimpan prediction atau inputprivate. Nodeskey kosong berarti directvirtualkeyboardprobe blocked, bukan keyboard tidak tersedia.

## Checkpoint sebelum data penting

Selesaikan M4–M6 sesuai instruksi pengguna, termasuk backup konsisten/restore safety dan release/accessibility/hardware yang diperlukan. Audit requirement satu per satu; berikan daftar risiko/config/unverified. Jangan menyarankan memasukkan data penting hanya karena test/debug build lulus. Tidak publish atau mengirim data keluar tanpa instruksi.

## Pembelajaran audit/perbaikan M1–M4 (14 Oktober 2026)

33. Hasil commit finansial harus tetap benar ketika route/Provider disposed. Refresh UI setelah commit tidak boleh mengubah sukses menjadi gagal. Uji dengan barrier SQL sebelum commit, disposal, lalu release; periksa saldo, jumlah sale, stok, FK, rollback dan retry idempotent. Jangan membatalkan penulisan yang sudah diterima hanya karena halaman dilepas.
34. Mutex boolean pada satu instance tidak menyerialkan instance layanan lain. Untuk rotasi kredensial dengan KDF di luar SQL, verifikasi identitas kredensial dan compare-and-swap saat replacement. Jangan mengurangi putaran KDF atau menghapus audit untuk mengatasi race; hanya satu rotasi dapat commit menggunakan salt lama yang sama.
35. Pemeriksaan capability sebelum antrean DB tidak cukup untuk pembacaan terproteksi. Recheck saat eksekusi dan setelah IO sebelum mengembalikan HPP/pengaturan. Uji revoke saat request menunggu barrier; kemudian unlock dan uji jalur normal agar validasi tidak berubah menjadi penolakan permanen. Visibility gate bukan pengganti guard service.
36. Viewport Windows tanpa safe area tidak merepresentasikan perangkat. Poco mengungkap tab overflow4/14px setelah inner list sudah scrollable. Uji safe area, keyboard dan teks besar bersamaan; semua header/footer yang dapat melebihi ruang perlu ikut scroll. Nested sliver header dapat keluar dari finder onstage setelah scroll: reveal header lalu assert tab terpilih, bukan menganggap tap warning berhasil.
37. Simulasi TextInputAction, hardware key framework, Enter melalui ADB/IME dan scanner fisik adalah bukti berbeda. Jika IME memilih karakter, jangan membersihkan suffix secara heuristik atau mengubah validasi barcode. Isolasi IME-visible vs hidden dengan fixture unik dan catat event/jumlah keranjang; hardware yang belum diuji tetap unverified.

## Runbook singkat

- Baca AGENTS/SPEC/PLAN/STATUS/REQUIREMENTS dan catatan ini.
- Konfirmasi milestone dan kesiapan HP; `flutter devices`, target fisik eksplisit.
- `tools/test_android.ps1 -DeviceId <ID> -AndroidSdkRoot <SDK> -TestFiles @(...)` untuk native, tanpa bare flutter test integration.
- Ordinary app: verified APK, direct adb install-r tanpa fallback otomatis. Reset dummy hanya authorized switch/scoped script, tidak menjadi bagian test runner biasa.
- Baseline/hash, tests/log, formatter/analyze/build sesuai perubahan, update STATUS/REQUIREMENTS. Berhenti di milestone aktif.

38. Emulator first-frame timeout tidak cukup untuk menyalahkan GPU, metrik global, atau aplikasi. Bandingkan minimal MaterialApp, metrics lama/lokal, dan urutan autentikasi nyata. Pada audit ini first-pump dua varian timeout; minimal cold1PASS, lalu credential/seed di regular setUp membuat7regresi PASS. Simpan failed evidence dan pertahankan gate/KDF/business assertions; ini perbaikan fixture, bukan perubahan aturan aplikasi.
39. Runner yang tertahan sebelum reporter bukan failed business assertion atau PASS. VMResume/stack kosong serta Awake/focus hanya membatasi diagnosis. Hentikan secara bounded, catat interruption asli/anotasi, lanjut suite independen; port diagnostik sementara dibersihkan. ADBoffline sesudah12kasus DV dan retry3 bukan14PASS atau kegagalan migration/PIN yang telah terbukti. Serialize native APK builds agar target fixture tidak tertukar.


## Finalisasi audit — 15 Oktober 2026

40. Pada fixture native lama, tampilkan surface pertama sebelum seed dan jalankan IO nyata persiapan di `tester.runAsync`; regular setUp helper bersama dapat lebih tepat untuk autentikasi sebelum widget body. Jangan menerapkan satu pola secara buta. Management/cashier pulih, tetapi wholesale tetap sempat timeout7menit setelah kedua perubahan; diagnosis kelas widget membuktikan form sudah dibangun. Phase markers dan dua repeatPASS tidak membuktikan penyebab first-frame/GPU/engine. Pertahankan status diagnosis intermiten dan rawfailedruns.
41. Antrean serial native yang kedaluwarsa sebelum build/install bukan native assertion gagal. Catat timeout antrean terpisah, kemudian requeue suite independen. LocaleDV missingCari saat Dreaming juga bukan bukti terjemahan hilang; userwakeup hanya availability, retest1PASS memberi bukti kasus.
42. Setelah interupsi, cleanup memakai nama fixture/nonce/timestamp milik run yang sudah diverifikasi, package.integration dan ledger sebelum setiap penghapusan. Delapan file tepat emulator dibersihkan tanpa wildcard/pmclear/uninstall; ordinary hash tetap. Build guard negatif harus menolak sebelum install; APK biasa disalin dan package/launcher/seluruhDEX diperiksa. Bukti ini terbatas pada baseline/run yang diuji, bukan izin reset data masa depan atau klaim restore.

## Tambahan pengujian Realme — 15 Oktober 2026

Tambahan manual16Oktober2026: dua ketukan fisik yang dicoba tidak membuktikan
dua tap diterima tombol bila navigasi terjadi sesudah tap pertama. Klarifikasi
pengguna harus menurunkan klaim awal menjadi belum terverifikasi; receipt tunggal,
tes handler sintetis, concurrent service submit, dan keunikan ledger adalah bukti
berbeda. Jangan mengulangi checkout pada fixture manual untuk mengejar tapganda
atau memperlambat produksi secara spekulatif. Nama fixture yang diketik pengguna
juga dapat berbeda kapitalisasi; diagnosis read-only membuktikan nilai actual
sebelum mengoreksi assertion helper, tanpa mengubah identitas/validasi pelanggan.

UIAutomator dump juga bukan observasi tanpa efek pada testWidgets: aksesibilitas
platform dapat membuat SemanticsBinding mengambil SemanticsHandle. Pada nativeUI
16Oktober, probe bertumpang dengan akhir kasusUSD yang gagal pemeriksaan handle;
kasusIDR sudahPASS. Jangan menyimpulkan app leak/OS rusak atau mematikan assertion.
Simpan failure/timestamp, ulang suite tanpa UIAutomator selama tes, dan bedakan
hasil retest dari penyebab internal yang belum dibuktikan. Pembacaan file log/PID
tidak memerlukan dump semantics; tunggu suite selesai untuk UIAutomator/screenshot.

43. KDF yang sudah dipindah dari UI isolate masih dapat terlalu lambat bagi pengguna. Ukur algoritma/putaran yang sama pada perangkat aktual. Pada Realme, Dart600k sekitar26s, dua alternatif OS Java18–21s, dan Mbed TLS terpin sekitar3,1s. Jangan mengurangi putaran, mengganti salt/verifier, atau memakai hasil dummy. Wajib buktikan vektor independen/UTF8/domain recovery/parameter, worker thread dan pembukaan verifier lama tanpa rewrite sebelum regresi alur terlindungi. Angka ini belum menggantikan profile/release dan perangkat lain.
44. Backend native baru membutuhkan sumber rilis resmi terpin/checksum/lisensi, dependensi header transitif, konfigurasi minimal, semua ABI/minSdk tetap, serta uji JNI release. Dua build Mbed TLS awal gagal pada header yang belum disalin; runner berhenti sebelum install. Ini kegagalan integrasi build, bukan bug runtime atau alasan melemahkan gate APK.
45. Selesaikan build/install dan verifikasi exit sebelum menjalankan probe perangkat yang bergantung padanya. Probe pertama Realme sempat berjalan sebelum install selesai dan tidak menemukan PID; timestamp membuktikan overlap workflow. Percobaan tersebut tidak membuktikan crash aplikasi. Simpan rawfailure, ulang berurutan, jangan mengubah sistem untuk mengatasi kesalahan orkestrasi.
46. Windows PowerShell5 dapat menghasilkan logUTF16LE dan mengubah stderr child menjadi NativeCommandError. Deteksi BOM; jangan rewrite log yang masih ditulis. Outer queue boleh menyimpan exit asli dan melanjutkan suite independen, tetapi tidak boleh mengubah failedexit menjadi PASS atau menjumlah retry. Serialisasi APK builds/deploy, flatten ledger Value/Count secara terverifikasi setelah writer berhenti.
47. Pointermiss helper UI M3.1 mempertahankan assert bisnis/mode. Retest dengan hitTestable/ensureVisible/boundedwait PASS tanpa marker wait tidak membuktikan cabang scroll tersebut dieksekusi atau penyebab internal overlay sudah pasti. Catat test-target/timing dan batas diagnosis, jangan mengklaim bug grosir, keyboard OEM, atau OS terselesaikan. Kesediaan pengguna menguji fisik juga bukan bukti Gboard/touch/TalkBack lulus.
48. CMake baru dapat membuat APK narrow-target mengiklankan ABI yang tidak mempunyai engine Flutter. Build sukses saja tidak cukup: profile ARM32 pertama memuat KDF tiga ABI tetapi engine hanya ARM32; AAPT gate menolak sebelum install. Cocokkan CMake abiFilters dengan properti target-platform Flutter, pertahankan tiga ABI pada build universal, lalu periksa keduanya. Debug/release ordinary universal dan profile ARM32 sesudah perbaikan lulus identitas/JNI/ELF/license/zipalign; hasil ini tidak membuktikan runtime ARM64 tanpa perangkat.
49. Aplikasi/PID tetap hidup dan Awake tidak berarti aplikasinya menerima input. Saat profile Realme, mFocusedApp masih paket uji tetapi mCurrentFocus adalah NotificationShade. Simpan pengukuran parsial, hentikan input, minta pengguna menutup panel, lalu ulang tanpa mengubah sistem. Retest empat cold/tiga warm PASS. Ini gangguan fokus TEST/ENV; tidak membuktikan crash, kerusakan OS, atau alasan SKIPPED_SYSTEM.
50. Pada helper M2, hit-test pointer Save gagal meski widget ditemukan; snapshot sesudah gagal menunjukkan form edit masih terbuka. Bounded hitTestable wait kemudian benar-benar menghasilkan marker M2_HIT_WAIT dan retest menyelesaikan save/undo/background lock. Bukti tersebut mendukung masalah kesiapan target pengujian, tetapi tidak mengidentifikasi overlay internal secara pasti. Jangan mengubah validasi atau implementasi Save yang belum terbukti rusak.
51. Timer pada helper belum menjadi bukti jika fase hasilnya tidak disimpan. Baseline checkout Realme tidak mempunyai sampel tersimpan yang cukup; jangan mengisi angka dari ingatan. Probe release baru memakai DBnonce sendiri, satu warmup/lima sampel submit SQL, seed/cart di luar stopwatch, lalu memeriksa enam sale unik/fullperiod/stok/piutang dan menghapus hanya DBnonce pemiliknya. Lima sampel62,668–72,849ms adalah latensi layanan pada fixture kecil, bukan render/keyboard atau perbandingan before/after.
52. Pertahankan first-start outlier dan bedakan am start TotalTime, observation bound UIAutomator, cold pipeline dengan KDF, serta warm yang memakai state/PID sama. Actualrelease Realme firstcold6077ms lalu1011/861ms; itu tidak boleh diringkas seolah ketiganya1s. PSS tiga siklus52.595/53.245/51.911KiB dan akhir kasir40.877KiB bukan peakRAM, retained-heap proof atau jaminan tidak ada leak. Jangan menutup aplikasi lain atau melakukan forcedGC untuk memperbaiki angka.
53. Pemeriksaan integrity sebelum manual dan sesudah routecycles membuktikan checkpoint otomatis, bukan hasil sesudah pengguna bertransaksi. Serahkan APK release yang sama (hash/identity/JNI diverifikasi ulang), dokumentasikan fixture/tanggal/PIN publik dan TalkBack/font awal, lalu hentikan input otomatis selama manusia memakai HP. Tunggu laporan langkah nyata, lakukan integrity pascamanual dan restore APK fixture sesudahnya; jangan menandai manual PASS dari kesiapan HP atau screenshot.

## Tambahan M5 —16 Oktober2026

54. Limit/putus ADB dapat menghentikan finally hash dan restore APK. Catat hasil parsial apa adanya dan jangan menjumlah kasus did-not-complete sebagai PASS. Saat perangkat kembali, bandingkan endpoint hash dengan baseline run yang terputus lalu pulihkan exact original APK tanpa uninstall. Keberhasilan endpoint tidak membuktikan seluruh interval yang tidak teramati.
55. Proses release hidup dan nol baris FATAL tidak membuktikan layar berhasil dibangun. Flutter release dapat melaporkan stack error pada prioritas I/flutter; wrapper Banner memerlukan layoutDirection di luar MaterialApp. Reproduksi widget dan smoke own-UI release setelah perbaikan, jangan menyalahkan driver/TV dari layar kosong saja.
56. Keyset/list lazy: finder yang belum mounted setelah helper scroll bukan bukti data profil hilang. Periksa PIN/data/scroll state; bounded reveal dan strict hitTestable tetap wajib sebelum tap. Programmatic reveal membuktikan akses layout/selection, bukan gesture fisik atau keyboard OEM.
57. Backoff tanpa budget tahan restart masih retry tanpa batas. Simulasikan instance scheduler baru pada setiap kegagalan, simpan jumlah claim atomik lintas engine dengan generation+target, dan jangan mengubah last_success saat exhausted. Mock/host PASS belum membuktikan worker/Keystore lintas PID atau OAuth nyata.
58. Package integration melindungi ordinary tetapi belum memisahkan beberapa kampanye manual dalam sandbox yang sama. Gunakan DBnonce baru melalui guard compile-time khusus fixture, berlaku juga untuk worker production composition. Pertahankan DB default sandbox lama; jangan membuka/migrasikannya hanya untuk menyerahkan APK manual.

59. Transkripsi kertas bukan byte-identik hasil cetak. Pada M5, salinan pengguna tampak kehilangan0 dan mengganti koma/€; pemeriksaan ulang kertas memastikan semua benar tanpa reprint. Bedakan wrap sah, clipping dan salah transkripsi sebelum mengubah formatter. Sebaliknya screenshot Connected tidak meniadakan bug feedback: row tanpa selected state dan status jauh dari tombol direproduksi2FAIL, diperbaiki dengan feedback dekat aksi, lalu host/native UI lulus. Jangan menyebut masalah SPP bila buktinya hanya status offscreen.

60. Dialog izin Android dapat memicu lifecycle non-resumed meski permintaan ditolak cepat. Jangan memperbaiki loop PIN dengan pengecualian global penguncian. C20: hentikan permintaan OS berulang setelah denial, baca grant aktual tiap aksi, simpan riwayat prompt lokal instalasi dan arahkan pemulihan lewat Settings. Uji grant/deny/regrant serta notice yang tetap terlihat saat tombol di tepi viewport; helper wajib mem-pump frame sebelum assert lock. Model JVM dan mock lifecycle tidak menggantikan retest dialog OEM.

61. Instruksi manual harus membedakan teks status inline, dialog dan toast. Pengguna mengira sukses backup berbentuk dialog; laporan belum melihat pesan lalu menemukannya di atas tidak membuktikan viewport awal offscreen. Revisi diagnosis berdasarkan klarifikasi, simpan raw report, dan bedakan repro layout otomatis dari bukti fisik. Perbaikan feedback tidak boleh diam-diam mengubah identitas operasi/backup atau memunculkan dialog baru tanpa kebutuhan.

62. Rect widget di atas batas IME tidak membuktikan seluruh baris edit terlihat: ancestor scroll viewport dapat memotong bagian bawah. C22: bedakan InputDecorator (helper/counter) dan EditableText, periksa hit-test tepi atas/bawah serta bounds keyboard; jangan menghapus assertion untuk meluluskan native. Setelah tepi EditableText gagal, ringkas layout/helper/label aksi lalu ulang regresi. Mock insets bukan bukti keyboard OEM fisik.

63. Streaming AEAD dapat membungkus kegagalan autentikasi sebagai IOException, bukan GeneralSecurityException. C23 repro native wrong64hex mengembalikan platform_io_failed; pesan umum izin/koneksi/PIN menyesatkan. Petakan kegagalan pada konteks inspeksi arsip ke pesan yang mencakup kode/arsip/tidak terbaca, tanpa menyimpulkan wrong-key dari semua IO atau melemahkan pemeriksaan. Invalidasi preview sebelum dispose/revalidasi agar kegagalan tidak mempertahankan hasil lama. Permintaan input recovery visible dibatasi flag fixture/package terverifikasi, bukan melepas penyamaran produksi atau izin logging rahasia.

64. Pada integration_test, registerTestTextInput default false. Jangan mencampur tester.enterText dan fake viewInsets dengan callback IME nyata lalu menyimpulkan PIN menghapus controller. C23: pre-lock diagnostic sudah menunjukkan nama awal, sehingga failure post-unlock bukan bukti kehilangan saat PIN. Untuk testcase simulasi, daftarkan kanal TestTextInput secara eksplisit dan pulihkan state semula; pertahankan assertion sebelum/sesudah lock, hit-testing dan retest native. Bukti keyboard fisik tetap dari manual, mekanisme callback OEM yang tepat tidak boleh dikarang.

65. Baseline sebelum jeda limit bukan baseline beku bila pengguna membuka fixture/PIN. Jangan menghapus audit/attempt metadata atau mengabaikan tabel agar tes lolos. C23:4 hash berbeda dijelaskan dengan audit append-only, counter evaluasi alert dan counterfactual digest credential di memori (tanpa rahasia/log/SQL writes); semua tabel lain sama. Waktu attempt ditangkap sebelum KDF, waktu audit sesudahnya. Simpan FAIL awal; baseline nonce baru dan strict reinstallation comparison hanya membuktikan interval baru, bukan mengubah histori interval lama.

66. Resource yang dipanggil plugin melalui string dapat dibuang pada release meskipun debug/native worker pernah berhasil. C24: ikon tidak ada pada tabel resource AAPT dan probe release Poco mengembalikan invalid_icon. Retensi resource spesifik membuat probe initialize sukses dengan seluruh hash DB tetap. Periksa resource pada APK final, bukan hanya file sumber atau build exit0. Status setup generik baru boleh dibersihkan sesudah semua inisialisasi sukses; jangan menghapus error Drive lain atau menandai OS permission/delivery sudah diuji.

67. Serialisasikan seluruh perintah Flutter dalam workspace, termasuk host test/analyze yang dapat menjalankan pub dan mengubah metadata plugin. Pada C24, host test bertumpang tindih dengan akhir build fixture yang gagal karena registrant merujuk IntegrationTestPlugin yang tidak ada pada classpath. Kegagalan sebelum install disimpan; jangan mengedit GeneratedPluginRegistrant manual atau menghapus plugin untuk meluluskan build. Ulang build serial dari sumber final dan bedakan hasilnya dari diagnosis mekanisme internal yang belum ditrace.

68. Containment path harus membandingkan parent dan child yang sama-sama canonical. Audit logo C24 gagal setelah semua3arsip terautentikasi karena hanya child di-resolve. Retest rootAliasChanged:true/containedInCanonicalRoot:true serta SHA logo cocok membuktikan alias Android pada kasus ini; tidak perlu memindahkan berkas produksi. Tetap periksa containment dan hash, jangan mengganti assertion dengan file-exists saja. Safety queue juga harus mencakup kalibrasi dan sale-linked jobs: bandingkan seluruh hash tabel terhadap snapshot sebelum swap, bukan jumlah empat sale jobs dianggap seluruh antrean.

69. Pembatalan SDK Google mempunyai enum canceled yang berbeda dari interrupted/configuration error. C25 mereproduksi canceled menjadi pesan izin/koneksi/PIN yang menyesatkan. Petakan canceled pada konteks pemilih akun menjadi Dibatalkan; jangan menyamakan semua error dengan cancel. Invalidasi kandidat sementara sebelum pemilihan ulang, sambil mempertahankan tujuan/consent yang sudah tersimpan. Uji keadaan disconnected dan existing account/autoOn, PIN gate, seluruh fingerprint DB, serta kontrol konfirmasi lama yang harus hilang. SDK mock/native bukan bukti consent/API Google nyata. Instruksi manual harus menyebut tombol/teks konkret; tiga baris jadwal bukan bukti akun terhubung atau tidak.

70. Inisialisasi SDK yang di-cache antar widget test sebaiknya dibuat melalui tester.runAsync, di luar fake clock per testcase. C25 first-case repro mapping valid; tiga failure lanjutan tertahan di helper/cleanup. Retest setelah perbaikan source/helper lulus, tetapi kontribusi tiap perubahan belum diisolasi; jangan mengklaim mekanisme internal semua failure tertrace. Pertahankan rawfailure, assertion bisnis/consent dan hit-testing. Focused5 adalah subset regresi43, bukan48kasus unik. Serialisasikan Flutter test/analyze/build agar registrant tidak bertabrakan.

71. Akun dalam OAuth Testing audience dan pemilih akun yang berhasil belum membuktikan Drive API aktif. D-MAN03 gagal generik, pemilik menemukan API belum Enabled, lalu D-MAN03R berhasil pada APK C25 yang sama sesudah aktivasi: pisahkan konfigurasi lingkungan dari perbaikan feedback C26. Tanpa respons HTTP lama jangan mengarang reason aktual. Pesan API-disabled hanya boleh diturunkan dari reason terstruktur yang dikenal, bukan substring pesan bebas; jangan menulis respons/identitas/token ke log. Aktivitas melihat-lihat/PIN selama jeda bukan baseline beku: buat interval pembandingan baru tanpa menghapus hasil lama.

72. Git yang baru tersedia tidak otomatis memberi diff historis sebelum baseline commit pertama. C26 source awal sudah ada di HEAD yang disediakan pengguna; pakai juga hash/evidence sebelum/sesudah, bukan menyimpulkan source tidak berubah dari git diff kosong. Artefak APK/backup perangkat perlu di-ignore sebelum masuk index. Ignore tidak menghapus file tracked/riwayat publik; pertahankan salinan APK lokal sampai closing restoration selesai dan pisahkan pembersihan repository dari penghapusan disk.

73. Tombol Salin recovery harus menyalin nilai canonical lengkap, bukan hasil seleksi visual pengguna: normalisasi whitespace/hyphen, validasi64hex dan gate PIN lagi sebelum aksi. Pisahkan kemampuan produksi dari flag input-visible fixture. Uji sink dengan nilai publik agar clipboard OS pengguna tidak dibaca/ditimpa; native build atau sink mock bukan bukti paste/preview OEM. Tandai clip sensitif tanpa mengklaim enkripsi atau auto-clear, jangan mencentang konfirmasi salinan/merotasi key dari aksi copy.

74. Hasil Salin/Tempel berhasil tidak membuktikan redaksi panel clipboard. C27 pengguna melaporkan panel kecil Android menampilkan kode meski source memakai flag resmi; pisahkan temuan tersebut dari input fixture yang sengaja visible. Reproduksi memakai nilai publik yang ditap eksplisit lewat handler produksi dan baca metadata ClipDescription saja di kelas fixture (tanpa Item/text/URI atau clipboard dump). Jangan menyimpulkan penyebab OEM, mengubah format kunci, menambah flag sistem tersembunyi, atau mengklaim fixed sebelum metadata/perilaku nyata diketahui. Pertahankan APK/data dan tutup interval dengan hash serta pemulihan exact APK.

75. Klarifikasi dapat membatalkan atribusi failure, bukan mengubah hasil itu menjadi PASS. C27 setelah probe3booleantrue, pengguna menjelaskan teks terlihat adalah64hex di halaman sesudah Reveal, bukan pengamatan panel OS yang dapat dipercaya. Pertahankan laporan awal dengan anotasi koreksi: redaksi UNVERIFIED, metadata native PASS, copy/paste manual PASS. Instruksi harus membedakan teks permanen halaman dari overlay sementara setelah tap; jangan meminta perbandingan sebelum menyalin yang tidak diperlukan. Jangan memperbaiki masking halaman yang memang diminta pengguna hanya demi dugaan preview OS.

76. Arsip yang dipertahankan dapat berasal dari checkpoint draft berbeda. Audit restore Drive pertama gagal karena3arsip lama dibandingkan dengan C27; jangan membuang tabel draft atau mengubah data aplikasi. Tetapkan asal lewat set digest/katalog historis, bandingkan semua23tabel ke checkpoint yang tepat, dan log hanya role/nama tabel/boolean. Retest membuktikan arsip lama hanya beda dua tabel draft terhadap C27 dan cocok historis; newest safety/upload cocok C27. Bedakan snapshot upload running dari safety sukses serta live run yang dibersihkan. Tanpa baseline baru tepat sebelum human restore jangan mengklaim seluruh metadata safety identik dengan checkpoint lama.

77. Mutasi backend dan job registration bukan bukti projection route sudah diperbarui. C28 host persisted target21 namun overview null; muat ulang melalui service, jangan menjadwalkan ulang/ubah zona demi label. Pertahankan manual D-MAN14 PASS sebagai bukti terpisah. Helper perlu scrollable form ber-key karena notice sukses menambahkan scrollable lebih awal; StateError/lazy0 bukan failure produk baru. Uji ON/registration dan OFF/cancel/target-clear, seluruh tabel lain sama, tanpa Google/job OS pada widgettest.

78. Job terjadwal/ready belum membuktikan worker mulai atau OAuth headless berhasil. Simpan baseline baru, PID setup keluar normal dan PID worker berbeda. Bila perlu pemicu shell, cocokkan nonce ke job ID hanya package uji dan gunakan run -s dengan syarat aktif; laporkan controlled trigger, bukan natural21/reboot/Doze. Delapan upload nyata/retensi7 tidak membuktikan origin lain aman bila baseline scope lain0. Log SDK dihitung tanpa menyimpan payload akun. Parameter package pada dumpsys dapat tetap memuat statistik global; saring di memori/retensi hanya blok sendiri. Context manager sqlite Python tidak menutup koneksi; close eksplisit sebelum menghapus salinan scratch Windows, bukan menyentuh DB perangkat.

79. Konfirmasi akun baru tidak otomatis menginvalidasi route lama. C29 dua repro host menunjukkan remote A di bawah tujuan B dan cursor tersisa sesudah disconnect. Bersihkan page/cursor hanya sesudah operasi akun berhasil, muat ulang projection target sesudah scheduler refresh, dan pertahankan consent serta seluruh tabel lain. Mock service/HTTP/SDK tidak membuktikan akun Google B nyata; serahkan build terverifikasi dan uji akun manusia terpisah. Salah path file retry pada full regression bukan bug aplikasi: simpan47PASS+1loadingFAIL dan ulang enam file benar, hitung50kasus final tanpa menjumlah retry/subset.

80. Delapan status sukses lokal dan tujuh arsip cloud adalah himpunan berbeda. D-MAN16 B kosong/8status bukan bukti kebocoran akun: telusuri history SQL vs API, beri heading/konteks tujuan, jangan hapus/filter sejarah agar angka sama. Pesan kosong hanya sesudah respons list sukses dan berlaku halaman. Uji label id/en literal, akun saat ini/lain/tidak tercatat, semua fingerprint tetap. Audit B memakai baseline baru sesudah PIN publik dengan hanya metadata credential/audit berubah; B0/A-ID unavailable/Off guard bukan bukti readback A serentak atau cancel job OS. Jangan mencetak payload metadata ketika negative assertion gagal; assert boolean dan kode error terbatas.

81. HTTP401 coverage does not prove silent Google SDK coverage. Official SDK null means interaction required when prompts are disabled. A StateError with the right text still misses typed UI/scheduler mapping. Reproduce the actual SDK boundary, map only a specific payload-free exception, preserve unknown configuration failures, assert no interactive calls/HTTP and no false success or repeated same-day attempt. Test before stopped at UI; do not claim scheduler before evidence that never ran. Host fixtures are not real revoked-token proof, and editing source does not update the C30 APK handed to the human.

82. Suite host yang dibagikan ke native harus memenuhi kontrak nama/path adapter SQLCipher. C31 memakai fixture.db sehingga guard fixturePathRequired menolak sebelum open; perbaiki nama disposable ke m5_regression_nonce.db, jangan melonggarkan adapter. Simpan3PASS/1FAIL awal beserta bukti ordinary hash/exact APK restoration; ulang host focused dan native. Fullhost sebelum koreksi nama tetap bukti source produksi yang sama, tetapi jelaskan perubahan helper/focused subset dan analyzer final agar tidak menjumlah retest sebagai kasus baru.

83. Status error sebelum pembuatan backup_runs tetap perlu projection dari backup_schedule setelah route dimuat ulang. Jangan mengandalkan pesan foreground atau mengatribusikan error historis kepada akun baru. Pisahkan bug rendering dari finder lazy: pump/scroll ke anchor yang sudah ada, reproduksi omission dengan helper final, lalu pulihkan source sendiri byte-identik. Jeda/pemilih akun batal bukan baseline beku; tutup dengan baseline sesudah PIN, seluruh hash selama inspeksi, autentikasi arsip dan pemeriksaan work milik fixture saja.


84. USB tersambung ke PC membuktikan jalur berbeda dari Android OTG. Catat
SetupAPI instance, VID/PID, kelas dan driver lalu satu pengiriman publik terarah;
bytes accepted tidak membuktikan kertas. Default probe read-only, one-shot marker
sebelum write, timeout ambigu tanpa retry; jangan memasang driver/queue atau
mengganti perangkat secara otomatis. Pengguna mengonfirmasi kertas terpisah.
Bergantian kabel menjelaskan Poco hilang ADB, bukan otomatis gangguan debugging.

85. Widget FakeAsync tidak boleh menyisakan database tail dari event saat cleanup
real IO berjalan. setUp/tearDown real-async, scoped callbacks dan pump frame yang
benar mengatasi helper timeout/reentrant dan stale visibility finder. Jangan
menaikkan timeout atau melemahkan authorizer. Valid RAM grant juga harus diperiksa
terhadap persisted credential epoch di lease DB; rotasi PIN service lain membatalkan
protected reads/writes meskipun UI belum menerima notifikasi proses lain.

86. Fixture Keystore harus konsisten di seluruh dependency dan PID. Restore-fault
Realme key_missing mendahului fault yang diminta karena EncryptedDatabase memakai
platform default sedangkan BackupService namespaced. Suntikkan platform yang sama,
assert faultReached dan ulang keempat fase. Mock USB juga harus dilepas sebelum
DB terenkripsi kedua dibuka. Jangan melonggarkan key guard atau menandai fault
teruji dari exception yang ternyata terjadi lebih awal.

87. Panggilan privacy window bukan permintaan Bluetooth. Helper native memasukkan
protectedScreen ke raw calls sehingga empty/sequence assertion salah; tangani
void lifecycle dan filter hanya operasi itu pada assertion printer, lalu baca
FLAG_SECURE native terpisah. Retest terfokus bukan full final run. Cancel notifikasi
mengirim perintah OS; baca metadata sampai absent dengan batas singkat, tanpa
cancel ulang. Immediate-read fail/retest7ms absent bukan trace penyebab internal OS.

88. Android TV API30 menaruh mCurrentFocus di dumpsys window displays; windows-only
dump tidak cukup untuk watcher izin. UIAutomator exit137 dan screenshot hitam tidak
membuktikan dialog hilang atau app crash. Dialog izin sendiri dapat diverifikasi
melalui Activity view hierarchy dan posisi tombol positif resource button1 plus
offset window; jangan menebak koordinat atau menekan checkbox/default. Catat grant
UID sesuai package. Readiness probe harus menggambar frame dan membaca fokus
native; guard aplikasi tidak dilemahkan. Keberhasilan native root USBFS adalah
bukti berbeda dari adapter Android normal dan paper tetap perlu manusia.

89. Saat pengguna mengambil perangkat pribadi, hentikan antrean baru dan catat
interval yang belum ditutup. Realme worker nonce1792404362140 sempat scheduled,
kemudian ADB hilang: hash sebelum bukan bukti endpoint preservation, setup marker
bukan worker PASS, dan finally yang gagal terhubung bukan cleanup sukses. Saat
tersedia lagi audit nonce lama sebelum setup baru, pertahankan namespace root
recovery/retry serta hanya retire task sendiri. Jangan meminta reboot untuk
kegagalan helper atau perangkat yang sengaja tidak tersedia.

90. Widget FakeAsync yang membuka DB/IO nyata perlu mount dan drain tail melalui
real-async yang tepat. Jangan meninggalkan save/load tail saat tearDown menutup
DB, atau menganggap timeout helper sebagai kegagalan domain. Uji clipboard
harus mengarah ke keyed form Scrollable, memastikan tombol hitTestable; sticky
status dapat menjadi firstScrollable dan membuat tap di luar layar.

91. Query ekspor baru harus memakai nama kolom skema aktual (base_unit_label),
bukan label domain yang diasumsikan. Buktikan snapshot penuh/periode/filter,
reversal dan presisi melalui pembaca CSV/XLSX independen; file dibuat bukan
bukti nilainya benar. Money64bit/identifier sebagai text menghindari pembulatan
Excel; CSV tetap perlu import kolom sebagai text karena tidak mempunyai tipe.

92. SQLCipher cipher_page_size dapat dikembalikan TEXT oleh driver Android.
Parser strict integer/power-of-two diperlukan, bukan cast int atau parse double.
Metode tryAcquire yang dikenal dapat sah mengembalikan null untuk lease sibuk;
jangan memetakannya ke MethodNotImplemented/MissingPlugin. Uji juga pelepasan
lease dan retry berikutnya, bukan hanya jalur sukses pertama.

93. VACUUM pada WAL dapat mengecilkan page_count tanpa langsung mengecilkan
mainfile saat koneksi masih terbuka. Repro M5.1: status634880bytes, berkas17444864.
Checkpoint/TRUNCATE sebelum/sesudah dan File.length sebelum close membuktikan
reklamasi fisik. busy_timeout0 sementara mencegah menunggu reader eksternal,
timeout/journal mode harus dipertahankan. Fixture reader memakai BEGIN DEFERRED;
sqflite transaction(exclusive:false) masih dapat mengambil reservasi writer dan
menghasilkan kegagalan setup, bukan bug checkpoint. Tidak menghapus WAL manual.

94. Tombol Batal pada write SAF harus mencapai token/stream native, bukan hanya
flag snapshot. Repro UI cancelCalls0→fixed; hasil setelah cancel tidak boleh
menjadi ekspor terverifikasi. Pilih tujuan dan tulis data laporan terproteksi
dipisah agar kembali dari pemilih sistem tidak melewati PIN/epoch. Digest
readback dan timeout tetap diperlukan; provider/keyboard OEM nyata memerlukan
bukti tersendiri.

95. Pisahkan seluruh pekerjaan maintenance opsional, termasuk menulis kandidat,
dari hasil backup yang sudah diautentikasi dan terindeks. Fault trigger SQLite
pada UPDATE space_maintenance mereproduksi backup valid yang keliru dilaporkan
gagal. Catch hanya tahap maintenance sesudah artifact/index selesai; jangan
menelan kegagalan pembuatan/validasi/index backup. Hindari retry upload hanya
karena metadata maintenance gagal, dan autentikasi kembali arsip pada retest.

96. Poco dan printer memakai kabel USB bergantian. Catatan ini harus dibaca
sebelum menafsirkan Poco hilang ADB sebagai gangguan atau meminta debug ulang.
Urutan yang diminta pengguna: cetak DV→verifikasi kertas→pindah kabel Poco→audit
endpoint/handoff. Tidak meminta kedua perangkat tersambung sekaligus. Hash awal
yang belum ditutup karena kabel dipindah tetap unverified sampai endpoint ada.

97. Probe printer harus mengikuti kontrak transport produksi, bukan melewati
antrean lalu mengirim seluruh raster sebagai satu chunk. UsbPrinterIo membatasi
4096bytes dan menolak usb_invalid_chunk sebelum Link.transfer; PrintQueueService
sudah memotong4096. Probe awal gagal karena helper, bukan batas yang perlu
dilonggarkan. Pertahankan marker percobaan lama, buktikan pre-transfer rejection,
lalu gunakan marker revisi untuk satu dokumen berpotongan dalam satu output
lease. Hitung attempted writes/accepted bytes terpisah dari kertas; hentikan
tanpa retry pada error setelah transfer yang ambigu.

98. Koreksi manusia mengalahkan dugaan posisi footer. Pengguna mula-mula menduga
footer di dalam printer, lalu setelah3LF menyebut sebelumnya belum tercetak.
Catat footer kini terlihat, tanpa menyimpulkan hidden-versus-buffering dari byte
accepted. Default6 dapat diuji, saved calibration tetap. Log bernama final juga
bisa stale: periksa timestamp/run/source, simpan failure lama, dan jangan klaim
analyze/build sudah dijalankan jika pipeline berhenti lebih awal di formatter.
Saat pindah chat simpan source/hasil/batas/marker/perintah benar dalam repository.

99. Audit tertunda tidak boleh ditutup dengan asumsi baseline beku. Resume M5.1:
390/391hash cocok, hanya ordinary DB berubah; pengguna mengonfirmasi sempat
memakai dummy. Simpan late-after terpisah dan hasil BLOCKED lama, lalu gunakan
baseline baru (392/392cocok) untuk interval native selanjutnya. Izin menghapus
dummy bukan kewajiban reset. Handoff in-place memakai signature/version/hash
APK aktual, closed snapshot/key sebelum install, lalu semantik kasir dan clean
reopen yang menjalankan bootstrap integrity sesudah migrasi. Jangan menuntut
DB byte-identik pascamigrasi, mengklaim readback SQL yang tidak dilakukan,
akses PIN pribadi dari startup kasir, atau menyamakan snapshot Keystore lokal
dengan arsip portable. Paper default6 tetap perlu bukti fisik meski host/native
fake6LF lulus.

100. Demo bernama lain memerlukan sandbox/applicationId sendiri, bukan sekadar
label. Skybee memakai entrypoint+flag berpasangan, native activity khusus yang
memverifikasi package/debuggable sebelum DB dibuka, dan seed lewat service pada
DB kosong. Marker complete tidak memvalidasi ulang jumlah barang saat startup
agar perubahan uji pengguna tidak ditimpa. Marker parsial tidak auto-reset.
Bedakan setup aplikasi debug dari integration tests; safe runner integration
tetap wajib. Simpan stdout/stderr installer gagal, periksa package dan hash APK
sebelum resume; jangan mengarang sebab exit1 atau replay seed. Hash package lama
ditutup pada kedua interval. Pengguna yang memilih uji mandiri tanpa laporan
tidak diberi pekerjaan menunggu atau automation follow-up.

101. Injeksi `WidgetTester.enterText` pada integration_test dapat bersaing dengan
IME asli. DV M5.2: sesudah dialog, hanya field nama berbeda dari nilai yang
diinjeksi; dirty guard benar menolak keluar. Dokumentasi TestTextInput lokal
memperingatkan kondisi ini. Daftarkan keyboard tes untuk suite injeksi deterministik,
pertahankan assertion nilai/dirty/Back, dan catat OEM keyboard sebagai scope
terpisah. Native final24PASS membuktikan perbaikan harness, bukan klaim bug IME
produksi sudah direproduksi/diperbaiki.

102. `pumpAndSettle` tidak menggantikan penantian IO database nyata. Indikator
loading yang menunggu IO dapat menghabiskan waktu virtual, sedangkan pump0ms
tidak menyelesaikan animasi route. Helper bounded memakai runAsync untuk IO dan
frame16ms untuk transisi; tunggu Provider daftar yang benar-benar selesai reload,
bukan nama pada route lama yang masih keluar. Finder `.first` melempar saat belum
ada elemen, sehingga uji readiness pada finder asal sebelum mengambil first.
Regresi form publik mempertahankan saldo8500 dan assert stay/discard/root.

103. Windows1224 dapat menolak truncate formatter pada berkas yang dipetakan.
Jangan menghapus berkas atau menyatakan format sukses dari tulisan “Formatted”.
Gunakan output format non-writing lalu patch, pertahankan Unicode melalui JSON
ASCII-escaped saat melewati shell/codepage, dan ulangi `--output=none
--set-exit-if-changed`. M5.2 receivables akhirnya0changed; source tidak diganti
dengan keluaran shell yang sudah merusak karakter.

104. Audit lokalisasi lama juga perlu diverifikasi terhadap baseline aktual:
HEAD sudah245requirement unik, bukan konstanta244 yang tertinggal di script.
Tidak menghapus requirement agar count cocok. Literal parser tidak boleh
menangkap potongan interpolasi status maintenance sebagai kunci statis.
Deskripsi144pesan dilengkapi dan tiga kunci UI/error yang benar-benar hilang
ditambah beserta mapping. Gen-l10n/format/audit/analyze diulang; jangan menyebut
build sudah berjalan jika pipeline berhenti lebih dulu pada audit.

105. Bedakan file dikeluarkan index dari file yang memang belum pernah tracked.
Manifest M5.2 mencakup275artefak lokal, tetapi274deletion index+1dump baru yang
di-ignore. Verifikasi `git ls-tree HEAD` dan diff index, bukan menyimpulkan
force-remove sukses berarti file tadinya tracked. Hash seluruh salinan lokal
tetap diperiksa; cleanup normal tidak menghapus history atau file pengguna.

106. Preflight upgrade harus memegang lease lintas engine sampai proof selesai.
Melepas lease untuk menulis prepared marker memberi periodic worker kesempatan
migrasi dan menambah penghitung alert sebelum verifikasi foreground. Pada
Skybee, snapshot asli cocok 43 tabel; hanya alert_generation/evaluation berubah.
Pemulihan tidak mengecualikan seluruh tabel: verifikasi snapshot terhadap proof,
semua rowset/kolom lain dan monotonisitas dua penghitung, lalu catat scope
sebenarnya. Worker debug menunggu seed/proof lengkap sebelum membuka DB.

107. ADB stdin biner pada Windows dapat terpotong pada Ctrl-Z. Untuk ciphertext
snapshot tambahan di cache sendiri, gunakan encoding ASCII lalu decode dan
verifikasi SHA256 di perangkat; jangan menulis DB utama. Diagnosis VM read-only
memerlukan compiler attach, tanpa reload/restart; URI autentikasi debugger dan
log tetap privat. Bandingkan hash berkas bisnis/key sebelum dan sesudah diagnosis.

108. HyperOS dapat mengizinkan ADB dan read-only hierarchy tetapi menolak input
INJECT_EVENTS. Catat batasnya; jangan mengubah OS untuk membuat smoke lulus.
Own debug widget callbacks melalui DDS WebSocket dapat memeriksa navigasi,
namun bukan bukti sentuhan fisik. HTTP DDS hanya proxy ke VM dan dapat melewati
compiler ekspresi Flutter. Biometric unlock yang dilakukan pengguna ketika
smoke berjalan bukan bypass PIN: konfirmasi konteks pengguna, uji Kunci/redaksi
dan route PIN-only sementara tanpa menghapus binding. Pertahankan failure raw,
buat completion terpisah, detach debugger dan verifikasi kembali key/biometrik/
seed/package lain serta startup tanpa cache salinan audit.

109. Row terminal WorkManager dapat dipangkas setelah jeda beberapa hari dan
inisialisasi ulang. Simpan metadata exact unique task sebelum update beserta
nonce/workId/state/attempt dan hash marker setup/result. Reader tidak boleh
menganggap null sebagai sukses tanpa bukti tersebut atau menjalankan ulang
setup hanya untuk menutup checkpoint lama. Realme19→23Oktober dibuktikan
succeeded sebelum update, lalu reader/cleanup2PASS dengan fakta lama terjaga.

110. Pembanding migrasi SELECT* tidak cocok untuk skema aditif bila expected
berasal dari skema lama. Tangkap seluruh nama kolom sebelum migrasi, bandingkan
proyeksi kolom tersebut, lalu periksa default kolom baru secara eksplisit.
Jangan menghapus field baru atau mengurangi fakta lama agar test menjadi hijau.
Probe release pada fixture retained harus mengembalikan exact APK debug dengan
versi/signature sama memakai install-r, tanpa opsi downgrade atau uninstall.

111. Ketersediaan perangkat untuk verifikasi bukan instruksi mengulang suite.
Sesudah perbaikan dari Realme, jalankan hanya kasus yang terdampak di DV/Poco.
Koreksi pengguna24Oktober: DV terlanjur60kasus, Poco akhirnya hanya satu kasus
migrasi. Catat scope yang terlalu luas secara jujur dan jangan meneruskannya.

112. Force-stop membuat baseline tertutup, tetapi worker periodik lama dapat
resume saat app integration dibuka lagi. DV60nativePASS, satu hash root DB
fixture berubah dekat completion periodic alert. Tanpa before-image jangan
klaim seluruh row terjaga atau mengecualikan root DB agar audit lolos. Native
PASS dan isolation PASS adalah bukti berbeda; wrapper harus menandai gagal
hash sebagai FAILED_OR_BLOCKED. Baseline baru/retest1PASS tidak menghapus
failure interval awal. Preflight Poco memeriksa WorkManager0pending sebelum
kasus terarah. Dahulukan query metadata on-device; salinan sandbox luas yang
ditolak auto-review tidak boleh dijalankan. Izin pengguna untuk WorkManager
saja bukan izin menyalin DB bisnis/key/prefs, dan rawcopy sementara dihapus.


113. Nama fixture native wajib cocok whitelist EncryptedFixtureFactory sebelum
menganggap suite FFI siap Android. Prefix m5_regression_setup_* lolos FFI tetapi
native menolak sebelum DB dibuka; gunakan m5_regression_<timestamp>_<serial> dan
jangan melemahkan guard. DV1PASS4FAIL awal tetap dicatat dan audit finally tetap
harus ditutup. Native PASS dan file preservation adalah bukti berbeda.

114. Callback SQL yang selesai saat tester.pump native masih guarded harus
memakai expectSync untuk assertion data non-widget, seperti petunjuk SDK lokal.
Helper penunggu then<void> harus menyatakan tipe; arrow done=true menginfer
Future<bool>, sehingga onError void melempar ArgumentError dan menutupi kegagalan
awal. Tetap pump real IO secara bounded agar antrean fake-zone bisa selesai.
WidgetTester.pageBack mencari tooltip English Back pada SDK ini, sehingga UI ID
memerlukan tap BackButton aktual. Jangan melonggarkan matcher agar harness hijau.

115. Benchmark pencarian M5.3 harus mencakup pembentukan dirty index dan DTO publik,
bukan query ranking saja. Batch produk100/alias250/write250 dan pembacaan DTO per
halaman menurunkan cold DV1000produk dari101,619detik menjadi1,959detik dan warm
dari~1,2detik menjadi~0,3detik pada prosedur native debug yang sama. Pengguna
menyebut kemungkinan live stream CCTV bersamaan; beban itu tidak diisolasi.
Jangan menyimpulkan arsitektur/umur perangkat sebagai penyebab tunggal atau
mengubah aplikasi stream. Klaim hasil tetap terbatas pada workload yang diukur.

116. Ketika widgettest mengubah lebar/textscale/insets, pump layout dan ungkap
field lazy pada route aktif sebelum showKeyboard/enterText. Client dari subtree
sebelum resize dapat gagal mengirim query pada native. Assert dispatch dan teks
setelah roundtrip wide/narrow; controller panel yang dibuatulang harus mengambil
query dari pemilik flow agar teks tidak lenyap. Reveal programmatic bukan bukti
sentuhan fisik. Cocokkan seluruh kolom PK nyata sebelum menyusun ON CONFLICT;
cashier_search_terms memakai product_id/term/priority, bukan hanya dua kolom.

117. Fixture SQL dalam testWidgets harus dijalankan melalui helper yang memompa
I/O, termasuk helper pembuka sesi. Menunggu Future langsung di fake zone dapat
membuat test diam sebelum timeout helper aktif. Tunggu field/tombol enabled,
bukan hanya route sudah ada. Assertion nominal memakai nilai kanonis; formatter
locale boleh mengelompokkan 20000 menjadi20,000. Jangan melonggarkan nilai uang.

118. Editor bersama yang dipanggil dari alur pemilik memerlukan privacy gate
pada route editornya sendiri. Gate pada route induk tidak menutupi route di atas.
Pertahankan controller melalui Offstage, registry dirty membaca kondisi terkini,
dan selesai Save dengan menghapus hanya route miliknya agar callback tertunda
bukan malah menutup opaque lock. Native D memeriksa kedua lifecycle tersebut.

119. Sebelum memulai Flutter FFI invocation baru, tunggu exit proses sebelumnya.
Retest host D sempat beradu sqlite3.dll saat invocation awal masih aktif; tidak
menandakan izin folder rusak. Laporan lama juga perlu fixture profil baru valid:
phone sintetis unik diperbarui tanpa menurunkan aturan member atau data legacy.

120. Pastikan decoder tidak mengubah identitas kode sebelum exact lookup. ZXing
core3.4.1 mengubah EAN13 berawalan0 menjadi UPC-A bila keduanya diminta. Hints
menjaga13digit; pilihan12digit ditampilkan eksplisit. Fixture image native perlu
menguji kedua format, bukan hanya Code128. API camera.any/external bukan bukti
kamera terpasang: DV sourcekamera melaporkan0 walau memiliki featureexternal.

121. Setelah ensureVisible, autofocus/resize dapat menggeser list dan meng-evict
input pada frame berikutnya. Helper perlu memastikan target masih hit-testable
sesudah pump secara bounded, juga sebelum tiap enterText. Dua search UI gagal
pada penambahan tombol kamera; assertion ranking/teks tetap, retest2PASS. Jangan
mengubah backend data untuk menyelesaikan masalah text-client pengujian.

122. Notifikasi controller dari MoneyField.didChangeDependencies dapat menandai
ListenableBuilder dirty-form di atasnya saat build. Uji pergantian locale harus
memakai form aktual, bukan hanya field sendiri. Tunda translasi teks+codec ke
post-frame dengan revision/controller proof, pertahankan codec lama hingga
translasi atomik dan composing selesai; jangan membuang pemeriksaan dirty.

123. Helper seedSale hanya membuat header, bukan item. Pemeriksaan migrasi dan
pemalsuan snapshot harus menanam item yang nyata di fixture baru. Regresi M52
pelunasan harus memiliki member valid dan melewati deklarasi sumber D24 sebelum
dialog final; jangan melemahkan aturan member atau menghapus stale-balance test.

124. Daftar lazy pada320px/text2x dapat belum membangun baris ketika query sudah
selesai. Tunggu pemilik paging tidak busy, periksa error/data, lalu reveal secara
bounded. Jangan menunggu teks di luar viewport sebelum menggulir. Nama label
field harus dibaca dari widget aktual; gudang memakai searchProductNamePrefix,
bukan searchNamePrefix master. Fixture SQL harus membawa created_at dan pasangan
cost/reference yang valid; jangan menurunkan invariant agar fixture lolos.

125. PageStorageKey ExpansionTile dapat diwarisi scrollable kolom teks di
dalamnya: bool status panel lalu terbaca sebagai double posisi scroll. Simpan
disclosure pada state form ketika lazy row dibuang. Dialog teks besar memerlukan
AlertDialog.scrollable agar title+content dapat bergulir; hanya membungkus content
belum menjamin title/actions muat. Kasus grosir99/threshold100 mempertahankan
draft saat Review dan menjadi bersih lagi ketika kembali100, ID/EN320px/text2x.

126. Field pertama invalid tidak menerima focus ketika Save masih membuatnya
disabled. Pertahankan guard busy untuk submit ganda, bangun field error dalam
keadaan enabled, tunggu endOfFrame lalu reveal/focus. Pada test gratis0, dialog
konfirmasi menutupi Save: jangan menganggap tombol route bawah hit-testable.
Cancel/confirm modal aktual, dan uji rapid tap sebelum modal pada kasus terpisah.
Partial decimal/composing tetap input pengguna ketika basis harga berubah;
simpan basis asal, jangan menghapus atau melabel ulang angka yang belum selesai.

127. Waktu receipt yang sama tidak dapat diurutkan secara kronologis memakai
UUID acak. Untuk latest purchase per produk, gunakan urutan mutasi stok yang
monoton dan provenance item langsung; beberapa baris/batch produk dalam satu
receipt tidak boleh digabung lewat product_id saja. Legacy ambigu harus gagal
tertutup, bukan memilih harga known lama ketika latest sebenarnya unknown.

128. AlertDialog.scrollable hanya menggulir title/content, bukan action bar.
Action berbahasaID yang panjang masih overflow12px pada320px/text2x/keyboard;
uji terpisah memastikan layar PIN sendiri bersih. Letakkan action bersama
penjelasan dalam area gulir untuk peringatan dirty Back tersebut. Daftar dengan
header tetap dan subtitle panjang juga dapat menyisakan viewport terlalu kecil;
gunakan satu area gulir dan status ringkas. Dalam helper UI, tunggu state/aksi
enabled, jangan child lazy sebelum reveal atau indikator di luar viewport.
Scroll panjang ProductForm membutuhkan batas langkah yang memadai dan pemilik
vertikal yang benar; bandingkan label aktual sesudah policy IO selesai.

129. Checkout menaikkan stock_revision tanpa menaikkan revisi master. Draft yang
menjanjikan review setelah stok berubah harus menangkap keduanya. Baseline lama
yang belum pernah disimpan tetapNULL saat migrasi dan wajibReview, bukan diisi
stok saat migrasi. Receipt28 menguji sale nyata, retry dan kolom lama8tabel.
Untuk harga latest legacy ambigu, jangan keluarkan kandidat ambigu dari urutan:
itu malah mempromosikan harga known lama. Pertahankan sumber terbaru dengan
unknown/itempackNULL; directlink baru tetaptepat dan hint tidakmenulis history.

130. Pada draft opname, jangan mengisi NULL dengan saldo sistem atau0. Capture
seluruh batch secara chunked tanpa cap total yang memotong fisik; count/Undo
memakai BigInt sebelum SQL SUM. Penambahan fisik tidak boleh menaikkan fakta
received_quantity pembelian lama: buat batch adjustment terpisah, pertahankan
expiry nyata termasuk lampau dan gunakan moving-average pool produk. Total
manual pool awal0 harus terikat count, bukan pembulatan harga perpack/pcs.

131. Finder `.first.evaluate()` melempar bila parent lazy hilang selama menunggu.
Periksa finder dasar sebelum `.first`, reveal ulang dan verifikasi tombol aktif
di tiap iterasi bounded. Indikator busy yang tidak dibangun di luar viewport
bukan bukti writer selesai. Assertion NULL vs0 tetap harus memeriksa DTO/DB nyata.

132. Actualreceipt di tengah pengujian opname menambah batch. Sesudah recount,
scan produk harus meminta pilihan batch, bukan melanjutkan asumsi satu target.
Pilih tombol berbasis observationId; `.last` pada child lazy hanya memilih yang
kebetulan sudah dibangun. Pesan konflik panjang jangan menjadi subtitle kartu
yang seluruh pusat targetnya keluar viewport320px/text2: gunakan caption ringkas
dan penjelasan lengkap pada area halaman. Helper reveal bounded boleh kembali
ke awal ketika reload mengubah tinggi list dan target ter-evict di ujung bawah.

133. Suite widget yang mengklaim input sintetis perlu mendaftarkan
testTextInput secara konsisten pada setiap test, seperti suite gudang lain.
Terms Poco awal5PASS1ENoverflow148px di akhir; registrasi input sintetis dan
assertion perlayar kemudian UI2Poco/DV6PASS tanpa perubahan runtime aplikasi.
Pisahkan bukti harness ini dari klaim keyboard OEM/touch fisik, dan pertahankan
log/source awal serta hash preservation tiap interval, bukan menimpa kegagalan.

134. Clock konstan menyembunyikan bug timestamp per dokumen. Producer retur32
membaca waktu beberapa kali walau trigger mengharuskan draft/header/source sama.
Reproduksi source32 dengan clock +7ms setiap read gagal invalid_supplier_return_draft;
producer baru mengambil satu timestamp per posting/undo dan meneruskannya ke
semua fakta terkait. Uji seluruh siklus dengan clock bergerak, bukan hanya now
statis; jangan melemahkan trigger/validator agar lolos.

135. Readiness widget dapat sudah berubah pada pump sesudah predicate pertama.
Tunggu dan periksa ulang setelah pump stabil; fokuskan ulang input sintetis
sesudah busy menonaktifkan field dan lazy scroll melepas klien teks. Kredit UI
awal gagal isian alasan kosong atau Back tertahan, lalu ID/EN2PASS21s dengan
assertion saldo dan reversal yang sama. Catat batas harness, jangan menyatakan
bukti keyboard OEM/touch fisik. Domain/cash invariant tidak diubah untuk tes.
136. Jangan memakai semua commit sebagai pemicu efek samping baru. Edit cart
juga commit, sehingga subscription umum melakukan scan ledger supplier walau
faktanya tidak berubah. Gunakan event scoped setelah commit sukses, gabungkan
inventory/settings yang relevan dan resume/startup; rollback tidak emit. Uji
runtime nyata membandingkan generation cache sesudah banyak edit cart dan
sesudah simpan kunjungan. Ini bukti trigger, bukan benchmark ARM32/CCTV.

137. Probe native mempunyai namespace ID sendiri. Metadata notifikasi fixture
hanya menerima1777000000..1777999999. Poco permissionSKIP dapat menyembunyikan
ID probe yang salah; review memperbaiki dua literal fixture, tanpa melebarkan
API produksi. Source652 lama/newfixture/runtimeidentical dicatat terpisah, DV45
kemudian PASS termasuk privateOSmetadata. SKIP tidak dianggap notifikasi tampil.

138. Produk baru tanpa penerimaan memakai revision0. Fixture stok awal positif
dapat menaikkannya dan menyembunyikan validasi snapshot yang salah. Label menerima
revision>=0 sesuai schema produk; uji stok0 nyata sebelum pengujian UI. Biaya0
tetap membutuhkan konfirmasi gratis pada writer asli, bukan mengubah aturan
bisnis agar fixture migrasi lulus.

139. UUID TEXT tersimpan harus dipertahankan case/hyphen persis untuk lookup.
Uppercase/canonicalize dapat membuat label lama tidak menemukan primary key.
Teks UUID yang mengandalkan word-wrap hyphen dapat menjadi3baris pada identitas
tertentu; dua potongan20karakter menampilkan seluruh40karakter. Modul QR integer
dan quiet zone tidak dikecilkan demi teks. Batas teks label diterapkan ke snapshot,
bukan menulis ulang nama/SKU master yang panjang.

140. Error atau preview baru dapat menggeser child tombol/gambar keluar cache
ListView. Caption preview bukan jaminan RawImage sudah dibangun di viewport.
DV awal UIID menunggu90s meski caption muncul, sedangkan UIEN lulus. Helper
bounded harus reveal gambar dan memberi kesempatan IO, lalu memeriksa hasil
nyata. Host reviewIDEN2PASS21s; native review dicatat terpisah pada laporanF1.
Ini masalah observasi UI, bukan bukti penyebab ARM32/CCTV atau kegagalan QR fisik.

141. Inset satu sisi pada area yang seluruh isinya centered hanya menggeser
pusat setengah inset. Probe3mm menuntut24dots tetapi mendapat12. Uji tambahan
harus menentukan perpindahan dari kontrak8dots/mm dan membandingkan seluruh
RGBA/wire, bukan memakai qrBounds produksi sebagai satu-satunya oracle.
Renderer memakai inset area dua kali offset agar pusat bergeser tepat; template
terlalu sempit tetap ditolak. Ukuran nominal bukan bukti kalibrasi kertas.

142. Static Future FIFO desktop tidak boleh tertinggal pada FakeAsync zone
widgettest sebelumnya. UI setup cetak sintetis memakai lease milik fixture;
uji domain/native tetap memakai output gate produksi. Menjalankan seluruh DB
callback dengan runAsync malah dapat menunggu callback UI tanpa pump. Bedakan
isolasi harness dari perubahan penguncian produksi; jangan melemahkan gate.

143. Parent route offstage hilang dari finder default saat layar PIN di atasnya.
Itu bukan bukti autentikasi atau persetujuan sudah selesai. Tunggu layar PIN
dan route pengecualian benar-benar tutup serta receipt kembali, lalu periksa
resolution SQL. F2 ID/EN membuktikan owner grant kembali terkunci dan hanya satu
exception tercatat; laporan fisik tetap berdasarkan batas bukti yang nyata.

144. Expression index bisa menghilangkan temp sort tetapi row-value cursor
masih SCAN seluruh prefix lama. F3 membandingkan EXPLAIN actual service query:
equality group + ID range, lalu range group berikutnya, menghasilkan SEARCH
tanpa temp sort. Isi maksimal100 source rows; dua query hanya pada batas group.
Uji group besar lintas100 dan24 kategori lintas UI20 untuk menangkap duplikasi/
kehilangan akibat cursor. Jangan mengklaim ini benchmark ARM32/CCTV terisolasi.

145. PIN verification menulis DB saat akses masih terkunci. Listener semua commit
yang memanggil requireAccess saat itu dapat lock lagi dan menggagalkan unlock
yang benar. Report route hanya refresh ketika Pemilik unlocked dan route aktif,
serta refresh kembali sesudah child route. Batalkan pembacaan usang pada batas
halaman; jangan membuat cart/child route terus memicu scan summary tersembunyi.
Test kunci/unlock route nyata diperlukan selain service-role denial.

146. ARB dinamis tetap mengikuti kontrak camelCase + description berpasangan.
Field ekspor snake_case dipetakan lewat helper semantic key, bukan mengubah
auditor. Rename switch yang sudah diformat perlu menangani branch multiline.
Readiness UI harus mengungkap child lazy dan memberi IO nyata; pumpAndSettle
dengan indikator DB yang berputar bisa timeout tanpa menyelesaikan IO. F3 final
host18 lulus termasuk ID/EN320/text2 dan regresi ekspor.

147. Pending upload snapshot tertinggal setelah crash harus diproteksi retensi
sampai operasi selesai. Baca path set sekali per pass, bukan SQL per arsip.
148. Gagal mencatat status maintenance tidak boleh membalikkan verified upload
sukses atau memicu upload ulang; uji HTTP503 dan trigger fixture status-write.
149. Callback tombol activate bertabrakan dengan State.activate; rename operasi,
bukan menambah override/super. UI lazy perlu reveal/hit-test, IO nyata, pemeriksaan
nilai draft/dirty dan menunggu dialog tutup. Satu pump atau teks .last bukan bukti.

150. Public rotation JSON tidak cukup mengikat intent. Simpan wrapped immutable
witness sebelum public prepared; autentikasi path/key/file/store/operation dan
fsync parent AtomicFile. Prepared tidak boleh fallback default; selected boleh
hanya untuk fingerprint/cipher/store yang cocok setelah cleanup shadow terputus.
151. Reset file baru tanpa cleanup consent/recovery/worker tidak boleh bootstrap.
Fail closed sampai handler idempotent terpasang; same-store replace bukan reset.
Jangan memperlakukan pengujian fondasi key journal sebagai bukti runtime wipe.
152. Android public app-data path dapat berbeda ejaan dengan hasil canonical
(/data/user/0 versus /data/data). Equality spelling bukan bukti ownership. G2B
source725 mereproduksi resetRootInvalid5cases dan UIwizardwait2; startup failclosed
benar, tetapi valid storage ditolak. Lakukan native canonical private preflight
sebelum cleanup, iterate resolved root konsisten, tetap no-follow/allowlist child.
Modeled alias host adalah unit proof; native Android tetap diperlukan untuk
membuktikan actual storage alias. Simpan run gagal sebelum review source berubah.

153. Validator antar modul harus diuji bersama melalui backup penuh. Pointer
source-item pada retur sah tidak membawa receipt_id baru. Jangan melonggarkan
semua null: require witness retur/reversal yang cocok, lalu jalankan validator
supplier untuk replay lengkap. Fixture G3 A–F mereproduksi dan memperbaikinya.
154. Resume upload bukan sekadar menghitung hash byte terkini. Bandingkan dengan
creation receipt terenkripsi, autentikasi arsip/staging dan bisnis, lalu periksa
ulang source/grant/DB/account semula. File hilang/berubah tidak boleh otomatis
menjadi snapshot baru dengan operation key lama. Catat uji HTTP terpisah dari
native crypto dan Drive nyata. Timeout fixture KDF30s saat regresi gabungan harus
disimpan; rerun timeout2m dengan assertion sama bukan bukti mempercepat perangkat.

155. Debug shadow seed tetap mengikuti kontrak PIN nyata4digit; jangan mengira
PIN8digit fixture valid. Reset ke schema baru memerlukan Coordinator current,
bukan membuka file37 melalui opsi14. Guard downgrade harus tetap menolak.
Seed hanya pada shadow genuine setup; restore prepared verifiers persis sebelum
same-store key selection, dan permit tidak boleh mengikuti store hasilresetbaru.
156. Retired13→14 counter repair sengaja failclosed ketika schema berubah. Perbaiki
positive expectation historis, bukan memperluas recovery exception produksi.
Handoff script wajib menolak -O, memakai external receipt sebelumreset, dan
membedakan perubahan wrapped-key IV pada exact retained alias dari data hilang.

157. Integration binding tidak otomatis register TestTextInput seperti host
widget binding. Sesudah Done, klien lama tertutup; review fondasi M54 mendaftar
ulang dan refocus, lalu assert teks4digit diterima sebelum menguji timer200ms.
Jangan memperpanjang timer/meringankan KDF untuk menutupi input yang tidak masuk.
Poco3failharness disimpan, affected4PASS, DVfull23PASS; audit paket tetap wajib.

158. Pada ListView lazy, tidak adanya progress indicator di finder bukan bukti
IO selesai: indikator bisa berada di luar viewport. Tunggu busy flow yang nyata,
lalu reveal kontrol sebelum membaca widget atau menekannya. Widget radio juga
bisa terbuang ketika tes menggulir ke pesan error. Back harus dikirim ke route
teratas, bukan tooltip Back yang ambigu selama animasi. Uji dialog konfirmasi
dengan320px/text2+insetkeyboard; teks panjang membutuhkan scrollable agar aksi
Batal/Lanjut tetap dapat dijangkau. Simpan hasil gagal sebelum perbaikan.

### Putus ADB saat cleanup M5.4

Run DV berhenti dengan kode 1 setelah 17 kasus lulus. Restore awake sempat
gagal dan `result.json` lama tertinggal RUNNING. Sesudah koneksi kembali,
readback awake dan 1.264 hash dibandingkan terhadap snapshot awal run yang
sama. Run kedua menutup 21 kasus dan audit. Runner kini menulis status
terminal dalam `finally` terdalam serta tetap mempropagasikan kegagalan
restore. Simpan log awal dan bukti susulan secara terpisah.


### Pengujian LAN M5.5

Tes kontrak TLS loopback perlu menonaktifkan stub HTTP yang dipasang binding
widget hanya pada entrypoint uji. Putus sebelum commit dan hilangnya respons
sesudah commit memiliki hasil yang berbeda. Pisahkan keduanya dan baca ulang
jurnal setelah restart. Audit hash sebelum/sesudah diambil tanpa menghentikan
paket biasa maupun eksplorasi.

Uji migrasi penuh harus membedakan fakta bisnis dari counter invalidasi.
Skema 51 menaikkan revisi katalog dan penjualan tepat satu kali. Kegagalan
asersi lama terbukti juga pada baseline `e57aa7b`. Pembanding sekarang
mengharapkan perubahan terarah tersebut dan memeriksa ulang kolom lama lain.

Host LAN yang hanya hidup pada Activity dapat berhenti melayani saat layar
terkunci walaupun proses masih ada. Pengujian dengan USB dapat menyembunyikan
masalah tersebut. Catat Home/foreground, status pengisian, kabel USB dan WAN
secara terpisah. Tes ulang satu menit tanpa USB membuktikan interval itu saja,
bukan deep doze atau satu sif. Foreground service dan CPU lease harus dilepas
saat stop dan tidak boleh menghidupkan kembali otoritas setelah proses mati.

Tes native aktivasi foreground service perlu merender Activity yang terlihat
serta memeriksa focus sebelum memanggil jalur produksi. Jangan melemahkan guard
foreground untuk meluluskan harness headless. Pisahkan tes lifetime asli dari
kontrak TLS loopback yang menggunakan dependency lifetime fixture.

Pada Gudang LAN, dialog konfirmasi posting berbeda dari tinjau revisi baris.
Pesan `Barang berubah. Muat ulang terlebih dahulu.` merupakan penolakan final
untuk operasi lama; draft tetap disimpan. Tinjau data terkini melalui baris
draft, simpan ulang, lalu konfirmasikan. Audit harus menghitung penolakan dan
receipt berhasil secara terpisah serta memeriksa snapshot penjualan yang
terjadi di antaranya.

### Pengujian pencarian M5.8

Pada 11 Desember, Flutter 3.44.7 menerima `INSTALL_FAILED_VERIFICATION_FAILURE`
di Realme lalu memakai fallback uninstall sebelum mencoba lagi. Opsi
`--no-uninstall` hanya memengaruhi teardown. Instalasi ulang memulihkan APK
persis, sementara 724 sidik jari fixture lama tidak ditemukan. Paket reguler
dan `.skybee` absen sebelum dan sesudah upaya. Gunakan `-PrepareOnly`
dengan runner ADB in-place untuk paket integrasi yang harus dipertahankan.
`tools/test_android.ps1` menghentikan peluncuran Flutter standar bila fixture
sudah terpasang, kecuali seluruh data fixture dinyatakan disposable.

Koneksi ADB dan proses Flutter yang hidup belum membuktikan bahwa jendela
fixture menerima frame. DV8910 sempat masuk `DreamActivity` ketika kasus
SQL sudah lulus. Uji widget berlanjut setelah helper layar aktif dijalankan.
Cocokkan fokus sebelum menafsirkan jeda runner, simpan interval awal, dan
pulihkan nilai layar semula. Untuk uji LAN lintas perangkat, tunggu penanda
siap atau hasil dari fixture masing-masing. Respons `am start -W` saja tidak
menentukan apakah aplikasi berhasil mengeksekusi fixture.

Pada Windows, dua runner Flutter dapat berebut berkas native asset
`sqlite3.dll`. Jalankan benchmark dan regresi host berurutan dalam satu
workspace. Gunakan checkout terisolasi untuk mengonfirmasi kegagalan
baseline tanpa mengubah source atau fixture kerja.

### Penerimaan transfer katalog M5.9

Pisahkan setup SQLCipher dari tes parser dalam grup terpisah. Setup pada
tingkat berkas turut berjalan sebelum tes parser dan membuat timeout 30
detik tampak seperti kegagalan dekode. Gunakan batas waktu sesuai biaya
fixture pembukaan, KDF, backup, dan tambahan toko. Simpan hasil awal sebelum
mengulang dengan cakupan asersi yang sama.

Catat hash APK awal dan sidik jari file sebelum pemasangan sehingga
pemulihan ADB yang terputus punya pembanding independen. Jika pembanding
awal hilang, catat kecocokan selama proses pemulihan saja. HyperOS dapat
menolak injeksi tombol dari ADB walaupun pemasangan APK in-place berfungsi.
Hilangkan injeksi opsional ketika prasyarat fokus sudah terpenuhi.

### Rekonsiliasi harga adaptif M5.10

Ukur submit sebelum ia masuk antrean database. Memulai submit setelah
lookup sudah menunggu satu lease dapat menyembunyikan biaya jika kasir
menekan Bayar saat commit impor sedang berlangsung. Simpan identitas fase,
antrean, lease dan hasil bisnis setiap sampel agar ambang diterapkan pada
operasi yang tepat. Gunakan penanda JSON per kondisi karena Flutter dapat
memecah baris agregat panjang sebelum logcat menyimpannya.

Saat membandingkan sidik jari paket terlindung, catat status proses serta
jumlah penambahan, penghapusan dan perubahan menurut jenis berkas. Jangan
menyimpan nama, payload atau digest per berkas pada laporan. Selisih yang
tidak menyimpan klasifikasi dan status proses tidak dapat didiagnosis
secara retroaktif dari boolean saja.
