# Alur lengkap aplikasi SkyBee Kasir

**Baseline mandiri terverifikasi 0.5.17+98 · skema 95. Kandidat M5.7.4 0.5.17+99 · skema 96 · OPEN.** Panduan memakai
label UI Indonesia. Rute kandidat M5.7.4 ditandai pada [alur kedaluwarsa](#alur-kedaluwarsa).
Panduan mencakup koreksi saldo pratinjau, keterangan transaksi laci, dan pemulihan pengiriman keuangan V76. [Penerimaan koreksi M5.15.1](M5151_POST_CLOSURE_CORRECTION.md).
[Bukti M5.14](M514_ACCEPTANCE.md) · [Bukti M5.13.1](M5131_ACCEPTANCE.md) · [Bukti M5.13](M513_ACCEPTANCE.md) · [Handoff M5.12](M512_FINAL_REPORT.md).


## Daftar isi

- [Istilah dan platform](#istilah-platform) · [Navigasi dan peran](#navigasi-peran)
- [Startup dan penyiapan](#alur-startup) · [Kasir](#alur-kasir) · [Quick dan Deep Search](#alur-pencarian)
- [Checkout, struk dan retur](#alur-bayar) · [Akses, PIN dan recovery](#alur-keamanan)
- [Penggajian, kasbon karyawan dan slip gaji](#alur-penggajian)
- [Gudang dan produk](#alur-gudang) · [Harga adaptif](#harga-adaptif-m510) · [Kelompok dan varian](#alur-kelompok)
- [Penerimaan dan opname](#alur-penerimaan) · [Supplier](#alur-supplier) · [Member dan kasbon](#alur-member) · [Sesi kas](#alur-kas)
- [Riwayat dan laporan](#alur-laporan) · [Printer dan label](#alur-printer)
- [Backup, jadwal dan pemulihan](#alur-backup) · [Pengaturan dan tampilan](#alur-pengaturan) · [Mode operasional](#alur-profil)
- [Gudang LAN](#alur-lan) · [Workspace Web dan demo](#alur-web) · [Interaksi fitur](#interaksi-fitur)
- [Inventaris source](#inventaris-source) · [Checklist visual](#checklist-visual) · [Catatan audit dan bukti](#audit-dokumentasi)

<a id="paket-uji-eksternal"></a>

## Platform dan paket aplikasi

| Lingkungan | Identitas dan batas |
| --- | --- |
| Android mandiri | `com.example.kasir_app.skybee` +90/V92 terverifikasi di Poco F6. Android Owner adalah pengguna OS dan Pemilik adalah peran SkyBee. [Bukti +90](evidence/m561/rollout-poco-90.json). |
| APK Android operasional | `com.example.kasir_app`. Build kandidat M5.6.1 dan status verifikasi dicatat di [penerimaan](M561_ACCEPTANCE.md). |
| Android integrasi | `com.example.kasir_app.integration` memakai paket dan data fixture sendiri. |
| Android uji eksternal historis | `com.example.kasir_app.external` 0.5.8+41 memakai sertifikat uji dan sandbox terpisah. Pada setup kosong, pilih **Lanjutkan Toko Lama → Pulihkan dari file backup** dan gunakan arsip serta Kode-A DEMO. [Petunjuk paket eksternal](SKYBEE_EXTERNAL_RELEASE.md). |
| Web standar | Origin dan profil browser memiliki workspace masing-masing. Chromium V79 memulihkan arsip sehat dan mempertahankan penerima saat klaim bruto yang tidak didukung ditolak. [Bukti V79](evidence/m5152-refinement/web-result.json) · [Ruang kerja Web](#alur-web). |
| Demo | Workspace sintetis Web `?demo=github` dan varian Android eksplorasi/transfer terpisah dari ruang kerja toko. |
| Gudang LAN | Satu klien Android opsional. Host memegang katalog, kunci penulisan dan data toko resmi. [LAN-01–05](#alur-lan). |

<a id="istilah-platform"></a>

## 1. Cara membaca, istilah dan batas bukti

ID seperti `KAS-01` tetap dipakai walaupun desain layar berubah. Satu ID dapat
memiliki subkeadaan `loading`, `empty`, `error`, `dialog` dan beberapa gambar
scroll. Nama tombol di bawah memakai Bahasa Indonesia; menu bahasa ID/EN
mengganti label yang sama. **Simpan draft** menyimpan pekerjaan, sedangkan
**Konfirmasi** pada dokumen bisnis melakukan pencatatan final. Detail tiap alur
menjelaskan pengecualiannya: editor penerimaan langsung memang mencatat stok
ketika disimpan, berbeda dari editor baris draft nota.

- **SKU dan satuan dasar.** Satu SKU memiliki satu saldo dasar dengan label
  seperti botol atau pcs. Kemasan mengalikan satuan dasar melalui faktor
  bulat. Dua dus isi 24 setara 48 botol, tanpa informasi apakah dus masih
  tersegel. Berat atau volume menyatakan isi varian SKU.
- **HPP, karantina dan reservasi.** HPP transaksi adalah biaya saat penjualan.
  Karantina memisahkan barang yang tidak bebas dijual. Reservasi menahan
  stok untuk pengiriman retur supplier.
- **Reversal dan revisi.** Reversal menambah catatan pembalik. Generasi dan
  revisi menjaga agar draf lama tidak menimpa fakta resmi yang sudah berubah.
- **Host, klien Gudang dan Drive.** Host memegang data resmi. Klien Gudang
  memasangkan akses penerimaan LAN. Drive menyimpan arsip cadangan toko.

Jejak bukti dibedakan:

- **S**: ditelusuri dari source, termasuk route bersyarat dan form privat.
- **H**: kontrak/service atau widget sudah diuji pada host; ini bukan bukti
  interaksi keyboard, kamera, Bluetooth atau TalkBack Android sesungguhnya.
- **D**: diamati pada perangkat; hasil M5.5 lama dan full-shift ada di
  `M55_ACCEPTANCE.md` dan `M55_SOAK.md`. Bukti untuk build M5.8 tercatat
  terpisah pada laporan milestone.
- **Tangkapan opsional**: checklist akhir untuk dokumentasi visual mendatang.
  Satu tangkapan tidak membuktikan komit, izin perangkat, atau performa.

<a id="navigasi-peran"></a>

## 2. Matriks menu, peran dan mode

Kasir adalah akses operasional lokal. **Kelola** membuka **Pengelolaan** lewat
akses Pemilik atau Gudang lokal sesuai pola kerja. Klien **Gudang LAN** memakai
identitas pairing sendiri. Izin ditentukan ulang oleh service ketika tindakan
berjalan. Pintasan mengikuti profil, kebijakan, konfigurasi, dan platform.

Nama jalur di bawah mengikuti UI Indonesia. **Pengelolaan** dalam jalur berarti
**Kasir → Kelola → autentikasi yang berlaku → Pengelolaan**. **Pengaturan toko**
berada pada menu Pemilik. Pada layar sempit tindakan sekunder dapat berada di
**Lainnya**. W berarti ruang Web lokal, A berarti Android. Tindakan lokal yang
tidak diberi pengecualian berlaku pada A/W. Rute LAN-03–05 memakai akses
pairing sendiri dan hanya mengikuti kemampuan yang ditawarkan host.

| Peran atau sesi | Akses operasional | Batas otorisasi |
| --- | --- | --- |
| Kasir | Cari, scan, keranjang, bayar, hasil transaksi, kasbon, retur dan tindakan kas sesuai kebijakan | Pengaturan toko, penyesuaian poin dan override tertentu membutuhkan akses Pemilik. Jadwal backup yang sudah berizin dapat dijalankan atau ditunda dari beranda Android. |
| Pemilik | **Kasir → Kelola → Pengelolaan** untuk Gudang, Member, Manajemen Karyawan, Keuangan, Riwayat, Laporan dan **Pengaturan toko** | PIN, autentikasi ulang atau biometrik Android mengikuti aksi dan kebijakan sesi. Peran ini mengakses penggajian dan kasbon karyawan saat fitur aktif, serta pajak, harga adaptif, loyalitas, laporan, transfer katalog, persetujuan Drive dan restore. |
| Gudang lokal | **Kasir → Kelola** melalui akses Gudang bila pola kerja menyediakan peran tersebut | Hak inventaris dan pemasok ditentukan oleh capability. Penggajian, pajak, harga adaptif, transfer katalog Pemilik, cadangan dan laporan keuangan memakai akses Pemilik. |
| Gudang LAN | **Koneksi LAN dengan Gudang** atau workspace pairing tersimpan | Katalog dan penerimaan sesuai izin host. Opname dan konfigurasi toko dijalankan pada host dengan akses lokal yang sesuai. |

| ID | Jalur utama dan tujuan | Akses dan kondisi | Rincian |
| --- | --- | --- | --- |
| BOOT-01, SETUP-01–07 | Buka aplikasi → Penyiapan toko / Kasir / Gudang LAN | Startup, setup hanya bila toko belum siap | [Startup](#alur-startup) |
| SETUP-02, BACK-02 | Penyiapan toko → Lanjutkan Toko Lama → Pulihkan dari file backup / Pulihkan dari Google Drive / Pulihkan cadangan web | Backup Aman dengan Kode-A/QR, Sederhana baru tanpa kode, Sederhana V1 dengan kunci asal, atau arsip Web sesuai edisi | [Penyiapan](#alur-startup), [Pemulihan](#alur-backup) |
| SETUP-03R | Penyiapan toko → Pengamanan pengelolaan → Simpan kode pemulihan → Sudah saya simpan | Jalur PIN, bukti sensitif | [Penyiapan](#alur-startup) |
| KAS-01–06 | Kasir → Nama, kode, atau barcode / Filter / Barang Favorit / Pindai dengan kamera → Daftar belanja | Kamera A, favorit sesuai pintasan | [Kasir](#alur-kasir) |
| KAS-05 | Kasir → Daftar belanja → **Ubah satuan** pada SKU → atur eceran dan kemasan | Muncul jika ada pilihan jual yang dapat dipakai atau draf memuat pilihan satuan. Dibuka dari baris keranjang. | [Retail First](#alur-kasir) |
| SRCH-01–03 | Kasir atau Gudang → Lihat semua hasil / Lihat semua varian → Pencarian katalog / Pencarian kelompok | Cakupan lokal dan remote mengikuti kemampuan host. Scan persis memakai jalur terpisah. | [Pencarian](#alur-pencarian) |
| PAY-01–04 | Kasir → Bayar → Metode pembayaran → Simpan penjualan → hasil/struk | Kasir, pengecualian struk melalui Pemilik | [Checkout](#alur-bayar) |
| PAY-03 | Bayar atau keranjang → Periksa hasil penjualan → struk asal ketika tersimpan | Kasir setelah akses dikonfirmasi. Pemeriksaan mengikuti draf asal. | [Checkout](#alur-bayar) |
| PAY-05 | Daftar belanja → Hubungkan member, atau Bayar → Hubungkan dengan member → cari/pilih atau Buat member baru | Satu draf. Tampil jika kategori, poin, tingkatan atau kebijakan member aktif. Saat Bayar mengikuti pintasan dan wajib untuk kasbon. | [Checkout](#alur-bayar) |
| PAY-05 | Bayar → Tukar poin → jumlah atau Batas penukaran → Tukar poin | Member tertaut dengan Poin belanja aktif dan saldo layak | [Checkout](#alur-bayar) |
| CFG-02 | Pengaturan toko → Pelanggan & Loyalitas → Loyalitas pelanggan | Pemilik. Simulasi sebelum menyimpan Poin belanja atau Tingkatan loyalitas otomatis. | [Pengaturan](#alur-pengaturan) |
| PAY-06 | Hasil transaksi atau detail Riwayat penjualan → Bagikan struk / Unduh struk → Teks struk atau Struk PDF | Kasir saat hasil tersimpan, Pemilik untuk salinan riwayat. Android memakai pemilih berbagi, Web mengunduh. | [Checkout](#alur-bayar) |
| RET-01–02 | Kasir → Retur penjualan → pilih penjualan/barang → catat retur / selesaikan refund → metode aktual dan sumber asal opsional | Kasir, override tertentu perlu Pemilik | [Retur](#alur-bayar) |
| RET-01–02 · Detail historis | Pengelolaan → Laporan → pilih baris retur, atau Pajak → kelompok → baris retur | Pemilik. Referensi penjualan, koreksi pajak dan rincian refund. | [Laporan](#alur-laporan) |
| FIN-01–03 | Pengelolaan → Keuangan → Akun keuangan / Saldo awal / Riwayat keuangan, atau Pengaturan toko → Pajak & Keuangan → Manajemen Keuangan Usaha | Pemilik, skema 73 atau lebih baru. Sederhana menampilkan kontrol akun dan pembayaran yang terlipat. | [Keuangan](#alur-keuangan-usaha) |
| FIN-04–08 | Pengelolaan → Keuangan → Pemasukan / Pengeluaran / Transfer / Transaksi keuangan lainnya / Riwayat / Kategori / Pengaturan. Kasir → Lainnya untuk izin input terbatas. | Pemilik atau kasir dengan izin eksplisit sesuai jenis. Koreksi keterangan dan pemulihan mulai V76. | [Keuangan](#alur-keuangan-usaha) |
| FIN-09–12 | Pengelolaan → Keuangan → Pencairan dana / Rekonsiliasi / Pengaturan pencairan dan rekonsiliasi / Pemulihan transaksi keuangan. | Pemilik. Aktivasi keuangan eksplisit sebelum posting. V79. | [Keuangan](#alur-keuangan-usaha) |
| FIN-13–17 | Pengelolaan → Laporan → Laporan Keuangan Usaha atau Keuangan → Buka Laporan Keuangan. | Pemilik. Cakupan jurnal dan pilihan profil sesuai laporan. V80. | [Laporan Keuangan Usaha](#laporan-keuangan-usaha) |
| FIN-18–23 | Pengelolaan → Laporan → Analitik Keuangan Usaha. | Pemilik. Aktivasi Keuangan eksplisit, opsi toko dan skema 81. | [Analitik Keuangan Usaha](#analitik-keuangan-usaha) |
| FIN24–28 | Pengelolaan → Keuangan → Investor & Kemitraan, atau Pengaturan toko → Pencarian Cepat → Pengaturan Investor & Kemitraan. | Pemilik lokal, aktivasi Keuangan dan skema 82. Opsi toko mengatur entri baru. | [Investor & Kemitraan](#investor-kemitraan) |
| CFG-03 · Pajak | Pengaturan toko → Pajak & Keuangan → Manajemen Pajak | Pemilik, semua preset. Aktivasi, klasifikasi, jadwal lokal, tinjauan dan konfirmasi. | [M5.14](M514_ACCEPTANCE.md) |
| CFG-03 | Pengaturan toko → Kasir & Pembayaran → Metode pembayaran → detail metode / Biaya admin sebagai pilihan tersendiri | Pemilik membuka dan menyimpan pengaturan | [M5.13](M513_ACCEPTANCE.md) |
| SEC-01–05 | Kasir → Kelola; Pengaturan toko → Data & Keamanan → Keamanan pengelolaan / Toko & Operasional → Pola pengelolaan toko | Pola kerja, akses rutin per peran, PIN/pemulihan dan biometrik bila tersedia | [Keamanan](#alur-keamanan) |
| EMP-01 | Pengelolaan → Manajemen Karyawan → Daftar / Tambah karyawan / Detail Karyawan → Riwayat Kepegawaian | Pemilik, V85 dan Manajemen Karyawan aktif. | [Karyawan](#alur-karyawan) |
| EMP-02 | Pengaturan toko → Toko & Operasional → Manajemen Karyawan, atau Pencarian Cepat → Manajemen Karyawan | Pemilik, V85. Aktivasi dapat diakses saat modul OFF. | [Karyawan](#alur-karyawan) |
| ATT-01–05 | Manajemen Karyawan → Kehadiran Harian dan Pengaturan toko → Pengaturan Absensi. Pintasan di Lainnya dan layar kunci Kasir. | Kandidat V88. Editor dan laporan untuk Pemilik. Absensi umum mengikuti verifikasi identitas dan kebijakan PIN. | [Absensi](#alur-absensi) |
| PRL-01–07 | Pengaturan toko → Pengaturan penggajian, serta Manajemen Karyawan → Penggajian / Analitik Karyawan | Pemilik mengelola slip dan kasbon. V91 menambah cutover opsional ke Keuangan, pembayaran kolektif, dan laporan karyawan. | [Penggajian](#alur-penggajian) |
| INV-01–10 | Pengelolaan → Gudang → Barang / Kategori / Supplier / Rak / Promo; Barang → Tambah barang atau Detail barang | Pemilik/Gudang lokal; tab dan tindakan mengikuti fitur dan izin | [Gudang](#alur-gudang) |
| INV-03 | Pengelolaan → Gudang → Barang → Tambah barang atau Detail barang → Ubah barang → Ukuran & kemasan → Multisatuan → Tambah satuan | Editor inventaris lokal, dengan **Multisatuan** aktif pada pengaturan toko | [Multisatuan](#alur-gudang) |
| INV-04/08 | Pengelolaan → Gudang → Barang → Detail barang → Grosir bertingkat, atau Gudang → Promo → Harga adaptif → Tambah / buka aturan → Simulasi promo | Pemilik dan flag harga terkait | [Harga adaptif](#harga-adaptif-m510) |
| MEM-01 | Pengelolaan → Member → ikon Kategori harga pelanggan, atau pilih member → Ubah data → Kategori harga pelanggan | Pemilik, kategori harga aktif. Pengecualian SKU memakai flag Harga khusus kategori. | [Member](#alur-member) |
| INV-EXP-01–03 | Pengelolaan → Gudang → Lainnya → Penanganan Kedaluwarsa | Pemilik/Gudang lokal ketika pendataan aktif. Nilai modal mengikuti izin Pemilik. | [Kedaluwarsa](#alur-kedaluwarsa) |
| INV-11 | Pengelolaan → Gudang → Barang → Lainnya → Impor dan ekspor katalog | Pemilik host lokal A/W. Pembaruan atribut katalog memakai backup lokal terverifikasi pada Android. | [Gudang](#alur-gudang) |
| INV-GRP-01–06 | Pengelolaan → Gudang → Per Kelompok → Tambah kelompok → Atur nilai awal bersama / Terapkan satuan ke kandidat terpilih, atau detail kelompok → Ubah atribut barang terpilih | Izin inventaris, grup dan multisatuan mengikuti fitur. Edit per SKU lewat Detail barang. | [Kelompok](#alur-kelompok) |
| REC-01–05 | Gudang → Draft barang masuk; dari baris Supplier atau Detail barang → Barang masuk | Gudang/Pemilik; foto/kamera A; pembayaran awal berscope nota | [Penerimaan](#alur-penerimaan) |
| SUP-01–08 | Gudang → Supplier → Syarat pembayaran / Tagihan supplier / Retur supplier / Kredit dan refund supplier / jadwal | Baca/retur sesuai izin Gudang; keuangan umum Pemilik, kemampuan dan kewajiban aktif | [Supplier](#alur-supplier) |
| MEM-01–02 | Pengelolaan → Member → Buat member / Ubah data / Riwayat member → Loyalitas pelanggan | Pemilik. Riwayat poin dan tingkatan, mode kategori, dan penyesuaian poin dengan autentikasi ulang. | [Member](#alur-member) |
| DEBT-01–02 | Kasir → Kasbon atau Lainnya → Kasbon → pilih pelanggan → Bayar kasbon / riwayat | Tombol cepat mengikuti preferensi; saldo resmi dari ledger | [Kasbon](#alur-member) |
| CASH-01–05 | Kasir → Kas dan pecahan uang → Buka sesi kas / Tutup sesi kas / Riwayat sesi dan jurnal; Pengaturan toko → Kasir & Pembayaran → Kebijakan pencatatan kas | Sesi/kebijakan berlaku; audit/histori tertentu Pemilik | [Kas](#alur-kas) |
| HIST-01–02 | Pengelolaan → Riwayat penjualan → detail dan koreksi | Pemilik | [Riwayat](#alur-laporan) |
| REP-01–03 | Pengelolaan → Laporan → Pilih periode / Riwayat pembayaran → rincian pengembalian / Laba & modal / Laporan stok dan supplier / Ekspor laporan | Pemilik. Biaya refund memerlukan PIN baru. Tujuan ekspor sistem A atau unduhan yang didukung W. | [Laporan](#alur-laporan) |
| PRINT-01–03 | Kasir → Printer Bluetooth / USB; hasil transaksi → cetak; Struk & Printer → Isi struk; Struk & Printer → Pengaturan label barang; Detail barang → Label QR barang | Transport fisik Android; isi dan kebijakan struk Pemilik; label melalui Gudang | [Printer](#alur-printer) |
| BACK-01–03 | Pengaturan toko → Data & Keamanan → Backup & Google Drive (A) / Cadangan ruang uji web (W); pemberitahuan jadwal pada beranda Kasir atau Pengelolaan (A) | Pengaturan dan arsip khusus Pemilik. Pemilik dan Kasir dapat menunda atau menjalankan jadwal Drive berizin. | [Backup](#alur-backup) |
| BACK-01 | Pengaturan toko → Data & Keamanan → Backup & Google Drive → Google Drive → Jadwal backup otomatis | Pemilik pada Android. Akun, persetujuan dan sakelar otomatis menentukan jadwal yang sah. | [Jadwal](#jadwal-backup) |
| BACK-01 | Beranda Kasir atau Pengelolaan → dialog Backup otomatis terjadwal → Cadangkan sekarang / Tunda 1 jam | Android, Pemilik dan Kasir untuk jadwal yang sudah disetujui. | [Jadwal](#jadwal-backup) |
| CFG-01–06 | Pengaturan toko → sembilan kelompok / Pencarian Cepat / Zona bahaya | Pemilik; opsi terkunci sesuai kebijakan/data | [Pengaturan](#alur-pengaturan) |
| PROF-01–03 | Pengaturan toko → Katalog, Stok & Fitur → Mode Operasional → Simulasi / Bandingkan mode operasional / Tinjau perubahan / Kembalikan ke bawaan mode | Pemilik; reset jika ada mode asal | [Profil](#alur-profil) |
| DISP-01–03 | Kasir → Menu → Tampilan; Bahasa ID/EN → Tampilan; Gudang LAN → ikon palet; Pengaturan toko → Perangkat & Tampilan | Tampilan dan bahasa publik. Palet warna ditemukan lewat pencarian Pengaturan Pemilik. Suara & Getaran dikelola Pemilik. Galeri memakai build dokumentasi khusus. | [Perangkat](#alur-pengaturan) |
| LAN-01–05 | Pengaturan toko → Perangkat & Tampilan → Host LAN; Kasir klien → Koneksi LAN dengan Gudang → Gudang LAN | A, host Pemilik dan satu klien Gudang, opsional | [LAN](#alur-lan) |
| WEB-01 | Buka origin lokal → ruang uji standar atau demo terpisah | W, identitas ruang/origin/profil browser | [Web](#alur-web) |

```mermaid
flowchart TD
  A[Buka aplikasi] --> B{Storage / workspace}
  B -->|Toko belum siap| W[Penyiapan adaptif atau pemulihan]
  B -->|Toko lokal| K[Kasir]
  B -->|Pairing tersimpan| L[Gudang LAN]
  W --> K
  K --> F[Cari / Filter / Favorit / Scan]
  F --> C[Keranjang eceran atau satuan terpilih]
  C --> U[Ubah satuan dalam baris SKU]
  U --> C
  C --> P[Bayar]
  P --> R[Hasil / Struk]
  R --> K
  K --> M[Kelola / PIN]
  M --> I[Gudang / Supplier]
  I --> IU[Barang / Kelompok / Multisatuan]
  I --> IP[Promo dan Harga adaptif]
  I --> IC[Impor dan ekspor katalog]
  M --> O[Member / Riwayat / Laporan / Pengaturan]
  M -->|Pemilik| FN[Keuangan]
  FN -->|Opsi atau riwayat tersedia| IV[Investor dan Kemitraan]
  O --> H[Host LAN]
  O --> BAK[Backup dan jadwal Drive]
  K --> BAKD[Dialog backup yang sudah berizin]
  BAKD --> BAK
  H --> L
  K --> D[Lainnya: Kasbon / Retur penjualan / Kas]
  K --> Q[Printer: status dan pengaturan Android]
  K --> T[Bahasa / Tampilan]
  L --> T
```

Dalam teks: startup memilih workspace yang sah, lalu penyiapan atau Kasir lokal,
atau Gudang LAN yang sudah dipasangkan. Keranjang → Bayar → Hasil tidak melewati
Kelola. Kelola membuka menu administratif sesudah autentikasi. Klien LAN tidak
mendapatkan menu penjualan, uang, laporan atau ekspor host.

<a id="alur-startup"></a>

## 3. Startup dan penyiapan adaptif: BOOT-01, SETUP-01–07

**BOOT-01.** Buka aplikasi → indikator penyimpanan → ruang kerja. Android
membuka SQLCipher dan menyelesaikan migrasi sebelum menampilkan data. Web
membuka workspace IndexedDB dan memeriksa kunci tab. Kegagalan membuka data
menampilkan pesan dan **Coba lagi**. Penggantian data saat restore membuat
services, cursor dan otorisasi lama tidak berlaku. Startup mengunci sesi Kelola
lama; PIN tidak dihapus. Pilihan tampilan lokal dimuat terpisah dan zona toko
resmi digunakan untuk jadwal tema.

**Penyiapan toko** memilih **Buat Toko Baru** secara bawaan. Isi nama,
alamat opsional dan WA/telepon opsional. **Selanjutnya** membuka
**Pilih mode operasional**. Mode menentukan nilai awal dan rekomendasi
stok/pola kerja. **Simulasi** berisi latihan visual dan **Bandingkan mode
operasional** membuka PDF bawaan sesuai bahasa aplikasi. **Lanjutkan Toko Lama** mengganti form
identitas dengan sumber cadangan. Header penyiapan menyediakan pilihan
bahasa. Pairing Gudang LAN tersedia melalui alur operasional.

Langkah mengikuti jalur PIN yang dipilih. **Sebelumnya** dan tombol edit
mempertahankan nilai draft nonrahasia. Footer **Kemajuan sudah disimpan**
muncul sebentar setelah persistensi. Draft lama dapat memakai jalur
kompatibilitas yang mencakup fitur dan **Siapkan printer** atau **Lewati**.

| ID | Cabang dan aksi | Hasil |
| --- | --- | --- |
| SETUP-01 | Buat Toko Baru → isi nama, kontak dan kartu Alamat opsional → Selanjutnya | Kode pos lima digit memberi saran wilayah hingga kecamatan. Desa/kelurahan dipilih pengguna. Kode pos yang belum lengkap bisa dikosongkan dan detail alamat dipertahankan. |
| SETUP-02 | Lanjutkan Toko Lama → Pulihkan dari file backup atau Pulihkan dari Google Drive (Android); Pulihkan cadangan web (Web) | Pilih arsip dahulu. Masukkan kode sesuai format, lihat pratinjau, lalu konfirmasi. Batal menjaga workspace. Berhasil membuka Kasir tanpa penyiapan baru. |
| SETUP-03 | Lanjut ke pengaturan PIN → Pengamanan pengelolaan → Simpan pengamanan | Papan angka aplikasi untuk PIN Pemilik dan konfirmasi empat digit. Pola terpisah juga meminta PIN Gudang. |
| SETUP-03R | Kode Pemulihan PIN → simpan dengan aman → Sudah saya simpan | Bisa Salin, Bagikan, Cetak, Email atau Unduh PDF sesuai platform. Pengakuan wajib dan rahasia tetap di luar draft. |
| SETUP-04 | Pilih mode operasional → Pelacakan stok toko / Bagaimana toko Anda dikelola? | Bisa pilih alternatif rekomendasi ketika diizinkan. Pola Gudang terpisah memerlukan pelacakan semua barang. |
| SETUP-05 | Pilih mode operasional → Fitur dan pelacakan stok | Ubah nilai awal mode. Custom membuka opsi dari awal. |
| SETUP-06 | Siapkan printer atau Lewati pada jalur draft lama Android; pada alur adaptif dari Checklist penyiapan atau printer Kasir | Izin dan profil printer mengikuti PRINT-01 |
| SETUP-07 | Tinjau penyiapan → Selesai dan buka Kasir | Tinjau/edit identitas, alamat, kontak, mode, pola kerja, stok, kebijakan dan status PIN. Pilihan **Mulai tanpa PIN** dari layar mode menuju tinjauan yang sama. |

Urutan kartu Alamat adalah **Kode Pos**, **Provinsi**, **Kabupaten/Kota**,
**Kecamatan**, **Desa/Kelurahan**, dan **Detail Alamat**. Setiap daftar wilayah
bisa dicari setelah induknya dipilih. Bila kode pos mencakup beberapa kecamatan,
pilih kecamatan yang sesuai. Desa/kelurahan selalu dipilih manual. Gunakan
Detail Alamat jika referensi belum mencakup wilayah yang diperlukan. Saran
kode pos berasal dari referensi komunitas.

```mermaid
flowchart TD
  A[Pilihan awal] -->|Buat Toko Baru| I[Identitas toko]
  I --> B[Pilih mode operasional]
  A -->|Lanjutkan Toko Lama| R[Pilih file atau arsip Drive Android]
  R --> V[Identifikasi mode, autentikasi dan tinjau arsip Android]
  V -->|Batal| A
  V -->|Pemulihan berhasil| K[Kasir]
  A -->|Lanjutkan Toko Lama| W[Pilih arsip Web, isi frasa sandi, tinjau dan konfirmasi]
  W -->|Validasi dan pemulihan berhasil| K
  W -->|Batal atau gagal| A
  B -->|Simulasi| S[Latihan tanpa mutasi]
  S --> B
  B -->|Bandingkan mode| C[PDF preset offline]
  C --> B
  B -->|Pola satu Pemilik dan memilih tanpa PIN| T
  B -->|Lanjut dengan PIN| P[Pengamanan dan pengakuan pemulihan]
  P --> T[Tinjau penyiapan]
  T --> K
```

**Akses Pemilik lokal.** Pola satu Pemilik bisa memilih **Lanjut ke pengaturan PIN** atau **Mulai tanpa PIN**. PIN bisa disiapkan kemudian di **Keamanan Pengelolaan**.
Kelola boleh dibuka lokal; tindakan sensitif yang meminta autentikasi baru
mengarahkan ke pembuatan PIN Pemilik dan pengakuan kode (SEC-02–04). Mengubah
pembagian akses atau memakai tindakan seperti pencadangan/restore yang dijaga
mengikuti pemeriksaan PIN masing-masing. Toko aktif dan kredensial lama
melanjutkan akses sesuai konfigurasi, tanpa mengulang proses sebagai toko baru.

Jika belum ada barang, Kasir memberi **Tambah barang pertama** melalui gate
pengelolaan. **Checklist penyiapan** pada Pengelolaan menautkan tindakan seperti
barang pertama, penjualan pertama, keamanan, pola kerja, printer dan cadangan
sesuai platform serta status. **Sembunyikan panduan** menyimpan pilihan panduan
terkait. Tur pembagian tugas hanya untuk Pemilik yang memenuhi syarat dan bisa
dilewati. Jalurnya **Pengelolaan → Pengaturan toko → Toko & Operasional →
Pola pengelolaan toko**. Foto, PIN, atau kode asli tidak diperlukan untuk
mendokumentasikan alur (DISP-02).

Pada penyiapan Android, **Pulihkan dari Google Drive → Pilih atau ganti akun
Google** menampilkan daftar terbatas dengan **Muat arsip berikutnya**.
Pilih versi dan tekan **Buka arsip terpilih**. Untuk file Android, buka
**Pilih arsip dari berkas**. Pada kedua sumber, **Kode pemulihan Backup Aman**
hanya muncul untuk Backup Aman dan format legacy kompatibel. Gunakan kode
atau **Pindai QR dengan kamera**. Sederhana V2 membuka **Tinjau pemulihan**
tanpa kode, termasuk pada perangkat atau pemasangan baru. Sederhana V1 masih
membutuhkan kunci pemasangan asal. Pratinjau menunjukkan identitas toko serta jumlah produk dan
penjualan sebelum konfirmasi. Web memakai alur terpisah dengan frasa sandi
arsip Web setelah berkas dipilih.
Setelah pemulihan, akses mengikuti PIN/peran dalam arsip, bila ada.
[Alur restore awal](../lib/features/onboarding/presentation/onboarding_restore_screen.dart).

<a id="alur-kasir"></a>

## 4. Kasir, filter dan keranjang: KAS-01–06

**KAS-01.** Kasir menampilkan nama toko, Bahasa, printer, Kelola serta pintasan
**Kasbon**, **Retur penjualan**, **Kas dan pecahan uang**, dan
**Koneksi LAN dengan Gudang** sesuai kemampuan dan konfigurasi. **Lainnya**
adalah bottom sheet untuk Kasbon, Retur penjualan, Kas, LAN, Tampilan, Bahasa
dan kunci sesuai syarat. **Kasir & Pembayaran → Pintasan kasir** mengatur
tombol cepat Kasbon dan Retur pada layar utama saja. **Lainnya → Kasbon**
dan **Lainnya → Retur penjualan** selalu memuat kedua daftar, termasuk saat
kedua tombol cepat tampil. Pilihan **Kasbon semua** di checkout diatur
tersendiri. Jalur LAN hanya muncul di Android ketika
host lokal tidak aktif. Pada layar
lebar pencarian dan keranjang berdampingan; layar sempit bergulir vertikal.
Saat keranjang digulir, header utama keluar dari layar mengikuti gerakan.
Pencarian, kamera dan Filter tetap di atas area gulir sesuai keadaan fokus.
Header kembali saat guliran keranjang kembali hingga posisi teratas.
Ketik nama, alias, potongan kata atau kode untuk membuka panel saran di dekat
kolom pencarian. Saat fokus, kolom dan panel saran sama lebar dengan area
pencarian. Tombol kamera dan Filter kembali saat kolom kehilangan fokus.
Panel dapat digulir tanpa menggeser keranjang atau tombol Bayar. Ketukan
saran selesai sebelum panel ditutup. Kueri serta filter bertahan saat fokus
pindah, dan saat fokus kembali halaman pertama diperbarui dari sumber
resmi. Hasil awal yang telah divalidasi dapat tampil sebelum hasil
lanjutan. Pencarian mengenali urutan kata terbalik, beberapa bentuk
singkatan dan typo, serta ukuran setara seperti `600 ml` dan `0,6 l`.
Angka varian dan nol awal pada kode tetap berarti.

Kode persis diprioritaskan, diikuti kelayakan jual dan relevansi. **Hasil
berikutnya** meneruskan cursor. **Lihat semua hasil** membuka Global Search;
**Lihat semua varian** membuka scope kelompok (SRCH-01–03). Saat kolom kosong, filter aktif masih
dapat membuka katalog terfilter. Saat kolom dan filter kosong, Kasir
menampilkan keadaan awal. Favorit memakai data penjualan efektif.

**KAS-02. Kasir → Filter → Terapkan.** Dialog dapat digulir; isian awal adalah
salinan filter aktif dan dimulai kosong. Bidang yang tampil mengikuti kebijakan toko.

| Kelompok | Field/nilai awal | Kontrak |
| --- | --- | --- |
| Supplier | Semua supplier; pilih satu melalui pencarian master bertahap | ID stabil, relasi banyak supplier; satu produk tetap satu baris |
| Berat/volume | Semua; lalu dimensi, satuan, minimum/maksimum opsional | g/kg/ons (100 g), ml/l; 1 kg = 1.000 g; presisi eksak hingga tiga desimal input; hanya dimensi sama |
| Kategori | Semua kategori; pilih satu melalui master bertahap | Master hilang/arsip menghasilkan error, tidak diubah diam-diam ke Semua |
| Harga | Minimum/maksimum kosong dalam mata uang toko | Bawaan memakai harga eceran per satuan dasar, dengan batas inklusif. |
| Satuan | **Nama atau alias satuan** dan opsi **Saring menurut harga normal satuan ini** setelah nama diisi di Kasir | Pencocokan memerlukan fitur aktif serta satuan aktif dan layak untuk operasi. Opsi harga memakai nilai terendah antara harga khusus satuan dan eceran dikali faktor. Jika harga khusus kosong, gunakan eceran dikali faktor. Promo, kategori member dan tier dihitung saat penetapan harga. |

Kelompok diisi digabung AND dengan teks aktif. Batas inklusif; kosong tidak
membatasi sisi tersebut. Negatif, input salah, minimum lebih besar dari maksimum
ditolak. Produk tanpa ukuran tetap cocok bila dimensi tidak aktif; tidak cocok
saat ukuran/dimensi dibatasi. Dimensi diganti mengosongkan draft batas ukuran.
Pergantian bahasa tidak menafsirkan ulang tanda desimal yang invalid secara
diam-diam: field harus diisi kembali. Pilihan master dipertahankan lewat ID,
nama diambil dari data resmi. Master picker menyediakan pencarian dan halaman
terbatas; bukan daftar seluruh supplier di RAM.

**Terapkan** mengganti filter aktif dan memulai halaman pertama. **Reset** hanya
mengosongkan draft dialog, tetap perlu Terapkan. **Batal**, Back atau menutup
dialog mempertahankan filter aktif semula. Chip filter aktif menyediakan hapus
semua; hasil kosong menyediakan tindakan mengubah/menghapus filter. Muat ulang
mempertahankan filter. Respons lama setelah filter/query berubah diabaikan.
Filter bertahan ketika pergi/kembali dari Kelola, selama flow Kasir yang sama;
bukan konfigurasi toko, bukan data backup atau sinkronisasi antarperangkat.

**KAS-03. Favorit.** Buka Favorit → pilih produk yang sah → tambah keranjang.
Favorit berada di luar daftar pencarian berfilter. Maksimal delapan SKU layak
jual dari jendela bergerak 30 × 24 jam, diurutkan menurut jumlah transaksi
efektif, lalu unit bersih dan ID sebagai pengikat urutan. Penjualan yang
dibalik dikeluarkan dan jumlah retur dikurangkan. Barang dapat hilang setelah
penjualannya menua keluar dari jendela, diretur, diarsipkan, atau tidak lagi
layak dijual. Perhitungan berasal dari seluruh jendela, terpisah dari halaman
saran. Sumber [agregat](../lib/features/cashier/application/product_popularity_store.dart)
dan [pemilihan favorit](../lib/features/cashier/application/product_search_queries.dart).

Dalam mode Ringkas, kartu bergulir mendatar dengan tinggi mengikuti kartu
tertinggi. Mode Luas menyelaraskan tinggi dan posisi harga per baris, dengan
satu kolom pada lebar sempit atau skala teks besar. Nama dan varian lengkap
dibaca pembaca layar atau ditampilkan dengan tekan lama/hover. Pemuatan
menampilkan placeholder, sedangkan kegagalan menawarkan **Coba lagi**.
Jendela riwayat kosong menampilkan **Belum ada barang favorit** dan teks
**Mulai lakukan penjualan. Barang yang sering terjual akan otomatis muncul
di sini.** Kandidat terperingkat yang seluruhnya tidak layak jual memiliki
pesan terpisah. Peringkat baru tampil setelah transaksi atau perubahan
kelayakan dibaca. Hasil kosong dari filter katalog tetap di panel pencarian.

**KAS-04–05.** Ketuk saran untuk menambah satu unit produk melalui keranjang.
Setelah pola typo berulang, aplikasi dapat menampilkan **Apakah maksud Anda**
diikuti nama barang. Dua pemilihan berhasil atas saran khusus dalam interaksi
terpisah dapat menambahkan satu alias. Pemilik dapat mengelola alias tersimpan
melalui editor produk. Ketuk jumlah untuk mengubah eceran. Jika tersedia
satuan jual, **Ubah satuan** membuka hitungan eceran dan dus pada baris SKU
yang sama. Kasir dapat mengganti atau mencampur satuan dan meninjau
konversi serta total tanpa harus memindai barcode dus. Barang biasa dan
mode dengan multisatuan nonaktif memakai editor jumlah dasar. Quantity positif dan stok bebas
berlaku pada barang dilacak. Hapus baris/mengubah quantity memperbarui draft
keranjang, belum mengurangi stok atau menambah penjualan. Harga efektif dievaluasi oleh layanan menurut satuan, jumlah dasar, member
dan aturan yang eligible. [Kontrak harga adaptif](#harga-adaptif-m510). Draft/revisi
yang konflik perlu muat ulang; harga transaksi lama tidak dihitung ulang.
Perubahan aktual item, kuantitas, mode, atau harga efektif mengosongkan
nominal dan rincian pecahan tunai dalam draft secara atomik. Refresh atau
pilihan ulang nilai yang sama mempertahankan input. Urungkan diatur pada DISP-03.
Tombol **Bayar** memerlukan draf siap dan proses sebelumnya selesai.

Pada SKU dengan alternatif, buka **Pilihan harga** pada label harga. **Otomatis**
mengikuti penetapan harga. **Pelanggan umum** melepas harga/promo khusus kategori
untuk SKU itu. **Eceran** memakai harga dasar dan mengecualikan SKU dari promo
serta penukaran poin, termasuk ketika satuan fisiknya dus. **Grosir** manual
muncul pada jalur legacy bila layak. Pilihan berlaku pada satu baris SKU.

**Retail First.** Pelanggan menunggu satu dus di dekat Gudang, sedangkan
Kasir hanya memegang satu botol. Pindai barcode botol atau ketuk hasil nama
barang. Satu botol masuk langsung ke **Daftar belanja**. Buka **Ubah satuan**
pada baris barang, isi **Dus** satu dan hitungan dasar nol untuk mengganti
botol, atau isi keduanya untuk menjual campuran. Tinjau jumlah dasar sebelum
dan sesudah, ketersediaan dan harga yang ditawarkan editor, lalu simpan.
Keranjang memperbarui harga efektif dan total. Barcode dus boleh tetap
terdaftar. SKU biasa atau SKU dengan fitur nonaktif tetap memakai penambahan
eceran dan editor jumlah dasar. [Editor satuan](../lib/features/cashier/presentation/cashier_unit_picker.dart).

**KAS-06. Scan persis.** Barcode/SKU dari scanner eksternal atau kamera memakai
jalur persis terpisah. Barang sah di luar filter tetap dapat ditambahkan;
filter tidak mengubah isi keranjang yang sudah ada. Route/fokus yang aktif
menentukan tujuan input, sehingga scan tidak boleh masuk PIN, uang, atau form
lain. Kamera membutuhkan izin; ditolak → pesan/fallback input manual. Kamera
Gudang dapat membuka detail atau menawarkan registrasi kode tidak dikenal;
kamera recovery memakai mode terpisah yang sensitif. Kamera fisik, fokus optik
dan scanner OEM tidak dianggap terbukti hanya oleh widget test.

Barcode dasar menambah satu eceran. Barcode satuan aktif yang memenuhi
eligibility jual menambah satu kemasan sesuai faktor dan pilihan harga.

<a id="alur-pencarian"></a>

### Pencarian adaptif: SRCH-01–03

| ID | Jalur dan interaksi | Hasil, Back dan kondisi |
| --- | --- | --- |
| SRCH-01 · Quick | **Nama, kode, atau barcode** → ketik → panel saran di Kasir, Gudang lokal, atau Gudang LAN yang kompatibel | Ketuk untuk tambah satu unit di Kasir, buka detail di Gudang, atau pilih barang penerimaan di klien. Pada Gudang **Enter**/**Cari barang** menerapkan kueri ke daftar utama dengan urutan Gudang. Di Kasir kode persis memakai resolusi khusus; teks biasa tidak otomatis memilih saran pertama. |
| SRCH-02 · Global | Panel saran → **Lihat semua hasil** → **Pencarian katalog** di Kasir atau hasil katalog penuh di Gudang/LAN | Kueri dan filter awal Kasir disalin ke rute. Perubahan dalam rute tetap lokal. Tambah barang mempertahankan rute dan mengubah keranjang yang sama. **Kembali** atau **Lihat keranjang** memulihkan Quick Search dari kueri dan filter pemanggil. |
| SRCH-03 · Scoped | Saran yang berkelompok → **Lihat semua varian** → **Pencarian kelompok** atau pemilih katalog Gudang/LAN | Scope memakai ID kelompok, dengan peringkat awal berdasarkan kueri pemanggil dan tanpa filter Kasir yang tidak terkait. **Seluruh kelompok**, **Pencarian awal**, dan **Kembali ke kelompok** mengatur konteks rute. Filter yang ditetapkan di kelompok berlaku di rute itu. |

Pada Quick Search, kolom yang difokuskan menerima scan berikutnya setelah
penambahan. Kode yang ditolak tetap terlihat dan terseleksi agar scan baru
dapat menggantikannya. Enter tambahan tanpa edit tidak mengulang
penambahan atau penolakan. Aksi membuka Global atau Scoped tetap eksplisit.

~~~mermaid
flowchart TD
  A[Ketik di Kasir atau Gudang] --> Q[Quick dan saran]
  Q -->|Kasir satu huruf dan cache sah| R1[Peringkat penjualan dan tie-breaker]
  Q -->|Gudang lokal satu huruf| R2[Kode persis lalu terakhir dikelola]
  A -->|Kode persis dari HID atau kamera| X[Resolusi kode pada route aktif]
  Q -->|Fokus Kasir kembali| V[Baca saran dengan kueri dan filter Kasir]
  V --> Q
  Q -->|Lihat semua hasil| G[Global dengan salinan filter Kasir]
  Q -->|Lihat semua varian| S[Scoped pada kelompok dengan filter rute]
  G --> F[Hasil dahulu dan facet menyusul]
  S --> F
  X --> XB[Resolusi satu SKU dan satu unit bila kode satuan]
  XB --> B[Tambah atau pilih sesuai rute serta eligibility]
  F --> T{Tindakan hasil Kasir}
  T -->|Nama biasa| R[Tambah satu dasar]
  T -->|Unit eksplisit dan unik| B
  T -->|Ambigu atau ketuk kontrol unit| P[Pemilih satuan]
  P --> B
  F -->|Kembali ke Kasir| V
~~~

- **Sumber kecocokan.** Nama SKU/kelompok, alias, potongan dan urutan kata,
  serta atribut ukuran yang setara (misalnya 600 ml dan 0,6 l). Penanganan
  typo dibatasi daftar kandidat dan satu operasi per kueri. Token nama
  ASCII 4–18 huruf dapat memakai satu substitusi tetangga QWERTY, satu
  pertukaran bersebelahan atau selisih satu huruf. Dua ejaan yang sama-sama
  perlu koreksi tetap memerlukan dua edit, termasuk pengulangan token.
  **Apakah maksud Anda** dan **Kata yang
  mirip** menjelaskan saran; dua pilihan berhasil pada saran yang memenuhi
  syarat dalam interaksi terpisah bisa mempelajari satu alias. Konflik kode,
  alias, atau SKU alternatif aktif menghalangi pembelajaran; alias kelompok
  dapat diedit dari editor kelompok. Pilihan ukuran/varian dan nol awal pada
  kode tetap bermakna.
- **Satuan jual.** Quick dan Deep Kasir mencari label serta alias satuan
  aktif yang boleh dijual saat fitur diaktifkan. Setiap SKU tetap satu hasil,
  walau beberapa unit cocok. Nama SKU biasa mendahulukan dasar. Frasa SKU
  dengan sufiks unit yang cocok tunggal dapat mengarahkan penambahan ke unit
  itu. Jika beberapa cocok, sheet **Untuk penjualan** meminta pilihan dan
  menampilkan label, faktor, harga normal, serta kecukupan stok. Ketuk kontrol
  satuan untuk memilih eksplisit. Hasil teks satuan saja dapat menemukan SKU
  tanpa memilih kemasan otomatis. Batal menutup sheet tanpa mengubah draf.
- **Kode persis.** Barcode dasar dan SKU menargetkan dasar. Barcode satuan
  aktif memetakan persis ke SKU dan unit yang terdaftar. Di Kasir satu scan
  valid menambah satu komponen. Enter dari HID pada kolom aktif mengikuti
  jalur persis yang sama. Satuan nonaktif dan khusus pembelian ditolak untuk
  penjualan. Fokus pada PIN, nominal atau rute lain tetap memakai pengaman
  input. Hasil kode yang sah dapat ditindak di luar filter teks.
- **Gudang.** Pencarian lokal dapat membuka detail SKU atau picker dokumen.
  Penerimaan dan opname memakai satuan yang memenuhi kelayakan pembelian.
  Klien LAN memakai katalog, kode dan scope resmi host sesuai kemampuan
  yang dinegosiasikan. Lihat [LAN-03–05](#alur-lan).
- **Urutan dan status.** Kode persis bisa tetap ditampilkan saat barang tidak
  tersedia. Kasir Quick dan Deep mengutamakan jumlah struk lalu jumlah
  unit bersih untuk satu huruf manual jika cache 30 hari sah, di dalam
  prioritas kode dan kelayakan yang berlaku. Saat cache kosong atau kedaluwarsa,
  Kasir memakai relevansi biasa. Untuk satu huruf manual a–z, saran Quick
  Gudang lokal mendahulukan kode persis, lalu SKU cocok yang paling baru
  dikelola di Gudang. Jika waktunya sama atau belum diketahui, relevansi,
  nama dan ID menentukan posisi. Input dua huruf atau lebih tetap memakai
  urutan biasa. Untuk saran Gudang 4–18 huruf tanpa filter, prapenyaringan
  internal mempertahankan kecocokan normal termasuk alias, satuan, kode dan
  kelompok, lalu memeriksa skor akhir sebelum membatasi jumlah saran. Label
  ketersediaan bersama menerangkan stok fisik/bebas, batch dan reservasi yang
  relevan. Keranjang dan checkout memeriksa jual dengan fakta resmi melalui
  `CashierProduct.canSell()` dan validasi service. Gudang menawarkan **Urut
  berdasarkan → Prioritas stok / Nama / Terakhir dikelola / Paling laku**.
  **Terakhir dikelola** (EN **Last managed**) juga berlaku di Deep lokal.
  Arah naik mendahulukan waktu paling lama dan turun paling baru. Produk
  tanpa riwayat berada di akhir pada kedua arah. Pilihan lama otomatis
  merujuk ke opsi ketiga ini. Menjual atau menerima retur penjualan tidak
  mengubah waktunya. Mengedit produk atau memposting penerimaan mengubahnya.
  Favorit adalah peringkat historis terpisah (KAS-03).
- **Filter dan facet.** Filter dasar KAS-02 ikut dalam request. Pilihan
  **Kelompok Produk**, **Atribut Varian**, **Berat atau volume** dan
  **Tanpa nilai** muncul sesuai scope/metadata. Pilihan dihitung dari hasil
  yang relevan, dengan filter facet sendiri dilepas ketika menawarkan pilihan
  lain dari dimensi itu. **Nama atau alias satuan** adalah filter produk
  tambahan yang independen dari facet berat/volume. Filter harga normal
  satuan mengikuti KAS-02. Pada workspace lokal skema 68, kolom satuan
  dapat terlihat saat **Multisatuan** nonaktif. Filter yang diisi pada
  kondisi tersebut tidak menemukan satuan. Hapus filter untuk meneruskan
  pencarian biasa. Pemilih menerapkan nilai setelah pengguna memilih.
  Hitungan merujuk SKU yang cocok; pencarian dan halaman lanjut membatasi
  pilihan facet yang banyak. Query kosong dengan scope/filter tetap berisi
  katalog yang memenuhi batas; Quick Kasir tanpa teks/filter kembali ke
  keadaan awal. **Periksa lebih banyak barang untuk salah ketik** memperluas
  batas secara eksplisit bila pencarian dibatasi.
- **Siklus hasil.** Cursor keyset mempertahankan urutan, tie-breaker dan
  scope. Tampilkan skeleton saat pencarian perlu waktu; facet dapat menyusul
  ketika halaman awal sudah bisa dipakai. Saat refresh stok hasil yang masih
  sesuai dapat dipertahankan sambil dibaca ulang. Respons query/filter/izin/
  generasi lama tidak menggantikan hasil aktif. Konflik cursor meminta muat
  ulang. Perubahan revisi cache dapat memulai lagi halaman satu huruf.
  Pada LAN, daftar dasar dan persis bergantung host; hasil lama saat
  putus ditandai usang, dan commit penerimaan tetap di host.

#### Kontrak waktu dan beban pencarian

| Jalur | Nilai sumber dan pemicu |
| --- | --- |
| Saran Quick lokal/LAN | Balanced awal. Lite/Balanced/Enhanced memakai debounce 300/220/150 ms dan batas kandidat typo 100/240/450 pada jalur yang memakai anggaran Quick. Enter dan scan persis tidak menunggu debounce ketikan. |
| Penyesuaian Quick | Tiga sampel nyata beruntun di atas 150 ms atau notifikasi tekanan memori menurunkan ke Lite. Delapan sampel di bawah 35 ms menaikkan satu tingkat, setelah cooldown yang berlaku. RTT/beban host memengaruhi sampel klien. |
| Skeleton | Overlay saran memakai ambang 460 ms. Layar Deep Kasir dan pemilih Deep Gudang memakai timer 120 ms saat hasil belum ada. |
| Deep Kasir dan pemilih Deep Gudang | Debounce 300 ms di Kasir dan 320 ms di pemilih Gudang. Facet otomatis dijadwalkan 150 ms sesudah frame hasil; gagalnya facet tidak menghapus hasil. Anggaran awal typo Deep 240, perluasan eksplisit Kasir maksimal 600. Halaman layanan Quick Kasir standar 16 hasil; Deep Kasir dan facet individual standar 24. |
| Jalur Android ARM32 | Skema ≥61 dan coordinator dengan koneksi yang dipertahankan memungkinkan tahap berindeks dan baca keyset berlease terbatas. Halaman awal yang memenuhi syarat memakai batas katalog menurut bentuk kueri (8.192 untuk tahap berindeks, 40.000 untuk jalur kuat dua kata tanpa tahap cepat), rangkaian 4.096 produk, kandidat kuat terbatas dan potongan typo. Pemilihan jalur juga melihat ukuran dan bentuk scope. |

Di ARM32 setiap tahap mengembalikan lease. Antrean FIFO memberi kesempatan
kepada operasi yang sudah menunggu, termasuk lanjutan checkout dan penerimaan;
lease tidak ditahan sampai semua facet selesai. `deep_membership_epoch`,
trigger invalidasi katalog/filter serta guard generasi, tanggal dan izin
mengikat snapshot. Pembatalan UI menjatuhkan respons lama; SQL yang sudah
berjalan bisa perlu selesai. Hasil rank dan kontrak cursor/facet tetap sama.
Perbedaan ABI, runtime, katalog, memori dan beban host memengaruhi performa.

| SKU | Batas p95 UI pertama Global lokal hangat Poco | Realme C11 / DV8910 |
| ---: | ---: | ---: |
| 100 | 700 ms | 1.000 ms |
| 1.000 | 1.000 ms | 1.500 ms |
| 5.000 | 1.500 ms | 2.000 ms |
| 10.000 | 1.500 ms | 2.000 ms |
| 25.000 | 2.000 ms | 3.000 ms |
| 50.000 | 2.500 ms | 4.000 ms |

Sasaran UX awal Global 300–500 ms berbeda dari gate tabel. Ukuran 25.000 dan
50.000 di ARM32 adalah stres. Pada Global aktif dengan katalog besar, ambang
p95 Poco/ARM32 adalah 800/1.000 ms untuk barcode, Quick dan Scoped,
1.000/1.200 ms untuk checkout dan penerimaan, serta 200 ms untuk umpan balik.
Khusus overlap Global typo berat, barcode dan Quick memakai 850/1.100 ms.
Target idle dan guard integritas, stall berulang, starvation serta ANR tetap
berlaku. Realme 10.000 SKU alias `mi goreng unggulan` memakai batas khusus
2.050 ms (hasil 2.023 ms); DV8910 50.000 SKU penggantian `kopi` ke
`indomie goreng` memakai batas khusus 10.000 ms (hasil 9.786 ms). Dua
pengecualian itu hanya untuk skenario tersebut. Durasi facet, SQL, dan RTT
LAN dinilai terpisah. Angka pengecualian alias dan penggantian kueri di atas
berasal dari penerimaan historis M5.8. Pada katalog 10.002 SKU M5.11, retest
DV8910 dan Realme C11 mencatat Quick p95 634 dan 678 ms, serta Global Deep
p95 1.015 dan 1.115 ms. Hasil diterima untuk beban uji tersebut.
[Bukti kinerja multisatuan](M511_FINAL_REPORT.md#retest-fase-setelah-optimasi).

Sumber [jadwal Quick](../lib/features/catalog/application/live_search_schedule.dart),
[layar Deep Kasir](../lib/features/cashier/presentation/deep_cashier_search_screen.dart),
[query halaman](../lib/features/cashier/application/deep_cashier_search.dart),
[tahap ARM32](../lib/data/repositories/deep_catalog_stages.dart),
[tes Deep](../test/m583_deep_search_test.dart) dan
[ledger target](M58_FINAL_ACCEPTANCE.md).

<a id="alur-bayar"></a>

## 5. Bayar, hasil dan retur: PAY-01–06, RET-01–02

Sejak penyempurnaan +76, bila pembayaran masih berjalan setelah
sekitar 400 ms, **Bayar** menampilkan indikator tak tentu dengan tahap
validasi, penyimpanan, pemeriksaan hasil, atau menunggu snapshot backup.
Pada +77, **Menunggu akses database…** mengikuti antrean sebelum
lease tersedia. Setelah akses tersedia, status mengikuti penyimpanan
masukan pembayaran atau pemeriksaan transaksi. Penyimpanan yang singkat
selesai tanpa menampilkan indikator.
Jika tanggapan hilang, aplikasi mencari hasil berdasarkan draf asal. Jika
hasil sudah tersimpan, layar hasil memakai penjualan dan struk asal. Jika
rollback terverifikasi, draf bisa dilanjutkan setelah penerimaan dicocokkan.
Jika hasil belum pasti, gunakan **Periksa hasil penjualan** di Bayar atau
setelah kembali ke keranjang, sebelum menerima pembayaran lain. QRIS dan
transfer tetap memerlukan pengecekan dana yang benar-benar diterima.

**Tinjau harga terbaru** menampilkan total sebelum pembulatan tunai,
selisih, serta perubahan aturan harga yang tersedia. Perubahan harga atau
kebijakan pada draf yang sama mempertahankan nominal yang dimasukkan.
Tinjau kembali nominal dan konfirmasi metode eksternal pada total baru.
Jika nontunai melebihi tagihan, cocokkan kelebihannya sebelum menyimpan.
Bayar menampilkan nominal dan selisih, serta hanya mencatat nominal yang
diterapkan ke penjualan setelah pencocokan.
Pratinjau **Retur penjualan** menampilkan sisa kasbon sebelum dan sesudah
pengurangan. Kewajiban refund muncul jika ada nominal yang masih harus
dibayarkan melalui alur refund.

**M5.13.** Semua instrumen nontunai aktif yang diizinkan tampil di dropdown
**Metode pembayaran**. Pilih **Campuran → Tambah pembayaran nontunai** untuk
menambah instrumen, lalu cocokkan setiap nominal dengan penerimaan manual.
Keputusan **Pintasan kasir → QRIS** berlaku untuk QRIS bawaan dan custom
pada penjualan baru. Jika berlaku, satu baris biaya admin terlihat pada
keranjang, Bayar dan struk. Biaya mengikuti barang/jasa yang memenuhi syarat
dan tetap sama ketika instrumen pembayaran diganti. Koreksi draft lama
memerlukan tinjauan ulang bila nominal, instrumen atau aturan berubah.
[Kontrak M5.13](M513_ACCEPTANCE.md).

Pemilik dapat mengatur QRIS, Kasbon semua, Hubungkan member, dan Pencatatan
kas melalui **Pengelolaan → Pengaturan toko → Kasir & Pembayaran →
Pintasan kasir**. Pengaturan **Wajib menghubungkan member** ada pada
Kasir & Pembayaran (layar terpisah). Empat pintasan aktif dan kebijakan
member wajib nonaktif pada semua preset awal. **Pintasan daftar kasbon**
mengendalikan tombol cepat Kasbon secara independen dari metode pembayaran.
Preferensi tersimpan pada profil,
termasuk pratinjau dan reset. Toko migrasi tanpa preset asal mempertahankan
status, asal dan aturan lama ketika mengubah pintasan.

| Kontrol | Jika dimatikan atau dipaksa aktif |
| --- | --- |
| QRIS + tunai opsional | Pilihan baru tersembunyi, termasuk QRIS di Campuran. QRIS bawaan yang tersimpan pada draft aktif masih dapat ditinjau dan dikonfirmasi pada nominal yang sama. Gambar QRIS, Transfer + tunai opsional, Campuran tanpa QRIS, pelunasan dan koreksi yang berlaku tetap tersedia. |
| Kasbon semua | Metode eksplisit disembunyikan untuk pilihan baru; draft dengan pilihan itu dipertahankan. Kekurangan pembayaran masih bisa menimbulkan kasbon melalui Catat sisa sebagai kasbon dan member yang sah. |
| Hubungkan dengan member | Pilihan opsional dapat disembunyikan. Kasbon dan kebijakan wajib tetap menghadirkan pemilihan member; saat kebijakan wajib aktif sakelar setelan terkunci aktif. |
| Pencatatan kas | Hanya pintasan. Sesi audit efektif, sesi audit masih terbuka (termasuk hari sebelumnya), atau audit terjadwal memaksa aktif dan terkunci. Kontrol commit mengikuti sesi efektif. |

Setelah kewajiban member atau audit terakhir dilepas, pintasan terkait tetap
aktif dan dapat diubah kembali. Reset mengikuti default presentasi dan
mempertahankan kewajiban operasional yang berlaku.

**PAY-05.** **Hubungkan member** di Daftar belanja dan kontrol member saat
**Bayar** memakai draf yang sama. Cari nama atau nomor telepon, pilih hasil
yang sesuai, dan tinjau kategori, tingkat dan poin tersedia. **Pelanggan
umum** melepas member. **Buat member baru** membuka form nama, nomor telepon
dan alamat sesuai MEM-01. **Gunakan member baru** menyiapkan draf. Identitas
baru dibuat bersama penjualan pada satu commit. Batal dari form mempertahankan
draf. Perubahan member melepas penukaran sebelumnya dan meminta validasi
ulang harga serta pembayaran. Draf baru dimulai sebagai pelanggan umum.

Saat **Bayar**, **Tukar poin** mengurangi tagihan berdasarkan saldo yang layak
dan pilihan SKU. Potongan terlihat sebelum Kasir mengonfirmasi pembayaran.
Nominal tinjauan sebelumnya dapat perlu diulang. Pilih **Hapus** untuk melepas
penukaran. Struk memakai potongan dan perolehan saat transaksi serta
menandai poin setelah lunas. Kasbon wajib mempunyai member yang sah.
[Tes checkout](../test/m571_checkout_test.dart).

```mermaid
flowchart TD
  A[Keranjang siap] --> O[Hubungkan member bila dipilih]
  O --> L[Tinjau harga SKU dan penukaran poin opsional]
  L --> A1[Tampilkan biaya admin yang berlaku dan total]
  A1 --> B[Pilih instrumen dan konfirmasi nominal pembayaran]
  B --> M{Kasbon atau kebijakan member wajib}
  M -->|Ya| P[Pilih member atau siapkan draft member baru]
  M -->|Tidak| C
  P --> C{Validasi otoritatif lulus}
  C -->|Harga atau aturan berubah| R[Tinjau total dan pembayaran lagi]
  R --> B
  C -->|Validasi lain perlu koreksi| B
  C -->|Ya| D[Komit penjualan, stok, biaya, pembayaran, poin, dan draf]
  D --> E[Hasil transaksi]
  E --> X[Bagikan struk teks atau PDF]
  E --> F{Wajib struk?}
  F -->|Tidak / sudah keluar| G[Belanja berikutnya]
  F -->|Gagal cetak| H[Coba cetak / SALINAN / pengecualian pemilik]
  H --> E
```

**PAY-01.** Daftar belanja → **Bayar → Metode pembayaran**. **Tunai** awal,
**QRIS + tunai opsional**, **Transfer + tunai opsional**, **Campuran**,
serta metode custom aktif dan **Kasbon semua** sesuai setelan. Saat beralih dari Kasbon semua ke Tunai,
nominal dikosongkan. Kasir dapat mengisi nominal atau memilih **Uang pas**.
**Hubungkan dengan member**
kembali opsional sampai nominal yang dimasukkan menyisakan piutang.
Pilihan member yang dibuat secara eksplisit tetap dipertahankan.
Nominal tidak boleh negatif, kelebihan tidak menjadi piutang negatif. Tunai
menampilkan kembalian; pembulatan mengikuti kebijakan toko dan ditinjau di
checkout. Tombol nominal cepat/cash pad membantu mengisi, bukan bukti uang
sudah diterima. Jika kas aktif, buka/tinjau sesi hari ini dan pecahan diterima/
kembalian. Untuk uang pas, audit tetap memeriksa pecahan diterima bila
diperlukan. Hitungan kembalian lama tidak membatalkan uang pas; tidak ada
hitungan kembalian untuk nilai nol. Pecahan yang diperlukan harus berjumlah
tepat terhadap nominal pencatatan, tanpa pembulatan otomatis oleh editor.
Jika audit kas mewajibkan sesi dan sesi hari ini belum ada, gunakan akses
pembukaan sesi dari checkout. Back mempertahankan draft sesuai guard.

**PAY-02.** Split memisahkan nominal eksternal yang telah benar-benar diterima,
tunai aktual dan sisa piutang bila diizinkan. QRIS berupa gambar statis dan
**konfirmasi manual kasir** setelah memeriksa aplikasi pembayaran; aplikasi
tidak menanyakan server pembayaran dan tidak menganggap scan QR sebagai lunas.
Kegagalan memuat gambar tidak boleh menandai pembayaran berhasil. Isian salah,
stok berubah, reservasi, sesi kas/PIN berakhir atau draft berubah menolak commit
dan memberi jalur tinjau/muat ulang. Jangan menekan submit baru untuk menebak
hasil; jalur yang sama idempotent mengembalikan hasil commit yang sudah ada.

**PAY-03.** **Simpan penjualan** mencatat penjualan, item/HPP snapshot, alokasi
batch, pengurangan stok bebas, pembayaran/piutang/kas dan draft selesai dalam
satu transaksi. Satu baris SKU menyimpan jumlah dasar, label unit serta
faktor, komponen harga dan alokasi minor sesuai pilihan saat commit.
Sesudah sukses tampil hasil dan struk. Printer bekerja sesudah commit. Cetak gagal, cetak ulang/SALINAN atau app terbuka ulang tidak menjual
dua kali. Hasil yang dipulihkan sesudah restart ditandai; Coba lagi memuat hasil
yang sama. **Belanja berikutnya** membuat keranjang baru setelah kewajiban
struk diselesaikan jika kebijakan tersebut aktif.

**PAY-04.** Minta pengecualian struk → alasan wajib → pemilik autentikasi ulang
untuk satu transaksi → persetujuan tercatat dan sesi pemilik dikunci kembali.
Ini tidak membatalkan penjualan atau membuat tagihan baru. Batal kembali ke
hasil transaksi yang masih membutuhkan penyelesaian struk.

**PAY-06. Struk digital.** Hasil transaksi atau detail Riwayat penjualan
menampilkan **Bagikan struk**. Pilih **Teks struk** atau **Struk PDF**, lalu
pilih aplikasi tujuan pada Android. Web memakai **Unduh struk**. Salinan
riwayat mengikuti akses Pemilik. Aksi ini memakai snapshot transaksi yang
sudah tersimpan, tanpa HPP dan data kontak member. Untuk unit campuran,
teks, PDF dan struk thermal memakai label dan faktor saat penjualan.
Pengiriman dan
konfirmasi kertas tetap menjadi tindakan terpisah dari membuka pemilih.

**RET-01.** Kasir → Lainnya → Retur penjualan, atau pintasan langsung yang
diaktifkan → cari transaksi berdasarkan referensi/tanggal
sesuai form → pilih barang/quantity/reason dan tujuan fisik. Quantity dibatasi
jumlah efektif yang belum diretur, dan stok layak jual dipisahkan dari
karantina. Untuk baris dengan rincian multisatuan, pilih satuan transaksi
atau **Satuan dasar**, lalu jumlah yang akan dikembalikan. Faktor, harga,
alokasi promo dan HPP berasal dari penjualan. Retur bertahap dibatasi oleh
sisa alokasi, termasuk ketika produk atau satuannya sudah berubah. Status
garansi memakai snapshot/aturan masa berlaku; override yang memerlukan pemilik
melalui autentikasi baru. Konfirmasi fisik mencatat retur dan perubahan stok
sesuai bucket; tidak menyamakan barang kembali dengan uang sudah dikembalikan.

**RET-02.** Dari retur → pilih refund tertunda → tinjau nominal tetap yang
ditampilkan, pilih **Sumber pembayaran asal** bila relevan, lalu pilih
**Metode pengembalian aktual**. Metode aktual dapat berupa tunai, metode
bawaan, metode custom aktif, atau opsi di luar laci bila metode spesifik
belum diketahui. Metode arsip tersedia bila sumber historis yang cocok
dipilih dan kapasitasnya cukup. Masukkan pecahan bila uang keluar laci,
lalu konfirmasi. Biaya admin dikembalikan sesuai cakupan dan snapshot
transaksi. Batas refund mengikuti nilai efektif
yang dapat dikembalikan. Refund tercatat terpisah dari retur fisik dan dari
pembatalan/pembayaran piutang. Saldo piutang, pembayaran, refund dan laporan
menggunakan fakta efektif. Koreksi memerlukan alasan/reversal; histori tidak
dihapus. Konflik atau hasil tidak pasti ditinjau lewat referensi operasi yang
sama. Back/Cancel sebelum konfirmasi tidak membayar uang. Pemilik dapat
membuka baris retur dari Laporan atau Laporan Pajak untuk melihat
referensi transaksi, koreksi pajak per komponen, pengurangan piutang,
refund dibayar dan sisa refund.

~~~mermaid
flowchart TD
  A[Retur penjualan dan cek batas quantity] --> B[Catat kembali ke stok bebas atau karantina]
  B --> C[Hitung penurunan penjualan, biaya admin, pajak serta piutang]
  C --> D{Refund uang masih harus dibayar}
  D -->|Ya| E[Pilih metode pengembalian aktual dan sumber pembayaran asal opsional]
  D -->|Tidak| F[Riwayat retur]
  E --> F
  F --> G[Pemilik membuka detail retur dari Laporan]
~~~

<a id="alur-keamanan"></a>

## 6. Kelola, PIN, biometrik dan recovery: SEC-01–05

**SEC-01.** **Kasir → Kelola** → pilih akses sesuai pola kerja → PIN
jika diwajibkan → **Pengelolaan**. Pola satu Pemilik lokal yang belum
memakai PIN dapat masuk melalui akses lokal sesuai SETUP-07.
Pemilik melihat Gudang, Member, Pengaturan toko, Riwayat penjualan, Laporan dan
riwayat kas. Gudang lokal hanya capability inventory dan pembayaran penerimaan
yang secara eksplisit diberikan. Tidak ada akun pegawai cloud. Keluar dari
Kelola mengunci sesi administratif, tetapi keranjang/filter Kasir bertahan.

| Pola di Bagaimana toko Anda dikelola? | Akses aplikasi |
| --- | --- |
| 1 — Pemilik menjalankan kasir dan pengelolaan | Satu Pemilik. Bisa memilih akses lokal tanpa PIN saat penyiapan yang memenuhi syarat. Pengamanan PIN tersedia kemudian. |
| 2 — Kasir dan pengelola | Operasi Kasir tetap terpisah dari akses Kelola Pemilik. Kunci Kasir opsional mengikuti kebijakan sendiri. |
| 3 atau lebih — Tugas dipisahkan | Pemilik dan Gudang lokal memiliki PIN dan pilihan akses rutin terpisah. Stok aktif diperlukan untuk mode Gudang. Klien Gudang LAN tetap memerlukan pairing terpisah. |

**SEC-02.** Pilih bidang PIN dan gunakan papan angka di layar untuk PIN
lama, baru serta konfirmasi. Hanya empat digit yang tersimpan. Hapus
mengurangi satu digit dan digit tambahan diabaikan. PIN lengkap pada jalur
autentikasi otomatis memiliki waktu koreksi 200 ms. Papan angka tidak membuka
kanal editor IME. Keyboard, tempel, autofill dan barcode HID, termasuk kode
empat digit dan akhiran Enter, tidak memasok PIN atau menjalankan autentikasi.
Tampilkan/sembunyikan hanya memengaruhi tampilan sementara; nilai tidak ditulis
ke draft/log. Biometrik pemilik hanya bila tersedia dan enrollment/key sah;
gagal/cancel kembali ke PIN. Tidak tersedia bukan bypass. Percobaan salah
menampilkan error, penundaan/lockout sesuai kebijakan; jam perangkat mundur
tidak memulihkan akses. Pemilik dapat membuka blokir Kasir/Gudang dari Keamanan
dengan autentikasi baru. Batal/Back dari gate tidak memberi izin.

**SEC-03.** Lupa PIN → masukkan kode pemulihan PIN Pemilik → PIN baru dan
konfirmasi. Kode salah tetap ditolak. Lembar dari penyiapan, pendaftaran dan
rotasi menampilkan identitas toko, waktu, instruksi dan peringatan. Aksi
ekspor meminta persetujuan. Email menyiapkan draf dan PDF dapat dilampirkan
sendiri. Bukti 24 kata dan QR Backup Aman mengikuti alur pemulihan arsip
tersendiri. Android melindungi layar sensitif. Pada Web jangan ambil
tangkapan layar saat kode terlihat. Setelah pindah aplikasi, pengguna perlu
menampilkan kode kembali sebelum melanjutkan dari layar yang masih sah.

**SEC-04.** **Pengaturan toko → Data & Keamanan → Keamanan pengelolaan**: pilih kebijakan sesi tersimpan
(langsung/1/5/15 menit sesuai opsi), biometrik, rotasi PIN dan buka blokir akses.
**Mulai tanpa PIN Pemilik** dan **Mulai tanpa PIN Gudang** mengatur akses rutin
masing-masing peran pada pemasangan ini. Gudang memerlukan pola tugas terpisah
dan PIN Gudang yang sudah disiapkan. Setelah konfirmasi PIN Pemilik, kontrol
berubah menjadi **Wajibkan PIN Pemilik** atau **Wajibkan PIN Gudang**. Saat masuk
lewat **Kelola**, pilih peran jika keduanya tersedia. Peran yang diizinkan
langsung membuka pengelolaan rutin tanpa PIN atau sidik jari. Gerbang sesi yang
terkunci menampilkan **Lanjut ke pengelolaan toko** untuk peran tersebut.
PIN yang tersimpan tetap dipakai untuk autentikasi sensitif dan pemulihan.
Perubahan sensitif meminta autentikasi PIN Pemilik yang baru. Setelah **Siapkan PIN Pemilik** berhasil, buka kembali sesi dengan PIN pada gate. Pilihan keamanan di layar yang sama langsung mengikuti status tersimpan.
Background/timeout menutup tampilan rahasia segera; resume mengevaluasi ulang
otorisasi di balik penutup sebelum konten muncul. Android `inactive → resumed`
saat membuka panel notifikasi tidak dianggap background penuh. Home
menghasilkan `paused`; sesi yang masih valid dapat dilanjutkan. Form tertunda
dapat dipertahankan tersembunyi; masuk
PIN lagi untuk lanjut atau buang draft lewat konfirmasi keluar. Batal dari
dialog sistem tidak menghidupkan sesi diam-diam.

**SEC-05.** Kunci Kasir dapat memakai PIN pemilik atau PIN Kasir sendiri,
diaktifkan/dikonfigurasi pemilik. Kunci layar berada di atas route aktif,
termasuk checkout; draft durable bertahan. Pemulihan pemilik dan PIN Kasir
memiliki batas percobaan sendiri. Pengaturan pola kerja dengan PIN Gudang dan
pengaturan PIN Kasir adalah route sensitif saat editor PIN ditampilkan.
Gunakan DISP-02 untuk contoh screenshot PIN/recovery, bukan kredensial nyata.

<a id="alur-karyawan"></a>

### EMP-01–02 · Manajemen Karyawan

**EMP-02.** Pemilik membuka **Pengaturan toko → Toko & Operasional →
Manajemen Karyawan**, mengubah sakelar dan memilih pratinjau. Setelah
disimpan, pintasan tampil di **Pengelolaan**. Custom baru aktif secara
bawaan. Upgrade mempertahankan data lama dengan modul OFF.

**EMP-01.** Dari **Pengelolaan → Manajemen Karyawan** pemilik mencari
nama/kode/jabatan, memfilter status atau tipe, menambah profil dengan nama,
atau membuka detail. Detail berisi status, tanggal kerja, hubungan akun
opsional dan ekspansi riwayat per revisi. Tambah/ubah menampilkan detail
opsional seperti jabatan, tipe dan kontak. Arsip menyembunyikan profil
dari daftar aktif. Kerja kembali setelah berakhir membuka periode baru
pada profil yang sama. Aksi penonaktifan profil tertaut meminta konfirmasi
akses Pemilik; bila ada sesi kas, selesaikan dari jalur Kasir yang berlaku.
Pilih tanggal mulai, tanggal efektif profil, tanggal pertama status
Berakhir Kerja atau tanggal kerja kembali melalui kalender. Gunakan
ikon input dalam kalender untuk mengetik tanggal sesuai lokal.
Koreksi tanggal kerja menampilkan nilai sebelum dan sesudah, alasan
dan waktu pencatatan pada Riwayat Kepegawaian.
[Penyempurnaan akhir M5.17](M517_FINAL_REFINEMENT.md).

~~~mermaid
flowchart TD
  A[Pengaturan toko] --> B[Manajemen Karyawan]
  B --> C[Pratinjau dan simpan aktivasi]
  C --> D[Pengelolaan]
  D --> E[Daftar karyawan]
  E --> F[Tambah karyawan]
  E --> G[Detail Karyawan]
  G --> H[Riwayat Kepegawaian]
  G --> I[Status dan periode kerja]
  G --> J[Hubungan akun Pemilik]
~~~

<a id="alur-absensi"></a>

### ATT-01–05 · Jadwal, shift dan absensi

| ID | Rute | Akses |
| --- | --- | --- |
| ATT-01 | Pengaturan toko → Toko & Operasional → Pengaturan Absensi | Pemilik memilih fitur, metode kartu dan integrasi sesi kasir. |
| ATT-02 | Kasir → Lainnya → Absensi, atau ikon Absensi pada layar kunci Kasir | Pindai kartu atau masukkan identitas, lalu verifikasi. **Verifikasi berhasil** menampilkan nama, sisa waktu, status dan tindakan yang tersedia. Konfirmasi tindakan muncul selama lima detik sesudah penyimpanan berhasil. |
| ATT-03 | Pengelolaan → Manajemen Karyawan → ikon Kehadiran Harian → Jadwal Kerja | Pemilik mencari template, mengelola jadwal tiap periode kerja, meninjau salin minggu, dan mencatat **Diajukan oleh** ketika menyetujui tukar shift. |
| ATT-04 | Kehadiran Harian → menu → Riwayat dan Laporan Absensi, Izin, Sakit & Cuti, atau Lembur | Pemilik memfilter pengajuan, meninjau hari kerja terjadwal dan absensi, serta mengekspor PDF/XLSX. Rekap memisahkan durasi dan konflik administratif. |
| ATT-05 | Riwayat dan Laporan Absensi → sesi, atau Kehadiran Harian → menu → Input absensi manual | Pemilik menyelesaikan sesi terbuka, mengisi kejadian nyata yang hilang atau membuat revisi beralasan. |

Mode Bebas dapat dipakai tanpa membuat jadwal. Pilih kode karyawan
atau pindai kartu di layar Absensi, masukkan PIN sesuai kebijakan,
kemudian pilih satu tindakan dalam 30 detik. Enter pemindai mengalihkan
fokus setelah kode lengkap. Saat verifikasi kedaluwarsa, layar kembali
ke formulir dengan pesan verifikasi ulang.
Saat istirahat masih terbuka, gunakan **Selesai istirahat** sebelum
**Absen pulang**. Pemilik dengan hubungan akun yang sah dapat absen
melalui pintasan Pemilik. Keluar dari Absensi kembali ke rute asal.

Pada sesi lintas malam, tanggal kerja tetap mengikuti hari asal
shift. Perubahan masa kerja dapat memunculkan **Perlu tinjauan
Pemilik** tanpa mengubah waktu tercatat. Pemilik menyelesaikan sesi
melalui riwayat atau input manual dan mencatat alasan. Absensi pulang
dapat menampilkan peringatan bahwa sesi kasir masih terbuka. Peringatan
tetap terlihat setelah konfirmasi singkat hilang.

Saat mencatat tukar shift, Pemilik memilih salah satu karyawan yang
terlibat, inisiatif Pemilik, atau sumber tidak diketahui. Persetujuan
Pemilik dicatat bersama alasan dan kedua revisi penugasan.

Di **Pencatatan Kas → Buka sesi kas**, pintasan, peringatan dan
gerbang absensi mengikuti pengaturan. Pemeriksaan individual
memerlukan hubungan akun Pemilik yang sah. Akun Kasir/Gudang bersama
tetap dapat memakai pintasan tanpa mengklaim identitas karyawan.
Saat kembali dari **Absensi**, formulir laci membaca ulang status
absensi dan mempertahankan isian serta sesi kas yang sedang berjalan.

~~~mermaid
flowchart TD
  A[Pengaturan Absensi] --> B[Kehadiran Harian]
  B --> C[Jadwal Kerja]
  B --> D[Absensi]
  D --> V[Verifikasi identitas]
  V --> J[Verifikasi berhasil dan hitung mundur]
  J --> E[Absen masuk]
  J -->|Kedaluwarsa| D
  E --> S[Berhasil absen masuk]
  S --> F[Istirahat opsional]
  S --> G[Absen pulang]
  F --> G
  G --> H[Riwayat dan Laporan]
  H --> I[Tinjauan atau koreksi Pemilik]
~~~

[Penerimaan M5.17.1](M5171_ACCEPTANCE.md).

<a id="alur-penggajian"></a>

### Penggajian, slip gaji, dan analitik · PRL-01–07

| ID | Rute | Akses |
| --- | --- | --- |
| PRL-01 | Pengaturan toko → Toko & Operasional → Pengaturan penggajian | Pemilik mengatur aktivasi dari preset. Manajemen Karyawan wajib aktif. |
| PRL-02 | Pengelolaan → Manajemen Karyawan → ikon pembayaran → Penggajian | Pemilik memilih tarif dan komponen bertanggal efektif, membuka periode, membuat atau melanjutkan draf, mengonfirmasi kelengkapan unit manual, dan mengesahkan slip. |
| PRL-03 | Pengelolaan → Manajemen Karyawan → ikon pembayaran → Kasbon Karyawan | Pemilik mencatat pencairan, rencana angsuran dan saldo tersisa. |
| PRL-04 | Penggajian → Periode → Slip gaji | Pemilik mencatat pembayaran, mengoreksi angsuran kasbon, menelusuri revisi, serta menyimpan PDF/XLSX. Untuk slip sebelum cutover, Pemilik dapat mencari, menautkan, dan melepas pengeluaran historis dengan alasan. |
| PRL-05 | Penggajian → Integrasi Keuangan penggajian | Pemilik mengonfirmasi saldo dan cakupan awal setelah Keuangan dibuka. Slip, kasbon dan jurnal terposting saling menautkan rincian. |
| PRL-06 | Penggajian → Periode → Pembayaran kolektif | Pemilik meninjau nominal yang benar-benar sudah dibayar, tanggal, dan rekening sumber. Penyimpanan dan percobaan ulang memakai identitas per slip. |
| PRL-07 | Pengelolaan → Manajemen Karyawan → Analitik Karyawan | Pemilik memilih periode, karyawan, jabatan historis, dan sumber payroll. Tiga tab menampilkan biaya, kalender hadir as-of, dan pembayaran. Lihat rincian membuka sumber, sedangkan pilihan laporan menentukan ringkasan atau rekap pada PDF/XLSX. |

Nominal gaji dan kasbon memerlukan akses Pemilik. Sumber manual dapat
dipakai ketika absensi OFF. Pembayaran sebelum cutover bersifat operasional.
Sesudah cutover, pengesahan menambah beban dan kewajiban, sedangkan
pembayaran mencatat perubahan kewajiban dan dana pada tanggal pembayaran.
Untuk satu pembayaran tunai dari laci, Pemilik memilih sesi dan melengkapi
pecahan fisik. Pembayaran kolektif memakai bank, dompet, atau kas luar laci.
Pilihan **Integrasi Keuangan penggajian** dan **Analitik Karyawan** tersedia
melalui Pengaturan toko → Toko & Operasional → Pengaturan penggajian.
Jika revisi komponen berubah di tengah periode, Pemilik memilih satu
revisi untuk periode tersebut. Progres draf kolektif menghitung hasil per
karyawan. Tindakan coba lagi memproses hasil yang masih gagal. Dari slip
historis, Pemilik bisa kembali ke revisi efektif untuk melihat saldo.
Saat menyimpan PDF, ringkasan absensi tersedia sebagai pilihan yang
awalnya tidak dicentang.

```mermaid
flowchart LR
  A[Tarif, komponen dan periode] --> B[Draf]
  B --> C[Tinjau kalkulasi dan konfirmasi unit manual]
  C -->|Pengesahan dengan verifikasi Pemilik| D[Slip final]
  D --> E[Belum dibayar]
  E --> F[Dibayar sebagian]
  E --> G[Lunas]
  F --> G
  D --> I[Koreksi angsuran dan riwayat revisi]
  D --> H[Slip PDF dan rekap XLSX]
  J[Pembukaan Keuangan dan cutover Pemilik] --> K[Saldo awal payroll]
  D -->|Sesudah cutover| L[Jurnal akrual]
  F -->|Tanggal bayar dan sumber dana| M[Jurnal pembayaran]
  G -->|Tanggal bayar dan sumber dana| M
  K --> N[Laporan Keuangan dan Analitik Karyawan]
  L --> N
  M --> N
```

Verifikasi visual mencakup layar terkunci, daftar periode kosong, peringatan
di draf, dan status pembayaran pada slip. PDF memisahkan draf dari slip final.

<a id="alur-kedaluwarsa"></a>

### Pendataan dan penanganan kedaluwarsa

| ID | Jalur | Hasil |
| --- | --- | --- |
| INV-EXP-01 | Pengelolaan → Pengaturan toko → Katalog, Stok & Fitur → Fitur katalog → Pendataan tanggal kedaluwarsa | Pemilik meninjau dan menyimpan. Preset baru Sederhana/Berkembang mati dan Operasional Lanjutan/Custom hidup. Pengaturan tetap bisa ditemukan saat mati. Saat hidup, pilih jendela peringatan dan preferensi reminder. |
| INV-EXP-02 | Pengelolaan → Gudang → Lainnya → Penanganan Kedaluwarsa → Kedaluwarsa / Mendekati kedaluwarsa / Riwayat | Daftar berdasarkan tanggal kalender toko. Batch dengan sisa fisik dibedakan dari tanggal referensi SKU yang tidak dilacak. Tombol Detail barang membuka alur terkait. Retur supplier mengikuti izin dan alur supplier. |
| INV-EXP-03 | Kedaluwarsa → pilih batch pada halaman aktif → Keluarkan stok → Tinjau pengeluaran stok → Konfirmasi pengeluaran | Gunakan kuantitas tersedia, isi alasan dan konfirmasi barang sudah dikeluarkan secara fisik. Perubahan terjadi bersama dan tercatat pada Riwayat. Item berubah perlu ditinjau ulang. |

```mermaid
flowchart TD
  P[Pendataan tanggal kedaluwarsa] -->|Aktif| G[Penanganan Kedaluwarsa]
  P -->|Mati| D[Detail barang dan Pengeluaran stok]
  G --> K[Pilih batch kedaluwarsa pada halaman aktif]
  K --> T[Tinjau jumlah, alasan dan konfirmasi fisik]
  T --> H[Catat stok, valuasi dan riwayat]
  D --> H
```

Saat mati, barang masuk tanpa pendataan tanggal baru tetap berjalan.
Pengeluaran stok pada Detail barang mempertahankan informasi batch lama.
Tanggal pada draft lama dipertahankan. Pemilik dapat mengaktifkan kembali
pendataan untuk posting atau petugas dapat meninjau dan menghapus baris
terkait secara eksplisit. Stok kedaluwarsa tetap tidak layak jual. Gudang
LAN mengikuti kebijakan tanggal host pada penerimaan. Halaman penanganan
dan mutasi kolektif tersedia pada Gudang lokal.

Komponen utama adalah `StoreProfileScreen`, `ExpiryHandlingScreen`,
`ExpiryHandlingService`, `InventoryService` dan `AlertService`.
Checklist mencakup ON/OFF, batch bertanggal lama dan tanpa tanggal,
otorisasi, pemilihan halaman, konfirmasi fisik, histori, rollback dan retry.
[Gerbang EXP-01–16](M574_EXPIRY_VISIBILITY_AND_HANDLING.md).

<a id="alur-gudang"></a>

## 7. Gudang dan produk: INV-01–11

**INV-01.** **Pengelolaan → Gudang**. Tab **Barang**, **Kategori**, **Supplier**,
**Rak** dan **Promo** mengikuti kemampuan profil. **Per Kelompok** tampil
sejak skema 58; tombol pembuatan kelompok mengikuti sakelar fitur. Toolbar
**Draft barang masuk**, **Sesi stok opname**, **Pindai dengan kamera**, dan
bahasa mengikuti konfigurasi/platform. Ketik untuk membuka saran
yang diurutkan berdasarkan relevansi. Ketuk saran untuk membuka detail produk.
Tekan **Enter** atau **Cari barang** untuk menerapkan pencarian ke daftar
utama dengan urutan Gudang yang dipilih. Daftar memakai cursor dan **Muat
lagi**. Filter stok/arsip, kategori, supplier, rak, ukuran dan harga membatasi
hasil. Filter Gudang dikelola tersendiri. Ketuk master untuk membuka daftar
dalam cakupan master tersebut.

**INV-02. Master.** Tab kategori/supplier/rak → tambah/ubah nama, field tambahan
yang ditampilkan untuk master terkait → Simpan. Nama wajib tervalidasi;
pilihan produk memakai ID stabil. Arsip/restore melalui konfirmasi; kategori
yang masih digunakan tidak dapat diarsipkan. Supplier memiliki pintu Syarat,
Tagihan, Retur, Kredit dan Jadwal (SUP). Rak memakai nama dan relasi penempatan
produk, bukan hierarki stok. Master yang diarsipkan tidak dihapus dari
referensi historis. Pemilih relasi mencari/paginasi terbatas; Cancel tidak
mengganti pilihan sebelumnya.

**INV-03. Tambah/ubah produk.** Gudang → Barang → **Tambah barang**, atau
**Detail barang → Ubah barang**. Form Ringkas/Lengkap dan field wajib
mengikuti profil dan mode stok. Produk baru dimulai dari SKU mandiri.
Nama dan harga eceran wajib. SKU/barcode/alias, kategori, relasi supplier ganda
dan supplier utama, rak, isi berat/volume, catatan, label/isi kemasan, harga
grosir, minimum stok/pengingat, expiry, masa garansi, biaya referensi serta
mode stok muncul sesuai fitur/kebijakan. Form baru tidak mengambil stok toko
lain; edit mengisi nilai tersimpan. Minimum stok model awal 5; tampilan fitur
mengikuti kebijakan toko aktif. Berat/volume positif hingga tiga desimal,
berat/volume bukan quantity stok. Barcode/SKU duplikat atau input salah ditolak.
Kemasan memerlukan isi unit dasar yang sah; grosir tidak mengubah harga eceran
yang dipakai filter. Harga di bawah biaya mengikuti kebijakan peringatan/
penolakan/otorisasi, tidak memalsukan biaya.

Pada barang terlacak, stok awal positif yang valid dapat dicatat dalam
transaksi yang sama dengan pembuatan barang. Saat stok awal kosong atau nol,
harga beli yang diisi disimpan sebagai **harga beli referensi** menurut satuan
input. Saldo dan nilai persediaan nol, rata-rata belum tersedia. Kolom biaya
kosong berarti harga belum diketahui. Harga gratis Rp0 membutuhkan konfirmasi.
Mengganti preset, menyembunyikan kolom biaya atau mengedit atribut
mempertahankan referensi yang tersimpan.
Form dengan perubahan membuka konfirmasi saat Back. Pilih tetap mengedit
atau buang draf. Konflik revisi meminta muat ulang sebelum simpan.

Pada **Ukuran & kemasan → Multisatuan**, isi **Satuan dasar** (awal `pcs`)
dan pilih **Tambah satuan**. Dialog meminta **Nama satuan** dan **Isi dalam
satuan dasar** berupa bilangan bulat positif. **Alias satuan**, **Barcode
(opsional)** dan **Harga jual khusus per satuan** dapat dikosongkan. Pilih
minimal satu dari **Untuk pembelian** dan **Untuk penjualan**, serta status
**Aktif**. Tinjau rumus seperti `1 Dus = 24 Botol`. **Simpan** di dialog
menyiapkan baris form dan **Simpan barang** menerapkan perubahan. Ketuk unit
yang ada untuk **Ubah satuan**. Nama aktif perlu dapat dibedakan. Barcode
unit unik, termasuk unit nonaktif, dan tidak boleh bentrok dengan SKU atau
barcode dasar. Unit nonaktif, faktor yang diganti, dan perubahan flag
mempertahankan fakta historis. Berkas katalog memakai barcode sebagai teks.

SKU baru yang dilacak dapat memakai unit pembelian pada baris
pertama dan komponen tambahan. Tinjau jumlah dasar dan biaya setiap komponen
sebelum simpan. Contoh 6 dus × 24 dan 1 botol menghasilkan 145 botol dasar.
Biaya pembelian dicatat menurut satuan input lalu dikonversi untuk HPP
dasar. Nilai kosong, nol yang diakui sebagai gratis, dan harga beli
referensi mengikuti kebijakan form. Gagal validasi salah satu komponen
membatalkan penyimpanan stok awal SKU tersebut.

Migrasi V67→V68 mempertahankan label, faktor dan akses beli kemasan lama.
Slot kompatibilitas itu ber-ID stabil dan khusus pembelian. Kasir V67 yang
mengisi 12 dasar untuk kemasan isi 12 masih dapat mengisi jumlah dasar
yang sama. Konfigurasi unit jual baru dilakukan secara eksplisit. Perubahan
faktor masa kini tidak mengubah draf yang tersimpan secara diam-diam.
Buka editor untuk meninjau faktor baru sebelum posting. [Form dan editor
satuan](../lib/features/inventory/presentation/product_form.dart),
[skema 68](SCHEMA.md#skema-68--multisatuan-sku).

**INV-04. Detail.** Tampilkan stok dasar/bebas, harga, atribut, rak/supplier,
nilai persediaan/biaya referensi dan batch expiry. Barang tanpa pelacakan stok
ditandai, bukan saldo nol palsu. Tindakan: **Barang masuk**, **Hitung stok fisik**,
**Ubah barang**, **Ubah mode pelacakan stok**, **Lengkapi nilai seluruh stok**,
**Arsip**/**Pulihkan**, **Riwayat stok & harga**, **Histori pembelian**,
**Label QR barang**, **Catat rusak / kedaluwarsa** per batch dan
**Penerimaan berikutnya**.
Stok tersisa dapat memblokir arsip; penjelasan tersedia. Batch tanpa expiry
ditandai belum tercatat; tanggal tidak dibuat otomatis.

**INV-05. Terima/koreksi cepat.** Detail barang → **Barang masuk** → REC-02 dengan callback
langsung. Simpan langsung melakukan penerimaan, bukan draft nota. Quantity,
unit/isi kemasan, biaya per unit input, supplier opsional, expiry dan biaya
nol ditinjau. Koreksi penerimaan terakhir/reversal memerlukan alasan dan
memeriksa dependensi: batch yang sudah dipakai tidak boleh dibalik sembarangan.
Rusak/expired mengurangi bucket yang dipilih dengan ledger/nilai terkait;
bukan hard delete batch.

**INV-06. Tracking/nilai.** Ubah pelacakan stok → tinjau preview, jumlah fisik,
biaya/historical average, alasan dan pengakuan penutupan yang diwajibkan.
Konfirmasi menulis penyesuaian/penutupan yang dapat diaudit; histori expiry dan
transaksi tetap ada. Nilai tidak diketahui berbeda dari nol. Rekonsiliasi
penilaian mengisi fakta yang memenuhi syarat, tidak menghitung ulang HPP
penjualan lama memakai biaya produk terbaru.

Persediaan terlacak memakai rata-rata tertimbang bergerak menurut biaya
masuk dan nilai stok yang tersedia. Kuantitas serta biaya per unit dasar
diturunkan dari satuan/kemasan yang dikonfirmasi. Checkout menyimpan
snapshot HPP per item. Koreksi, retur, dan laporan lama merujuk fakta
transaksi dan ledger, termasuk biaya tidak diketahui atau nol yang diakui.
[Kontrak persediaan dan HPP](SPEC.md#10-hpp-harga-dan-laporan).

**INV-07. Histori.** Detail barang → **Riwayat stok & harga** menampilkan mutasi, sumber,
quantity/nilai/waktu dan muat berikutnya. Histori pembelian menampilkan dokumen
penerimaan, supplier, biaya per pcs/tren dan batas data biaya tidak diketahui.
Keduanya baca saja; filter tanggal/sort tidak mengubah ledger.

<a id="harga-adaptif-m510"></a>

### INV-08 · Promo dan harga adaptif

Di **Kasir → Kelola → Pengelolaan → Gudang → Promo**, layar **Promo quantity
eceran** memuat aturan lama. Pemilik menambah atau mengubah aturan dengan
memilih SKU, **Nama promo**, **Minimum quantity pcs**, **Diskon (%)** dan
**Aktif**. SKU dengan promo lama aktif ganda ditolak. Peringatan di bawah
biaya mengikuti kebijakan. Arsip/nonaktif tidak menghitung ulang transaksi
yang tersimpan.

Dengan fitur terkait aktif, tombol **Harga adaptif** membuka daftar aturan
adaptif. **Tambah**, ketuk aturan, atau **Duplikat aturan** membuka editor.
Field **Aturan** menentukan jenis berikut. Editor saat ini memakai judul
**Promo quantity eceran** juga pada rute adaptif. Tombol **Simpan aturan**
dan field jenis membedakan alur penyimpanan adaptif.

| Jenis | Input dan penerapan |
| --- | --- |
| **Persentase**, **Potongan nominal**, **Harga tetap** | Pilih cakupan, minimum unit dasar dan nilai persentase, nominal, atau harga. Kandidat promo produk memakai dasar eceran. |
| **Beli X gratis Y** | Pilih **Barang yang dibeli** dan **Barang hadiah**, jumlah unit dan **Maksimum paket per transaksi** bila diisi. Jika hadiah eligible belum ada di keranjang, Kasir memilih **Tambah barang agar promo berlaku**. Stok barang yang diterima pelanggan, termasuk hadiah, tetap dihitung. |
| **Bundel** | Tentukan komponen SKU, kuantitas dasar, nilai paket serta batas penggunaan yang tersedia. Alokasi paket lintas SKU memakai bobot eceran dan pembagian sisa nominal deterministik. |
| **Minimum transaksi** | Tentukan ambang, cakupan dan potongan nominal atau persentase dengan maksimum opsional. Ambang dihitung dari subtotal normal eligible dalam cakupan sebelum promo. |

**Cakupan promo** dapat memakai **Semua barang**, **SKU terpilih**,
**Grup barang**, atau **Kategori barang** pada jenis yang menawarkannya.
Pilih kategori pelanggan bila aturan membatasi penerima. **Jadwal promo**
menggunakan tanggal lokal toko, akhir tanggal inklusif, dan akhir jam
eksklusif. Bagian setelah tengah malam mengikuti hari mulai untuk jadwal
lintas hari dan tetap diperiksa terhadap batas tanggal. Pilihan tampilan
dan tipe mengikuti [mode operasional](#alur-profil). **Simulasi promo**
memakai **Keranjang simulasi**, kategori pelanggan atau **Pelanggan umum**,
serta waktu mulai jika dipilih. Hasil menampilkan eceran, normal efektif,
harga terpilih, penghematan, dan cakupan HPP. Simulasi tidak memosting
penjualan ataupun mutasi. Penyimpanan memeriksa akses, angka, periode,
scope dan revisi. Back tanpa simpan membuang perubahan yang belum diposkan.
Aturan dapat dinonaktifkan atau **Arsipkan**. Untuk memulihkan, hidupkan
filter **Diarsipkan**, buka aturan yang dimaksud dan pilih **Simpan aturan**.
Centang **Aktif** jika aturan perlu langsung berlaku ketika eligible.
[Editor dan simulasi](../lib/features/pricing/presentation/adaptive_promotions_screen.dart).

**Grosir bertingkat.** Pemilik membuka **Gudang → Barang → Detail barang →
Grosir bertingkat**, memasukkan minimum unit dasar dan harga per dasar tiap
tier, lalu simpan. Tier harus punya ambang valid dan unik. Ambang dihitung dari
jumlah dasar, termasuk faktor dus. Jika fitur adaptif grosir aktif dan daftar
tier kosong, harga grosir lama menjadi kandidat mulai satu unit. Mode manual
lama tetap memakai pilihan harganya sendiri. **Kategori harga pelanggan**
dan pengecualian SKU diatur lewat [MEM-01](#alur-member).

**Pemilihan harga.** Kandidat normal membandingkan eceran, grosir eligible,
harga kategori member atau pengecualian, dan harga khusus satuan yang dipilih
eksplisit. Harga khusus dus kosong mengikuti pembanding normal yang tersedia.
Untuk kombinasi promo, mesin membandingkan hasil normal, skenario produk
dan paket, serta tiap alternatif minimum transaksi. Satu komponen fisik
tidak mengonsumsi dua paket sekaligus. Harga khusus satuan tidak ditumpuk
dengan potongan promo untuk komponen yang sama. Untuk cakupan minimum
transaksi, pembanding promo memakai komponen normal tanpa harga khusus yang
akan ditumpuk. Harga normal menang saat sama. Di antara promo yang seri,
hasil produk mendahului transaksi dengan urutan aturan stabil. Guard solver
menampilkan pesan jika kombinasi paket melebihi batas. Kurangi komponen
keranjang, atau minta Pemilik meninjau batas penggunaan aturan.
[Mesin harga](../lib/features/pricing/domain/adaptive_pricing_engine.dart).

| Contoh terverifikasi | Hasil |
| --- | --- |
| Eceran Rp10.000, kategori membayar 80% dengan aturan diskon 20%, grosir Rp7.500 mulai 10 dasar | Kategori memberi Rp8.000. Saat tier layak, Rp7.500 menjadi kandidat lebih rendah. Pengecualian SKU dapat mengganti diskon umum. |
| 24 eceran dengan tier Rp2.800 per botol, atau dus 24 dengan harga khusus Rp60.000 | 24 eceran Rp67.200. Satu dus eksplisit Rp60.000. Satu dus + tiga botol Rp68.400. Scan dasar atau menambah 24 botol tidak mengubahnya menjadi dus. |
| Normal Rp100.000, alternatif produk Rp85.000, alternatif minimum transaksi Rp80.000 | Mesin memilih Rp80.000 untuk keranjang contoh. |
| Beli dua gratis satu, eceran Rp10.000 | Total Rp20.000 untuk tiga unit. Retur berurutan pada contoh mengonsumsi alokasi Rp6.667, Rp6.667 dan Rp6.666. |

Checkout menghitung ulang aturan, status member, stok dan HPP. Harga efektif
berubah meminta **Tinjau harga terbaru**. Guard harga di bawah biaya memakai
HPP yang diketahui dan persetujuan sesuai kebijakan. Persetujuan untuk draf
dan fakta harga lama tidak berlaku setelah revisi material. Struk dan retur
membaca alokasi transaksi asli. Android dan Web menggunakan mesin lokal yang
sama. [Checkout](#alur-bayar), [bukti M5.10](M510_FINAL_REPORT.md),
[bukti multisatuan](M511_FINAL_REPORT.md).

**INV-09. Opname.** Gudang → **Sesi stok opname** → buat/pilih draft → cari/scan barang →
pilih observasi batch → editor jumlah fisik → Simpan hitungan. Barcode
satuan membawa satuan terdaftar ke editor. **Tambah satuan hitung** mencatat
komposisi dan menampilkan total dalam unit dasar. Gudang pada toko LAN
menjalankan opname di host. Simpan baris belum
menyesuaikan saldo. Tinjau selisih/nilai → konfirmasi dokumen atomik. Stok yang
berubah sejak snapshot memerlukan tinjau ulang; gagal satu baris membatalkan
seluruh posting. Baris/detail memisahkan hitungan quantity dan penyesuaian nilai.
Batalkan draft tidak menghapus jejak yang sudah diposting. Quantity fisik nol
dibedakan dari belum dihitung. Reopen/retry menggunakan identitas dokumen sama.

Pemilik membuka **Gudang → Detail barang → Riwayat produk → Stok → Tinjau
penyebab selisih stok** untuk operasi yang memiliki selisih bersih. Tinjau
jumlah dan biaya asal, pilih penyebab, isi alasan dan autentikasi ulang.
Pilihan **Belum terklasifikasi** menandai bukti yang belum memadai. Gunakan
**Tautkan bukti perubahan stok** untuk menghubungkan sebagian selisih ke
catatan stok awal atau operasi terdahulu. Jika barang ditemukan, pilih
pengurangan terdahulu yang menjelaskan asalnya. Laporan terkini memakai
revisi terakhir dan menyertakan bagian kerugian yang belum dikoreksi.
Bukti asal dan snapshot saat tutup periode masih dapat dibaca.

**INV-10. Arsip.** Produk tanpa saldo/dependensi yang menghalangi dapat
diarsipkan/restore dengan konfirmasi; laporan historis tetap ada. Pemilih arsip
dan pratinjau purge tersedia untuk pemilik dengan PIN baru-baru ini. Tinjau
jumlah/ketergantungan → konfirmasi; writer memeriksa ulang dalam transaksi.
Data keuangan append-only tidak dihapus melalui menu ini. Pilih halaman,
batal, dependency berubah atau akses hilang tidak boleh menghapus sebagian
data secara diam-diam. Reset toko berbeda, lihat CFG-06.

**INV-11. Impor dan ekspor katalog.** Dari **Kasir → Kelola → Pengelolaan →
Gudang → Barang → Lainnya → Impor dan ekspor katalog**, Pemilik memilih
**Jenis data**. **Pilih XLSX, CSV, atau TSV** → **Lembar data** dan **Baris judul kolom** →
**Pemetaan kolom** → **Konfirmasi pemetaan dan tinjau data**. Pilih format
angka dan urutan tanggal bila perlu. Pemetaan dapat disimpan lokal. Pada
**Pratinjau impor**, periksa kode duplikat, konflik arsip/identitas, data
ambigu dan field wajib. Gunakan **Unduh laporan masalah** untuk memperbaiki
sumber sebelum **Catat impor**. Barang cocok dilewati secara bawaan.
**Perbarui atribut produk yang cocok** meminta cadangan lokal terverifikasi
pada Android. Verifikasi dan token akses ditinjau ulang sebelum posting.
Tinjau maksimal 100 baris per halaman. Pada +77, duplikat diperiksa
di seluruh sumber. Pindah halaman memakai indeks dari pemetaan yang sama dan
memeriksa ulang kondisi database. Ganti sumber atau pemetaan untuk
meninjau input baru. Status setelah jeda membedakan antrean, pemeriksaan,
penyimpanan dan backup yang diperlukan. Pratinjau memisahkan jumlah sudah
tersimpan, dilewati pada kelompok yang masih diperiksa, dan baru tersimpan
dari yang disetujui pada halaman itu. Jumlah baru bertambah sesudah commit.
Baris yang gagal ditulis dapat ditampilkan terpisah dari baris tertunda.
Aplikasi menyimpan dalam kelompok
atomik hingga dua baris. Jika pencatatan terhenti, kelompok yang selesai
tetap tersimpan. Tinjau halaman yang sama untuk melanjutkan. Untuk relasi
lintas toko, proses lembar master sebelum barang.

| Data satuan | Pemetaan |
| --- | --- |
| File eksternal ID/EN | **Satuan tambahan** / **Additional unit** dan **Faktor konversi** / **Conversion factor**. Opsional **Harga jual kemasan** / **Pack selling price**, **Barcode kemasan** / **Pack barcode**, dan flag beli/jual. Satu definisi tambahan per baris barang. |
| SkyBee V2 | **Multisatuan (JSON)** / **Multiple units (JSON)** mempertahankan daftar unit, alias, faktor, harga nullable, kode dan status. Sel kosong membiarkan unit tersimpan. |
| File lama | Label dan isi kemasan saja mempertahankan kemasan pembelian. Jika dipakai bersama harga/barcode satuan yang dipetakan, pasangan dari berkas menjadi input unit tambahan. |

Simpan barcode sebagai teks, terutama bila berawalan nol. Faktor harus
bulat dan positif. Gunakan salah satu format unit per baris. Impor stok
awal berlaku untuk barang baru dan dalam satuan dasar bila opsi itu
dipilih. Saldo berjalan, HPP historis, batch, penjualan dan piutang memakai
workspace backup atau alur domain masing-masing. **Unduh template kosong**
dan **Ekspor katalog aktif** menghasilkan CSV/XLSX dengan judul ID/EN.
[Transfer katalog](../lib/features/catalog_transfer/presentation/catalog_transfer_screen.dart).
Jika pemilih Android mengunci Pengelolaan, masuk kembali sebagai Pemilik
untuk membuka berkas terpilih. Untuk ekspor, pilih lokasi dan tekan
**Tulis berkas** setelah kembali. Lokasi Android berlaku dua menit.

~~~mermaid
flowchart LR
  A[Pilih berkas dan jenis data] --> AA[Masuk kembali jika dikunci Android]
  AA --> B[Tinjau kolom dan contoh]
  B --> C[Pratinjau satu halaman]
  C --> D{Validasi dan izin sesuai}
  D -->|Ya| E[Simpan kelompok hingga dua baris secara atomik]
  E --> G{Pencatatan berlanjut}
  G -->|Ya| E
  G -->|Terhenti| C
  D -->|Perlu pengayaan| F[Laporan masalah atau koreksi pemetaan]
  F --> B
~~~

<a id="alur-kelompok"></a>

### Kelompok, varian dan SKU: INV-GRP-01–06

~~~mermaid
flowchart TD
  I[Gudang] -->|Tambah barang| S[SKU mandiri]
  I -->|Per Kelompok| M[Kelompok dengan nama dan atribut bersama]
  M --> C[Pilih dan tinjau kandidat varian dan ukuran]
  M --> V[Kaitkan SKU lama secara eksplisit]
  C --> P[SKU independen]
  V --> P
  S --> V
  P --> U[Satuan dasar dan satuan tambahan per SKU]
  U --> B[Satu saldo dasar dengan nilai HPP dan batch per SKU]
~~~

**INV-GRP-01. Buka kelompok.** **Pengelolaan → Gudang → Per Kelompok**
menampilkan kelompok dan SKU mandiri. Ketuk kelompok untuk membuka SKU
dalam kelompok, atau barang mandiri untuk membuka **Detail barang**.

**INV-GRP-02. Buat kelompok.** **Pengelolaan → Gudang → Per Kelompok →
Tambah kelompok**. Isi **Nama kelompok**, opsional **Tampilkan nama atribut**
untuk memilih label seperti rasa atau warna (label awal **Varian**),
dan alias kelompok satu per baris. Pengaturan fitur berada di **Pengaturan toko
→ Katalog, Stok & Fitur → Fitur dan pelacakan stok**.

**INV-GRP-03. Pilih dan tinjau kandidat SKU.** **Atur nilai awal bersama** dapat
menyalin kategori, supplier, rak, harga, kemasan dan garansi ke kandidat.
Masukkan nilai varian bebas dan ukuran dengan satuan, lalu **Buat kandidat
kombinasi**, atau **Tambahkan kandidat SKU**. Ukuran yang setara secara
canonical digabung. Ukuran menyatakan isi varian, misalnya 125 ml dan
250 ml pada SKU terpisah. Faktor kemasan menyatakan isi dalam satuan dasar
SKU yang sama, misalnya 24 botol dari satu SKU.
Kandidat hasil generator mulai tanpa pilihan. Tandai kandidat yang ingin
dibuat (atau **Pilih semua kandidat**), buka **Tinjau SKU kandidat**, lengkapi
SKU/barcode, pembeda dan fakta stok/biaya per SKU, lalu **Simpan**. Draft
kelompok dan SKU terpilih disimpan atomik; kegagalan satu SKU membatalkan
perubahan. Back sebelum simpan mengikuti guard form.

Buka **Atur nilai awal bersama → Ukuran & kemasan → Multisatuan** untuk
menetapkan label dasar dan unit awal. Saat unit default dan pilihan
kandidat tersedia, **Terapkan satuan ke kandidat terpilih** menyalin
konfigurasi ke kandidat yang ditandai. Identitas satuan dan barcode tidak
disalin antar-SKU. Periksa setiap kandidat melalui **Tinjau SKU kandidat**
untuk faktor, harga, alias, kelayakan beli/jual dan barcode khusus SKU.
Setelah grup tersimpan, buka SKU tersebut → **Ubah barang** untuk
menyesuaikan konfigurasinya. Setiap SKU mempunyai saldo, HPP, barcode dan
batch sendiri.

**INV-GRP-04. Kaitkan, pindahkan, lepaskan dan edit terpilih.** **Per Kelompok →
pilih kelompok → Saran barang untuk kelompok ini** menawarkan barang lama
yang relevan. Pemilih **Pilih kelompok** menyediakan penetapan eksplisit
dengan varian, ukuran dan pembeda. Pindahkan SKU ke kelompok lain atau
**Lepaskan dari kelompok**. Operasi ini mempertahankan ID, barcode, stok dan
histori SKU, serta menolak kombinasi terpakai.

Untuk edit massal, **Per Kelompok → detail kelompok → Ubah atribut barang
terpilih** atau **Ubah harga barang terpilih** membuka dialog. Tandai SKU
yang akan diubah dari baris yang telah dimuat.
Pilih atribut yang tersedia (kategori, pemasok utama, rak, kemasan atau
garansi) dan nilai, termasuk **Pertahankan atribut** dan **Kosongkan atribut
ini** bila diizinkan. Pemasok alternatif dipertahankan. Harga eceran dan
grosir dapat diubah; **Kosongkan harga grosir** menghapus nilai opsional.
**Tinjau perubahan** menampilkan pilihan dan dampak. **Periksa kembali**
mengembalikan ke draft; **Simpan** menerapkan sekaligus setelah pemeriksaan
ulang izin, harga terhadap biaya, dan revisi. Data berubah antarpratinjau
dan commit memerlukan peninjauan ulang. Edit atribut tidak mengubah valuasi
lama.

Saat fitur satuan aktif, pilih atribut **Multisatuan** pada edit terpilih.
Tambahkan konfigurasi unit melalui editor tanpa kolom barcode. Pratinjau
menampilkan faktor/harga sebelum dan sesudah untuk SKU yang ditandai.
Simpan menerapkan perubahan atomik. Satuan yang cocok ditautkan per SKU
dengan kode masing-masing dipertahankan. SKU yang tidak dipilih dan slot
kemasan lama di luar perubahan massal. Perubahan stok, produk atau izin
yang membuat pratinjau usang harus ditinjau lagi.

**INV-GRP-05. Arsip dan pulihkan kelompok.** **Edit kelompok → Arsipkan
kelompok ini → Simpan** mengarsipkan metadata. Pada **Tampilkan kelompok
arsip**, buka detail → **Edit kelompok**, kosongkan centang arsip, lalu
**Simpan** untuk memulihkan. SKU dipertahankan dan tetap tunduk pada syarat jualnya.

**INV-GRP-06. Cari dan urutkan.** Mode Per Produk (daftar **Barang**) dan
**Per Kelompok** memakai cakupan filter Gudang. Per Kelompok menampilkan
kelompok serta SKU mandiri. Hitungan kelompok dan isi halaman detail
mengikuti filter aktif; urutan kelompok menurut stok, waktu pengelolaan atau
popularitas mengambil posisi SKU terbaik menurut urutan itu. Stok,
biaya, harga, expiry, reservasi, transaksi dan izin keuangan melekat pada
SKU. Label kelompok/varian/ukuran/pembeda dapat masuk snapshot transaksi
baru. Snapshot lama tetap sama setelah pengeditan. **Kelompok Produk**,
**Atribut Varian** dan **Pendataan Banyak Ukuran** dapat diatur terpisah;
fitur turunan memerlukan induk agar berlaku dan preferensinya diingat.
Model menyediakan satu label atribut varian bebas dan ukuran/pembeda.
Hierarki keluarga dan kombinasi multiatribut bebas belum diimplementasikan.

Sumber [editor kelompok](../lib/features/inventory/presentation/product_groups_screen.dart),
[service kelompok](../lib/features/inventory/application/product_group_service.dart),
[tes integrasi](../integration_test/m58_product_groups_test.dart) dan
[penerimaan varian](M581_VARIANTS.md).

<a id="alur-penerimaan"></a>

## 8. Penerimaan nota, batch dan foto: REC-01–05

```mermaid
flowchart TD
  A[Draft penerimaan baru / tersimpan] --> B[Supplier opsional + cari/scan]
  B --> C[Editor jumlah dasar dan satuan beli dengan biaya dan expiry]
  C --> D[Simpan baris draft: stok belum berubah]
  D --> E{Nota / pembayaran awal?}
  E -->|Ya| F[Tinjau tagihan / sumber uang / pecahan]
  E -->|Tidak| G[Tinjau seluruh baris dan pendanaan bila aktif]
  F --> G
  G --> H{Revisi seluruh baris sah?}
  H -->|Tidak| I[Draft dipertahankan / review data]
  I --> C
  H -->|Ya| J[Commit atomik penerimaan / batch / nilai / keuangan terkait]
```

Sejak penyempurnaan akhir M5.16.1, formulir konfirmasi Pemilik dengan Keuangan aktif
menawarkan **Pendanaan barang masuk**, termasuk bayar sekarang, tautan ke
pembayaran yang telah dicatat sebagai beban dan setoran modal berupa barang.
**Hanya catat stok** tersedia tanpa mutasi dana. Tagihan atau pembayaran
awal pemasok menggunakan alur nota yang sudah ada. Tautan ke beban lama
memerlukan nominal dan bukti. Pemilik dapat membuka pendanaan dari dokumen
terposting atau riwayat stok untuk melengkapi dan membalikkan alokasi.

**REC-01.** **Kasir → Kelola → Pengelolaan → Gudang → Draft barang masuk** →
**Buat draft barang masuk** atau buka dokumen tersimpan. Pilih supplier
opsional, **Barcode atau SKU persis (scanner eksternal boleh)**, kamera
atau pencarian produk.
Ikon draft pada baris supplier aktif membuat draft baru dengan supplier itu
terisi dan terkunci, termasuk saat dibuka ulang dari daftar draft umum.
Scan beruntun masuk antrean route aktif dan menambah baris/unit; tidak membuka
transaksi SQL dari widget. Draft berisi baris, revisi produk/stock, satuan dan
biaya/expiry. Batas dokumen 100 baris. Baris yang tersimpan dapat dibuka lagi
setelah aplikasi berhenti. Stok berubah saat dokumen dikonfirmasi. Hapus baris
mengubah isi draft. **Batalkan draft penerimaan** menutup draft dan menyimpan
jejaknya.

**REC-02.** Editor baris: jumlah positif, unit dasar/kemasan dan isi kemasan,
biaya per unit input sesuai mata uang, supplier opsional yang dapat terkunci
oleh dokumen, expiry opsional atau wajib menurut kebijakan. Saran biaya
pembelian terbaru mempertahankan sumber dan status diketahui. Barcode satuan
pembelian membuka pilihan satuan yang cocok dalam draft, dan layar meninjau
total dasar untuk beberapa komponen. Pada rute draf, tombol **Tambah 1
unit dasar** dan umpan balik kamera masih memakai label lama. Untuk barcode
kemasan aktif yang boleh dibeli, draft menambahkan satu kemasan sesuai kode.
Periksa label baris dan total dasar sebelum konfirmasi. Koreksi dan retur
pemasok mengikuti jumlah dasar dari penerimaan yang dicatat.
Bila belum ada pembelian aktual yang cocok, harga beli referensi dapat diusulkan dengan
label referensi. Pengguna dapat mengganti saran sebelum posting. Harga yang
tidak bisa dikonversi tepat ke unit atau isi kemasan baru dibiarkan kosong.
Biaya kosong tidak sama dengan gratis; biaya nol
memerlukan konfirmasi eksplisit. Error ditampilkan pada field; fokus/scroll
ke field salah. **Simpan draft** hanya baris pada REC-01. Editor yang dibuka
dari **Barang masuk** langsung INV-05 mempunyai callback commit langsung.

**REC-03.** **Konfirmasi barang masuk** → dialog memeriksa jumlah, unit, isi
kemasan, biaya, supplier transaksi dan expiry → konfirmasi lagi. Semua baris,
batch dan ledger nilai dicatat atomik; tidak ada penerimaan sebagian bila
satu baris salah. Data berubah → pesan muat ulang/review dan draft disimpan;
pilih baris → setujui data terbaru → simpan lagi → konfirmasi satu kali.
Sukses status Terkonfirmasi dan referensi, stok/nilai berubah, pembelian
terhubung ke histori. Retry commit memakai kunci operasi yang sama. Dokumen
lama tidak diposting ulang karena app dibuka kembali. Pada dokumen yang
sudah tercatat, **Reversal seluruh penerimaan ini** memerlukan alasan dan
konfirmasi. Dependensi stok atau biaya dapat memblokir reversal. [Draf
penerimaan](../lib/features/inventory/presentation/receipt_drafts_screen.dart).

**REC-04. Foto nota.** Dari dokumen → foto → ambil kamera/pilih masukan yang
didukung → preview → simpan halaman, tinjau/hapus sesuai aksi yang
tersedia. Viewer dapat zoom/scroll; izin ditolak atau decode gagal kembali
ke dokumen tanpa receipt baru. Halaman foto disimpan terenkripsi bersama
data nota, ikut backup yang sah; foto bukan OCR pembayaran dan bukan bukti
tagihan lunas. UI memakai daftar halaman terbatas, tidak seluruh foto katalog.

**REC-05. Tagihan/pembayaran awal.** Dari draft/receipt → Catat tagihan →
SUP-02. Supplier tempo harus diizinkan; nilai diketahui dan mata uang valid.
Pengakuan penerimaan lama/historis harus eksplisit. Pembayaran awal pada draft
memiliki scope dokumen yang mengikat sumber uang/pecahan ke commit penerimaan;
Gudang tidak memperoleh izin pembayaran supplier umum. Batal editor keuangan
tidak membayar uang. Penerimaan tanpa nota supplier tidak otomatis dianggap
lunas maupun berutang; tersedia rekonsiliasi terpisah.

<a id="alur-supplier"></a>

## 9. Supplier: SUP-01–08

**SUP-01.** Gudang → Supplier → pilih → Syarat pembayaran. Default izin tempo
nonaktif. Gudang boleh membaca, pemilik mengubah izin sesuai kesepakatan nyata.
Mematikan izin hanya menghentikan tagihan tempo baru, tidak menghapus utang
lama. Menu terhubung ke Tagihan, Kredit/refund, Retur dan Jadwal.
Kemampuan **Tagihan dan retur supplier** mengendalikan pembukaan kewajiban
baru. Penyelesaian tagihan, retur atau kredit yang sudah ada tetap dapat
dijalankan dengan izin yang sesuai. Laporan memakai label **Hutang supplier
saat ini** dan **Saldo kredit supplier**.

**SUP-02.** Tagihan supplier → daftar dengan filter saldo/status, halaman
berikutnya/kembali awal, penerimaan belum direkonsiliasi. Pilih invoice → detail
barang sumber, total, sisa, pembayaran dan due date. Catat dari penerimaan →
supplier, tanggal nota, jatuh tempo dan nilai yang diketahui; mode historis
meminta pengakuan nilai, bukan menebak. Konfirmasi mencatat utang satu kali,
bukan menambah stok lagi. Edit jatuh tempo/batal tagihan/reversal pembayaran
memerlukan alasan dan izin pemilik; histori lama tetap tampil. Dependensi
keuangan atau revisi berubah menolak koreksi dan menyediakan muat ulang.

**SUP-03. Bayar invoice.** Detail → Catat pembayaran → jumlah atau Lunasi sisa,
tanggal, sumber pembayaran, referensi/catatan opsional. Pembayaran dari laci
memerlukan sesi dan pecahan keluar jika kas aktif; transfer tidak mengubah
saldo laci. Konfirmasi menulis pembayaran satu invoice secara idempotent dan
mengurangi sisa utang; pembayaran bukan pembelian/penerimaan baru. Jumlah
melebihi sisa/invalid atau revisi invoice berubah ditolak. Pending input dapat
ditinjau atau dibatalkan sebelum submit; Back tidak memindahkan uang.

**SUP-04. Retur berdasarkan nota.** Invoice atau penerimaan → **Retur ke
supplier** → pilih baris dan batch sumber, isi jumlah tersedia dan alasan,
lalu konfirmasi retur fisik. Untuk pembelian satuan tambahan, periksa faktor
pada nota asal dan jumlah dalam dasar. Perubahan definisi saat ini tidak
mengubah isi dus historis. Draft mereservasi unit dasar sehingga Kasir tidak
menjual stok yang ditahan. Posting mengeluarkan stok batch dan nilainya.
Barang yang dikembalikan menunggu persetujuan kredit atau refund terpisah.
Cancel draft melepaskan reservasi; reversal retur membutuhkan alasan dan
tidak boleh melanggar mutasi/kredit yang bergantung padanya.

**SUP-05. Persiapan/penyerahan tanpa nota.** Retur supplier → Siapkan retur →
pilih supplier, scan/cari produk → kelompok fisik batch/karantina/hasil hitung
→ quantity/catatan → simpan. Kode mengenali produk, bukan bukti sumber fisik.
Barang yang sudah dihitung menggunakan catatan hitung yang ada; kelompok baru
diakui eksplisit. Catat penyerahan mengisi quantity yang benar-benar diterima
supplier tiap baris (kosong belum diserahkan), opsi isi semua, tolak sisa dan
lepaskan reservasinya, alasan serta klaim kredit tertunda opsional. Penyerahan
parsial meninggalkan sisa yang dapat ditinjau; kredit baru efektif sesudah
SUP-06. Membatalkan draft berbeda dari membalik penyerahan yang sudah terjadi.

**SUP-06. Persetujuan kredit.** Retur/penyerahan → nilai kredit yang disepakati,
referensi/catatan → pemilik konfirmasi. Klaim barang tidak otomatis dianggap
disetujui supplier. Saldo kredit efektif dipisah per mata uang. Koreksi
persetujuan memakai reversal dan memeriksa alokasi/refund yang bergantung.

**SUP-07. Pakai kredit/refund supplier.** Kredit → pilih satu tagihan tujuan
→ nominal yang dapat digunakan → konfirmasi; mengurangi saldo kredit dan
utang tanpa pembayaran tunai. Alternatif Catat refund diterima → nominal,
tujuan uang/sumber pencatatan, pecahan uang masuk laci bila diperlukan,
referensi/catatan → konfirmasi. Kas nonaktif tetap mencatat nominal refund,
tetapi tidak membuat rincian saldo laci. Riwayat alokasi/refund dan reversal
tetap terbaca. Credit lintas mata uang atau melebihi saldo tidak dipaksakan.

**SUP-08. Jadwal/pengingat.** Syarat supplier → Jadwal → tambah kunjungan →
tanggal, jam opsional, status/catatan → Simpan. Tinjau/ubah/batalkan/selesaikan
kunjungan sesuai status. Tanggal kunjungan terpisah dari due date invoice dan
tidak membuat penerimaan/tagihan/pembayaran. Reminder H-1 09.00 zona toko
mengikuti izin/batas Android; yang sudah lewat ditandai perlu perhatian,
bukan dikirim ulang sebagai janji tepat waktu. Detail invoice menyediakan
toggle H-1; halaman tagihan jatuh tempo dan Pengaturan pengingat terhubung.
Izin notifikasi ditolak tidak menghapus jadwal/tagihan.

<a id="alur-member"></a>

## 10. Member dan kasbon: MEM-01–02, DEBT-01–02

**MEM-01.** **Pengelolaan → Member → Buat member** atau pilih profil →
**Ubah data**. Cari melalui **Cari nama atau nomor telepon**, urutkan atau
pilih filter utang dan arsip. Nama wajib maksimal 200 karakter, alamat
opsional maksimal 4.096, input telepon maksimal 128 sebelum normalisasi.
Format nomor memakai region toko. Simpan profil tidak membuat penjualan
atau piutang. Arsip atau pulihkan meminta konfirmasi; histori dipertahankan.
Checkout memakai identitas yang sama dan pencarian awalan berhalaman.

| Profil awal | Identitas pada buat/ubah member | Dampak untuk pilihan member lama |
| --- | --- | --- |
| Operasional Sederhana | Nama unik setelah normalisasi. Telepon opsional; bila diisi harus valid dan unik | ID aktif tetap dapat dipilih setelah transisi profil |
| Operasional Berkembang | Nama wajib, telepon valid dan unik wajib | ID aktif tetap dapat dipilih |
| Operasional Lanjutan | Nama wajib, telepon valid dan unik wajib | ID aktif tetap dapat dipilih |
| Custom | Default nama wajib dan telepon valid/unik wajib; pilihan identitas dapat disesuaikan | ID aktif tetap dapat dipilih |
| Toko migrasi tanpa preset asal | Kebijakan telepon sebelumnya: nama dan telepon valid/unik untuk penulisan baru; nilai lama tetap tersimpan dan dapat dicari | Kontrak lama memeriksa kelengkapan identitas pada kasbon; nomor lama yang kosong/tidak sah dapat meminta perbaikan Pemilik |

Pilihan **Identitas pelanggan Kasbon** berada di **Pengaturan toko →
Pelanggan & Loyalitas** dan di editor profil. Ganti mode melalui pratinjau dampak;
konflik nama/telepon tidak menggabungkan member atau menulis ulang transaksi
lama. Sumber [aturan member](../lib/features/members/application/member_rules.dart).

**Kategori harga pelanggan.** Pemilik membuka **Kasir → Kelola →
Pengelolaan → Member → Kategori harga pelanggan** melalui ikon di daftar.
Ketuk **Tambah** atau buka kategori untuk mengatur **Nama**, **Urutan**,
**Diskon kategori (%)**, lalu simpan. **Pengecualian dan harga SKU**
tersedia jika **Harga khusus kategori** aktif. Pilih **SKU terpilih** untuk
persentase, harga tetap atau pengecualian yang relevan, atau **Kategori
barang** untuk mengecualikan kategori. Aturan SKU menggantikan aturan umum
untuk SKU tersebut. **Minimum satuan dasar (opsional)** dihitung dari
jumlah dasar SKU termasuk konversi kemasan. Nama duplikat, nilai harga atau diskon tidak valid, dan
revisi lama ditolak. Pada form member yang sudah tersimpan buka **Kategori harga pelanggan**
untuk memilih maksimal satu kategori aktif atau **Pelanggan umum**.
**Diarsipkan** memungkinkan meninjau kategori lama dan pemulihan sesuai izin.
Arsip tidak mengubah harga transaksi lama, tetapi draf harga dibaca ulang.
[Editor kategori](../lib/features/pricing/presentation/pricing_categories_screen.dart).

**MEM-02.** Profil → Histori member → periode/filter/sort → detail transaksi.
Ikon **Loyalitas pelanggan** membuka poin tersedia/pending, histori poin dan
tingkatan, serta syarat tingkat berikutnya. Pilih **Kategori manual**,
**Kategori otomatis**, atau **Tanpa kategori harga**. Mode otomatis memakai
kategori aktif yang dipetakan tingkat, sedangkan pilihan manual tetap disimpan.
**Penyesuaian poin** memerlukan alasan, pratinjau saldo, dan autentikasi ulang.
Ringkasan mengikuti seluruh periode yang dipilih, daftar dimuat bertahap.
Pembayaran piutang bukan penjualan tambahan. Data kosong dan error/muat ulang
harus dibedakan; perubahan filter membatalkan respons lama.

**DEBT-01.** **Kasir → Kasbon** atau **Lainnya → Kasbon** → cari nama/no. HP
atau pilih filter/status →
pilih pelanggan → **Bayar kasbon** → **Nominal pelunasan** atau **Lunas semua**.
Pilih **Sumber dan rincian pembayaran** dan catat pecahan bila diperlukan →
pratinjau → **Catat pembayaran ini**. Alokasi dimulai dari transaksi tertua.
Nilai harus positif dan tidak
melebihi saldo efektif. Untuk nontunai, deklarasikan instrumen dan periksa
penerimaan manual. Biaya transaksi tetap dihitung sekali bila pelunasan
dibagi ke beberapa penjualan. Commit menambah pembayaran/pelunasan satu kali,
mengurangi piutang, serta jurnal kas bila berlaku; tidak mengurangi stok,
tidak menambah omzet. Pelunasan final mengkredit hak poin dari transaksi asal
sesudah memperhitungkan retur, termasuk bila program kemudian dinonaktifkan.
Retry memakai operasi yang sama. Sesi kas invalid,
saldo berubah atau input salah memberi error dan tinjau ulang. Batal kembali
ke detail tanpa pelunasan. Histori/filter memperhitungkan reversal/refund.

**DEBT-02.** Detail kasbon memisahkan **Sisa kasbon** (saldo resmi), **Total
kasbon tercatat**, **Total pelunasan**, **Pengurangan kasbon dari retur**,
**Pembatalan penjualan kasbon**, dan **Koreksi pelunasan**. Retur dapat
mengurangi tagihan tanpa menerima uang dan koreksi pelunasan dapat
mengembalikan saldo. Tiap kejadian menunjukkan saldo berjalan sesudahnya.
Agregat mencakup seluruh histori; halaman terbatas memuat dari terbaru dengan
cursor waktu, urutan, jenis dan ID yang terikat ke member, generasi dan
revisi. Perubahan data meminta muat ulang. [Query ledger](../lib/features/receivables/application/receivable_history.dart).

<a id="alur-kas"></a>

## 11. Sesi dan pecahan kas: CASH-01–05

**CASH-01.** **Kasir → Kas dan pecahan uang → Buka sesi kas**. Pilih saldo
awal sudah dihitung atau belum diketahui; yang terakhir
bukan nol. Bila dihitung isi lembar/koin, tanggal, pengakuan sesi hari lain
belum ditutup dan alasan bila diperlukan → tinjau → gunakan sesi. Berganti
tanggal tidak menutup sesi lama atau menyalin saldo awal otomatis. Jika
audit wajib, kasir bisa membuka sesi hari ini dari checkout tanpa meminta
Pemilik menutup sesi historis dahulu, dengan pengakuan dan saldo awal
sesuai aturan. Saat sesi sukarela lama tidak lagi berlaku, muat ulang
checkout melepaskan referensi lama sambil mempertahankan nominal/pecahan.

**CASH-02.** Editor pecahan: ketik bilangan bulat 0–1.000.000 per denominasi,
tombol tambah satu, kosongkan/urungkan dan total diperlukan. Tinjau uang
diterima/kembalian/keluar sesuai transaksi pemanggil. Editor mengembalikan
draft hitungan; ledger berubah pada konfirmasi operasi pemanggil. Ketersediaan
pecahan membatasi uang keluar, tidak boleh negatif. Catatan pernyataan kasir
bukan hasil sensor uang.

**CASH-03.** Sesi aktif → **Kas masuk nonpenjualan**, **Kas keluar**,
**Hitung ulang dan catat koreksi** atau **Tutup sesi kas** →
jumlah/pecahan/alasan yang sesuai → konfirmasi. Hitung tutup membandingkan
catatan dan hitungan fisik, tidak mengubah penjualan dan bukan bukti pencurian.
Riwayat sesi/jurnal menyimpan opening, closing, discrepancy, sumber transaksi
dan koreksi. Owner close tanpa hitungan historis memerlukan PIN pemilik dan
alasan, ditandai belum terverifikasi. **Minimum pecahan yang sudah tercatat**
menjelaskan batas bawah saldo yang diketahui. Status buka/tutup ditampilkan
terpisah di **Riwayat sesi dan jurnal**.

**CASH-04.** Riwayat/detail transaksi → Rincian uang transaksi → pecahan
diterima/kembalian, nominal tanpa rincian, referensi sesi. Data tidak diketahui
ditandai. Mode audit dan histori yang dibatasi pemilik tidak tersedia bagi
kasir hanya karena mengetahui nomor sesi.

**CASH-05.** **Pengaturan toko → Kasir & Pembayaran → Kebijakan pencatatan kas**:
nonaktif/catatan
sukarela/audit wajib sesuai pilihan. Sesi terbuka dapat memblokir perubahan;
tutup/tinjau terlebih dahulu. Kebijakan berlaku sesi berikutnya, tidak
menulis ulang histori. Nonaktif tidak menutup sesi sukarela secara otomatis.
Audit wajib hanya dapat diubah Pemilik dari pengaturan tersebut.

~~~mermaid
flowchart TD
  A[Kebijakan dan keadaan sesi] --> B{Audit efektif terjadwal atau masih terbuka}
  B -->|Ya| C[Pintasan Pencatatan kas aktif dan terkunci]
  B -->|Tidak| D[Pemilik boleh mengubah pintasan]
  A --> E[Checkout memeriksa sesi yang efektif]
  E --> F[Buka sesi hari ini dari checkout bila wajib]
~~~

<a id="alur-laporan"></a>

## 12. Riwayat, laporan dan ekspor: HIST-01–02, REP-01–03

**HIST-01–02.** Kelola → Riwayat penjualan → periode/pelanggan/status → detail.
Saat filter tidak menemukan hasil, **Hapus semua filter** menampilkan cakupan
semua transaksi. Saat pembacaan gagal, **Coba lagi** mengulang filter dan
halaman yang sama. **Muat ulang** memulai pembacaan dari halaman pertama.
Kegagalan halaman berikutnya tetap menampilkan riwayat yang sudah dimuat.
Konfirmasi **Batalkan penjualan** atau **Batalkan pembayaran** menjelaskan
akibat pada catatan dan tetap meminta alasan serta konfirmasi yang berlaku.
Daftar cursor; ringkasan bukan SUM halaman yang terlihat. Detail memuat
item, jumlah dasar serta harga/HPP snapshot, pembayaran, piutang,
retur/refund, referensi dan cetak **SALINAN**. Alokasi harga dan rincian
satuan pada struk historis berasal dari penjualan yang dipilih, meskipun
aturan harga atau definisi satuan sudah berubah. Pembatalan/koreksi yang disediakan menambah reversal dengan
alasan dan izin; tidak hard delete transaksi. Cetak ulang tidak mengubah
stok/utang/uang. Referensi tidak ditemukan → pesan/muat ulang, bukan transaksi
baru. Return dari detail mempertahankan konteks daftar selama route hidup.

**REP-01 · Pajak.** Buka **Laporan → Pajak** untuk periode, kelompok aturan,
pajak bruto, koreksi dan pajak tercatat bersih. Buka kelompok untuk
melihat dasar neto sebelum pembulatan, potongan kas, hasil setelah
pembulatan, biaya admin, DPP, bagian termasuk/tambahan dan detail per
kejadian. Baris retur membuka detail retur historis. CSV periode memuat
fakta bertanda. Data pra-fitur memakai status **Belum diketahui** dan
menyajikan neto yang tersedia dari fakta pencatatan.

**REP-01.** **Pengelolaan → Laporan → Pilih periode**, default **Bulan ini** dalam zona toko.
Pilih periode/custom date dan pelanggan → ringkasan omzet bersih, pembayaran
checkout/pelunasan, refund, HPP, laba, nilai/expiry dan hitungan yang tersedia.
**Ringkasan pembayaran dan biaya** menampilkan penerimaan per metode,
estimasi MDR, dana neto terestimasi bila cakupan lengkap, refund per metode
aktual dan koreksi. **Laba kotor barang setelah estimasi biaya transaksi**
mengurangi laba kotor barang dengan estimasi MDR masuk. Pendapatan admin
dan biaya penyedia refund disajikan terpisah. Pada **Riwayat pembayaran**, ketuk
pengembalian untuk melihat metode aktual, sumber asal dan status biaya.
Pemilik dapat memilih **Catat atau koreksi biaya**, mengisi alasan beserta
status/nominal biaya, lalu mengonfirmasi dengan PIN baru.
HPP yang belum lengkap dapat menampilkan **Laba kotor parsial** beserta
**HPP diketahui …%**. Ketuk untuk melihat penjualan dengan HPP diketahui,
penjualan dengan HPP belum diketahui dan HPP yang diketahui. Ketika seluruh
HPP belum diketahui tampil **Laba belum diketahui**. Rentang kosong memakai
**Belum ada transaksi**. Grafik harian/mingguan/bulanan dan tabel memakai
snapshot yang sama. Titik menandai batang parsial, × menandai laba belum
diketahui, dan ruang kosong menandai periode tanpa transaksi.
**Laba & modal** menampilkan hasil per barang, kategori atau supplier.
Pilih kelompok, periode dan pencarian. Ketuk cakupan pada baris parsial
atau baris dengan laba belum diketahui untuk melihat rincian.
**Alat pemulihan & audit data → Cocokkan catatan** memeriksa kesesuaian.
**Koreksi transaksi** memakai dialog alasan dan izin. Harga produk terbaru
tidak digunakan untuk menghitung ulang laporan lama.

Pemilih rentang menyorot seluruh periode. Pilih tanggal awal dan akhir
dengan dua ketukan atau tahan lalu seret. Isian keyboard serta tombol
**Terapkan** dan **Batal** tetap tersedia.
[Tes pemilih rentang](../test/m57_date_range_picker_test.dart).

**REP-02.** Laporan → **Laporan stok dan supplier**: potensi, selisih, invoice supplier,
pembayaran, kredit, refund, penerimaan belum direkonsiliasi, retur tertunda.
Pilih bagian → grouping produk/kategori/supplier/toko bila berlaku, master,
status saldo, search dan tanggal → Muat ulang. Field yang tidak relevan tidak
dipakai untuk memperluas scope tanpa penjelasan. Ringkasan mencakup scope
keseluruhan, baris dimuat terbatas. Baris menautkan ke dokumen/detail terkait.
Sesi habis menyembunyikan laporan dan meminta PIN lagi; hasil async lama tidak
mengisi data di balik gate yang terkunci.

**REP-03.** **Laporan → Ekspor laporan** → format/opsi yang ditampilkan → buat berkas →
pilih tujuan/share Android atau **Unduh laporan CSV** di Web. Filter periode/zone/currency dibawa ke export,
termasuk seluruh hasil yang lolos filter. XLSX memakai Ringkasan dan tabel
sesuai jenis laporan dengan tanggal lokal, mata uang dan pengenal teks.
Ekspor reguler memuat tren laba dan lembar per barang, kategori, supplier.
Ekspor dari **Laba & modal** mengikuti kelompok dan pencarian pada layar.
Kolom total HPP/laba, subtotal diketahui, laba parsial, cakupan dan status
dapat dibaca tersendiri. Nilai laba total yang belum diketahui dibiarkan kosong.
Snapshot stok mencatat waktu pengambilan. Nama berkas mengikuti jenis,
tanggal dan filter efektif. Item penjualan memakai `quantity` dan
`base_unit` dari fakta penjualan. Label lama yang kosong memakai fallback
`pcs`. Snapshot persediaan barang terlacak memakai `stock_base_quantity`
dan `base_unit`, dengan `stock_pcs` dipertahankan untuk pembaca lama.
Contoh 2 dus × 24 + 1 botol tercatat 49 botol dasar. Untuk merekonsiliasi
saldo, gabungkan penerimaan, penjualan, penyesuaian, dan retur efektif
menurut satuan dasar. Barang tanpa pelacakan mempunyai status tersendiri.
Status setelah jeda membedakan penyiapan laporan dan penulisan serta
verifikasi file. Bila pembuatan belum selesai, aplikasi dapat menampilkan
jumlah baris yang telah disiapkan. [Penulis laporan](../lib/features/reports/application/report_export_service.dart).
Batal file picker tidak
menandai file telah disimpan. Akses berakhir/IO gagal → error/retry, tanpa
mutasi stok/uang. Tidak ada upload otomatis laporan ke pihak ketiga.

<a id="alur-printer"></a>

## 13. Printer, struk dan label: PRINT-01–03

**PRINT-01.** **Kasir → Printer Bluetooth / USB** (akses publik terbatas)
atau **Pengaturan toko → Struk & Printer → Printer Bluetooth dan USB**. Pilih Bluetooth/USB, minta izin saat tindakan, cari/perangkat
berpasangan → pilih → profil. Izin ditolak memberi petunjuk Android dan Coba
lagi; Bluetooth pairing sistem/USB grant dapat memerlukan interaksi sistem.
Printer tanpa serial stabil perlu dipilih kembali sesudah lepas/restart;
profil yang mirip tidak ditautkan otomatis. Pilih bahasa perintah ESC/POS,
TSPL/CPCL sesuai opsi/profil dan firmware nyata, ukuran kertas, lebar/offset,
ukuran font output, density/spacing/cut yang tersedia → Simpan → tes/kalibrasi.
Logo toko dipilih, ditinjau dan digunakan/disembunyikan lewat alur sendiri.
Mode firmware printer tidak diganti otomatis. Status transport terkirim bukan
bukti kertas tercetak; error tidak memengaruhi transaksi yang telah commit.

Ikon printer Kasir menampilkan tambah untuk penyiapan jika belum terdaftar,
titik merah jika printer terdaftar terputus, dan titik hijau jika tautan aktif
cocok dengan printer terpilih. Saat transport menghubungkan perangkat, ikon
memakai progres. Izin atau dukungan yang belum dapat memastikan status
ditampilkan dengan keterangan netral. Ketuk untuk membuka pengaturan printer
yang sama pada tab transport terkait. Bluetooth/USB yang terhubung hanya
selama pekerjaan cetak kembali terputus setelah pekerjaan selesai. Web
menjelaskan batas dukungan Android.

**PRINT-02.** Hasil/detail transaksi → preview struk → Cetak atau SALINAN →
tinjau hasil kertas/konfirmasi sesuai kebijakan. Retry dapat menghasilkan
duplikat fisik; UI meminta memeriksa kertas. Pengaturan kebijakan wajib struk
berlaku transaksi berikutnya, tidak membebaskan kewajiban lama. Jalur pengecualian
PAY-04 tersedia untuk satu transaksi. Preview/output terpisah dari ukuran font
UI dan tema; dark mode tidak mencetak kertas hitam.

**Isi struk** tersedia dari **Pengelolaan → Pengaturan toko →
Struk & Printer** untuk Pemilik di Android dan Web. Keempat pilihan alamat,
kode pos, nomor telepon toko dan catatan kaki aktif secara bawaan. Saat
alamat disembunyikan, pilihan kode pos ikut disembunyikan dan nilainya
tetap tersimpan. Kode pos terstruktur dapat dikeluarkan dari format struk.
Untuk alamat bebas lama, teks tetap utuh dan aplikasi menjelaskan batasnya.
**Pratinjau perubahan isi struk** langsung mengikuti pilihan yang belum
disimpan dengan profil dan logo yang berlaku. Pratinjau tidak membuat
penjualan atau mengirim pekerjaan ke printer. Penyimpanan hanya mengubah
snapshot untuk transaksi berikutnya. Cetak ulang memakai snapshot historis.

**PRINT-03.** Detail barang → **Label QR barang** → pilih format QR/barcode/teks, quantity,
profil/output yang didukung, ukuran/layout → preview/kalibrasi → cetak.
Untuk label bercelah, pilih TSPL atau raster ESC/POS sesuai dukungan
registrasi celah pada printer. Isi lebar dan tinggi bidang putih. Isi **Lebar area
cetak (mm)** bila printhead yang sudah diverifikasi lebih sempit dari
bidang putih. Preview menampilkan area cetak efektif. Lebar raster dan
offset tetap dibatasi, serta ukuran fisik label dan gap tetap dipakai
untuk pengaturan halaman printer.
Job besar diproses bertahap; hentikan/retry menurut status queue. Label
mengenali produk, tidak mengurangi stok atau menjual. Konfigurasi invalid,
printer tidak mendukung atau izin ditolak memberi error dan kembali ke editor.
Penerimaan fisik Iware MP-581RL untuk label bercelah ditunda oleh Pemilik.
Hasil renderer software dan kecocokan cetak yang masih perlu diperiksa
tercatat pada [serah terima printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md).

<a id="alur-backup"></a>

### Foto produk opsional pada Android · KAS-01–06, SRCH-01–02, INV-01–03, BACK-01–02

Pada V95, pemulihan data V94 membiarkan waktu pengelolaan lama kosong.
Pemulihan cadangan V95 mempertahankan waktu pengelolaan per SKU.
Dukungan foto berlaku sejak rilis M5.13.2 `0.5.17+93 / V94`. Pada saat
pembaruan, pengaturan akses rutin per peran dari V93 tetap tersimpan. Restore
arsip V93 resmi hanya membawa data bisnis dan kredensial, kemudian kebijakan
akses rutin dimulai ulang. Arsip V94 mengikuti opsi penyertaan foto yang
tercatat. Arsip eksperimen foto 93 ditolak dengan pesan skema tidak kompatibel.

Pemilik mengaktifkan foto di **Pengaturan toko → Katalog & Stok → Foto produk**.
Operator dengan akses inventaris dapat memilih satu JPEG/PNG atau mengambil
foto dari editor barang dan menekan Simpan. Foto yang sudah ada mengikuti
barang dan seluruh satuannya. Saat memakai kamera, foto diambil dari
pratinjau aktif. Jika tersedia, **Lampu kamera** menerangi pratinjau dan
pengambilan. Periksa hasilnya sebelum memilih **Gunakan foto** atau **Ambil
ulang**. Jika pemilih sistem mengunci sesi, masukkan kembali PIN SkyBee
dan pilih **Buka berkas terpilih** untuk meninjau foto baru. Membatalkan
pemilih mempertahankan foto sebelumnya. Foto varian yang baru dibuat melalui wizard
kelompok dapat ditambahkan dari editor barang setelah varian tersimpan. Rincian produk menampilkan pratinjau, sedangkan
keranjang, hasil pencarian, Favorit dan daftar Gudang menampilkan slot kecil.
Foto yang belum siap atau tidak tersedia memakai placeholder. Menghapus foto
di editor tidak menghapus barang; menonaktifkan pengaturan menyembunyikan foto.

Kontrol lokal dan Drive manual pada alur BACK-01 dan BACK-02 menyediakan
**Sertakan foto produk**. Opsi berlaku pada pembuatan cadangan manual dan
skema pemulihan lengkap. Nilai awal Mati.
[Laporan penerimaan](M5132_ACCEPTANCE.md).

## 14. Backup, restore, retensi dan reset: BACK-01–03, CFG-06

```mermaid
flowchart TD
  A[Backup toko konsisten] --> B[Arsip terenkripsi tervalidasi]
  B --> C[Ekspor lokal / upload Drive opsional]
  C --> D[Pilih arsip, berikan Kode-A/QR jika diminta]
  D --> E[Validasi manifest / kunci / bisnis / safety]
  E -->|Gagal| F[Data aktif tetap / pulihkan safety bila swap sudah dimulai]
  E -->|Lulus| P[Tinjau isi arsip dan identitas toko]
  P -->|Batal| F
  P -->|Konfirmasi penggantian| G[Autentikasi Pemilik dan ganti data aktif]
  G --> H[Kunci sesi / batalkan otoritas LAN lama / buka ulang layanan]
```

**BACK-01.** **Pengaturan toko → Data & Keamanan →
Backup & Google Drive** (Android). Gunakan
pemilih mode dan ringkasan cadangan lokal serta Drive. **Backup Aman**
menjadi bawaan dan memakai kode pemulihan yang dapat digunakan di perangkat
lain. **Backup Sederhana** dapat dipulihkan tanpa kode setelah pemasangan
ulang atau pindah perangkat. Pada **Beralih ke Backup Sederhana?**, baca
risiko akses bagi siapa pun yang memperoleh file, centang persetujuan, lalu
konfirmasi. **Batal** mempertahankan pilihan sebelumnya. Pengguna Sederhana
V1 mendapat pemberitahuan untuk meninjau dan membuat backup baru. Pilihan
berlaku untuk arsip baru, termasuk ekspor, jadwal, dan Drive.
Mode pembuatan yang aktif tampil pada kartu pertama dengan nama dan ikon.
Saat Sederhana aktif, hanya bilah atas dan kartu mode memakai rona merah
lembut sesuai tema. Kartu menampilkan **Pemulihan tanpa kode. Jaga
kerahasiaan file cadangan Anda.** Mode Aman memakai tampilan normal dan
ikon perisai. Memilih atau memulihkan arsip masuk tidak mengubah indikator
ini. Backup berikutnya berjalan dengan pilihan tersimpan tanpa dialog
pengakuan tambahan.
Jika getaran diizinkan, satu pulsa ringan terasa saat membuka menu dengan
Sederhana aktif atau setelah berhasil beralih ke Sederhana. Perangkat
Android yang mendukung kontrol amplitudo memberi pulsa 72 ms. Membuka
arsip, memulihkan toko dan membuat backup rutin tidak memberi pulsa ini.
Aksi tersedia di **Cadangan Lokal & Pemulihan**, **Google Drive**, dan
**Kode Pemulihan Backup**. Arsip lokal dan Pemeliharaan ruang mulai terlipat.
Buka **Cadangan Lokal & Pemulihan → Buat backup lokal sekarang** →
pilih arsip tervalidasi → **Ekspor berkas**. Dialog nama dapat diedit;
ekstensi `.kasirbackup` dikelola aplikasi. Pemilih dokumen Android menentukan
direktori dan mekanisme tabrakan nama (penyedia penyimpanan dapat memberi
sufiks; aplikasi tidak memakai nama untuk memilih/menimpa arsip internal).
Saran nama portabel `backup-skybee-kasir-YYYY-MM-DD_HH-mm-ss.kasirbackup`
memakai waktu pembuatan arsip dalam zona toko pada manifest. Jika zona tidak
tersedia atau tidak dapat dibaca, gunakan UTC. Web memakai dasar nama sama
dengan ekstensi `.skybee-web` dan unduhan dikelola browser. Nama kerja SkyBee
tidak mengubah ID, autentikasi atau portabilitas arsip. Cadangan dengan nama
UUID lama tetap kompatibel bila format dan kunci sah. Format Web/Android dipulihkan pada edisinya masing-masing. Backup memuat
DB/logo/lampiran yang didukung dalam arsip terenkripsi. Preferensi
tampilan perangkat bersifat lokal. Backup workspace membawa definisi
satuan, konfigurasi harga, saldo, penerimaan dan snapshot penjualan.
Pemulihan memvalidasi keterkaitan satuan, konversi dan alokasi historis.
Arsip lama yang kompatibel mengikuti migrasi saat dipulihkan. Arsip Aman
V67 ke V68 dan kedua mode arsip V68 sudah diuji di Android.
[Bukti backup dan migrasi](M511_FINAL_REPORT.md). Kode pemulihan
ditinjau/konfirmasi dan disimpan terpisah. Reveal/copy/print/lembar pemulihan
memerlukan autentikasi yang ditentukan dan peringatan rahasia; printer tidak
dijamin menyimpan data secara privat. Batal share/export bukan bukti salinan
eksternal sudah ada.

<a id="jadwal-backup"></a>

#### Jadwal Drive dan siklus aplikasi (BACK-01)

1. Pemilik membuka **Kasir → Kelola → Pengelolaan → Pengaturan toko →
   Data & Keamanan → Backup & Google Drive → Google Drive**.
   Tekan **Pilih atau ganti akun Google**, tinjau akun tujuan, lalu **Gunakan
   akun ini**. Persetujuan **Backup Drive otomatis** berlaku pada akun tujuan
   yang disimpan. Penggantian akun, pemutusan koneksi atau pencabutan
   persetujuan memengaruhi penjadwalan yang berizin.
2. Tekan **Jadwal backup otomatis**. Pilih jam pada dialog **Waktu harian
   menurut zona waktu toko** dan pilih **Batas penundaan** 1, 2 atau 3 jam.
   Jadwal bawaan 21.00 dengan batas tiga jam dari target awal. Back atau
   pilihan kosong sebelum kedua dialog selesai mempertahankan jadwal lama.
   Mode arsip dan pengaturan jadwal tetap dalam sesi Pemilik.
3. Saat jadwal jatuh tempo dan beranda Kasir atau Pengelolaan aman
   menampilkan overlay, **Backup otomatis terjadwal** dapat muncul sekali
   per kesempatan. Pemilik dan Kasir dapat memilih **Cadangkan sekarang**
   atau **Tunda 1 jam** tanpa PIN untuk jadwal yang sudah mendapat
   persetujuan. Tutup atau Back juga menunda dan menampilkan waktu tunda
   yang tersimpan. Jika waktu tersisa kurang dari sejam, tombol menjadi
   **Tunda hingga [waktu]**. Jadwal 21.00 dengan batas tiga jam yang ditunda
   pada 23.30 tetap berhenti ditunda pada 00.00.
4. Ketika deadline lewat, opsi tunda hilang, termasuk pada dialog yang
   masih terbuka. Jadwal lewat batas berjalan ketika aplikasi, izin,
   penyimpanan dan kondisi OS/jaringan mengizinkan. UI dan WorkManager
   memakai target, deadline, tunda, permintaan jalan dan status retry yang
   sama. Menutup aplikasi atau berganti peran tidak mengulang jatah tunda.
   Klaim lintas engine mencegah pekerjaan jadwal yang sama dijalankan ganda.

~~~mermaid
flowchart TD
  A[Target Drive dengan persetujuan Pemilik] --> B{Sebelum batas dan beranda aman}
  B -->|Ya| C[Dialog backup terjadwal]
  C -->|Tunda atau Back| D[Catat waktu tunda yang dibatasi]
  D --> A
  C -->|Cadangkan sekarang| E[Antre pada kesempatan aman]
  B -->|Batas lewat| E
  B -->|Beranda tidak aman| W[Tunggu kesempatan aman atau worker]
  W --> E
  E --> F[Checkout aktif selesai lalu lease snapshot]
  F --> G[Lepas lease dan lanjutkan checkout]
  F --> H[Verifikasi arsip dan unggah]
  H -->|Gagal sementara| J[Catat status dan jadwal retry]
  J --> E
~~~

Checkout aktif dapat menyelesaikan commit sebelum snapshot menerima lease.
Checkout yang datang selama snapshot menampilkan **Menunggu snapshot backup.
Transaksi akan dilanjutkan saat database tersedia.** Checkout dapat lanjut
setelah lease sumber dilepas, sementara arsip terenkripsi diperiksa atau
diunggah. UI menampilkan banner tahap pekerjaan dan status Drive, termasuk
**Kegagalan percobaan otomatis terakhir di perangkat ini** bila tersedia.
Mode arsip, autentikasi, pemeriksaan hasil dan status kegagalan tetap pada
jalur backup. Android mengendalikan waktu aktual WorkManager, terutama saat
Doze, force-stop, jaringan putus atau pembatasan OEM. Web memakai cadangan
workspace lokal sesuai [WEB-01](#alur-web).
[Prompt dan banner](../lib/features/backup/presentation/automatic_backup_status.dart),
[penjadwal](../lib/features/backup/application/backup_scheduler.dart),
[bukti M5.10.1](M5101_FINAL_REPORT.md).

Drive: hubungkan akun melalui pemilih resmi → tampilkan status → upload/list
arsip → retry/disconnect sesuai menu. Batal login, akun berubah, offline,
kuota/token ditolak atau upload terputus mempertahankan backup lokal/status
yang dapat ditinjau. Koneksi Drive bukan izin menggabungkan toko atau menerima
penjualan dari perangkat lain. Tidak ada sinkronisasi database aktif.
**Backup ke Drive sekarang** memakai akun tujuan tersimpan. Pemulihan dari
Drive saat penyiapan memilih sumber arsip tanpa menetapkan akun cadangan
otomatis toko.

**BACK-02.** Untuk toko aktif, gunakan **Pulihkan dari berkas** atau **Google Drive → Arsip Drive akun
tujuan → Pilih untuk pemulihan**. Jika arsip meminta kode, isi **Kode recovery
backup** atau **Pindai QR dengan kamera**, lalu **Validasi arsip**.
Sederhana V2 memakai **Validasi arsip** langsung. Sederhana V1 memerlukan
kunci pemasangan asal, termasuk saat file disimpan di Drive. Lanjut ke **Isi arsip dan
identitas toko**. Status autentikasi/validasi berarti pratinjau berhasil;
**Batal** di pratinjau mempertahankan dataset. **Pulihkan** membuka konfirmasi
penggantian penuh dan alur autentikasi yang berlaku. Format pemulihan Android
menerima frasa 24 kata dengan checksum serta HEX64 lama;
QR recovery memiliki namespace sendiri. Kata/format salah ditolak, bukan
menghasilkan kode baru. Arsip/key/schema/business invalid ditolak sebelum aktivasi;
salinan pengaman memakai Kode-A atau kunci privat pemasangan tujuan sebelum
data aktif diganti. Mode cadangan tujuan tetap menjadi pilihan Pemilik.
Setelah dialog sistem
yang memerlukan masuk lagi, PIN diminta kembali; jangan menganggap system
picker mempertahankan sesi tanpa batas. Restore sukses mengganti generasi DB,
services/cursor/draft in-memory lama tidak dipakai. Otoritas/pairing LAN lama
tidak boleh menjadi writer terhadap generasi baru. Preferensi tampilan lokal
tetap di perangkat; zona toko baru dievaluasi ulang.
Sebelum penyiapan, pilih berkas atau versi Drive, lalu **Tinjau pemulihan**.
Toko kosong diperiksa lagi sebelum aktivasi. Web meminta frasa sandi setelah
pemilihan dan memakai pratinjau staging sebelum konfirmasi. Lihat [SETUP-02](#alur-startup).

**BACK-03. Retensi.** Backup → Bersihkan cadangan lama → pilih kebijakan lokal/
Drive dan minimum cadangan valid terbaru → Tinjau kebijakan dan jumlah → Simpan.
Pratinjau menunjukkan identitas toko/origin/akun, diperiksa/layak/dilindungi.
Simpan kebijakan belum menghapus: pembersihan berlangsung setelah backup baru
berhasil tervalidasi, maksimal 30 per siklus. Safety, arsip keep, arsip sedang
upload/restore, format historis serta bukti/key belum terverifikasi dilindungi. Verifikasi gagal
menunda cleanup; tidak menghapus DB aktif atau transaksi. Drive retensi butuh
akun yang sesuai. Batal preview tidak mengaktifkan kebijakan.

**CFG-06. Reset toko.** Android: **Pengaturan toko → Zona bahaya → Hapus
seluruh data toko di perangkat ini** → pratinjau dampak,
backup/recovery yang dipersyaratkan, PIN baru-baru ini dan konfirmasi eksplisit.
Gunakan pratinjau untuk meninjau dampak dan pilih batal untuk mempertahankan
data. Aplikasi memeriksa cadangan pengaman dan otorisasi sebelum penghapusan.
Arsip produk dan pemulihan arsip tetap memiliki alur sendiri.

<a id="alur-pengaturan"></a>

## 15. Pengaturan dan tampilan: CFG-01–05, DISP-01–03

**CFG-01.** Pemilik → Pengaturan toko. Sembilan kelompok tampil dalam
urutan **Toko & Operasional**, **Kasir & Pembayaran**, **Pajak & Keuangan**, **Katalog, Stok & Fitur**,
**Harga & Promo**, **Pelanggan & Loyalitas**, **Struk & Printer**,
**Perangkat & Tampilan**, dan **Data & Keamanan**. Tentang SkyBee dan
Zona bahaya berada di luar kelompok. Identitas menyimpan nama, zona
waktu, alamat terstruktur, kontak dan wilayah telepon. Mata uang
mengikuti alasan penguncian yang berlaku. Logo toko berada pada
**Toko & Operasional** dan ucapan pada **Struk & Printer → Isi struk**.

Ikon Material bergaris pada sisi awal membedakan sembilan kelompok,
Tentang SkyBee dan Zona bahaya. Chevron di sisi akhir tetap menunjukkan
ekspansi atau navigasi.
Kotak **Cari pengaturan...** memuat hingga 12 hasil ID/EN pada layar yang
sama. Hasil membuka editor atau kontrol yang berlaku dan Back kembali
ke posisi hasil. Saat fokus dengan input kosong, tiga riwayat lokal
terbaru tersedia. Pilih entri untuk mengisi pencarian dan melihat hasil
yang sesuai. Hapus riwayat mengosongkan preferensi tersebut.
Koreksi Pengaturan toko memakai satu edit QWERTY per kueri pada token
ASCII 4–32 huruf. Untuk tiga huruf hanya pertukaran bersebelahan yang
tidak ambigu berlaku. Entri sensitif tetap memerlukan kecocokan persis.
Pencarian tidak membuka picker atau mengeksekusi tindakan sensitif.
[Hierarki lengkap](M5131_ACCEPTANCE.md#fase-a--hierarki-dan-sumber-konfigurasi).

Hasil pencarian jadwal backup pada Android membuka kontrol jadwal atau
panel sambungan Drive menurut kebijakan yang dimuat. Kegagalan pemuatan
menawarkan **Coba lagi**. Hasil **PIN pemilik** membuka konteks
penyiapan atau pengelolaan PIN aktif. Pencarian nominal/tarif admin dan
durasi periode loyalitas membuka bidang yang tersedia atau pemilih jenis
dengan prasyarat. Istilah lebar, tinggi, jarak, dan offset label membuka
pemilih printer profil label. [Koreksi pascapenutupan](M5131_POST_CLOSURE_CORRECTION.md).

~~~mermaid
flowchart TD
  A[Pengelolaan] --> B[Pengaturan toko]
  B --> C[Sembilan kelompok, Tentang dan Zona bahaya]
  B --> D[Cari pengaturan]
  D --> E[Input kosong dan fokus: tiga riwayat lokal]
  D --> F[Input aktif: maksimal 12 hasil]
  C --> G[Editor dan kontrol resmi]
  F --> G
  G --> I[Kontrol yang tersedia atau prasyarat]
  I --> H[Kembali ke kelompok atau hasil sebelumnya]
~~~

**CFG-02.** Di **Katalog, Stok & Fitur → Fitur dan pelacakan stok**, tinjau mode
nonaktif/parsial/semua serta dampaknya sebelum menyimpan. Produk yang
konflik ditangani di Gudang. Opsi barang, barcode, kemasan/multisatuan,
biaya, kedaluwarsa dan garansi tersedia melalui **Fitur katalog**.
Pengaturan harga dan promo berada pada **Harga & Promo**. Peringatan
harga rendah menyimpan ambang nominal mata uang aktif. Pola kerja
berada di **Toko & Operasional** dan mengikuti SEC-01/05.

**CFG-02 · Loyalitas pelanggan.** Pemilik membuka **Pelanggan & Loyalitas →
Loyalitas pelanggan**. Atur ambang perolehan, nilai tukar, batas, expiry dan
izin penukaran bersama promo. **Tingkatan loyalitas otomatis** memakai belanja
bersih, transaksi lunas atau hari kunjungan, dengan periode serta masa tenggang.
Pemilik meninjau simulasi sebelum menyimpan. Kedua kemampuan berawal nonaktif
pada semua preset. Preset mempertahankan keputusan opt-in dan konfigurasi toko.

<a id="alur-profil"></a>

**CFG-03 · Manajemen Pajak.** Buka **Pajak & Keuangan → Manajemen Pajak**,
atau cari Pajak, PPN, PBJT, inklusif atau eksklusif. Saat pajak nonaktif,
buka **Konfigurasi pajak** untuk mengatur status, aturan, default barang,
mode dan biaya admin. Semua preset mulai OFF dan reset profil menjaga
pengaturan pajak. Aturan dan mode mewaris sendiri dari SKU, kelompok
pajak SKU, kategori dan default toko. Pada klasifikasi pilih **Tidak
diubah**, **Ikuti induk** atau nilai eksplisit untuk masing-masing field.
Tanggal jadwal mengikuti kalender zona toko. Pratinjau menunjukkan
contoh sebelum/sesudah dan jumlah terdampak per batas. Konfirmasi
menerapkan revisi. Form barang menampilkan asal aturan dan mode ketika
pajak aktif. Kasir membaca ringkasan di keranjang dan Bayar.
**Laporan → Pajak** membuka rincian neto, pembulatan, DPP dan pajak tercatat.
Struk dan detail retur memakai fakta transaksi asal.

<a id="alur-keuangan-usaha"></a>

### FIN-01–08 · Keuangan usaha

Sejak M5.16.1, **Laporan Keuangan Usaha → Ringkasan → Tutup periode**
menyimpan hasil dan cakupan untuk periode yang telah berakhir. Ringkasan
menawarkan basis **Laporan saat tutup periode** dan **Laporan terkini**.
Ekspor mencatat basis yang dipilih. Konfirmasi baru menyimpan sumber dan
cakupan yang disetujui Pemilik. Snapshot V83 mengikuti kontrak historis.
Di **Piutang, Kewajiban & Settlement**,
Pemilik dapat membuka **Setoran pajak tercatat** untuk pembayaran sebagian
atau penuh atas komponen pajak penjualan yang memiliki bukti jurnal dan
untuk pembalikan yang didukung bukti. Pilih **Setoran pajak kolektif →
Identitas dan cakupan pajak → Pilih periode penjualan → Tinjau nominal yang
memenuhi syarat** untuk satu pembayaran bank, dompet, atau cadangan.
Alokasi dimulai dari sumber tertua. Tanggal efektif diperiksa terhadap
kronologi sumber. Riwayat kolektif membuka alokasi dan pembalikan utuh.
Setoran laci kas mengikuti alur individu. Retur sah dapat menyisakan lebih
setor yang masih menunggu bukti pemulihan.

**Pemasukan & Pengeluaran** menyertakan pengurang beban terkait ketika
akun, kategori dan jenis beban yang sama dipilih. Nominal mencerminkan
tanggal pencatatan reklasifikasi. Biaya penyedia yang belum terkonfirmasi
ditampilkan sebagai belum diketahui atau parsial sesuai cakupan filter.

- **FIN-01.** Buka **Pengelolaan → Keuangan** untuk saldo tersedia
  tercatat, dana menunggu pencairan, mutasi dan cakupan saldo.
  **Riwayat keuangan** berpaginasi dan membuka nominal per akun,
  referensi sumber dan dokumen yang tersedia untuk Pemilik.
- **FIN-02.** Buka **Akun keuangan** untuk menambah nama dan jenis akun.
  Beberapa akun sejenis diperbolehkan. **Saldo awal** menampilkan
  persediaan, piutang, utang dan posisi lain yang dapat dibuktikan.
  Kosong berarti belum diketahui dan 0 berarti saldo nol terkonfirmasi.
  **Konfirmasi dan mulai pencatatan** memakai verifikasi Pemilik dan
  cutoff zona toko. Penjualan dan barang masuk tetap bisa berjalan
  sebelum Pemilik mengaktifkan pencatatan. Sesudah aktivasi, akun baru
  meminta nol terkonfirmasi, nominal, atau belum diketahui. Akun lama
  yang belum memiliki mutasi bisa dikonfirmasi lewat editor akun.
- **FIN-03.** Buka **Pemetaan metode pembayaran** untuk memilih tujuan
  pencatatan berikutnya. Gerakan tunai masuk ke akun laci bila
  sumber transaksi menyatakan laci. Bukti fisik tetap terpisah. QRIS dan kartu yang ditunda masuk ke akun
  menunggu pencairan jika dipetakan. Perubahan pemetaan menjaga
  tujuan historis. Pengarsipan memakai verifikasi Pemilik dan
  memerlukan pelepasan pemetaan serta penyelesaian saldo yang diketahui.

- **FIN-04.** Pada ringkasan aktif, pilih **Pemasukan lainnya**, **Pengeluaran
  usaha** atau **Transfer antar akun**. **Transaksi keuangan lainnya** memuat
  modal, pengambilan pribadi, aset dan pokok pinjaman sesuai pengaturan.
  Masukkan rekening, nominal, kategori bila tersedia, waktu zona toko dan
  catatan. Di laci terpetakan dengan tracking ON, gunakan sesi aktif dan
  pecahan yang sesuai. Tracking OFF tetap membukukan dana tanpa gerakan fisik.
- **FIN-05.** **Kategori transaksi** mengelola nama dan status kategori. Label
  lama tetap dapat dilihat. **Pengaturan keuangan** mengatur jenis dan izin
  pemasukan/pengeluaran kasir. Sederhana default OFF, Berkembang aktif selain
  kelompok khusus, Lanjutan dan Custom mengaktifkan semua jenis. Aktivasi
  finance tetap eksplisit. Reset preset tidak membuat jurnal baru.
- **FIN-06.** **Riwayat keuangan** menampilkan peristiwa manual bersama sumber
  otomatis. Filter tanggal toko, jenis, akun, kategori, sumber, peran dan
  status mempersempit halaman. Filter status dan peran pencatat memakai
  transaksi manual. Dokumen asal tetap menentukan transaksi otomatis. Buka
  detail untuk pembalik atau pengganti tercatat. Pratinjau edit memperhitungkan
  reversal asli dan efek pengganti pada setiap akun terkait. Pada transaksi
  laci, Pemilik dapat memakai **Koreksi keterangan transaksi laci** dengan
  alasan dan autentikasi ulang. Riwayat menampilkan revisi kategori atau
  catatan dan fakta asli. Perubahan nominal, waktu, akun, pecahan dan sesi
  fisik tetap dibatasi.
- **FIN-07.** Bagian **Sisa saldo akun arsip** memisahkan kondisi historis dari
  dana aktif. Saldo parsial tetap terlihat sebagai mutasi. Pemilik dapat
  mencatat transfer yang sungguh terjadi dan belum tercatat dengan saldo
  diketahui, rekening pilihan, nominal dan verifikasi ulang.
- **FIN-08.** Untuk kasir yang diberi izin, **Kasir → Lainnya** membuka form
  pemasukan dan/atau pengeluaran dengan satu akun laci terpetakan.
  **Pemulihan transaksi keuangan** tersedia dari form dan ringkasan Pemilik.
  Hasil tersimpan dapat diakui, sedangkan pengiriman yang belum tercatat dapat
  dicoba lagi memakai identitas yang sama atau dibuang. Saldo,
  akun lain, konfigurasi, dan riwayat usaha tetap di jalur Pemilik.
- **FIN-09.** **Pencairan dana** membuka akun penyedia, sisa penerimaan, riwayat
  dan pemulihan pencairan. Pilih penerimaan yang benar, isi pokok yang selesai,
  dana yang benar-benar masuk, biaya aktual yang berdokumen, serta bukti.
  Pencairan Rp993.000 dengan MDR Rp7.000 menyelesaikan pokok Rp1.000.000.
  Bila hanya Rp990.000 yang diterima, Rp3.000 tetap belum cair.
  Filter rentang sampai 366 hari, lalu pilih hingga 250 kaki yang memenuhi
  syarat lintas halaman. Layar merangkum rentang, cakupan, dan penerimaan
  yang dilewati. Konfirmasi pokok, dana masuk, biaya, potongan, selisih dan akun penerima aktual,
  termasuk bila akun default sudah diarsipkan, dan tinjau posting yang
  diduga mencatat pergerakan sama. Koreksi posting tersebut melalui detail
  sumber sebelum menyimpan pencairan. Pencairan tetap dapat menyelesaikan
  kewajiban yang sudah tercatat jika opsi pencairan nonaktif.
  **Selisih masih terbuka** di Keuangan dan Rekonsiliasi membuka pencairan.
  Riwayat penyedia memperlihatkan rekening penerima aktual. Bruto historis
  yang belum didukung dapat diklasifikasikan dari detail tanpa posting tambahan.
  Pada V79, pemilihan rentang menampung sampai 320 sumber. Pencairan yang
  melampaui batas jumlah atau ukuran pengiriman tetap belum tercatat.
  Rincian alokasi menampilkan nomor nota atau jenis sumber, cara bayar,
  tanggal dan sisa pokok. Potongan refund terbukti boleh diisi sebagian.
  Dari **Biaya yang sudah tercatat**, filter posisi biaya, buka riwayat
  kredit penyedia, dan koreksi penggunaan kredit mulai dari dependensi terbaru.
- **FIN-10.** **Rekonsiliasi** membuka akun dan riwayat pengamatan. Pemilik
  memakai tanggal serta waktu lokal yang sama untuk saldo tercatat dan saldo
  yang diamati. **Bukti mutasi eksternal** menautkan bukti lokal ke posting
  yang sudah ada. Pencocokan, pembukaan ulang dan observasi tidak memindahkan dana.
  Saat pencocokan nonaktif, bukti baru harus terikat pada selisih pengamatan
  yang tercatat, memakai cutoff yang sama dan mengikuti arah serta sisa selisih.
- **FIN-11.** **Pemulihan transaksi keuangan → Selesaikan pengiriman kasir yang
  terhambat** meminta verifikasi ulang Pemilik dan alasan. Pengiriman belum
  diposting ditutup tanpa gerakan dana. Hasil yang sudah diposting hanya diakui.
- **FIN-12.** **Pengaturan pencairan dan rekonsiliasi** memakai akun dana belum
  cair untuk identitas penyedia serta rekening atau dompet tujuan. Pemetaan
  metode pembayaran tetap ada di **Tujuan metode pembayaran**. Histori V76
  memakai mapping epoch saat posting. Lihat [status kandidat](M5152_ACCEPTANCE.md).

<a id="laporan-keuangan-usaha"></a>

**FIN-13–17 · Laporan Keuangan Usaha.** Pemilik membuka **Pengelolaan →
Laporan → Laporan Keuangan Usaha** atau **Keuangan → Buka Laporan Keuangan**.
Pilihan laporan mencakup Ringkasan, Laba Rugi, Arus Kas, Posisi Keuangan,
Pemasukan & Pengeluaran, serta Rincian Piutang, Kewajiban & Settlement.
Pilih Hari ini, Kemarin, Minggu ini, Bulan ini, Bulan lalu, Tahun ini atau
Rentang khusus. Posisi hanya memerlukan tanggal batas. Pemasukan &
Pengeluaran menyediakan filter akun, kategori, jenis dan status.

Ringkasan tersedia pada setiap profil. Berkembang, Operasional Lanjutan
dan Custom membuka rincian dan ekspor. Posisi Keuangan mulai aktif pada
Operasional Lanjutan dan Custom. **Pengaturan toko → Pajak & Keuangan →
Pengaturan Laporan Keuangan** menyediakan pilihan independen. Hasil
Pencarian Cepat untuk laba rugi, arus kas, posisi atau ekspor membuka
pengaturan yang sama. Aktivasi hanya dilakukan di Manajemen Keuangan Usaha.

Pilih angka yang mempunyai sumber untuk membaca kontribusinya dan buka
dokumen terkait. Laporan memberi tanggal awal cakupan, status biaya,
saldo diketahui dan pengamatan terpisah. Pemilik memilih ekspor PDF/CSV
secara eksplisit. Android memakai pemilih dokumen dan tindakan Simpan
laporan sesudah kembali. Web memakai unduhan lokal. [Kontrak data](M5153_ACCEPTANCE.md).

Pada Ringkasan, buka **Rincian dana tersedia** untuk melihat saldo laci,
cadangan, bank, dan dompet digital pada tanggal batas. Akun arsip
ditandai. Dana menunggu pencairan ditampilkan terpisah. Bila suatu saldo
belum diketahui, perubahan periode yang terdokumentasi tetap dapat dilihat.
Di **Pemasukan & Pengeluaran**, subtotal kategori membuka tepat kelompok
akun dan kategori historis yang dipilih.

<a id="investor-kemitraan"></a>

#### Investor & Kemitraan

**FIN24–28.** Dari **Pengelolaan → Keuangan → Investor & Kemitraan**,
Pemilik dapat membuka Ringkasan kemitraan, Daftar investor dan mitra,
Modal & kepemilikan, Pembagian keuntungan, Riwayat dan pembayaran serta
Laporan investor. **Pengaturan Investor & Kemitraan** tersedia melalui
Pencarian Cepat ID/EN. Operasional Lanjutan dan Custom menyediakan opsi
ini secara bawaan setelah aktivasi eksplisit Keuangan. Sederhana dan
Berkembang dapat memilih untuk mengaktifkannya.

Pemilik memilih peserta, mencatat setoran/pengembalian aktual atau
mengatribusikan modal yang sudah tercatat. Versi kepemilikan dan bagi hasil
ditentukan terpisah. Pada simulasi, pilih periode, dasar, jumlah disetujui,
jumlah ditahan, dan alokasi. Penetapan memerlukan autentikasi segar.
Pembayaran aktual dapat dilakukan bertahap hingga lunas. Profil arsip
tetap dapat menerima penyelesaian kewajiban yang tercatat.

Pada +72, sebelum mengarsipkan atau mengganti
peran, Pemilik mendapat konfirmasi khusus bila masih ada pembayaran atau
kesepakatan berlaku. Untuk hak historis, pilih periode dan versi yang
berlaku, tinjau alasan, peserta dan nominal, lalu konfirmasi hak tersebut
sebelum mengesahkan penetapan. Periode yang menyentuh hari lokal arsip
atau hilangnya kelayakan memerlukan peninjauan dasar dan kesepakatan.

Laporan individual memakai identitas dan fakta peserta yang dipilih.
Pemilik memilih ekspor PDF/CSV melalui izin laporan keuangan. Android
memakai pemilih dokumen dan konfirmasi simpan. [Kontrak dan bukti](M5155_ACCEPTANCE.md).
Filter **Semua status**, **Aktif**, atau **Arsip** mengatur
rincian menurut status peserta saat ini. Total dan grafik tetap mencakup
semua peserta pada cutoff. PDF dan CSV mencatat cakupan yang dipilih.
[Penerimaan penyempurnaan](M5155_REFINEMENT_ACCEPTANCE.md).

```mermaid
flowchart LR
  K[Keuangan aktif] --> I[Investor dan Kemitraan]
  I --> C[Modal dan kesepakatan]
  I --> S[Simulasi pembagian]
  S -->|Hak historis| R[Tinjau versi, periode dan hak]
  S -->|Pemilik mengesahkan| P[Penetapan kewajiban]
  R -->|Pemilik mengonfirmasi| P
  P -->|Pembayaran aktual| B[Bayar sebagian atau lunas]
  I --> L[Laporan dan ekspor berizin]
```

#### Analitik Keuangan Usaha

Pemilik membuka **Pengelolaan → Laporan → Analitik Keuangan Usaha**.
Pilih Hari ini, Kemarin, Minggu ini, Bulan ini, Bulan lalu, Tahun ini atau
Rentang khusus. Rentang pembanding ditampilkan bersama zona dan pilihan
tahun sebelumnya. Perbandingan periode berjalan memakai tanggal lokal
yang selesai. Batang tren memiliki nilai teks yang sama dan membuka laporan
sesuai periode titik yang dipilih.
Penjelasan batas cakupan dan sumber tersedia pada bagian yang dapat dibuka
setelah indikator utama.

Sederhana menampilkan ringkasan dan insight dasar. Profil Berkembang,
Operasional Lanjutan dan Custom membuka profitabilitas, pengeluaran,
arus kas, piutang, kewajiban dan pencairan. Operasional Lanjutan dan Custom
juga membuka target/batas biaya. Gunakan **Pengaturan Analitik Keuangan**
di Pajak & Keuangan atau Pencarian Cepat ID/EN untuk pilihan independen.
Aktivasi Keuangan tetap dilakukan dari menu Keuangan.

Pada Arus Kas dan Piutang, porsi Kasbon membagi kredit baru dengan total
checkout bruto termasuk pajak dan administrasi pada transaksi yang sama.
Penjualan barang neto, koleksi piutang lama dan saldo piutang tampil
terpisah. Retur tanpa alokasi kredit yang didukung, pembatalan dengan
penjualan asli di luar periode dan cakupan yang tidak sebanding menghasilkan
rasio tidak tersedia. Pada Pencairan, biaya langsung terkonfirmasi dibagi
dengan alokasi bruto yang mendukung payout yang sama. Konfirmasi nol ikut
dalam basis, biaya yang belum diketahui dikecualikan, dan layar serta ekspor
menunjukkan cakupannya.

Pada Pengeluaran, kategori dan akun menampilkan nilai kini, sebelumnya,
selisih bertanda dan persentase saat pembanding sebanding. Pengguna dapat
membuka rincian pada masing-masing periode. PDF dan CSV mencakup kelompok
yang hanya muncul pada salah satu periode. Ekspor Profitabilitas merangkum
seluruh periode dan mencatat pengelompokan, pencarian, peringkat serta
satuan dasar sebagai konteks tampilan.

Target dan batas mengikuti bulan serta mata uang yang ditampilkan. Pemilik
memasukkan atau menghapus nominal melalui autentikasi segar. Saldo dan
laba parsial membatasi informasi pencapaian. Proyeksi opsional hanya
memakai hari penuh bulan berjalan dengan cakupan yang didukung. Ekspor
ringkasan melalui PDF/CSV mengikuti izin laporan keuangan dan pemilih
dokumen Android atau unduhan Web. [Definisi dan penerimaan](M5154_ACCEPTANCE.md).

Pemilik juga membuka editor yang sama di **Pengaturan toko → Pajak &
Keuangan → Manajemen Keuangan Usaha**. Pencarian Android V77 memuat 165 ID
yang berlaku. V77 menambah empat tujuan pencarian,
yaitu pencairan, rekonsiliasi, pengaturan pencairan dan pemulihan transaksi.
Alias antara lain pencairan, pending funds, reconciliation, selisih, penyedia,
dan cashier recovery. Preset Sederhana membuka kontrol akun melalui
panel **Pengaturan akun dan pembayaran**. Preset lain menampilkan
kontrol. Pergantian atau reset preset mempertahankan konfigurasi dan
fakta. Akses kasir dan Gudang mengikuti izin operasi mereka. Host
mencatat jurnal penerimaan Gudang LAN tanpa mengirim data keuangan ke klien.

~~~mermaid
flowchart TD
  A[Pengelolaan Pemilik] --> B[Keuangan]
  A --> C[Pengaturan toko: Pajak dan Keuangan]
  C --> B
  B --> D[Akun dan pemetaan]
  B --> E[Pratinjau saldo awal]
  E --> F[Konfirmasi Pemilik dan cutoff]
  G[Sumber transaksi host] --> H[Jurnal dan saldo tercatat]
  F --> H
  B --> I[Riwayat dan dokumen sumber]
  H --> I
~~~

### Mode operasional: PROF-01–03

**PROF-01.** Saat penyiapan pilih **Operasional Sederhana**, **Operasional Berkembang**,
**Operasional Lanjutan**, atau **Custom**. Daftar juga tersedia
melalui **Pengaturan toko → Katalog, Stok & Fitur → Mode Operasional**.
**Bandingkan mode operasional** membuka PDF Bahasa Indonesia atau Inggris
dari paket aplikasi. Android memakai penampil PDF yang tersedia dan
menawarkan simpan lokal bila belum tersedia. Web mengunduh salinan dari
aplikasi yang sudah dimuat. PDF dan simulasi memakai bawaan pintasan layar utama
di bawah ini. Simulasi selalu menyediakan Kasbon dan Retur di **Lainnya**.
**Simulasi** menampilkan contoh Tambah barang, Kasir dan
Laporan sesuai proposal, dengan transaksi latihan tanpa mutasi. Back dari
simulasi mempertahankan proposal dan Batal dari tinjauan mempertahankan
profil tersimpan.

| Fitur, preferensi atau rekomendasi | Sederhana | Berkembang | Lanjutan | Custom |
| --- | --- | --- | --- | --- |
| Nama dan harga jual barang | Wajib | Wajib | Wajib | Wajib |
| Berat atau volume satu ukuran | Aktif | Aktif | Aktif | Aktif |
| Kategori barang, supplier, rak dan **Promo quantity eceran** | Nonaktif | Aktif | Aktif | Aktif |
| **Grosir bertingkat**, **Promo produk adaptif** dan **Jadwal promo** | Nonaktif | Aktif | Aktif | Aktif |
| **Kategori harga pelanggan**, **Harga khusus kategori**, **Promo minimum transaksi**, **Promo paket dan hadiah** | Nonaktif | Nonaktif | Aktif | Aktif |
| Field harga modal dan stok awal | Nonaktif | Opsional | Wajib sesuai mode stok | Wajib sesuai mode stok |
| Tampilan form barang | Ringkas | Ringkas | Lengkap | Lengkap |
| Grosir manual dan barcode | Nonaktif | Aktif | Aktif | Aktif |
| Kemasan pembelian dan **Multisatuan** per SKU | Nonaktif | Aktif | Aktif | Aktif |
| Kelompok Produk, Atribut Varian, Pendataan Banyak Ukuran | Nonaktif | Aktif | Aktif | Aktif |
| Pelacakan kedaluwarsa | Nonaktif | Nonaktif | Aktif | Aktif |
| Garansi | Nonaktif | Nonaktif | Nonaktif | Aktif |
| Sesi stok opname lanjutan | Nonaktif | Aktif | Aktif | Aktif |
| Tagihan dan retur supplier | Nonaktif | Nonaktif | Aktif | Aktif |
| Metode custom / estimasi MDR | Opsional, kontrol terpisah | Tersedia | Tersedia | Tersedia |
| Biaya admin | Nonaktif | Nonaktif | Nonaktif | Nonaktif |
| Audit kas terperinci tersedia | Nonaktif | Nonaktif | Nonaktif | Aktif |
| Barang Favorit | Tampil | Tampil | Tampil | Tampil |
| Pintasan Kasbon dan Retur Penjualan di layar utama Kasir | Sembunyi | Sembunyi | Sembunyi | Tampil |
| Kasbon dan Retur Penjualan di Lainnya | Tampil | Tampil | Tampil | Tampil |
| Identitas member baru | Nama unik; telepon opsional | Telepon valid/unik wajib | Telepon valid/unik wajib | Telepon valid/unik wajib (default) |
| Bawaan toko baru untuk QRIS, Kasbon semua, Hubungkan dengan member, Pencatatan kas | Tampil | Tampil | Tampil | Tampil |
| Wajib menghubungkan member | Nonaktif | Nonaktif | Nonaktif | Nonaktif |
| Rekomendasi awal pelacakan stok | Nonaktif | Parsial | Semua | Semua |
| Rekomendasi awal pembagian tugas | 1 orang | 1 orang | 3 atau lebih | 3 atau lebih |

Aktif berarti tersedia untuk alur terkait. Kontrol yang tampil masih
memerlukan data/izin operasional: QRIS memerlukan gambar dan pengakuan
pembayaran, saldo harus cukup untuk kas keluar, dan audit memerlukan
kebijakan/sesi yang berlaku. Kemampuan audit Custom tidak otomatis
menjadwalkan audit. Rekomendasi stok dan peran diterapkan sebagai nilai
awal penyiapan dan dapat diubah di alurnya; reset profil tidak menggantinya.
Target field wajib dinilai terhadap mode produk dan konfigurasi aktif.
Bagian **Harga adaptif** mencakup sakelar terpisah. Harga khusus
kategori bergantung pada kategori harga. Jadwal, paket dan promo minimum
bergantung pada promo produk. Sakelar **Multisatuan** mengendalikan kemampuan
kemasan. Pilihan beli/jual tetap ditetapkan pada setiap unit SKU. **Custom** mulai
dengan pilihan pada kolomnya dan dapat ditinjau sebelum penerapan.
[Default mode](../lib/features/settings/domain/store_profile.dart),
[flag harga](../lib/features/settings/presentation/store_profile_screen.dart).

**PROF-02.** Dari **Mode operasional**, ubah **Fitur dan pelacakan
stok**, preferensi dan **Identitas pelanggan Kasbon**. Shortcut khusus
identitas ada di **Pelanggan & Loyalitas → Identitas pelanggan Kasbon**.
**Tinjau perubahan** memaparkan perubahan dan dampak (jumlah barang,
kelompok, barang terlacak dengan modal belum diketahui, serta konflik
identitas). **Simpan** menerapkan pilihan secara atomik dengan audit.
Revisi profil, generasi DB, dampak dan kewajiban kas dibandingkan ulang;
proposal stale memerlukan **Muat ulang** dan tinjauan baru.

**PROF-03.** Status **Disesuaikan** mempertahankan asal preset saat
opsinya diubah. **Custom** adalah mode tersendiri; memilihnya
secara eksplisit berbeda dari menyesuaikan preset Sederhana/Berkembang/
Lanjutan. **Kembalikan ke bawaan mode** meninjau lalu mengembalikan
nilai bawaan asal dengan mempertahankan pilihan Barang Favorit dan checkout
yang tersimpan. Pilihan pintasan langsung disimpan saat upgrade dan restore.
Toko migrasi tanpa asal tampil sebagai
**Pengaturan toko sebelumnya**, tidak memiliki tombol reset asal, dan
mempertahankan aturan lama saat hanya pintasan checkout diubah. Memilih
preset baru secara eksplisit menetapkan asal baru. Penurunan profil
mempertahankan stok, snapshot, grup, member, hutang supplier, retur dan
sesi yang sudah berjalan. SKU dengan satuan tersimpan kembali ke alur
eceran ketika fitur dimatikan. Definisi satuan, harga khusus, tier dan
aturan yang disimpan tersedia kembali menurut kebijakan saat fitur
diaktifkan ulang. Draf berisi satuan lama dapat meminta tinjau ulang. Tindakan baru dapat dibatasi, tetapi kewajiban
lama tetap dapat ditinjau/diselesaikan sesuai izin. Mode stok, keamanan,
pola kerja, kebijakan kas dan preferensi perangkat berumur sendiri.

~~~mermaid
flowchart TD
  A[Pilih mode atau edit profil berjalan] --> S[Simulasi opsional]
  S --> A
  A --> C1[Perbandingan mode offline]
  C1 --> A
  A --> P[Tinjau perubahan dan dampak]
  R[Kembalikan ke bawaan mode bila ada asal] --> P
  P -->|Batal| A
  P -->|Simpan| G{Izin revisi generasi dan dampak sah}
  G -->|Ya| C[Komit profil dan audit]
  G -->|Berubah| A
~~~

Sumber [default preset](../lib/features/settings/domain/store_profile.dart),
[pintasan](../lib/features/settings/domain/store_ui_preferences.dart),
[preview dan commit](../lib/features/settings/application/store_profile_settings.dart),
[tes profil](../test/m582_store_profile_test.dart) dan
[penerimaan profil adaptif](M582_ADAPTIVE_PROFILE.md).

**CFG-03.** **Pengaturan toko → Kasir & Pembayaran → Metode pembayaran →
QRIS → Gambar QRIS** →
pilih gambar statis → preview → simpan/hapus sesuai menu.
Kasir tetap mengonfirmasi pembayaran manual. Tidak ada callback provider atau
saldo rekening yang dibaca. **Kasir & Pembayaran → Potongan pembulatan tunai**
mengatur aturan yang ditinjau di checkout. Dari **Bayar → Uang cepat →
Atur nominal**, kasir mengubah opsi nominal sesuai kondisi sesi checkout
yang berlaku. Pemilik dapat membuka daftar yang sama melalui **Kasir &
Pembayaran → Nominal uang cepat** dan menyimpan per mata uang dengan
otorisasi Pemilik. Opsi nominal berlaku pada input pembayaran berikutnya.

**CFG-04–05.** **Pengaturan toko → Katalog, Stok & Fitur → Peringatan
persediaan** mengatur hari peringatan dan menampilkan baris stok
rendah/kedaluwarsa. **Perangkat & Tampilan → Notifikasi & Pengingat**
mengatur sakelar bersama yang juga dipakai pengingat supplier (SUP-08). Izin Android yang ditolak atau jadwal yang tertunda tidak mengubah
stok atau jatuh tempo. **Tentang SkyBee** memuat identitas versi.
Pengaturan printer/struk, kas, backup, LAN, keamanan dan reset memiliki
konfirmasi masing-masing, tidak ikut tersimpan hanya karena menekan Simpan
identitas toko.

**DISP-01.** Buka Kasir → Menu → **Tampilan**, menu bahasa ID/EN → **Tampilan**
pada layar yang mendukungnya, atau ikon palet di Gudang LAN. Rute Pemilik
adalah **Pengelolaan → Pengaturan toko → Perangkat & Tampilan → Tampilan**.
Pencarian **Palet warna** membawa pengguna langsung ke pilihan palet.
Pintasan yang sama tetap publik dan tidak memberi akses ke pengaturan toko.

**Mode tampilan** menyediakan Terang, Gelap, Ikuti sistem (default) dan Otomatis berdasarkan waktu. Jadwal
awal terang 06.00 hingga sebelum 18.00, di luar itu gelap. Dua time picker dapat
melintasi tengah malam; waktu sama ditolak. Acuan zona toko ditampilkan.
Font Kecil/Sedang/Besar = 0,90/1,00/1,15 dikomposisi dengan TextScaler sistem,
termasuk pembesaran nonlinear. **Palet warna** menyediakan Emerald (default),
Ocean Blue, Royal Indigo, Golden Honey, dan Plum. Pratinjau memakai pilihan
draft dengan terang/gelap dan ukuran font yang berlaku. **Contoh tombol**
menunjukkan warna kontrol tanpa menerima aksi atau fokus tombol. **Simpan**
memvalidasi dan menulis preferensi perangkat; gagal tulis menampilkan error
dan dapat dicoba lagi. Kembali sebelum Simpan membuang draft.

Palet, mode, font dan jadwal bertahan restart dan restore toko pada perangkat yang sama,
tidak ikut backup toko atau dikirim ke host/klien. Jadwal mengevaluasi startup,
resume, perubahan pengaturan/zona dan pemeriksaan ringan setiap 20 detik saat
aktif; timer dihentikan di background/dispose. Font tidak dipotong untuk
menyembunyikan overflow. Perubahan tidak membuat keranjang, autentikasi, services
atau pairing baru; sesi dapat tetap terkunci karena kebijakan keluar Kelola/
timeout yang memang berlaku. Format printer/label/PDF/ekspor tetap terpisah.

**DISP-02. Tangkapan layar dan contoh dokumentasi.** Kasir, Kelola setelah
autentikasi, formulir biasa, dialog nonrahasia dan filter dapat ditangkap
pada Android tanpa pengaturan tambahan. PIN, kunci Kasir, penyiapan
keamanan, pemulihan PIN dan Backup Aman, pemindai pemulihan, undangan host,
serta QR kredensial memakai perlindungan jendela Android. Menutup dialog
tetap melindungi layar sensitif yang masih terbuka di bawahnya. Setelah
keluar dari cakupan sensitif, layar biasa bisa ditangkap kembali. Jika
aplikasi masuk latar belakang saat rahasia terlihat, proteksi jendela
dipertahankan untuk transisi dan snapshot tugas.

Web menyamarkan kolom rahasia dan menyembunyikan bagian sensitif ketika
halaman kehilangan status aktif. Tangkapan layar Web tetap dapat dibuat
melalui browser atau sistem operasi. Jangan gunakan kredensial asli untuk
dokumentasi. Pada build khusus dokumentasi debug `.skybee` yang mengaktifkan
`KASIR_SKYBEE_DOCUMENTATION_SAMPLES=true`, Kasir → **Tampilan** → **Contoh
layar rahasia sintetis** menyediakan PIN nonfungsional, 24 penanda DEMO dan QR
sintetis. Untuk alur lain gunakan mockup sintetis berlabel. Bukti tangkapan
pada perangkat dicatat pada [checkpoint E.1](M572.md#checkpoint-e1--privasi-regresi-dan-kinerja).

**DISP-03. Umpan balik dan Urungkan.** **Pengelolaan → Pengaturan toko →
Perangkat & Tampilan → Suara & Getaran**. **Suara operasional** dan
**Getaran** independen, keduanya aktif secara langsung pada pemasangan baru.
Nilai ditulis ke preferensi native atau penyimpanan browser lokal; reset
profil dan arsip toko tidak ikut membawa pilihan. Gagal simpan menampilkan
galat, dan dukungan suara/getar perangkat atau browser dapat terbatas.

| Operasi | Indikator dan tindakan |
| --- | --- |
| Tambah barang sah melalui ketuk, HID, kamera, Quick/Global/Scoped | Sekali umpan balik visual dan getaran singkat bila tersedia. Aplikasi tidak mengeluarkan suara sukses tambah barang. |
| Kode tidak dikenal atau penambahan ditolak | Alasan visual, bunyi galat dan getaran yang berbeda bila diaktifkan dan didukung. |
| Checkout berhasil | Hasil tersimpan dan umpan balik berbeda sesudah commit; pemulihan atau cetak ulang tidak mengulang transaksi. |
| Checkout tertunda atau hasil belum pasti | Setelah sekitar 400 ms, status Bayar menunjukkan aktivitas yang teramati. Periksa hasil penjualan sebelum menerima pembayaran lain. |
| Navigasi/ketikan biasa | Tidak memicu suara maupun getaran operasional. |

Audio/haptik dilepas asinkron setelah operasi berwenang. Kegagalan perangkat
tidak menunda atau membatalkan bisnis; umpan balik visual tetap tersedia.
Verifikasi logis mencakup pengaturan dan pengiriman event. Keterdengaran
suara dan intensitas haptik fisik belum diukur.

Model konfirmasi mempertahankan konfirmasi tindakan bisnis yang berisiko.
Sesudah hapus baris atau **Kosongkan**, snackbar **Urungkan** memulihkan
keadaan yang disimpan hanya dalam lima detik dan ketika draft/revisi masih
sama. Token berakhir ketika waktu habis, revisi berubah, draft diganti,
atau checkout selesai. Token usang tidak bisa menimpa perubahan baru.
Riwayat hanya menyimpan satu aksi yang dapat diurungkan. [Service umpan balik](../lib/features/settings/application/operational_feedback.dart),
[tes](../test/m571_operational_feedback_test.dart).

<a id="alur-lan"></a>

## 16. Host dan klien Gudang LAN: LAN-01–05

```mermaid
flowchart TD
  A[Pemilik host: pilih IP privat dan aktifkan] --> B[Undangan terbatas waktu]
  B --> C[Klien scan / TLS pinned / satu Gudang]
  C --> D[Katalog resmi + filter + stok bebas]
  D --> E[Simpan draft lokal klien]
  E --> F[Konfirmasi sekali dengan UUID dan payload tetap]
  F --> G{Hasil}
  G -->|Berhasil| H[Receipt host / stok diperbarui]
  G -->|Revisi berubah| I[Draft tetap / review data terbaru]
  I --> E
  G -->|Koneksi / respons hilang| J[Periksa status atau kirim ulang operasi sama]
  J --> G
```

**LAN-01.** Pemilik → Pengaturan toko → Perangkat & Tampilan → **Host LAN**. Gunakan IPv4 privat untuk
host melalui router, atau bentuk grup dengan **Aktifkan host Wi-Fi Direct**.
Untuk Wi-Fi Direct, klien memilih host, menyelesaikan persetujuan Android,
lalu memasangkan workspace dengan undangan SkyBee bila diperlukan.
Kasir tetap lokal di host; host satu-satunya DB berwenang. Foreground service
dan CPU lease mendukung host Android saat layar terkunci; notifikasi/status
menunjukkan service. Nonaktifkan menutup listener/lease, bukan menghapus
transaksi. IP berubah memerlukan endpoint resmi diperbarui, bukan menerima
sertifikat asing. Toko tidak wajib mengaktifkan LAN.

**LAN-02.** Host → Undangan Gudang → QR berumur pendek → klien scan dalam masa
berlaku. QR memuat otoritas yang sensitif; jangan dokumentasikan QR nyata.
TLS certificate pin, identitas toko/generasi dan role diperiksa. Undangan
expired, foreign host/cert, perangkat lain atau warehouse epoch dicabut
ditolak. Host → Cabut perangkat Gudang → umpan balik hasil; pairing lama tidak
dapat membaca/menulis lagi. Buat undangan baru untuk pairing ulang.

**LAN-03.** Kasir perangkat klien → **Koneksi LAN dengan Gudang → Gudang LAN →
Pindai undangan host**, atau workspace tersimpan saat startup. Pairing berhasil menampilkan
alamat/status/katalog stok bebas/harga resmi. Pada host yang mendukung
pencarian M5.8, ketik untuk melihat saran relevansi. Tekan **Cari barang**
atau **Enter** untuk memuat daftar katalog berurutan nama. Saat saran
sementara tertunda atau host lama dipakai, gunakan aksi **Cari barang**.
Filter memakai KAS-02 yang sama sebelum pagination di host. Endpoint master
memberi ID dan nama yang terotorisasi. Host lama yang belum mendukung filter diberi
petunjuk update dan tidak diam-diam mengabaikan filter aktif. Kueri teks, Global dan Scoped/facet yang didukung bergantung
versi host. Muat ulang
mempertahankan filter pada pairing yang sama; pairing/toko baru mengosongkan
filter lama. Klien tidak menampilkan uang/laporan/data pemilik host.

**LAN-04.** Pilih produk atau pindai kode → jumlah, satuan pembelian,
biaya dan expiry sesuai editor → simpan draf. Host dan klien
menegosiasikan `unitsVersion=1`. Host yang mendukung memberikan label,
faktor, ID dan revisi satuan yang berlaku. Klien dapat menggunakan
barcode satuan pembelian bila host mendukungnya. Draft menyimpan satuan
yang dipilih beserta faktor dan revisi. Host lama tetap melayani input
yang didukungnya. Draf yang memuat unit terkonfigurasi berhenti untuk
ditinjau jika host tidak menyatakan kemampuan yang sesuai. Draft durable di klien, stok host belum berubah. Konfirmasi
barang masuk → dialog tinjau semua baris → konfirmasi lagi. Klien menyimpan
UUID/payload operasi yang sama sebelum kirim. Host memeriksa izin, revisi,
mata uang/zona dan seluruh baris lalu mencatat receipt/jurnal operasi atomik.
Sukses menampilkan **Terkonfirmasi** dan referensi. Draft kosong dan
stok terbaru dibaca lagi. Hanya host yang memosting jumlah dasar setelah
memeriksa kelayakan unit, revisi dan faktor. Opname multisatuan dilakukan
di host. [Layanan klien](../lib/features/lan/application/lan_warehouse.dart),
[validasi host](../lib/features/lan/application/lan_host.dart).
Tidak ada supplier, tagihan/pembayaran atau lampiran foto pada alur LAN versi
ini. Kasir lokal host boleh menjual di sela penerimaan; data stale wajib review.

**LAN-05.** WAN boleh terputus selama jalur LAN router atau Wi-Fi Direct
berfungsi dan host berjalan. Saat host tak terjangkau, gunakan **Coba lagi**
atau **Muat ulang**. Jika hasil submit tidak pasti, **Periksa status atau kirim ulang**
menggunakan operasi yang sama, sehingga response loss tidak menerima dua kali.
Produk berubah → pesan muat ulang, draft dipertahankan, buka baris → review
data terbaru → simpan → konfirmasi. Host restart tidak otomatis mencabut pairing
yang valid; revoke/restore generasi baru memang menghalangi authority lama.
Edit alamat hanya alamat privat yang sah sambil tetap memeriksa certificate pin.
**Lepas pairing dan draft** membutuhkan konfirmasi dampak; jangan dipakai sebagai
retry biasa ketika operasi masih belum diketahui. Koneksi/resume tampilan tidak
membuat toko atau pairing baru.

<a id="alur-web"></a>

### Ruang kerja Web dan demo: WEB-01

Buka origin standar pada profil browser yang sama. Banner **SkyBee Kasir
Web · Ruang uji mandiri** menandai edisi. SQLite WASM menyimpan data aktif
di IndexedDB per origin dan profil. Web Locks memegang satu tab aktif untuk
workspace selama umur halaman; tutup tab yang memegang lock lalu coba lagi.
Loopback/HTTPS serta browser yang mendukung Web Locks dan Web Crypto diperlukan.
Startup gagal bila database yang sebelumnya dipilih hilang; pilih tindakan
pemulihan dengan arsip yang diketahui. Mode privat, pengosongan data situs
atau perpindahan origin dapat membuat data ruang lama tidak tersedia.

**Demo:** buka origin dengan `?demo=github` → **Unduh data demo dari GitHub**
→ buka fixture sintetis setelah pemeriksaan integritas. Impor fixture hanya
berlaku untuk namespace demo terpisah. Hapus parameter URL untuk kembali ke
ruang standar. Permintaan internet demo terjadi saat pengguna memilih unduhan;
aset inti build standar terlayani lokal.

**Cadangan Web:** **Pengaturan toko → Data & Keamanan →
Cadangan ruang uji web** → **Frasa sandi cadangan (minimal 12 karakter)** →
buat cadangan atau **Pulihkan cadangan web**. Pemulihan memilih berkas
hingga 32 MiB, meminta konfirmasi penggantian dan PIN Pemilik baru-baru
ini pada toko aktif, lalu memvalidasi di slot terpisah. Jalur sebelum
penyiapan tidak memakai PIN toko aktif. Arsip memakai PBKDF2-HMAC-SHA256
dan AES-256-GCM. IndexedDB aktif tidak terenkripsi dan PIN membatasi akses
UI, sehingga ruang uji ditujukan untuk data sintetis. Saat pemulihan berhasil,
pilihan database aktif berubah dan PIN di arsip berlaku setelah reload.
Pembatalan atau arsip/frasa salah tidak mengaktifkan dataset.
Preferensi perangkat tetap lokal. Harga adaptif, unit, produk, keranjang
dan transaksi menggunakan workspace dan layanan lokal. Berkas katalog
dapat dibaca dari pemilih browser. Struk digital teks/PDF dan laporan CSV
dapat diunduh sesuai rute masing-masing. Pencetakan Android, kamera native, biometrik Android,
Google Drive, host LAN dan Wi-Fi Direct tidak tersedia di Web.

Sumber [startup Web](../lib/web/start_web.dart),
[editor cadangan Web](../lib/web/workspace_backup_screen.dart) dan
[kontrak serta batas Web](M56_WEB.md).

<a id="interaksi-fitur"></a>

## 17. Kontrak cabang lintas layar dan dampak desain

| Pemicu atau dependensi | Efek presentasi | Pemeriksaan atau komit resmi |
| --- | --- | --- |
| Profil → fitur/field produk | Tab/shortcut, Ringkas/Lengkap, field opsional atau wajib | Izin inventaris, stock mode, aturan SKU, biaya dan revisi pada simpan |
| Multisatuan → pencarian, keranjang dan stok | Operasi beli/jual menentukan unit yang tampil. Baris keranjang memuat eceran dan kemasan. | Faktor dan revisi ditinjau ulang. Seluruh komponen memengaruhi satu saldo dasar per SKU. |
| Harga normal → promo dan komit | Keranjang menampilkan harga efektif, perubahan harga dan tawaran hadiah opsional | Snapshot menyimpan dasar, faktor, alokasi dan HPP. Retur dan struk mengikuti fakta tersebut. |
| Jadwal Drive → checkout | Dialog jadwal berizin dan banner fase snapshot pada Android | Checkout aktif dan snapshot terkoordinasi dengan lease. Checkout dapat lanjut saat lease sumber dilepas. |
| Member, kategori dan loyalitas | Satu draf untuk Kasir dan Bayar. Harga SKU serta jumlah poin diperbarui bila member diganti. | Quote, stok, harga/HPP, penukaran dan pembayaran diverifikasi sebelum commit. |
| Audit → pencatatan kas | Sakelar pintasan dikunci ketika audit efektif, masih terbuka atau terjadwal | Sesi/tanggal/mode, pecahan dan jurnal berdasarkan sesi efektif |
| Stok, expiry, arsip, reservasi → jual | Label ketersediaan dan peringkat hasil | Validasi stok bebas dan batch di service; checkout atomik/idempotent |
| Retur pelanggan → saldo dan fisik | Pilihan stok bebas/karantina serta refund tertunda | Retur menghitung uang dan poin dari alokasi jual semula. Poin yang kembali mengikuti expiry lot asal. |
| Retur supplier → reservasi/kredit | Alokasi fisik, status pengiriman dan klaim | Reservasi menahan stok bebas; penerimaan/otorisasi kredit dan pembayaran menjalankan ledger sendiri |
| Mode backup → portabilitas | Aman dengan Kode-A/QR, Sederhana V2 tanpa kode dengan persetujuan, pembacaan Sederhana V1 dengan kunci asal | Autentikasi arsip, validasi penuh, keputusan aktivasi dan generasi DB |
| Pola kerja → Kelola | Pemilik, akses Gudang lokal atau Kasir terkunci | Sesi/recovery dan capability membatasi tindakan; tidak menggunakan identitas klien LAN |
| Pairing LAN → Gudang remote | Katalog host, penanda offline, draft lokal | TLS, izin, generasi, stok/revisi dan UUID dijaga host |
| Preferensi perangkat → presentasi dan umpan balik | Bahasa, tema/font, suara/getaran sesuai pilihan dan perangkat | Data lokal, tidak menentukan eligibility, pembayaran atau komit |

Semua daftar besar memiliki keadaan loading, empty, error dan pagination yang
harus dibedakan. Empty filter menyediakan cara kembali ke scope yang lebih
luas lewat aksi pengguna, bukan silent fallback. Tombol sibuk dinonaktifkan
sementara; sukses hanya sesudah service mengembalikan hasil commit. Snackbar
status bukan pengganti referensi dokumen. Form dirty memakai dialog tetap
edit/buang; akses yang dicabut menyembunyikan field dan tidak membiarkan dialog
lama melakukan commit. Back/Cancel sebelum commit tidak memindahkan uang atau
stok, kecuali draft/reservasi yang memang telah disimpan dan diberi status.
Writer memvalidasi ulang revisi/dependensi di dalam transaksi.

Tema terang/gelap memakai color scheme; error, disabled, focus, chip aktif dan
chart harus tetap terlihat. Layar padat dapat bergulir vertikal/horizontal,
angka uang panjang mempertahankan digit dan dapat digulir tanpa mengecilkan
skala sistem. Input quantity/uang/PIN memiliki tujuan fokus berbeda. Screenshot
tidak membuktikan urutan fokus TalkBack atau input keyboard OEM; pemeriksaan
perangkat tetap perlu dinyatakan terpisah. Periksa keterbacaan dan fokus tanpa mengubah skala sistem pengguna.

<a id="inventaris-source"></a>

## 18. Inventaris source dan audit keterjangkauan

Inventaris tekstual dapat direproduksi dengan `python tools/audit_ui_flows.py
--write-inventory build/filter-display/ui-inventory.json`. Pemindai mencatat
source yang mengandung Scaffold, dialog/sheet/picker/menu atau Navigator,
termasuk kelas privat dan lokasi pemanggilan. Itu alat bantu cakupan, bukan
parser Dart lengkap atau bukti semua kombinasi bisa dibuka pada perangkat.
Tabel pemetaan di bawah diisi dari source aktual. Semua file hasil scan harus
muncul pada tabel; review manual menghubungkannya ke alur, bukan sekadar
menganggap nama file sudah membuktikan jalur runtime.

Rujukan operasional harga berada pada [INV-08](#harga-adaptif-m510),
[Member](#alur-member) dan [Checkout](#alur-bayar). Rujukan konfigurasi satuan
berada pada [INV-03](#alur-gudang), [INV-GRP-01–06](#alur-kelompok) dan
[KAS-05](#alur-kasir). Daftar berikut menunjukkan lokasi UI dari tiap rute.

<!-- UI_SOURCE_MAP_START -->
| Source aktual | Alur/ID | Rute, surface atau komponen |
| --- | --- | --- |
| [`lib/app/appearance_scope.dart`](../lib/app/appearance_scope.dart) | [BOOT-01](#alur-startup) | Komponen/helper induk: `AppearanceScope` |
| [`lib/app/kasir_app.dart`](../lib/app/kasir_app.dart) | [BOOT-01](#alur-startup) | `KasirApp`, `_KasirAppContent`, `_InstallationMode`, `_ManagementApp` |
| [`lib/core/presentation/bottom_action_bar.dart`](../lib/core/presentation/bottom_action_bar.dart) | [PAY-01](#alur-bayar) / [INV-03](#alur-gudang) | Komponen/helper induk: `BottomActionBar`, `BottomActionMessage` |
| [`lib/core/presentation/contact_output_link.dart`](../lib/core/presentation/contact_output_link.dart) | [SEC-04](#alur-keamanan) | Komponen/helper induk: `ContactOutputLink` |
| [`lib/core/presentation/form_exit_guard.dart`](../lib/core/presentation/form_exit_guard.dart) | [SEC-04](#alur-keamanan) | Komponen/helper induk: `FormExitGuard` |
| [`lib/core/presentation/native_feature_notice.dart`](../lib/core/presentation/native_feature_notice.dart) | [WEB-01](#alur-web) | Komponen/helper induk: `NativeFeatureNotice` |
| [`lib/core/presentation/screen_privacy.dart`](../lib/core/presentation/screen_privacy.dart) | [SEC-04](#alur-keamanan) | Komponen/helper induk: `ScreenPrivacy`, `SensitiveInputPrivacy` |
| [`ScreenPrivacyWindow.java`](../packages/kasir_platform/android/src/main/java/com/example/kasir_platform/ScreenPrivacyWindow.java) | [DISP-02](#alur-pengaturan) | Proteksi jendela Android, referensi cakupan sensitif dan snapshot tugas |
| [`lib/features/alerts/presentation/alerts_screen.dart`](../lib/features/alerts/presentation/alerts_screen.dart) | [CFG-04](#alur-pengaturan) | `AlertsScreen` |
| [`lib/features/employees/presentation/employee_directory_screen.dart`](../lib/features/employees/presentation/employee_directory_screen.dart) | [EMP-01](#alur-karyawan) | `EmployeeDirectoryScreen`, daftar, filter dan pagination |
| [`lib/features/employees/presentation/employee_form_screen.dart`](../lib/features/employees/presentation/employee_form_screen.dart) | [EMP-01](#alur-karyawan) | `EmployeeFormScreen`, tambah dan ubah |
| [`lib/features/employees/presentation/employee_detail_screen.dart`](../lib/features/employees/presentation/employee_detail_screen.dart) | [EMP-01](#alur-karyawan) | `EmployeeDetailScreen`, status, akun dan riwayat |
| [`lib/features/employees/presentation/employee_date_field.dart`](../lib/features/employees/presentation/employee_date_field.dart) | [EMP-01](#alur-karyawan) | `EmployeeDateField`, kalender dan input lokal |
| [`lib/features/attendance/presentation/attendance_management_screen.dart`](../lib/features/attendance/presentation/attendance_management_screen.dart) | [ATT-03–05](#alur-absensi) | Kehadiran harian, riwayat, editor Pemilik dan ekspor |
| [`lib/features/attendance/presentation/attendance_owner_forms.dart`](../lib/features/attendance/presentation/attendance_owner_forms.dart) | [ATT-04–05](#alur-absensi) | Daftar pengajuan, putusan administratif dan pencatatan manual |
| [`lib/features/attendance/presentation/attendance_plan_screens.dart`](../lib/features/attendance/presentation/attendance_plan_screens.dart) | [ATT-03](#alur-absensi) | Template, penugasan, salin minggu dan tukar shift |
| [`lib/features/attendance/presentation/attendance_quick_screen.dart`](../lib/features/attendance/presentation/attendance_quick_screen.dart) | [ATT-02](#alur-absensi) | Kartu/PIN, tindakan eksplisit dan konfirmasi setelah simpan |
| [`lib/features/attendance/presentation/attendance_settings_screen.dart`](../lib/features/attendance/presentation/attendance_settings_screen.dart) | [ATT-01](#alur-absensi) | Fitur, mode, kartu serta opsi sesi kasir |
| [`lib/features/payroll/presentation/payroll_screen.dart`](../lib/features/payroll/presentation/payroll_screen.dart) dan [`payroll_slip_screen.dart`](../lib/features/payroll/presentation/payroll_slip_screen.dart) | [PRL-01–04](#alur-penggajian) | Rute Pemilik untuk tarif, komponen, periode, kasbon, draf kolektif, revisi slip dan ekspor |
| [`payroll_finance_screen.dart`](../lib/features/payroll/presentation/payroll_finance_screen.dart), [`payroll_finance.dart`](../lib/features/payroll/application/payroll_finance.dart), [`employee_analytics.dart`](../lib/features/payroll/application/employee_analytics.dart) dan [`employee_analytics_details.dart`](../lib/features/payroll/application/employee_analytics_details.dart) | [PRL-05–07](#alur-penggajian) | Cutover, rekonsiliasi historis, biaya tenaga kerja, kehadiran, pembayaran, dan rincian laporan |
| [`lib/features/archive/presentation/archive_selection_screen.dart`](../lib/features/archive/presentation/archive_selection_screen.dart) | [INV-10](#alur-gudang) | `ArchiveSelectionButton`, `_ArchiveSelectionScreen`, `_PurgeReview` |
| [`lib/features/backup/presentation/backup_export_name_dialog.dart`](../lib/features/backup/presentation/backup_export_name_dialog.dart) | [BACK-01](#alur-backup) | `BackupExportNameDialog` |
| [`lib/features/backup/presentation/backup_retention_screen.dart`](../lib/features/backup/presentation/backup_retention_screen.dart) | [BACK-03](#alur-backup) | `BackupRetentionScreen`, `_RetentionForm` |
| [`lib/features/backup/presentation/backup_recovery_scan.dart`](../lib/features/backup/presentation/backup_recovery_scan.dart) | [BACK-02, SETUP-02](#alur-backup) | Pemindai QR pemulihan dan pemeriksaan izin sesuai rute |
| [`lib/features/backup/presentation/backup_settings_layout.dart`](../lib/features/backup/presentation/backup_settings_layout.dart) | [BACK-01–03](#alur-backup) | Komponen/helper induk: `_BackupActionPair` |
| [`lib/features/backup/presentation/backup_settings_screen.dart`](../lib/features/backup/presentation/backup_settings_screen.dart) | [BACK-01–03](#alur-backup) | `BackupSettingsScreen` |
| [`lib/features/barcode/presentation/barcode_scanner_screen.dart`](../lib/features/barcode/presentation/barcode_scanner_screen.dart) | [KAS-06](#alur-kasir) / [SEC-03](#alur-keamanan) / [ATT-02](#alur-absensi) | `BarcodeScannerScreen`, termasuk konfirmasi **Gunakan kode** pada absensi |
| [`lib/features/cash_drawer/presentation/cash_drawer_form_screen.dart`](../lib/features/cash_drawer/presentation/cash_drawer_form_screen.dart) | [CASH-01](#alur-kas) / [CASH-03](#alur-kas) | `CashDrawerFormScreen` |
| [`lib/features/cash_drawer/presentation/cash_drawer_history_screen.dart`](../lib/features/cash_drawer/presentation/cash_drawer_history_screen.dart) | [CASH-03–04](#alur-kas) | `CashPiecesSummary`, `_SessionTable`, `CashDrawerHistoryScreen`, `CashDrawerDetailScreen`, `_OwnerCloseScreen` |
| [`lib/features/cash_drawer/presentation/cash_drawer_policy_screen.dart`](../lib/features/cash_drawer/presentation/cash_drawer_policy_screen.dart) | [CASH-05](#alur-kas) | `CashDrawerPolicyScreen` |
| [`lib/features/cash_drawer/presentation/cash_drawer_screen.dart`](../lib/features/cash_drawer/presentation/cash_drawer_screen.dart) | [CASH-01–05](#alur-kas) | `CashDrawerScreen`, `_CashDrawerBody` |
| [`lib/features/cash_drawer/presentation/cash_payment_screen.dart`](../lib/features/cash_drawer/presentation/cash_payment_screen.dart) | [CASH-02](#alur-kas) / [PAY-01](#alur-bayar) / [SUP-03](#alur-supplier) | `CashPaymentScreen` |
| [`lib/features/cash_drawer/presentation/cash_pieces_screen.dart`](../lib/features/cash_drawer/presentation/cash_pieces_screen.dart) | [CASH-02](#alur-kas) | `CashPiecesScreen`, `_CashPiecesBody` |
| [`lib/features/cash_drawer/presentation/cash_sale_audit_screen.dart`](../lib/features/cash_drawer/presentation/cash_sale_audit_screen.dart) | [CASH-04](#alur-kas) | `CashSaleAuditScreen` |
| [`lib/features/cashier/presentation/cash_pad.dart`](../lib/features/cashier/presentation/cash_pad.dart) | [PAY-01](#alur-bayar) | `CashPad` |
| [`lib/features/cashier/presentation/cash_rounding_screen.dart`](../lib/features/cashier/presentation/cash_rounding_screen.dart) | [CFG-03](#alur-pengaturan) | `CashRoundingScreen` |
| [`lib/features/cashier/presentation/cashier_favorites_sheet.dart`](../lib/features/cashier/presentation/cashier_favorites_sheet.dart) | [KAS-03](#alur-kasir) | `CashierFavoritesBar` |
| [`lib/features/cashier/presentation/cashier_screen.dart`](../lib/features/cashier/presentation/cashier_screen.dart) | [KAS-01–06](#alur-kasir) / [SRCH-01–02](#alur-pencarian) / [PAY-03](#alur-bayar) / [DISP-03](#alur-pengaturan) | `CashierScreen`, `_CashierBody`, `_SearchPane`, `_RackInfo`, `_Basket`, `_QuantityDialog` |
| [`lib/features/cashier/presentation/cashier_unit_picker.dart`](../lib/features/cashier/presentation/cashier_unit_picker.dart) | [KAS-04–06](#alur-kasir) / [SRCH-01–02](#alur-pencarian) | Pilihan satuan dari hasil dan editor eceran/dus dalam satu baris keranjang |
| [`lib/features/cashier/presentation/checkout_member_form.dart`](../lib/features/cashier/presentation/checkout_member_form.dart) | [PAY-05](#alur-bayar) | `CheckoutMemberForm` |
| [`lib/features/loyalty/application/loyalty_service.dart`](../lib/features/loyalty/application/loyalty_service.dart) | [PAY-05 dan RET-01](#alur-bayar) | Kutipan, posting poin dan rekonsiliasi |
| [`lib/features/loyalty/presentation/loyalty_settings_screen.dart`](../lib/features/loyalty/presentation/loyalty_settings_screen.dart) | [CFG-02](#alur-pengaturan) | Editor dan simulasi program |
| [`lib/features/loyalty/presentation/member_loyalty_screen.dart`](../lib/features/loyalty/presentation/member_loyalty_screen.dart) | [MEM-02](#alur-member) | Mode kategori, saldo, riwayat dan adjustment |
| [`lib/features/cashier/presentation/checkout_screen.dart`](../lib/features/cashier/presentation/checkout_screen.dart) | [PAY-01–03](#alur-bayar) / [PAY-05](#alur-bayar) | `CheckoutScreen`, `_CheckoutForm`, `CheckoutPendingStatus`, `reviewCheckoutPrices` |
| [`lib/features/cashier/presentation/checkout_provider.dart`](../lib/features/cashier/presentation/checkout_provider.dart) | [PAY-01–03](#alur-bayar) / [PAY-05](#alur-bayar) | Editor pembayaran dan pemeriksaan hasil pada draf asal |
| [`lib/data/repositories/adaptive_product_query.dart`](../lib/data/repositories/adaptive_product_query.dart) | [SRCH-01–03](#alur-pencarian) | Penyaringan ID tanpa memotong hasil normal, shortlist dan tier koreksi QWERTY |
| [`lib/features/cashier/application/product_popularity_store.dart`](../lib/features/cashier/application/product_popularity_store.dart) | [KAS-03](#alur-kasir) / [SRCH-01–03](#alur-pencarian) | Statistik bersih jendela 30 hari, cache dan revisi ranking |
| [`lib/features/cashier/presentation/deep_cashier_search_screen.dart`](../lib/features/cashier/presentation/deep_cashier_search_screen.dart) | [SRCH-02–03](#alur-pencarian) | `DeepCashierSearchScreen` |
| [`lib/features/cashier/presentation/quick_cash_settings_screen.dart`](../lib/features/cashier/presentation/quick_cash_settings_screen.dart) | [CFG-03](#alur-pengaturan) | `QuickCashSettingsScreen` |
| [`lib/features/cashier/presentation/receipt_view.dart`](../lib/features/cashier/presentation/receipt_view.dart) | [PAY-03](#alur-bayar) | `ReceiptView` |
| [`lib/features/cashier/presentation/sale_refund_screen.dart`](../lib/features/cashier/presentation/sale_refund_screen.dart) | [RET-02](#alur-bayar) | `SaleRefundScreen` |
| [`lib/features/loyalty/presentation/cashier_redemption.dart`](../lib/features/loyalty/presentation/cashier_redemption.dart) | [PAY-01–02](#alur-bayar) | Penukaran poin pada komponen barang |
| [`lib/features/payments/presentation/payment_settings_screen.dart`](../lib/features/payments/presentation/payment_settings_screen.dart) | [CFG-03](#alur-pengaturan) | Detail metode, MDR dan Biaya admin |
| [`lib/features/payments/application/payment_store.dart`](../lib/features/payments/application/payment_store.dart) | [M5.13](M513_ACCEPTANCE.md) | Validasi aturan, audit Pemilik dan kejadian pembayaran |
| [`lib/features/cashier/presentation/sale_return_detail_screen.dart`](../lib/features/cashier/presentation/sale_return_detail_screen.dart) | [RET-01–02](#alur-bayar) / [REP-01](#alur-laporan) | `SaleReturnDetailScreen` |
| [`lib/features/cashier/presentation/sale_returns_screen.dart`](../lib/features/cashier/presentation/sale_returns_screen.dart) | [RET-01](#alur-bayar) | `SaleReturnsScreen` |
| [`lib/features/cashier_lock/presentation/cashier_lock_button.dart`](../lib/features/cashier_lock/presentation/cashier_lock_button.dart) | [SEC-05](#alur-keamanan) | Komponen/helper induk: `CashierLockButton` |
| [`lib/features/cashier_lock/presentation/cashier_lock_navigator.dart`](../lib/features/cashier_lock/presentation/cashier_lock_navigator.dart) | [SEC-05](#alur-keamanan) | Komponen/helper induk |
| [`lib/features/cashier_lock/presentation/cashier_lock_screen.dart`](../lib/features/cashier_lock/presentation/cashier_lock_screen.dart) | [SEC-05](#alur-keamanan) | `CashierLockScreen` |
| [`lib/features/cashier_lock/presentation/cashier_lock_settings_screen.dart`](../lib/features/cashier_lock/presentation/cashier_lock_settings_screen.dart) | [SEC-05](#alur-keamanan) | `CashierLockSettingsScreen` |
| [`lib/features/catalog/presentation/catalog_facet_picker.dart`](../lib/features/catalog/presentation/catalog_facet_picker.dart) | [SRCH-02–03](#alur-pencarian) | `CatalogFacetPicker` |
| [`lib/features/catalog/presentation/live_product_overlay.dart`](../lib/features/catalog/presentation/live_product_overlay.dart) | [SRCH-01](#alur-pencarian) | Komponen/helper induk: `LiveProductOverlay`, `ProductSearchSkeleton` |
| [`lib/features/catalog/presentation/product_selection_dialog.dart`](../lib/features/catalog/presentation/product_selection_dialog.dart) | [KAS-02](#alur-kasir) / [LAN-03](#alur-lan) | `ProductSelectionDialog`, `_MasterPicker` |
| [`lib/features/catalog/presentation/warehouse_catalog_picker.dart`](../lib/features/catalog/presentation/warehouse_catalog_picker.dart) | [SRCH-02–03](#alur-pencarian) / [LAN-03](#alur-lan) | Dialog/editor part dari route induk |
| [`lib/features/corrections/presentation/correction_dialog.dart`](../lib/features/corrections/presentation/correction_dialog.dart) | [HIST-02](#alur-laporan) / [REP-01](#alur-laporan) | `_CorrectionBody` |
| [`lib/features/catalog_transfer/presentation/catalog_transfer_screen.dart`](../lib/features/catalog_transfer/presentation/catalog_transfer_screen.dart) | [INV-11](#alur-gudang) | `CatalogTransferScreen` memegang pilihan pemilih Android, pemetaan, tinjauan halaman dan konfirmasi tulis. |
| [`lib/features/foundation/presentation/cashier_shell.dart`](../lib/features/foundation/presentation/cashier_shell.dart) | [BOOT-01](#alur-startup) (historis) | Shell fondasi historis; tidak dirutekan oleh startup aktif |
| [`lib/features/inventory/presentation/confirm_free_cost.dart`](../lib/features/inventory/presentation/confirm_free_cost.dart) | [REC-02](#alur-penerimaan) / [INV-03](#alur-gudang) | Komponen/helper induk |
| [`lib/features/inventory/presentation/expiry_date_field.dart`](../lib/features/inventory/presentation/expiry_date_field.dart) | [REC-02](#alur-penerimaan) | Komponen/helper induk: `ExpiryDateField` |
| [`lib/features/inventory/presentation/inventory_history_screen.dart`](../lib/features/inventory/presentation/inventory_history_screen.dart) | [INV-07](#alur-gudang) | `InventoryHistoryScreen` |
| [`lib/features/inventory/presentation/inventory_screen.dart`](../lib/features/inventory/presentation/inventory_screen.dart) | [INV-01–10](#alur-gudang) / [INV-GRP-01–06](#alur-kelompok) / [SRCH-01–03](#alur-pencarian) | `InventoryScreen`, `InventoryBrowseScreen`, `_Products` |
| [`lib/features/inventory/presentation/master_list.dart`](../lib/features/inventory/presentation/master_list.dart) | [INV-02](#alur-gudang) / [SUP-01](#alur-supplier) | `MasterList`, `_MasterBody` |
| [`lib/features/inventory/presentation/product_attributes_view.dart`](../lib/features/inventory/presentation/product_attributes_view.dart) | [INV-03–04](#alur-gudang) | Komponen/helper induk: `ProductAttributesView` |
| [`lib/features/inventory/presentation/product_detail_screen.dart`](../lib/features/inventory/presentation/product_detail_screen.dart) | [INV-04–06](#alur-gudang) | `ProductDetailScreen`, `_DetailBody` |
| [`lib/features/inventory/presentation/product_form.dart`](../lib/features/inventory/presentation/product_form.dart) | [INV-03](#alur-gudang) | `ProductForm` |
| [`lib/features/inventory/presentation/product_unit_editor.dart`](../lib/features/inventory/presentation/product_unit_editor.dart) | [INV-03](#alur-gudang) / [INV-GRP-01–06](#alur-kelompok) | `ProductUnitEditor` untuk label, faktor, barcode opsional, harga dan eligibility |
| [`lib/features/inventory/presentation/product_groups_screen.dart`](../lib/features/inventory/presentation/product_groups_screen.dart) | [INV-GRP-01–06](#alur-kelompok) | `ProductGroupsScreen`, `ProductGroupList`, `_GroupPriceEditor`, `_GroupEditor`, `_CandidateAxes`, `_GroupChoiceDialog` |
| [`lib/features/inventory/presentation/promotions_screen.dart`](../lib/features/inventory/presentation/promotions_screen.dart) | [INV-08](#alur-gudang) | `PromotionsScreen`, `_PromotionForm` |
| [`lib/features/inventory/presentation/purchase_history_screen.dart`](../lib/features/inventory/presentation/purchase_history_screen.dart) | [INV-07](#alur-gudang) | `PurchaseHistoryScreen`, `_PurchaseTile` |
| [`lib/features/inventory/presentation/receipt_drafts_screen.dart`](../lib/features/inventory/presentation/receipt_drafts_screen.dart) | [REC-01](#alur-penerimaan) / [REC-03](#alur-penerimaan) | `ReceiptDraftsScreen`, `ReceiptDraftScreen` |
| [`lib/features/inventory/presentation/receipt_line_editor.dart`](../lib/features/inventory/presentation/receipt_line_editor.dart) | [REC-02](#alur-penerimaan) | `ReceiptLineEditor` |
| [`lib/features/inventory/presentation/receipt_photo_capture_screen.dart`](../lib/features/inventory/presentation/receipt_photo_capture_screen.dart) | [REC-04](#alur-penerimaan) | `_ReceiptPhotoCaptureScreen` |
| [`lib/features/inventory/presentation/receipt_photo_screen.dart`](../lib/features/inventory/presentation/receipt_photo_screen.dart) | [REC-04](#alur-penerimaan) | `ReceiptPhotoScreen`, `_ReceiptPhotoViewer`, `_PhotoPreview` |
| [`lib/features/inventory/presentation/receipt_product_picker.dart`](../lib/features/inventory/presentation/receipt_product_picker.dart) | [REC-01](#alur-penerimaan) | `ReceiptProductPicker` |
| [`lib/features/inventory/presentation/relation_field.dart`](../lib/features/inventory/presentation/relation_field.dart) | [INV-02–03](#alur-gudang) / [REC-02](#alur-penerimaan) | Komponen/helper induk: `RelationField` |
| [`lib/features/inventory/presentation/shelves_screen.dart`](../lib/features/inventory/presentation/shelves_screen.dart) | [INV-02](#alur-gudang) | `ShelvesScreen` |
| [`lib/features/inventory/presentation/stock_input_fields.dart`](../lib/features/inventory/presentation/stock_input_fields.dart) | [INV-01–10](#alur-gudang) / [REC-01–05](#alur-penerimaan) | Pemilih basis dasar, kemasan dan satuan pembelian, input jumlah, serta pratinjau konversi |
| [`lib/features/inventory/presentation/stock_tracking_screen.dart`](../lib/features/inventory/presentation/stock_tracking_screen.dart) | [INV-06](#alur-gudang) | `StockTrackingScreen` |
| [`lib/features/inventory/presentation/stock_acquisition_editor.dart`](../lib/features/inventory/presentation/stock_acquisition_editor.dart) | [INV-03/05](#alur-gudang) / [REC-02](#alur-penerimaan) | Dialog `StockAcquisitionEditor` untuk tambah komponen, konversi dan biaya |
| [`lib/features/inventory/presentation/stocktake_editors.dart`](../lib/features/inventory/presentation/stocktake_editors.dart) | [INV-09](#alur-gudang) | `StocktakeCountEditor`, `StocktakeValueEditor` |
| [`lib/features/inventory/presentation/stocktake_screen.dart`](../lib/features/inventory/presentation/stocktake_screen.dart) | [INV-09](#alur-gudang) | `StocktakesScreen`, `StocktakeScreen`, `StocktakeLineScreen` |
| [`lib/features/inventory/presentation/valuation_reconciliation_screen.dart`](../lib/features/inventory/presentation/valuation_reconciliation_screen.dart) | [INV-06](#alur-gudang) | `ValuationReconciliationScreen` |
| [`lib/features/labels/presentation/product_label_screen.dart`](../lib/features/labels/presentation/product_label_screen.dart) | [PRINT-03](#alur-printer) | `ProductLabelScreen` |
| [`lib/features/lan/presentation/lan_host_screen.dart`](../lib/features/lan/presentation/lan_host_screen.dart) | [LAN-01–02](#alur-lan) | `LanHostScreen`, `_HostPanel`, `_InvitationScreen` |
| [`lib/features/lan/presentation/lan_warehouse_screen.dart`](../lib/features/lan/presentation/lan_warehouse_screen.dart) | [LAN-03–05](#alur-lan) | `LanWarehouseButton`, `LanWarehouseScreen`, `_AddressEditor`, `_LineEditor`, `_PairScanner` |
| [`lib/features/lan/presentation/wifi_direct_screen.dart`](../lib/features/lan/presentation/wifi_direct_screen.dart) | [LAN-01–03](#alur-lan) | `_WifiDirectScreen` |
| [`lib/features/management/presentation/fresh_authentication.dart`](../lib/features/management/presentation/fresh_authentication.dart) | [SEC-04](#alur-keamanan) | Komponen/helper induk |
| [`lib/features/management/presentation/local_owner_pin_screen.dart`](../lib/features/management/presentation/local_owner_pin_screen.dart) | [SEC-02](#alur-keamanan) / [SETUP-03](#alur-startup) | `LocalOwnerPinScreen` |
| [`lib/features/management/presentation/managed_text_field.dart`](../lib/features/management/presentation/managed_text_field.dart) | [SEC-01–05](#alur-keamanan) | Komponen/helper induk: `ManagedTextField` |
| [`lib/features/management/presentation/management_gate.dart`](../lib/features/management/presentation/management_gate.dart) | [SEC-04](#alur-keamanan) | Komponen/helper induk: `ManagementGate` |
| [`lib/features/management/presentation/management_navigation.dart`](../lib/features/management/presentation/management_navigation.dart) | [SEC-04](#alur-keamanan) | Komponen/helper induk |
| [`lib/features/finance/presentation/investor_screen.dart`](../lib/features/finance/presentation/investor_screen.dart) | [FIN24–28](#investor-kemitraan) | `InvestorScreen`, `InvestorSettingsScreen`, laporan dan grafik |
| [`lib/features/finance/presentation/investor_forms.dart`](../lib/features/finance/presentation/investor_forms.dart) | [FIN24–27](#investor-kemitraan) | Form peserta, modal, kesepakatan, keputusan dan pembayaran |
| [`lib/features/finance/application/investors.dart`](../lib/features/finance/application/investors.dart) dan [`investor_reports.dart`](../lib/features/finance/application/investor_reports.dart) | [FIN24–28](#investor-kemitraan) | Operasi berizin, jurnal kanonis dan enam cakupan laporan |
| [`lib/features/finance/application/investor_history.dart`](../lib/features/finance/application/investor_history.dart) dan [`investor_validation.dart`](../lib/features/finance/application/investor_validation.dart) | [FIN26.1 / FIN27.1](#investor-kemitraan) | Hak historis dan pencocokan alokasi saat restore |
| [`lib/features/management/presentation/management_role_picker.dart`](../lib/features/management/presentation/management_role_picker.dart) | [SEC-01](#alur-keamanan) | Komponen/helper induk |
| [`lib/features/management/presentation/management_screen.dart`](../lib/features/management/presentation/management_screen.dart) | [SEC-01](#alur-keamanan) / [SETUP-07](#alur-startup) | `ManagementScreen` |
| [`lib/features/management/presentation/operating_model_tour.dart`](../lib/features/management/presentation/operating_model_tour.dart) | [SETUP-07](#alur-startup) / [SEC-01](#alur-keamanan) | Komponen/helper induk: `OperatingModelCoachMark` |
| [`lib/features/management/presentation/pin_boxes.dart`](../lib/features/management/presentation/pin_boxes.dart) | [SEC-02](#alur-keamanan) / [DISP-02](#alur-pengaturan) | Komponen/helper induk: `PinBoxes` |
| [`lib/features/management/presentation/pin_screen.dart`](../lib/features/management/presentation/pin_screen.dart) | [SEC-02–03](#alur-keamanan) | `PinScreen` |
| [`lib/features/management/presentation/owner_pin_recovery.dart`](../lib/features/management/presentation/owner_pin_recovery.dart) | [SEC-03](#alur-keamanan) / [SETUP-03R](#alur-startup) | `OwnerPinRecovery` dan persetujuan ekspor |
| [`lib/features/management/presentation/protected_dialog.dart`](../lib/features/management/presentation/protected_dialog.dart) | [SEC-04](#alur-keamanan) | Komponen/helper induk: `ProtectedDialog` |
| [`lib/features/management/presentation/security_settings_screen.dart`](../lib/features/management/presentation/security_settings_screen.dart) | [SEC-04](#alur-keamanan) | `SecuritySettingsScreen`, `_SecuritySettingsBody` |
| [`lib/features/management/presentation/setup_checklist_card.dart`](../lib/features/management/presentation/setup_checklist_card.dart) | [SETUP-07](#alur-startup) | Komponen/helper induk: `SetupChecklistCard` |
| [`lib/features/management/presentation/task_pattern_screen.dart`](../lib/features/management/presentation/task_pattern_screen.dart) | [SEC-01](#alur-keamanan) / [SEC-05](#alur-keamanan) | `TaskPatternScreen` |
| [`lib/features/members/presentation/member_form.dart`](../lib/features/members/presentation/member_form.dart) | [MEM-01–02](#alur-member) | `MemberForm` |
| [`lib/features/members/presentation/member_history_screen.dart`](../lib/features/members/presentation/member_history_screen.dart) | [MEM-01–02](#alur-member) | `MemberHistoryScreen`, `_HistoryBody` |
| [`lib/features/members/presentation/members_screen.dart`](../lib/features/members/presentation/members_screen.dart) | [MEM-01–02](#alur-member) | `MembersScreen`, `_MembersList` |
| [`lib/features/onboarding/presentation/onboarding_restore_screen.dart`](../lib/features/onboarding/presentation/onboarding_restore_screen.dart) | [SETUP-02](#alur-startup) / [BACK-02](#alur-backup) | `OnboardingRestoreScreen` |
| [`lib/features/onboarding/presentation/onboarding_screen.dart`](../lib/features/onboarding/presentation/onboarding_screen.dart) | [SETUP-01–07](#alur-startup) / [SETUP-03R](#alur-startup) | `OnboardingScreen` |
| [`lib/features/settings/presentation/store_mode_comparison.dart`](../lib/features/settings/presentation/store_mode_comparison.dart) | [PROF-01](#alur-profil) / [SETUP-05](#alur-startup) | `StoreModeComparison` dan tautan website |
| [`lib/features/address/presentation/store_address_card.dart`](../lib/features/address/presentation/store_address_card.dart) | [SETUP-01](#alur-startup) / [CFG-01](#alur-pengaturan) | `StoreAddressCard` dan pilihan wilayah yang dapat dicari |
| [`lib/features/printer/presentation/printer_settings_screen.dart`](../lib/features/printer/presentation/printer_settings_screen.dart) | [PRINT-01–03](#alur-printer) / [PAY-04](#alur-bayar) | `PrinterSettingsScreen` |
| [`lib/features/inventory/application/inventory_service.dart`](../lib/features/inventory/application/inventory_service.dart) | [Penerimaan dan opname](#alur-penerimaan) / [Supplier](#alur-supplier) | Fasad komposisi, layanan draf dan posting kanonis |
| [`lib/features/catalog_transfer/application/catalog_import_service.dart`](../lib/features/catalog_transfer/application/catalog_import_service.dart) | [Gudang dan produk](#alur-gudang) | Preview berhalaman, pemeriksaan duplikat lintas halaman, commit kelompok, dan hitungan halaman berbasis bukti penyimpanan |
| [`lib/core/presentation/delayed_operation_status.dart`](../lib/core/presentation/delayed_operation_status.dart) | [Gudang](#alur-gudang) / [Penerimaan](#alur-penerimaan) / [Laporan](#alur-laporan) | Label operasi setelah jeda dengan pengumuman aksesibilitas dan pengurangan animasi |
| [`lib/features/printer/presentation/cashier_printer_button.dart`](../lib/features/printer/presentation/cashier_printer_button.dart) | [PRINT-01](#alur-printer) / [KAS-01](#alur-kasir) | Indikator registrasi, koneksi terpilih dan navigasi pengelolaan |
| [`lib/features/printer/presentation/receipt_exception_screen.dart`](../lib/features/printer/presentation/receipt_exception_screen.dart) | [PAY-04](#alur-bayar) | `ReceiptExceptionScreen` |
| [`lib/features/printer/presentation/digital_receipt_action.dart`](../lib/features/printer/presentation/digital_receipt_action.dart) | [PAY-06](#alur-bayar) / [HIST-02](#alur-laporan) | `DigitalReceiptAction` |
| [`lib/features/printer/presentation/receipt_policy_screen.dart`](../lib/features/printer/presentation/receipt_policy_screen.dart) | [PRINT-02](#alur-printer) | `ReceiptPolicyScreen` |
| [`lib/features/printer/presentation/receipt_content_screen.dart`](../lib/features/printer/presentation/receipt_content_screen.dart) | [PRINT-02](#alur-printer) | `ReceiptContentScreen` dan pratinjau perubahan |
| [`lib/features/printer/presentation/receipt_preview.dart`](../lib/features/printer/presentation/receipt_preview.dart) | [PRINT-02](#alur-printer) | Komponen/helper induk: `ReceiptPreview` |
| [`lib/features/printer/presentation/receipt_print_actions.dart`](../lib/features/printer/presentation/receipt_print_actions.dart) | [PRINT-02](#alur-printer) | Komponen/helper induk: `ReceiptPrintActions` |
| [`lib/features/receivables/presentation/receivables_screen.dart`](../lib/features/receivables/presentation/receivables_screen.dart) | [DEBT-01–02](#alur-member) | `ReceivablesScreen`, `_DebtList`, `_DebtAmount`, `_DebtDetail` |
| [`lib/features/reports/presentation/financial_filters.dart`](../lib/features/reports/presentation/financial_filters.dart) | [HIST-01](#alur-laporan) / [REP-01](#alur-laporan) | `_CustomerPicker` |
| [`lib/features/reports/presentation/grouped_profit_screen.dart`](../lib/features/reports/presentation/grouped_profit_screen.dart) | [REP-01](#alur-laporan) / [REP-03](#alur-laporan) | `GroupedProfitScreen` dan ekspor scope aktif |
| [`lib/features/reports/presentation/operational_reports_screen.dart`](../lib/features/reports/presentation/operational_reports_screen.dart) | [REP-02](#alur-laporan) | `OperationalReportsScreen` |
| [`lib/features/reports/presentation/report_date_range_picker.dart`](../lib/features/reports/presentation/report_date_range_picker.dart) | [REP-01](#alur-laporan) / [HIST-01](#alur-laporan) | `ReportDateRangePicker` |
| [`lib/features/reports/presentation/report_export_screen.dart`](../lib/features/reports/presentation/report_export_screen.dart) | [REP-03](#alur-laporan) | `ReportExportScreen`, fase penyiapan dan verifikasi tujuan, serta pengulangan sesudah pembatalan |
| [`lib/features/reports/presentation/report_master_picker.dart`](../lib/features/reports/presentation/report_master_picker.dart) | [REP-02](#alur-laporan) | `ReportMasterPicker` |
| [`lib/features/reports/presentation/report_profit_section.dart`](../lib/features/reports/presentation/report_profit_section.dart) | [REP-01](#alur-laporan) | `ReportProfitSection`, `_ProfitTable` |
| [`lib/features/reports/presentation/report_profit_value.dart`](../lib/features/reports/presentation/report_profit_value.dart) | [REP-01](#alur-laporan) | `ReportProfitValue` dan rincian cakupan HPP |
| [`lib/features/reports/presentation/refund_fee_screen.dart`](../lib/features/reports/presentation/refund_fee_screen.dart) | [REP-01](#alur-laporan) | `RefundFeeScreen` |
| [`lib/features/reports/presentation/reports_screen.dart`](../lib/features/reports/presentation/reports_screen.dart) | [REP-01–03](#alur-laporan) | `ReportsScreen`, `_ReportsBody`, `_PeriodHero`, `_MetricGrid` |
| [`lib/features/sale_history/presentation/sale_detail_screen.dart`](../lib/features/sale_history/presentation/sale_detail_screen.dart) | [HIST-01–02](#alur-laporan) | `SaleDetailScreen`, `_DetailBody` |
| [`lib/features/sale_history/presentation/sale_history_screen.dart`](../lib/features/sale_history/presentation/sale_history_screen.dart) | [HIST-01–02](#alur-laporan) | `SaleHistoryScreen`, `_HistoryBody` |
| [`lib/features/settings/presentation/appearance_screen.dart`](../lib/features/settings/presentation/appearance_screen.dart) | [DISP-01](#alur-pengaturan) | `AppearanceButton`, `AppearanceScreen` |
| [`lib/features/settings/presentation/currency_selector.dart`](../lib/features/settings/presentation/currency_selector.dart) | [CFG-01–05](#alur-pengaturan) | Komponen/helper induk: `CurrencySelector` |
| [`lib/features/settings/presentation/documentation_samples_screen.dart`](../lib/features/settings/presentation/documentation_samples_screen.dart) | [DISP-02](#alur-pengaturan) | `DocumentationSamplesScreen` |
| [`lib/features/settings/presentation/feature_settings_screen.dart`](../lib/features/settings/presentation/feature_settings_screen.dart) | [CFG-02](#alur-pengaturan) | `FeatureSettingsScreen` |
| [`lib/features/settings/presentation/language_button.dart`](../lib/features/settings/presentation/language_button.dart) | [CFG-01](#alur-pengaturan) / [DISP-01](#alur-pengaturan) | Komponen/helper induk: `LanguageButton`, `_LanguageMenu` |
| [`lib/features/settings/presentation/low_price_settings_screen.dart`](../lib/features/settings/presentation/low_price_settings_screen.dart) | [CFG-02](#alur-pengaturan) | `LowPriceSettingsScreen` |
| [`lib/features/settings/presentation/operational_feedback_screen.dart`](../lib/features/settings/presentation/operational_feedback_screen.dart) | [DISP-03](#alur-pengaturan) | `OperationalFeedbackScreen` |
| [`lib/features/settings/presentation/qris_settings_screen.dart`](../lib/features/settings/presentation/qris_settings_screen.dart) | [CFG-03](#alur-pengaturan) | `QrisSettingsScreen` |
| [`lib/features/settings/application/settings_search_index.dart`](../lib/features/settings/application/settings_search_index.dart) | [CFG-01](#alur-pengaturan) | Indeks bilingual, akses per entri dan batas satu koreksi |
| [`lib/features/settings/presentation/settings_quick_search.dart`](../lib/features/settings/presentation/settings_quick_search.dart) | [CFG-01](#alur-pengaturan) | Pencarian Cepat dan riwayat |
| [`lib/features/settings/presentation/settings_language_screen.dart`](../lib/features/settings/presentation/settings_language_screen.dart) | [CFG-01](#alur-pengaturan) | Akses Bahasa aplikasi |
| [`lib/features/settings/presentation/settings_focus.dart`](../lib/features/settings/presentation/settings_focus.dart) | [CFG-01](#alur-pengaturan) | Anchor editor hasil pencarian |
| [`lib/features/printer/presentation/store_logo_screen.dart`](../lib/features/printer/presentation/store_logo_screen.dart) | [CFG-01](#alur-pengaturan) | Logo toko |
| [`lib/features/settings/presentation/settings_screen.dart`](../lib/features/settings/presentation/settings_screen.dart) | [CFG-01–06](#alur-pengaturan) / [PROF-01–03](#alur-profil) / [DISP-03](#alur-pengaturan) | `SettingsScreen`, `_SettingsForm` |
| [`lib/features/settings/presentation/setup_hint.dart`](../lib/features/settings/presentation/setup_hint.dart) | [SETUP-07](#alur-startup) | Komponen/helper induk: `SetupHintCard` |
| [`lib/features/settings/presentation/store_profile_screen.dart`](../lib/features/settings/presentation/store_profile_screen.dart) | [PROF-01–03](#alur-profil) / [MEM-01](#alur-member) | `StoreProfileOptions`, `StoreProfileScreen` |
| [`lib/features/settings/presentation/store_profile_simulation.dart`](../lib/features/settings/presentation/store_profile_simulation.dart) | [PROF-01](#alur-profil) / [SETUP-05](#alur-startup) | `StoreProfileSimulation` |
| [`lib/features/settings/presentation/store_ui_preferences_screen.dart`](../lib/features/settings/presentation/store_ui_preferences_screen.dart) | [PROF-02](#alur-profil) / [PAY-01](#alur-bayar) / [PAY-05](#alur-bayar) | `StoreUiPreferencesScreen` |
| [`lib/features/store_reset/presentation/store_reset_screen.dart`](../lib/features/store_reset/presentation/store_reset_screen.dart) | [CFG-06](#alur-pengaturan) | `StoreResetScreen` |
| [`lib/features/suppliers/presentation/supplier_billing_screen.dart`](../lib/features/suppliers/presentation/supplier_billing_screen.dart) | [REC-05](#alur-penerimaan) / [SUP-02](#alur-supplier) | `SupplierBillingScreen` |
| [`lib/features/suppliers/presentation/supplier_credit_approval_screen.dart`](../lib/features/suppliers/presentation/supplier_credit_approval_screen.dart) | [SUP-06](#alur-supplier) | `SupplierCreditApprovalScreen` |
| [`lib/features/suppliers/presentation/supplier_credit_money_screen.dart`](../lib/features/suppliers/presentation/supplier_credit_money_screen.dart) | [SUP-07](#alur-supplier) | `SupplierCreditMoneyScreen` |
| [`lib/features/suppliers/presentation/supplier_credits_screen.dart`](../lib/features/suppliers/presentation/supplier_credits_screen.dart) | [SUP-06–07](#alur-supplier) | `SupplierCreditsScreen`, `SupplierCreditInvoicePicker`, `SupplierCreditScreen` |
| [`lib/features/suppliers/presentation/supplier_finance_forms.dart`](../lib/features/suppliers/presentation/supplier_finance_forms.dart) | [SUP-02–07](#alur-supplier) | Komponen/helper induk |
| [`lib/features/suppliers/presentation/supplier_invoice_screen.dart`](../lib/features/suppliers/presentation/supplier_invoice_screen.dart) | [SUP-02–03](#alur-supplier) | `SupplierInvoiceScreen` |
| [`lib/features/suppliers/presentation/supplier_invoices_screen.dart`](../lib/features/suppliers/presentation/supplier_invoices_screen.dart) | [SUP-02](#alur-supplier) | `SupplierInvoicesScreen` |
| [`lib/features/suppliers/presentation/supplier_payment_screen.dart`](../lib/features/suppliers/presentation/supplier_payment_screen.dart) | [SUP-03](#alur-supplier) | `SupplierPaymentScreen` |
| [`lib/features/suppliers/presentation/supplier_preparation_forms.dart`](../lib/features/suppliers/presentation/supplier_preparation_forms.dart) | [SUP-05](#alur-supplier) | `_PreparationSourcePicker`, `_PreparationDispatchScreen`, `_PreparationTextScreen` |
| [`lib/features/suppliers/presentation/supplier_preparation_screen.dart`](../lib/features/suppliers/presentation/supplier_preparation_screen.dart) | [SUP-05](#alur-supplier) | `SupplierPreparationScreen` |
| [`lib/features/suppliers/presentation/supplier_return_screen.dart`](../lib/features/suppliers/presentation/supplier_return_screen.dart) | [SUP-04](#alur-supplier) | `SupplierReturnScreen` |
| [`lib/features/suppliers/presentation/supplier_returns_screen.dart`](../lib/features/suppliers/presentation/supplier_returns_screen.dart) | [SUP-04–05](#alur-supplier) | `SupplierReturnsScreen` |
| [`lib/features/suppliers/presentation/supplier_schedules_screen.dart`](../lib/features/suppliers/presentation/supplier_schedules_screen.dart) | [SUP-08](#alur-supplier) | `SupplierSchedulesScreen`, `SupplierVisitScreen`, `SupplierDueRemindersScreen` |
| [`lib/features/suppliers/presentation/supplier_terms_screen.dart`](../lib/features/suppliers/presentation/supplier_terms_screen.dart) | [SUP-01](#alur-supplier) | `SupplierTermsScreen` |
| [`lib/web/github_demo_fixture.dart`](../lib/web/github_demo_fixture.dart) | [WEB-01](#alur-web) | Loader fixture demo atas tindakan pengguna; tanpa route sendiri |
| [`lib/web/start_web.dart`](../lib/web/start_web.dart) | [BOOT-01](#alur-startup) / [WEB-01](#alur-web) | Entrypoint browser dan `_WebWorkspace` |
| [`lib/web/workspace_backup.dart`](../lib/web/workspace_backup.dart) | [BACK-01–02](#alur-backup) / [WEB-01](#alur-web) | Service arsip dan pemilihan dataset; tanpa route sendiri |
| [`lib/web/workspace_backup_screen.dart`](../lib/web/workspace_backup_screen.dart) | [BACK-01–02](#alur-backup) / [WEB-01](#alur-web) | Layar pengaturan atau sebelum penyiapan: `WorkspaceBackupScreen` |
| [`lib/web/workspace_lock.dart`](../lib/web/workspace_lock.dart) | [BOOT-01](#alur-startup) / [WEB-01](#alur-web) | Helper lock antartab; tanpa route sendiri |
| [`lib/features/pricing/presentation/adaptive_promotions_screen.dart`](../lib/features/pricing/presentation/adaptive_promotions_screen.dart) | [INV-08](#harga-adaptif-m510) | `AdaptivePromotionsScreen`, editor, simulasi |
| [`lib/features/pricing/presentation/pricing_categories_screen.dart`](../lib/features/pricing/presentation/pricing_categories_screen.dart) | [MEM-01](#alur-member) | `PricingCategoriesScreen`, `MemberPricingCategory` |
| [`lib/features/pricing/presentation/pricing_controls.dart`](../lib/features/pricing/presentation/pricing_controls.dart) | [INV-04/08](#harga-adaptif-m510) | `WholesaleTierScreen`, pemilih barang/kategori untuk aturan |
| [`lib/features/cashier/presentation/cashier_member_picker.dart`](../lib/features/cashier/presentation/cashier_member_picker.dart) | [KAS-05](#alur-kasir) / [PAY-05](#alur-bayar) | `pickCashierMember` |

| [`lib/features/tax/presentation/tax_settings_screen.dart`](../lib/features/tax/presentation/tax_settings_screen.dart) | [CFG-03](#alur-pengaturan) / [INV-03](#alur-gudang) | Editor Pemilik, aturan, pratinjau, kelompok, barang dan riwayat |
| [`lib/features/tax/presentation/tax_report_screen.dart`](../lib/features/tax/presentation/tax_report_screen.dart) | [REP-01](#alur-laporan) | Ringkasan pajak, periode, detail dan tujuan ekspor |
| [`lib/features/tax/presentation/tax_summary_view.dart`](../lib/features/tax/presentation/tax_summary_view.dart) | [KAS-05](#alur-kasir) / [PAY-01](#alur-bayar) | Ringkasan dan detail pajak keranjang |
<!-- UI_SOURCE_MAP_END -->

Inventaris menghubungkan setiap file ke alur pemiliknya. Kelas privat, sheet,
picker, editor inline dan overlay autentikasi dibuka melalui induknya.

`AutomaticBackupPrompt`, `AutomaticBackupBanner` dan
`BackupStartupNotice` dalam
[`automatic_backup_status.dart`](../lib/features/backup/presentation/automatic_backup_status.dart)
terhubung ke BACK-01 dan alur checkout. Penjadwal dan gate lintas engine
berada di `BackupScheduler` dan `ScheduledBackupSignals`.
`CashierShell` adalah shell fondasi historis; startup normal memakai
`KasirApp` dan `CashierScreen`. Entri Web ditambahkan manual karena pemindai
terbatas pada direktori presentasi dan app. Galeri dokumentasi hanya ada pada
varian debug yang memenuhi syarat. Aksi notifikasi Android tetap melewati gate.
Entri unit/widget test dan fixture integrasi adalah bukti atau alat uji.

<a id="checklist-visual"></a>

Komponen M5.14 berada di `lib/features/tax`. Registry pengaturan,
`CashierStore`, `CheckoutService`, `SaleReturnsService`,
`ReceiptSnapshots`, `ReceiptLayout`, `SaleReturnDetailScreen` dan
repository laporan memakai fakta
yang didefinisikan di [penerimaan M5.14](M514_ACCEPTANCE.md).

Source FIN-04–08 memakai `features/finance/presentation/manual_finance_screen.dart`,
`finance_history.dart`, `application/manual_finance.dart` dan
`data/database/manual_finance_schema.dart`. Kasir memiliki shortcut bersyarat
di `features/cashier/presentation/cashier_screen.dart`. Pemulihan dan revisi
keterangan V76 berada pada `manual_finance_recovery.dart`,
`manual_finance_recovery_screen.dart` dan `manual_finance_recovery_schema.dart`.

Source FIN-09–12 memakai `features/finance/application/finance_settlement.dart`
dan `finance_reconciliation.dart`, layar `finance_settlement_screen.dart`
dan `finance_statement_screen.dart`, serta migrasi `finance_settlement_schema.dart`.
Pencairan dan pembalikannya muncul pada jurnal kanonis lewat proyeksi sumber
V77. V78 memasang validasi lot, bruto, funding refund dan kredit fee di
`finance_settlement_audit_schema.dart`. Pengamatan saldo serta tautan mutasi
tetap berada di jalur rekonsiliasi.

Source FIN-01–03 berada di `features/finance/presentation/finance_screen.dart`,
`finance_forms.dart` dan `finance_history.dart`. `FinanceService` menjaga
izin Pemilik dan memuat ringkasan serta riwayat. `finance_schema.dart` dan
`finance_sources.dart` memasang proyeksi atomik. `finance_correction_schema.dart`
menjaga batas sumber dan kompensasi. `FinanceValidation`
memeriksa arsip Android dan Web.

| Source antarmuka tambahan | Alur yang dilayani |
| --- | --- |
| [Pemulihan pembacaan](../lib/core/presentation/load_failure.dart) | HIST-01–02, FIN-06, Gudang dan kasbon karyawan |
| [Tema semantik](../lib/app/skybee_colors.dart) | DISP-01, status transaksi, grafik dan peringatan |
| [Keranjang](../lib/features/cashier/presentation/cashier_basket.dart) · [Aksi pembayaran](../lib/features/cashier/presentation/cashier_payment_actions.dart) | KAS-04–06, PAY-01–06 |
| [Keuangan](../lib/features/finance/presentation/finance_screen.dart) · [Form](../lib/features/finance/presentation/finance_forms.dart) · [Riwayat](../lib/features/finance/presentation/finance_history.dart) | FIN-01–08 |
| [Input manual](../lib/features/finance/presentation/manual_finance_screen.dart) · [Pemulihan](../lib/features/finance/presentation/manual_finance_recovery_screen.dart) | FIN-04–08, FIN-11 |
| [Pencairan](../lib/features/finance/presentation/finance_settlement_screen.dart) · [Perbandingan mutasi](../lib/features/finance/presentation/finance_statement_screen.dart) · [Biaya penyedia](../lib/features/finance/presentation/finance_provider_fee_screen.dart) | FIN-09–12 |
| [Laporan](../lib/features/finance/presentation/business_report_screen.dart) · [Aksi dan ekspor](../lib/features/finance/presentation/business_report_actions.dart) · [Analitik](../lib/features/finance/presentation/business_analytics_screen.dart) | FIN-13–23 |
| [Batch pajak](../lib/features/finance/presentation/tax_batch_screen.dart) · [Penyelesaian pajak](../lib/features/finance/presentation/tax_settlement_screen.dart) | Pajak dan keuangan |
| [Foto produk](../lib/features/product_photos/presentation/product_photo_view.dart) · [Penyimpanan](../lib/features/product_photos/application/product_photo_service.dart) · [Payload cadangan](../lib/features/backup/application/photo_backup_payload.dart) | KAS-01–06, SRCH-01–02, INV-01–03, BACK-01–02 |
| [Atribut produk](../lib/features/inventory/presentation/product_form_attributes.dart) · [Sumber dana penerimaan](../lib/features/inventory/presentation/receipt_funding_fields.dart) | INV-01–11, REC-01–05 |
| [Bukti penyebab stok](../lib/features/inventory/presentation/stock_cause_evidence_screen.dart) · [Tinjau penyebab stok](../lib/features/inventory/presentation/stock_cause_review_screen.dart) | Gudang dan koreksi stok |
| [Form penggajian](../lib/features/payroll/presentation/payroll_forms.dart) | PRL-01–07 |

## 19. Checklist screenshot opsional

- **EMP-01–02.** Periksa jalur Pengaturan toko saat modul OFF, daftar
  sempit dengan filter, formulir nama saja, riwayat detail dan konfirmasi
  akses Pemilik. Pakai profil sintetis untuk tangkapan layar.

- Pajak & Keuangan, konfigurasi OFF terlipat, klasifikasi dengan asal
  aturan/mode, tinjauan jadwal zona toko, keranjang campuran, rincian
  pembulatan, detail retur historis dan struk 58 mm.

Acuan checklist kandidat adalah **0.5.15+66 / skema 78**. Gunakan hanya fixture terisolasi
yang sah untuk contoh. Pakai data sintetis bernama DEMO, tanpa PIN, kode
pemulihan, QR privat, transaksi nyata, kontak atau foto nota pelanggan. Jangan reset toko yang sudah ada. Jika suatu state
memerlukan mutasi keuangan/stok, lakukan hanya pada dataset dummy yang memang
dipilih, catat referensinya dan hindari mengulang konfirmasi untuk foto.

Pola nama: `ID__peran__mode__id-en__terang-gelap__font__state__01.png`.
Contoh `KAS-02__kasir__lokal__id__gelap__besar__dialog__01.png`.
Untuk scroll: `01-atas`, `02-tengah`, `03-bawah`; pertahankan ID yang sama.
Checklist ini opsional untuk dokumentasi visual mendatang. Bukti visual
kandidat lama tidak otomatis membuktikan baseline aktif.

| ID/rangkaian | Data sintetis, langkah dan keadaan yang perlu diambil |
| --- | --- |
| FIN-01–03 | Saldo tercatat dan belum diketahui, cutoff, pembukaan akun individual, akun sejenis, pemetaan, dana menunggu pencairan, dan detail sumber. Gunakan data sintetis. |
| FIN-09–12 | Pencairan individual dan batch, sisa pokok serta selisih, pengamatan saldo, tautan yang perlu ditinjau, dan pemulihan Pemilik. |
| FIN-13–17 | Pilihan profil, batas waktu, laba parsial, arus kas, posisi, rincian, Pencarian Cepat serta ekspor PDF/CSV oleh Pemilik. |
| FIN-18–23 | Perbandingan, grafik dan teks, analisis kelompok, sisa tagihan, insight, target dan proyeksi, serta ekspor ringkasan Pemilik. |
| FIN24–28 | Pengaturan opsional, grafik dan tabel hak, atribusi modal sintetis, simulasi dan penetapan, pembayaran bertahap, serta laporan individual dengan privasi. |
| FIN26.1 / FIN28.1 | Tinjau peringatan arsip dan konfirmasi hak historis. Ambil filter rincian aktif/arsip bersama cakupan total dan grafik usaha. |
| BOOT-01 | Startup loading/error retry; jangan menciptakan error pada DB yang dipakai hanya untuk foto |
| SETUP-01–07 | Pilihan toko baru/lama, alamat opsional, empat mode, simulasi dan perbandingan offline, PIN sekarang atau nanti, tinjauan dapat diedit, pilih arsip dan pratinjau kompatibel. Keamanan memakai contoh DISP-02. |
| KAS-01 | Empat kombinasi pintasan dan kedua tujuan Lainnya pada katalog kosong/terisi; produk DEMO stok cukup, panel saran, hasil lanjut, saran typo, loading/empty/error, dan posisi keranjang serta Bayar |
| KAS-02 | Filter kosong dan terisi, alias satuan dan harga normal unit, master picker, rentang terbalik, chip aktif, hasil kosong dan bersihkan; atas/bawah dengan keyboard |
| KAS-03–06 | Favorit dan aksesibilitas, tambah eceran langsung, ubah eceran ke dus tanpa pindai, campurkan dus dan eceran, promo/grosir, scan persis di luar filter, fallback kamera, struk dan mutasi stok |
| PAY-01–02, PAY-05 | Pilihan harga SKU, member sebelum Bayar, Tukar poin, tinjau ulang pembayaran, Campuran dengan tunai dan beberapa instrumen nontunai, Sisa kasbon, QRIS DEMO, biaya admin ditagihkan/nonaktif, member wajib dan form Buat member baru |
| PAY-03–04 | Indikator tertunda dan menunggu snapshot, pemeriksaan hasil asal sesudah Back, hasil tersimpan, preview struk, gagal cetak, SALINAN, kewajiban struk, alasan pengecualian sebelum PIN |
| PAY-06 | Menu format struk, pemilih berbagi Android, PDF/teks ID/EN dan salinan historis sintetis |
| RET-01–02 | Lookup tanggal/ref, pilih barang/jumlah, expiry garansi, karantina, refund dengan metode aktual, sumber asal opsional dan pecahan tunai, konflik/review |
| SEC-01/04 | Pemilik vs Gudang, Kelola terkunci, kebijakan sesi/biometrik unavailable; jangan isi PIN untuk foto |
| SEC-02/03/05 | Gunakan DISP-02 untuk PIN/recovery/QR; route nyata sensitif dideskripsikan tertulis, tidak ditangkap rahasianya |
| INV-01–03 | Lima tab, saran relevansi, daftar setelah Enter, filter/sort/arsip, master picker, form produk dan error, supplier ganda, ukuran varian, satuan dasar, dialog unit/alias/barcode/flag, stok awal campuran, konflik kode |
| INV-GRP-01–06 | Kelompok, kandidat varian/ukuran yang belum dipilih, tinjau SKU dan default unit, subset terpilih, barcode per SKU, pratinjau massal dan revisi usang |
| SRCH-01–03 | Quick saat blur/refokus dan resize, lebar panel, ketukan eceran, pemilih satuan ambigu, scan unit persis dan unit tidak eligible, invalidasi stok/harga, Global/Scoped independen, facet menyusul, filter, fokus pulih, keranjang bertahan, kode persis dan Enter |
| INV-04–07 | Detail stok bebas/reservasi/batch tanpa expiry, tracking/nilai belum diketahui, histori/tren dan arsip yang diblokir |
| INV-08 / MEM-01 | Promo lama dan daftar Harga adaptif, enam jenis aturan, jadwal dan simulasi, kategori dan pengecualian, tier, hasil promo tidak terpilih, harga berubah dan guard HPP |
| INV-09–10 | Draft opname, belum dihitung vs nol, selisih/review/post, arsip/purge preview/dependency; batal sebelum destructive commit |
| INV-11 | Pemilih lembar/header, pemetaan campuran, pratinjau dan filter masalah, konfirmasi dan unduhan template, file eksternal ID/EN, V2, nol awal dan konflik barcode |
| REC-01–05 | Draft kosong/berisi, editor dasar dan kemasan campuran, biaya tidak sah/gratis, data berubah/review, konfirmasi+hasil, foto DEMO+viewer, tagihan awal/pecahan |
| SUP-01–03 | Tempo off/read-only Gudang, invoice empty/overdue/paid, bayar dari transfer/laci, nominal salah, histori reversal |
| SUP-04–05 | Retur batch/draft/reservasi, pilihan kelompok fisik, penyerahan parsial, sisa ditolak, klaim kredit tertunda |
| SUP-06–08 | Persetujuan kredit, alokasi invoice, refund, schedule/visit/status/reminder denied, due date berbeda dari visit |
| MEM-01–02 / DEBT-01–02 | Member DEMO, saldo poin tersedia/pending, syarat dan histori tingkat, kategori manual/otomatis, penyesuaian beralasan, Bayar kasbon dan perolehan akhir |
| CASH-01–05 | Saldo unknown/hitung awal, pecahan, cash-out error, tutup/discrepancy, owner close preview, audit/history/kebijakan |
| HIST-01–02 | Riwayat periode/empty, detail item/satuan snapshot/pembayaran/retur/refund, SALINAN, error muat ulang |
| REP-01–03 | Ringkasan lengkap/parsial/belum diketahui/tanpa transaksi, grafik dan tabel termasuk laba nol dan negatif, rincian cakupan, kelompok, bagian operasional, rincian refund dan biaya Pemilik, ekspor/Android picker |
| PRINT-01–03 | Ikon tambah/terputus/progres/tersambung/tidak pasti, Bluetooth/USB izin ditolak serta lepas dan hubung ulang, profil, kalibrasi/preview/logo DEMO, pratinjau isi struk dan kode pos, struk wajib, label dan antrean/error; verifikasi hasil kertas secara fisik |
| BACK-01–03 / WEB-01 | Backup Aman A2 dengan Kode-A/QR, Sederhana B2 portabel, indikator mode, ekspor bertimestamp, retensi, pratinjau dan pembatalan. Arsip Web memakai frasa sandi. Pada Android, ambil editor jam dan batas tunda Pemilik, dialog Pemilik dan Kasir, tunda terpotong deadline, opsi tunda hilang saat lewat batas, banner snapshot, tunggu checkout, penyelesaian dan kegagalan/retry. |
| CFG-01–06 | Identitas DEMO/zona/currency, fitur/impact, low-price, QRIS DEMO, alerts denied, reset preview lalu batal |
| PROF-01–03 | Empat mode, Simulasi, Bandingkan mode operasional, Tinjau perubahan, Disesuaikan, dan Kembalikan ke bawaan mode |
| DISP-01–03 | Empat mode, lima palet × terang/gelap, jadwal/font, preview draft, pencarian palet, tangkapan layar Android, galeri build dokumentasi, sakelar suara/getaran independen dan snackbar Urungkan |
| LAN-01–05 | Status host dan feedback cabut akses tanpa QR nyata, saran atau aksi Cari, katalog/filternya, draft dengan unit, host lama dan batas kemampuan, status pending/retry/stale/confirmed |

Ambil tambahan **Kasir, checkout, filter, tabel/form Gudang, PIN DEMO, laporan,
pengaturan** dalam Bahasa Indonesia dan Inggris pada font Besar + pembesaran
sistem yang digunakan, dengan contoh gelap dan layar kecil bila dokumentasi visual dilakukan. Periksa
semua digit uang, label, error, tombol dan bagian bawah dapat dicapai; jangan
mengurangi skala sistem hanya agar tangkapan muat. Untuk flow panjang kirim
urutan gambar dan ID, bukan satu gambar terpotong. Semua usulan perubahan
desain nanti harus mempertahankan batas commit, izin, offline/retry dan
invariant yang dijelaskan di sini.

<a id="audit-dokumentasi"></a>

## 20. Catatan audit dokumentasi

Label dan rute merujuk source Flutter dan lokalisasi aktif. Penelusuran
mencakup startup hingga reset, peran dan lifecycle akses, stok, penetapan
harga, kas dan transaksi, laporan, cadangan, LAN, Web dan aksesibilitas.
Rujukan ID yang dipakai pada versi lama tetap mengarah ke alur yang sama.
Riwayat penerimaan dipertahankan pada laporan tiap milestone.

| Bukti yang dirujuk | Batas interpretasi |
| --- | --- |
| [M5.8.4](M584_ADAPTIVE_SEARCH_REFINEMENT.md) | Koreksi QWERTY, satu edit total, cache Kasir dan waktu pengelolaan Gudang V95. P8 +98 diterima Pemilik dan terpasang di Poco F6. |
| [M5.8](M58_FINAL_ACCEPTANCE.md) dan [M5.8.1](M581_VARIANTS.md) | Cakupan kandidat, kelompok, pencarian, peringkat dan pagination. Bagian checkpoint lama pada laporan bersifat historis. |
| [M5.9](M59_FINAL_REPORT.md) | Transfer katalog, pemilih Android, struk digital dan hasil Web. |
| [M5.10](M510_FINAL_REPORT.md) | Mesin harga dan alokasi historis. |
| [M5.14](M514_ACCEPTANCE.md) | Pajak, koreksi historis, report/CSV, perangkat dan arsip. |
| [M5.12](M512_FINAL_REPORT.md) | Poin belanja, tingkatan, harga per SKU, member pada satu draf dan bukti penerimaan. |
| [M5.10.1](M5101_FINAL_REPORT.md) | Perilaku jadwal, lease, retry dan UI. Pengiriman Drive fixture memakai transport sintetis. Waktu aktual background bergantung pada Android. |
| [M5.11](M511_FINAL_REPORT.md) dan [audit Poco](evidence/m511/poco-rollout-52.json) | Multisatuan, kompatibilitas, build, startup dan audit migrasi. Pemindai HID dan kamera fisik tidak diulang pada M5.11. |

Perbedaan antara label dan perilaku yang terlihat pada source:

- Editor adaptif memakai judul **Promo quantity eceran**. Alur adaptif
  dikenali dari **Aturan**, **Simulasi promo**, dan **Simpan aturan**.
  [Editor promo](../lib/features/pricing/presentation/adaptive_promotions_screen.dart).
- Draf barang masuk masih memakai **Tambah 1 unit dasar** dan pesan kamera
  serupa untuk barcode satuan beli. Resolver mencatat kemasan yang dipindai.
  [Draf penerimaan](../lib/features/inventory/presentation/receipt_drafts_screen.dart),
  [layanan scan penerimaan](../lib/features/inventory/application/receipt_draft_service.dart).
- Pemilih filter lokal menampilkan bidang satuan menurut skema. Sakelar
  **Multisatuan** menentukan apakah kueri filter dapat mencocokkan unit.
  [Pemilih filter](../lib/features/catalog/presentation/product_selection_dialog.dart),
  [predikat kueri](../lib/data/repositories/product_selection_queries.dart).

Audit dokumentasi memeriksa inventaris, rujukan ID, tautan dan anchor,
tabel, Mermaid dan baseline. Pemindai repositori mencatat 162 file serta
792 lokasi surface tanpa file hilang pada +60. Pemeriksaan terarah mencocokkan
64 label rute dengan source dan lokalisasi Indonesia. Bukti perangkat,
pemindai OEM, TalkBack dan
kinerja dirinci pada penerimaan masing-masing milestone. Checklist visual
tetap opsional.
[Pelajaran pengujian dan keamanan](LESSONS-LEARNED.md#poco-f6-pengamatan-biometrik).
