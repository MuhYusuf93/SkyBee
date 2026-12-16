# M5.9 · Impor dan ekspor katalog serta struk digital

**Status CLOSED · 16 Desember 2026.** Baseline `1a8e745`, versi 0.5.8+42. Implementasi +44
tercatat pada `a8ff4b3` dan kandidat +45 pada `a66cebc`.
Sumber stabilisasi 0.5.9+46 `c9a2317` terverifikasi pada `main`.
Skema tetap 65. Endpoint kasir, printer, histori, backup dan LAN tetap
memakai penulis domain masing-masing.

Gerbang akhir lulus. Pemilih fisik dan kasus backup/pembaruan lulus pada
Realme, sampel checkout tumpang tindih lulus pada kedua perangkat ARM32,
dan pengguna menerima waktu tunggu khusus tahap snapshot backup.
Windows, analyzer, Web, identitas APK dan startup Poco lulus.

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
pembacaan SQL hingga 20 baris per giliran dan konfirmasi mencakup maksimal
100 baris. Pencatatan memakai kelompok hingga dua baris. Setiap kelompok
atomik dan mencatat buktinya dalam transaksi yang sama. Operasi kasir dapat
mengambil giliran di antara kelompok. Jika operasi lain mengubah revisi atau
Pemilik membatalkan, kelompok yang sudah berhasil tetap tercatat. Tinjau
ulang halaman yang sama untuk melanjutkan. Bukti kelompok dan bukti halaman
kandidat lama tetap dikenali. Halaman berikutnya memerlukan konfirmasi
terpisah. Belum tersedia posting otomatis seluruh file di latar belakang.

Pembaruan atribut mensyaratkan backup lokal terverifikasi. Ekspor snapshot
dan fingerprint sumber dibuat dengan sumber tertahan pada revisi yang sama.
Pemeriksaan salinan tertutup dilakukan setelah koneksi sumber dilepas.
Perubahan revisi saat backup tetap membatalkan izin posting dari tinjauan itu.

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
| Web Chromium | Lulus pada +44, +45 dan build akhir +46 di origin lokal terisolasi. Pemilih berkas, posting CSV, ekspor XLSX, pencarian SKU persis, checkout, serta unduhan teks dan PDF terverifikasi. Build Web meluluskan dry run Wasm. |
| APK | Build fixture dan paket mandiri lulus. Paket mandiri 0.5.9+46 berisi tiga ABI. Pemeriksaan sertifikat, identitas, ELF dan ZIP 16 KiB lulus. SHA-256 APK `a57769803d1d6dc738dd8019750fdf5630e42df644bd8e87a5c9b27c957dc8a2`. |
| SQLCipher +43 pada Poco F6 dan DV8910 | Masing-masing 10 kasus lulus. APK fixture lama dipulihkan. Sebanyak 1.886 sidik jari fixture Poco dan 1.658 sidik jari fixture DV8910 cocok. Paket operasional dan mandiri pada Poco cocok masing-masing 6 dan 117 berkas selama pengujian. |
| SQLCipher +43 pada Realme C11 | 10 kasus lulus dengan transkrip lengkap. APK fixture awal dipulihkan dan 89 sidik jari cocok. |
| SQLCipher +44 pada Realme C11 | 11 kasus lulus termasuk reimpor Sederhana. APK fixture awal dipulihkan dan 103 sidik jari cocok. Perangkat kemudian dikembalikan untuk penggunaan pribadi. |
| SQLCipher +45 pada Realme C11 | Transkrip akhir yang dipulihkan mencatat 11 lulus, termasuk backup dan pembaruan atribut. Waktu ANR dalam arsip Android adalah 22:49:23, lebih awal daripada kasus terakhir pada 22:53:01. Saat pemulihan APK fixture, 119 sidik jari awal cocok. |
| SQLCipher +46 pada Realme C11 | Kasus terarah backup terverifikasi dan pembaruan atribut lulus dengan hasil terminal dan tanpa ANR. APK lama dipulihkan dan 142 sidik jari awal cocok. |
| SQLCipher +44 pada Poco F6 | 11 kasus lulus. APK fixture lama dan 1.916 sidik jari fixture cocok. Pada uji dengan paket mandiri berhenti, paket operasional dan mandiri masing-masing mencocokkan 6 dan 117 sidik jari. |
| SQLCipher +44 pada DV8910 | 11 kasus lulus setelah pemilih berbagi sintetis ditutup. APK fixture awal dipulihkan dan 1.672 sidik jari cocok. |
| Pemasangan mandiri Poco F6 | Paket `com.example.kasir_app.skybee` diperbarui in-place hingga +46. Pada langkah +45→+46 UID, sertifikat dan 105 sidik jari file cocok sebelum startup. Kasir tampil dan bukti skema 65 cocok. Migrasi tidak diperlukan. |
| Analisis dan dokumentasi | Analyzer bersih. Inventaris memetakan seluruh 141 file UI. Sebanyak 96 pesan M5.9 memiliki pasangan metadata ID/EN. Audit lokalisasi penuh tetap menemukan 294 metadata lama yang kosong per locale, sesuai baseline. |
| Android JVM | 30 kasus lulus untuk nama dokumen, barrier ekspor/reset, arsip portabel dan transport printer. |
| Berbagi Android | Fixture DV8910 membuat PDF sintetis 90 baris dan membuka pemilih berbagi Android. APK fixture awal dan 1.672 sidik jari cocok. Tidak ada aplikasi tujuan atau penerima yang dipilih. |
| Pemilih berkas Android +43/+44 | Pemilih terbuka pada Realme C11, tetapi putaran +43 melewati batas waktu. APK awal dan 103 sidik jari cocok. Profil emulator 16 KiB +44 sempat membaca CSV sintetis dengan SKU berawalan nol. Pemilih tulis mengembalikan galat `report_unavailable` dan OS beberapa kali menghentikan proses fixture akibat tekanan memori. |
| Pemilih berkas Android +45 pada Realme C11 | DocumentsUI membuka pemilih, tetapi fixture melewati batas waktu sebelum menerima berkas sintetis. APK fixture awal dipulihkan, 119 sidik jari cocok dan task pemilih uji ditutup. |
| Pemilih berkas Android +45 pada emulator 16 KiB | Lulus dalam mode profile AOT. DocumentsUI membuka CSV sintetis dan mempertahankan SKU dengan nol di depan. Ekspor terpilih cocok byte per byte dengan fixture setelah penulisan dan pembacaan kembali. APK awal dipulihkan dan enam sidik jari paket biasa pada klon cocok. Klon ditutup. |
| Pemilih berkas Android +46 pada Realme C11 | Lulus. Pemilih membuka Downloads, pengguna menyentuh satu CSV sintetis, dan Android mengembalikan URI `content`. SkyBee membaca CSV dan memvalidasi SKU `000912` setelah Pemilik masuk kembali. Ekspor Android lulus baca ulang dan cocok byte per byte. APK awal, 140 sidik jari fixture serta pembersihan dua berkas sintetis terverifikasi. |
| Pengiriman ke tujuan nyata, kompatibilitas vendor, TalkBack dan struk kertas | Belum diverifikasi pada kandidat. |
| Windows +46 | Regresi penuh lulus dengan 1.184 kasus lulus, 11 dilewati, dan tanpa kegagalan. Empat uji terarah juga lulus sebelum regresi penuh. |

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

### Pengukuran stabilisasi dengan checkout yang bertumpang tindih

Satu sampel per mode pada masing-masing ARM32. Fixture profile AOT
merender layar Flutter, membaca 1.000 baris sintetis dan meninjau 100.
Lookup SKU dan checkout telah dimulai saat transaksi tulis pertama
masih memegang koneksi. Angka sejarah 36,42 detik diukur pada fixture
domain tanpa layar Flutter; tabel berikut membandingkan kedua mode
dalam fixture interaktif yang sama.

| Perangkat | Lease terpanjang, 100 → 2 | Lookup persis, 100 → 2 | Checkout, 100 → 2 | RSS puncak |
| --- | ---: | ---: | ---: | ---: |
| DV8910 | 2.534 → 140 ms | 1.956 → 74 ms | 2.092 → 214 ms | 210 MiB |
| Realme C11 | 2.791 → 142 ms | 2.181 → 87 ms | 2.337 → 229 ms | 175 MiB |

Mode lama mencatat 100 baris sebelum checkout dapat berjalan. Mode baru
mencatat dua baris, membiarkan checkout selesai, kemudian menghentikan
halaman karena checkout mengubah revisi. Tinjauan ulang mengenali dua
baris yang telah tersimpan dan menampilkan 98 yang masih bisa dicatat.
Nilai checkout terverifikasi. Sampel teramati memenuhi ambang checkout
ARM32 1.200 ms sebagai pembanding beban pada M5.8. Sampel ini tidak
menetapkan p95 atau mengukur transit jaringan LAN.

Backup sebelum pembaruan atribut diuji terpisah, satu sampel per mode pada
Realme. Waktu lease terlama turun dari 5.491 ms menjadi 3.849 ms. Waktu
membuat dan membuka arsip terverifikasi turun dari sekitar 9,1 s menjadi
8,4 s. Verifikasi salinan berjalan setelah lease sumber dilepas. Snapshot
sumber yang konsisten tetap menahan koneksi sehingga checkout dapat
menunggu sementara pada tahap ini. Batas 1.200 ms di atas digunakan untuk
pencatatan biasa dengan checkout tumpang tindih, dan bukan hasil sampling
checkout serentak selama backup. Pada 16 Desember 2026, pengguna
menyetujui waktu tunggu khusus snapshot backup ini untuk M5.9.
Persetujuan itu berlaku untuk tahap backup sebelum pembaruan atribut.

### Kronologi ANR dan pemilih Realme

Arsip exit Android mengaitkan ANR PID fixture `17815` dengan 22:49:23.
Waktu itu berada pada skenario round-trip CSV Sederhana. Stack main
berada pada callback display VSync dan menunggu di ART/CheckJNI.
Penyebab penundaan runtime Android yang lebih dalam tidak terekam.
Log fixture terus berjalan setelah ANR, memulai kasus backup pada
22:53:01 dan memberi hasil lulus terminal pada 22:53:48. Kasus backup
yang sama juga lulus sendiri tanpa ANR. Fixture +46 merender layar,
mendapat hasil terminal tanpa ANR, dan membuktikan pembuatan backup,
verifikasi arsip, pembaruan atomik dan idempotensi dengan alur layanan
produksi pada data sintetis.

Pada Realme, otomasi ADB dapat membuka pemilih dan menemukan fixture,
tetapi sentuhan sintetis tidak menghasilkan callback pemilihan.
Pada putaran +46 dengan folder Downloads sebagai lokasi awal fixture,
sentuhan fisik memberi callback URI pada 23:17:26. Aplikasi menerima
byte pada 23:17:26, memvalidasi pratinjau setelah autentikasi ulang,
dan membaca ulang ekspor pada 23:18:00. Hasil itu melokalisasi hambatan
putaran lama pada interaksi otomasi dengan pemilih OEM, sebelum SkyBee
membaca berkas. Mekanisme internal OEM yang mengabaikan sentuhan
sintetis tidak teridentifikasi.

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

### Cakupan regresi stabilisasi

Bukti parser, round-trip, SKU persis, snapshot struk dan matriks SQLCipher
+44/+45 tetap menjadi baseline. Perubahan +46 berfokus pada pemenggalan
transaksi, audit dan resume, durasi lease backup serta alat uji Android.
Karena batas transaksi dan verifikasi backup berubah, Windows menjalankan
regresi penuh pada kandidat akhir. Tes terarah baru menguji fingerprint
yang sama dengan pembacaan metadata berkelompok, pemulihan pencatatan
setelah checkout dan konsistensi nomor rilis yang masuk manifest.

Perangkat tidak mengulang semua ukuran CSV, kombinasi preset, pengiriman
struk atau seluruh pengujian SQLCipher. DV8910 dan Realme memakai satu
beban tumpang tindih yang sama, Realme mengulang celah pemilih dan kasus
backup, dan Poco memverifikasi distribusi serta startup. Perubahan akhir
setelah bukti fisik memperbaiki pemetaan duplikat saat pratinjau dan
string versi dalam manifest. Pratinjau konflik serta manifest versi
diverifikasi ulang pada host. SKU tunggal di fixture SAF, semantik
kelompok benchmark dan pemeriksaan integritas arsip tetap berlaku.
