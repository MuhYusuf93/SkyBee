# M5.13.1 · Hierarki dan Pencarian Cepat Pengaturan

Basis implementasi lokal dan GitHub adalah `e991bec97bf4fdaacef9314a6b529e9c6659d5ab`,
M5.13 pascapenutupan pada 0.5.13+55. Kandidat M5.13.1 memakai
**0.5.13+56 / skema 71**. Penomoran build mengikuti seri versi aplikasi
0.5.13. Basis data tidak memerlukan migrasi. Source aplikasi yang dibangun
berada pada `76de539a8fbbbdc061c33a860c23ce8cfc087fde`, setelah
checkpoint `da0115f`. Commit penutupan menambah bukti dan retest host
tanpa mengubah source aplikasi.

## Fase A · Hierarki dan sumber konfigurasi

| Urutan | Kelompok | Kontrol, tujuan dan sumber |
| --- | --- | --- |
| 1 | Toko & Operasional | Mata uang terkunci sesuai data, nama, alamat/kode pos, kontak, zona dan wilayah telepon berada pada form identitas. Logo Android memakai aset store melalui layanan logo yang sama. Profil toko memakai opsi, perbandingan, simulasi dan pratinjau yang berlaku. Pola pengelolaan membuka editor peran dengan dependensi stok dan PIN. |
| 2 | Kasir & Pembayaran | Pintasan memakai preferensi UI yang sama. Nominal uang cepat mengikuti mata uang aktif dan menulis daftar yang sama melalui otorisasi Pemilik. Bayar tetap memiliki jalur Kasir. Metode pembayaran membuka master dan pemilih instrumen untuk gambar QRIS serta MDR. Biaya admin, pencatatan kas dan pembulatan tetap editor terpisah. |
| 3 | Katalog & Stok | Pelacakan stok memakai pratinjau konflik yang berlaku. Fitur katalog memakai opsi profil untuk kategori, supplier, rak, barcode, kelompok, ukuran, kemasan, biaya, stok awal, kedaluwarsa dan garansi. Tampilan form mengatur ringkas/lengkap dan isian wajib. Opname lanjutan dan tagihan/retur supplier memakai proposal profil. Peringatan persediaan mengatur hari kedaluwarsa dan membuka peringatan turunan. Stok minimum produk tetap di form barang. |
| 4 | Harga & Promo | Editor fokus memakai revisi dan proposal profil yang sama untuk grosir manual, promo lama dan tujuh opsi harga adaptif. Peringatan harga rendah tetap memakai ambang jual nominal per mata uang. Editor harga SKU dan promo berada di menu operasional. |
| 5 | Pelanggan & Loyalitas | Wajib menghubungkan member dan identitas pelanggan Kasbon membuka kontrol yang sudah ada. Editor loyalitas menyimpan poin dan tier secara independen. |
| 6 | Struk & Printer | Isi struk menyimpan ucapan dan visibilitas dalam satu transaksi CAS terpisah dari identitas. Pratinjau memakai draf. Kebijakan struk mengikuti dukungan platform. Pemilik dapat memilih printer Bluetooth/USB dan profil label tersimpan. Form profil label memakai editor dan validasi yang sama tanpa barang maupun pekerjaan cetak. Detail barang tetap membuka jalur cetak produk. |
| 7 | Perangkat & Tampilan | Bahasa memakai LocaleProvider yang sama dengan menu publik. Tampilan dan umpan balik memakai preferensi perangkat. Notifikasi memakai satu sakelar global bersama peringatan supplier, tanpa nilai baru atau izin otomatis saat membuka pengaturan. Host LAN dan pemberitahuan platform tetap memakai editor yang berlaku. |
| 8 | Data & Keamanan | Backup Android membuka mode Aman/Sederhana, file lokal, restore, Drive, jadwal, retensi, dan status pemulihan. Web membuka cadangan workspace. Keamanan membuka sesi, PIN/kode pemulihan, biometrik Android serta kunci dan buka blokir sesuai kemampuan yang berlaku. |
| Terpisah | Tentang SkyBee dan Zona bahaya | Versi tampil di Tentang. Reset membuka rute konfirmasi yang dijaga, dengan pemberitahuan dukungan platform. |

Seluruh kelompok mulai tertutup. Tur pola pengelolaan tetap membuka
kelompok pertama saat diperlukan. Kunci form tidak memakai PageStorage
untuk status ekspansi. Draf Identitas tetap berada pada rute yang sama.
Perubahan fokus pada profil memanggil pratinjau dan penerapan atomik yang
sama. Preferensi opsional yang menjadi prasyarat opsi lain tetap mengikuti
validasi profil. Navigasi footer tidak menyimpan nama atau alamat.
Profil printer/perangkat lama serta struk historis memakai fakta asal.

[Inventaris 127 ID dengan jalur ID/EN, tujuan, sumber dan syarat](M5131_INVENTORY.md).

## Fase B · Indeks dan preferensi lokal

Registry `settings_registry.dart` menyimpan ID, induk, label dua bahasa,
alias, target dan syarat platform/skema. `settings_destinations.dart`
menghubungkan rute asli. Editor memakai bagian fokus atau anchor dengan
kunci tetap. Jika harus memilih instrumen atau printer, pencarian membuka
pemilih yang benar dan keputusan tetap milik Pemilik.

Indeks dibangun sekali per rute. Daftar istilah, prefix, frasa dan
postings memeringkat label/alias eksak, bukti penulisan sebagian,
gabungan token, substring, kemudian typo. Pencocokan jarak edit dibatasi
oleh panjang istilah. Hasil maksimal 12 dan memakai label/jalur bahasa
aktif. `rest`, `tore`, serta `restroe` menemukan pemulihan. Reset
membutuhkan istilah eksplisit. Hasil tidak berisi nilai pengaturan atau
rekaman bisnis. Form yang sama dipertahankan saat mencari. Back dari
target inline memakai entri lokal dan mengembalikan hasil serta posisi.

Riwayat adalah tiga kueri berhasil terbaru pada preferensi lokal
instalasi/workspace. Data riwayat tidak masuk arsip atau basis data toko.
Hanya kiriman atau pilihan yang sah yang dicatat. Input kosong dan fokus
menampilkan saran. Menghapus input berbeda dari tindakan Hapus riwayat.

## Bukti penerimaan

M5.13.1 **CLOSED** pada 19 Desember 2026. Gerbang penerimaan lulus
pada build 0.5.13+56 / skema 71, termasuk pemasangan dan audit startup
pada Poco F6.

| Gerbang | Bukti dan cakupan |
| --- | --- |
| H01, H02 | Delapan kelompok tertutup pada kunjungan baru. Tes host ID/EN di 320 px dan skala 2× serta regresi tema, draf dan tiga siklus dropdown/ekspansi lulus. Tur memakai rute Pola pengelolaan toko pada kelompok pertama. |
| H03 | CAS ucapan dan visibilitas, pratinjau, penyimpanan identitas terpisah, serta snapshot struk lama diperiksa. Pemilihan logo dan printer fisik mengikuti dukungan Android. |
| H04, H05 | Regresi profil, alur checkout, akses pembayaran dan editor pengaturan yang dipindah dicakup tes host serta fixture profil. Profil label punya pilihan printer tersimpan tanpa pekerjaan cetak. |
| H06, H07 | Gerbang Pemilik menyembunyikan search saat terkunci. Editor stok, notifikasi bersama, printer/label dan keamanan mempertahankan pembatasan layanan. Bukti suplai izin/transport fisik berbeda dari regresi otomatis. |
| S01–S03 | 127 ID unik dengan label dan induk. Tes platform/skema, ID/EN, alias, prefix, substring, gabungan token, typo dan batas hasil lulus. Reset hanya muncul pada istilah eksplisit. |
| S04–S06 | Widget menguji input cepat, daftar kosong, pemulihan posisi dan hasil, draf inline, footer, histori terotorisasi dan penguncian. Backup Aman/Sederhana dan arsip Web mempertahankan fakta yang dipilih tanpa memasukkan histori lokal. |
| S07 | Profil Poco, Realme dan DV8910 memakai 42 pengamatan hangat setelah satu putaran pemanasan. Ambang p95 indeks 20 ms dan hasil terlihat 200 ms. |
| R01 | Regresi ulang pembayaran, Campuran, MDR, admin, retur, audit refund, loyalitas, laci dan laporan pada host. |
| R02 | Poco lulus isolasi ulang. Android lulus Backup Aman dan Backup Sederhana. Chrome lulus startup dan restore workspace. Pembaruan mandiri lulus audit startup V71→V71 pada 160 tabel. [Bukti](evidence/m5131/poco-rollout.json). |
| R03 | Profil Realme ARM32 dengan 10.002 SKU. Quick p95 722,494 ms, Global Deep p95 1.233,985 ms. Profil checkout Campuran dan admin p95 scan 92,617 ms serta submit 241,487 ms pada workload domain. [Bukti](evidence/m5131/realme-regressions.json). |

### Regresi host dan build

Sebanyak 97 kasus host unik lulus. Putaran luas mencatat 64 lulus,
tiga kasus khusus Android dilewati dan satu tes widget gagal saat
row histori masih tertutup animasi rute. Retest menunggu kontrol
hit-testable dan lulus, termasuk 29 kasus terarah. Empat uji tambahan
mencakup editor profil label tanpa produk, notifikasi dan hari
kedaluwarsa independen, invalidasi setelah penggantian basis data, dan
hantaran tur ke Pola pengelolaan toko. Regresi notifikasi, logo dan
cetak label berjumlah 28 kasus.

`flutter analyze --no-pub`, formatter, generator lokalisasi dan audit
inventaris UI lulus pada konfigurasi host ini. Audit terarah mencakup
21 pesan baru ID/EN dengan metadata. Audit metadata menyeluruh masih
menemukan 408 deskripsi lama yang belum diisi per katalog. APK
operasional, mandiri dan fixture profil lulus verifikasi identitas,
tanda tangan, ABI yang ditargetkan dan alignment 16 KiB.
[Identitas APK](evidence/m5131/apk-identity.json).

Pemeriksaan dapat diulang dengan `flutter gen-l10n`,
`flutter analyze --no-pub`, serta `flutter test --no-pub` pada suite
pengaturan M5.13.1, profil, notifikasi, logo, label, struk dan regresi
pembayaran/retur/laporan. Jalur Web menggunakan build biasa dan entrypoint
`integration_test/m5131_web_flow.dart` dengan define
`KASIR_M5131_WEB_FIXTURE=true` pada workspace Chrome lokal. Fixture native
menggunakan `tools/test_android.ps1 -PrepareOnly -BuildMode profile`
dengan ID perangkat dan SDK eksplisit, lalu runner ADB in-place
`tools/run_m510_android.py` dengan marker `M5131_SETTINGS_RESULT`.
Uji Realme dan DV8910 terakhir memakai target `android-arm`; Poco
memakai APK profil multi-ABI. Seluruh fixture menjalankan SQLCipher dan
data sintetis pada paket `.integration`.

### Pengukuran Settings pada APK profil

| Perangkat | Buka pertama | Bangun indeks | Indeks median / p95 / maksimum | Input→hasil terlihat median / p95 / maksimum |
| --- | ---: | ---: | ---: | ---: |
| Poco F6 | 185,161 ms | 4,571 ms | 0,139 / 0,534 / 0,545 ms | 33,197 / 42,908 / 46,079 ms |
| Realme C11 | 508,259 ms | 41,637 ms | 0,769 / 3,485 / 3,644 ms | 54,686 / 84,101 / 109,378 ms |
| DV8910 | 384,300 ms | 41,496 ms | 0,685 / 3,619 / 4,423 ms | 56,048 / 73,033 / 81,718 ms |

Fixture mengukur input Flutter hingga item hit-testable setelah frame.
Contoh mencakup prefix pendek, restore, kata campuran, typo, kosong
dan tanpa hasil. [Poco](evidence/m5131/poco-fixture.json) ·
[Realme ulang](evidence/m5131/realme-arm-retest.json) ·
[Realme awal](evidence/m5131/realme-fixture.json).

Pada putaran pertama Poco, proses `.skybee` tetap aktif dan hash database
berubah. Uji ulang setelah `.skybee` dihentikan mencocokkan 126 berkas
mandiri, 6 berkas operasional, UID dan identitas paket.
[Bukti putaran pertama](evidence/m5131/poco-first-attempt.json).

DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device),
Android 11, memakai Ethernet `192.168.0.102:5555`. Putaran pertama
memulai fixture dan melewati tenggat tanpa hasil akhir. Pada uji ARM32
berikutnya, perangkat masuk keadaan `Dreaming` dan fixture kehilangan
fokus. Asersi pembukaan Settings melampaui tenggat. Uji baru dengan
stay-awake sementara lulus UI, profil, kedua mode backup, pemeriksaan
integritas, dan perbandingan berkas serta UID fixture. Stay-awake
dikembalikan ke nilai awal 0. Uji selesai tanpa menjalankan force-stop pada aplikasi CCTV.
[Bukti awal](evidence/m5131/dv-first-attempt.json) ·
[Uji ARM32 sebelum stay-awake](evidence/m5131/dv-arm-retest.json) ·
[Diagnostik fokus](evidence/m5131/dv-window-diagnostic.json) ·
[Hasil DV8910](evidence/m5131/dv-stay-awake-fixture.json) ·
[Verifikasi pemulihan stay-awake](evidence/m5131/dv-stay-awake-setting.json).

Pada Chrome, build utama membuka Flutter tanpa kesalahan aset maupun
exception. Fixture restore memulihkan footer dan identitas, menjalankan
pemilihan tujuan restore Web, dan memakai scope riwayat yang kosong.
Browser meminta satu berkas simbol fallback lokal yang tidak tersedia
pada build fixture. Alur restore dan Settings tetap dapat dibuka.
[Startup Chrome](evidence/m5131/web-startup.json) ·
[Restore Chrome](evidence/m5131/web-restore.json).

## Pembaruan mandiri Poco F6

Paket `com.example.kasir_app.skybee` diperbarui in-place dari +55 ke +56.
Paket, tanda tangan, SHA APK terpasang dan UID terverifikasi. Seluruh 126
sidik jari berkas terlindungi cocok sebelum aplikasi membuka Kasir.
Pemeriksaan startup pada skema 71 mencocokkan fakta sebelum dan sesudah
untuk 160 tabel, pemeriksaan foreign key dan `quick_check=ok`. Paket
operasional memiliki identitas dan sidik jari yang sama sebelum dan
sesudah pemasangan. [Bukti pemasangan](evidence/m5131/poco-rollout.json).

Printer fisik dan Drive langsung belum diverifikasi dalam M5.13.1.
Fixture Android memeriksa kedua format backup pada penyimpanan lokal.

## Roadmap

Foto produk opsional M5.13.2 masih dipertimbangkan dan memerlukan
persetujuan terpisah. M5.14 Manajemen Pajak dan M5.15 Manajemen Keuangan
Usaha mengikuti [rencana terpisah](PLAN.md). Histori penutupan M5.13 tetap
berada pada [laporan sebelumnya](M513_ACCEPTANCE.md).
