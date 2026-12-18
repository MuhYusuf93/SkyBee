# M5.13.1 · Hierarki dan Pencarian Cepat Pengaturan

Basis implementasi lokal dan GitHub adalah `e991bec97bf4fdaacef9314a6b529e9c6659d5ab`,
M5.13 pascapenutupan pada 0.5.13+55. Kandidat M5.13.1 memakai
**0.5.13+56 / skema 71**. Penomoran build mengikuti seri versi aplikasi
0.5.13. Basis data tidak memerlukan migrasi.

## Fase A · Hierarki dan sumber konfigurasi

| Urutan | Kelompok | Kontrol, tujuan dan sumber |
| --- | --- | --- |
| 1 | Toko & Operasional | Mata uang terkunci sesuai data, nama, alamat/kode pos, kontak, zona dan wilayah telepon berada pada form identitas. Logo Android memakai aset store melalui layanan logo yang sama. Profil toko memakai opsi, perbandingan, simulasi dan pratinjau yang berlaku. Pola pengelolaan membuka editor peran dengan dependensi stok dan PIN. |
| 2 | Kasir & Pembayaran | Pintasan memakai preferensi UI yang sama. Nominal uang cepat mengikuti mata uang aktif dan menulis daftar yang sama melalui otorisasi Pemilik. Bayar tetap memiliki jalur Kasir. Metode pembayaran membuka master dan pemilih instrumen untuk gambar QRIS serta MDR. Biaya admin, pencatatan kas dan pembulatan tetap editor terpisah. |
| 3 | Katalog & Stok | Pelacakan stok memakai pratinjau konflik yang berlaku. Fitur katalog memakai opsi profil untuk kategori, supplier, rak, barcode, kelompok, ukuran, kemasan, biaya, stok awal, kedaluwarsa dan garansi. Tampilan form mengatur ringkas/lengkap dan isian wajib. Opname lanjutan dan tagihan/retur supplier memakai proposal profil. Peringatan persediaan mengatur hari kedaluwarsa dan membuka peringatan turunan. Stok minimum produk tetap di form barang. |
| 4 | Harga & Promo | Editor fokus memakai revisi dan proposal profil yang sama untuk grosir manual, promo lama dan tujuh opsi harga adaptif. Peringatan harga rendah tetap memakai ambang jual nominal per mata uang. Editor harga SKU dan promo berada di menu operasional. |
| 5 | Pelanggan & Loyalitas | Wajib menghubungkan member dan identitas pelanggan Kasbon membuka kontrol yang sudah ada. Editor loyalitas menyimpan poin dan tier secara independen. |
| 6 | Struk & Printer | Isi struk menyimpan ucapan dan visibilitas dalam satu transaksi CAS terpisah dari identitas; pratinjau memakai draf. Kebijakan struk mengikuti dukungan platform. Pemilik dapat memilih printer Bluetooth/USB dan profil label tersimpan. Form profil label memakai editor dan validasi yang sama tanpa barang maupun pekerjaan cetak. Detail barang tetap membuka jalur cetak produk. |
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

Status **dalam verifikasi**. Dua regresi fase A untuk draf/expansion dan
dropdown mata uang serta enam tes fase B terarah lulus. Fixture profil
Realme C11 lulus dengan p95 indeks 3,530 ms dan input ke hasil 79,230 ms
dari 42 sampel; Backup Aman dan Sederhana lulus. Poco F6 menyelesaikan
alur yang sama, tetapi pembanding file `.skybee` yang masih aktif
mencatat satu perubahan pada database. Putaran tersebut tidak membuktikan
isolasi penuh. [Checkpoint, bukti, dan langkah lanjut](M5131_CHECKPOINT.md).

## Roadmap

Foto produk opsional M5.13.2 masih dipertimbangkan dan memerlukan
persetujuan terpisah. M5.14 Manajemen Pajak dan M5.15 Manajemen Keuangan
Usaha mengikuti [rencana terpisah](PLAN.md). Histori penutupan M5.13 tetap
berada pada [laporan sebelumnya](M513_ACCEPTANCE.md).
