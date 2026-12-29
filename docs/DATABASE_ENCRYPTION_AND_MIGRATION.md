# Database terenkripsi dan migrasi M5

Status16Oktober2026: implementasi dan regresi aktif. Bukti terbaru serta kegagalan/retry ada di M5_TEST_REPORT dan M5_IMPLEMENTATION_REPORT; dokumen ini bukan sertifikat kelulusan seluruh perangkat.

## Driver dan batas

Operasional Android memakai sqflite_sqlcipher3.4.1 (MIT), tetap API sqflite_common tanpa ORM baru. Gradle memaksa AAR modern net.zetetic:sqlcipher-android4.19.1. DV melaporkan core4.19.0community. minSdk24 dan dukungan ARM32/ARM64/x86_64 proyek dipertahankan. Build universal/release dan ELF/ZIP16KiB M5 harus diverifikasi tersendiri; bukti library PIN lama tidak membuktikan AAR baru.

Sumber primer: [adapter](https://pub.dev/packages/sqflite_sqlcipher), [SQLCipher Android](https://github.com/sqlcipher/sqlcipher-android), [rilis](https://github.com/sqlcipher/sqlcipher-android/releases), [API SQLCipher](https://www.zetetic.net/sqlcipher/sqlcipher-api/).

## Key dan startup

`EncryptedDatabase` memakai32byte SecureRandom per instalasi, disimpan AES256-GCM oleh AndroidKeystore melalui plugin lokal `packages/kasir_platform`. File wrapped berada pada noBackupFilesDir. Alias wrapping berbeda per sandbox Android; ordinary dan.integration tidak berbagi key/data. Key database bukan PIN, verifier PIN, recovery PIN, maupun recovery backup. Raw-key SQLCipher menghindari derivasi passphrase lemah dari PIN empat digit. Tidak ada login/PIN tambahan untuk kasir.

Wrapping formatA1 mengautentikasi nama secret sebagai AAD. Wrapper devM5 awal dapat dibaca dan direwrap tanpa mengganti key. Tidak ada raw key di preference/assets/manifest/log. Material key berada sementara di memori Dart/native; tidak mengklaim perlindungan terhadap proses/root yang telah dikompromikan atau secure erase pada flash. DV `KeyInfo.isInsideSecureHardware=true` merupakan laporan API perangkat itu, bukan bukti semua model mendukung StrongBox/hardware yang sama.

Key hilang/salah/Keystore gagal menghasilkan error eksplisit dan mempertahankan berkas. Tidak menghapus DB, membuat DB kosong di atas berkas lama, atau beralih plaintext. Jangan clear/uninstall untuk memperbaikinya. Key Keystore tidak dapat dipindahkan sebagai berkas biasa; gunakan backup portable terverifikasi pada instalasi lain bila key lama tidak dapat dipulihkan. Tanpa key/backup yang cocok, data terenkripsi tidak bisa dijanjikan pulih. Android AutoBackup/dataExtraction tetap mengecualikan data aplikasi.

`cipher_version` memeriksa library, `cipher_status` memeriksa handle terenkripsi, pembacaan skema memeriksa key. Driver aktual mengembalikan status sebagai string1; tidak membandingkannya dengan integer secara buta. Handle plaintext dengan library SQLCipher tetap harus ditolak. Wrong-key test dan SQLite biasa harus memaksa query nyata, karena membuka handle bisa lazy.

## Migrasi dan koordinasi

Penyempurnaan penggajian memperluas V89 ke V90 secara aditif. SQLite
memberi kontrak 1 pada snapshot lama tanpa mengubah isinya. Komponen lama
tetap tanpa tanggal efektif. Staging Backup Aman menjalankan validasi
sesuai versi, lalu migrasi yang sama dengan startup aplikasi.
[Kontrak dan matriks V90](M5172_FINAL_REFINEMENT.md).

M5.17 memperluas V84 ke V85 secara aditif. Aktivasi Manajemen Karyawan
dimulai OFF untuk toko yang dimigrasikan. Validasi pemulihan memeriksa
kecocokan proyeksi karyawan dengan revisi terakhir, reservasi kode, urutan
revisi, kalender dan rujukan periode. Arsip V84 mengikuti migrasi yang sama
di staging. [Kontrak dan penerimaan V85](M517_ACCEPTANCE.md).

Penyempurnaan +81 mempertahankan skema V85. Validator staging
Android dan Web memeriksa aksi, hubungan, urutan revisi dan periode
sebelum promosi. Koreksi memakai revisi yang sudah ada tanpa DDL
baru. [Semantik dan bukti pemulihan](M517_FINAL_REFINEMENT.md).

M5.17.1 menambah V86 dari V85. Flag absensi pada toko yang dimigrasi
dimulai OFF. Jadwal, event, koreksi, kuota, dan keputusan memiliki
revisi tersendiri. Sesi menyimpan referensi revisi sumber karyawan
dan jadwal. Indeks unik parsial menjaga satu sesi terbuka per profil.
Validator staging Android dan Web memakai aturan transisi yang sama
dengan pencatatan absensi, memeriksa referensi, proyeksi, overlap,
riwayat persetujuan dan kuota. Konflik yang timbul dari perubahan
masa kerja tetap dapat dipulihkan. Format arsip dan jalur promosi
mengikuti mekanisme sebelumnya. [Penerimaan V86](M5171_ACCEPTANCE.md).

V87 menambah versi kredensial absensi, kebijakan kalender append-only,
referensi periode assignment, penanda pengosongan salin minggu, basis
interval cuti setengah hari dan interval lembur manual. Migrasi V86
memakai periode dari sesi historis yang konsisten; kebijakan lama yang
tidak tercatat tetap tidak diketahui. Staging memutar ulang kandidat
lembur per revisi sumber dan membaca event, reversal serta snapshot
shift dalam batch. [Penyempurnaan V87](M5171_FINAL_REFINEMENT.md).

V88 menambah tabel append-only `work_shift_swaps`. Satu baris mengaitkan
audit persetujuan Pemilik, hari kerja, sumber pengajuan, revisi karyawan
bila diketahui, serta kedua pasangan penugasan asal dan pengganti.
Pertukaran historis tetap memiliki audit dan revisi penugasan yang
tersedia. Migrasi membiarkan sumber pengajuan historis tidak diketahui.
Validator staging memeriksa keterkaitan audit, karyawan dan pertukaran
kedua shift, termasuk pada arsip dengan referensi struktural yang sah.

V89 menambah data penggajian dan flag default OFF untuk toko yang
dimigrasikan. Jalur staging SQLCipher dan Web memeriksa ulang nominal,
versi sumber, klaim, pembayaran, alokasi kasbon dan koreksi sebelum
promosi. Format arsip dan kunci SQLCipher mengikuti kontrak yang ada.

1. Semua reader/writer/maintenance melewati antrean coordinator serta semaphore dan file lock Android yang sama antar-engine/proses. Worker menutup koneksi sebelum melepas lease; tidak menyimpan koneksi headless idle.
2. Startup mendeteksi header SQLite hanya untuk jalur migrasi. Sumber di-check, WAL di-checkpoint dan mode jurnal diverifikasi sebelum promosi satu berkas. Busy/ruang kurang menghentikan operasi dengan sumber tetap tersedia.
3. Ekspor memakai ATTACH dengan key dan sqlcipher_export ke `.incoming`, bukan PRAGMArekey terhadap plaintext. Transfer user_version/application_id/auto_vacuum eksplisit. Fingerprint terurut dan streaming mencakup DDL/index/trigger/semua tabel/sequence. Rowlog/key tidak disimpan sebagai bukti.
4. Staging menjalani quick_check/FK serta envelope HMAC. Baru sesudah cocok koneksi ditutup dan jurnal promosi disimpan.
5. `DurablePromotion` mencatat hash lama/baru dan fase committed. Rename lama→previous dan staging→live bukan satu transaksi. Flush berkas dan fsync direktori mendukung recovery. Sebelum commit startup rollback ke lama yang dikenal; sesudah commit menyelesaikan cleanup baru yang dikenal. Hash/jurnal tidak dikenal menghentikan recovery, tidak menebak/menghapus sumber.

Fingerprint validasi membaca halaman 100 baris pada snapshot beku.
Tabel sesi dan revisi event absensi dapat melanjutkan dari primary key
BINARY jika definisi tabel cocok. Tabel lain dan kunci sesi nullable
tetap memakai OFFSET. Kedua jalur membaca seluruh baris dalam urutan
yang sama. Staging mencari pasangan sesi bertumpang tindih dengan
rentang indeks karyawan dan waktu mulai. Pemeriksaan HMAC dan logical
integrity berbeda dan keduanya tidak menggantikan rekonsiliasi keuangan.

Restore menggunakan mekanisme promosi sama, menolak intent generasi DB lama, merevoke session dan membuat ulang scope/navigator. Safety archive dibuat di dalam lease maintenance yang sama sampai swap selesai, sehingga tidak ada commit finansial di antaranya. Kegagalan/akhir setelah committed harus dibaca dari keadaan durable; respons UI yang hilang bukan bukti rollback.

## M5.7.2-E.1a · Kunci arsip dan kunci tujuan

Schema tetap 64. Database dalam arsip Android V2 memakai kunci HKDF
berdasarkan jenis amplop dan ID arsip. Pemulihan memigrasikan dan
memvalidasi staging sebelum ekspor ulang dengan kunci SQLCipher dari
instalasi tujuan. Kode-A, bahan portabel Sederhana, dan kunci database aktif
memiliki siklus hidup terpisah. Jika penggantian toko memerlukan pengaman
dan tidak ada Kode-A yang cocok, format `2/L` memakai kunci yang dibungkus
Keystore pada alias khusus. Kunci pengaman tetap lokal. Format lama tetap
memakai derivasi yang berlaku ketika arsip dibuat. Lihat
[amplop backup Android](BACKUP_RESTORE.md).

## Batas bukti

Pembaruan16Oktober: Realme C11 sesudah reboot menyelesaikan **88 PASS** regresi domain pada SQLCipher (PIN/persediaan/kasir/piutang/grosir/dus/laporan/pagination/localization). Manual DB schema7 tidak dibuka atau dimigrasikan; hash dan APK original dipulihkan sesuai ledger. DV rich schema7/WAL/metadata/sequence/trigger serta lima fault migrasi PASS; portable snapshot/restore writer barrier/safety/stale-intent PASS. Pengukuran profile1k/250 dengan dataset sama tersedia pada M5_TEST_REPORT. Lisensi native di assets/third_party dan LicenseRegistry; build universal/release/ARM64 masih diperiksa tersendiri pada checkpoint ini.

Tes fault Windows membuktikan recovery batas rename pada filesystem uji, bukan pemadaman listrik fisik. Tes DV memakai sandbox dan fixture. ARM64/Poco, release/16KiB/runtime dan dataset besar tetap harus dicatat berdasarkan pemeriksaan M5 aktual. Jangan menandai M1–M4 terenkripsi lulus hanya dari SQLiteFFI atau sukses kompilasi.
