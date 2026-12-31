# Backup portable dan restore M5

Pada M5.17.2 pengujian portable menjalankan **Backup Aman dan Restore
Aman**. Validator staging V89 memeriksa fakta dan aritmetika payroll,
riwayat slip, sumber, pembayaran, dan alokasi sebelum promosi.
Kebijakan ini mempertahankan kompatibilitas arsip Sederhana.
[Matriks P27–P30](M5172_ACCEPTANCE.md).

## Penyertaan foto produk V94

Arsip Aman/Sederhana memakai amplop Tink yang sama. Manifest V94 mewajibkan
penanda `productPhotos`; `included` memerlukan tepat satu anggota tambahan
`photos.bin`. Anggota itu diawali `SBP` dan byte versi 1. Berikutnya terdapat
satu rekaman AES-GCM per master, dalam urutan biner ID aset pada
`product_photos`. Ukuran tiap rekaman mengikuti panjang master dalam database,
nonce 12 byte dan tag 16 byte. Rekaman memakai material khusus arsip dan AAD
berkonteks foto, termasuk generasi, SHA-256 dan dimensi. Pembaca memeriksa ukuran
total, hash, autentikasi, dimensi dan akhir aliran. Hanya satu master diproses
per iterasi. Thumbnail tidak disertakan.

Penyimpanan sementara membutuhkan ruang untuk snapshot database, payload,
arsip serta ekstraksi baca balik. Pemeriksaan ruang memakai ukuran aktual
dan cadangan. Pada pemulihan, master disalin ke generasi privat terenkripsi
tujuan tanpa re-encode. Database lama dan referensinya tetap berlaku hingga
jurnal promosi menyatakan commit. File yang tertinggal setelah proses berhenti
dapat direkonsiliasi dari referensi DB aktif. Penandaan excluded dan arsip
historis memungkinkan pemulihan data bisnis meskipun tidak membawa foto.
Snapshot mencakup fakta hingga ekspor yang sama dengan pemeriksaan fingerprint.
Checkout sesudah ekspor memakai database aktif. Arsip dengan foto dinyatakan
lengkap hanya sesudah autentikasi baca balik dan pemeriksaan otorisasi manual.
V93 resmi memulihkan fakta bisnis dan kedua PIN dengan foto Mati. Restore
Android dan Web mencabut pilihan akses tanpa PIN milik pemasangan sumber.
V93 foto eksperimental dan skema campuran ditolak sebelum promosi.
Lihat hasil uji perangkat dan waktu pemulihan pada [penerimaan M5.13.2](M5132_ACCEPTANCE.md).

## Kompatibilitas pengembalian V71

Arsip V71 menyertakan snapshot metode payout, referensi sumber asal, dan
revisi observasi biaya penyedia dengan audit Pemilik. Staging memeriksa
referensi dan kapasitas historis, keterkaitan audit serta urutan revisi
sebelum promosi. Arsip V70 dapat ditingkatkan secara aditif, dengan
snapshot historis yang tetap terbaca dan biaya penyedia belum diketahui.
Format arsip dan kode pemulihan mengikuti kontrak versi 2 yang sama.

## Format arsip Android versi 2 · M5.7.2-E.1a

Backup Aman tetap bawaan dan rekomendasi. Kode-A adalah rahasia pemulihan
Backup Aman yang disimpan pengguna. Kode-B adalah metadata internal tentang
kebutuhan Kode-A. Kode-B versi 2 ada di dalam manifest terenkripsi bersama
`format` dan `envelope`. Ketiganya harus cocok dengan header luar setelah
Tink mengautentikasi seluruh aliran.

| Header ASCII, diakhiri LF | Material sebelum stream Tink | Manifest |
| --- | --- | --- |
| `SKYBEE-KASIR/2/A` | Kode-A diberikan pengguna atau dipindai dari QR. Header tidak membawanya. | `format=2`, `codeB=A`, `envelope=A2` |
| `SKYBEE-KASIR/2/B` | Seed acak 32 byte untuk setiap arsip, langsung setelah LF. | `format=2`, `codeB=B`, `envelope=B2` |
| `SKYBEE-KASIR/2/L` | Kunci dari alias privat tujuan `backup-local-safety-v2`. Header tidak membawanya. | `format=2`, `codeB=B`, `envelope=L2` |

Header lengkap, termasuk seed `B2`, menjadi associated data Tink
AES-256-GCM-HKDF streaming 64 KiB. Kunci input stream adalah Kode-A,
seed atau kunci keselamatan lokal sesuai format. Kunci database arsip
diturunkan dengan HKDF-SHA256, salt UUID arsip dan konteks
`kasir-backup-database-v2/<envelope>`. Database operasional tetap memakai
kunci SQLCipher instalasinya sendiri. Arsip tidak membawa kunci database
operasional, Kode-A, PIN plaintext, token Google atau rahasia Keystore.
Verifier PIN tetap bagian dari database toko.
[Tink Streaming AEAD](https://developers.google.com/tink/streaming-aead/aes_gcm_hkdf_streaming) ·
[RFC 5869](https://www.rfc-editor.org/rfc/rfc5869).

Header hanya memilih alur kredensial. Mengganti A dengan B mengubah AAD
dan tidak memberikan Kode-A. Ciphertext Aman tetap tidak dapat dibuka
melalui jalur Sederhana. Pembaca menolak kegagalan AEAD, pemotongan,
mismatch manifest, checksum atau skema, anggota yang tak sah, kegagalan
FK dan integritas SQLCipher maupun data bisnis sebelum pratinjau.
Pemegang file Sederhana portabel punya seed untuk membaca atau membuat
ulang arsip. AEAD mode B tidak membuktikan identitas pembuat terhadap
pemegang file. Kerahasiaan bergantung pada pengamanan file. Tidak ada
kunci universal, jaringan wajib atau password tambahan.

Format v1 A/B dan legacy Tink tanpa header tetap terbaca memakai AAD
dan derivasi lama. B v1 membutuhkan kunci pemasangan asal, tanpa
pembuatan kunci pengganti. Versi lama aplikasi tidak membaca format 2.
Pembersihan otomatis lokal dan Drive mempertahankan arsip historis,
termasuk arsip yang masih memiliki kunci valid. Bukti retensi yang disimpan
sebelum E.1a diperlakukan sebagai format 1. Pemilik yang pernah memilih B v1
harus menyetujui risiko baru sebelum pencadangan portabel. Pilihan dan
persetujuan lokal tetap terpisah dari mode arsip dan proses restore.

Selama mode pembuatan Sederhana aktif, bilah atas dan kartu mode di
**Backup & Google Drive** memakai rona merah lembut sesuai tema. Kartu
menampilkan **Backup Sederhana**, ikon privasi, dan **Pemulihan tanpa
kode. Jaga kerahasiaan file cadangan Anda.** Mode Aman memakai tampilan
normal dengan ikon perisai. Indikator mengikuti pilihan yang tersimpan,
termasuk setelah membuka kembali aplikasi atau mengubah tema. Pemilik
memberi persetujuan saat beralih ke Sederhana. Backup rutin, terjadwal dan Drive
memakai persetujuan yang tersimpan tanpa meminta dialog yang sama.

Pemulihan aktif wajib membuat salinan keselamatan sebelum promosi.
Kunci Backup Aman tujuan diprioritaskan. Bila tidak tersedia, impor
Aman dapat memakai Kode-A yang diberikan untuk salinan itu saja.
Impor tanpa Kode-A memakai salinan keselamatan `L2` yang terikat
pemasangan. Seed arsip masuk tidak digunakan untuk melindungi database
aktif lama. Kegagalan membuat salinan keselamatan menghentikan restore.
Workspace penyiapan kosong memakai berkas sebelumnya dalam jurnal promosi
untuk rollback.

## Histori dua mode backup · M5.7 sebelum E.1a

Backup Aman menjadi pilihan awal. Simpan kode A sekali melalui pengelolaan
kunci pemulihan. Arsip lokal, ekspor, dan salinan Drive tetap meminta kode A
ketika dipulihkan, termasuk saat pengaturan sedang memakai Backup Sederhana.
Kode A juga bisa dipindai memakai QR lembar pemulihan. Pemindaian memvalidasi
arsip dan menampilkan ringkasan. Penggantian data tetap menunggu persetujuan
dan autentikasi Pemilik.

Backup Sederhana membuat kunci acak 256 bit yang dibungkus Android Keystore
dan disimpan di penyimpanan privat pemasangan asal. Cadangan tetap terenkripsi
di penyimpanan lokal, ekspor maupun Drive. Kehilangan kunci pemasangan bisa
membuat salinan tidak dapat dipulihkan. Saat pemulihan aplikasi hanya membaca
kunci yang sudah ada dan tidak membuat pengganti.

Arsip baru memakai header ASCII `SKYBEE-KASIR/1/A` atau
`SKYBEE-KASIR/1/B` dengan newline. Header adalah kode B dan menjadi AAD
Tink AES-GCM-HKDF streaming. Mode dibaca untuk menampilkan alur yang sesuai,
kemudian diverifikasi melalui autentikasi arsip. Format legacy Tink yang tidak
memiliki header SkyBee memakai AAD legacy dan aturan kode A. Arsip dengan
header baru perlu SkyBee M5.7 atau lebih baru. Mode baru tidak
diterapkan ulang pada salinan arsip lama. Bukti retensi mengenali kunci yang
masih dapat diakses dari kedua mode. Jadwal serta consent Drive tetap terpisah
dari preferensi mode.


Addendum M5.1 schema13: tender/applied/change/debt immutable dan konfigurasi uang
cepat dipulihkan sebagai data, tanpa merekayasa tender pada sale lama. Draft raw
currency divalidasi setelah migration staging. space_maintenance dan kandidat
lokal dikosongkan saat restore; izin Google/biometrik/printer/notifikasi tetap
tidak dipulihkan sebagai otorisasi baru. Native backup suite terbaru membawa
tender overpay, config USD, metadata produk dan fakta lengkap pada Poco/DV;
lihat [bukti D/E/G](M51_CASH_REPORT_EXPORT_MAINTENANCE.md).

Status: implementasi/pemeriksaan berlangsung; lihat M5_TEST_REPORT. Google Drive adalah transport opsional, bukan sinkronisasi. Satu perangkat aktif per toko tetap berlaku.

## Recovery dan format

Tombol **Salin ke papan klip** tersedia saat kode baru/tersimpan ditampilkan pada aplikasi utama maupun paket uji, setelah masuk melalui PIN. Hasilnya 64 karakter heksadesimal huruf kecil tanpa spasi/tanda hubung. Penyalinan tidak mengganti kode, tidak menyimpannya atau mencentang konfirmasi salinan; pengguna tetap menyimpan salinan pribadi. Android menerima penanda sensitif pada clip; tampilan OEM tetap memerlukan pengujian perangkat. Aplikasi tidak membaca isi clipboard atau menulis nilai recovery ke log. Kolom recovery restore tetap menunggu Tempel/input pengguna.

Pada Kelola→Pengaturan→Backup, buat kode recovery acak256bit dan simpan salinan pribadi di luar perangkat; konfirmasi kode yang disimpan. Kode ini berbeda dari PIN/recovery PIN. Kode baru hanya untuk backup berikutnya; arsip lama tetap memerlukan kode lamanya. Tidak ada master key pengembang, kata sandi Google, client secret atau key DB perangkat lama di arsip.

Format 1 tanpa header adalah ZIP beranggotakan tetap `manifest.json`,
`database.db`, dan `logo.png` opsional dalam stream Tink
AES-256-GCM-HKDF 64 KiB dengan AAD `kasir-portable-archive-v1`.
Format 1 dengan header memakai header sebagai AAD. Keduanya memakai
SQLCipher dengan HKDF-SHA256 dari material pemulihan dan UUID arsip
(`kasir-backup-database-v1`). [Tink Streaming AEAD](https://developers.google.com/tink/streaming-aead).

Manifest mencatat format/schema/appversion/UUID/store/origin/UTC/currency/scale/zona toko dan SHA256/ukuran setiap anggota. Tidak memuat kode recovery/verifier/token. Verifier PIN berada hanya dalam DB terenkripsi sebagai bagian data penuh. Key dan consent Google tersimpan di Keystore/noBackup terpisah. Riwayat operasi dalam snapshot dapat memuat identitas akun pseudonim, tetapi tidak access/refresh token atau email consent lokal.

Snapshot diambil dengan writer gate melalui ekspor SQLCipher konsisten, divalidasi logis, lalu transport membaca arsip selesai. Tidak menyalin mainfile SQLite yang masih aktif/WAL secara buta. Buffer stream64KiB; HTTPchunk256KiB. Tidak memuat seluruh DB/ZIP ke RAM. Ruang kosong/disk I/O tetap bisa menggagalkan operasi; `.partial` tidak dinyatakan backup berhasil. Arsip baru dibaca/autentikasi ulang sebelum dikatalogkan.

## Lokal

Backup privat di dalam app belum merupakan salinan di luar perangkat. Pilih Ekspor untuk ACTION_CREATE_DOCUMENT melalui SAF; file hasil ditutup dan dibaca ulang untuk checksum. Cancel/provider gagal tidak dihitung sukses. Tidak memerlukan izin storage menyeluruh. Katalog lokal memakai keyset created_at/id; completed.json memungkinkan indeks artefak selesai dipulihkan setelah interupsi tanpa menganggap partial sebagai sukses. Jangan menghapus salinan luar aplikasi sebelum pengujian restore yang diperlukan.

## Pemulihan penuh

1. Masuk melalui PIN dan pilih berkas/versi Drive. Android dialog boleh mengunci Kelola; masuk melalui PIN lagi untuk melanjutkan pilihan tertunda.
2. Masukkan recovery code arsip, autentikasi/decrypt ke staging privat, tolak path/anggota ganda/ukuran tak aman/checksum/schema baru yang tidak dikenal. Migrasikan staging lama melalui jalur skema aplikasi dan verifikasi FK/integrity/rekonsiliasi.
3. Periksa metadata asal/waktu/currency/zona dan setujui penggantian seluruh data, termasuk draft lokal. Draft dari backup mengikuti isi backup, bukan digabung dengan draft aktif.
4. Safety backup terenkripsi dari data aktif WAJIB berhasil. Lease maintenance menahan writers dari snapshot safety hingga promosi. Pemilihan kunci mengikuti kontrak E.1a di atas.
5. Database staging diekspor ulang dengan key instalasi tujuan. Logo harus tersedia sebelum DB mengarah kepadanya. Durable journal/previous memungkinkan rollback sebelum commit atau penyelesaian sesudah commit. File lama tidak dibuang sebelum verifikasi.
6. Scope/session/navigator direset. PIN setelah restore berasal dari backup; recovery archive tidak otomatis membuka Kelola. Audit lama/relasinya dipertahankan, identitas instalasi aktif baru ditunjuk eksplisit.

Tidak mengimpor consent/token Google atau penerimaan dokumen legal sebagai izin instalasi sekarang. Backup otomatis/notifikasi/pilihan printer dan antrean cetak direset; tidak auto-print/auto-upload. Sambungkan dan setujui kembali integrasi yang dibutuhkan. Riwayat finansial penuh, harga/HPP snapshot, batch, supplier, pembayaran/alokasi/reversal, pengaturan dan logo harus diverifikasi sesuai matriks.

## APK transfer .skybee

Build khusus ARM64 dapat menyertakan arsip Android `.kasirbackup` terenkripsi
yang diekspor dari perangkat asal. Aktifkan definisi
`KASIR_SKYBEE_DEMO=true` dan `KASIR_SKYBEE_TRANSFER=true`, serta berikan
path absolut arsip melalui `SKYBEE_TRANSFER_ARCHIVE`. Arsip berasal dari
backup SkyBee yang telah selesai. APK memuat arsip tersebut tanpa kode
pemulihan atau kunci Android Keystore.

Pada perangkat tujuan, selesaikan penyiapan lokal bila diminta. Buka
**Pengelolaan → Pengaturan toko → Perangkat, Data & Keamanan → Backup &
Google Drive → Pulihkan backup**, lalu pilih **Gunakan backup dari APK
ini**. Masukkan kode pemulihan backup asal dan pilih **Validasi arsip**.
Periksa pratinjau, setujui penggantian data, lalu konfirmasi **Pulihkan
backup** dengan PIN Pemilik tujuan. Setelah pemulihan, masuk dengan PIN
Pemilik dari data asal. Biometrik dapat diaktifkan ulang di perangkat
tujuan.

Pemulihan mengikuti jalur standar untuk integritas arsip, kode skema,
cadangan keselamatan dan penggantian database. Hubungan perangkat,
biometrik dan otorisasi Google disiapkan ulang. APK transfer ditujukan
untuk penerima yang diberi izin atas isinya. Bagikan kode pemulihan
melalui saluran terpisah.

## Batas dan recovery gagal

### Jadwal adaptif M5.10.1

Di **Pengaturan toko → Perangkat, Data & Keamanan → Backup & Google Drive → Google Drive**,
Pemilik menetapkan waktu harian zona toko dan batas penundaan 1–3 jam.
Bawaan 21.00 dengan batas 3 jam berarti deadline 00.00 hari berikutnya.
Pemilik mengelola mode, persetujuan Drive dan switch otomatis.

Di layar aman, Pemilik dan Kasir dapat menekan **Cadangkan sekarang**
atau **Tunda 1 jam** tanpa PIN untuk jadwal yang telah disetujui Pemilik.
Menutup dialog juga menunda dengan pemberitahuan. Tunda pada pukul 23.30
berakhir pukul 00.00 untuk jadwal contoh. Status bersama tetap berlaku
saat berpindah peran, keluar aplikasi, atau perangkat dinyalakan ulang.

Pada deadline atau setelah memilih mulai, backup menunggu checkout aktif
mencapai batas aman. Checkout baru memakai antrean lease database yang
sama, termasuk perubahan stok dari klien LAN. Banner membedakan
snapshot dan penyelesaian arsip. Checkout yang mengantre menampilkan
status tunggu, lalu dapat diteruskan saat lease sumber selesai.

WorkManager menjalankan jadwal saat aplikasi di latar belakang dan
syarat eksekusi terpenuhi. Waktu aktual ditentukan Android dan konektivitas.
Unggahan manual yang terverifikasi ke akun tujuan yang sama dapat
memenuhi jadwal. Cadangan lokal dicatat pada riwayat lokal.

Backup Drive otomatis memakai budget maksimal tiga percobaan per target
dan generasi consent dalam Keystore. Kegagalan sementara mendapat backoff
minimum 15 menit. Batas percobaan tercatat tanpa mengubah keberhasilan
terakhir. Kegagalan otorisasi memerlukan tindakan Pemilik dan worker
berjalan tanpa dialog. [Penerimaan M5.10.1](M5101_FINAL_REPORT.md).

Keystore hilang bukan kasus yang dapat diselesaikan dengan mengganti PIN. Error storage mempertahankan DB. Safety/promotion error tidak boleh dipresentasikan sebagai sukses atau sebagai rollback tanpa memeriksa jurnal. Restore lintas key pada satu sandbox bukan uji lintas perangkat; native roundtrip awal DV membuktikan subset berisi data, sedangkan fault terbaru/perangkat lain/Drive nyata masih tercatat terpisah.

Checkpoint16Oktober19:10: lintas perangkat nyata DV→Poco1+1PASS/18digest/key instalasi berbeda/safety/relock. Tes terpisah DV source/target directory berbeda1PASS58s mencakup logo terisi+relokasi path, sale/payment reversal, WAL, writer bersamaan, safety dan stale intent. Fault restore4PASS. Ini bukti fixture native pada domain teruji, bukan SAF fisik/Drive nyata/power-loss. Histori/batas lain tetap pada M5_TEST_REPORT.


Catatan fixture M5 17Oktober2026: atas permintaan pengguna, build KASIR_INTEGRATION_TEST=true menampilkan teks pada input recovery backup/konfirmasinya, tetap dalam PIN gate. Build biasa tetap masked. Jangan menangkap/log/menyalin recovery aktual ke bukti pengujian; gunakan kode publik sintetis untuk otomatis. Inspeksi gagal tidak boleh menyisakan preview terdahulu; pesan kode/arsip tidak valid atau tidak dapat dibaca bukan bukti pasti kunci salah dan tidak melakukan restore. C23 validasi source/native/manual terbaru lihat M5_ARCHIVE_REJECTION_C23.md.


**C27 siap uji clipboard manual, 18 Oktober 2026:** tombol Salin tersedia pada kode baru/tersimpan dalam PIN gate, termasuk aplikasi utama; hasil canonical64hex tanpa spasi/tanda hubung, tidak rotasi/simpan/auto-confirm. Native Android foreground menandai clip sensitif; feedback ID/EN tanpa kode. Host38PASS124s (focused4 subset), analyzerNoissues22,3s/JVM11PASS; Poco6PASS focused recovery UI; DV 6PASS focused recovery UI; prior APK/default hashes and awake restored/read back. Tes otomatis memakai sink clipboard tiruan, tidak membaca/menimpa clipboard OS. Build ordinary/fixture/bridge verified universal/min24/ikon/16KiB/licenses/signature/negative guard; ordinary tidak dipasang. Audit post_drive_upload before/after masing-masing1PASS: semua tabel dan4arsip sama pada interval pembaruan baru, satu run sukses/account cocok, policy connected/autoOff/digest sama, fakta2sale/stok/HPP/integrity/FK/legacy/ordinary/public2exports sesuai. C27 installed SHA cocok dan startup own cashier/0marker pada buffer diperiksa. Kontrol otomatis Off. D-MAN07 sebelum update tetap PASS reported; download/validasi perlu diulang dengan tombol Salin. Clipboard/paste OEM dan actual Drive restore belum lulus. OriginalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. Detail [C27](M5_RECOVERY_CLIPBOARD_C27.md).**

Ledger: C:\Users\ACER\Documents\Proyek\kasir_app\codex-kasir-kit\docs\evidence\m5-20261016\poco-recovery-copy-update-1792312363867\update.json

**C27 hasil klarifikasi dan penutupan probe publik, 18 Oktober 2026:** Salin/Tempel canonical PASS manual reported. Pengguna menjelaskan kode yang terlihat adalah teks64hex di halaman setelah Tampilkan kode tersimpan; penetapan FAIL preview sebelumnya dikoreksi, histori disimpan. Redaksi panel Android tetap UNVERIFIED, bukan bug aplikasi/OEM terbukti. Probe memakai handler native produksi dan contoh publik; tiga flag ownLabel/sensitive/plainTextMime true pada laporan pengguna dan log PID sendiri. Tidak membaca payload clipboard/kode recovery atau membuka SQL. APK C27 kembali dengan SHA persis;12hash DB/sidecar ordinary+defaultfixture+campaign sama pada interval probe. Kontrol otomatis Off. Berikut D-MAN07R pilih ulang arsip Drive, Salin/Tempel dengan tombol baru lalu Validasi metadata; belum restore. OriginalAPK6/closing kampanye pending; M5 belum selesai/M6 tidak dimulai. [Bukti klarifikasi/probe](evidence/m5-20261018/c27-public-preview-user-report.json).**

**Restore Drive: audit native PASS, 18 Oktober 2026:** Poco1kasus unik PASS25s; kelima arsip terautentikasi,23tabel bisnis/struk/integrity/FK/SQLCipher/envelope/rekonsiliasi dan logo sesuai; snapshot unggahan berstatus running/katalog3, safety terbaru memuat run sukses/katalog4 sebelum swap, live run/Drive/jadwal/default device bersih. Seluruh fingerprint live tetap selama inspeksi setelah autentikasi fixture yang didokumentasikan. First1FAIL16s dipertahankan: pembanding memakai checkpoint C27 untuk3arsip lama; log membuktikan hanya dua tabel draft berbeda dan semua23tabel cocok checkpoint historisnya. Ini kesalahan tes diperbaiki, bukan bug/repair database aplikasi. Analyzer final No issues8,7s; ordinary/sidecar dan2ekspor publik sama, APK C27 kembali hash persis; legacy baseline dicek pada awal audit. Kontrol otomatis Off; M5 belum selesai/M6 tidak dimulai. Berikut sambungkan ulang akun uji untuk consent/jadwal otomatis, jangan unggah/aktifkan sebelum instruksi. OriginalAPK6/closing pending. [Laporan](M5_DRIVE_RESTORE_VALIDATION_20261018.md), [hasil](evidence/m5-20261018/drive-restore-audit-results.json).**


## Fakta harga M5.10

Cadangan workspace skema 66 memuat kategori harga pelanggan, penautan
member, tier grosir, versi dan cakupan promo, kutipan draf dan snapshot
alokasi jual. Pemulihan memeriksa rekonsiliasi nominal dan retur sebelum
promosi workspace. Workspace asal skema 65 bermigrasi secara aditif dan
mempertahankan promo persentase serta grosir lama. Ekspor katalog M5.9
tetap memakai field yang didukung. Gunakan backup workspace untuk
memindahkan aturan dan alokasi historis.
