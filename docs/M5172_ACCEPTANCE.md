# Penerimaan M5.17.2 · Penggajian dan Slip Gaji

**CLOSED.** Kandidat `0.5.17+85 / V89` dimulai dari rollout M5.17.1
`1ce389a` pada `main`. Kode aplikasi dibangun dari `9fe1917`.
P01–P30 lulus dan ketiga perangkat menyelesaikan cakupan masing-masing.

## Kontrak data dan kalkulasi

- Tarif efektif terikat karyawan dan masa kerja. Satu tarif berlaku
  untuk setiap tanggal. Perubahan di tengah bulan membentuk segmen.
  Tarif bulanan penuh memakai nominal bulanan, dan segmen parsial
  memerlukan dasar eksplisit hari kalender, hari kerja yang disepakati,
  atau nominal manual beralasan. Ketentuan yang belum ditetapkan
  menghasilkan pesan tinjauan.
- Siklus harian, mingguan, dua mingguan, bulanan, dan khusus memiliki
  tanggal inklusif dan zona toko. Hari dibaca sebagai kelipatan 1/1000,
  durasi dalam milidetik, shift dalam satuan utuh, dan persentase dalam
  basis poin. `BigInt` dipakai untuk perkalian antara. Setiap baris
  dibulatkan ke satuan uang terkecil dengan aturan setengah naik dan
  jumlah slip adalah penjumlahan baris.
- Sumber absensi memakai replay dan keputusan yang sama dengan laporan
  kehadiran. Sesi malam memakai tanggal kerja asal. Penggantian satu
  tanggal secara manual memerlukan alasan. Opsi cuti berbayar hanya
  menambah kuantitas untuk perhitungan berbasis hari. Jam dan shift
  berasal dari kejadian aktual yang dapat digunakan. Koreksi absensi
  setelah pengesahan tetap terpisah dari snapshot final.
- Lembur terkait sesi menambah premi. Lembur independen memerlukan
  persetujuan dengan interval yang dapat diperiksa tanpa overlap.
  Kandidat lembur belum menjadi hak bayar. Komisi memakai nominal
  administrasi atau persentase dari dasar penjualan yang dicatat
  Pemilik. Role Kasir bersama tidak menjadi sumber atribusi penjualan.
- Simpan dan hitung ulang draf tidak mengalokasikan kasbon. Pengesahan
  mengulangi perhitungan dalam transaksi dan memeriksa kecocokan
  snapshot, akses, overlap, serta pemakaian sumber. Pembalikan kewajiban
  yang belum dibayar melepaskan alokasi. Penyesuaian setelah pembayaran
  mempertahankan pembayaran asli dan dapat menghasilkan lebih bayar
  untuk ditinjau.
- Oracle kasbon Rp1.000.000 dengan angsuran final Rp250.000 menyisakan
  Rp750.000. Oracle bruto Rp3.650.000 dikurangi Rp350.000 menghasilkan
  Rp3.300.000. Dua pembayaran Rp1.500.000 dan Rp1.800.000 mengubah
  status dari dibayar sebagian menjadi lunas. Pembayaran dan kasbon
  memakai histori operasional payroll. Jurnal, saldo, laci, investor
  dan laporan keuangan tidak menerima posting dari pengesahan atau
  pembayaran. PPh 21, BPJS dan THR dapat dicatat secara manual.

## Peninjauan terarah Code 128

Tes menggambar kartu produksi pada 595 unit dengan dua suffix heksadesimal
sintetis. ZXing-C++ membaca 44/44 karakter pada PNG serta kedua PDF yang
diraster pada 300 dpi. Kartu QR dan
varian numerik sebelumnya juga dibaca ulang secara digital. Renderer
memakai lebar modul bilangan bulat dan menyediakan quiet zone. Format
token, entropi, kredensial, validasi PIN, dan jalur scanner tidak diubah.
Bukti fisik yang dipakai kembali adalah varian densitas rendah Poco F6.
Tiga varian lebih rapat pernah gagal pada pembaca fisik yang sama.
Penyebab satu karakter hilang pada percobaan lama belum terisolasi.

## Matriks P01–P30

PASS digunakan setelah skenario wajib terbukti. PARTIAL menunjukkan
bagian yang lulus dengan verifikasi tambahan masih terbuka.

| ID | Status | Cakupan dan bukti |
| --- | --- | --- |
| P01 | PASS | Host menguji bulanan, jam, harian, komisi dari dasar jual yang disetujui dan tarif per shift pada hari dengan split shift. |
| P02 | PASS | Oracle mencakup nominal tetap, per hari/jam/shift, nominal manual, persen gaji pokok dan dasar penjualan. Fixture layanan memeriksa snapshot dan pengurangan. |
| P03 | PASS | Februari kabisat, hari inklusif, periode dua mingguan lintas tahun, bulanan parsial dan penolakan overlap antara siklus bulanan dan khusus. |
| P04 | PASS | Perubahan tarif 15 Februari membagi Rp1.400.000 dan Rp3.000.000. Validator memeriksa tautan revisi. |
| P05 | PASS | Oracle arsip mempertahankan pembayaran dan riwayat. Masa kerja baru sesudah gap memerlukan tarif sendiri. |
| P06 | PASS | Host menguji shift malam lintas tanggal, dua istirahat, durasi bersih delapan jam, split shift dan cuti setengah hari. Kuantitas hasil kebijakan bayar setengah hari dibandingkan dengan hari penuh. |
| P07 | PASS | Kandidat tidak menambah gaji, persetujuan satu jam menghasilkan premi Rp5.000, dan koreksi event membuat persetujuan usang perlu tinjauan. Klaim dan overlap dijaga transaksi. |
| P08 | PASS | Oracle manual saat absensi OFF dan perhitungan sumber kehadiran memakai layanan yang sama. Data manual tidak membuat sesi absensi. |
| P09 | PASS | Sesi terbuka menghasilkan tinjauan. Revisi event sesudah pengesahan mempertahankan neto slip sebelumnya. |
| P10 | PASS | Pembulatan setengah naik, skala uang, overflow, nol sah dan penolakan neto negatif diuji di host. Gaji bersih nol tidak membuat pembayaran. |
| P11 | PASS | Simpan, hitung ulang, pengesahan idempotent dan hasil kolektif per karyawan diuji. Performa kolektif diuji sampai 100 karyawan. |
| P12 | PASS | Periode tumpang tindih dan penggunaan ulang referensi komponen satu kali di dua periode terpisah ditolak. Percobaan gagal mempertahankan revisi draf. |
| P13 | PASS | Perubahan tarif membuat pengesahan draf usang ditolak. Host juga memeriksa grant lama setelah sesi diganti dan perubahan sumber lembur. |
| P14 | PASS | Slip final tidak berubah sesudah koreksi absensi. Revisi penyesuaian tetap dapat ditelusuri ke slip awal. |
| P15 | PASS | Pembayaran 1,5 juta dan 1,8 juta, retry, overpay, dan dua pembayaran yang bersaing lulus. |
| P16 | PASS | Pencairan, alokasi 250 ribu, draft ulang, reversal alokasi dan saldo setelah restore diuji. |
| P17 | PASS | Draf dibatalkan, kewajiban tanpa pembayaran dibalik, pembayaran parsial dikoreksi dengan pembalikan dan pembayaran pengganti, dan koreksi setelah lunas mempertahankan histori. |
| P18 | PASS | Race pembayaran, retry pengesahan dan hasil kegagalan satu anggota batch lulus. Poco F6 menutup koneksi dan membaca status dari coordinator baru setelah pemulihan. Chromium mengulang pembukaan workspace setelah reload. |
| P19 | PASS | Default preset, dependensi, preflight dan reaktivasi diuji di host. Settings Search bilingual mengindeks penggajian mulai V89. Checkout Custom dan onboarding Web memakai jalur produksi tanpa langkah payroll baru. |
| P20 | PASS | Widget memakai rute produksi untuk menyimpan komponen, membuat periode, mengecek keadaan kosong, dan membuat dua draf kolektif. Draf individu dihitung ulang, disahkan melalui layar PIN Pemilik, dibayar sebagian dan diekspor sebagai slip. |
| P21 | PASS | Chromium merender slip penyesuaian dari data yang dipulihkan dengan pembayaran aktual. Fixture terpisah merender label DRAFT pada setiap halaman draf. |
| P22 | PASS | PDF sintetis lima halaman memuat nama panjang Unicode, logo, 80 komponen, IDR dan penanda draf di setiap halaman. Sesudah perbaikan pemisah halaman, penjelasan tarif mengikuti label. Slip Indonesia dirender terpisah pada fixture arsip native. |
| P23 | PASS | Validator XML memeriksa lima sel uang numerik, bruto 1.150.000, pengurangan 250.000, neto 900.000, dibayar 850.000 dan sisa 50.000. Nama berawalan formula tetap teks. Draf tidak masuk sel total kewajiban. |
| P24 | PASS | Service menolak akses langsung Kasir terkunci dan Gudang. PIN dan kartu absensi berhasil mengonfirmasi identitas tanpa membuka detail atau ekspor payroll. UI DV8910 dan Poco F6 menyembunyikan identitas dan nominal dari role Gudang setelah pergantian sesi. |
| P25 | PASS | Pergantian role membuang isi layar. Grant sebelumnya ditolak sesudah lock/unlock dan sesudah restore/reautentikasi Poco F6. Pembatalan pemilih berkas tidak memulai penulisan. |
| P26 | PASS | Widget membuktikan pembatalan pemilih berkas tanpa penulisan, satu ekspor PDF sesudah pilihan eksplisit, dan pengiriman pembatalan saat akses dikunci di tengah penulisan. DV8910 dan Poco F6 mengaktifkan `FLAG_SECURE` pada slip. PDF/XLSX diteruskan dari memori ke dokumen yang dipilih tanpa staging plaintext. |
| P27 | PASS | Host membuka skema baru. Ketiga perangkat lulus migrasi SQLCipher V88 → V89, mempertahankan pengaturan lama, dan memulai payroll OFF. |
| P28 | PASS | DV8910, Realme C11, Poco F6 dan Chromium mempromosikan arsip Aman dan memeriksa nominal serta riwayat penerima. |
| P29 | PASS | Oracle staging host dan tiga perangkat menolak arsip autentik dengan aritmetika slip palsu. Chromium mengulang penolakan dengan histori slip, jumlah pembayaran dan jumlah alokasi kasbon sebagai tiga arsip autentik terpisah serta memeriksa penerima sebelum arsip sah dipromosikan. |
| P30 | PASS | Tiga perangkat dan Chromium memulihkan draf, kewajiban, pembayaran, penyesuaian, pembalikan dan saldo kasbon. Ketiga perangkat juga memeriksa profil arsip. |

## Bukti perangkat dan rollout

APK integrasi dipasang
in-place untuk menjalankan fixture sintetis, kemudian APK awal, UID,
sidik jari fixture, dan identitas paket yang dilindungi dibandingkan.
Pengujian arsip hanya memakai mode Aman.

Poco F6 menerima satu pembaruan `com.example.kasir_app.skybee` in-place
dari +84/V88 ke +85/V89 setelah `d46019c` terverifikasi di GitHub.
Checkpoint SQLCipher terenkripsi, sertifikat APK, UID dan sidik jari 173
berkas sebelum startup terverifikasi. Migrasi mempertahankan fakta pada
244 tabel lama dan membuka delapan tabel payroll kosong. `foreign_key_check`,
`quick_check` serta startup Kasir lulus. Paket operasional dan sebelas
berkasnya cocok sebelum dan sesudah pembaruan.
[Bukti pemasangan](evidence/m5172/rollout-poco-85.json).

Rincian sidik jari APK, kecocokan sandbox, jumlah ANR/exit, sampel
performa dan hasil Chromium berada pada [bukti terstruktur](evidence/m5172/results.json).
Skenario otomatis dapat diulang dari
[oracle layanan](../test/m5172_payroll_test.dart),
[tarif dan sumber](../test/m5172_payroll_sources_test.dart),
[rute Pemilik](../test/m5172_payroll_widget_test.dart),
[fixture Android](../integration_test/m5172_payroll_test.dart) dan
[fixture Chromium](../integration_test/m5172_payroll_web.dart).

Putaran UI awal memakai assertion di tengah pump dan kemudian belum
mendaftarkan input teks uji pada binding Android. Pada putaran koreksi,
fixture mengonfirmasi isi field pembayaran sebelum menyimpan dan nominal
tersimpan sesudahnya. Artefak dan hasil percobaan yang gagal dipisahkan
dari hasil penerimaan.

| Perangkat | Migrasi dan arsip Aman | Pemulihan fixture |
| --- | --- | --- |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device), Android 11 | Lulus V88 → V89, staging, promosi dan penolakan arsip autentik yang salah. Lulus UI pengesahan, pembayaran parsial, akses Gudang, `FLAG_SECURE` dan regresi Kasir. | APK, UID dan berkas awal cocok. CCTV tidak dihentikan dan aplikasi penampil kembali ke foreground. Tidak ada ANR atau exit kandidat yang teramati sebelum cleanup. |
| Realme C11 (RMX3231), Android 11 | Lulus V88 → V89, staging, promosi dan penolakan arsip autentik yang salah pada ARM32. Lulus 1.200 slip dan regresi lookup barcode, pencarian, checkout serta stok. | APK, UID dan berkas awal cocok. Tidak ada ANR atau exit kandidat yang teramati sebelum cleanup. |
| Poco F6 | Lulus V88 → V89, staging, promosi, pembukaan ulang, pencabutan grant lama dan penolakan arsip autentik yang salah. Lulus pengesahan, pembayaran parsial, redaksi Gudang, `FLAG_SECURE`, dan regresi Kasir. | APK, UID, berkas awal dan dua paket terlindungi cocok. Tidak ada ANR atau exit kandidat yang teramati sebelum cleanup. |

Benchmark Windows menggunakan 5, 25 dan 100 karyawan, dengan 20,
100 dan 1.200 slip. Ukuran besar menghasilkan 900 pengesahan.
Angka p95 menggunakan nearest rank pada sampel hangat. p95 batch
5/25/100 karyawan adalah 68,6 ms, 398,6 ms dan 1.420,3 ms.
Pada 100 karyawan, p95 hitung individu 16,3 ms, baca semua halaman
satu periode 14,4 ms, dan render PDF 9,8 ms. Ketiga metrik operasi
dipisahkan dari penyiapan data. Seri Windows tidak menjadi
perbandingan performa dengan APK Android.
Kedua rangkaian skala memakai sumber manual, perubahan tarif, komponen,
pembayaran dan koreksi. Kasus sumber absensi memakai oracle terarah
untuk split shift, durasi kerja malam dan cuti berbayar setengah hari.

Pemeriksaan awal Realme dengan 900 pengesahan mencapai batas 12 menit.
Percobaan dengan lima pengesahan per periode mencapai 1.000 draf pada
sekitar 694 detik sebelum batas yang sama. APK lama, UID dan sidik jari
fixture cocok pada kedua percobaan. Pengulangan terarah mempertahankan
100 karyawan, 12 periode, 1.200 slip, 60 pengesahan dan pemeriksaan Kasir.
Cakupan 900 pengesahan dicatat sebagai hasil Windows. Pengulangan terakhir
lulus dalam 13 menit 35 detik, dengan 132,8 detik untuk penyiapan dan RSS
182,0 MiB pada titik pengukuran. Angka tiap operasi di bawah memakai bahan
uji yang sama pada satu perangkat dengan skema V89.

| Operasi Realme C11 | Sampel pertama | p50 hangat | p95 hangat | Sampel hangat |
| --- | ---: | ---: | ---: | ---: |
| Buat 100 draf | 48,699 dtk | 48,183 dtk | 48,282 dtk | 11 |
| Hitung satu slip | 0,483 dtk | 0,483 dtk | 0,484 dtk | 11 |
| Baca semua halaman satu periode | 0,583 dtk | 0,583 dtk | 0,584 dtk | 11 |
| Render PDF | 0,232 dtk | 0,102 dtk | 0,102 dtk | 3 |

Pada regresi Kasir Realme, lookup barcode sintetis 0,134 detik, pencarian
0,399 detik dan commit checkout 1,101 detik dengan satu penjualan serta
pengurangan stok satu unit. Angka ini masing-masing satu sampel native.

## Cakupan regresi

Regresi host mencakup menu Kasir, preset/onboarding Custom, ekspor
absensi, migrasi absensi, pembatalan ekspor, serta PDF panduan mode toko.
Perbandingan Kasir di Windows memakai preset Custom dan data yang sama
pada V88/V89. Dari tiga sampel hangat sesudah putaran pertama, median
lookup barcode 2,8/3,4 ms, pencarian 7,4/8,2 ms, dan checkout
23,7/27,0 ms. Setiap penjualan tepat satu kali dan stok berkurang satu.
Oracle keuangan membandingkan tabel `finance_*`, `cash_drawer_*`, dan
`investor_*` sebelum dan sesudah penggajian. Pembayaran payroll juga
diuji dengan fitur Keuangan OFF. Aturan penetapan harga, penanganan stok,
posting penjualan dan kebijakan retensi Drive memakai implementasi lama.
Arsip besar historis, matriks A/R lama dan mode backup Sederhana tidak
diulang sesuai kebijakan Pemilik dan dampak perubahan.
