# M5.9 · Impor dan ekspor katalog serta struk digital

**Status OPEN.** Baseline `1a8e745`, versi 0.5.8+42. Kandidat 0.5.9+44
tetap memakai skema 65. Endpoint kasir, printer, histori, backup dan LAN
tetap memakai penulis domain masing-masing.

## Migrasi katalog

1. Buka **Pengelolaan → Gudang → Barang → Lainnya → Impor dan ekspor katalog**
   sebagai Pemilik. Pilih jenis data dan berkas XLSX, CSV atau TSV.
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
| Web Chromium | Lulus pada origin lokal terisolasi. Pemilih berkas, posting CSV, ekspor XLSX, pencarian SKU persis, checkout, serta unduhan teks dan PDF terverifikasi. Build Web meluluskan dry run Wasm. |
| APK | Build debug fixture dan paket mandiri lulus. Paket mandiri 0.5.9+43 berisi tiga ABI. Pemeriksaan sertifikat, identitas dan ZIP 16 KiB lulus. |
| SQLCipher +43 pada Poco F6 dan DV8910 | Masing-masing 10 kasus lulus. APK fixture lama dipulihkan. Sebanyak 1.886 sidik jari fixture Poco dan 1.658 sidik jari fixture DV8910 cocok. Paket operasional dan mandiri pada Poco cocok masing-masing 6 dan 117 berkas selama pengujian. |
| SQLCipher +43 pada Realme C11 | 10 kasus lulus dengan transkrip lengkap. APK fixture awal dipulihkan dan 89 sidik jari cocok. |
| SQLCipher +44 pada Realme C11 | 11 kasus lulus termasuk reimpor Sederhana. APK fixture awal dipulihkan dan 103 sidik jari cocok. Perangkat kemudian dikembalikan untuk penggunaan pribadi. |
| Pemasangan mandiri Poco F6 | Paket `com.example.kasir_app.skybee` diperbarui in-place dari +42 ke +43. UID, sertifikat dan 105 sidik jari file cocok sebelum startup. Kasir tampil dan bukti skema 65 tetap cocok. Migrasi tidak diperlukan. |
| Analisis dan dokumentasi | Analyzer bersih. Inventaris memetakan seluruh 141 file UI. Sebanyak 91 pesan M5.9 memiliki pasangan metadata ID/EN. Audit lokalisasi penuh tetap menemukan 294 metadata lama yang kosong per locale, sesuai baseline. |
| Berbagi Android | Fixture DV8910 membuat PDF sintetis 90 baris dan membuka pemilih berbagi Android. APK fixture awal dan 1.672 sidik jari cocok. Tidak ada aplikasi tujuan atau penerima yang dipilih. |
| Pemilih berkas Android | Android DocumentsUI membuka pemilih pada Realme C11. Otomasi tidak memperoleh berkas pilihan sebelum timeout. APK awal dan 103 sidik jari cocok. Emulator 16 KiB pertama membuka pemilih, lalu OS menghentikan proses fixture karena tekanan memori. |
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

Angka tersebut merupakan sampel tunggal, tanpa posting penuh 50.000 baris,
benchmark memori rendah Android atau checkout serentak saat impor.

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

### Regresi Windows

Putaran luas awal selesai dengan 1.168 lulus, 11 dilewati dan dua kegagalan.
Tes otorisasi retensi lama melewati batas waktu 30 detik pada putaran
paralel. Kasus yang sama lulus saat dijalankan tersendiri pada baseline
dan kandidat. Suite M5.9 gagal dimuat pada putaran yang berlangsung
selama perubahan suite. Putaran terarah kandidat akhir lulus 17 cek
termasuk empat preset, round-trip Sederhana, PDF, layout dan benchmark.
Putaran luas kandidat +44 memakai sumber dari pengujian terarah tersebut.
