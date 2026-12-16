# M5.9 · Impor dan ekspor katalog serta struk digital

**Status OPEN.** Baseline `1a8e745`, versi 0.5.8+42. Implementasi +44
tercatat pada `a8ff4b3` dan sumber kandidat 0.5.9+45 pada `a66cebc`.
Skema tetap 65. Endpoint kasir, printer, histori, backup dan LAN tetap
memakai penulis domain masing-masing.

Penutupan M5.9 menunggu penerimaan Realme C11 pada kandidat akhir sesuai
arahan pengguna. Fixture SQLCipher +44 lulus sebelumnya. Pada +45,
pemilih fisik melewati batas waktu dan Android menampilkan ANR saat uji
SQLCipher terakhir. APK fixture sebelumnya dan 119 sidik jari awal
terverifikasi setelah pemulihan. Realme C11 dikembalikan untuk penggunaan
pribadi.

## Migrasi katalog

1. Buka **Pengelolaan → Gudang → Barang → Lainnya → Impor dan ekspor katalog**
   sebagai Pemilik. Pilih jenis data dan berkas XLSX, CSV atau TSV. Bila
   Android mengunci Pengelolaan ketika membuka pemilih, buka kunci sebagai
   Pemilik dan tekan **Buka berkas terpilih**.
2. Untuk file dengan beberapa lembar, pilih lembar dan baris judul. Periksa
   sampel kolom, tentukan pemetaan atau abaikan kolom, lalu tinjau hasil.
   Pemetaan dapat disimpan lokal untuk pola judul yang sama.
3. Untuk relasi lintas toko, impor kategori, supplier, rak dan kelompok dari
   lembar masing-masing sebelum barang. Gunakan ID sumber dari file SkyBee
   atau nama persis yang unik. Atur jenis Member untuk memindahkan identitas
   profil tanpa saldo kasbon.
4. Periksa locale angka dan urutan tanggal bila ada nilai yang ambigu.
   Pilih stok pembukaan hanya ketika jumlahnya diketahui dalam unit dasar.
   Untuk barang terlacak, nilai kosong memerlukan resolusi eksplisit.
   Harga beli nol membutuhkan pengakuan. Kasus konflik atau kolom wajib
   belum lengkap dapat diperbaiki menggunakan laporan masalah CSV.
5. Konfirmasikan satu halaman, lalu tinjau halaman berikutnya. Default
   melewati SKU/barcode yang cocok. Pembaruan Android menerapkan field
   yang dipetakan dan berisi setelah backup lokal diverifikasi. Kode
   yang berubah, perubahan kelompok produk lama, dan stok produk lama
   memakai editor atau alur stok masing-masing.

**Unduh template kosong** menghasilkan header Indonesia atau Inggris pada
CSV dan XLSX. **Ekspor katalog aktif** untuk Barang XLSX menyediakan lembar
kategori, supplier, rak, kelompok dan barang. Pilihan data lain menghasilkan
berkas untuk jenis data itu. CSV memakai satu jenis data per berkas. Ekspor
mempertahankan teks pengenal dan nilai kosong. Gunakan XLSX agar program
spreadsheet menjaga identifier sebagai teks saat berkas dibuka.
Pada Android, pilih lokasi lalu tekan **Tulis berkas** dalam dua menit.
Penulisan memeriksa izin Pemilik kembali dan memverifikasi isi dengan
membaca ulang berkas dari penyedia dokumen.

| Bidang | Contoh header | Kontrak |
| --- | --- | --- |
| Barang | Nama barang, Product name, Item name | Nama diperlukan untuk barang baru. Pencocokan barang memakai SKU atau barcode tepat. |
| Uang | Harga jual, Selling price, Harga beli, Unit cost, Harga grosir | Nominal disimpan sebagai integer unit minor. Biaya memakai presisi sepersejuta unit minor. Format SkyBee memakai titik desimal. |
| Fisik | Opening stock, Stok, Base unit, Units per pack, Expiry date | Kuantitas bulat dalam unit dasar produk. Basis kemasan memerlukan ukuran dan label. Isi/ukuran produk terpisah. Tanggal memakai ISO atau urutan yang ditentukan. |
| Relasi | Category ID, Supplier, Rak, Group ID, Variant, Variant distinction | Relasi mengarah ke master aktif. Nama mirip tidak menggabungkan barang. Impor kelompok/varian mengikuti kemampuan profil aktif. |
| Metadata | Notes, Minimum stock, Warranty (months), Phone, Address | Teks bebas tidak diterjemahkan. Garansi eksplisit dalam bulan. Identitas member mengikuti mode nama unik atau telepon. |
| Kolom ambigu dan histori | Price, Code, Stock value, Total cost, Minimum quantity | Tinjau secara manual. Kolom histori penjualan, jurnal, saldo, batch dan harga yang tidak memiliki tempat pada model ini dikecualikan dari posting. |

| Sumber | Dukungan |
| --- | --- |
| SkyBee `skybee_catalog_v1` | Deteksi berdasarkan urutan dan judul lengkap. XLSX memakai sel teks. CSV melindungi awalan formula dan membalikkan awalan perlindungan untuk header SkyBee yang cocok. |
| Generik XLSX | Beberapa lembar, baris judul sela, sel teks dan numerik, shared strings dan tanggal Excel. Formula hanya dipakai dengan konfirmasi nilai cache. |
| Generik CSV/TSV | UTF-8 dengan/atau tanpa BOM, koma/titik koma/tab, field berkutip, pergantian baris di dalam kutipan. |
| Kasir Pintar | Sampel ekspor resmi belum tersedia. Tidak ada klaim adapter bermerek. Gunakan pemetaan generik dan tinjau hasil. |
| XLS, XLSM, ODS, PDF atau encoding lama | Buat salinan XLSX standar atau CSV UTF-8 di aplikasi sumber. |

[Contoh ID](../test/fixtures/m59/katalog-generik-id.csv) ·
[Contoh EN](../test/fixtures/m59/catalog-generic-en.csv) ·
[Contoh campuran dan bermasalah](../test/fixtures/m59/mixed-and-ambiguous.csv).

Template kosong dapat diunduh dari aplikasi atau dari sini.

| Bahasa header | CSV | XLSX |
| --- | --- | --- |
| Indonesia | [Template ID CSV](templates/m59/SkyBee-Template-Katalog-ID.csv) | [Template ID XLSX](templates/m59/SkyBee-Template-Katalog-ID.xlsx) |
| Inggris | [Template EN CSV](templates/m59/SkyBee-Template-Katalog-EN.csv) | [Template EN XLSX](templates/m59/SkyBee-Template-Katalog-EN.xlsx) |

## Integritas dan batas

Pemilik mengotorisasi pemilihan, pembacaan, pratinjau, konfirmasi dan ekspor.
Revisi transaksi, generasi DB dan sesi diperiksa ulang. Pratinjau membatasi
pembacaan SQL hingga 20 baris per giliran. Posting satu halaman maksimal
100 baris dibuat atomik. Baris sah yang dikonfirmasi pada halaman terdahulu
tetap tercatat bila halaman berikutnya dibatalkan. Penerimaan halaman masuk
ke audit SQL dalam transaksi yang sama, dengan identitas deterministik dan
jumlah hasil. Membuka ulang sumber dan pemetaan yang sama menampilkan
jumlah halaman yang telah tercatat. Halaman berikutnya memerlukan konfirmasi
terpisah. Belum tersedia posting otomatis seluruh file di latar belakang.

Ukuran masukan dan keluaran maksimum 8 MiB, batas ekspansi ZIP 32 MiB,
16 lembar, 128 kolom dan 700.000 posisi sel. Setiap lembar dapat berisi
50.001 baris dalam batas lain termasuk judul. Dekode Android berjalan
di isolate dan tidak menahan lease SQL. Browser memakai pekerjaan dekode
lokal. Lembar, baris dan pratinjau hanya berada di memori. Preset lokal
menyimpan hash pola judul dan nama field tanpa baris data toko. Penutupan
rute, kunci dan penggantian DB membuang staging. Dokumen SAF ekspor
diverifikasi dengan baca ulang. Tidak ada transmisi otomatis.

Ekspor katalog membawa referensi harga pembelian yang dapat direpresentasikan,
serta label dan relasi yang didukung. Saldo, batch, harga rata-rata terkini,
reservasi, histori transaksi dan saldo keuangan tetap memakai backup atau
alur domain. Tautan supplier sekunder, alias, varian kompleks dan referensi
kemasan historis yang berbeda dari kemasan aktif masih memiliki batas
round-trip. Pembaruan barang lama dan backup pengamannya belum dirilis di Web.

## Struk digital

Dari hasil transaksi, pilih **Bagikan struk → Teks struk** atau **Struk PDF**.
Detail riwayat Pemilik memakai cap salinan. Web memakai **Unduh struk**.
Dokumen memakai jumlah, promo, pembulatan, metode pembayaran dan saldo
kasbon dari snapshot. Logika struk digital tidak memasukkan HPP, PIN,
kode pemulihan, ataupun kontak member. Aplikasi tujuan dipilih pengguna.
Status pengiriman tidak dapat diketahui dari pemilih Android. Berkas PDF
Android diberi izin baca lewat URI privat sementara selama paling lama
sepuluh menit bila proses hidup, dengan pembersihan cache kedaluwarsa
saat proses berikutnya dibuka. Kebijakan kertas dan cetak ulang tetap
menggunakan alur printer.

## Penerimaan

| Pemeriksaan | Status |
| --- | --- |
| Parser generik, encoding, formula, ZIP, duplikasi, nilai uang/tanggal | Lulus pada Windows. Fixture menguji XLSX beberapa lembar serta CSV/TSV dengan nilai sintetis. |
| Round-trip master/barang, rollback, retry, perubahan revisi dan struk | Lulus pada Windows. Tes SQLCipher menyertakan backup terverifikasi sebelum pembaruan atribut. |
| UI ID/EN 320 px, skala 2× | Jalur awal wizard dan tombol template lulus pada tema terang ID dan gelap EN. |
| Web Chromium | Lulus pada +44 dan +45 di origin lokal terisolasi. Pemilih berkas, posting CSV, ekspor XLSX, pencarian SKU persis, checkout, serta unduhan teks dan PDF terverifikasi. Build Web meluluskan dry run Wasm. |
| APK | Build fixture dan paket mandiri lulus. Paket mandiri 0.5.9+45 berisi tiga ABI. Pemeriksaan sertifikat, identitas, ELF dan ZIP 16 KiB lulus. SHA-256 APK `386be239f34c2750053d5db7fc7c20eaa9e27124653c5027ae4924469156db64`. |
| SQLCipher +43 pada Poco F6 dan DV8910 | Masing-masing 10 kasus lulus. APK fixture lama dipulihkan. Sebanyak 1.886 sidik jari fixture Poco dan 1.658 sidik jari fixture DV8910 cocok. Paket operasional dan mandiri pada Poco cocok masing-masing 6 dan 117 berkas selama pengujian. |
| SQLCipher +43 pada Realme C11 | 10 kasus lulus dengan transkrip lengkap. APK fixture awal dipulihkan dan 89 sidik jari cocok. |
| SQLCipher +44 pada Realme C11 | 11 kasus lulus termasuk reimpor Sederhana. APK fixture awal dipulihkan dan 103 sidik jari cocok. Perangkat kemudian dikembalikan untuk penggunaan pribadi. |
| SQLCipher +45 pada Realme C11 | Transkrip mencapai 10 kasus lulus. Android menampilkan ANR untuk paket integrasi ketika kasus terakhir tentang backup terverifikasi dan pembaruan atribut sedang berjalan. Uji dihentikan tanpa hasil terminal suite. APK fixture awal dipulihkan dan 119 sidik jari awal cocok. |
| SQLCipher +44 pada Poco F6 | 11 kasus lulus. APK fixture lama dan 1.916 sidik jari fixture cocok. Pada uji dengan paket mandiri berhenti, paket operasional dan mandiri masing-masing mencocokkan 6 dan 117 sidik jari. |
| SQLCipher +44 pada DV8910 | 11 kasus lulus setelah pemilih berbagi sintetis ditutup. APK fixture awal dipulihkan dan 1.672 sidik jari cocok. |
| Pemasangan mandiri Poco F6 | Paket `com.example.kasir_app.skybee` diperbarui in-place +42→+43→+44→+45. Pada langkah akhir UID, sertifikat dan 105 sidik jari file cocok sebelum startup. Kasir tampil dan bukti skema 65 cocok. Migrasi tidak diperlukan. |
| Analisis dan dokumentasi | Analyzer bersih. Inventaris memetakan seluruh 141 file UI. Sebanyak 95 pesan M5.9 memiliki pasangan metadata ID/EN. Audit lokalisasi penuh tetap menemukan 294 metadata lama yang kosong per locale, sesuai baseline. |
| Android JVM | 30 kasus lulus untuk nama dokumen, barrier ekspor/reset, arsip portabel dan transport printer. |
| Berbagi Android | Fixture DV8910 membuat PDF sintetis 90 baris dan membuka pemilih berbagi Android. APK fixture awal dan 1.672 sidik jari cocok. Tidak ada aplikasi tujuan atau penerima yang dipilih. |
| Pemilih berkas Android +43/+44 | Pemilih terbuka pada Realme C11, tetapi putaran +43 melewati batas waktu. APK awal dan 103 sidik jari cocok. Profil emulator 16 KiB +44 sempat membaca CSV sintetis dengan SKU berawalan nol. Pemilih tulis mengembalikan galat `report_unavailable` dan OS beberapa kali menghentikan proses fixture akibat tekanan memori. |
| Pemilih berkas Android +45 pada Realme C11 | DocumentsUI membuka pemilih, tetapi fixture melewati batas waktu sebelum menerima berkas sintetis. APK fixture awal dipulihkan, 119 sidik jari cocok dan task pemilih uji ditutup. |
| Pemilih berkas Android +45 pada emulator 16 KiB | Lulus dalam mode profile AOT. DocumentsUI membuka CSV sintetis dan mempertahankan SKU dengan nol di depan. Ekspor terpilih cocok byte per byte dengan fixture setelah penulisan dan pembacaan kembali. APK awal dipulihkan dan enam sidik jari paket biasa pada klon cocok. Klon ditutup. |
| Pengiriman ke tujuan nyata, kompatibilitas vendor, TalkBack dan struk kertas | Belum diverifikasi pada kandidat. |

### Pengukuran dekode CSV Windows

Host Intel64 model 183 dengan 24 prosesor logis. Satu sampel per jumlah
baris. Memori maksimum mencakup seluruh proses pengujian. Angka ini
mengukur dekode, tanpa waktu SQL atau respons perangkat fisik.

| Baris sintetis | Ukuran CSV | Waktu | RSS maksimum proses |
| --- | ---: | ---: | ---: |
| 1.000 | 49.809 byte | 8,818 ms | 184 MiB |
| 10.000 | 517.809 byte | 26,294 ms | 195 MiB |
| 50.000 | 2.677.809 byte | 58,354 ms | 220 MiB |

Putaran tambahan di salinan kerja terisolasi mengukur CSV 1.000/10.000/50.000
baris dalam 13,237/28,378/85,616 ms. Skenario SQL memakai tiga kolom barang
tanpa pelacakan stok. Setiap file dipindai untuk menemukan duplikasi dan
satu halaman 100 baris diposting. Angka commit tidak mewakili posting seluruh
file. RSS adalah puncak proses Windows selama suite.

| Baris sumber | Pratinjau halaman | Lease pratinjau maksimum | Commit 100 baris | Lease commit | RSS puncak |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1.000 | 245,378 ms | 58,794 ms | 517,707 ms | 515,628 ms | 281 MiB |
| 10.000 | 234,689 ms | 40,306 ms | 427,134 ms | 427,044 ms | 281 MiB |
| 50.000 | 225,079 ms | 29,957 ms | 390,944 ms | 390,858 ms | 340 MiB |

Angka tersebut merupakan sampel tunggal. Posting seluruh 50.000 baris
dan checkout serentak selama impor belum diuji.

### Pengukuran DV8910

Fixture Android 11 profile AOT (`armeabi-v7a`, RAM terlapor 3,68 GiB)
memakai SQLCipher dan tiga kolom CSV sintetis untuk barang tanpa stok
terlacak. Dekode mencakup pengiriman ke isolate. Waktu pratinjau mencakup
pemetaan dan pemeriksaan. Waktu tulis mencakup satu halaman 100 baris.
Jeda loop diukur dengan timer 20 ms pada isolate pemanggil dan RSS
merupakan puncak seluruh proses. Satu sampel diambil per ukuran.

| Baris sumber | Ukuran | Dekode | Pratinjau / lease maksimum | Commit / lease maksimum | Jeda loop maksimum | RSS puncak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1.000 | 41.803 byte | 21,082 ms | 9,312 / 1,853 s | 36,420 / 36,420 s | 23,823 ms | 198 MiB |
| 10.000 | 457.803 byte | 142,958 ms | 9,431 / 1,854 s | 36,420 / 36,420 s | 30,076 ms | 204 MiB |
| 50.000 | 2.377.803 byte | 734,874 ms | 9,888 / 1,845 s | 36,419 / 36,419 s | 35,928 ms | 222 MiB |

Ketiga ukuran lulus dan memposting masing-masing 100 baris. APK fixture
sebelumnya dipulihkan dan 1.688 sidik jari cocok. Lease tulis sekitar 36
detik dapat menunda operasi DB lain. Timer tidak mengukur frame Flutter
atau waktu tunggu dari klien LAN. Batas kinerja untuk posting massal pada
perangkat lambat masih terbuka.

### Catatan penerimaan perangkat

Putaran awal Poco F6 sampai backup lokal dan pembaruan atribut lulus,
dengan timeout per kasus pada round-trip. DV8910 mengalami timeout harness
pada round-trip dan render struk. Fixture awal dan sidik jari terlindungi
kembali pada kedua perangkat. Realme C11 mengalami timeout saat setup
fixture serta putus ADB. APK integrasi sebelumnya dipulihkan dengan hash
yang cocok dan 81 berkas cocok selama pemulihan. Baseline awal Realme
tidak sempat direkonsiliasi setelah putus ADB. Fixture berikutnya memisahkan
tes parser dari setup SQLCipher dan memakai batas waktu kasus SQL yang
sesuai biaya setup perangkat. Putaran kedua lulus 10 kasus dan mencocokkan
75 berkas, tetapi logcat akhir hanya menyimpan dua nama. Runner dengan
pencatatan bertahap menutup pemeriksaan tersebut pada putaran ketiga.

Paket +44 memperbaiki reimpor ekspor Sederhana ketika penanda kedaluwarsa
tersimpan sebagai salah, dengan uji yang juga menolak aktivasi fitur
yang tersembunyi. Format numerik XLSX dipindah ke digit desimal tepat,
termasuk eksponen, tanpa pembulatan biner.

Paket +45 memperbaiki alur pilihan saat Android mengunci sesi Pemilik
ketika membuka pemilih. Masukan terpilih bisa ditinjau setelah masuk
kembali. Ekspor memilih lokasi dahulu dan membutuhkan tindakan tulis
terpisah setelah akses Pemilik terverifikasi. Putaran awal fixture +45
pada emulator berhenti karena harness tidak meneruskan sentuhan perangkat.
APK fixture dipulihkan pada klon yang kemudian ditutup. Enam sidik jari
paket biasa pada klon tidak seluruhnya cocok, sehingga putaran tersebut
tidak dipakai sebagai bukti isolasi paket biasa.

Pada putaran +44 awal di Poco, 11 kasus lulus. APK fixture dan sidik jari
file operasional cocok. Hash berkas utama paket mandiri yang masih hidup
berubah, sementara 116 sidik jari lainnya cocok. Perubahan baris bisnis
tidak diperiksa pada interval itu. Putaran berikutnya memulai baseline
setelah menghentikan paket mandiri dan semua 117 sidik jari cocok.

Setelah tes berbagi DV8910, pemilih Android masih tampil pada task
integrasi sintetis. Menutup pemilih tanpa memilih penerima memungkinkan
fixture SQLCipher baru melanjutkan. Catat kondisi ini terpisah dari
hasil penyerahan PDF ke pemilih.

### Regresi Windows

Putaran luas awal selesai dengan 1.168 lulus, 11 dilewati dan dua kegagalan.
Tes otorisasi retensi lama melewati batas waktu 30 detik pada putaran
paralel. Kasus yang sama lulus saat dijalankan tersendiri pada baseline
dan kandidat. Suite M5.9 gagal dimuat pada putaran yang berlangsung
selama perubahan suite. Putaran terarah kandidat akhir lulus 17 cek
termasuk empat preset, round-trip Sederhana, PDF, layout dan benchmark.
Putaran luas kandidat +44 memakai sumber dari pengujian terarah tersebut.
Putaran ini selesai dengan 1.181 lulus, 11 dilewati dan tanpa kegagalan.
Putaran terarah +45 lulus 52 kasus mencakup M5.9, keamanan sesi Pemilik,
kebijakan struk kertas serta harga beli dan laba parsial. Tes pemilih
memastikan sesi kembali terkunci, penulisan ditolak ketika terkunci,
penulisan sah setelah masuk kembali, dan kunci eksplisit membatalkan
tujuan sebelumnya.
