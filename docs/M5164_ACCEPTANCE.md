# M5.16.4 · Regresi dan kesiapan rilis internal · OPEN

Baseline `8205e64`, aplikasi `0.5.16+78 / V84` dari `03ff3d1`. Commit
`8205e64` dari Pemilik disinkronkan dengan fast-forward. Batas rilis
tetap internal. Paket mandiri +78 saat ini menjadi pembanding.

| Tahap | Risiko | Cakupan dan bukti awal | Gerbang aktif |
| --- | --- | --- | --- |
| A | P0 · Uang, stok dan idempotensi | Oracle M5.16.1/2, suite kebijakan dan snapshot | Oracle menyeluruh, variasi deterministik, ledger, laporan, restore dan checkout sesudahnya |
| B | P1 · Lease ekspor CSV panjang | M5.16.3 mengukur ekspor dan overlap agregasi | Ukur checkout dan backup ketika ekspor CSV sedang berjalan, batal dan validasi snapshot |
| C | P0 · Backup dan pemulihan | Mode Aman/Sederhana serta snooze 21.00–00.00 diterima pada V84 | Ulangi jalur risiko yang terdampak pada fixture, termasuk deadline, kegagalan dan generasi |
| D | P0/P1 · Otorisasi dan rilis | PIN, role, gate, LAN dan pengecekan rilis terdahulu | Uji denial dan rekonsiliasi audit privasi tanpa mencatat isi rahasia |
| E | P1 · Perangkat dan LAN | DV8910, Realme C11 dan Poco F6 memakai paket integrasi | Regresi otomatis tiga perangkat dan LAN terarah |
| F1 | P1 · Dokumen preset | Layar lama membandingkan 19 baris dan bisa membuka situs | PDF lokal ID/EN dari dua entrypoint, diverifikasi dari default profil |
| F2 | Aksesibilitas | Tujuh titik semantik di Poco F6 teramati. Satu asersi Flutter belum terselesaikan. | Pemilik mengizinkan penutupan tanpa partisipasi manual TalkBack tambahan. Ucapan aktual tetap dilaporkan sesuai bukti. |
| F3 | P1 · Cetak barcode gap | Kertas label telah dipasang. Dukungan TSPL GAP printer belum terkonfirmasi. | BLOCKED · Uji 1 lalu 3 label dan pemindaian menunggu bukti dukungan printer. |
| G | P0/P1 · Instalasi, migrasi dan paket | V84 dan artefak +78 terverifikasi | Hasil kandidat, tiga ABI, alignment, penandatanganan dan satu pemasangan sesudah penutupan |
| H | Bukti dan penutupan | Matriks dan bukti historis dipertahankan | Rekonsiliasi dokumen, commit dan verifikasi GitHub |

Pemilik menunda soak mandiri 2 jam dan M5.5 satu sif 8 jam. Keduanya
`DEFERRED_BY_OWNER` dan bukan gerbang penutupan. Bukti sif M5.5 tetap
belum terverifikasi. Uji manual fitur dibatasi ke Poco F6. M5.17, M5.18
dan M6 belum dimulai.

Pemilik sebelumnya menunda uji fisik label gap. Pemilik kemudian
mengonfirmasi bahwa gulungan label sudah dipasang dan melaporkan ukuran
50 × 40 mm, margin liner 1 mm tiap sisi, dan gap 2 mm. Sumber spesifikasi
MP-581RL mencantumkan ESC/POS dan deteksi black mark. Dukungan TSPL GAP
masih belum terbukti. Pemilik menegaskan gerbang cetak fisik tetap wajib
dan akan menyediakan dokumentasi printer. Tidak ada job fisik yang dikirim.
[Spesifikasi MP-581RL dari Riau Barcode](https://riaubarcode.com/produk/printer-thermal-mini-iware-mp-581rl-usbbluetooth/).
Rongta mendokumentasikan nama perangkat RPP02N dengan area cetak 48 mm,
384 dot dan ESC/POS. Alias Bluetooth pada riwayat profil Iware memberi
petunjuk identitas, sementara kemampuan unit Iware tetap memerlukan bukti
model/firmware yang cocok. [Spesifikasi RPP02N dari Rongta](https://www.rongtatech.com/rpp02n-58mm-thermal-mobile-printer-mini_p32.html).

Uji gap menjadi prioritas. Fixture `m5164_gap_label_test.dart`
memeriksa perintah halaman 50 × 40 mm, `GAP 2,0`, batas cetak, dan
ZXing Code128 dari raster TSPL yang sebenarnya. Printhead sintetis
432 dot menerima 400 dot yang diperlukan. Profil historis 384 dot
menolak lebar 50 mm sesuai validator. Ukuran bidang putih dan liner
serta kapasitas cetak unit akan dicocokkan sebelum memilih profil fisik.

Dekode native Code128 lulus pada [DV8910](evidence/m5164/gap-raster-dv.json),
[Realme C11](evidence/m5164/gap-raster-realme.json), dan
[Poco F6](evidence/m5164/gap-raster-poco.json). Setiap uji juga
memverifikasi pelepasan `FLAG_SECURE` saat jendela fixture tetap fokus
dan kecocokan sidik jari paket terlindungi. Uji host tambahan mencakup
renderer label, onboarding, dan Wi-Fi Direct dengan 22 tes lulus.
Dekode membaca raster secara langsung, tanpa kamera atau Bluetooth.

## A · Oracle toko sintetis

`m5164_store_oracle.dart` menjalankan penerimaan 10 × Rp6.000 atas utang
pemasok, penjualan 4 × Rp10.000 dengan pembayaran Rp15.000 tunai dan
Rp5.000 transfer, sisa kasbon Rp20.000, pelunasan Rp8.000, retur layak
jual satu unit dan pengeluaran satu unit rusak. Hasil yang diperiksa
mencakup omzet Rp30.000, HPP Rp18.000, laba kotor Rp12.000, rugi stok
Rp6.000, hasil usaha Rp6.000, kasbon Rp2.000, utang pemasok Rp60.000,
enam unit senilai Rp36.000, tunai Rp23.000 dan transfer Rp5.000.
Fixture juga memeriksa retry checkout, pelunasan, retur dan pengeluaran,
jurnal seimbang, integritas dan FK, laporan operasional serta nilai CSV
laporan bisnis. PDF bisnis diperiksa sebagai keluaran dokumen pada
snapshot laporan yang sama. Windows dan Chromium lulus skenario eksak.

Uji host `m5164_store_oracle_test.dart` juga menjalankan 384 partisi retur
dengan seed `5164`. Pembagian pembanding memakai akumulasi sisa per unit.
Jumlah seluruh retur sama dengan nilai asal. Bukti ini menguji pembagian
integer dan melengkapi oracle jurnal pada transaksi sebenarnya. Seed
`516401` menambah 384 variasi dana tunai/nontunai, pembulatan, kembalian,
kasbon, konversi kemasan, nilai stok residual dan penolakan unit berlebih.

## B · Lease CSV histori

Pada baseline +78, checkout yang diajukan setelah halaman CSV pertama
memerlukan 63,00 detik pada Poco F6 dan 58,58 detik pada Realme C11.
Antrean proses masing-masing 61,99 dan 57,63 detik. Percobaan DV8910
terputus sebelum marker akhir. Kandidat awal +79 melepas lease sumber
sesudah mengekspor salinan SQLCipher. Checkout pada fase penyusunan
berlangsung dalam 0,47 detik di DV8910 dan 1,15 detik di Poco F6.
Akumulasi lease laporan masih 8,33 dan 4,81 detik. Angka tersebut
mencakup penyalinan snapshot dan pemeriksaan otorisasi singkat. Uji ini
belum mengukur checkout yang diajukan saat penyalinan snapshot dimulai.
Koneksi USB Realme C11 terputus pada tahap kandidat. Satu sampel di
setiap perangkat tidak menetapkan p95. Ambang tetap mengikuti dokumen
M5.16.3. [Sampel teredaksi](evidence/m5164/csv-checkout-overlap.json).

Pada pengulangan tiga alur di DV8910, checkout commit ketika CSV sedang
disusun. Penjadwal lalu menangkap database yang memuat checkout tersebut.
Arsip selesai diverifikasi sebelum CSV siap. CSV tetap berisi snapshot
lama dengan 31.127 baris. Durasi checkout sampel ini 1,24 detik, di atas
angka gerbang 1,20 detik untuk ARM32. Ini satu sampel overlap, sehingga
bukan persentil penerimaan. CSV selesai dalam 131,28 detik dari pengajuan
ekspor. Jadwal cadangan memakai waktu sintetis dan arsip SQLCipher nyata
tanpa koneksi Drive. [Bukti DV8910](evidence/m5164/csv-backup-dv.json).

## C–E · Restore, akses dan perangkat

Suite host lanjutan meliputi M5.16.1, M5.16.2, otorisasi, LAN dan
empat suite label. Sebanyak 71 tes lulus. Audit Windows mencakup
kegagalan dan retry checkout, pemisahan akses, konflik LAN, migrasi serta
validasi encoder, media dan antrean label. Bukti LAN ini memakai fixture
sintetis dan tidak membuktikan satu sif perangkat fisik.
Suite host tambahan untuk metadata, retensi, pemulihan upload, staging
impor dan workflow lulus 29 tes. Provenance 106 berkas vendor KDF dan
lisensi APK cocok. Audit generator lokalisasi lulus 18 tes.

DV8910 (AX810, DV8947-KIX, Android 11) mengalami SIGSEGV pada percobaan
profile oracle lengkap. Ulang debug ARM32 berhasil melewati oracle,
pembatalan/galat I/O/penguncian ekspor, penolakan arsip salah dan
verifikasi fakta sesudah restore Aman serta Sederhana. Checkout setelah
restore menolak fixture yang tidak memberi komposisi laci. Koreksi
uji memasok komposisi tunai yang sesuai kontrak. Fixture retry terjaga,
UID tetap, dan kamera CCTV bukan bagian pengujian. Nilai stay-awake
sementara pada uji debug dikembalikan dan terbaca `0`.
Ulang akhir lulus, termasuk checkout setelah restore. [Bukti DV8910](evidence/m5164/restore-dv.json).

Realme C11 menyelesaikan pengukuran baseline. USB sempat terputus pada
pengujian kandidat awal dan tersedia lagi untuk pengulangan terarah.
Checkout overlap selesai dalam 1,116 detik. Arsip otomatis terverifikasi
sementara CSV masih disusun. Uji kinerja sesudah beban, 20 sampel per
metrik, lulus. P95 barcode 450,849 ms, Quick 433,480 ms, Scoped
415,754 ms, checkout 740,140 ms, penerimaan 599,220 ms dan umpan balik
182,722 ms. [Overlap](evidence/m5164/csv-backup-realme.json) ·
[Distribusi](evidence/m5164/checkout-realme.json). Oracle native dan
checkout setelah restore kedua mode juga lulus. [Bukti restore](evidence/m5164/restore-realme.json).

Poco F6 menyelesaikan overlap CSV kandidat awal. Paket manual terisolasi
terpasang dan membuka onboarding. Hash berkas paket biasa dan paket
mandiri yang diperiksa runner sama sebelum dan sesudah pemasangan fixture.
Oracle, penolakan dua arsip, tiga jalur kegagalan CSV, kedua moda restore
dan checkout setelah restore lulus. [Bukti restore Poco](evidence/m5164/restore-poco.json).

Uji fisik LAN DV8910–Realme memakai dua paket integrasi dengan peran
Host/Pemilik dan klien Gudang. Percobaan pertama berhenti pada relay
ADB sebelum undangan tersedia. Setelah memperbaiki penerusan kode
keluar ADB, percobaan kedua ditolak oleh pemeriksaan foreground Host.
Fixture berikutnya menampilkan jendela tes dan memeriksa fokus sebelum
memulai host. Uji lulus pada DV8910 sebagai Host dan Realme C11 sebagai
Gudang. Retry sesudah hilang respons mempertahankan satu penerimaan.
Setelah checkout, Gudang membaca enam unit dengan nilai stok Host
Rp18.000. Pencabutan akses menolak pembacaan berikutnya.
[Bukti tahap LAN](evidence/m5164/lan-dv-realme.json).

## G · Artefak dan pemasangan

Paket mandiri internal +79 dibangun dalam mode debug sesuai guard repo.
Pemeriksaan lokal cocok untuk `com.example.kasir_app.skybee`, versi,
sertifikat pengembangan yang telah dipakai, tiga ABI, alignment ZIP
16 KiB, alignment segmen ELF 16 KiB dan byte PDF bawaan. Guard mandiri
menolak mode profile dan release. Pemasangan +79 menunggu penutupan;
paket +78 yang telah diaudit menjadi versi mandiri pada Poco F6.
[Bukti APK mandiri](evidence/m5164/standalone-apk.json).

Build release biasa sempat gagal karena registrant yang dipakai ulang
setelah build integrasi. Build normal dari worktree bersih `454fd49`
berhasil. `com.example.kasir_app` release memakai konfigurasi signing
internal, berisi tiga ABI dan memenuhi pemeriksaan ZIP, ELF serta PDF
yang sama. Tidak ada pemasangan APK biasa. Pemeriksaan alignment
mengikuti [panduan Android](https://developer.android.com/guide/practices/page-sizes).
[Bukti APK biasa](evidence/m5164/ordinary-apk.json).

## F1 · PDF preset

`store_mode_pdf_catalog.dart` membaca ARB, `StoreProfileValues.defaults`,
nilai pembanding historis, dan default dari modul Keuangan/Laporan/
Analitik/Investor. Keputusan independen diberi status tersendiri.
`generate_store_mode_pdf.py` membangun dua PDF deterministik, masing-masing
61 baris, empat mode dan lima halaman, beserta salinan tertanam untuk Web.
Audit lanjutan memisahkan default aset/pinjaman dari default transaksi
keuangan manual dan mencantumkan Pencarian Mendalam serta distribusi Investor.
`--check` memverifikasi kesegaran keduanya. Teks setiap halaman berhasil
diekstrak dan 10 halaman diperiksa visual dengan Poppler. Sumber website
historis tetap tersedia untuk pemeliharaan repo.

Android memakai URI `content://` sementara dengan izin baca terbatas.
Tanpa penampil, pengguna dapat memilih simpan lokal. Web memakai bytes
tertanam sehingga permintaan download pertama dari aplikasi yang sudah
dimuat tidak membutuhkan jaringan. Pada Windows, tindakan memakai asosiasi
PDF sistem. Repo menyediakan uji Windows host dan belum memiliki runner
aplikasi Windows.

Sebanyak 16 tes host tambahan lulus untuk empat preset, reset,
simulasi, dan regresi hierarki pengaturan serta pintasan kasir.

## F2 · TalkBack pada Poco F6

Pemilik mengonfirmasi TalkBack aktif. Bilah navigasi Tombol dan fokus
aksesibilitas berwarna hijau pada pilihan bahasa ID dan tombol
**Bandingkan mode operasional** terlihat saat onboarding fixture. UI
hierarchy mengenali tombol dengan label benar, aktif dan dapat difokuskan.
Tangkapan fokus belum menampilkan teks overlay ucapan. ADB menolak
injeksi input keyboard dan sentuhan karena
izin `INJECT_EVENTS`. Pengujian meminta bantuan Pemilik hanya untuk
aksi yang tidak bisa diotomatisasi dengan izin perangkat yang tersedia.
Aktivasi tombol memunculkan pemilih aplikasi Android dengan
`ACTION_VIEW`, MIME `application/pdf`, dan URI FileProvider paket
integrasi. Tampilan dokumen setelah memilih penampil dan ucapan nyata
terbukti sebagian. Pemilik mendengar “penyiapan disembunyikan saat
popup aktif” ketika tombol membuka pemilih Android, lalu “memuat” pada
Firefox. Hierarki aksesibilitas Firefox memperlihatkan judul Indonesia,
teks bagian dan halaman. Ucapan sesudah “memuat” belum dapat dipastikan
karena lingkungan Pemilik ramai. Overlay ucapan belum teramati.
Tombol Kembali mengembalikan penyiapan pada mode yang sama. Fokus hijau
berpindah ke judul **Penyiapan toko**, sehingga tombol perbandingan perlu
difokuskan kembali sebelum diaktifkan.

Atas permintaan Pemilik, navigasi lanjutan dijalankan dari fixture Flutter
yang memeriksa semantik saat TalkBack tetap aktif. Fixture menggerakkan
layar di dalam aplikasi dan tidak mengubah layanan aksesibilitas Android.
Tangkapan layar hanya dibuat ketika paket integrasi berada di depan.
Pengujian semantik dipisahkan dari verifikasi ucapan TalkBack yang aktual.
Percobaan otomatis pertama menjangkau enam titik semantik. Foto fixture
memperlihatkan indikator **Waiting for database access…** dan tombol
pembayaran nonaktif. Tes mengulang pencarian dan pembayaran sampai
commit. Asersi locale dan pencocokan label struk diperbaiki pada fixture
sesudah percobaan pertama. Overlay ucapan belum terlihat pada tangkapan.
Ulang otomatis mencapai ketujuh titik semantik dan memotret semuanya,
termasuk konfirmasi penjualan. Suite tetap gagal satu kasus karena
Flutter melaporkan `Expansible` meminta rebuild saat build. Penyebabnya
masih perlu dilacak. Tidak ada ANR atau crash. Paket integrasi dihentikan
oleh runner, dan fingerprint paket terlindungi tetap cocok.
[Bukti runner Poco](evidence/m5164/talkback-poco.json).

Pemilik telah menonaktifkan TalkBack dan mengecualikan partisipasi
manual tambahan sebagai syarat penutupan. Hasil fisik dan hasil semantik
di atas dipertahankan sesuai bukti. Pengecualian ini tidak mengubah
asersi Flutter yang gagal atau ucapan yang belum teramati menjadi lulus.

## Cara reproduksi

- Host utama memakai `test/m5164_store_oracle_test.dart`,
  `test/m5164_store_mode_pdf_test.dart`, `test/m53_onboarding_widgets_test.dart`,
  `test/m5101_backup_scheduler_test.dart` dan `test/m51_report_export_test.dart`.
  Sebanyak 31 tes lulus. `flutter analyze --no-pub` bersih. Audit
  lokalisasi mempertahankan 245 ID R-series asli.
- Fixture Web `integration_test/m5164_store_oracle_web.dart` memakai flag
  `SKYBEE_M5164_WEB_FIXTURE=true`, penyimpanan browser terisolasi, dan
  server lokal. Hasil membandingkan salinan PDF yang tertanam dengan aset
  build. Dua bahasa dan oracle eksak lulus di Chromium. Setelah seluruh
  aplikasi dimuat, jaringan dinonaktifkan di browser fixture. Penekanan
  tombol mengunduh PDF ID yang identik dengan aset build.
  Jalankan `node tools/verify_m5164_web.mjs` sesudah build fixture lokal.
- Build native memakai `tools/test_android.ps1 -PrepareOnly`. Profil CSV
  memakai `integration_test/m5163_report_profile_test.dart` dengan
  `KASIR_M5164_CSV_OVERLAP=true`, `KASIR_PERFORMANCE_FIXTURE=true` dan
  `KASIR_FIXTURE_BACKGROUND_PAUSED=true`. Flag
  `KASIR_M5164_SCHEDULED_CSV_OVERLAP=true` menambah jalur backup otomatis
  dengan pembungkus Drive sintetis. Fixture V84 untuk oracle dan arsip
  memakai `integration_test/m5164_release_test.dart`.
- PDF menggunakan Flutter dan `reportlab==4.4.10`. Jalankan
  `python tools/generate_store_mode_pdf.py --check`. Berkas PDF memakai
  atribut Git biner agar nomor offset dan byte tetap identik antar host.

## Pekerjaan tersisa

M5.16.4 tetap **OPEN**. Gerbang F3 menunggu dokumentasi model dan firmware
yang mengonfirmasi TSPL GAP dan lebar cetak. Sesudah profil cocok,
cetak satu label, verifikasi hasil dan pindai Code128, lalu uji tiga
label. Cakupan ucapan TalkBack dan asersi Flutter tetap tercatat pada F2.
Pemasangan +79 menunggu penutupan resmi.
