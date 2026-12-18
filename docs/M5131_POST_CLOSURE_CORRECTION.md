# Koreksi pascapenutupan M5.13.1 · 19 Desember 2026

Basis lokal dan GitHub berada pada `e418b922bda1a9d663dab4162ac7179f9d295943`
sebelum pengerjaan. Build koreksi memakai **0.5.13+57 / skema 71**.
Source aplikasi build final berada pada
`0230c3a44084f6e7d33aec2b959068f4dd1a3783`. Penutupan M5.13.1 pada +56
tetap tercatat di [laporan asli](M5131_ACCEPTANCE.md).

## Temuan dan tujuan

| Temuan | Sebelum koreksi | Tujuan setelah koreksi |
| --- | --- | --- |
| A · Jadwal backup | Hasil Android membuka editor yang belum tentu menampilkan jadwal. | Panel Drive memakai kebijakan yang sudah dimuat pada lingkup Pemilik aktif. Pemilik melihat jadwal saat terhubung, panel sambungan beserta prasyarat saat terputus, atau **Coba lagi** bila pemuatan gagal. Persetujuan, daftar arsip dan restore lokal punya tujuan yang sesuai. |
| B · PIN pemilik | Hasil “Siapkan PIN pemilik” bisa menggulir ke aksi “Gunakan tanpa PIN”. | Hasil **PIN pemilik** mengarah ke penyiapan pada mode lokal atau tautan pengelolaan PIN yang sudah aktif. Hasil pencarian untuk rotasi PIN mengikuti jenis sesi. Aksi menurunkan perlindungan tetap melalui konfirmasi dan autentikasi yang berlaku. |
| C · Biaya admin | Alias luas menuju item **Nominal tetap** dalam dropdown. | Pencarian membedakan editor utama, pemilih jenis, nominal, tarif, ambang subtotal, batas maksimum, cakupan dan nama pada struk. Nominal atau tarif yang tersembunyi mengarah ke pemilih jenis dengan prasyarat. MDR tetap menuju konfigurasi metode pembayaran. |
| D · Loyalitas | Opsi poin saat promo, masa tenggang, panjang periode bergulir, dan dua batas penukaran belum terpetakan secara terpisah. | Kelima kontrol dapat ditemukan. Durasi saat periode lain aktif mengarah ke pemilih periode. Definisi tier tetap memakai bagian editor yang sama dan pemilik memilih tier yang sesuai. |
| E · Label | Istilah ukuran, jarak, dan offset tidak tercakup secara khusus. | Alias ID/EN membuka profil label melalui pemilih printer tersimpan. Kondisi kosong mengarahkan pemilik ke pengaturan printer. |

[Registry dan jalur ID/EN](M5131_INVENTORY.md) ·
[Registry](../lib/features/settings/domain/settings_registry.dart) ·
[Fokus tujuan](../lib/features/settings/presentation/settings_focus.dart).

Registry aktif memuat **138 ID unik**, bertambah sebelas. Lima ID biaya
admin, lima ID loyalitas dan satu ID persetujuan Drive mencakup kontrol
yang sudah ada. `payments.admin.rule` kini merujuk ke pemilih jenis.
`security.owner.pinSetup` mempertahankan ID dengan label netral dan tujuan
yang mengikuti mode Pemilik. `receipts.labels` tetap satu hasil karena
profil dimiliki oleh printer yang dipilih.

## Audit delapan kelompok

| Kelompok | Cakupan dan sumber |
| --- | --- |
| Toko & Operasional | Form identitas, logo, editor profil dan pola pengelolaan memakai konfigurasi toko dan proposal yang sama. Mata uang terkunci tetap menampilkan kontrol yang sah. Reset preset mengikuti keberadaan preset asal. |
| Kasir & Pembayaran | Preferensi pintasan, uang cepat, aturan kas dan pembulatan memakai editor yang sama. Gambar QRIS dan MDR membutuhkan pilihan instrumen. Biaya admin memakai aturan dan revisi kebijakan aslinya. |
| Katalog & Stok | Form barang, pelacakan stok, fitur katalog, peringatan, opname dan tagihan/retur supplier memakai preferensi dan proposal yang sama. Konfigurasi per barang tetap di editor barang. |
| Harga & Promo | Opsi profil harga dan promo tetap memakai editor fokus. Ambang peringatan tetap memakai nilai per mata uang. Aturan per produk mengikuti rute pemilihan operasional. |
| Pelanggan & Loyalitas | Kebijakan checkout, identitas Kasbon, aturan perolehan dan penukaran poin, periode dan tier mencakup kontrol yang tersedia dalam editor. Simulasi adalah pratinjau. Daftar tier memilih rekaman secara eksplisit. |
| Struk & Printer | Kode pos mengarahkan ke sakelar alamat bila alamat disembunyikan. Pengaturan printer dan geometri label memakai pilihan printer. Salinan cetak, jumlah label pekerjaan, dan data barang tetap di operasi cetak. |
| Perangkat & Tampilan | Jadwal tema mengarah ke pengaturan jam tema aktif atau pilihan tema dengan prasyarat. Preferensi bahasa, ukuran font, suara, dan getaran tetap lokal. Notifikasi memakai sakelar bersama dan tindakan izin yang eksplisit. |
| Data & Keamanan | Fokus Drive dan PIN mengikuti keadaan yang berlaku. Sumber PIN Kasir yang nonaktif menunjukkan prasyarat. Backup lokal dan restore Web tetap memiliki tujuan masing-masing. Sistem membatasi biometrik yang tidak tersedia. |

Tentang SkyBee tetap membuka informasi build. Zona bahaya tetap memakai
istilah eksplisit dan rute konfirmasi yang dijaga. Kontrol operasional per
barang, instrumen, printer, arsip dan pelanggan memakai pemilihan yang sah.
Korpus lokal berisi label, alias dan jalur. Riwayat tetap memakai tiga kueri
valid dalam preferensi lokal yang terpisah dari arsip.

## Profil perangkat dan restore

Pola pengukuran memakai satu putaran pemanasan, 42 sampel hangat yang
sama dengan M5.13.1, dan 27 sampel hangat istilah koreksi. Waktu UI
berakhir ketika hasil dapat menerima interaksi. Gerbang p95 indeks
20 ms dan hasil terlihat 200 ms berlaku pada kedua rangkaian.

| Perangkat | Buka / indeks dingin (ms) | Indeks 42 median / p95 / maks (ms) | Hasil 42 median / p95 / maks (ms) | Indeks 27 median / p95 / maks (ms) | Hasil 27 median / p95 / maks (ms) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Poco F6 | 216,730 / 7,948 | 0,154 / 0,459 / 0,674 | 32,441 / 39,146 / 45,415 | 0,519 / 0,781 / 0,870 | 32,511 / 36,067 / 38,078 |
| Realme C11 | 623,569 / 49,267 | 0,787 / 3,874 / 4,031 | 54,635 / 78,723 / 79,242 | 3,305 / 4,572 / 4,628 | 46,900 / 48,903 / 49,791 |
| DV8910 | 449,280 / 55,260 | 0,807 / 3,098 / 3,560 | 55,394 / 77,691 / 80,678 | 3,223 / 4,939 / 6,443 | 56,539 / 59,426 / 59,592 |


Ketiga fixture profil lulus pengujian navigasi, integritas, Backup Aman
dan Backup Sederhana dengan SQLCipher, serta histori lokal terpisah dari
arsip. Poco memakai multi-ABI. Realme dan DV8910 memakai ARM32. Fixture
profil mengukur indeks dan UI pencarian build +57 sebelum penyesuaian akhir
retensi pesan backup setelah autentikasi. Uji host memeriksa penyesuaian itu.
Poco mencocokkan 128 sidik jari berkas mandiri dan enam berkas operasional.
DV8910 (AX810 / DV8947-KIX, Android 11, `192.168.0.102:5555`) diuji dengan
stay-awake sementara, lalu nilai awal 0 terverifikasi kembali.

[Bukti Poco](evidence/m5131-correction/poco-fixture.json) ·
[Bukti Realme](evidence/m5131-correction/realme-fixture.json) ·
[Bukti DV8910](evidence/m5131-correction/dv-fixture.json) ·
[Stay-awake DV8910](evidence/m5131-correction/dv-stay-awake.json).

Build Web biasa lulus startup Chrome. Fixture memulihkan workspace skema 71,
memeriksa histori yang kosong pada
workspace hasil restore, menolak konsep jadwal Drive, dan membuka pemilih
arsip restore melalui hasil pencarian. Fixture meminta satu font simbol
fallback lokal yang tidak tersedia.
[Startup Chrome](evidence/m5131-correction/web-startup.json) ·
[Restore Chrome](evidence/m5131-correction/web-restore.json).

## Status verifikasi

Sebanyak **116 kasus host unik lulus**. Delapan kegagalan pada putaran
regresi awal lulus setelah uji ulang. Satu kasus membutuhkan koreksi
fixture agar input kosong kembali ke hierarki. Tujuh kasus backup
mengonfirmasi bahwa pengaturan yang telah dimuat pada rute biasa,
pesan Drive, dialog ekspor, serta akses pemulihan bertahan sesuai
kontrak saat autentikasi ulang. Pemuatan sesuai sesi berlaku pada rute
pencarian Drive. Tiga kasus khusus Android dilewati pada host Windows.
Analyzer lulus. Audit UI mencakup 158 berkas dan 762 lokasi dengan
semua referensi ditemukan. Keempat belas pesan baru memiliki deskripsi
ID/EN. [Bukti host](evidence/m5131-correction/host.json).

| Gerbang | Verifikasi |
| --- | --- |
| C01 | Indeks ID/EN, bentuk parsial/typo, prioritas MDR, batas 12 hasil, keunikan dan jalur aktual. |
| C02 | Widget Drive memakai kondisi sintetis terhubung, terputus, menunggu dan gagal; coba lagi manual. Pengujian memeriksa tujuan restore Android dan Web. |
| C03 | Widget membuka penyiapan atau pengelolaan sesuai mode Pemilik, juga memeriksa sesi terkunci serta perbandingan kebijakan setelah kembali. |
| C04 | Widget mengamati editor OFF, aturan ON, nominal dan tarif beserta prasyarat, ambang subtotal, batas, cakupan, label, serta hasil MDR. |
| C05 | Widget mengamati kebijakan promo, masa tenggang, batas penukaran, dan periode bergulir atau prasyarat. |
| C06 | Widget memilih profil lewat printer tersimpan atau melihat prasyarat pemasangan printer. Jumlah produk dan pekerjaan cetak tetap nol dalam fixture. |
| C07 | 138 ID cocok dengan inventaris. Pemeriksaan mencakup rute, anchor, pemilih, prasyarat asinkron, dan batas platform. |
| C08 | Korpus regresi, histori tiga kueri, kembali ke posisi hasil, serta invalidasi sesi dan penggantian basis data. |
| C09 | Form sempit 320 px dan teks 2×, draf identitas, isi struk, notifikasi, tur dan profil. Regresi kasir, pembayaran, MDR, biaya admin, retur, loyalitas, backup, dan label memakai fixture. |
| C10 | Tiga perangkat lulus kedua p95 untuk workload lama dan istilah koreksi. Jalur performa pencarian barang dan checkout tidak berubah pada koreksi ini. [Referensi Realme 10.002 SKU M5.13.1](evidence/m5131/realme-regressions.json). |
| C11 | Fixture SQLCipher Android, restore Chrome dan verifikasi identitas, sertifikat, ABI serta alignment APK lulus. Pemasangan mandiri pada Poco F6 dan audit V71→V71 lulus. |

Perintah verifikasi mencakup `dart format`, `flutter gen-l10n`,
`flutter analyze --no-pub`, suite widget dan domain melalui
`flutter test --no-pub`, serta audit UI. Fixture fisik dipersiapkan
dengan `tools/test_android.ps1 -PrepareOnly -BuildMode profile`
dan dijalankan in-place oleh `tools/run_m510_android.py`.
Chrome memakai build Web biasa dan entrypoint
`integration_test/m5131_web_flow.dart` pada workspace lokal.
APK diuji dengan `tools/verify_m5_apk.py`.
[Bukti identitas APK](evidence/m5131-correction/apk-identity.json).

Printer fisik dan Drive langsung tidak digunakan untuk uji navigasi.
Kebijakan akun dan kondisi penyimpanan berasal dari fixture sintetis.



## Pemasangan mandiri Poco F6

APK `com.example.kasir_app.skybee` diperbarui in-place dari +56 ke +57.
Pemeriksaan memverifikasi versi, paket, sertifikat dan SHA kandidat
sebelum pemasangan. Checkpoint SQLCipher tertutup diverifikasi secara
privat sebelum pemasangan. UID, SHA APK terpasang dan seluruh 128
sidik jari berkas terlindungi cocok sebelum startup. Kasir terbuka.
Audit startup mencocokkan fakta pada 160 tabel, foreign key dan
`quick_check=ok` pada skema 71. Identitas dan sidik jari paket
operasional cocok dengan baseline.
[Bukti pemasangan](evidence/m5131-correction/poco-rollout.json).
