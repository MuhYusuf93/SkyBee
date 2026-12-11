# Alur lengkap aplikasi SkyBee Kasir

## Perubahan kandidat penutupan M5.8

Kasir menampilkan stok layak jual, kedaluwarsa, dan reservasi sebagai fakta yang dapat muncul bersamaan. Baris barang tidak terlacak memakai status tersendiri. Deep Search dapat kembali ke query dan filter kelompok terakhir setelah membuka katalog Global. Di Kasir, pengguna dapat meminta pemeriksaan salah ketik yang lebih luas.

Di Gudang, buka kelompok dan pilih **Ubah atribut barang terpilih**. Pilih SKU secara eksplisit dan tentukan atribut yang ingin diubah. Harga dapat disertakan. Opsi kosongkan berbeda dari membiarkan atribut tetap. Tinjau nilai sebelum dan sesudah, lalu simpan. Pemasok yang diubah adalah pemasok utama. Pada layar sempit, pemilih atribut menyesuaikan lebar dialog dan opsi dapat dibaca dari menu yang terbuka. Perubahan revisi setelah pratinjau meminta peninjauan ulang. [Status kandidat](M58_FINAL_ACCEPTANCE.md).

## Pencarian Katalog M5.8

Pada kandidat penerimaan, Kasir dan pemilih produk Gudang menampilkan penanda baris statis bila hasil awal belum siap setelah 460 ms. Setelah hasil tampil, status Filter menunjukkan bahwa opsi masih dihitung. Gangguan pengambilan filter tetap membiarkan hasil yang sudah tersedia tampil. Di Kasir, SKU terlacak tanpa stok layak jual menampilkan alasan stok tidak mencukupi. Kueri yang memakai kandidat salah ketik terbatas menampilkan petunjuk untuk mempersempit kata pencarian. [Status penerimaan](M58_FINAL_ACCEPTANCE.md).

Kandidat ARM32 memecah pemuatan facet katalog besar menjadi pembacaan singkat agar transaksi dapat masuk di antaranya. Halaman Kasir mengambil ulang kelayakan jual sebelum tampil. Selama penyegaran stok pada kueri yang sama, layar mempertahankan hasil lama sampai hasil pengganti siap. Perubahan kueri tetap mengganti hasil dan menghentikan perhitungan lama. Hasil baru dapat langsung dipakai saat daftar filter pengganti masih dihitung. Jika katalog berubah sebelum penghitungan selesai, pemilih dapat dimuat lagi.

Poco F6 Owner memakai **SkyBee 0.5.8+30, skema 61** setelah pembaruan in-place.
Web lokal memakai versi yang sama pada origin standar. Alur katalog, profil
toko dan pencarian di bawah berlaku pada edisi ini.
[Bukti migrasi dan penggunaan](M58_FINAL_ACCEPTANCE.md).

## Kandidat M5.8.3

Kasir menampilkan SKU dari pengetikan atau kode. Ketuk SKU yang bisa
dijual untuk menambahkannya langsung. **Lihat semua hasil** membuka
pencarian katalog. Tombol lapisan **Lihat semua varian** membuka kelompok
aktif yang menyediakan pilihan. Pada pencarian kelompok, **Seluruh
kelompok** menampilkan alternatif dan **Pencarian awal** membatasi hasil
menurut kata atau ukuran yang sebelumnya dicari. Hapus chip untuk
melonggarkan batas di rute tersebut. **Lihat keranjang** kembali ke draf
Kasir yang sama. Pilih kelompok, varian atau ukuran untuk melihat
jumlah SKU yang cocok. Gunakan pencarian pada picker dan **Muat lainnya**
untuk meneruskan daftar. Enter memproses kode persis. Kamera native pada
pencarian Kasir meminta konfirmasi seperti kamera di layar Kasir utama.

Gudang lokal menggunakan pilihan untuk membuka detail. Gudang LAN dengan
host yang mendukung pencarian mendalam memakai pilihan untuk menyiapkan
penerimaan. SKU hasil pencarian tetap tunduk pada akses dan pemeriksaan
revisi di layanan penerimaan. Dalam picker Gudang, Enter dapat memilih
SKU dengan barcode atau SKU yang persis. Pada Gudang LAN, host harus
menyatakan dukungan resolusi tersebut. Nama dan alias tetap dapat
dicari dan dipilih dari hasil.


## Kandidat M5.8.2

Identitas toko dilanjutkan ke **Profil kebutuhan toko**. Pemilik dapat
mencoba simulasi tanpa menyimpan perubahan. Mode satu pemilik lokal
menawarkan mulai tanpa PIN. Tindakan yang memerlukan autentikasi segar
mengarah ke penyiapan PIN pemilik dan pengakuan kode pemulihan. Pengaturan
toko → Katalog, Stok & Fitur menampilkan profil dan reset preset.
Pengaturan toko → Penjualan & Checkout mengarahkan ke kebijakan identitas
pelanggan Kasbon. Pemilihan member lama memakai ID yang dipilih pengguna.

Di layar Identitas Toko, Android menawarkan **Pulihkan dari Google Drive**
dan **Pulihkan dari file backup lokal**. Pilih arsip lalu masukkan kode
pemulihan arsip dan tinjau toko sebelum mengonfirmasi. Jalur Drive hanya
mengunduh arsip terpilih. Pengaturan Drive otomatis dikonfigurasi terpisah.
Pada Web, pilih arsip Web terenkripsi dan masukkan frasa sandinya. PIN
yang tersimpan pada toko pulihan tetap berlaku untuk akses Pengelolaan.

Kasir menawarkan **Tambah barang pertama** saat katalog toko berprofil
kosong. Setelah simpan, barang dapat langsung dicari untuk dijual. Panduan
singkat muncul pada langkah yang relevan. **Checklist penyiapan** di
Pengelolaan bisa disembunyikan dan dibuka lagi. Selesainya langkah mengikuti
fakta toko, misalnya barang yang sudah tersimpan atau penjualan yang telah
berhasil.


## Pratinjau kandidat V58 · Gudang

`INV-GRP-01` · Gudang lokal → **Per Kelompok** menampilkan kelompok
dan barang mandiri. Pilih kelompok untuk melihat SKU serta varian dan
ukuran yang tersedia.

`INV-GRP-02` · Pengaturan toko → Katalog, Stok & Fitur → Fitur dan
pelacakan stok mengaktifkan **Kelompok Produk**.
Gudang → **Per Kelompok** → **Tambah kelompok** menerima nama, label atribut
opsional, dan SKU kandidat. Centang SKU yang ingin disimpan. Gunakan menu
baris untuk mengaitkan SKU lama, memindahkannya, atau melepas kaitannya.
Status dan batas kandidat tercatat di [laporan C1](M581_VARIANTS.md).

`INV-GRP-03` · Pada editor kelompok, pilih **Atur nilai awal bersama**
untuk menyiapkan atribut awal. **Buat kandidat kombinasi** menerima nilai
varian dan ukuran satu per baris. Tinjau SKU terpilih dan ubah atribut
masing-masing di form barang sebelum menyimpan kelompok. Baris yang tidak
dicentang tetap berupa kandidat.

`INV-GRP-04` · Pada detail kelompok, **Saran barang untuk kelompok ini**
menampilkan SKU mandiri yang namanya cocok. Pilih SKU dan konfirmasi
atribut sebelum mengaitkannya. **Ubah harga barang terpilih** menerima
pilihan SKU, menunjukkan harga lama dan usulan, lalu menyimpan hanya
sesudah konfirmasi.

`INV-GRP-05` · Di **Edit kelompok**, arsipkan kelompok untuk
menyembunyikannya dari daftar aktif. SKU tetap dapat dijual. Gunakan
**Tampilkan kelompok arsip** untuk membuka kelompok, lalu hapus centang
arsip dan simpan untuk memulihkannya.

`INV-GRP-06` · Gunakan pencarian, filter stok, relasi, arsip barang dan
pengurutan Gudang di mode **Per Produk** atau **Per Kelompok**. Angka di baris
kelompok menunjukkan jumlah SKU yang cocok. Buka kelompok untuk meninjau
SKU yang memenuhi filter tersebut. Label kelompok, varian, dan ukuran
ditampilkan pada alur pemilihan SKU dan dicatat pada transaksi baru.

Pembaruan alur 6 Desember 2026 mengikuti **M5.8, build 0.5.8+23, skema 57**.
Paket pengujian mandiri `com.example.kasir_app.skybee` terpasang in-place
pada Poco F6. Bukti pemasangan, pencarian dan batas verifikasi tercatat pada
[laporan M5.8](M58_SEARCH.md). Bukti perubahan penyiapan, checkout dan backup
tersedia pada [laporan M5.7](M57_HANDOFF.md).

Edisi Web lokal memakai **0.5.8+29, skema 60**. Buka
`http://127.0.0.1:8765/` dengan profil browser yang sama untuk melanjutkan
ruang uji yang tersimpan. Web mendukung kelompok SKU, profil toko,
identitas pelanggan, pencarian mendalam dan Unduh laporan CSV.
Tambahkan `?demo=github` ke alamat untuk membuka ruang demo GitHub.
Langkah penyiapan dan pengunduhan fixture tersedia pada [panduan Web](M56_WEB.md).

## 1. Cara membaca, istilah dan batas bukti

ID seperti `KAS-01` tetap dipakai walaupun desain layar berubah. Satu ID dapat
memiliki subkeadaan `loading`, `empty`, `error`, `dialog` dan beberapa gambar
scroll. Nama tombol di bawah memakai Bahasa Indonesia; menu bahasa ID/EN
mengganti label yang sama. **Simpan draft** menyimpan pekerjaan, sedangkan
**Konfirmasi** pada dokumen bisnis melakukan pencatatan final. Detail tiap alur
menjelaskan pengecualiannya: editor penerimaan langsung memang mencatat stok
ketika disimpan, berbeda dari editor baris draft nota.

Istilah: *pcs/unit dasar* adalah unit stok dan penjualan, *kemasan* mengalikan
jumlah unit dasar, *berat/volume* hanya atribut isi produk, *HPP* adalah biaya
historis/snapshot, *karantina* adalah barang yang tidak bebas dijual, *reservasi*
menahan stok untuk retur supplier, *reversal* menambah catatan pembalik tanpa
menghapus sejarah, *epoch/revisi* menolak isian yang sudah tidak sesuai data
resmi, *host* perangkat pemilik DB resmi, *klien Gudang* perangkat penerimaan
LAN. Google Drive menyimpan cadangan, bukan sinkronisasi penjualan.

Jejak bukti dibedakan:

- **S**: ditelusuri dari source, termasuk route bersyarat dan form privat.
- **H**: kontrak/service atau widget sudah diuji pada host; ini bukan bukti
  interaksi keyboard, kamera, Bluetooth atau TalkBack Android sesungguhnya.
- **D**: diamati pada perangkat; hasil M5.5 lama dan full-shift ada di
  `M55_ACCEPTANCE.md` dan `M55_SOAK.md`. Bukti untuk build M5.8 tercatat
  terpisah pada laporan milestone.
- **Tangkapan pengguna**: checklist di akhir masih perlu diambil, kecuali
  laporan akhir menyebut berkas bukti tertentu. Tidak ada screenshot rahasia
  nyata yang disyaratkan.

## 2. Matriks menu, peran dan mode

Kasir bukan akun pegawai server. Ada akses publik Kasir, sesi lokal Pemilik,
sesi lokal Gudang, dan identitas klien Gudang LAN tersendiri. Pola kerja
menentukan apakah akses Gudang lokal memakai PIN terpisah. Capability service
tetap memeriksa izin walaupun sebuah tombol terlihat.

| ID | Menu/keadaan | Akses dan pintu masuk | Satu perangkat/host | Klien LAN |
| --- | --- | --- | --- | --- |
| BOOT-01 | Startup/pemulihan storage | Buka aplikasi | Ya | Memulihkan workspace pairing bila dipilih |
| SETUP-01–07 | Wizard toko | Toko yang memerlukan setup | Ya | Tidak membuat toko host dari klien |
| KAS-01–06 | Cari, filter, favorit, keranjang, quantity, kamera | Kasir | Ya | Katalog penerimaan pada LAN-03; bukan checkout remote |
| PAY-01–04 | Bayar, split, hasil/struk, pengecualian | Kasir; pengecualian pemilik | Ya | Tidak |
| RET-01–02 | Retur/garansi, refund penjualan | Kasir; override tertentu pemilik | Ya | Tidak |
| SEC-01–05 | Kelola, PIN, recovery, sesi, kunci Kasir | Sesuai pola/PIN; pengaturan pemilik | Ya | PIN lokal bukan kredensial pairing |
| INV-01–10 | Gudang, master, produk, batch, opname, arsip | Pemilik/Gudang lokal | Ya | Hanya bagian penerimaan LAN-03–05 |
| REC-01–05 | Draft penerimaan, editor, foto, tagihan | Pemilik/Gudang, pembayaran awal berscope nota | Ya | Draft sederhana LAN tanpa supplier/pembayaran/foto |
| SUP-01–08 | Syarat, tagihan, bayar, retur, kredit, jadwal | Pembacaan/retur Gudang; aksi keuangan umum pemilik | Ya | Tidak |
| MEM-01–02 | Member, histori | Pemilik dari Kelola | Ya | Tidak |
| DEBT-01 | Piutang dan pelunasan | Kasir melalui Piutang | Ya | Tidak |
| CASH-01–05 | Sesi/laci, pecahan, histori, audit, kebijakan | Kasir operasional; mode audit/histori tertentu pemilik | Ya | Tidak |
| HIST-01–02 | Riwayat/detail penjualan | Pemilik melalui Kelola/laporan | Ya | Tidak |
| REP-01–03 | Laporan, operasional, ekspor | Pemilik | Ya | Tidak |
| PRINT-01–03 | Printer, struk, label | Printer publik Kasir; kebijakan pemilik; label Gudang | Ya | Tidak ada printer host jarak jauh |
| BACK-01–03 | Cadangan, restore, retensi | Pemilik, autentikasi baru untuk tindakan sensitif | Ya | Bukan salinan data host untuk dipulihkan klien |
| CFG-01–06 | Toko, fitur, harga, QRIS, pengingat, reset | Pemilik; bahasa/tampilan publik | Ya | Tampilan perangkat tersedia |
| DISP-01–02 | Tampilan, contoh dokumentasi | Publik; contoh hanya debug .skybee | Ya | Tampilan tersedia; contoh melalui Kasir normal |
| LAN-01–05 | Host, undangan, pairing, draft, rekonsiliasi | Host pemilik; klien satu Gudang | Opsional | Ya |

```mermaid
flowchart TD
  A[Buka aplikasi] --> B{Storage / workspace}
  B -->|Toko belum siap| W[Wizard 7 langkah]
  B -->|Toko lokal| K[Kasir]
  B -->|Pairing tersimpan| L[Gudang LAN]
  W --> K
  K --> F[Cari / Filter / Favorit / Scan]
  F --> C[Keranjang]
  C --> P[Bayar]
  P --> R[Hasil / Struk]
  R --> K
  K --> M[Kelola / PIN]
  M --> I[Gudang / Supplier]
  M --> O[Member / Riwayat / Laporan / Pengaturan]
  O --> H[Host LAN / Backup]
  H --> L
  K --> D[Piutang / Retur / Kas / Printer]
  K --> T[Bahasa / Tampilan]
  L --> T
```

Dalam teks: startup memilih workspace yang sah, lalu wizard atau Kasir lokal,
atau Gudang LAN yang sudah dipasangkan. Keranjang → Bayar → Hasil tidak melewati
Kelola. Kelola membuka menu administratif sesudah autentikasi. Klien LAN tidak
mendapatkan menu penjualan, uang, laporan atau ekspor host.

## 3. Startup dan setup: BOOT-01, SETUP-01–07

**BOOT-01.** Buka aplikasi → indikator storage → workspace. SQLCipher dan migrasi
dibuka sebelum data ditampilkan. Gagal membuka storage menampilkan pesan dan
**Coba lagi**, bukan membuat DB baru diam-diam. Penggantian data/restore membuat
services, cursor dan otorisasi lama tidak berlaku. Startup mengunci sesi Kelola
lama; PIN tidak dihapus. Pilihan tampilan lokal dimuat terpisah dan zona toko
resmi digunakan untuk jadwal tema.

Wizard mempunyai enam halaman dengan **Kembali**, **Lanjut** dan halaman akhir
**Selesai**. Toko baru mulai dari pola dikelola sendiri. Draft nonrahasia
dapat dipulihkan. Draft lama pada langkah pembagian tugas dilanjutkan dari
Keamanan. PIN dan peran toko yang sudah aktif dipertahankan.

| ID | Isi dan nilai awal toko baru | Validasi/aksi dan keadaan penting |
| --- | --- | --- |
| SETUP-01 | Nama kosong wajib; alamat/kontak opsional kosong | Nama/kontak sesuai validator; pilih bahasa; error berada di wizard |
| SETUP-03 | Keamanan dan PIN Pemilik | PIN tepat empat digit dan konfirmasi sama. Biometrik bergantung pada perangkat. |
| SETUP-03R | Bukti pemulihan yang baru dibuat | Tinjau/simpan bukti dan akui sudah aman sebelum lanjut; jangan screenshot rahasianya; kegagalan/ulang tetap eksplisit |
| SETUP-04 | Stok parsial | Pilih nonaktif/parsial/semua; ini kebijakan produk, bukan saldo stok |
| SETUP-05 | Grosir, kemasan, biaya, barcode, expiry awal nonaktif pada wizard baru | Menampilkan kebutuhan yang dipilih; tidak menghapus riwayat fitur yang sudah ada |
| SETUP-06 | Printer awal tidak dipilih | Bisa lewati printer; bila dipilih gunakan PRINT-01; izin ditolak bisa ditangani tanpa penjualan palsu |
| SETUP-07 | Ringkasan nilai yang dipilih | Tinjau → Selesai mengaktifkan konfigurasi toko; kegagalan tetap di wizard; sukses ke Kasir |

Sesudah penyiapan, Pemilik dapat mengikuti atau melewati tur menuju
**Pengelolaan → Pengaturan toko → Perangkat, Data & Keamanan → Bagaimana toko
Anda dikelola?**. Pembagian tugas diubah lewat pengaturan tersebut.

Fixture/entrypoint eksplorasi historis dapat memiliki marker seed. Jangan
menyamakan marker tersebut dengan wizard produksi atau menjalankan seed ulang
untuk mengambil screenshot. Toko eksplorasi saat ini dipertahankan.

## 4. Kasir, filter dan keranjang: KAS-01–06

**KAS-01.** Kasir menampilkan nama toko, bahasa, Printer, Piutang, Retur,
Kelola, Kas, dan pintu Gudang LAN ketika host lokal belum aktif. Pada layar
lebar pencarian dan keranjang berdampingan; layar sempit bergulir vertikal.
Ketik nama, alias, potongan kata atau kode untuk membuka panel saran di dekat
kolom pencarian. Panel dapat digulir, tidak menggeser keranjang atau tombol
Bayar, dan tertutup saat fokus berpindah. Hasil awal dapat tampil sebelum
hasil lanjutan. Pencarian mengenali urutan kata terbalik, beberapa bentuk
singkatan dan typo, serta ukuran setara seperti `600 ml` dan `0,6 l`.
Angka varian dan nol awal pada kode tetap berarti.

Kode persis diprioritaskan, diikuti kelayakan jual dan relevansi. Tombol
muat lagi meneruskan cursor hasil. Saat kolom kosong, filter aktif masih
dapat membuka katalog terfilter. Saat kolom dan filter kosong, Kasir
menampilkan keadaan awal. Favorit memakai data penjualan efektif.

**KAS-02. Kasir → Filter → Terapkan.** Dialog dapat digulir; isian awal adalah
salinan filter aktif, pertama kali semuanya kosong. Empat kelompok:

| Kelompok | Field/nilai awal | Kontrak |
| --- | --- | --- |
| Supplier | Semua supplier; pilih satu melalui pencarian master bertahap | ID stabil, relasi banyak supplier; satu produk tetap satu baris |
| Berat/volume | Semua; lalu dimensi, satuan, minimum/maksimum opsional | g/kg/ons (100 g), ml/l; 1 kg = 1.000 g; presisi eksak hingga tiga desimal input; hanya dimensi sama |
| Kategori | Semua kategori; pilih satu melalui master bertahap | Master hilang/arsip menghasilkan error, tidak diubah diam-diam ke Semua |
| Harga | Minimum/maksimum kosong, mata uang toko | Harga eceran katalog per pcs, bukan harga promo/grosir yang akan dihitung checkout; parser uang lokal dan integer minor units |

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
Favorit berada di luar daftar pencarian berfilter; petunjuk cakupan menjelaskan
hal ini. Data favorit diturunkan dari penjualan efektif dalam jendela yang
ditetapkan aplikasi, memperhitungkan retur. Kosong bukan katalog habis.

**KAS-04–05.** Ketuk saran untuk menambah satu unit produk melalui keranjang.
Setelah pola typo berulang, aplikasi dapat menampilkan **Apakah maksud Anda**
diikuti nama barang. Dua pemilihan berhasil atas saran khusus dalam interaksi
terpisah dapat menambahkan satu alias. Pemilik dapat mengelola alias tersimpan
melalui editor produk. Ketuk quantity untuk mengubah jumlah unit dasar
atau kemasan jika tersedia. Quantity positif dan stok bebas
berlaku pada barang dilacak. Hapus baris/mengubah quantity memperbarui draft
keranjang, belum mengurangi stok atau menambah penjualan. Harga grosir/promo
ditentukan service berdasarkan quantity dan konfigurasi. Draft/revisi
yang konflik perlu muat ulang; harga transaksi lama tidak dihitung ulang.
Perubahan aktual item, kuantitas, mode, atau harga efektif mengosongkan
nominal dan rincian pecahan tunai yang masih menjadi draft.
Tombol Bayar memerlukan draft yang siap, tidak sedang diproses.

**KAS-06. Scan persis.** Barcode/SKU dari scanner eksternal atau kamera memakai
jalur persis terpisah. Barang sah di luar filter tetap dapat ditambahkan;
filter tidak mengubah isi keranjang yang sudah ada. Route/fokus yang aktif
menentukan tujuan input, sehingga scan tidak boleh masuk PIN, uang, atau form
lain. Kamera membutuhkan izin; ditolak → pesan/fallback input manual. Kamera
Gudang dapat membuka detail atau menawarkan registrasi kode tidak dikenal;
kamera recovery memakai mode terpisah yang sensitif. Kamera fisik, fokus optik
dan scanner OEM tidak dianggap terbukti hanya oleh widget test.

## 5. Bayar, hasil dan retur: PAY-01–04, RET-01–02

Kasir menerima tanda visual dan getaran singkat setelah barang masuk ke
keranjang. Kode tidak dikenal dan penambahan yang ditolak memperlihatkan
alasannya dengan umpan balik galat. Penjualan tersimpan memakai tanda
sukses tersendiri. Pemilik dapat mengatur suara dan getaran untuk perangkat
ini melalui **Pengaturan toko → Perangkat, Data & Keamanan → Suara & Getaran**.
Setelah menghapus barang atau mengosongkan keranjang, **Urungkan** tersedia
sesuai revisi keranjang dan batas lima detik.

Pemilik dapat mengatur QRIS, Kasbon semua, Hubungkan member, dan Pencatatan
kas melalui **Pengelolaan → Pengaturan toko → Kasir & Pembayaran →
Pintasan kasir**. Pengaturan **Wajib menghubungkan member** ada pada
Kasir & Pembayaran. Metode Tunai tetap menjadi pilihan awal. Transfer dan
Gabungan tetap dapat dipilih. QRIS yang telah tersimpan di draf tetap muncul
untuk ditinjau dan dikonfirmasi. Pintasan Pencatatan kas terkunci aktif
selama ada sesi audit terbuka atau audit dijadwalkan. Kontrol sesi dan
pecahan tetap mengikuti mode kas yang berlaku pada checkout. Saat
kewajiban terakhir selesai, pintasan tetap aktif dan dapat diubah.

Saat menghubungkan member atau membuat kasbon, cari nama atau nomor
telepon dan ketuk hasil yang sesuai. Pilih **Buat member baru** bila belum
terdaftar. **Gunakan member baru** mengembalikan draf yang valid ke
checkout, dengan metode dan nominal pembayaran tetap tersedia. Tombol
akhir penjualan menyimpan member baru bersama penjualan. Di detail kasbon,
saldo terkini ditampilkan bersama ringkasan seluruh riwayat dan saldo per
kejadian. Tekan **Bayar kasbon** untuk mencatat pelunasan.

```mermaid
flowchart TD
  A[Keranjang siap] --> B[Bayar: metode / nominal / member]
  B --> C{Semua valid dan konfirmasi nyata?}
  C -->|Tidak| B
  C -->|Ya| D[Commit atomik penjualan + stok + pembayaran + draft selesai]
  D --> E[Hasil transaksi]
  E --> F{Wajib struk?}
  F -->|Tidak / sudah keluar| G[Transaksi berikutnya]
  F -->|Gagal cetak| H[Coba cetak / SALINAN / pengecualian pemilik]
  H --> E
```

**PAY-01.** Keranjang → Bayar. Pilih pembayaran yang tersedia, tinjau total dan
nominal aktual. Isian uang mengikuti mata uang/locale; pelanggan/member wajib
untuk piutang dan dapat dicari terbatas atau dibuat sesuai field yang muncul.
Pilih Hutang semua dari menu Metode pembayaran. Saat beralih dari Hutang
semua ke Tunai, isian nominal kembali kosong.
Kasir dapat mengisi nominal atau memilih Uang pas. Hubungkan dengan member
kembali opsional sampai nominal yang dimasukkan menyisakan piutang.
Pilihan member yang dibuat secara eksplisit tetap dipertahankan.
Nominal tidak boleh negatif, kelebihan tidak menjadi piutang negatif. Tunai
menampilkan kembalian; pembulatan mengikuti kebijakan toko dan ditinjau di
checkout. Tombol nominal cepat/cash pad membantu mengisi, bukan bukti uang
sudah diterima. Jika kas aktif, buka/tinjau sesi hari ini dan pecahan diterima/
kembalian. Untuk uang pas, editor pecahan kembalian tidak diperlukan.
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

**PAY-03.** Konfirmasi pembayaran mencatat penjualan, item/HPP snapshot, alokasi
batch, pengurangan stok bebas, pembayaran/piutang/kas dan draft selesai dalam
satu transaksi. Sesudah sukses tampil Hasil/Struk; printer bekerja **sesudah**
commit. Cetak gagal, cetak ulang/SALINAN atau app terbuka ulang tidak menjual
dua kali. Hasil yang dipulihkan sesudah restart ditandai; Coba lagi memuat hasil
yang sama. **Transaksi berikutnya** membuat keranjang baru setelah kewajiban
struk diselesaikan jika kebijakan tersebut aktif.

**PAY-04.** Minta pengecualian struk → alasan wajib → pemilik autentikasi ulang
untuk satu transaksi → persetujuan tercatat dan sesi pemilik dikunci kembali.
Ini tidak membatalkan penjualan atau membuat tagihan baru. Batal kembali ke
hasil transaksi yang masih membutuhkan penyelesaian struk.

**RET-01.** Kasir → Retur/garansi → cari transaksi berdasarkan referensi/tanggal
sesuai form → pilih barang/quantity/reason dan tujuan fisik. Quantity dibatasi
jumlah efektif yang belum diretur, stok layak jual/karantina dibedakan. Status
garansi memakai snapshot/aturan masa berlaku; override yang memerlukan pemilik
melalui autentikasi baru. Konfirmasi fisik mencatat retur dan perubahan stok
sesuai bucket; tidak menyamakan barang kembali dengan uang sudah dikembalikan.

**RET-02.** Dari retur → pilih refund tertunda → tinjau nominal tetap yang
ditampilkan, pilih metode (tunai/QRIS/transfer/uang dari luar laci),
pecahan jika keluar laci → konfirmasi. Batas refund mengikuti nilai efektif
yang dapat dikembalikan. Refund tercatat terpisah dari retur fisik dan dari
pembatalan/pembayaran piutang. Saldo piutang, pembayaran, refund dan laporan
menggunakan fakta efektif. Koreksi memerlukan alasan/reversal; histori tidak
dihapus. Konflik atau hasil tidak pasti ditinjau lewat referensi operasi yang
sama. Back/Cancel sebelum konfirmasi tidak membayar uang.

## 6. Kelola, PIN, biometrik dan recovery: SEC-01–05

**SEC-01.** Kasir → Kelola → pilih akses sesuai pola kerja → PIN → halaman **Pengelolaan** (pintu masuk berlabel **Kelola**).
Pemilik melihat Gudang, Member, Pengaturan toko, Riwayat penjualan, Laporan dan
riwayat kas. Gudang lokal hanya capability inventory dan pembayaran penerimaan
yang secara eksplisit diberikan. Tidak ada akun pegawai cloud. Keluar dari
Kelola mengunci sesi administratif, tetapi keranjang/filter Kasir bertahan.

**SEC-02.** PIN lama/baru/konfirmasi pada setup/rotasi tepat empat digit.
Input scanner yang panjang tidak boleh diterima sebagai prefix empat digit.
Tampilkan/sembunyikan hanya memengaruhi tampilan sementara; nilai tidak ditulis
ke draft/log. Biometrik pemilik hanya bila tersedia dan enrollment/key sah;
gagal/cancel kembali ke PIN. Tidak tersedia bukan bypass. Percobaan salah
menampilkan error, penundaan/lockout sesuai kebijakan; jam perangkat mundur
tidak memulihkan akses. Pemilik dapat membuka blokir Kasir/Gudang dari Keamanan
dengan autentikasi baru. Batal/Back dari gate tidak memberi izin.

**SEC-03.** Lupa PIN/recovery → input/scan bukti pemulihan yang sesuai → validasi
kata/format → PIN baru dan konfirmasi. Kode salah/unknown word tetap ditolak.
Recovery akses dan recovery arsip memiliki scope berbeda; jangan menganggap
kata acak atau QR pairing dapat membuka backup. Bukti 24 kata kompatibel lama
dipertahankan. Menampilkan/menyalin/mencetak rahasia memerlukan alur autentikasi
dan peringatan yang ada; tidak pernah dimasukkan dalam dokumen ini.

**SEC-04.** Pengaturan toko → Keamanan: pilih kebijakan sesi tersimpan
(langsung/1/5/15 menit sesuai opsi), biometrik, rotasi PIN dan buka blokir akses.
Perubahan sensitif meminta PIN pemilik baru-baru ini, bukan sekadar sesi lama.
Background/timeout menutup tampilan rahasia segera; resume mengevaluasi ulang
otorisasi. Form belum ditandatangani dapat dipertahankan tersembunyi; masuk
PIN lagi untuk lanjut atau buang draft lewat konfirmasi keluar. Batal dari
dialog sistem tidak menghidupkan sesi diam-diam.

**SEC-05.** Kunci Kasir dapat memakai PIN pemilik atau PIN Kasir sendiri,
diaktifkan/dikonfigurasi pemilik. Kunci layar berada di atas route aktif,
termasuk checkout; draft durable bertahan. Pemulihan pemilik dan PIN Kasir
memiliki batas percobaan sendiri. Pengaturan pola kerja dengan PIN Gudang dan
pengaturan PIN Kasir adalah route sensitif saat editor PIN ditampilkan.
Gunakan DISP-02 untuk contoh screenshot PIN/recovery, bukan kredensial nyata.

## 7. Gudang dan produk: INV-01–10

**INV-01.** Kelola → Gudang. Tab Produk, Kategori, Supplier, Rak, Promo;
toolbar Draft penerimaan, Opname, Kamera dan bahasa. Ketik untuk membuka saran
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

**INV-03. Tambah/ubah produk.** Daftar → tambah, atau detail → Ubah.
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

Pada produk baru yang dilacak, stok awal/biaya dan pengakuan biaya nol harus
valid; Simpan yang berhasil dapat mencatat saldo awal dalam transaksi yang
sama dengan produk. Edit atribut biasa tidak mengubah stok/penjualan historis.
Form dirty → Back menanyakan tetap mengedit/buang; membuang tidak mencatat
mutasi. Konflik revisi harus muat ulang, bukan menimpa data terbaru.

**INV-04. Detail.** Tampilkan stok dasar/bebas, harga, atribut, rak/supplier,
nilai persediaan/biaya referensi dan batch expiry. Barang tanpa pelacakan stok
ditandai, bukan saldo nol palsu. Tindakan: Terima stok, Opname/koreksi,
Ubah, Tracking, Rekonsiliasi nilai, Arsip/Restore, Histori stok/harga,
Histori pembelian, Label, rusak/expired per batch, muat batch berikutnya.
Stok tersisa dapat memblokir arsip; penjelasan tersedia. Batch tanpa expiry
ditandai belum tercatat; tanggal tidak dibuat otomatis.

**INV-05. Terima/koreksi cepat.** Detail → Terima stok → REC-02 dengan callback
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

**INV-07. Histori.** Detail → Histori stok/harga menampilkan mutasi, sumber,
quantity/nilai/waktu dan muat berikutnya. Histori pembelian menampilkan dokumen
penerimaan, supplier, biaya per pcs/tren dan batas data biaya tidak diketahui.
Keduanya baca saja; filter tanggal/sort tidak mengubah ledger.

**INV-08. Promo.** Tab Promo → tambah/ubah → pilih produk melalui autocomplete,
nama, minimum quantity, persentase diskon, status aktif (awal aktif) → validasi
→ Simpan. Arsip/nonaktif tidak mengubah transaksi lama. Kasir memilih aturan
yang sah untuk quantity transaksi; label harga checkout dapat berbeda dari harga
eceran filter. Screenshot daftar kosong, form valid/error, dan harga promo di
keranjang penting untuk rancangan.

**INV-09. Opname.** Gudang → Opname → buat/pilih draft → cari/scan barang →
editor jumlah fisik per unit/kemasan → Simpan hitungan. Simpan baris belum
menyesuaikan saldo. Tinjau selisih/nilai → konfirmasi dokumen atomik. Stok yang
berubah sejak snapshot memerlukan tinjau ulang; gagal satu baris membatalkan
seluruh posting. Baris/detail memisahkan hitungan quantity dan penyesuaian nilai.
Batalkan draft tidak menghapus jejak yang sudah diposting. Quantity fisik nol
dibedakan dari belum dihitung. Reopen/retry menggunakan identitas dokumen sama.

**INV-10. Arsip.** Produk tanpa saldo/dependensi yang menghalangi dapat
diarsipkan/restore dengan konfirmasi; laporan historis tetap ada. Pemilih arsip
dan pratinjau purge tersedia untuk pemilik dengan PIN baru-baru ini. Tinjau
jumlah/ketergantungan → konfirmasi; writer memeriksa ulang dalam transaksi.
Data keuangan append-only tidak dihapus melalui menu ini. Pilih halaman,
batal, dependency berubah atau akses hilang tidak boleh menghapus sebagian
data secara diam-diam. Reset toko berbeda, lihat CFG-06.

## 8. Penerimaan nota, batch dan foto: REC-01–05

```mermaid
flowchart TD
  A[Draft penerimaan baru / tersimpan] --> B[Supplier opsional + cari/scan]
  B --> C[Editor quantity / kemasan / biaya / expiry]
  C --> D[Simpan baris draft: stok belum berubah]
  D --> E{Nota / pembayaran awal?}
  E -->|Ya| F[Tinjau tagihan / sumber uang / pecahan]
  E -->|Tidak| G[Tinjau seluruh baris]
  F --> G
  G --> H{Revisi seluruh baris sah?}
  H -->|Tidak| I[Draft dipertahankan / review data]
  I --> C
  H -->|Ya| J[Commit atomik penerimaan / batch / nilai / keuangan terkait]
```

**REC-01.** Gudang → Draft penerimaan → baru atau pilih dokumen tersimpan.
Pilih supplier opsional, barcode/SKU persis, kamera atau pencarian produk.
Ikon draft pada baris supplier aktif membuat draft baru dengan supplier itu
terisi dan terkunci, termasuk saat dibuka ulang dari daftar draft umum.
Scan beruntun masuk antrean route aktif dan menambah baris/unit; tidak membuka
transaksi SQL dari widget. Draft berisi baris, revisi produk/stock, satuan dan
biaya/expiry. Batas dokumen 100 baris. Simpan baris dapat memulihkan pekerjaan
setelah app berhenti; stok tetap sampai dokumen dikonfirmasi. Hapus baris atau
batalkan draft dibedakan dari membalik dokumen yang sudah tercatat.

**REC-02.** Editor baris: jumlah positif, unit dasar/kemasan dan isi kemasan,
biaya per unit input sesuai mata uang, supplier opsional yang dapat terkunci
oleh dokumen, expiry opsional atau wajib menurut kebijakan. Saran biaya
pembelian hanya bantuan; perubahan basis pcs/kemasan harus ditinjau agar tidak
mengalikan biaya keliru. Biaya kosong tidak sama dengan gratis; biaya nol
memerlukan konfirmasi eksplisit. Error ditampilkan pada field; fokus/scroll
ke field salah. **Simpan draft** hanya baris pada REC-01. Editor yang dibuka
dari Terima stok langsung INV-05 mempunyai callback commit langsung.

**REC-03.** Konfirmasi penerimaan → dialog memeriksa quantity, unit, isi
kemasan, biaya, supplier transaksi dan expiry → konfirmasi lagi. Semua baris,
batch dan ledger nilai dicatat atomik; tidak ada penerimaan sebagian bila
satu baris salah. Data berubah → pesan muat ulang/review dan draft disimpan;
pilih baris → setujui data terbaru → simpan lagi → konfirmasi satu kali.
Sukses status Terkonfirmasi dan referensi, stok/nilai berubah, pembelian
terhubung ke histori. Retry commit memakai kunci operasi yang sama. Dokumen
lama tidak diposting ulang karena app dibuka kembali.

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

## 9. Supplier: SUP-01–08

**SUP-01.** Gudang → Supplier → pilih → Syarat pembayaran. Default izin tempo
nonaktif. Gudang boleh membaca, pemilik mengubah izin sesuai kesepakatan nyata.
Mematikan izin hanya menghentikan tagihan tempo baru, tidak menghapus utang
lama. Menu terhubung ke Tagihan, Kredit/refund, Retur dan Jadwal.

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

**SUP-04. Retur berdasarkan nota.** Invoice/penerimaan → Retur → pilih batch
sumber dan quantity tersedia → draft/alasan → Konfirmasi seluruh retur fisik.
Draft mereservasi stok sesuai aturan, sehingga Kasir tidak menjual unit yang
sudah ditahan. Posting mengeluarkan stok batch memakai nilai persediaan
resmi. Barang kembali ke supplier **belum** menjadi kredit atau uang masuk.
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

## 10. Member dan piutang: MEM-01–02, DEBT-01

**MEM-01.** Kelola pemilik → Member → cari/halaman → tambah/ubah profil.
Nama dan nomor telepon wajib; alamat opsional. Nama maksimal200karakter,
alamat4096, input telepon128 sebelum normalisasi. Format kontak memakai
region toko dan keunikan nomor canonical diperiksa, bukan substring pencarian
bebas untuk identitas. Simpan profil tidak membuat penjualan atau piutang.
Arsip/koreksi profil tidak menghapus histori. Pemilih member checkout memakai
identitas yang sama dan paging terbatas.

**MEM-02.** Profil → Histori member → periode/filter/sort → detail transaksi.
Ringkasan mengikuti seluruh periode yang dipilih, daftar dimuat bertahap.
Pembayaran piutang bukan penjualan tambahan. Data kosong dan error/muat ulang
harus dibedakan; perubahan filter membatalkan respons lama.

**DEBT-01.** Kasir → Piutang → filter saldo/status/sort/pelanggan → pilih
pelanggan/transaksi → lihat sisa dan pembayaran → jumlah pelunasan/metode,
catatan dan pecahan jika cash → konfirmasi. Nilai harus positif dan tidak
melebihi saldo efektif. Commit menambah pembayaran/pelunasan satu kali,
mengurangi piutang, serta jurnal kas bila berlaku; tidak mengurangi stok,
tidak menambah omzet. Retry memakai operasi yang sama. Sesi kas invalid,
saldo berubah atau input salah memberi error dan tinjau ulang. Batal kembali
ke detail tanpa pelunasan. Histori/filter memperhitungkan reversal/refund.

## 11. Sesi dan pecahan kas: CASH-01–05

**CASH-01.** Kasir → Kas dan pecahan uang → lihat kebijakan/sesi → Buka sesi
hari ini. Pilih saldo awal sudah dihitung atau belum diketahui; yang terakhir
bukan nol. Bila dihitung isi lembar/koin, tanggal, pengakuan sesi hari lain
belum ditutup dan alasan bila diperlukan → tinjau → gunakan sesi. Berganti
tanggal tidak menutup sesi lama atau menyalin saldo awal otomatis.

**CASH-02.** Editor pecahan: ketik bilangan bulat 0–1.000.000 per denominasi,
tombol tambah satu, kosongkan/urungkan dan total diperlukan. Tinjau uang
diterima/kembalian/keluar sesuai transaksi pemanggil. Editor mengembalikan
draft hitungan; ledger berubah pada konfirmasi operasi pemanggil. Ketersediaan
pecahan membatasi uang keluar, tidak boleh negatif. Catatan pernyataan kasir
bukan hasil sensor uang.

**CASH-03.** Sesi aktif → kas masuk nonpenjualan/keluar/hitung ulang/tutup →
jumlah/pecahan/alasan yang sesuai → konfirmasi. Hitung tutup membandingkan
catatan dan hitungan fisik, tidak mengubah penjualan dan bukan bukti pencurian.
Riwayat sesi/jurnal menyimpan opening, closing, discrepancy, sumber transaksi
dan koreksi. Owner close tanpa hitungan historis memerlukan PIN pemilik dan
alasan, ditandai belum terverifikasi, bukan selisih nol.

**CASH-04.** Riwayat/detail transaksi → Rincian uang transaksi → pecahan
diterima/kembalian, nominal tanpa rincian, referensi sesi. Data tidak diketahui
ditandai. Mode audit dan histori yang dibatasi pemilik tidak tersedia bagi
kasir hanya karena mengetahui nomor sesi.

**CASH-05.** Pemilik → Pengaturan toko → Kebijakan kas: nonaktif/catatan
sukarela/audit wajib sesuai pilihan. Sesi terbuka dapat memblokir perubahan;
tutup/tinjau terlebih dahulu. Kebijakan berlaku sesi berikutnya, tidak
menulis ulang histori. Nonaktif tidak menutup sesi sukarela secara otomatis.
Audit wajib tidak dapat dimatikan kasir. Screenshot dense: editor pecahan,
saldo belum diketahui, selisih, error uang keluar dan histori panjang.

## 12. Riwayat, laporan dan ekspor: HIST-01–02, REP-01–03

**HIST-01–02.** Kelola → Riwayat penjualan → periode/pelanggan/sort → detail.
Daftar cursor; ringkasan bukan SUM halaman yang terlihat. Detail memuat
item, harga/HPP snapshot, pembayaran, piutang, retur/refund, referensi dan
cetak SALINAN. Pembatalan/koreksi yang disediakan menambah reversal dengan
alasan dan izin; tidak hard delete transaksi. Cetak ulang tidak mengubah
stok/utang/uang. Referensi tidak ditemukan → pesan/muat ulang, bukan transaksi
baru. Return dari detail mempertahankan konteks daftar selama route hidup.

**REP-01.** Kelola → Laporan, default periode bulan berjalan zona toko.
Pilih periode/custom date dan pelanggan → ringkasan omzet bersih, pembayaran
checkout/pelunasan, refund, HPP, laba, nilai/expiry dan hitungan yang tersedia.
HPP/nilai tidak lengkap ditandai, bukan nol. Grafik laba harian/mingguan/bulanan
dan tabel menggunakan periode/snapshot yang sama; chart memiliki padanan tabel
untuk aksesibilitas. Pagination grafik berbeda dari pagination detail.
Rekonsiliasi/koreksi memakai dialog alasan/capability, bukan mengubah harga
produk agar laporan lama berubah.

Pemilih rentang menyorot seluruh periode. Pilih tanggal awal dan akhir
dengan dua ketukan atau tahan lalu seret. Isian keyboard serta tombol
**Terapkan** dan **Batal** tetap tersedia.

**REP-02.** Laporan → Laporan operasional: potensi, selisih, invoice supplier,
pembayaran, kredit, refund, penerimaan belum direkonsiliasi, retur tertunda.
Pilih bagian → grouping produk/kategori/supplier/toko bila berlaku, master,
status saldo, search dan tanggal → Muat ulang. Field yang tidak relevan tidak
dipakai untuk memperluas scope tanpa penjelasan. Ringkasan mencakup scope
keseluruhan, baris dimuat terbatas. Baris menautkan ke dokumen/detail terkait.
Sesi habis menyembunyikan laporan dan meminta PIN lagi; hasil async lama tidak
mengisi data di balik gate yang terkunci.

**REP-03.** Laporan → Ekspor → format/opsi yang ditampilkan → buat berkas →
pilih tujuan/share Android. Filter periode/zone/currency dibawa ke export,
termasuk seluruh hasil yang lolos filter. XLSX memakai Ringkasan dan tabel
sesuai jenis laporan dengan tanggal lokal, mata uang dan pengenal teks.
Snapshot stok mencatat waktu pengambilan. Nama berkas mengikuti jenis,
tanggal dan filter efektif. CSV mempertahankan kontrak teknis lama.
Batal file picker tidak
menandai file telah disimpan. Akses berakhir/IO gagal → error/retry, tanpa
mutasi stok/uang. Tidak ada upload otomatis laporan ke pihak ketiga.

## 13. Printer, struk dan label: PRINT-01–03

**PRINT-01.** Kasir → Printer (akses publik terbatas) atau Pemilik → Pengaturan
toko → Printer. Pilih Bluetooth/USB, minta izin saat tindakan, cari/perangkat
berpasangan → pilih → profil. Izin ditolak memberi petunjuk Android dan Coba
lagi; Bluetooth pairing sistem/USB grant dapat memerlukan interaksi sistem.
Printer tanpa serial stabil perlu dipilih kembali sesudah lepas/restart;
profil yang mirip tidak ditautkan otomatis. Pilih bahasa perintah ESC/POS,
TSPL/CPCL sesuai opsi/profil dan firmware nyata, ukuran kertas, lebar/offset,
ukuran font output, density/spacing/cut yang tersedia → Simpan → tes/kalibrasi.
Logo toko dipilih, ditinjau dan digunakan/disembunyikan lewat alur sendiri.
Mode firmware printer tidak diganti otomatis. Status transport terkirim bukan
bukti kertas tercetak; error tidak memengaruhi transaksi yang telah commit.

**PRINT-02.** Hasil/detail transaksi → preview struk → Cetak atau SALINAN →
tinjau hasil kertas/konfirmasi sesuai kebijakan. Retry dapat menghasilkan
duplikat fisik; UI meminta memeriksa kertas. Pengaturan kebijakan wajib struk
berlaku transaksi berikutnya, tidak membebaskan kewajiban lama. Jalur pengecualian
PAY-04 tersedia untuk satu transaksi. Preview/output terpisah dari ukuran font
UI dan tema; dark mode tidak mencetak kertas hitam.

**PRINT-03.** Detail produk → Label → pilih format QR/barcode/teks, quantity,
profil/output yang didukung, ukuran/layout → preview/kalibrasi → cetak.
Job besar diproses bertahap; hentikan/retry menurut status queue. Label
mengenali produk, tidak mengurangi stok atau menjual. Konfigurasi invalid,
printer tidak mendukung atau izin ditolak memberi error dan kembali ke editor.
Physical acceptance printer/hasil scan label harus dipisahkan dari renderer
test host dan build APK.

## 14. Backup, restore, retensi dan reset: BACK-01–03, CFG-06

```mermaid
flowchart TD
  A[Backup toko konsisten] --> B[Arsip terenkripsi tervalidasi]
  B --> C[Ekspor lokal / upload Drive opsional]
  C --> D[Pilih arsip restore + recovery + PIN baru-baru ini]
  D --> E[Validasi manifest / kunci / bisnis / safety]
  E -->|Gagal| F[Data aktif tetap / pulihkan safety bila swap sudah dimulai]
  E -->|Lulus| G[Ganti data aktif dan generasi]
  G --> H[Kunci sesi / batalkan otoritas LAN lama / buka ulang layanan]
```

**BACK-01.** Pemilik → Pengaturan toko → Backup & Google Drive. Gunakan
pemilih mode dan ringkasan cadangan lokal serta Drive. **Backup Aman**
memakai kode pemulihan yang dapat digunakan di perangkat lain.
**Backup Sederhana** memakai kunci Android Keystore dari pemasangan yang
membuat arsip. Pilihan berlaku untuk arsip baru, termasuk ekspor dan Drive.
Aksi tersedia di **Cadangan Lokal & Pemulihan**, **Google Drive**, dan
**Kode Pemulihan Backup**. Arsip lokal dan Pemeliharaan ruang mulai terlipat.
Buat backup konsisten → status/arsip → verifikasi → ekspor nama berkas (ekstensi otomatis
`.kasirbackup`) → file picker Android. Backup memuat DB/logo/lampiran yang
didukung, terenkripsi; bukan preferensi tampilan per perangkat. Kode pemulihan
ditinjau/konfirmasi dan disimpan terpisah. Reveal/copy/print/lembar pemulihan
memerlukan autentikasi yang ditentukan dan peringatan rahasia; printer tidak
dijamin menyimpan data secara privat. Batal share/export bukan bukti salinan
eksternal sudah ada. Backup terjadwal 21.00 bersifat best effort; pengaturan
baterai/notifikasi memengaruhi waktu aktual.

Drive: hubungkan akun melalui pemilih resmi → tampilkan status → upload/list
arsip → retry/disconnect sesuai menu. Batal login, akun berubah, offline,
kuota/token ditolak atau upload terputus mempertahankan backup lokal/status
yang dapat ditinjau. Koneksi Drive bukan izin menggabungkan toko atau menerima
penjualan dari perangkat lain. Tidak ada sinkronisasi database aktif.

**BACK-02.** Pilih backup lokal/Drive → input atau scan recovery jika format
arsip meminta kode → tinjau
identitas toko/arsip → autentikasi pemilik baru-baru ini → konfirmasi penggantian
seluruh data aktif. Format pemulihan arsip menerima frasa24kata dengan checksum dan legacyHEX64;
QR recovery memiliki namespace sendiri. Kata/format salah ditolak, bukan
menghasilkan kode baru. Arsip/key/schema/business invalid ditolak sebelum aktivasi;
safety archive dan recovery failure menjaga jalur pulih. Setelah dialog sistem
yang memerlukan masuk lagi, PIN diminta kembali; jangan menganggap system
picker mempertahankan sesi tanpa batas. Restore sukses mengganti generasi DB,
services/cursor/draft in-memory lama tidak dipakai. Otoritas/pairing LAN lama
tidak boleh menjadi writer terhadap generasi baru. Preferensi tampilan lokal
tetap di perangkat; zona toko baru dievaluasi ulang.

**BACK-03. Retensi.** Backup → Bersihkan cadangan lama → pilih kebijakan lokal/
Drive dan minimum cadangan valid terbaru → Tinjau kebijakan dan jumlah → Simpan.
Pratinjau menunjukkan identitas toko/origin/akun, diperiksa/layak/dilindungi.
Simpan kebijakan belum menghapus: pembersihan berlangsung setelah backup baru
berhasil tervalidasi, maksimal 30 per siklus. Safety, arsip keep, arsip sedang
upload/restore atau bukti/key belum terverifikasi dilindungi. Verifikasi gagal
menunda cleanup; tidak menghapus DB aktif atau transaksi. Drive retensi butuh
akun yang sesuai. Batal preview tidak mengaktifkan kebijakan.

**CFG-06. Reset toko.** Pemilik → Pengaturan toko → Reset → pratinjau dampak,
backup/recovery yang dipersyaratkan, PIN baru-baru ini dan konfirmasi eksplisit.
Reset berbeda dari arsip produk dan restore. Jangan melakukannya hanya untuk
screenshot; gunakan tampilan pratinjau/batal atau fixture yang terisolasi.
Pekerjaan ini tidak mengizinkan reset .skybee yang telah berisi data. Kegagalan
atau bukti safety tidak lengkap harus menghalangi tindakan; data yang hilang
pada insiden lama tidak dianggap pulih hanya karena wizard dapat dibuka.

## 15. Pengaturan dan tampilan: CFG-01–05, DISP-01–02

**CFG-01.** Pemilik → Pengaturan toko: nama, alamat/kontak/footer opsional,
region telepon awal ID bila belum ada, zona IANA (misalnya Asia/Jakarta),
mata uang dari daftar yang tersedia. Nilai awal editor berasal dari toko
aktif; perubahan mata uang dibatasi invariant data yang sudah ada. Salah zona/
kontak/nilai ditolak. Simpan mengubah konfigurasi resmi, tidak transaksi lama.
Back dirty menanyakan buang/lanjut. Bahasa ID/EN merupakan pilihan publik yang
tersedia pada toolbar; perubahan label tidak mengubah nominal canonical.

**CFG-02.** Fitur: mode stok nonaktif/parsial/semua; grosir, kemasan, biaya,
barcode, expiry, garansi sesuai opsi. Tinjau dampak seluruh katalog sebelum
Simpan. Produk yang konflik perlu ditangani di Gudang; menonaktifkan tampilan
fitur tidak menghapus fakta stok/expiry/garansi historis. Pola kerja ada di
SEC-01/05. Harga rendah memiliki kebijakan/ambang dan izin yang ditampilkan;
bukan pengedit HPP historis.

**CFG-03.** QRIS → pilih gambar statis → preview → simpan/hapus sesuai menu.
Kasir tetap mengonfirmasi pembayaran manual. Tidak ada callback provider atau
saldo rekening yang dibaca. Cash rounding/nominal cepat memakai editor
tersendiri; validasi nilai/aturan dan preview checkout, bukan koreksi otomatis
data penjualan yang sudah tersimpan.

**CFG-04–05.** Pengingat → kategori/rentang/notifikasi sesuai opsi, izin
Android dan status jadwal. Alert stok rendah/expiry/supplier mengarah ke
detail terkait. Izin ditolak/timing ditunda tidak mengubah stok atau due date.
Pengaturan printer/struk, kas, backup, LAN, keamanan dan reset memiliki
konfirmasi masing-masing, tidak ikut tersimpan hanya karena menekan Simpan
identitas toko.

**DISP-01.** Kasir → tombol ID/EN → **Tampilan**, atau Pengaturan toko →
Tampilan; Gudang LAN melalui ikon palet. Publik, tanpa memberi izin pemilik.
Pilihan: Terang, Gelap, Sistem (default), Otomatis berdasarkan waktu. Jadwal
awal terang 06.00 hingga sebelum 18.00, di luar itu gelap. Dua time picker dapat
melintasi tengah malam; waktu sama ditolak. Acuan zona toko ditampilkan.
Font Kecil/Sedang/Besar = 0,90/1,00/1,15 dikomposisi dengan TextScaler sistem,
termasuk pembesaran nonlinear. Preview memakai pilihan draft. **Simpan**
memvalidasi dan menulis preferensi perangkat; gagal tulis menampilkan error
dan dapat dicoba lagi. Back sebelum Save tidak mengesahkan draft.

Tema/font/jadwal bertahan restart dan restore toko pada perangkat yang sama,
tidak ikut backup toko atau dikirim ke host/klien. Jadwal mengevaluasi startup,
resume, perubahan pengaturan/zona dan pemeriksaan ringan setiap 20 detik saat
aktif; timer dihentikan di background/dispose. Font tidak dipotong untuk
menyembunyikan overflow. Perubahan tidak membuat keranjang, autentikasi, services
atau pairing baru; sesi dapat tetap terkunci karena kebijakan keluar Kelola/
timeout yang memang berlaku. Format printer/label/PDF/ekspor tetap terpisah.

**DISP-02. Screenshot eksplorasi.** Hanya debug `.skybee` menampilkan toggle
**Izinkan screenshot untuk dokumentasi**. Aktifkan lalu **Simpan** saat app
foreground. Halaman biasa, Kelola sesudah login, form nonrahasia, dialog dan
filter boleh ditangkap. Penyebab blok menyeluruh sebelumnya adalah lease
`ManagementGate._privacy` selama route hidup ditambah native set
`protectedScreen` → `FLAG_SECURE` pada `KasirPlatformPlugin.java`. Kandidat
membedakan browsing/sensitive dan melepas lease ketika overlay ditutup.
Operational/release tidak menerima pengecualian ini.

Route PIN, kunci Kasir, setup keamanan/recovery, undangan host/QR pairing,
scanner recovery, editor PIN Gudang/Kasir dan input/reveal kode pemulihan tetap
sensitif. Jangan screenshot kode nyata walaupun milik sendiri. Dari Kasir
normal → Tampilan → **Contoh dokumentasi** menyediakan PIN nonfungsional,
24 marker DEMO dan QR yang bukan undangan sah. Ini contoh komponen, bukan
replika seluruh route/secret yang dapat dipakai login. Jangan membuka contoh
di atas route sensitif lalu mengharapkan FLAG_SECURE dilepas: route di bawah
masih memiliki lease. Untuk layout route rahasia yang belum direplikasi,
dokumentasikan struktur teks/state dan gunakan mockup sintetis berlabel.
Status verifikasi pixel di perangkat ada di laporan akhir; perubahan source
flag saja bukan bukti screenshot berhasil.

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

**LAN-01.** Pemilik → Pengaturan toko → Host LAN. Gunakan IPv4 privat untuk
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

**LAN-03.** Kasir perangkat klien → ikon jaringan → Gudang LAN → Pindai undangan
host, atau workspace tersimpan saat startup. Pairing berhasil menampilkan
alamat/status/katalog stok bebas/harga resmi. Pada host yang mendukung
pencarian M5.8, ketik untuk melihat saran relevansi. Tekan **Cari barang**
atau **Enter** untuk memuat daftar katalog berurutan nama. Saat saran
sementara tertunda atau host lama dipakai, gunakan aksi **Cari barang**.
Filter memakai KAS-02 yang sama sebelum pagination di host. Endpoint master
memberi ID dan nama yang terotorisasi. Host lama yang belum mendukung filter diberi
petunjuk update dan tidak diam-diam mengabaikan filter aktif. Muat ulang
mempertahankan filter pada pairing yang sama; pairing/toko baru mengosongkan
filter lama. Klien tidak menampilkan uang/laporan/data pemilik host.

**LAN-04.** Pilih produk → jumlah, unit/kemasan, biaya, expiry sesuai editor
→ Simpan draft. Draft durable di klien, stok host belum berubah. Konfirmasi
barang masuk → dialog tinjau semua baris → konfirmasi lagi. Klien menyimpan
UUID/payload operasi yang sama sebelum kirim. Host memeriksa izin, revisi,
mata uang/zona dan seluruh baris lalu mencatat receipt/jurnal operasi atomik.
Sukses Terkonfirmasi + referensi; draft kosong, stok terbaru dibaca lagi.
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

## 17. Kontrak cabang lintas layar dan dampak desain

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
perangkat tetap perlu dinyatakan terpisah. Perancangan visual lanjutan belum
dipilih; catatan ini menjelaskan perilaku aktual yang harus dipertahankan.

## 18. Inventaris source dan audit keterjangkauan

Inventaris tekstual dapat direproduksi dengan `python tools/audit_ui_flows.py
--write-inventory build/filter-display/ui-inventory.json`. Pemindai mencatat
source yang mengandung Scaffold, dialog/sheet/picker/menu atau Navigator,
termasuk kelas privat dan lokasi pemanggilan. Itu alat bantu cakupan, bukan
parser Dart lengkap atau bukti semua kombinasi bisa dibuka pada perangkat.
Tabel pemetaan di bawah diisi dari source aktual. Semua file hasil scan harus
muncul pada tabel; review manual menghubungkannya ke alur, bukan sekadar
menganggap nama file sudah membuktikan jalur runtime.

<!-- UI_SOURCE_MAP_START -->
| Source aktual | Alur/ID | Surface/kelas termasuk editor privat |
| --- | --- | --- |
| `lib/app/appearance_scope.dart` | BOOT-01 | `AppearanceScope` |
| `lib/app/kasir_app.dart` | BOOT-01 | `KasirApp`, `_KasirAppContent`, `_InstallationMode`, `_ManagementApp` |
| `lib/core/presentation/contact_output_link.dart` | SEC-04 | `ContactOutputLink` |
| `lib/core/presentation/form_exit_guard.dart` | SEC-04 | `FormExitGuard` |
| `lib/core/presentation/screen_privacy.dart` | SEC-04 | `ScreenPrivacy`, `SensitiveInputPrivacy` |
| `lib/features/alerts/presentation/alerts_screen.dart` | CFG-04 | `AlertsScreen` |
| `lib/features/archive/presentation/archive_selection_screen.dart` | INV-10 | `ArchiveSelectionButton`, `_ArchiveSelectionScreen`, `_PurgeReview` |
| `lib/features/backup/presentation/backup_export_name_dialog.dart` | BACK-01 | `BackupExportNameDialog` |
| `lib/features/backup/presentation/backup_retention_screen.dart` | BACK-03 | `BackupRetentionScreen`, `_RetentionForm` |
| `lib/features/backup/presentation/backup_settings_screen.dart` | BACK-01–03 | `BackupSettingsScreen` |
| `lib/features/barcode/presentation/barcode_scanner_screen.dart` | KAS-06 / SEC-03 | `BarcodeScannerScreen` |
| `lib/features/cash_drawer/presentation/cash_drawer_form_screen.dart` | CASH-01 / CASH-03 | `CashDrawerFormScreen` |
| `lib/features/cash_drawer/presentation/cash_drawer_history_screen.dart` | CASH-03–04 | `CashPiecesSummary`, `CashDrawerHistoryScreen`, `CashDrawerDetailScreen`, `_OwnerCloseScreen` |
| `lib/features/cash_drawer/presentation/cash_drawer_policy_screen.dart` | CASH-05 | `CashDrawerPolicyScreen` |
| `lib/features/cash_drawer/presentation/cash_drawer_screen.dart` | CASH-01–05 | `CashDrawerScreen`, `_CashDrawerBody` |
| `lib/features/cash_drawer/presentation/cash_payment_screen.dart` | CASH-02 / PAY-01 / SUP-03 | `CashPaymentScreen` |
| `lib/features/cash_drawer/presentation/cash_pieces_screen.dart` | CASH-02 | `CashPiecesScreen`, `_CashPiecesBody` |
| `lib/features/cash_drawer/presentation/cash_sale_audit_screen.dart` | CASH-04 | `CashSaleAuditScreen` |
| `lib/features/cashier/presentation/cash_pad.dart` | PAY-01 | `CashPad` |
| `lib/features/cashier/presentation/cash_rounding_screen.dart` | CFG-03 | `CashRoundingScreen` |
| `lib/features/cashier/presentation/cashier_favorites_sheet.dart` | KAS-03 | `CashierFavoritesSheet` |
| `lib/features/cashier/presentation/cashier_screen.dart` | KAS-01–06 / PAY-03 | `CashierScreen`, `_CashierBody`, `_SearchPane`, `_Basket`, `_QuantityDialog` |
| `lib/features/cashier/presentation/checkout_screen.dart` | PAY-01–02 | `CheckoutScreen`, `_CheckoutForm` |
| `lib/features/cashier/presentation/quick_cash_settings_screen.dart` | CFG-03 | `QuickCashSettingsScreen` |
| `lib/features/cashier/presentation/receipt_view.dart` | PAY-03 | `ReceiptView` |
| `lib/features/cashier/presentation/sale_refund_screen.dart` | RET-02 | `SaleRefundScreen` |
| `lib/features/cashier/presentation/sale_returns_screen.dart` | RET-01 | `SaleReturnsScreen` |
| `lib/features/cashier_lock/presentation/cashier_lock_button.dart` | SEC-05 | `CashierLockButton` |
| `lib/features/cashier_lock/presentation/cashier_lock_navigator.dart` | SEC-05 | Helper dialog/navigasi; lihat lokasi pemanggilan pada inventaris |
| `lib/features/cashier_lock/presentation/cashier_lock_screen.dart` | SEC-05 | `CashierLockScreen` |
| `lib/features/cashier_lock/presentation/cashier_lock_settings_screen.dart` | SEC-05 | `CashierLockSettingsScreen` |
| `lib/features/catalog/presentation/product_selection_dialog.dart` | KAS-02 / LAN-03 | `ProductSelectionDialog`, `_MasterPicker` |
| `lib/features/corrections/presentation/correction_dialog.dart` | HIST-02 / REP-01 | `_CorrectionBody` |
| `lib/features/foundation/presentation/cashier_shell.dart` | BOOT-01 (historis) | `CashierShell` |
| `lib/features/inventory/presentation/confirm_free_cost.dart` | REC-02 / INV-03 | Helper dialog/navigasi; lihat lokasi pemanggilan pada inventaris |
| `lib/features/inventory/presentation/expiry_date_field.dart` | REC-02 | `ExpiryDateField` |
| `lib/features/inventory/presentation/inventory_history_screen.dart` | INV-07 | `InventoryHistoryScreen` |
| `lib/features/inventory/presentation/inventory_screen.dart` | INV-01–10 / REC-01–05 | `InventoryScreen`, `InventoryBrowseScreen`, `_Products` |
| `lib/features/inventory/presentation/master_list.dart` | INV-02 / SUP-01 | `MasterList`, `_MasterBody` |
| `lib/features/inventory/presentation/product_attributes_view.dart` | INV-03–04 | `ProductAttributesView` |
| `lib/features/inventory/presentation/product_detail_screen.dart` | INV-04–06 | `ProductDetailScreen`, `_DetailBody` |
| `lib/features/inventory/presentation/product_form.dart` | INV-03 | `ProductForm` |
| `lib/features/inventory/presentation/promotions_screen.dart` | INV-08 | `PromotionsScreen`, `_PromotionForm` |
| `lib/features/inventory/presentation/purchase_history_screen.dart` | INV-07 | `PurchaseHistoryScreen`, `_PurchaseTile` |
| `lib/features/inventory/presentation/receipt_drafts_screen.dart` | REC-01 / REC-03 | `ReceiptDraftsScreen`, `ReceiptDraftScreen` |
| `lib/features/inventory/presentation/receipt_line_editor.dart` | REC-02 | `ReceiptLineEditor` |
| `lib/features/inventory/presentation/receipt_photo_capture_screen.dart` | REC-04 | `_ReceiptPhotoCaptureScreen` |
| `lib/features/inventory/presentation/receipt_photo_screen.dart` | REC-04 | `ReceiptPhotoScreen`, `_ReceiptPhotoViewer`, `_PhotoPreview` |
| `lib/features/inventory/presentation/receipt_product_picker.dart` | REC-01 | `ReceiptProductPicker` |
| `lib/features/inventory/presentation/relation_field.dart` | INV-02–03 / REC-02 | `RelationField` |
| `lib/features/inventory/presentation/shelves_screen.dart` | INV-02 | `ShelvesScreen` |
| `lib/features/inventory/presentation/stock_input_fields.dart` | INV-01–10 / REC-01–05 | `StockInputFields` |
| `lib/features/inventory/presentation/stock_tracking_screen.dart` | INV-06 | `StockTrackingScreen` |
| `lib/features/inventory/presentation/stocktake_editors.dart` | INV-09 | `StocktakeCountEditor`, `StocktakeValueEditor` |
| `lib/features/inventory/presentation/stocktake_screen.dart` | INV-09 | `StocktakesScreen`, `StocktakeScreen`, `StocktakeLineScreen` |
| `lib/features/inventory/presentation/valuation_reconciliation_screen.dart` | INV-06 | `ValuationReconciliationScreen` |
| `lib/features/labels/presentation/product_label_screen.dart` | PRINT-03 | `ProductLabelScreen` |
| `lib/features/lan/presentation/lan_host_screen.dart` | LAN-01–02 | `LanHostScreen`, `_HostPanel`, `_InvitationScreen` |
| `lib/features/lan/presentation/lan_warehouse_screen.dart` | LAN-03–05 | `LanWarehouseButton`, `LanWarehouseScreen`, `_AddressEditor`, `_LineEditor`, `_PairScanner` |
| `lib/features/management/presentation/fresh_authentication.dart` | SEC-04 | Helper dialog/navigasi; lihat lokasi pemanggilan pada inventaris |
| `lib/features/management/presentation/managed_text_field.dart` | SEC-01–05 | `ManagedTextField` |
| `lib/features/management/presentation/management_gate.dart` | SEC-04 | `ManagementGate` |
| `lib/features/management/presentation/management_navigation.dart` | SEC-04 | Helper dialog/navigasi; lihat lokasi pemanggilan pada inventaris |
| `lib/features/management/presentation/management_role_picker.dart` | SEC-01 | Helper dialog/navigasi; lihat lokasi pemanggilan pada inventaris |
| `lib/features/management/presentation/management_screen.dart` | SEC-01–05 | `ManagementScreen` |
| `lib/features/management/presentation/pin_boxes.dart` | SEC-02 / DISP-02 | `PinBoxes` |
| `lib/features/management/presentation/pin_screen.dart` | SEC-02–03 | `PinScreen` |
| `lib/features/management/presentation/protected_dialog.dart` | SEC-04 | `ProtectedDialog` |
| `lib/features/management/presentation/security_settings_screen.dart` | SEC-04 | `SecuritySettingsScreen`, `_SecuritySettingsBody` |
| `lib/features/management/presentation/task_pattern_screen.dart` | SEC-01 / SEC-05 | `TaskPatternScreen` |
| `lib/features/members/presentation/member_form.dart` | MEM-01–02 | `MemberForm` |
| `lib/features/members/presentation/member_history_screen.dart` | MEM-01–02 | `MemberHistoryScreen`, `_HistoryBody` |
| `lib/features/members/presentation/members_screen.dart` | MEM-01–02 | `MembersScreen`, `_MembersList` |
| `lib/features/onboarding/presentation/onboarding_screen.dart` | SETUP-01–07 | `OnboardingScreen` |
| `lib/features/printer/presentation/printer_settings_screen.dart` | PRINT-01–03 / PAY-04 | `PrinterSettingsScreen` |
| `lib/features/printer/presentation/receipt_exception_screen.dart` | PAY-04 | `ReceiptExceptionScreen` |
| `lib/features/printer/presentation/receipt_policy_screen.dart` | PRINT-02 | `ReceiptPolicyScreen` |
| `lib/features/printer/presentation/receipt_preview.dart` | PRINT-02 | `ReceiptPreview` |
| `lib/features/printer/presentation/receipt_print_actions.dart` | PRINT-02 | `ReceiptPrintActions` |
| `lib/features/receivables/presentation/receivables_screen.dart` | DEBT-01 | `ReceivablesScreen`, `_DebtList`, `_DebtDetail` |
| `lib/features/reports/presentation/financial_filters.dart` | HIST-01 / REP-01 | `_CustomerPicker` |
| `lib/features/reports/presentation/operational_reports_screen.dart` | REP-02 | `OperationalReportsScreen` |
| `lib/features/reports/presentation/report_export_screen.dart` | REP-03 | `ReportExportScreen` |
| `lib/features/reports/presentation/report_master_picker.dart` | REP-02 | `ReportMasterPicker` |
| `lib/features/reports/presentation/report_profit_section.dart` | REP-01 | `ReportProfitSection`, `_ProfitTable` |
| `lib/features/reports/presentation/reports_screen.dart` | REP-01–03 | `ReportsScreen`, `_ReportsBody` |
| `lib/features/sale_history/presentation/sale_detail_screen.dart` | HIST-01–02 | `SaleDetailScreen`, `_DetailBody` |
| `lib/features/sale_history/presentation/sale_history_screen.dart` | HIST-01–02 | `SaleHistoryScreen`, `_HistoryBody` |
| `lib/features/settings/presentation/appearance_screen.dart` | DISP-01 | `AppearanceButton`, `AppearanceScreen` |
| `lib/features/settings/presentation/currency_selector.dart` | CFG-01–05 | `CurrencySelector` |
| `lib/features/settings/presentation/documentation_samples_screen.dart` | DISP-02 | `DocumentationSamplesScreen` |
| `lib/features/settings/presentation/feature_settings_screen.dart` | CFG-02 | `FeatureSettingsScreen` |
| `lib/features/settings/presentation/language_button.dart` | CFG-01 / DISP-01 | `LanguageButton`, `_LanguageMenu` |
| `lib/features/settings/presentation/low_price_settings_screen.dart` | CFG-02 | `LowPriceSettingsScreen` |
| `lib/features/settings/presentation/qris_settings_screen.dart` | CFG-03 | `QrisSettingsScreen` |
| `lib/features/settings/presentation/settings_screen.dart` | CFG-01–05 | `SettingsScreen`, `_SettingsForm` |
| `lib/features/store_reset/presentation/store_reset_screen.dart` | CFG-06 | `StoreResetScreen` |
| `lib/features/suppliers/presentation/supplier_billing_screen.dart` | REC-05 / SUP-02 | `SupplierBillingScreen` |
| `lib/features/suppliers/presentation/supplier_credit_approval_screen.dart` | SUP-06 | `SupplierCreditApprovalScreen` |
| `lib/features/suppliers/presentation/supplier_credit_money_screen.dart` | SUP-07 | `SupplierCreditMoneyScreen` |
| `lib/features/suppliers/presentation/supplier_credits_screen.dart` | SUP-06–07 | `SupplierCreditsScreen`, `SupplierCreditInvoicePicker`, `SupplierCreditScreen` |
| `lib/features/suppliers/presentation/supplier_finance_forms.dart` | SUP-02–07 | Helper dialog/navigasi; lihat lokasi pemanggilan pada inventaris |
| `lib/features/suppliers/presentation/supplier_invoice_screen.dart` | SUP-02–03 | `SupplierInvoiceScreen` |
| `lib/features/suppliers/presentation/supplier_invoices_screen.dart` | SUP-02 | `SupplierInvoicesScreen` |
| `lib/features/suppliers/presentation/supplier_payment_screen.dart` | SUP-03 | `SupplierPaymentScreen` |
| `lib/features/suppliers/presentation/supplier_preparation_forms.dart` | SUP-05 | `_PreparationSourcePicker`, `_PreparationDispatchScreen`, `_PreparationTextScreen` |
| `lib/features/suppliers/presentation/supplier_preparation_screen.dart` | SUP-05 | `SupplierPreparationScreen` |
| `lib/features/suppliers/presentation/supplier_return_screen.dart` | SUP-04 | `SupplierReturnScreen` |
| `lib/features/suppliers/presentation/supplier_returns_screen.dart` | SUP-04–05 | `SupplierReturnsScreen` |
| `lib/features/suppliers/presentation/supplier_schedules_screen.dart` | SUP-08 | `SupplierSchedulesScreen`, `SupplierVisitScreen`, `SupplierDueRemindersScreen` |
| `lib/features/suppliers/presentation/supplier_terms_screen.dart` | SUP-01 | `SupplierTermsScreen` |
<!-- UI_SOURCE_MAP_END -->

Temuan UI yang diamati30 November padaSEC-01: judul halaman adalah
**Pengelolaan**, sementara tombol masuk Kasir berlabel **Kelola**. Footer
`m4LaterFeatures` masih menyatakan printer/notifikasi/backup tahap berikutnya;
ini teks historis yang tidak menggambarkan route aktif. Printer tersedia dari
Kasir (PRINT-01) dan backup/pengingat dari Pengaturan toko (BACK-01/CFG-04).
Teks ini dicatat sebagai ketidakkonsistenan untuk keputusan desain, bukan
alasan menyembunyikan alur yang sebenarnya tersedia. Tidak ada perubahan
visual menyeluruh pada pekerjaan ini.

Temuan keterjangkauan: `foundation/presentation/cashier_shell.dart` adalah shell
fondasi historis; startup kandidat normal memakai CashierScreen. Ia dicatat
untuk audit source, tidak dijadikan menu tambahan yang dapat dibuka dari
Kasir saat ini. Class privat editor/picker berada di file route induk atau
`part`; tidak memiliki deep link publik tersendiri. Galeri DEMO hanya varian
debug eksplorasi. Notification entrypoint alert/supplier memerlukan event
Android, tetap melewati gate. Tidak ada remote Kasir pada klien Gudang.

## 19. Checklist screenshot pengguna

Gunakan build `.skybee` 0.5.8+23 yang identitasnya telah diverifikasi pada
laporan M5.8. Isi data sintetis bernama DEMO, tanpa nomor telepon pribadi/QR rekening
nyata/foto nota nyata. Jangan reset toko yang sudah ada. Jika suatu state
memerlukan mutasi keuangan/stok, lakukan hanya pada dataset dummy yang memang
dipilih, catat referensinya dan hindari mengulang konfirmasi untuk foto.

Pola nama: `ID__peran__mode__id-en__terang-gelap__font__state__01.png`.
Contoh `KAS-02__kasir__lokal__id__gelap__besar__dialog__01.png`.
Untuk scroll: `01-atas`, `02-tengah`, `03-bawah`; pertahankan ID yang sama.
Semua entri di bawah berstatus **perlu diambil pengguna**. Tangkapan kandidat
untuk verifikasi teknis, bila ada, bukan otomatis paket screenshot desain.

| ID/rangkaian | Data sintetis, langkah dan keadaan yang perlu diambil |
| --- | --- |
| BOOT-01 | Startup loading/error retry; jangan menciptakan error pada DB yang dipakai hanya untuk foto |
| SETUP-01–07 | Enam halaman wizard di fixture/toko baru terotorisasi, ringkasan, error input, dan tur Pemilik. Keamanan memakai DISP-02. |
| KAS-01 | Produk DEMO stok cukup, panel saran, hasil lanjut, saran typo, loading/empty/error, dan posisi keranjang serta Bayar |
| KAS-02 | Filter kosong, empat kelompok terisi, master picker/search/next, negatif/rentang terbalik, chip aktif, hasil kosong+clear; atas/bawah dengan keyboard |
| KAS-03–06 | Favorit kosong/terisi, quantity pcs/kemasan, promo/grosir, hasil scan di luar filter, kamera ditolak/unknown; data kamera tidak memuat rahasia |
| PAY-01–02 | Tunai/kembalian, split+piutang, QRIS DEMO+konfirmasi manual, sesi kas belum siap, validasi nominal; atas/tengah/bawah |
| PAY-03–04 | Hasil tersimpan, preview struk, gagal cetak, SALINAN, kewajiban struk, alasan pengecualian sebelum PIN |
| RET-01–02 | Lookup tanggal/ref, pilih barang/jumlah, expiry garansi, karantina, refund nominal/sumber/pecahan, konflik/review |
| SEC-01/04 | Pemilik vs Gudang, Kelola terkunci, kebijakan sesi/biometrik unavailable; jangan isi PIN untuk foto |
| SEC-02/03/05 | Gunakan DISP-02 untuk PIN/recovery/QR; route nyata sensitif dideskripsikan tertulis, tidak ditangkap rahasianya |
| INV-01–03 | Lima tab, saran relevansi, daftar setelah Enter, filter/sort/arsip, master picker, form produk dan error, supplier ganda, ukuran/kemasan/grosir |
| INV-04–08 | Detail stok bebas/reservasi/batch tanpa expiry, tracking/nilai unknown, histori/tren, promo daftar/form, archive blocked |
| INV-09–10 | Draft opname, belum dihitung vs nol, selisih/review/post, arsip/purge preview/dependency; batal sebelum destructive commit |
| REC-01–05 | Draft kosong/berisi, editor biaya invalid/gratis/pcs/kemasan, data berubah/review, konfirmasi+hasil, foto DEMO+viewer, tagihan awal/pecahan |
| SUP-01–03 | Tempo off/read-only Gudang, invoice empty/overdue/paid, bayar dari transfer/laci, nominal salah, histori reversal |
| SUP-04–05 | Retur batch/draft/reservasi, pilihan kelompok fisik, penyerahan parsial, sisa ditolak, klaim kredit tertunda |
| SUP-06–08 | Persetujuan kredit, alokasi invoice, refund, schedule/visit/status/reminder denied, due date berbeda dari visit |
| MEM-01–02 / DEBT-01 | Profil DEMO, histori/filter, saldo piutang, detail/pelunasan/error/reversal; tidak memakai kontak orang nyata |
| CASH-01–05 | Saldo unknown/hitung awal, pecahan, cash-out error, tutup/discrepancy, owner close preview, audit/history/kebijakan |
| HIST-01–02 | Riwayat periode/empty, detail item/payment/retur/refund, SALINAN, error muat ulang |
| REP-01–03 | Ringkasan, grafik+tabel beberapa periode, unknown HPP, seluruh bagian operasional, filter master, export options/Android picker tanpa path pribadi |
| PRINT-01–03 | Bluetooth/USB denied/empty/profil, kalibrasi/preview/logo DEMO, struk wajib, label/queue/error; jangan klaim kertas sukses dari layar |
| BACK-01–03 | Status backup lokal/Drive offline, nama ekspor, retensi preview/keep; kode kosong saja, jangan recovery/token/akun pribadi |
| CFG-01–06 | Identitas DEMO/zona/currency, fitur/impact, low-price, QRIS DEMO, alerts denied, reset preview lalu batal |
| DISP-01–02 | Empat tema, jadwal lintas tengah malam/error waktu sama, tiga font/preview, toggle screenshot, galeri DEMO |
| LAN-01–05 | Status host dan feedback cabut akses tanpa QR nyata, saran atau aksi Cari, katalog/filternya, draft, dan status pending/retry/stale/confirmed |

Ambil tambahan **Kasir, checkout, filter, tabel/form Gudang, PIN DEMO, laporan,
pengaturan** dalam Bahasa Indonesia dan Inggris pada font Besar + pembesaran
sistem yang digunakan, minimal satu contoh gelap dan satu layar kecil. Periksa
semua digit uang, label, error, tombol dan bagian bawah dapat dicapai; jangan
mengurangi skala sistem hanya agar tangkapan muat. Untuk flow panjang kirim
urutan gambar dan ID, bukan satu gambar terpotong. Semua usulan perubahan
desain nanti harus mempertahankan batas commit, izin, offline/retry dan
invariant yang dijelaskan di sini.
