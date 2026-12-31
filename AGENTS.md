# Aturan kerja proyek kasir Flutter

## Bahasa dan efisiensi

- Gunakan bahasa Inggris untuk seluruh komunikasi chat, pembaruan progres, penjelasan, ringkasan terminal, dan jawaban akhir, kecuali pengguna secara eksplisit meminta jawaban dalam bahasa lain.
- Tulis dokumentasi dan laporan proyek Markdown dalam Bahasa Indonesia. Pertahankan bahasa UI dan lokalisasi yang sudah ada, kecuali pengguna meminta terjemahan.
- Gunakan token seperlunya tanpa mengurangi ketepatan teknis, cakupan pengujian, atau mutu dokumentasi.

## Acuan dan tahap aktif

- Baca `docs/SPEC.md`, `docs/PLAN.md`, dan `docs/STATUS.md` sebelum bekerja. Spesifikasi berisi kebutuhan akhir; instruksi pengguna menentukan tahap aktif.
- Saat melanjutkan sesi, baca ulang status dan bagian spesifikasi yang relevan. Jangan bergantung pada ringkasan chat saja.
- Kerjakan tahap yang diminta sampai implementasi dan pemeriksaannya selesai. Jangan otomatis memperluas tugas ke tahap lain. Jangan berhenti pada rencana jika tugas meminta implementasi.
- Pertahankan file/data yang sudah ada. Perubahan kebutuhan dicatat konsisten pada spesifikasi, rencana, status, dan matriks persyaratan. Jangan mengubah kebutuhan diam-diam.

## Sistem desain SkyBee

- Sebelum merancang atau mengubah UI, baca [panduan UI/UX SkyBee](docs/SKYBEE_UI_UX_GUIDELINES.md) dan periksa komponen bersama. Ketentuan ini berlaku sejak M5.6.1, termasuk M5.18 dan milestone selanjutnya.
- Gunakan sistem desain terpusat, lima palet dan warna semantik yang independen. Ikuti panduan bahasa ID/EN, hierarki, disclosure, status, aksesibilitas, umpan balik dan interaksi aman. Catat alasan, dampak, bukti dan keputusan setiap penyimpangan. Minta persetujuan Pemilik untuk penyimpangan material.
- Alur normal `.skybee` mengikuti standar pengguna produksi. Batasi galeri dokumentasi dan diagnostik ke akses khusus yang disetujui. Isolasi seed otomatis, fault injection dan uji destruktif pada paket integrasi sesuai aturan perangkat. Jangan menyisipkan label atau output fixture ke antarmuka normal.
- Sertakan bagian **Kepatuhan UI/UX** dalam penerimaan setiap pekerjaan yang memengaruhi UI. Tentukan kombinasi palet, mode, bahasa, state, jalur, aksesibilitas dan regresi berdasarkan dampak, tambah uji terulang bila diperlukan dan simpan bukti tampilan aktual. Pertahankan status OPEN selama gerbang wajib belum lulus. Perubahan tanpa dampak UI cukup mencatat alasan gerbang visual tidak berlaku.
- TalkBack fisik **DEFERRED** atas keputusan Pemilik. Jangan meminta atau mengubah aktivasi maupun konfigurasi TalkBack pada perangkat, termasuk lewat ADB. TalkBack fisik bukan gerbang M5.6.1 atau M5.18. Pemilik akan menentukan pekerjaan khusus tanpa jadwal atau nomor saat ini. Pertahankan uji aksesibilitas otomatis serta tiga perangkat.

## Batas arsitektur

- Flutter + Provider + SQLCipher melalui adapter kompatibel sqflite, Android dahulu. Satu perangkat per toko adalah default. M5.5 menambah LAN opsional dengan satu host berwenang dan satu klien Gudang. Google Drive opsional sebagai backup, bukan sinkronisasi.
- Tidak ada Provider global yang mengurus seluruh aplikasi. Ikuti kepemilikan state pada SPEC bagian 2; scope sesuai lifecycle layar/alur.
- Widget dan Provider tidak membuka transaksi SQL atau memuat semua data. Aturan bisnis dan persistensi berada di service/repository.
- Domain penjualan memakai `SaleTransaction`/`sale_transactions` dan `SaleTransactionItem`/`sale_transaction_items`; foreign key `sale_transaction_id`. Bedakan dengan objek transaksi sqflite, misalnya `dbTxn`.
- Daftar besar memakai keyset/cursor dengan ORDER BY, tie-breaker, collation, dan index yang konsisten. Laporan agregat mencakup seluruh periode, tidak hanya halaman UI.

## Invariant penting

- Checkout/reversal atomik dan idempotent; stok tidak negatif; draft selesai konsisten dengan commit.
- HPP snapshot/moving weighted average; pelunasan piutang bukan penjualan baru; transaksi lama tidak dihitung ulang memakai harga terbaru.
- Kedaluwarsa per batch; supplier opsional; koreksi keuangan append-only/reversal, bukan hard delete.
- Printer berjalan sesudah commit. Gagal/cetak ulang tidak mengubah stok atau menciptakan penjualan baru.
- Backup harus konsisten dan restore bisa pulih dari kegagalan. Jangan membocorkan PIN, token, atau data pribadi pada log/fixture produksi.

## Validasi dan pelaporan

- Tambahkan Dartdoc/catatan alasan pada operasi dan modul penting. Hindari komentar yang hanya mengulang sintaks.
- Tulis kode langsung dalam file; chat berisi ringkasan dan hasil pemeriksaan.
- Jalankan formatter, `flutter analyze`, dan test relevan setelah milestone. Jalankan build bila toolchain mendukung. Perbaiki kegagalan sebelum meneruskan pekerjaan yang bergantung padanya.
- Untuk setiap instruksi, tentukan cakupan uji dari dampak implementasi dan risiko aktual, termasuk regresi pada fitur lama, komponen bersama, kontrak data, dan jalur eksekusi yang terdampak langsung maupun tidak langsung. Verifikasi skema dan migrasi, backup/restore, keamanan, kinerja, serta service transaksi bersama bila terdampak. Utamakan pengujian otomatis dan pakai kembali bukti terdahulu yang sah bila implementasi dan dependensinya tetap sama. Ulangi suite historis dan prosedur penerimaan hanya jika ada alasan teknis. Pengujian relevan pada setiap perangkat wajib tetap dijalankan sesuai bagian perangkat uji. Laporkan terpisah uji baru, bukti terdahulu, uji yang tidak diperlukan karena tidak terdampak, dan gerbang wajib yang terhambat. Jalankan setiap uji yang benar-benar diperlukan dan nyatakan lulus hanya atas bukti yang ada.
- Milestone tetap OPEN selama pengujian perangkat wajib belum lengkap, kecuali Pemilik secara eksplisit menyetujui penundaan atau pengecualian atas uji yang tersisa. Catat perangkat, cakupan uji, dan keputusan Pemilik.
- Perlakukan seluruh perubahan dalam satu instruksi pengguna sebagai satu pekerjaan, termasuk tambahan atau koreksi saat pekerjaan berlangsung. Untuk pekerjaan yang berdampak pada aplikasi Android, build dan pasang satu pembaruan final `com.example.kasir_app.skybee` secara in-place pada Poco F6, atau perangkat lain yang ditunjuk pengguna, secara otomatis setelah seluruh cakupan selesai dan terverifikasi. Untuk milestone, pemasangan final hanya sesudah status resmi CLOSED. Untuk tugas di luar milestone, pemasangan final mengikuti penyelesaian dan verifikasi seluruh tugas. Pertahankan versi mandiri sebelumnya selama subpekerjaan, fase, commit antara, koreksi, atau uji antara. Build lokal dan uji melalui paket integrasi terisolasi tetap boleh. Perubahan yang tidak berdampak pada aplikasi terpasang, termasuk dokumentasi saja, tidak memerlukan pemasangan baru. Ikuti pengecualian atau penundaan eksplisit dari pengguna.
- Sebelum pemasangan final `.skybee`, cocokkan identitas paket dan sertifikat, verifikasi versi, UID dan sidik jari yang relevan, lalu buat checkpoint terenkripsi dan pertahankan data aplikasi. Verifikasi APK terpasang dan startup, termasuk hasil migrasi dan integritas data bila ada. Laporkan secara eksplisit apakah pemasangan selesai atau terhambat. Otorisasi ini tetap berlaku setelah pengguna menyimpan data toko asli dan terbatas pada pembaruan final `.skybee`. Jangan gunakan paket mandiri sebagai fixture, menghapus aplikasi, menurunkan versi, mereset data, mengisi ulang data awal, atau memasang paket operasional dengan otorisasi ini. Jalankan pengujian destruktif dengan fixture terisolasi meskipun data pengujian mandiri masih dummy.
- Jangan mengarang hasil test, benchmark, printer, Drive, atau build. Catat blocked/unverified jika tool, akun, atau hardware belum tersedia.
- Perbarui `docs/STATUS.md` dan `docs/REQUIREMENTS.md` berdasarkan bukti, termasuk pekerjaan tersisa dan langkah berikutnya.
- Wajib meninjau dan memperbarui `README.md` setelah setiap pekerjaan yang memengaruhi versi aplikasi, skema database, status milestone, fitur utama, atau status pemasangan aplikasi. Pastikan informasi tersebut konsisten dengan kode, `docs/STATUS.md`, `docs/PLAN.md`, laporan penerimaan dan bukti pengujian terbaru. Verifikasi kembali konsistensi dokumentasi setelah penutupan milestone dan pemasangan akhir, sebelum menyelesaikan pekerjaan. Jangan mengklaim status CLOSED atau pemasangan berhasil tanpa bukti.
- Sesudah perubahan diverifikasi, tinjau `docs/ALUR_LENGKAP_APLIKASI_SKYBEE.md`. Perbarui bagian yang terdampak bila perilaku, navigasi, peran, atau alur yang terlihat oleh pengguna berubah.
- Rekonsiliasi bagian alur aktif, jalur dan label menu, matriks fitur/peran, inventaris source, diagram, serta checklist yang terdampak dengan kode dan bukti terbaru. Pertahankan ID alur dan letakkan histori milestone pada laporan penerimaannya.
- Bila perubahan siap dibagikan, buat commit yang hanya memuat pekerjaan terkait dan push ke remote GitHub repositori ini tanpa menunggu instruksi tambahan. Verifikasi commit di remote dan laporkan hasilnya. Ikuti arahan terbaru pengguna tentang waktu, branch, atau penundaan push.
- Jangan mengklaim seluruh aplikasi selesai ketika baru satu tahap selesai. Jangan memublikasikan aplikasi/halaman atau menambahkan pengiriman data di luar spesifikasi tanpa instruksi pengguna.

## Keamanan pengujian Android setelah insiden M3.1

- Native integration tests WAJIB melalui `tools/test_android.ps1` dengan DeviceId perangkat yang sudah dikonfirmasi dan AndroidSdkRoot. Script build/verifikasi APK package `com.example.kasir_app.integration` terlebih dahulu, memakai `--dart-define=KASIR_INTEGRATION_TEST=true` dan `--no-uninstall`.
- Untuk mempertahankan data paket integrasi yang sudah terpasang, gunakan `-PrepareOnly` dan runner ADB yang hanya memasang in-place serta memverifikasi APK dan sidik jari awal. Flutter dapat menghapus paket saat instalasi gagal walaupun `--no-uninstall` aktif. Pakai `-AllowDisposableFixtureData` hanya jika seluruh data paket integrasi sasaran memang boleh dibuang.
- Jika paket mandiri `com.example.kasir_app.skybee` atau aplikasi operasional aktif dan menghalangi pengujian aman, beri tahu Pemilik dan minta tindakan yang diperlukan, misalnya menutup aplikasi itu. Catat pengujian perangkat sebagai terhambat sampai dapat dilanjutkan atau Pemilik menyetujui penundaan atau pengecualian. Pengujian destruktif hanya menggunakan fixture paket integrasi yang terisolasi.
- Jangan menjalankan bare `flutter test integration_test/...` pada package operasional. Flutter3.44.7 default-uninstall setelah integration tests; database fixture terpisah di package yang sama tidak melindungi data pengguna. Gradle guard harus menolak test entrypoint tanpa flag isolasi.
- Verifikasi APK biasa tetap package operasional. Jangan membuka/menginisialisasi database kosong setelah insiden kehilangan data tanpa keputusan pengguna. Catat data missing/unrecovered, jangan klaim preservation atau restore tanpa bukti.
- Utamakan fixture terisolasi yang sudah tersedia. Jangan membuat, menghapus, mereset atau mengubah pengguna Android pada perangkat pribadi/operasional sebagai jalan pintas pengujian. Jika perubahan benar-benar diperlukan, jelaskan kebutuhan, cakupan isolasi, dampak keamanan lintas profil yang mungkin, dan alternatif; lanjut hanya dengan otorisasi eksplisit. Pemisahan pengguna Android tidak menjamin isolasi seluruh perilaku keamanan OEM.
- Lindungi profil Android Owner, data SkyBee, biometrik, kredensial dan aplikasi pribadi. Jangan meminta perubahan biometrik, kunci layar, atau pengaturan keamanan Owner untuk uji yang tidak memerlukannya. Lewati penawaran biometrik opsional pada pengguna sekunder. Bila perangkat mewajibkannya, hentikan jalur setup dan minta otorisasi eksplisit setelah menjelaskan dampaknya. Untuk pengujian yang memerlukan perubahan biometrik, utamakan perangkat khusus dan otorisasi eksplisit. Jangan meminta pengguna melemahkan atau melewati keamanan Android.
- Jangan memeriksa data aplikasi pribadi, termasuk perbankan atau kredensial. Jika pengguna melaporkan perubahan keamanan setelah pengujian, hentikan operasi terkait dan dokumentasikan pengamatan serta ketidakpastian. Pendaftaran ulang biometrik tidak membuktikan semua kredensial aplikasi terikat biometrik kembali berfungsi. Lihat [pelajaran Poco F6](docs/LESSONS-LEARNED.md#poco-f6-pengamatan-biometrik).

## Perangkat uji wajib

- Untuk instruksi berikutnya, jika Realme C11 atau DV8910 sudah terhubung dan terotorisasi melalui ADB saat fixture siap, langsung jalankan uji perangkat yang relevan pada setiap perangkat yang terhubung. Terapkan juga ketika Poco F6 menjadi target pemasangan atau uji utama.
- Perangkat fisik yang ditetapkan Pemilik adalah **DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11**, **Realme C11**, dan **Poco F6**. Untuk setiap instruksi yang mengubah aplikasi, jalankan pengujian relevan secara otomatis pada ketiganya tanpa menunggu instruksi uji terpisah. Ketiganya memberikan cakupan yang saling melengkapi, sehingga bukti dari satu perangkat tidak menggantikan bukti dari perangkat lain. Perubahan dokumentasi yang tidak memengaruhi perilaku aplikasi tidak memerlukan uji perangkat fisik.
- Anggap ketiga perangkat tersedia kecuali Pemilik menyatakan sebaliknya. Saat fixture siap, periksa koneksi perangkat untuk pengujian. Jika perangkat tidak terdeteksi, offline, belum terotorisasi, terputus, atau menjadi tidak tersedia saat uji, beri tahu Pemilik dan minta bantuan yang diperlukan. Jangan melakukan polling atau koneksi ulang berulang kali tanpa tujuan. Lanjutkan implementasi dan pengujian independen sambil menunggu tanggapan jika memungkinkan. Keluarkan perangkat dari matriks wajib atau tunda pengujiannya hanya dengan persetujuan eksplisit Pemilik.
- Laporkan hasil aktual secara terpisah untuk DV8910, Realme C11, dan Poco F6. Sebutkan uji yang dijalankan, hasilnya, hambatan, dan penundaan atau pengecualian yang disetujui Pemilik.

## Identitas DV8910 dan perlindungan CCTV

- Nama baku **DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11**. Pemilik mengonfirmasi satu perangkat fisik dengan identitas berbeda dari firmware. Produk `XLHomeSTB22`, board `ohm`, fingerprint `Skyworth/HP4609-Skyworth/YYT:11/RTT0.210618.003/C2.1.1_20220328:user/release-keys`, MAC Ethernet `B0:B3:69:0C:4D:58`. ADB memakai Ethernet LAN dengan IP reservasi `192.168.0.102` dan endpoint `192.168.0.102:5555`. Jangan menafsirkan alias sebagai perangkat berbeda atau meminta ulang konfirmasi identitas.
- DV8910 juga dipakai untuk streaming CCTV. Minimalkan gangguan terhadap pemantauan saat menjalankan uji. Siapkan fixture sebelum pemeriksaan `adb devices -l`. Jika target tidak tercantum, lakukan satu `adb connect 192.168.0.102:5555` dan verifikasi hasilnya satu kali. Jika masalah koneksi tetap ada atau muncul saat uji, ikuti aturan pemberitahuan dan permintaan bantuan di bagian perangkat uji wajib. Periksa lagi saat ada fase uji yang relevan, Pemilik menyatakan perangkat siap, atau ada perubahan konkret pada koneksi.
- HOME dapat memindahkan penampil CCTV ke latar belakang. Jika gangguan beban relevan untuk tes, identifikasi penampil secara baca-saja dari aktivitas foreground, tugas terkini, proses latar belakang dan metadata launcher yang saling cocok. Tugas terkini atau proses cached saja tidak membuktikan streaming aktif. Jangan mengakses penyimpanan privat atau mengumpulkan URL, kredensial, foto, rekaman maupun isi video.
- Pemilik telah mengonfirmasi paket penampil CCTV pada DV8910: `net.biyee.onvifer`. Jika penghentian streaming diperlukan untuk pengujian, Pemilik mengizinkan Codex melakukan satu `adb shell am force-stop net.biyee.onvifer` pada target DV8910 yang terkonfirmasi, tanpa meminta izin ulang. Pakai aturan identifikasi baca-saja di atas untuk perubahan paket atau kondisi yang meragukan; tidak perlu mengidentifikasi ulang nama paket yang sudah dikonfirmasi Pemilik setiap kali. Catat keadaan awal, tindakan dan hasil. Jangan menghentikan aplikasi lain, launcher, layanan kamera/keamanan atau sistem; jangan menghapus data/cache, mengubah konfigurasi, reboot atau berpindah pengguna. Jika Codex menghentikan penampil yang sebelumnya berjalan, buka kembali komponen launcher yang sudah diketahui bila aman dan laporkan relaunch serta keadaan tayang yang benar-benar terverifikasi. Jika aplikasi sudah dihentikan oleh Pemilik sebelum pengujian, pertahankan keadaan tersebut; jangan menjalankan ulang otomatis. Bila paket berubah atau tidak dapat dipastikan, biarkan dan lanjutkan tes yang layak.
- Bila DV8910 berada dalam keadaan dreaming dan diperlukan untuk pengujian yang sedang berjalan, pemilik mengizinkan stay-awake sementara khusus sesi itu. Catat nilai awal, perubahan dan pembacaan ulang setelah nilai awal dipulihkan. Ini tidak mengubah kebijakan tanpa polling atau mengotorisasi perubahan pengaturan lain.
- Pemilik mengelola reservasi DHCP router Tenda dan timeout otorisasi ADB `0` dengan autentikasi RSA standar. Persistensi jangka panjang pengaturan belum terverifikasi. Jangan memvalidasi rutin atau mengubah router, firmware, keamanan ADB, kunci RSA, root, SELinux, atau properti sistem tanpa persetujuan eksplisit. Asumsikan akses shell biasa. Periksa root hanya jika tes tertentu yang disetujui memerlukannya.
- Pertahankan endpoint dan hasil aktual DV8910 dalam laporan historis.

## Referensi pembelajaran dan status data pengembangan

- Baca docs/LESSONS-LEARNED.md saat melanjutkan pengujian/perubahan workflow.
- Pengguna menyatakan data saat ini dummy dan belum akan memakai data penting sampai M6 selesai. Reset database pada tindak lanjut M3.1 ini diotorisasi; itu bukan izin umum reset masa depan atau package lain. Gunakan script scoped dengan ConfirmDummyData, lalu startup/migration asli.
- Verifikasi ordinary DB baseline/hash sebelum dan setelah integration run untuk membuktikan isolasi.

## Arsip hibrida dan persiapan pengembangan

- Cocokkan kebutuhan artefak dengan [katalog](docs/APK_ARCHIVE_CATALOG.json), manifest privat dan kondisi lokal. Gunakan CAS lokal dahulu. Tooling mengambil APK yang diperlukan melalui Dropbox secara otomatis. Verifikasi SHA-256 sebelum memakai APK exact-binary. Pemilik menyiapkan transfer manual hanya bila objek lama yang diperlukan hanya tersedia melalui MEGA dan tidak ada sumber sah lain.
- Dropbox adalah arsip utama dan MEGA tetap sebagai lokasi lama. Pertahankan T0/T1 dan seluruh byte unik. Lepas whitelist di luar root sinkronisasi setelah verifikasi round-trip, perlindungan, mapping dan jurnal lulus. Batch yang lolos telah diotorisasi Pemilik. Kembalikan cache Dropbox dengan **Make online-only** dan periksa alokasi nol. Hapus hanya salinan kerja yang terverifikasi setelah lease selesai, di luar seluruh root sinkronisasi. Pertahankan placeholder dan objek cloud.
- Ikuti [panduan arsip offline dan pemantauan](docs/ARCHIVE_POLICY.md). Perbarui katalog serta indeks yang disanitasi setelah perubahan penting. Pemeliharaan mengikuti kebutuhan nyata, tanpa jadwal penghapusan berbasis umur, batas artefak, atau pengurangan pengujian perangkat.
