# Spesifikasi pengembangan aplikasi kasir Flutter

## M5.7.4 · Pendataan dan Penanganan Kedaluwarsa

- Pemilik mengatur **Pendataan tanggal kedaluwarsa** pada Pengaturan toko →
  Katalog, Stok & Fitur → Fitur katalog. Bawaan preset Sederhana dan
  Berkembang mati, Operasional Lanjutan dan Custom hidup. Preferensi toko
  lama, opsi per barang, tanggal, draft dan histori dipertahankan.
- Visibilitas mengendalikan pendataan, menu, filter, ringkasan rutin dan
  reminder. Kelayakan stok memakai tanggal kalender di zona toko dan
  pembatasan batch sejak tanggal kedaluwarsa. FEFO, batch tanpa tanggal,
  reservasi supplier, retur, dan karantina mengikuti kontrak yang berlaku.
- Gudang lokal membuka Penanganan Kedaluwarsa untuk melihat batch expired,
  batch mendekati tanggal dan riwayat pengeluaran. Referensi pada SKU tanpa
  pelacakan hanya informasi. Nilai pool diketahui ditampilkan kepada Pemilik. Saat pendataan mati,
  Pengeluaran stok per batch tetap menyediakan penyelesaian fakta lama.
- Pengeluaran kolektif mengikat semua kuantitas ke pratinjau, alasan dan
  konfirmasi fisik. Satu transaksi atomik mengurangi saldo dan nilai pool
  dengan metode rata-rata bergerak, mempertahankan ledger sumber, sebab
  expired dan audit per peran. Pengulangan payload sama idempoten. Waste
  mencatat penyesuaian persediaan tanpa posting kas, refund atau HPP jual.
- Jendela peringatan menggunakan 3, 5, 7, 14 atau 30 hari dengan bawaan
  5 hari. Preferensi lama disimpan. Sakelar reminder mengikuti izin sistem
  dan pengaturan notifikasi yang sudah ada. Matikan pendataan untuk
  menghentikan reminder kedaluwarsa sambil mempertahankan stok minimum.
- Kontrak kalender, kelayakan, FEFO, pratinjau dan pencatatan menjadi
  dependensi dokumenter M5.18. Lot bahan, kuantitas pecahan dan kebijakan
  domain bahan baku akan tetap terpisah. [Penerimaan](M574_EXPIRY_VISIBILITY_AND_HANDLING.md).

## M5.8.4 · Adaptive Search Refinement

- Quick dan Deep Kasir/Gudang memakai koreksi maksimum satu operasi per
  kueri. Substitusi hanya untuk tombol QWERTY bertetangga, dengan definisi
  tetap dan simetris. Pertukaran bersebelahan serta tambah/hilang satu
  huruf ASCII tetap berlaku. Token produk yang dapat dikoreksi panjangnya
  4–18. Ejaan berulang hanya dibetulkan jika koreksi total tetap satu.
  Kecocokan normal, filter, scope, satuan, ukuran serta kode persis tetap berlaku.
- Pencarian Cepat Pengaturan toko mempertahankan ID/EN, batas hasil,
  ketersediaan dan akses persis ke entri sensitif. Token 4–32 menerima satu
  operasi; token tiga huruf hanya menerima pertukaran yang tidak ambigu.
- Satu huruf manual ASCII pada Kasir Quick/Deep mengurutkan hasil sah
  dengan `receipts DESC` lalu `net_quantity DESC` dalam kelompok kode
  persis dan kelayakan yang berlaku, sebelum relevansi. Statistik diambil
  dari cache rolling 30 hari yang sah, dengan TTL 60 detik. Cache yang
  belum siap memakai ranking normal. Cursor mengikat revisi cache dan
  generasi basis data. Kode persis dari pemindai, input ≥2 huruf dan Favorit
  mengikuti jalurnya masing-masing.
- Saran Quick Gudang lokal untuk satu huruf ASCII manual setelah normalisasi
  memakai kode persis dahulu, lalu `products.last_warehouse_managed_at`
  menurun, relevansi, nama ternormalisasi dan ID sebelum LIMIT. Waktu yang
  tidak diketahui di akhir. Tidak membutuhkan cache penjualan.
- Urutan katalog Gudang adalah Prioritas stok (bawaan), Nama, Terakhir
  dikelola (Last managed) dan Paling laku. Pilihan ketiga memakai nilai
  preferensi lama `WarehouseSort.modified`. Katalog, kelompok dan Deep lokal
  saat pilihan ini aktif mengurutkan waktu naik atau turun, lalu nama dan ID
  searah, dengan waktu kosong selalu terakhir. Kelompok mengikuti SKU
  terbaik yang lolos filter. LAN tetap memakai kapabilitas host.
- V95 menyimpan milidetik jam toko dalam transaksi aksi Gudang per SKU
  yang berhasil. Pembuatan, perubahan nyata master termasuk impor dan foto,
  penerimaan, koreksi, opname, retur supplier, pembalikan Gudang, arsip dan
  pemulihan dihitung. Baca, draf, simpan tanpa perubahan, pembatalan,
  pengulangan idempoten, aktivitas Kasir termasuk retur, alias otomatis,
  efek tidak langsung master global dan pemeliharaan tidak dihitung.
  Data lama tetap NULL. Restore menjaga nilai sumber, tanpa menyalin
  `updated_at` atau waktu pemulihan.
- Prapenyaringan ID wajib mencakup semua kecocokan normal dan calon
  koreksi yang sah. Batas shortlist koreksi tidak membatasi hasil normal.
  Pada V95, saran Gudang aktif tanpa filter untuk satu kata ASCII 4–18
  huruf dapat memakai gabungan ID sebelum penilaian. Pemeriksaan akhir
  tetap memakai skor lengkap. Kueri arsip, filter, satuan majemuk dan
  masukan non-ASCII mempertahankan jalur cakupan penuh.
  Penerimaan khusus +98 merekam empat pengecualian kandidat. Ambang permanen tetap berlaku.
  [Cakupan dan penerimaan](M584_ADAPTIVE_SEARCH_REFINEMENT.md).

## Akses rutin pengelolaan tanpa PIN per peran

- Pengaturan Keamanan pengelolaan menyediakan pilihan terpisah untuk Pemilik
  dan Gudang lokal. Keduanya berawal nonaktif untuk toko dengan PIN dan berlaku
  per pemasangan. Pilihan Gudang memerlukan pola tugas terpisah dan PIN Gudang
  yang sudah disiapkan. Melepas peran Gudang menonaktifkan pilihannya.
- Perubahan memerlukan autentikasi baru dengan PIN Pemilik. Akses tanpa PIN
  melewati permintaan PIN dan biometrik saat masuk rutin ke peran yang dipilih.
  Hak peran, kunci perangkat, kebijakan sesi, autentikasi sensitif, PIN dan
  pemulihan tersimpan, Kunci Kasir, serta pairing LAN mengikuti kontrak masing-masing.
- Migrasi V92 → V93 menambah kebijakan per pemasangan dengan kondisi awal aman.
  Pemulihan arsip mengosongkan pilihan akses rutin dan mempertahankan kredensial.
  Alur penyiapan Pemilik tunggal tanpa mendaftarkan PIN tetap tersedia.

## M5.6.1 · Comprehensive UI/UX Refinement & Design System

Penyempurnaan penutup menerapkan bahasa berbasis hasil yang diketahui,
label konfirmasi pembalikan, status daftar yang saling eksklusif, retry
berdasarkan konteks, dan peringatan stok semantik. Gerbang lintas modul
dan pengukuran perangkat diikat ke [laporan](M561_FINAL_REFINEMENT.md).
Header Kasir mengikuti guliran keranjang dan baru kembali saat daftar
mencapai ujung atas. Kolom pencarian dan aksi kamera/filter tetap di atas
area gulir, dengan pola fokus pencarian yang berlaku. Menekan entri histori
Pencarian Pengaturan toko memulihkan kata kunci dan hasil yang sesuai.
Pratinjau Tampilan menggunakan label **Contoh tombol** tanpa aksi atau
semantik tombol dan mengikuti mode, palet serta font draft.
TalkBack fisik ditunda atas keputusan Pemilik sampai pekerjaan khusus
diinstruksikan. Aksesibilitas otomatis dan tiga perangkat tetap wajib.

Milestone ini menyempurnakan fondasi M5.6 pada aplikasi terkini setelah
seri M5.17.3. M5.18 tetap mencakup Manajemen Bahan Baku & Resep dan
menunggu penerimaan M5.6.1. M5.6 dan milestone lain yang telah ditutup
tetap menjadi histori.

- Gunakan permukaan netral Material 3, warna semantik yang independen dari
  personalisasi, kontrol dengan fokus dan kontras yang teruji, serta status
  dan grafik berlabel. [Panduan UI/UX SkyBee](SKYBEE_UI_UX_GUIDELINES.md).
- Tampilan menyediakan lima palet Emerald, Ocean Blue, Royal Indigo,
  Golden Honey dan Plum, dengan terang/gelap lengkap. Mode terang, gelap,
  ikuti sistem, dan otomatis terjadwal tetap independen dari palet.
  Preferensi font dan zona jadwal lama dipertahankan. Palet yang tidak
  dikenali memakai Emerald. Pratinjau memakai draft, lalu Simpan menerapkan
  pilihan lokal tanpa membuka ulang alur kerja. Backup toko, LAN dan
  keluaran cetak tetap memakai kontrak masing-masing.
- Sediakan hasil pencarian **Palet warna** pada Pengaturan toko →
  Perangkat & Tampilan → Tampilan. Pertahankan pintasan publik Kasir,
  menu bahasa, dan Gudang LAN tanpa menambah izin.
- Audit UI aktual lintas modul, peran dan preset. Gunakan lokalisasi ID/EN,
  hierarki informasi, feedback yang dapat ditindaklanjuti dan konfirmasi
  sesuai dampak. Terapkan pengalaman end user yang setara pada alur normal
  operasional dan `.skybee`. Galeri sintetis berada pada build dokumentasi
  yang diaktifkan khusus.
- Catat audit, keputusan, hasil perangkat dan pengecualian dalam penerimaan.
  Uji ketiga perangkat dan gerbang kesetaraan paket sebelum CLOSED.
  Pembaruan mandiri final mengikuti checkpoint dan pemasangan in-place
  setelah penutupan resmi.

## Penyempurnaan penutup M5.17.3 · Analitik dan rekonsiliasi

- Ringkasan, rincian, dan ekspor memakai pilihan tanggal, karyawan,
  jabatan historis, sumber, zona toko, dan mata uang yang cocok. Saat
  query berjalan, nominal lama disembunyikan dan ekspor belum tersedia.
- Kalender historis memakai fakta yang telah tercatat sebelum akhir
  tanggal laporan pada zona toko. Porsi kalender yang tidak dapat
  dinilai diberi label cakupan. Biaya per jam hanya tersedia bila periode,
  sumber, kelompok karyawan, dan jam kerja aktual dapat dicocokkan.
- Pengeluaran manual sah yang sudah dibayar sebelum cutover dapat
  ditautkan ke slip lama dengan konfirmasi Pemilik. Pelepasan menyimpan
  alasan, membuka kembali pencarian, dan memungkinkan tautan baru.
  Maksimal satu tautan aktif per sumber. Tautan merupakan bukti histori.
- Penggantian biaya usaha yang masih membutuhkan pengakuan kategori atau
  penyelesaian kewajiban sumber tetap Perlu ditinjau di payroll. Saldo
  kasbon mencakup alokasi payroll. Pengembalian tunai langsung dan jatuh
  tempo sintetis berada di luar kontrak.
  [Matriks penyempurnaan](M5173_FINAL_REFINEMENT.md).

## M5.17.3 · Integrasi Keuangan dan Analitik Karyawan

Payroll tetap dapat dipakai secara operasional sebelum cutover. Sesudah
Pemilik mengonfirmasi cutover, pengesahan, pembayaran, kasbon dan koreksi
menjadi sumber beridentitas tetap pada jurnal Keuangan. Posisi awal
tidak menambah beban atau arus kas, dan histori lama tidak diposting ulang.
Sumber dana, kategori, periode dan histori Investor dipertahankan.
Analitik Pemilik membedakan periode kerja, tanggal pengakuan dan tanggal
pembayaran, serta menunjukkan cakupan sumber absensi dan keuangan.
[Kontrak penerimaan](M5173_ACCEPTANCE.md).

## Penyempurnaan penutup M5.17.2 · Penggajian

- Komponen berlaku menurut tanggal efektif dalam rentang masa kerja. Bila
  beberapa revisi berlaku dalam satu periode, Pemilik memilih satu revisi
  secara eksplisit untuk periode itu. Komponen tetap tidak diprorata secara
  otomatis. Revisi V89 tetap menyimpan konteks legacy tanpa tanggal buatan.
- Perhitungan berbasis kuantitas memerlukan konfirmasi atas input manual
  yang lengkap, termasuk nol yang disengaja. Perubahan sumber relevan
  memerlukan tinjau ulang sebelum finalisasi. Histori slip dan pembayaran
  tetap dapat ditelusuri per revisi, dengan saldo hanya pada slip efektif.
- Koreksi angsuran kasbon menambah revisi, audit Pemilik, dan delta alokasi
  secara atomik. Bruto, pembayaran sebelumnya, dan transaksi keuangan
  tetap mengikuti fakta sumber masing-masing.
- Pembuatan draf kolektif melaporkan progres dan membuka kembali draf
  pada periode/karyawan/masa kerja yang sama. Restore Aman memeriksa
  kelengkapan dan reproduksi fakta historis sebelum promosi.
  [Matriks penyempurnaan](M5172_FINAL_REFINEMENT.md).

## M5.17.2 · Penggajian dan Slip Gaji

- Penggajian opsional membutuhkan Manajemen Karyawan. Sederhana,
  Berkembang dan Operasional Lanjutan memakai default OFF. Custom
  memakai ON. Migrasi V88 mempertahankan pilihan toko serta memulai
  flag payroll OFF. Onboarding tidak memerlukan karyawan atau slip.
- Pemilik memilih siklus terpisah dari dasar tarif, serta sumber manual
  atau data absensi yang dapat ditelusuri. Aturan prorata dan cuti
  berbayar ditetapkan eksplisit. PIN dan kartu absensi tidak
  memberikan akses payroll. Gaji pokok dan komponen memakai integer
  satuan uang terkecil dengan pembulatan deterministik.
- Pengesahan mengunci snapshot dan pemakaian sumber/alokasi. Pembayaran
  sebagian, koreksi dan pembalikan memiliki riwayat append-only. Saldo
  operasional dan status pembayaran dihitung dari fakta tersimpan.
- Slip PDF dan rekap XLSX dapat diterbitkan Pemilik secara eksplisit.
  Pajak, iuran dan THR adalah masukan administratif. Posting jurnal
  penggajian masuk cakupan M5.17.3.

## M5.17.1 · Jadwal Kerja, Shift, dan Absensi Karyawan

- Mode Bebas, Jadwal Tetap dan Shift lokal memakai identitas karyawan
  dan periode efektif M5.17. Rencana, kejadian aktual, revisi dan
  keputusan administratif memiliki sumber tersendiri.
- Tanggal kerja memakai kalender dan zona toko. Waktu aktual memakai
  instant, offset, sesi tunggal per karyawan dan histori append-only.
  Koreksi masa kerja mengevaluasi ulang konflik tanpa mengubah event.
- PIN khusus absensi, kartu, relasi Pemilik dan input manual memiliki
  cakupan terbatas. Akun Kasir/Gudang bersama tidak mengidentifikasi
  individu. Gerbang sesi kasir opsional hanya berlaku pada relasi sah.
- Cuti/izin, kuota, lembur, rekap dan ekspor mempertahankan status draf,
  menunggu, disetujui, dibatalkan dan konflik. Kalkulasi penggajian
  menunggu M5.17.2.
- V86 mempertahankan toko V85 dengan fitur absensi OFF. Custom baru
  atau yang diterapkan eksplisit mengaktifkan kemampuan opsional.
  Gerbang penerimaan A01–A49 memakai pengujian relevan pada tiga perangkat.
  [Kontrak dan penerimaan](M5171_ACCEPTANCE.md).
- V87 menyimpan kebijakan kalender efektif dan hubungan jadwal dengan
  periode kerja. Persetujuan setengah hari memakai interval terjadwal
  yang disimpan. Sumber lembur terpisah dan dapat diputar ulang pada
  revisi sesi yang dinilai. Gerbang penyempurnaan R01–R26 berlaku.
  [Kontrak V87](M5171_FINAL_REFINEMENT.md).
- Absensi cepat menampilkan nama dan tindakan yang sah setelah
  verifikasi. Satu izin berlaku 30 detik dari deadline monoton.
  Sesudah tindakan tersimpan, konfirmasi sesuai tindakan tampil lima
  detik dan peringatan yang memerlukan tindak lanjut tetap terlihat.
- V88 menyimpan pengaju tukar shift yang dicatat Pemilik, persetujuan
  Pemilik, alasan dan sumber kedua perubahan jadwal dalam satu
  transaksi. Asal permintaan yang tidak tercatat tetap tidak diketahui.

## M5.17 · Manajemen Karyawan

- Penyempurnaan +81 mempertahankan V85. Periode efektif memakai batas
  terkoreksi, sementara revisi asli tetap tersedia. Tanggal berakhir
  adalah hari pertama berstatus Berakhir Kerja. Kerja kembali harus
  dimulai sesudah batas itu. Tanggal kerja memakai kalender lokal.
  Validator pemulihan memeriksa transisi histori sebelum promosi.
  Akun operator individual ditunda oleh Pemilik.
  [Penyempurnaan akhir](M517_FINAL_REFINEMENT.md).
- Profil karyawan memakai identitas tetap per toko serta kode unik.
  Nama cukup untuk mendaftarkan profil. Jabatan, tipe dan hubungan akun
  adalah metadata administratif. Otorisasi tetap memakai kapabilitas
  Pemilik yang sudah ada.
- Proyeksi profil, riwayat revisi efektif, kode cadangan dan audit ditulis
  atomik. Perubahan penting membutuhkan alasan. Penonaktifan, pengakhiran,
  arsip dan kerja kembali mempertahankan identitas dan histori. Hubungan
  akun Pemilik opsional, unik dan berakhir saat profil keluar dari keadaan
  aktif. Akses Pemilik dan sesi laci toko mengikuti pengaturan tersendiri.
- V85 mempertahankan toko lama dengan modul OFF. Custom baru atau yang
  diterapkan eksplisit mengaktifkan fitur. Pemilik dapat mengaturnya kapan
  saja tanpa menghilangkan data yang sudah ada. Penutupan memerlukan
  penerimaan pada DV8910, Realme C11 dan Poco F6.
  [Kontrak dan penerimaan](M517_ACCEPTANCE.md).

## M5.16.4 · Regresi dan kesiapan rilis internal

- Onboarding dan Pengaturan toko → Katalog, Stok & Fitur → Mode
  Operasional membuka PDF perbandingan lokal sesuai bahasa aplikasi.
  Nilai bawaan berasal dari sumber preset. Legenda membedakan aktivasi,
  persyaratan input, ketersediaan bersyarat dan pengaturan independen.
- Ekspor CSV histori pada SQLCipher boleh melepas lease utama setelah
  menyiapkan snapshot terenkripsi yang konsisten. Penyusunan dan
  pembatalan berjalan pada snapshot privat. Sebelum menyerahkan hasil,
  validasi ulang otorisasi Pemilik dan generasi database aktif.
- Kesiapan internal memakai oracle transaksi menyeluruh, pemulihan
  kedua mode cadangan, Windows, Web dan ketiga perangkat wajib.
  Uji fisik aksesibilitas dan label Code128 bercelah dibatasi ke Poco F6.
  Pemilik menunda dua soak dan mengecualikan partisipasi manual TalkBack
  tambahan. Uji cetak fisik dan penyempurnaan kompatibilitas printer
  ditunda oleh Pemilik (`DEFERRED_BY_OWNER`) dan dikeluarkan dari gerbang
  penutupan. Regresi software label tetap berlaku. Hasil pada bidang putih
  42 × 32 mm dengan celah 2 mm dan syarat pengujian fisik mendatang
  dicatat pada [serah terima printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md).
  Profil gap dapat memisahkan ukuran bidang label dari lebar raster yang
  sudah diukur dan dibatasi oleh printhead. Raster ESC/POS memakai akhir
  label `GS FF` hanya pada profil gap terkonfirmasi. TSPL memakai `GAP`
  dalam satuan metrik.

[Penerimaan M5.16.4](M5164_ACCEPTANCE.md).

## M5.16.3 · Arsitektur, lokalisasi dan kinerja

- ARB Indonesia/Inggris dan API Flutter menjadi sumber terjemahan. Dispatch
  dibangkitkan deterministik, termasuk resolusi kunci histori dan reason.
  Parameter bertipe mengikuti kontrak API. Validator menolak metadata,
  duplikat, kunci dan keluaran yang tidak konsisten.
- Impor, opname, penerimaan dan retur pemasok memiliki batas layanan. Semua
  penulisan otoritatif tetap memakai executor, aturan stok dan otorisasi
  yang sama. Skema V84 mempertahankan struktur dan urutan migrasi.
- Kasir dan Form Produk mempertahankan kepemilikan lifecycle dan fokus.
  Indikator operasi memakai kemajuan yang teramati. Bayar menampilkan
  status setelah sekitar 400 ms dan membedakan akses SQL dari aktivitas
  snapshot backup.
- Pratinjau sumber impor stabil memakai indeks duplikat seluruh file dan
  validasi ulang SQL per halaman. Simpan tetap per kelompok. Laporan
  mempertahankan snapshot konsisten dan aritmetika eksak, dan evaluasi
  loyalitas mempertahankan penelusuran fakta historis.
- Audit memeriksa setiap anggota keluarga pesan yang diproduksi enum,
  daftar atau status historis. Indikator impor memisahkan baris baru yang
  tersimpan, baris menunggu dan kegagalan teridentifikasi. Ekspor menandai
  file Android sukses sesudah verifikasi tujuan selesai.
- Verifikasi host, Chromium dan tiga perangkat fisik dibutuhkan sebelum
  penutupan, termasuk ambang kinerja yang telah berlaku. Satu pemasangan
  mandiri in-place hanya mengikuti keputusan penutupan.

[Penerimaan M5.16.3](M5163_ACCEPTANCE.md) ·
[Penyempurnaan](M5163_FINAL_REFINEMENT.md).

## M5.16.2 · Keandalan operasional dan UX

- Simpan hasil checkout melalui commit atomik yang mengikat draf asal.
  Saat tanggapan hilang, periksa identitas draf itu. Hasil tersimpan membuka
  struk asal. Rollback mempertahankan draf. Pembacaan yang belum pasti
  menahan submit ulang dan menyediakan tindakan pemeriksaan.
- Tinjauan harga memakai fakta harga, promo, admin dan pajak dari kalkulasi
  kanonis. Tampilkan total sebelumnya dan usulan beserta selisih sebelum
  pembulatan tunai. Perubahan material setelah peninjauan memerlukan tinjauan
  lagi. Nominal yang dimasukkan tetap dapat direkonsiliasi, sementara
  konfirmasi pembayaran eksternal terikat ke revisi yang berlaku.
- Pratinjau dan penerimaan membandingkan proposal harga dari fakta yang
  sama, termasuk versi produk, satuan dan alokasi. Perubahan komposisi
  eksplisit mengikuti reset editor kas yang sudah berlaku. Perubahan harga
  atau kebijakan pada draf yang sama mempertahankan nominal dan rincian
  yang sudah dimasukkan. Selisih nontunai melebihi tagihan memerlukan
  pencocokan sebelum simpan. Pencocokan di Bayar tidak menjalankan refund.
- Kegagalan setelah pengajuan harus diperiksa melalui draf dan generasi
  workspace asal sebelum mengizinkan percobaan baru. Selama hasil belum
  pasti, Kasir menyediakan pemeriksaan ulang, termasuk setelah kembali dari
  Bayar. Untuk operasi yang masih berjalan setelah sekitar 400 ms, tampilkan
  indikator tak tentu dengan status tahap kerja atau menunggu snapshot.
- Pratinjau retur memperlihatkan piutang sebelum dan sesudah pengurangan
  serta kewajiban refund yang timbul. Pembayaran refund memakai tindakan
  tersendiri dan pencatatan dana yang sebenarnya.
- Jadwal, batas tunda 1–3 jam dari target, dan koordinasi checkout dengan
  snapshot tetap mengikuti kontrak backup otomatis. Verifikasi kandidat
  pada DV8910, Realme C11 dan Poco F6 mendahului penutupan dan rilis mandiri.

## M5.16.1 · Integritas Bisnis dan Keuangan

Stok masuk membawa bukti kuantitas dan nilai yang diketahui. Pendanaan dari
pembayaran aktual, tagihan pemasok, pembayaran sebelumnya, setoran barang
atau sumber yang belum diketahui dicatat terpisah menurut bukti yang sah.
Klasifikasi sebab selisih stok terpisah dari jenis operasi dan catatan bebas.
Pemilik dapat meninjau ulang penyebab pada selisih yang telah diposting.
Revisi menaut ke operasi asal, menyimpan alasan dan jejak audit, serta
memakai kembali jumlah dan biaya dari sumber tersebut.
Hasil usaha menggunakan biaya diakui yang diketahui dan menandai cakupan
parsial. Penyelesaian pajak internal mengurangi kewajiban yang tercatat.
Agregat uang tetap tepat pada platform yang didukung.

Pemilik dapat menyimpan snapshot periode opsional. Koreksi sah tetap dapat
diposting dan laporan terkini mempertahankan riwayat snapshot. Penetapan
Investor berbasis kesepakatan memerlukan satu versi yang mencakup seluruh
periode lokal. Keputusan historis yang sah mempertahankan kontraknya.

Penyempurnaan akhir M5.16.1 mempertahankan dimensi beban asal pada
reklasifikasi. Cakupan biaya penyedia mengikuti sumber dan filter. Setoran
pajak per sumber dan kolektif memeriksa setiap batas historis pembayaran.
Setoran kolektif memakai identitas pajak tercatat dan rentang penjualan,
alokasi mulai dari sumber tertua serta satu pergerakan dana bank, dompet,
atau cadangan. Untuk laci kas, gunakan setoran per sumber. Koreksi penyebab
stok memerlukan bukti operasi terdahulu dan dapat mencakup sebagian selisih.
Snapshot baru menaut ke konfirmasi Pemilik yang memuat basis dan rekonsiliasi.

## M5.15.5 · Investor, Kemitraan & Pembagian Keuntungan

Pemilik membuka Investor & Kemitraan melalui Pengelolaan → Keuangan.
Setelah aktivasi Keuangan, opsi ini aktif secara bawaan pada Operasional
Lanjutan dan Custom. Sederhana dan Berkembang dapat mengaktifkannya
secara eksplisit. Profil, setoran aktual, atribusi modal historis, hak
kepemilikan, dan hak bagi hasil disimpan terpisah. Penonaktifan tetap
mengizinkan riwayat, pembayaran kewajiban lalu, dan koreksi yang didukung.

Simulasi menampilkan cakupan hasil usaha dan saldo dana. Penetapan
membutuhkan keputusan, periode, dasar, versi kesepakatan atau alokasi
manual dan autentikasi segar. Pembulatan persentase menggunakan sisa
terbesar dengan ID stabil. Penetapan membentuk kewajiban distribusi.
Pembayaran aktual mengurangi kewajiban dan dana tanpa menambah biaya.
Pemasukan, biaya, pinjaman dan prive mempertahankan kontraknya sendiri.
Ringkasan, riwayat modal, riwayat kepemilikan/hak, pembagian, kewajiban
dan laporan individual mengikuti cutoff lokal dan izin Pemilik.
Ekspor individual memuat data sesuai peserta dan izin ekspor keuangan.
Kontrak V82 diterima pada versi `0.5.15+71`. [Bukti penerimaan](M5155_ACCEPTANCE.md).

Penyempurnaan V82 menautkan penetapan historis ke versi kesepakatan dan
revisi peserta yang memenuhi syarat. Periode historis berakhir sebelum
hari lokal arsip atau hilangnya kelayakan karena perubahan peran. Pemilik
meninjau hak dan alasan, mengonfirmasi secara eksplisit, lalu memakai
autentikasi segar. Pengaktifan kembali profil tidak memperpanjang versi
kesepakatan yang terputus. Kewajiban yang sudah ditetapkan tetap dapat
dibayar, termasuk saat opsi Investor & Kemitraan dinonaktifkan.

Sebelum promosi restore, setiap alokasi manual harus cocok dengan
pasangan ID peserta dan nominal satuan minor pada perintah penetapan.
Filter status kini berlaku pada rincian. Total serta grafik usaha tetap
mencakup semua peserta pada cutoff. PDF dan CSV mencatat cakupan tersebut.
[Penyempurnaan terarah](M5155_REFINEMENT_ACCEPTANCE.md).

## M5.15.4 · Analitik Keuangan Lanjutan

Pemilik membuka **Pengelolaan → Laporan → Analitik Keuangan Usaha**.
Ringkasan, perbandingan, profitabilitas, pengeluaran, arus kas, piutang,
kewajiban, pencairan, target dan proyeksi membaca sumber laporan kanonis.
Analitik keuangan memerlukan aktivasi Keuangan secara eksplisit. Akses ke
laporan operasional tetap tersedia melalui jalur sebelumnya.

Tren memakai kelompok hari, minggu, atau bulan dengan batas jumlah titik.
Perbandingan periode berjalan memakai hari lokal yang telah selesai.
Tampilkan kedua rentang, batas cutoff dan status cakupan. Cakupan HPP
parsial membaca kohort biaya diketahui. Saldo diketahui, mutasi dana dan
dana tertunda ditampilkan terpisah. Posisi pemasok memakai kewajiban dan
tanggal jatuh tempo yang didukung pada cutoff. Piutang tanpa alokasi jatuh
tempo yang didukung tidak diklasifikasikan sebagai terlambat.

Sederhana menyediakan ringkasan dan insight dasar. Berkembang menambah
analisis terperinci. Operasional Lanjutan dan Custom juga membuka target
dan batas pengeluaran. Proyeksi penjualan dapat diaktifkan secara eksplisit.
Proyeksi hanya memakai setidaknya tujuh hari penuh bulan berjalan dengan
cakupan yang didukung. PDF/CSV mengikuti izin ekspor laporan keuangan.
Skema 81 menambah satu konfigurasi opsional dan tabel target lokal per
toko, mata uang, bulan dan metrik. Perubahan memakai autentikasi segar.
[Penerimaan dan definisi](M5154_ACCEPTANCE.md).

Rasio kredit memakai bruto checkout termasuk pajak dan administrasi
beserta pokok kredit yang diposting pada transaksi yang sama. Pembalikan
dalam kohort mengurangkan keduanya. Pelunasan dicatat terpisah. Periode
berisi retur tanpa atribusi ke pembiayaan awal, cakupan tidak lengkap atau
basis bersih tidak layak menampilkan status tidak tersedia.

Rasio biaya penyedia memakai biaya pencairan yang secara eksplisit
terkonfirmasi, termasuk nol, dan pokok alokasi terkait pada cutoff.
Perbandingan kategori pada layar, PDF, dan CSV memakai identitas kelompok
dan aturan perubahan yang sama. Ekspor profitabilitas berisi total
seluruh periode dengan pengelompokan, pencarian, peringkat dan satuan
sebagai konteks pilihan layar.

## M5.15.3 · Laporan Keuangan Usaha

Pemilik membuka laporan melalui **Pengelolaan → Laporan → Laporan Keuangan
Usaha** atau **Keuangan → Buka Laporan Keuangan**. Pilihan mencakup Ringkasan,
Laba Rugi, Arus Kas, Posisi Keuangan, Pemasukan & Pengeluaran, serta Rincian
Piutang, Kewajiban & Settlement. Laporan hanya membaca jurnal kanonis dan
snapshot penjualan. Aktivasi keuangan tetap eksplisit.

Periode mengikuti zona toko, dari tengah malam pertama sampai tengah malam
sesudah tanggal terakhir secara eksklusif. Posisi memakai batas akhir yang
dipilih. Penjualan operasional sebelum atau lintas cutover muncul terpisah.
HPP parsial memakai kohort biaya diketahui dengan cakupan berdasarkan nilai
aktivitas absolut. Dana tersedia, dana tertunda, pengamatan dan selisih
rekonsiliasi disajikan terpisah.

Sederhana memperoleh ringkasan. Berkembang juga memperoleh rincian dan
ekspor. Operasional Lanjutan dan Custom juga memperoleh posisi. Pemilik
boleh mengganti pilihan tersebut. Skema 80 menyimpan satu override opsional
pada kebijakan toko dan mempertahankan seluruh fakta keuangan.

PDF menampilkan ringkasan, saldo dan kelompok yang sama. CSV juga memuat
rincian sumber berpaginasi dari revisi data yang sama. Laporan, rincian dan
ekspor memakai otorisasi Pemilik. [Pemetaan dan penerimaan](M5153_ACCEPTANCE.md).

Rincian kelompok Pemasukan & Pengeluaran mengikuti akun, identitas kategori,
nama historis dan label bawaan kelompok yang dipilih, termasuk nilai kosong.
Ringkasan menyediakan rincian saldo dana tersedia per akun pada cutoff,
termasuk pada profil Sederhana. Saldo parsial berisi subtotal yang diketahui.
Perubahan dana periode dan konfirmasi saldo awal disajikan terpisah.

## M5.15.2 · Pencairan Dana & Rekonsiliasi

Pencairan yang telah terjadi memindahkan pokok terbukti dari akun dana belum
cair ke akun bank atau dompet digital. Jurnal menambahkan biaya aktual yang
terbukti dipotong, atau menyelesaikan posisi refund dan biaya yang sudah
diposting bila sumbernya teridentifikasi. Pencairan tidak mencatat ulang
penjualan, pembayaran pelanggan, pajak, HPP, atau gerakan stok. Selisih
yang belum dijelaskan tetap menjadi pokok tertunda di akun penyedia.

Kaki tender asli menentukan hak yang dapat dialokasikan. Akun bank atau
dompet digital menandakan penerimaan langsung, akun dana belum cair
menandakan penerimaan tertunda. Pemetaan baru berlaku pada sumber baru.
Pemilik mengonfirmasi dana awal dan penyedia. Pencairan batch dan sebagian
menyimpan alokasi dalam unit minor tepat. Pembalikan adalah fakta terpisah.

V78 menerima saldo awal positif yang disahkan pada cutoff atau pembukaan
akun individual sebagai lot tersendiri. Refund mengikuti bukti pendanaan
aktual. Potongan refund dan fee hanya berlaku pada penyedia yang terbukti.
Revisi fee mempertahankan selisih clearing yang terutang atau dapat ditagih.
Bruto dibatasi oleh sisa lot terpilih. Riwayat V77 yang melampaui bukti
tetap terlihat sebagai bruto eksternal yang belum didukung. Pemilik dapat
mencatat tinjauan atas observasi tersebut tanpa perubahan saldo. Pemilik
dapat memilih satu akun tujuan aktif untuk pencairan aktual tanpa mengubah
default. Penyelesaian terbatas atas kewajiban yang sudah tercatat tersedia
saat opsi pencairan atau batch nonaktif.

V79 mengizinkan penyelesaian terbatas atas lot dan bukti yang sudah tercatat.
Saldo yang belum diamati memerlukan opsi pengamatan aktif. Pencocokan yang
tersisa memakai bukti dan posting sah yang sudah tercatat. Koreksi kredit
penyedia menambah pembalikan tertaut sesuai urutan dependensi. Refund yang
terbukti dapat dipotong bertahap tanpa menggandakan fakta pengembalian.
Selisih sisa yang didukung dan bruto eksternal yang melampaui bukti dihitung
terpisah. Satu pencairan menampung sampai 320 sumber dalam satu posting
atomik, dengan batas permintaan tersimpan 32.768 karakter. Simpan bukti
mutasi dan biarkan pencairan yang melebihi salah satu batas belum tercatat.

Rekonsiliasi mencatat pengamatan Pemilik pada tanggal dan waktu lokal
toko. Perbandingan saldo memakai cutoff yang sama. Saldo awal yang belum
diketahui tidak menghasilkan status cocok. Hasil hitung fisik berasal dari
sesi laci yang sudah direkam. Bukti mutasi dapat ditautkan ke catatan yang
sudah ada, termasuk sebagian nominal. Pengamatan, pencocokan dan pembukaan
ulang tautan tidak membuat posting dana.

Aktivasi Manajemen Keuangan Usaha tetap eksplisit. Profil Sederhana
memulai semua kontrol nonaktif. Profil Berkembang menyediakan pencairan,
batch, sebagian, dan pengamatan saldo. Profil Operasional Lanjutan dan
Custom juga menyediakan pencocokan terperinci dan perkiraan pencairan.
Hanya Pemilik dapat mengakses kontrol ini dan menyelesaikan hasil kasir
yang terhambat. Pengiriman yang belum diposting dapat ditutup dengan alasan,
sedangkan hasil yang tersimpan tetap dipertahankan.
[Penerimaan](M5152_ACCEPTANCE.md).

## Koreksi pascapenutupan M5.15.1

Skema 76 menyimpan revisi keterangan transaksi laci dan upaya pengiriman
secara aditif. Pemilik dapat memperbaiki kategori atau catatan tanpa
mengubah kaki jurnal dan sesi. Pratinjau edit memperhitungkan pembalikan
asli. Pemulihan mengulangi identitas yang sama sampai hasil dapat diakui
atau upaya yang belum tercatat dibuang. Restore menjaga identitas yang
sudah tercatat dan menyisihkan antrean sumber. Filter status dan peran
pencatat berlaku pada transaksi manual.
[Laporan koreksi](M5151_POST_CLOSURE_CORRECTION.md).

## M5.15.1 · Pemasukan & Pengeluaran

Tambah sumber manual bertipe untuk pemasukan lain, biaya dibayar, modal, prive,
transfer, perolehan aset, penerimaan pinjaman dan pembayaran pokok. Gunakan jurnal
kanonis, bukti posting dan audit dalam commit yang sama. Pemilik mengelola
kategori, kebijakan dan koreksi. Kasir hanya dapat memasukkan jenis pemasukan/biaya
yang diizinkan ke akun laci terpetakan, tanpa akses saldo atau riwayat usaha.
Pisahkan saldo arsip dan sediakan resolusi terbatas untuk transfer nyata,
terkonfirmasi, dengan posisi diketahui. Dana tertunda tetap mengikuti penyelesaian
pembayaran yang direncanakan pada tahap berikutnya.
[Kontrak dan penerimaan](M5151_ACCEPTANCE.md).

## M5.15 · Fondasi Manajemen Keuangan Usaha

**Pengelolaan → Keuangan** membuka saldo tercatat, akun, saldo awal,
pemetaan dan riwayat untuk Pemilik. **Pengaturan toko → Pajak &
Keuangan → Manajemen Keuangan Usaha** membuka editor yang sama.
Pencarian juga menuju akun, saldo awal dan pemetaan dalam ID/EN.
Sederhana memulai dengan kontrol lanjutan terlipat. Profil Berkembang,
Operasional Lanjutan dan Custom menampilkan kontrol. Toko migrasi yang
belum memilih profil memakai panel ringkas. Pergantian atau reset
preset tidak mengubah saldo, pemetaan, pajak, maupun aktivasi.

Aktivasi eksplisit memakai posisi pada cutoff yang dicatat saat
konfirmasi dalam zona toko. Pemilik meninjau bukti persediaan, piutang,
hutang supplier, refund terutang, kredit supplier, pajak tercatat dan
observasi fee yang sudah tersedia. Nilai pembukaan kas dan bank berasal
dari konfirmasi Pemilik; nilai kosong menyatakan tidak diketahui.
Posisi awal memakai akun penyeimbang pembukaan. Aktivasi mengambil
posisi dan menyalakan posting dalam transaksi yang sama. Penjualan lama
tetap bisa dilihat dari riwayat operasional dan tidak menjadi omzet baru.
Penjualan dan penerimaan barang tetap tersedia sebelum pengaturan.

Skema 73 memproyeksikan sumber transaksi ke jurnal immutable dalam
transaksi SQLCipher/SQLite yang sama pada host. Identitas sumber,
waktu, zona, mata uang, skala, cakupan dan riwayat pemetaan dipertahankan.
Jurnal seimbang dalam unit minor integer. Bagian pecahan nilai
persediaan yang tersimpan pada presisi HPP dipertahankan dalam residual
integer yang juga seimbang. Event laci yang menyertai pembayaran
merupakan bukti gerakan asli. Gerakan laci mandiri tetap mempunyai
referensi sesi dan counterpart tak terklasifikasi jika belum diketahui.

Dana belum cair dipisahkan dari dana tersedia. Akun bank menunjukkan
catatan internal. Fee estimasi dan aktual tetap terpisah. Pajak historis,
HPP parsial, tujuan tidak diketahui dan pembukaan tak diketahui tampil
sebagai cakupan. Pemasukan/pengeluaran manual, rekonsiliasi payout,
laporan keuangan lengkap dan analitik ada pada tahap lanjutan.
[Kontrak sumber dan bukti M5.15](M515_ACCEPTANCE.md).

### Koreksi pascapenutupan · V74

Sumber tunai laci pada pembayaran, refund dan koreksi yang terbukti
mengikuti pemetaan keuangan saat posting walau jurnal fisik dimatikan.
Asal eksternal, tidak diketahui, dan tunai tanpa pemetaan tetap berbeda.
Migrasi V73 membuat kompensasi seimbang untuk kaki akun yang salah
klasifikasi dengan epoch historis dan tautan jurnal asli.

Akun baru setelah aktivasi meminta saldo awal nol terkonfirmasi, nominal,
atau belum diketahui. Akun V73 yang belum mempunyai saldo awal dan belum
memiliki mutasi akun dapat dikonfirmasi pada waktu sekarang. Konfirmasi
Pemilik dan fakta saldo awal berjalan atomik, menaut offset pembukaan
sendiri, serta mempertahankan cutoff global.

Kelengkapan jurnal dicek dua arah di arsip. Cohort prapembukaan
ditetapkan dalam transaksi aktivasi. Bukti posting V74 mencatat
identitas sumber, epoch dan zona, termasuk posting bernilai nol.
V73 tidak memiliki bukti independen kelengkapan untuk sumber lama
tanpa header; migrasi mengabadikan keterbatasan tersebut.
[Penerimaan koreksi](M515_POST_CLOSURE_CORRECTION.md).

## M5.14 · Manajemen Pajak

Pemilik mengatur pajak melalui **Pengelolaan → Pengaturan toko → Pajak &
Keuangan → Manajemen Pajak**. Basis lama dan keempat preset baru mulai
nonaktif. Aktivasi memerlukan pratinjau dan konfirmasi. Konfigurasi lanjutan
terlipat saat nonaktif dan dapat dibuka melalui menu atau Pencarian Cepat.
Pergantian atau reset preset mempertahankan status, aturan, penetapan dan
fakta yang telah dicatat.

Aturan pajak dan mode harga masing-masing mewarisi nilai eksplisit pertama
dari SKU, kelompok pajak SKU, kategori, lalu default toko terkonfirmasi.
Penetapan non-pemungutan eksplisit menutup pewarisan aturan. Biaya admin
memiliki aturan dan mode sendiri. Di editor klasifikasi, **Tidak diubah**
mempertahankan nilai masing-masing target dan **Ikuti induk** menghapus
override hanya pada pilihan tersebut. Harga SKU baru dan impor mengikuti
kontrak katalog dan perlakuan default yang berlaku. Ketidaktersediaan
aturan dan barang gratis yang memerlukan perlakuan khusus menahan checkout.

Tanggal mulai dan akhir eksklusif baru menggunakan tengah malam zona toko.
Jendela tersimpan adalah instant UTC dan revisi lama tetap pada instant
awal. Pratinjau menampilkan perubahan saat ini dan pada batas jadwal,
termasuk harga pelanggan dan neto untuk ecer, grosir, satuan jual berharga,
serta admin. Konfirmasi memverifikasi ulang revisi, aturan, harga dan
penetapan. Harga induk katalog tidak ditulis ulang.

Mesin menggunakan integer unit minor dan faktor rasional. Snapshot komponen
menjaga tarif, faktor, DPP, asal aturan dan mode, jendela serta revisi. Retur
dan pembatalan memakai fakta asal dan alokasi kumulatif. Laporan pajak
menyajikan neto sebelum pembulatan, potongan kas, neto tercatat serta DPP
dan pajak menurut komponen. Detail retur historis menunjukkan referensi
penjualan, koreksi pajak, pengurangan piutang, kewajiban dan refund dibayar.
Pelunasan kasbon dan payout bukan kejadian pajak dan pajak terusan keluar
dari omzet barang, laba dan dasar poin/tier. Struk dan CSV adalah catatan
operasional. [Penerimaan dan kontrak M5.15](M514_ACCEPTANCE.md).

## M5.13.2 · Foto produk Android

Waktu pencarian, thumbnail dan overhead mengikuti
[kebijakan kinerja bertingkat v1](PERFORMANCE_POLICY.md). Foto dan placeholder
mempertahankan akses pengguna ke hasil teks, scan dan checkout.

Skema rilis V93 menampung kebijakan akses rutin per peran. Skema foto V94
menambah tabel dan preferensi sendiri dengan bawaan Mati. Upgrade pada
pemasangan yang sama mempertahankan kebijakan PIN. Restore Android dan Web
membatalkan kebijakan lokal dari sumber. Arsip V93 resmi memakai jalur
data bisnis tanpa metadata foto. Arsip V94 menyatakan penyertaan atau
pengecualian foto secara terautentikasi. Basis data V93 eksperimen foto
atau bentuk skema yang tidak konsisten ditolak sebelum promosi.

Foto produk bersifat opsional per identitas barang. Seluruh satuan memakai
identitas yang sama dan varian dengan identitas tersendiri dapat memiliki foto
sendiri. Pengaturan Pemilik **Katalog & Stok → Foto produk** mengikuti
registry dan Pencarian Cepat ID/EN. Bawaan setiap preset dan migrasi adalah Mati.
Mode Mati menyembunyikan foto dan mempertahankan file. Kamera internal dapat
memfokuskan pratinjau, menyalakan lampu bila didukung dan mengambil ulang.
Pemilih sistem membaca berkas terpilih. Jika aktivitas pemilih mengunci
sesi, masukan pilihan hanya tersedia sementara dan peninjauan foto
memerlukan otorisasi kembali. Aplikasi menyimpan JPEG yang sudah
dikoreksi orientasi dan dibersihkan dari metadata sumber dalam penyimpanan privat.

Kasir dan Pencarian Cepat memakai slot 38 dp, Pencarian Mendalam dan Gudang
44 dp, Favorit 40 dp, serta rincian dan editor 160 dp. Teks dan kontrol tetap
dapat digunakan saat foto sedang dimuat atau tidak tersedia. Struk dan laporan
tetap memakai data bisnis tanpa foto. SQLCipher menyimpan metadata dan referensi
logis. Master terenkripsi berada di luar payload database. Pengarsipan barang
mempertahankan foto. Hapus permanen dan lepas foto memungkinkan pembersihan
aset sesudah commit dengan perlindungan terhadap proses backup/restore aktif.

Backup Aman dan Backup Sederhana menerima opsi foto pada cadangan manual.
Jadwal tetap mencadangkan data bisnis. Arsip dengan foto mengikat master ke
generasi dalam snapshot dan divalidasi lengkap sebelum pemulihan. Arsip lama
dan arsip yang mengecualikan foto tetap dapat memulihkan data bisnis.
Aplikasi tidak mengirim aset ke klien LAN atau menampilkan foto di Web.
Penerimaan mengikuti E01–E10, gerbang perangkat dan desain SkyBee.
[Laporan penerimaan](M5132_ACCEPTANCE.md).

## M5.13.1 · Pengaturan toko dan Pencarian Cepat

Pengaturan toko menampilkan delapan kelompok yang dapat dibuka bersamaan,
beserta Tentang SkyBee dan Zona bahaya. Setiap judul kelompok dan kedua
baris terpisah memiliki ikon Material bergaris di sisi awal. Akses
Pemilik mengikuti sesi yang berlaku. Pengaturan memakai editor dan sumber data yang sama dari
menu biasa, hasil pencarian, dan shortcut operasional. Pengaturan
identitas dan isi struk memiliki transaksi penyimpanan terpisah.
Perubahan opsi profil tetap melewati pratinjau, pemeriksaan revisi,
ketergantungan, dan konfirmasi.

Pencarian cepat lokal memakai label ID/EN, alias dua bahasa, dan konteks
jalur. Maksimal 12 hasil membuka kontrol atau pemilih yang benar.
Riwayat hingga tiga kueri berhasil disimpan di preferensi lokal
instalasi dan terlihat saat kotak kosong sedang fokus. Skema toko 71
dipertahankan. Editor menyelesaikan tujuan bersyarat dari konfigurasi
aktual setelah akses Pemilik diperiksa. Jika kontrol belum tersedia,
hasil mengarah ke pemilih atau prasyarat yang sesuai, seperti panel
sambungan Drive, jenis biaya admin, atau periode loyalitas.
[Kontrak dan penerimaan](M5131_ACCEPTANCE.md) ·
[Koreksi pascapenutupan](M5131_POST_CLOSURE_CORRECTION.md).

## M5.13 · Metode pembayaran dan dua komponen biaya

Metode pembayaran custom memiliki identitas, jenis dan pengaturan tersendiri.
Kasir memakai dropdown yang sama, dapat mencatat beberapa pembayaran
nontunai dalam Campuran dan mendeklarasikan instrumen pada pelunasan.
Tunai, mode Campuran dan Kasbon semua mengikuti kontrak operasional
sebelumnya. Pintasan QRIS berlaku untuk semua instrumen QRIS pada penjualan
baru. Setiap pengaturan dan gambar QRIS hanya dapat diubah Pemilik.

Biaya transaksi merupakan estimasi biaya merchant pada sumber pembayaran
terkonfirmasi. Biaya admin merupakan tagihan layanan yang diaktifkan
secara eksplisit dan terpisah oleh Pemilik. Dasar cakupan memakai harga
sesudah promosi dan sebelum penukaran poin. Biaya admin tidak bergantung
pada metode pembayaran dan muncul pada keranjang dan struk bila ditagihkan.
Nilai biaya penyedia yang tidak diketahui tidak diproyeksikan sebagai nol.
Data lama tetap sesuai nominal asli. Kebijakan retur memakai snapshot
yang ditagihkan.

Sejak skema 71, satu refund menyimpan metode aktual secara independen
dari referensi opsional ke kejadian pembayaran penjualan atau pelunasan.
Kasir memilih tunai, metode bawaan, custom aktif, atau metode historis
yang diarsipkan bila referensi dan sisa kapasitasnya sah. Pilihan di luar
laci tetap tersedia bila instrumen aktual belum diketahui. Payout tunai
mengikuti pencatatan laci yang berlaku. Nominal untuk pelanggan
tetap mengikuti kewajiban retur.

Pemilik mengonfirmasi atau mengoreksi biaya penyedia refund dengan
autentikasi baru dan alasan. Observasi berversi membedakan belum diketahui,
nol terkonfirmasi, dan nominal aktual. Laporan mengelompokkan payout menurut
metode aktual dan menampilkan biaya refund secara terpisah. **Laba kotor
barang setelah estimasi biaya transaksi** memakai laba kotor barang
dikurangi estimasi MDR pembayaran masuk. Cakupan HPP dan MDR mengikuti
kontrak lama. [Kontrak nominal, UI dan penerimaan](M513_ACCEPTANCE.md).

## M5.12 · Poin Belanja & Tingkatan Loyalitas Otomatis

Poin dan tier independen serta hanya aktif dengan persetujuan Pemilik.
Kasir dapat menautkan member pada draf, memilih harga SKU Otomatis,
Pelanggan umum atau Eceran, dan menukar poin sebelum perhitungan tender.
Eceran mengecualikan promo dan penukaran tanpa mengganti satuan fisik.
Harga, HPP, pembayaran bawaan dan kasbon tetap memakai jalur komit yang sama.

Poin pendapatan mengikuti nilai bersih lunas dan kebijakan saat penjualan.
Pelunasan final mengkredit hak pending. Retur membalik perolehan dan
mengembalikan bagian penukaran memakai alokasi serta masa berlaku asal.
Tier memakai aktivitas lunas dengan hari pembelian zona toko. Manfaat dapat
mengalikan poin dan memilih kategori hanya pada mode kategori otomatis
member. Assignment manual dan histori dipertahankan.
Metode pembayaran custom dan analitik lanjutan tetap ditunda.

## M5.11 · Adaptive Multi-Unit Inventory & Sales

Satu SKU memakai satu saldo dan HPP dengan satuan dasar tetap diskret.
Satuan tambahan berlaku langsung terhadap dasar melalui faktor bulat positif.
Satuan hanya berlaku untuk pembelian, penjualan, atau keduanya sesuai pilihan.
Satuan nonaktif dan perubahan faktor tetap mempertahankan identitas dan
snapshot sebelumnya. Berat dan volume tetap atribut ukuran varian.

Pencarian tetap menghasilkan satu SKU. Kasir menambah satu unit dasar lewat
ketukan nama barang atau barcode dasar. Dari baris keranjang, **Ubah satuan**
dapat mengganti jumlah eceran dengan dus atau menambah dus sambil menyisakan
eceran. Barcode satuan bersifat opsional untuk perubahan ini. Jika dipindai,
barcode satuan yang terdaftar menentukan satu target secara persis. Nama atau
alias satuan yang ambigu perlu pilihan kasir.
Gudang memakai satuan pembelian yang sesuai untuk input stok awal, penerimaan
dan opname. Jumlah gabungan dan nilai disimpan dalam basis dasar. Perubahan
revisi material perlu tinjauan sebelum posting. Barcode satuan pada opname
membawa pilihan satuan ke editor hitungan. Pada toko LAN, opname tetap
dijalankan di host sesuai [matriks aksi Gudang LAN](M55_LAN.md#matriks-aksi).

Mesin M5.10 membandingkan harga eceran, grosir, kategori, harga satuan dan
promo sesuai eligibility. Ambang SKU memakai jumlah dasar. Harga satuan
berlaku untuk satuan yang dipilih secara eksplisit. Alokasi minor, HPP, batch,
struk, retur dan laporan memakai fakta transaksi. Checkout dan posting
mempertahankan atomisitas, idempotensi, izin dan arsitektur transaksi yang ada.

Kemasan lama mempertahankan faktor dan akses pembelian historis. Kasir V67
memasukkan jumlah dasar secara manual. Jalur ini tetap tersedia setelah
migrasi, dengan kelayakan jual eksplisit untuk satuan yang baru dikonfigurasi.
Preset Sederhana baru mematikan kemampuan multisatuan. Berkembang dan Lanjutan
mengaktifkannya sebagai opsi per SKU. Salin konfigurasi kandidat tanpa ID dan
barcode antar-SKU. CSV/XLSX eksternal dapat memetakan satu satuan tambahan
per baris produk melalui kolom Indonesia atau Inggris, dengan preview dan
validasi katalog M5.9. Ekspor resmi V2 memakai JSON untuk semua konfigurasi
satuan. Gudang LAN, backup, restore, Web dan jalur perangkat lemah mengikuti
penerimaan yang sama. Poin dan tier dilanjutkan pada M5.12.
Advanced Reporting & Analytics tetap direncanakan dengan
fondasi M5.10. [Cakupan dan bukti](M511_FINAL_REPORT.md).

## M5.10 · Harga adaptif dan promosi

- Pemilik mengelola kategori harga pelanggan dan maksimal satu kategori
  eksplisit per member. Pengecualian SKU menggantikan diskon umum kategori.
  Kategori dinonaktifkan dengan arsip dan transaksi historis tetap utuh.
- Mesin membandingkan eceran, tier grosir dan kategori untuk harga normal.
  Promo produk memakai eceran. Skenario promo transaksi memakai subtotal
  normal eligible. Skenario promo barang mengalokasikan unit pembelian,
  hadiah dan paket yang benar-benar tersedia. Satu unit hanya menerima satu
  penerapan. Harga yang sama dengan baseline mengutamakan baseline.
- Paket virtual mengeluarkan stok SKU asli. Pencarian kombinasi paket
  terhubung dibatasi agar latensi tetap dapat dikendalikan pada ARM32 dan
  Web. Pelanggaran batas memerlukan koreksi keranjang atau konfigurasi.
  Kasir menambahkan barang hadiah secara eksplisit.
- Jadwal memakai zona waktu toko dan satu waktu evaluasi. Awal tanggal/jam
  inklusif, tanggal akhir inklusif, jam akhir eksklusif. Ekor jadwal lintas
  tengah malam memakai hari mulai selama tanggalnya masih sah.
- Draf menyimpan fakta harga yang disetujui. Checkout memvalidasi ulang
  harga, member, waktu, aturan, stok, pembayaran dan HPP dalam satu commit.
  Peringatan harga rendah memakai bukti untuk biaya dan harga yang sama.
  HPP belum diketahui tetap terpisah dari nol sah. Retur memotong alokasi
  historis secara berurutan dan menjaga total refund dalam nilai settlement.
- Simulasi Pemilik mengevaluasi keranjang contoh tanpa menulis transaksi.
  Estimasi volume memakai laba setara dengan biaya lengkap dan laba positif.
  Paket Gudang LAN tetap beroperasi pada katalog dan stok terotorisasi host.
- Penerimaan ARM32 memakai definisi M5.8. Scan→keranjang berakhir saat
  barang masuk ke draf, submit checkout mencakup waktu menunggu database,
  dan respons awal UI diukur tersendiri. Lookup dan checkout gabungan
  dilaporkan tanpa ambang baru. Toleransi snapshot M5.9 hanya berlaku untuk
  workload pembaruan atribut yang disetujui.
- Toleransi lease snapshot M5.10 pada Realme C11 berlaku selama integritas
  terjaga, UI responsif, dan hasil uji bebas ANR atau deadlock. Batasnya
  7 detik untuk fixture 101 produk dan 20 detik untuk fixture stress
  10.001 produk. Operasi checkout, harga, dan pencarian memakai ambang
  normal masing-masing.
  [Penerimaan P01–P16](M510_FINAL_REPORT.md).

## M5.9 · Katalog dan struk digital

- Pemilik dapat membaca XLSX, CSV dan TSV lokal, menetapkan tipe data,
  lembar, header, locale dan pemetaan. Format SkyBee berversi dan file
  generik memakai peninjauan serta penulis domain yang sama. Pemetaan
  tersimpan lokal berisi pilihan kolom untuk sidik jari header.
- SKU/barcode cocok persis dan konflik lintas identitas diblokir. Master
  memakai ID sumber yang diperiksa atau nama persis yang unik. Konfirmasi
  meninjau sampai 100 baris. Pencatatan memakai kelompok maksimal dua baris
  yang masing-masing atomik sehingga operasi kasir dapat berjalan di antaranya.
  Kelompok yang berhasil tercatat tetap tersimpan. Pembaruan atribut membutuhkan
  backup lokal terverifikasi di Android. Stok pembukaan hanya untuk produk baru
  melalui jalur penerimaan. Histori dan saldo keuangan tetap memakai
  alur bisnis masing-masing.
- Ekspor katalog dan master memakai format impor yang sama. Template
  tersedia dengan header ID/EN. Saldo stok berjalan dan batch historis
  dikecualikan. Restore tetap memakai format backup.
- Jika pemilih Android memicu kunci Pengelolaan, pilihan berkas atau
  lokasi disimpan sementara dalam alur terkait. Buka katalog dan tulis
  ekspor hanya dengan izin Pemilik yang berlaku. Penulisan diverifikasi
  melalui pembacaan kembali dari penyedia dokumen.
- Kasir dapat membagikan struk setelah transaksi tersimpan. Pemilik dapat
  membagikan salinan dari riwayat. Teks/PDF memakai snapshot, mengecualikan
  kontak member, dan tidak menyelesaikan kewajiban struk fisik. Web mengunduh
  berkas secara lokal. [Penerimaan M5.9](M59_FINAL_REPORT.md).

## M5.7.3 · Harga beli referensi dan laba kotor parsial

- Saat stok awal barang terlacak kosong atau nol, simpan Harga beli yang
  diisi beserta basis unit atau kemasan untuk saran penerimaan. Kebijakan
  wajib hanya menentukan validasi. Biaya kosong tetap tidak diketahui.
  Biaya Rp0 memerlukan pengakuan. Nilai stok awal nol dan rata-rata belum
  tersedia. Pembelian aktual tetap memakai biaya yang dikonfirmasi pada nota.
- Laba kotor parsial memakai penjualan bersih bertanda dan HPP snapshot
  dari baris yang sama dan berstatus diketahui. Total HPP/laba tetap kosong
  apabila ada HPP tidak diketahui. Cakupan memakai jumlah nilai absolut
  tiap baris penjualan, reversal, atau retur, setelah diskon dan pembulatan.
  Jumlah nilai absolut nol menghasilkan persentase kosong.
- Ringkasan, grafik/tabel harian, mingguan dan bulanan, pengelompokan barang,
  kategori dan supplier, serta CSV/XLSX membedakan lengkap, parsial, belum
  diketahui dan tanpa transaksi. Pengelompokan supplier mengikuti alokasi
  yang dapat dibuktikan. Refund penyelesaian, pelunasan dan penurunan nilai
  karantina tetap terpisah. Pemilik membuka rincian biaya bila diperlukan.
- Penyiapan Android menampilkan jalur Drive dan berkas Android. Label
  pemulihan Web mengikuti rute ruang kerja Web. Kontrak arsip tetap berlaku.

## M5.7.2 · Penyempurnaan penerimaan

Paket A mengatur input PIN melalui papan angka aplikasi dengan empat digit
kanonik, penghapusan satu digit dan stabilisasi koreksi 200 ms untuk kiriman
otomatis. HID, Enter, IME, tempel dan autofill tidak memasok PIN. Penyiapan
pemilik tunggal menyediakan pilihan PIN sekarang atau **Mulai tanpa PIN**.
Setelah pendaftaran melalui Pengaturan, mode terbaca kembali dari data
tersimpan saat sesi Pemilik pulih. Otorisasi peran dan pemulihan akses tetap
mengikuti kebijakan yang berlaku.

Pemulihan Android dari penyiapan atau pengaturan dimulai dengan memilih dan
mengidentifikasi arsip lokal atau Drive. Backup Aman dan arsip portabel lama
meminta Kode-A atau QR pemulihan. Backup Sederhana V2 dapat dipulihkan tanpa
kode pada pemasangan baru atau perangkat lain. Ketergantungan pada kunci
pemasangan asal tetap berlaku bagi Backup Sederhana V1. Arsip Web yang
didukung meminta frasa sandi Web. Validasi, pratinjau, konfirmasi dan pemeriksaan
izin dilakukan sebelum aktivasi. Rincian tercatat pada
[spesifikasi M5.7.2](M572.md).

Paket B memakai kartu alamat opsional yang sama pada penyiapan dan identitas
toko. Kode pos lima digit memakai referensi wilayah Indonesia yang dipatok
dan dibundel saat build. Pengisian otomatis berhenti pada tingkat kecamatan.
Kecamatan ambigu meminta pilihan dan desa/kelurahan selalu dipilih pengguna.
Pilihan wilayah berjenjang, detail teks, serta pengisian manual tetap tersedia.
Simpan alamat siap tampil dan metadata pilihan aktual pada skema 63.
Pertahankan alamat bebas lama dan keluarkan dataset referensi dari arsip toko.

Paket C memisahkan penyiapan toko baru dan pemulihan toko lama. Penyiapan baru
memakai nama mode operasional, perbandingan offline dan Simulasi M5.8, lalu
tinjauan pilihan nonrahasia yang dapat diedit. Langkah mengikuti pilihan
PIN dan pola kerja. Pemilik tunggal boleh menunda PIN sampai nanti dan
tetap meninjau sebelum komit. Sumber pemulihan memilih format arsip dahulu
dan melewati penyiapan toko baru setelah aktivasi. Aksi LAN tetap tersedia
dalam operasi, terpisah dari header penyiapan.

Lembar pemulihan akses Pemilik menyediakan Salin, Bagikan, Cetak, Email
dan Unduh PDF sesuai dukungan perangkat. Ekspor perlu persetujuan sadar
dan berhenti ketika rute atau otorisasi tidak berlaku. Isi draf email hanya
memuat metadata dan petunjuk, dengan lampiran dipilih pengguna. Kode dan
lembar ini terpisah dari format pemulihan Backup Aman.

Paket D.1 memperbaiki siklus ekspansi Kasir & Pembayaran. Pemilik mengatur
isi struk tingkat toko dengan visibilitas alamat, kode pos, telepon toko,
dan catatan kaki. Pratinjau langsung memakai komposisi dan tata letak yang
sama dengan struk tanpa membuat penjualan atau pekerjaan cetak. Kode pos
hanya dipisah jika metadata alamat tersedia. Simpan pengaturan menerapkan
pilihan pada snapshot transaksi berikutnya. Preferensi tersimpan di skema
64 dan ikut backup/restore. Kebijakan struk dan profil printer terpisah.

Paket D.2 menerapkan bawaan pintasan langsung Kasbon dan Retur Penjualan di
layar utama Kasir. Keduanya nonaktif untuk Sederhana, Berkembang dan
Lanjutan, serta aktif untuk Custom. Kasir → Lainnya selalu memuat kedua
daftar, termasuk saat kedua pintasan tampil. Pilihan memengaruhi navigasi
saja, sedangkan metode pembayaran Kasbon mengikuti pengaturannya sendiri.
Bawaan berlaku pada toko baru, penerapan mode atau reset eksplisit.
Upgrade dan restore membaca pilihan tersimpan. Pada toko berjalan,
penerapan dan reset preset mempertahankan preferensi favorit serta
pembayaran, member, dan pencatatan kas yang dimiliki toko.

Indikator printer Kasir mengamati registrasi dan tautan printer terpilih.
Tanda tambah membuka penyiapan, titik merah menandai printer terdaftar
yang belum tersambung, dan titik hijau memerlukan bukti tautan aktif.
Progres dan kondisi yang belum dapat dipastikan punya keterangan
aksesibel. Pengamatan mengikuti peristiwa dan lifecycle tanpa polling
atau sambungan tambahan. Web menampilkan keterangan dukungan Android.

Kartu Barang Favorit menyamakan tinggi dalam kelompok dengan tinggi kartu
tertinggi, menyelaraskan harga dan menyediakan nama serta varian lengkap.
Setelah pembacaan sukses, jendela riwayat yang kosong menampilkan pesan
**Belum ada barang favorit** beserta petunjuk penjualan. Pemuatan, kegagalan
dan kandidat yang sudah terperingkat tetapi sedang tidak layak jual memiliki
tampilan sendiri. Hasil filter pencarian tetap terpisah. Kartu memakai
kelayakan, urutan dan pembelajaran M5.8 yang sama.

Paket D.3 mempertahankan kueri dan filter Quick Search saat fokus Kasir
berpindah. Saat fokus kembali, pembacaan halaman pertama memvalidasi ulang
katalog, stok, harga, reservasi, dan generasi basis data sebelum menampilkan
saran. Respons usang tidak berlaku untuk permintaan baru. Input kosong
tanpa filter kembali ke tampilan awal. Filter pada input kosong tetap
memakai daftar dalam panel Kasir.

Kolom Kasir yang fokus memakai lebar panelnya; tombol kamera dan filter
tampil kembali setelah fokus dilepas. Panel saran mengikuti geometri
kolom. Ketukan saran termasuk wilayah input sehingga penyelesaian aksi
dan penambahan keranjang tetap diproses. Perubahan antara layar sempit
dan split pane mempertahankan editor serta fokus.

Global Deep Search mulai dari salinan kueri dan filter Kasir. Scoped
mulai pada kelompok dengan aturan kueri awal M5.8 dan tanpa filter
Kasir yang tidak terkait. Kueri dan pilihan di Deep Search dimiliki rute,
sedangkan keranjang operasional dipakai bersama. Penambahan barang
mempertahankan rute. Kembali memulihkan Quick Search dengan pembacaan baru.
Enter tetap memanggil resolver kode persis. Nama biasa memakai Quick
Search dan rute Global dibuka dari tindakan eksplisit M5.8.

Pada 16 Desember 2026, Pemilik proyek membebaskan UAT manual terpisah
sebagai syarat penutupan M5.7.2. Penutupan mensyaratkan verifikasi final
APK eksternal, pemeriksaan regresi dan penyelesaian temuan kritis pada
data, keamanan, autentikasi, transaksi serta perhitungan. Keterbatasan
penerimaan dicatat dengan status pengujian sebenarnya. Pemilik akan
melaporkan temuan dari penggunaan nyata setelah penutupan.

## M5.7.1 · Checkout dan kasbon

Pemilik mengatur visibilitas QRIS, Kasbon semua, Hubungkan member, dan
Pencatatan kas di **Kasir & Pembayaran → Pintasan kasir**. Keempat pilihan
aktif secara bawaan. Preferensi mengikuti revisi profil toko, pratinjau
dan status Disesuaikan. Sejak D.2, mode diterapkan atau direset dengan
mempertahankan pilihan checkout yang tersimpan. Pintasan daftar kasbon adalah pilihan
navigasi tersendiri. QRIS yang disembunyikan tetap sah pada draf yang sudah
memuat QRIS. Transfer, pembayaran gabungan, data QRIS, pelunasan, dan
koreksi lama tetap tersedia. Bukti pembayaran eksternal tetap diperiksa
secara manual terhadap draf dan nominal aktif.

**Wajib menghubungkan member** berada di bawah Kasir & Pembayaran dan
nonaktif secara bawaan. Saat aktif, transaksi baru memerlukan member
terpilih atau draf member baru yang disiapkan. Kasbon selalu membutuhkan
member. Pencarian nama atau nomor menampilkan hasil terbatas, lalu kasir
memilih hasil atau membuka **Buat member baru**. Validasi mengikuti identitas
profil Simple, Growing, Advanced, Custom, atau kontrak lama yang berlaku.
Teks pencarian tidak mengubah data. Pembuatan member dilakukan atomik
bersama penjualan, setelah kebijakan dan identitas diperiksa ulang.

Kebijakan member wajib dan audit kas pemilik memaksa pintasan masing-masing
aktif dan menguncinya. Saat kebijakan dilepas, pintasan tetap aktif dan
bisa diubah kembali. Menyembunyikan pencatatan kas tidak menutup sesi atau
menyembunyikan kontrol yang diwajibkan oleh sesi audit aktif.
Pintasan kas tetap wajib saat audit dijadwalkan untuk sesi berikutnya atau
sesi audit masih terbuka, termasuk sesi hari sebelumnya. Mode transaksi
tetap mengikuti sesi yang berlaku. Toko migrasi tanpa preset asal menjaga
status, kemampuan, dan aturan lama saat mengubah pintasan checkout.

Detail kasbon memakai saldo resmi, total historis kasbon dan pelunasan,
pengurangan akibat retur, pembatalan penjualan dan koreksi pelunasan.
Riwayat menampilkan saldo sesudah setiap kejadian dan memakai cursor terikat
pada pelanggan serta revisi data. Agregat mencakup seluruh riwayat pelanggan.
Kasir menggunakan **Bayar kasbon** untuk mencatat pelunasan melalui alokasi
yang sudah berlaku.

Kasir dan struk memakai istilah kasbon. Pengelolaan dan laporan memakai
istilah piutang pelanggan dan membedakan hutang, tagihan, serta kredit supplier.
Penambahan barang berhasil memberi indikator visual dan getaran singkat.
Kode tidak dikenal dan penambahan yang ditolak memberi alasan visual
serta suara dan getaran galat. Penjualan yang sudah dikomit memberi umpan
balik sukses yang berbeda. Suara operasional dan Getaran dapat diatur secara
terpisah di **Perangkat & Tampilan → Suara & Getaran** pada perangkat
yang digunakan. Perangkat atau browser tanpa dukungan tetap menampilkan
umpan balik visual. Aksi Urungkan mengikuti masa berlaku dan revisi keranjang.

Ekspor manual cadangan portabel menyarankan
`backup-skybee-kasir-YYYY-MM-DD_HH-mm-ss.kasirbackup` berdasarkan waktu
pembuatan arsip dalam zona waktu toko. Jika metadata zona tidak tersedia
untuk tampilan, gunakan UTC. Cadangan Web memakai pola yang sama dengan
ekstensi `.skybee-web`.

## Lanjutan M5.8 · Katalog, profil, dan pencarian

Produk mandiri tetap menjadi alur awal. Kelompok hanya menyimpan metadata
bersama. Varian, ukuran canonical, dan pembeda mengidentifikasi kombinasi;
stok, harga, biaya, batch, dan transaksi tetap melekat pada SKU.
Pembuatan kelompok, atribut varian, dan banyak ukuran dapat dikendalikan
secara terpisah. Perubahan pengaturan mempertahankan data lama.

Tahap lanjutan mencakup empat template dengan konfigurasi bisnis atomik,
onboarding progresif dan keamanan sesuai pola kerja, serta Quick Search,
Global Search, dan Scoped Search dengan facet berdasarkan hasil.
Facet berkardinalitas tinggi memakai pilihan terbatas dan cursor
terikat scope. Cari mendalam dibuka melalui aksi eksplisit. Pemindai
menggunakan kode persis sesuai kapabilitas rute.
Ambang penerimaan Global dan toleransi operasi saat pencarian berat
dicatat pada [ledger M5.8](M58_FINAL_ACCEPTANCE.md). Target idle tetap
berlaku dan penundaan berulang tetap menjadi penghalang penerimaan. Pada DV8910
khusus fixture stres 50.000 SKU dan penggantian kueri `kopi` → `indomie goreng`,
pengguna menyetujui p95 hasil maksimal 10.000 ms. Ambang p95 4.000 ms tetap
berlaku untuk beban stres 50.000 SKU lainnya. Ambang operasi bisnis tetap.
[Rancangan dan peta keputusan](M581_582_583_DESIGN.md).

## M5.8 · Peralihan dari Hutang semua ke Tunai

Pada layar Bayar, Hutang semua dipilih melalui menu Metode pembayaran.
Saat kasir berpindah dari Hutang semua ke Tunai, nominal nol dari mode utang
dikosongkan. Draft meminta nominal tunai dan membuat pengaitan member kembali
opsional. Pilihan member yang sudah dibuat secara eksplisit tetap berlaku.
Jika nominal pembayaran yang dimasukkan menyisakan utang, member wajib.

## M5.8 · Pencarian barang adaptif

Kasir, Gudang lokal, dan Gudang LAN menggunakan aturan pencocokan yang sama
untuk nama, alias, singkatan, potongan kata, token lintas urutan, dan toleransi
typo. Kode barang memakai lookup persis. Angka varian tetap tepat, termasuk
nol awal pada kode. Satuan berat dan volume dinormalisasi secara terpisah
dengan aritmetika integer. Filter aktif wajib dipenuhi sebelum hasil dipilih.

Saran muncul saat mengetik sebagai lapisan yang mengikuti kolom pencarian
tanpa menggeser layar. Saran Kasir diurutkan berdasarkan kode persis,
kelayakan jual, dan relevansi. Favorit tetap memakai data penjualan. Saran
Gudang diurutkan menurut relevansi. Setelah Enter atau Cari, hasil Gudang
lokal mengikuti pengurutan katalog pengguna dan hasil Gudang LAN mengikuti
urutan katalog host. Gudang lokal dapat mencakup barang arsip bila dipilih.

Pemilihan saran Kasir memakai layanan keranjang. Penyimpanan alias hasil
pembelajaran mensyaratkan pola yang berulang dan dua pemilihan berhasil atas
saran khusus dalam interaksi yang berbeda. Operasi hanya menambahkan alias.
Izin, riwayat penjualan, stok, data biaya, dan jalur scanner tetap mengikuti
kontrak yang berlaku. Profil performa otomatis dan bukti pola sementara
bersifat lokal. Host membatasi kerja saran di LAN router dan Wi-Fi Direct.

## M5.7 · Tata letak Backup & Google Drive

Pemilih mode dan dua ringkasan menampilkan status backup lokal dan Drive di
bagian atas. Aksi dikelompokkan ke dalam Cadangan Lokal & Pemulihan, Google
Drive opsional, dan Kode Pemulihan Backup. Arsip lokal dan Pemeliharaan ruang
berawal terlipat. Dialog info tetap tersedia di sisi kanan judul terkait.
Aksi berpasangan menggunakan kolom simetris dan menumpuk jika ruang atau skala
teks memerlukannya. Target sentuh minimal 48 dp. Kontrak backup dan pemulihan
tetap mengikuti ketentuan M5 dan M5.7.

## M5.7 · Pecahan kembalian pada pembayaran uang pas

Perubahan nominal tunai, pembayaran campuran atau pembulatan memeriksa ulang
pecahan kembalian setelah total akhir diketahui. Draft mempertahankan hitungan
yang masih cocok dan menghapus hitungan lama yang tidak cocok, termasuk saat
draft dibuka kembali. Kembalian Rp. 0 tidak memerlukan editor pecahan.
Pecahan diterima tetap wajib untuk pencatatan laci yang aktif. Validasi
pembayaran dan aturan pembulatan tetap berlaku.


## M5.7 · Checkout saat pergantian hari

- Ketika konteks terbaru menunjukkan pencatatan kas nonaktif, draft pembayaran melepaskan referensi sesi kas lama. Nominal dan rincian pecahan draft tetap tersedia. Validasi akhir layanan tetap menolak referensi sesi usang.
- Bila audit aktif dan belum ada sesi hari ini, tampilkan akses langsung ke pembukaan sesi dari checkout. Kasir dapat membuka sesi hari ini dengan pernyataan saldo awal dan pengakuan sesi lama yang belum ditutup. Penutupan pengecualian dan integritas riwayat mengikuti kontrak jurnal yang berlaku.
- Riwayat membedakan status sesi terbuka/tertutup dari apakah saldo merupakan nilai yang diharapkan atau batas bawah pecahan tercatat.


## M5.7 · Putaran pertama pengujian mandiri

- Penyiapan awal memiliki enam langkah dan membuat toko dengan model satu orang. Draft lama dikonversi; PIN dan peran toko yang sudah berjalan dipertahankan. Tur pertama hanya tersedia untuk Pemilik dan mengikuti Pengelolaan → Pengaturan toko → Toko & Operasional → Pola pengelolaan toko. Tur dapat dilewati dan statusnya tersimpan per pemasangan.
- Perubahan aktual item, kuantitas, mode atau harga efektif mereset input tunai yang belum dikomit, termasuk hitungan pecahan diterima dan kembalian. Tampilan ulang, pembacaan tanpa perubahan dan pembatalan mempertahankan input. Bukti pembayaran yang sudah dicatat mengikuti rekonsiliasi yang berlaku.
- Backup Aman menjadi bawaan dan rekomendasi. Kode-A atau QR pemulihan
  membuka arsip Aman. Backup Sederhana V2 membawa bahan acak per arsip dan
  dapat dipulihkan tanpa kode atau kunci pemasangan asal, termasuk secara
  luring. Pemegang berkas dapat membaca atau membuat ulang data arsip
  Sederhana. Peralihan ke Sederhana memerlukan persetujuan Pemilik atas risiko
  tersebut. Penanda luar memilih alur kredensial. Kode-B dan jenis amplop di
  manifest terenkripsi harus cocok setelah AEAD. Pilihan hanya berlaku untuk
  backup baru melalui lokal, ekspor, terjadwal dan Drive. Arsip lama tetap
  mengikuti formatnya. Backup pengaman lokal dan database aktif memakai
  kunci terpisah. [Kontrak backup](BACKUP-CONTRACT.md).
- Pulihkan backup menerima input manual atau QR lembar pemulihan yang sudah ada. Validasi menghasilkan ringkasan; persetujuan eksplisit dan otorisasi akhir tetap diperlukan.
- Pemilih periode Laporan mengarsir seluruh rentang dan mendukung dua ketukan atau tahan-seret. Navigasi bulan, input tanggal dengan keyboard, Terapkan/Batal dan batas periode toko tetap tersedia.
- Pengelolaan menutupi layar saat status sesi masih diperiksa. Kehilangan fokus karena panel notifikasi tidak mencabut sesi. Latar belakang aktual, kedaluwarsa, kunci layar dan autentikasi sensitif mengikuti kebijakan yang berlaku.
- Toko & Operasional menampilkan mata uang hanya-baca jika data keuangan mengunci perubahan. Kasir dan Gudang memakai awalan Rp. untuk IDR. Zona bahaya membuka layar konfirmasi yang sudah ada. Hierarki teks Pengelolaan, Member dan Pengaturan toko mengikuti hasil uji mandiri.


## M5.6 · APK transfer .skybee

Atas instruksi pengguna, sediakan APK ARM64 privat yang memuat satu arsip
backup Android terenkripsi. Penyiapan perangkat tujuan mengikuti alur
biasa. Konfirmasi pemulihan, kode pemulihan arsip, PIN Pemilik, serta
validasi standar tetap berlaku. Arsip berasal dari ekspor aplikasi di
Poco. Pemasangan pada HP penerima dilakukan oleh pengguna.

## M5.6 · Flutter Web untuk ruang uji mandiri

Edisi browser menggunakan Flutter dan layanan bisnis bersama. Penyimpanan
lokal harus mengisolasi data uji dari Android, menjaga transaksi penjualan
dan stok, serta menolak penulis paralel antartab. Akses Pemilik/Gudang
mengikuti PIN dan kebijakan sesi aplikasi. Cadangan browser harus
diautentikasi dan diperiksa sebelum pemulihan. Layar harus menyatakan
kemampuan perangkat yang tersedia. QRIS tetap manual/statis. LAN/Wi-Fi
Direct, penerapan publik, sinkronisasi, dan uji satu sif di luar tahap ini.
Demo publik yang diminta pengguna hanya menyediakan fixture sintetis.
Saat pengguna memilih untuk memuatnya, browser mengunduh snapshot SQLite
versi tetap, memeriksa SHA-256, lalu menyimpan salinan kerja di ruang demo
yang terpisah dari ruang web biasa. Data toko dan kredensial perangkat
tidak disertakan. Batas dan penerimaan aktual terdapat di [panduan web](M56_WEB.md).

## M5.6 · Draft barang masuk dari Supplier

Pada Pengelolaan → Gudang → Supplier, tiap supplier aktif memiliki ikon
untuk membuat draft barang masuk. Draft dibuka dengan supplier yang dipilih
berdasarkan ID. Pilihan hanya-baca dan tetap terkunci saat draft dibuka ulang.
Draft dari menu umum mempertahankan pilihan supplier opsional. Pembuatan
draft memuat alur penerimaan biasa, termasuk pemindaian barcode, dan stok
baru bertambah setelah konfirmasi barang masuk.

## M5.5 · Transport lokal Android Wi-Fi Direct

Satu perangkat tetap default. Pemilik dapat memilih LAN router atau Wi-Fi
Direct. Kasir tetap memegang transaksi dan inventori. Android menegosiasikan
grup Direct dengan Kasir sebagai pemilik grup, lalu aplikasi memverifikasi
alamat serta antarmuka sebelum menerima atau mengirim trafik toko. Koneksi
Android memberi jalur jaringan. Pairing SkyBee tetap memerlukan undangan
atau kredensial sah, fingerprint sertifikat dan otoritas toko. Draft dan
operasi ambigu bertahan ketika link atau pilihan transport berubah. Retry
Direct membaca jurnal sebelum mengirim kembali UUID dan payload yang sama.
[Kontrak dan bukti](M55_WIFI_DIRECT.md).

## M5.6 — Desain ulang UI/UX SkyBee Kasir

Tindak lanjut 3 Desember menonaktifkan sematan Piutang dan Retur pada
preferensi baru, mempertahankan pilihan yang sudah disimpan, serta membuka
Favorit dalam mode Ringkas. Tampilan form menyediakan pilihan wajib untuk
harga beli dan jumlah awal. Jumlah awal opsional yang kosong berarti nol
untuk barang yang dilacak. Ketentuan pencatatan biaya, pelacakan dari
kebijakan toko, dan otoritas perubahan tetap berlaku.

Laporan memakai kartu metrik dan rincian yang dimuat saat diperlukan. XLSX
menampilkan tab Ringkasan berisi filter efektif, mata uang, zona waktu dan
waktu ekspor, beserta tabel sesuai cakupan laporan. Angka yang dapat
direpresentasikan dengan presisi Excel disimpan sebagai angka, sedangkan
identifier tetap teks. CSV mempertahankan kontrak lama. Snapshot saat ini
dicatat terpisah dari periode penjualan dan angka tidak lengkap dibedakan
dari nol.

Revisi 3 PDF menjadi acuan visual dan prototipe HTML menjelaskan interaksi.
Alur produksi, pengujian, dan aturan layanan tetap menjadi acuan perilaku.
Cakupan meliputi Kasir, pembayaran dan hasil transaksi, Gudang dan form barang,
Pengelolaan, pengaturan, Laporan serta penyiapan pertama. Identitas Android,
skema 56, SQLCipher, PIN, kebijakan kas dan cetak, serta otoritas LAN tetap sama.

Header dan kartu dibedakan dari latar dengan warna permukaan yang berdekatan
dan garis tepi halus. Mode gelap memakai latar netral gelap dengan permukaan
konten yang sedikit lebih terang. Di Kasir, Pindai dan Filter memakai persegi
panjang bersudut bulat, judul Barang Favorit berupa teks dengan aksi terpisah,
dan kartu daftar belanja mempertahankan tombol info rak. Katalog Gudang dan
Tambah Barang mengikuti susunan prototipe HTML. Form menempatkan Nama dan
Harga Jual di atas, lalu Biaya & Stok dan kelompok rincian yang dapat dibuka.

Pintasan kasir dan bentuk form disimpan per instalasi toko melalui preferensi
privat Android. Pemilik mengubahnya dari Pengaturan toko. Piutang dan Retur
tetap dapat dibuka dari Lainnya. Mode dan skala tampilan tetap preferensi
perangkat tersendiri. Campuran memerlukan persetujuan eksplisit untuk
mencatat kekurangan, Member yang layak, dan konfirmasi dana nontunai sebelum
posting. Keputusan kekurangan ditinjau ulang setelah nominal berubah.

Laba kotor kelompok memakai peristiwa penjualan, pembatalan dan retur sesuai
batas periode toko. Kategori mengikuti katalog saat laporan dibuka. Supplier
mengikuti supplier penerimaan dari alokasi batch bila satu supplier dapat
dibuktikan untuk seluruh baris. Modal awal ditampilkan sebagai belum tersedia.
Definisi tanggal awal, dasar biaya, cakupan stok dan atribusi perlu keputusan
sebelum angka historis dapat ditampilkan.

Wi-Fi Direct, uji M5.5 satu sif, dan M6 berada di luar cakupan ini.

## Lanjutan filter dan tampilan · implementasi diverifikasi 30 November 2026

Pengguna meminta [kontrak filter/tampilan/alur](decisions/FILTER_DISPLAY_REQUEST.md)
dikerjakan paralel sementara uji sif M5.5 terus berjalan. Implementasi berada
mula-mula di worktree terpisah. Sesudah interval sif ditutup dan full-shift
berikut ditunda pengguna, native/build/update diverifikasi dan delta
diintegrasikan selektif. Full-shift tidak dimulai lagi tanpa instruksi pengguna.
Nomor milestone baru belum ditetapkan. Kandidat0.5.6+18/skema56 menambah filter
supplier tunggal M2M, kategori tunggal, berat/volume eksak dan rentang harga
eceran per pcs; seluruh batas inklusif dan AND sebelum pagination/ranking.
Filter state perflow, scan persis/Favorit terpisah, master stale ditolak,
cursor terikat query/filter/order/epoch/generasi. Lokal dan LAN Gudang berbagi
kontrak; host lama tanpa capability filter tidak boleh mengabaikan filter aktif.

Tampilan publik perperangkat: Terang/Gelap/Sistem/Jadwal06–18 dapat diubah,
zona toko dan midnight/resume/clock, font .90/1/1.15 dikomposisi dengan
TextScaler sistem tanpa clamp. SharedPreferences lokal di luar DB/backup/LAN,
tanpa reset cart/sesi/pairing. Pada Android, layar biasa dapat ditangkap
pada semua varian. PIN, autentikasi, kredensial pemulihan PIN dan Backup
Aman, undangan atau QR rahasia, serta dialog terkait memakai perlindungan
jendela selama konten dapat tampil, termasuk transisi dan latar belakang.
Perlindungan dilepas sesudah frame pengganti diraster dan jendela aktif
tanpa cakupan sensitif. Web menyamarkan input dan menyembunyikan bagian
sensitif saat halaman tidak aktif. Browser dan sistem operasi tetap
mengendalikan alat tangkap layar Web. Galeri DEMO tersedia pada debug
`.skybee`.
Dokumen alur final kandidat adalah
[ALUR_LENGKAP_APLIKASI_SKYBEE](ALUR_LENGKAP_APLIKASI_SKYBEE.md).
Hasil/batas aktual: [laporan](FILTER_DISPLAY_REPORT.md).

<!-- M54_FOUNDATION_START -->
7 November 2026 WIB — M5.4 masih aktif, source0.5.4+14/schema38.
Fondasi lockout/gate/PIN, recovery24kata kompatibel, form/rak/harga dan
penolakan arsip tersedia. Host85kasusunik lulus melalui runs/retest, bukan satu
run85PASS. Nativefondasi Poco20PASS3FAILharness lalu PIN4PASS; DV23/23PASS08:22.
Semua wrapper selesai/controlOff/exit aktual tercatat; semua oldprotectedhash
tetap sama, awakeDV exact restored. Revisi3 hanya mengubah harnessPIN; manifest
888file05c3648f05069ee24eb91b4663a06ce2c47964b2429c39bf0ad59e11b3100634
terverifikasi sebelum source dibuka kembali. Cleanup1jobfixtureDV PASS scoped
APIWorkManager; bukan resetdata. Lihat [laporan](M54_FOUNDATION_REPORT.md).
Kebijakan/sesi kas tahap2 diimplementasikan; regresi48/48PASS01:26,
UIbaruID/EN2PASS00:31, analyzer104s bersih, l10n1552/947/245 dan PIN106match.
NativekasPoco7/7PASS04:04, oldhashsama/controlOff/exit0. DV7/7PASS04:51,
oldhashsama/awakeexact/controlOff/exit0 pada source889file manifest4
2ae2e9e160de4083aec52bddca88737587160be85b78f33546b3605d24084ca0.
Audit kas source4 ditutup. [Laporan kas](M54_CASH_POLICY_REPORT.md).
Routing input memverifikasi field dan route aktif sebelum mutasi. Setup dan
rotasi PIN mempertahankan input mentah. Sebanyak 81 kasus host lulus melalui
run dan retest. Analyzer bersih, formatter 84 file tanpa perubahan, lokalisasi
1553/948/245 dan hash PIN 106 cocok. Poco mencakup 21 kasus melalui 19 kasus
awal dan dua retest. DV mengulang seluruh 21 kasus dan lulus dalam 2:48 pada
manifest 6. Audit hash dan pemulihan awake ditutup pada kedua perangkat.
Putus ADB pada run DV sebelumnya dicatat beserta audit pemulihan. Pengujian
scanner fisik tetap terbuka. [Laporan input](M54_INPUT_ROUTING_REPORT.md).
Arsip produk, navigasi master, kontrol bahasa promo dan validasi biaya
referensi lulus dalam regresi host 75/75. Analyzer bersih. Adapter fokus
kamera belakang dan fallback telah dikompilasi untuk fixture. Arsip native,
fokus optik, dan HID fisik dijadwalkan pada acceptance tahap 6.
[Laporan operasional](M54_OPERATIONAL_REPORT.md).
Checkpoint 0.5.4+14/skema 44 menambah checkout split dengan konfirmasi
nominal manual, potongan tunai opsional, editor pecahan, dan lookup tanggal
retur. Sebanyak 73 kasus host lulus melalui regresi dan tes ulang. APK debug
biasa lulus verifikasi paket, tiga ABI, dan alignment 16 KiB tanpa instalasi.
Penerimaan tahap 4 lulus 37 kasus host, termasuk scan beruntun 15/12,
Sunco baru 20, koreksi dan retry. Skema 45 menambah capability pembayaran awal
gudang yang terikat pada konfirmasi penerimaan. Regresi dan tes ulang meliputi
43 kasus host. Skema 46 menambah relasi banyak supplier dengan migrasi aditif
dan nilai stok tunggal, diuji dalam 23 kasus host. Skema 47 mereservasi
batch berbasis nota dan membatasi checkout pada stok bebas. Skema 48
menambah karantina lintas supplier dan penyerahan parsial dengan 28 kasus
host lulus. Skema 49 menyimpan halaman foto nota di SQLCipher dan
memvalidasi lampiran pada fixture backup host. Skema 50 menambah histori
pembelian berindeks dan tren biaya per pcs. Regresi opname manual dan scan
lulus di host. Skema 51 menambah sort Gudang dan Favorit Kasir dengan
cache 30 hari yang memperhitungkan retur. Skema 52 menambah histori member
dan filter/sort piutang efektif. Skema 53 menambah penghapusan arsip
berbatas halaman dengan PIN pemilik, pratinjau, dan validasi ulang
dependensi. Skema 54 menyatukan kredit penyerahan tanpa nota dengan ledger
supplier setelah persetujuan pemilik. Tahap 4 lulus host. Uji kamera fisik
dan restore native, tahap 5, acceptance dan handoff masih terbuka.
M5.5 khusus multi-device.
[Checkpoint](M54_CHECKPOINT.md), [matriks](M54_ACCEPTANCE.md).
<!-- M54_FOUNDATION_END -->


## M5.4 aktif — 6 November 2026

Instruksi terbaru pengguna mengaktifkan implementasi/pengujian/perbaikan/handoff
M5.4 sesuai [kontrak lengkap](decisions/M54_REQUEST.md). Urutan dan temuan aktual:
[M54_CHECKPOINT](M54_CHECKPOINT.md); matriks35catatan/bukti/batas:
[M54_ACCEPTANCE](M54_ACCEPTANCE.md). Baseline0.5.3+13/schema37/c94a2a2.
Jangan mengulang reset/seed M5.3: data/config/PIN `.skybee` saat ini dipertahankan.
QRIS hanya gambar statis+konfirmasi manual kasir di luar aplikasi. M5.5 khusus
multi-device dan belum dikerjakan; redesign menyeluruh ditunda ke arahan lain.
Bagian historis yang menyebut M5.5 visual tidak berlaku sebagai roadmap aktif.
Seluruh acceptance/handoff M5.4 belum selesai; jangan memakai bukti M5.3 sebagai
hasil M5.4. Arahan pengguna 8 November memindahkan pengujian M5.3 dan M5.4
pada Realme C11 ke sebelum handoff. Beri kabar dan jeda sebelum memasang
paket eksplorasi atau membuat APK eksternal. Gunakan fixture terisolasi
dengan serial Realme yang dikonfirmasi untuk pengujian perangkat.


<!-- M53_ACTIVE_H_START -->
1 November 2026 23:06 WIB — M5.3 A–H SELESAI danhandoff aktual PASS.
Source/APK0.5.3+13/schema37; softwarepushd06f7e1 (G3push5166318). Poco .skybee
updateinplace12→13/certcocok;7oldhashsama sebelumlaunch. Portable safetyencrypted
nativeauth+businessvalidated, archive+RECOVERY eksternalreadbackverifiedSEBELUM
resetterotorisasi. Arsipperlindungan1.541.594bytes tetapSHAcocok sesudahreset.
Paketordinary2entry/integration1336entry hashsemuasama/tidakdiupdate/reset.
5perubahanold.skybee sesuaireset(DB/journal/key/activebackupcode/appbiometric),
0unexpected;historicalseed/upgrademarkers preserved. HactualcontrolOff.
Genuinewizardstep1/7IDEN fieldskosong/two startups+witness/visualreview; ditinggal
siapdipakai. Businessaktif0produk/0sale sengajauntukwizardasli;100produk/50sale,
4supplier/8registeredcustomer aktifATOMIC padaFinishpilihanuser (beberapa menit).
Jangan ulangreset/seed. Hanyauser yang memilihPINbaru; tidakadaPINdefault.
Backup C:/Users/ACER/Documents/SkyBee-Backups/M53-H-20261101-225304/ (recovery
privat, jangancommit/publikasikan). APK build/m53-release-candidate/skybee-kasir-
0.5.3-debug.apk SHA2025aa13491c30c75a01e9cb94e1a41cbc8c67dc227b035eb04fa402039e3a89.
NativeHreview737Poco5PASS08:42/1338oldhash, DV5PASS10:32/1233oldhash/controlOff/
exit0/awakeexact. Host54PASS01:33/tool5/analyze119,5/format14/0/l10n1532/939/245/
PIN106unchanged. Ordinarydebug/release+skybeedebug3ABI/16KiB/signature/licensePASS.
InitialH2PASS3FAIL/PINdummy/fixtureversion serta stalelegacyexpectation disimpan;
postnativehanya hosttest/tooling/runconfig, kodeAPK identikreview737.
[Laporan](M53_EXPLORATION_HANDOFF_REPORT.md), [panduan](M53_HANDOFF_GUIDE.md),
[bukti aktual](evidence/m53-20261026/exploration-actual-handoff.json).
M6publikasi/signing di luar scope. Physicalprinter/2Dscanner/biometricenrollment/
Drivecloudbaru/powercut/natural72h90d tetapunverified; bukanseluruhhardwarePASS.
Gemini_/gemini2_ diabaikan/tidakdiubah. Semua runnerdan kontrolotomatis selesai.
<!-- M53_ACTIVE_H_END -->


<!-- M53_ACTIVE_G3_START -->
1 November 2026 — G3 DITUTUP, schema37/source732. H berikutnya. G2B sudah push e0a5eb7.
Host final61PASS00:56 dengan timeout2m; awal60PASS1timeout30s01:08 disimpan,
bukan assertion bisnis. Analyzer final113,9s bersih, l10n1532/939/245,
PIN106 unchanged. Native Poco3PASS06:01/1310hash lama sama/controlOff/exit0;
DV3PASS08:08/1212hash lama sama/awakeexact/controlOff/exit0 pada source sama.
Kedua wrapper selesai; source boleh diedit untuk H.
Snapshot retry Drive terikat creation receipt/path/SHA asli + native archive,
SQLCipher/invariant validation dan grant/DB/account semula. Sumber invalid tidak
diambil ulang diam-diam. Restore sanitize cache job, pertahankan delivery tombstone.
Fixture A–F mereproduksi bug validator penerimaan menolak retur sah karena null
receipt_id; fix hanya menerima relasi retur/reversal yang punya witness, orphan
adjustment tetap ditolak. Full portable partial +warehouse/task3 dan native pack
actual schema14→private migration melindungi fakta/credential legacy.
[Laporan G3](M53_PORTABLE_BACKUP_REPORT.md). Commit/push G3 kemudian lanjut
lalu H regresi/build/handoff. Draft H100/50 writer privat3PASS00:40 untuk off/
partial/all; itu belum implementasi atomic wizard/backup/admin atau reset nyata.
Tidak ada update/reset/reseed ordinary/.skybee. H hanya setelah backup terenkripsi
serta recovery lama eksternal terverifikasi. Wizard guard/PIN/currency/tracking
pilihan pengguna dipertahankan. Prefix gemini_/gemini2_ diabaikan. Checkpoint bukan stop.
<!-- M53_ACTIVE_G3_END -->


<!-- M53_ACTIVE_G2B_START -->
1 November2026 — G2B runtime ResetToko DITUTUP, schema37/review source725.
Historical host127PASS01:56 + delta3files focused5PASS/analyze82,9s bersih/format3/0,
l10n1531/939/245/PIN106match, JavaJUnit4PASS43ms unchanged.
Review native36 PocoPASS07:49/1199hash lama sama, DV PASS10:27/
1100hash lama sama/awakeexact; controlOff/trueexit0 keduanya, source sama.
AwalPoco29PASS7FAIL09:30/1066hashsama/controlOff/trueexit1 disimpan: Android public
alias ditolak dibandingcanonicalroot. Fix native private preflight sebelumcleanup
+resolveddirectory konsisten, nofollow/allowlist tetap; review36 kedua perangkat
lulus termasuk actualUIIDEN finalcancel/locked dirtyBack/freshPIN/genuinewizard.
[Laporan G2B](M53_STORE_RESET_REPORT.md). G2A sudahpush50b0b3d. Commit/pushG2B,
kemudian G3 full portable A–F/Drive resumed snapshot validation +localcache sanitize,
lalu H handoff100/50. Checkpoint bukanstop. Native sudahtidakaktif;sourcebolehdiedit.
Private auditG3: g3-resume-validation-audit.md, g3-restore-local-cache-audit.md.
H: h-shadow-before-finish-addendum.md +h-launcher-audit-20261101.md, belumimplementasi.
Tidakada ordinary/.skybee update/reset/reseed. Hbaru sesudahseluruhM5.3 +backup/
externalrecovery verified. Currency/tracking/PIN pilihanuser dipertahankan dan
wizardguard tetap. Gemini_/gemini2_ diabaikan. Tidakada pertanyaan tertunda.
<!-- M53_ACTIVE_G2B_END -->


<!-- M53_ACTIVE_G2_START -->
1 November 2026 — G2A fondasi rotasi kunci DITUTUP, schema37/source715.
Host76PASS01:16/analyze108,5s bersih/format620/0/l10n1512/926/245/PIN106match.
Native67 PocoPASS08:56/989hashlama sama dan DVPASS12:03/
1023hashlama sama/awake exact; controlOff/trueexit0 keduanya. Semua pada source sama.
Percobaan DV awal ditolak guard sebelum build/install (define salah), hash sama/
awake exact; bukti asli disimpan. [Laporan G2A](M53_KEY_ROTATION_REPORT.md).
G1 sudah dipush edf315e. Commit/push G2A lalu lanjut G2B ResetToko runtime/UI,
G3 portable seluruh fakta dan H handoff. Source tidak frozen lagi setelah kedua
wrapper selesai. Draft G2B terpisah build/m53/g2-draft; script apply_g2b.py sudah
validasi27file tanpa mutasi. Draft barrier Java4PASS43ms, belum bukti SAF nyata.
G2A menolak bootstrap reset committed tanpa cleanup handler; G2B wajib mengisi
handler idempotent, owner fresh/final warning, backup/printer/report/SQL ordering,
worker guard, config revoke dan inspeksi serialized. Belum ada ResetToko UI runtime.
Tidak ada update/reset/reseed .skybee/ordinary;100/50 hanya H setelah backup dan
recovery lama verified. Gemini_/gemini2_ diabaikan. Checkpoint bukan stop.
<!-- M53_ACTIVE_G2_END -->


<!-- M53_ACTIVE_G1_START -->
1 November 2026 — G1 retensi DITUTUP, schema37/source709 REVIEW. Host42PASS56s,
analyzer13,8s + review85,7s bersih, formatter613/0/l10n1512/926/245/PIN106match.
Native review22 pada source sama: PocoPASS03:52/946hashlama sama,
DVPASS06:07/980hashlama sama/awake exact; controlOff/trueexit0.
AwalPoco21PASS1legacyPhoneFixtureFAIL2:36/910hashsama tetap disimpan. Hanya satu
fixture native phone berubah; produksi/host identik. [Laporan G1](M53_BACKUP_RETENTION_REPORT.md).
Checkpoint commit/push G1 lalu aktif G2A keyjournal/native secrets, G2B ResetToko/UI,
G3 portable seluruh fakta, H handoff. Jangan berhenti di checkpoint.
G2 draft build/m53/g2-draft (23purehostPASS/fakecipher) belum produksi; baca NEXT.md
termasuk wrapped immutable witness, fsync parent secret dan fresh-onboarding worker
guard. Native G1 tidak aktif lagi; source boleh diedit untuk tahap G2 setelah commit.
Tidak ada update/reset/reseed `.skybee`/ordinary;100/50 hanya H setelah backup/
recovery lama verified. Prefix gemini_/gemini2_ diabaikan, tidak diubah/dihapus.
F3 sudah dipush03eb331. Tidak ada pertanyaan tertunda. M5.4/M5.5/M6 di luar scope.
<!-- M53_ACTIVE_G1_END -->

1 November — F3 schema37 DITUTUP: coherent host19PASS01:38/
analyze63.8s bersih/format300/0/l10n1482/905/245/PIN106match.
Final native17 source696 sama: PocoPASS07:10/891hashlama sama,
DV PASS09:42/961hashlama sama/awakeexact, semua controlOff/trueexit0.
Source terakhir mencakup cursor(kind,id)103event/tie source100/UI20/CSV, picker
Semua/arsip/hidden scope dan parent PIN refresh guard lewatmenu nyata. Tidak
mengandalkan full16/UI2 historis untukklaim final. [Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md).
Normalcommit/push checkpoint F3 lalu G1retensi, G2reset/keyjournal, G3portable
restore, Hhandoff. Checkpoint bukan stop. .skybee/ordinary belum update/reset/
reseed;100/50 hanya H setelah backup dan recovery lama verified. G audit privat
m53-g-concrete-audit-20261030.md, g-retention-contract-candidate.md,
g-reset-key-recovery-details.md dan g-addendum-exact-leases-and-inspection.md.
Tidak ada pertanyaan tertunda. M5.4/M5.5/M6 tetap di luar tahap aktif.

30 Oktober — F3 FINAL cursor source696 frozen. Poco FINAL17PASS7:10/891hashlama sama/controlOff/trueexit0 sudahdikurasi.
Host19PASS1:38/analyze63,8s
bersih/format300/0/l10n1482/905/245/PIN106match. Kasus ledger valid cross-table
UUID reuse103 events lulus: original52000/reversal51000/net1000/sisa9000,
seluruh UI20/source100/CSV. Repro lama103→102 disimpan (0PASS1FAIL5s).
FULL17 DV aktif di `build/m53-operational-cursor-dv-20261030-20261030-032503` (session30419),
BackgroundPaused=true. Tunggu trueexit/finally/hash/controlOff sebelum source
edit; FULL17 perangkat lain berikutnya (DVawake exact wajib). Native17 baru
mencakup domain12/actual-menu IDEN UI2/sharedexport3. Native16 lama dan finalUI2
Poco1:29/889hashsama adalah interval historis, bukan proof reader cursor baru.
Manifest/checks cursor696 sudah disimpan. Setelah kedua17 ditutup, commit/push
F3 lalu G/H; jangan stop pada checkpoint. .skybee/ordinary belum update/reset/
reseed;100/50 hanya H setelah backup dan recovery lama verified. Tidak ada
pertanyaan tertunda. G audit privat m53-g-concrete-audit-20261030.md,
g-retention-contract-candidate.md dan g-reset-key-recovery-details.md.

30 Oktober — F3 FINAL cursor source696 frozen. Host19PASS1:38/analyze63,8s
bersih/format300/0/l10n1482/905/245/PIN106match. Kasus ledger valid cross-table
UUID reuse103 events lulus: original52000/reversal51000/net1000/sisa9000,
seluruh UI20/source100/CSV. Repro lama103→102 disimpan (0PASS1FAIL5s).
FULL17 Poco aktif di `build/m53-operational-cursor-poco-20261030-20261030-031348` (session68388),
BackgroundPaused=true. Tunggu trueexit/finally/hash/controlOff sebelum source
edit; FULL17 perangkat lain berikutnya (DVawake exact wajib). Native17 baru
mencakup domain12/actual-menu IDEN UI2/sharedexport3. Native16 lama dan finalUI2
Poco1:29/889hashsama adalah interval historis, bukan proof reader cursor baru.
Manifest/checks cursor696 sudah disimpan. Setelah kedua17 ditutup, commit/push
F3 lalu G/H; jangan stop pada checkpoint. .skybee/ordinary belum update/reset/
reseed;100/50 hanya H setelah backup dan recovery lama verified. Tidak ada
pertanyaan tertunda. G audit privat m53-g-concrete-audit-20261030.md,
g-retention-contract-candidate.md dan g-reset-key-recovery-details.md.

30 Oktober — F3 cursor review WIP, belum handoff. Final UI2 Poco retry
PASS1:29/889 hash lama sama/controlOff/trueexit0 (expectSync fixtureonly;
failure awal0PASS2FAIL1:11/887hashsama tetap tersimpan). Full16 historis Poco
5:25/869hashsama dan DV7:09/927hashsama/awakeexact tetap sah untuk source lama.
Review menemukan bug uang: UUID boleh sama di tabel pembayaran/reversal,
kursor lama kehilangan1 kejadian di batas source100. Repro ledger valid/FKcheck
lulus tetapi count103→102 (host0PASS1FAIL5s). Cursor kini(kind,id), pisahkan raw
group-seek dari aggregate; refund memakai pola sama. Fixedcase1PASS5s membuktikan
103 events/pembayaran52000/reversal51000/net1000/sisa9000, semua UI20 dan CSV.
Full host19 sedang berjalan (session77117, build/m53/f3-cursor-host-final.log);
formatter300/0. Belum ada native aktif/source belum frozen. Setelah host/analyze/
audit tutup, capture manifest cursor696, jalankan FULL17 Poco+DV; ini mencakup
finalUI2 sehingga focusedDV2 lama tidak perlu. Jangan klaim full16 lama menguji
cursor baru. Setelah17 kedua perangkat trueexit/hash/controlOff/DVawakeexact,
tutup F3 commit/push lalu G/H. .skybee/ordinary belum update/reset/reseed;
100/50 hanya H setelah backup+recovery lama verified. Tidak ada pertanyaan
tertunda. G desain privat g-retention-contract-candidate.md dan
g-reset-key-recovery-details.md; baca juga m53-g-concrete-audit-20261030.md.

30 Oktober — F3 final UI source696 frozen (11 file delta presentation/l10n/
fixture; SQL/domain/math identik full16). Actual ReportsScreen entry, filter
Semua/choose/clear, utang supplier arsip2000/noDue dan kunci/unlock IDEN320/text2
host2PASS22s; analyze10,3s bersih/format300/1/l10n1482/905/245/PIN106match.
Full16 sebelumnya PocoPASS5:25/869hashsama dan DVPASS7:09/927hashsama/awakeexact,
semua controlOff/trueexit0; interval awal15PASS1mockFAIL tetap tersimpan.
Focused nativeUI2 Poco aktif di `build/m53-operational-filter-poco-20261030-20261030-023430`
(session43863), BackgroundPaused=true. Tunggu trueexit/hash/finally sebelum
source edit; UI2 DV berikutnya dengan baseline baru/awakeexact. Host repro
parentPIN0PASS1FAIL11s diperbaiki dengan skip parentrefresh locked/Gudang;
test kini lewatmenu sebenarnya, tidak bypass ReportsScreen. Manifest/checks
filter696 sudah disimpan. Sesudah UI2 keduanya, tutup F3 commit/push lalu G/H.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). Data ordinary/.skybee belum
update/reset/reseed;100/50 hanya H sesudah backup+recovery lama verified.
Audit G privat m53-g-concrete-audit-20261030.md, g-retention-contract-candidate.md
dan g-reset-key-recovery-details.md. Tidak ada pertanyaan tertunda.

30 Oktober — F3 full16 review selesai: Poco PASS5:25/869hashsama dan
DV PASS7:09/927hashsama/awakeexact, semua controlOff/trueexit0, source695review.
Review UI terakhir WIP: filter kosong eksplisit Semua, picker readonly20/40
termasuk arsip, filter tersembunyi tidak masuk scope ekspor. Uji lewat menu
ReportsScreen nyata mereproduksi parent refresh menggagalkan PIN unlock
(host0PASS1FAIL11s); provider induk kini skip refresh locked/Gudang. Host UI
setelah perbaikan2PASS22s; fixture diperluas dengan utang riil supplier arsip2000
tanpa due date, final berjalan di build/m53/f3-filter-ui-archived-final.log
(session8086). Analyzer final session baru akan dicatat setelah trueexit. Belum
ada native aktif/source belum dibekukan lagi; selesaikan host/analyze/format/
audit, capture manifest filter696/delta, focused UI2 Poco+DV melalui wrapper,
tutup F3 commit/push lalu G/H. Source SQL/domain/math tetap identik denganfull16.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). .skybee/ordinary belum update/
reset/reseed;100/50 hanya H setelah backup+recovery lama verified. Audit G privat
m53-g-concrete-audit-20261030.md, g-retention-contract-candidate.md dan
g-reset-key-recovery-details.md sudah tersimpan. Tidak ada pertanyaan tertunda.

30 Oktober02:05 — F3 full16 Poco review PASS5:25/869 hash lama sama/
controlOff/trueexit0, sudah dikurasi. Review source695 (hanya1 fixture ekspor
berubah dari host18PASS1:35); host review4PASS23s/analyze155,2s bersih. Native
awal15PASS1mockFAIL5:21/851hashsama tersimpan, bukan dihapus. Full16 DV aktif
di `build/m53-operational-reports-dv-20261030-20261030-020504` (session31855),
BackgroundPaused=true. Source tetap frozen sampai trueexit/hash/finally/awake
exact; jangan edit lib/test/native selama run. Sesudah DV, review UI filter
kosong=SEMUA dan scope ekspor mengabaikan filter yang tersembunyi (catatan privat
build/m53/f3-filter-scope-review-after-native.md), lalu host/focused UI2 kedua
perangkat dengan manifest delta, tutup F3 commit/push, lanjut G/H.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). .skybee/ordinary belum update/
reset/reseed;100/50 hanya H sesudah backup+recovery lama verified. G audit sudah
tersimpan di build/m53/m53-g-concrete-audit-20261030.md, g-retention-contract-
candidate.md dan g-reset-key-recovery-details.md. Tidak ada pertanyaan tertunda.

30 Oktober01:56 — F3 review source695 frozen. Host final18PASS1:35/analyze7s
bersih/format299/0/l10n1480/905/245/PIN106match. Native Poco pertama15PASS1FAIL
5:21: hanya fixture mock tujuan ekspor menolak panggilan native saat unlock;
851 hash lama sama/controlOff/trueexit1. Perbaikan hanya1 file fixture, tidak ada
perubahan produksi. Host review ekspor4PASS23s; analyzer review bersih155,2s/trueexit0. Manifest dan checks review695
sudah dikurasi; hanya1 fixture berubah.
Full16 Poco review aktif melalui wrapper di
`build/m53-operational-reports-poco-review-20261030-20261030-015602`
(session15359), BackgroundPaused=true. Native total16 (domain11/UI2/ekspor3),
bukan17: uji presisi XLSX keempat ada di entry host saja. Tunggu trueexit/finally/
hash/controlOff sebelum source edit; DV full16 berikutnya dengan baseline baru.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). Setelah F3 tutup commit/push,
lanjut G/H. .skybee/ordinary belum update/reset/reseed;100/50 hanya H sesudah
backup dan recovery lama verified. Audit G privat m53-g-concrete-audit-20261030.md.

30 Oktober — checkpoint F2 `b0cfc60` sudah dipush. F3 laporan/ekspor WIP,
schema37 menambah lima indeks saja setelah planner36 menunjukkan sort ulang;
query seek37 tanpa temp sort dan migrasi seluruh hash tabel lama tetap sama.
Host domain11 + regresi ekspor4 lulus15/15 dalam1:06; UI ID/EN320/text2 sempat
lulus2/2 sebelum penambahan route lifecycle/camelCase ARB, final sedang diperiksa.
Kasus harness lazy header/pumpAndSettle dicatat, bug refresh saat PIN verification
sudah diperbaiki (jangan refresh route terkunci/tersembunyi). Native F3 belum
dijalankan. [Keputusan F3](decisions/M53_OPERATIONAL_REPORTS.md). Lanjut F3 lalu
G/H; checkpoint bukan stop. Data ordinary/.skybee belum update/reset/reseed;
100 produk/50 transaksi hanya H sesudah backup/recovery lama terverifikasi.

30 Oktober — F2 schema36 ditutup: host43PASS77s/final16PASS26s,
analyze42s bersih/l10n1316/892/245/PIN106match. NativePoco41PASS7:54/817hashsama,
DV41PASS11:27/893hashsama/awakeexact; source683 sama, semua kontrolOff/trueexit0.
[Laporan F2](M53_RECEIPT_POLICY_REPORT.md). Commit/push checkpoint F2 lalu F3
laporan/ekspor, G dan H; checkpoint bukan stop. .skybee belum update/reset/reseed;
100produk/50transaksi hanyaH sesudah seluruh M5.3 dan backup/recovery lama verified.
F3 audit tersimpan di build/m53/m53-f3-audit-next.md. F1 dce435c pushed.

29 Oktober22:08 — F2 host43PASS77s/final16PASS26s/analyze42s bersih,
l10n1316/892/245/PIN106match; source683 schema36 frozen. NativePoco41PASS7:54/
817protectedhashsama/controlOff/trueexit0. DV41 aktif melalui wrapper di
`build/m53-receipt-policy-dv-20261029-2208-20261029-220819` (session93466),
BackgroundPaused=true. Tunggu trueexit/finally/hash/awakeexact sebelum editsource.
[Laporan F2](M53_RECEIPT_POLICY_REPORT.md). F1 dce435c pushed. F3 audit privat
build/m53/m53-f3-audit-next.md; G/H tetapwajib. .skybee belum update/reset/reseed.
Checkpoint bukan stop; lanjut sesudahDV keF2commit/push danF3/G/H.

29 Oktober — F1 checkpoint `dce435ccabb0386421167ff15eac59cad43ccfab`
pushed main. F2 struk wajib schema36 WIP: defaultoff ownerCAS, atomic requirement,
O(1)pendinggate, manualpaper confirmation dan single-sale freshowner exception,
append-only witness/validator portable. Hostdomain13PASS56s; UI IDEN320/text2
sedang diperbaiki harness scoping/async zones, belumnative36. Analyzer awal hanya
curlystyleinfos; finalformat/analyze/native masih wajib. [Keputusan F2](decisions/M53_RECEIPT_POLICY.md).
Tidakada nativeaktif; F1 semua kontrolOff/hashlama sama/DVawakeexact. .skybee
belum update/reset/reseed. Lanjut tutupF2/UI/native laluF3/G/H, jangan stop.

29 Oktober21:17 — F1 QR35 ditutup perinterval: host46PASS61s/printer33PASS69s;
Pocoawal42PASS, DVawal41PASS1helperFAIL, diselesaikan UIreview2Poco/DV PASS
(815/891hashsama). Offset3mm→12dots direproduksi/diperbaiki: hostrenderer9PASS,
nativePoco9PASS<1s/817hashsama danDV9PASS2s/893hashsama/awakeexact. Semua kontrol
Off/trueexit0; source672-offset final, bukan klaimfullrun tunggal sourcebaru.
Analyzer62,8s bersih/l10n1296/877/245/PIN106match. [Laporan F1](M53_QR_LABELS_REPORT.md).
Normalcommit/pushcheckpoint F1 kemudian langsung F2 struk wajib, F3 laporan,
G/H; checkpoint bukan stop. Belum kertas/scannerfisik. .skybee belum update/
reset/reseed;100produk/50transaksi hanyaH sesudah semuaM5.3 danbackup/keylama
verified. OrdinaryPoco0.5.1+8/.skybee0.5.2+12 readonly, tetaputuh.

29 Oktober21:06 — F1 UIreview selesai: Poco2PASS1:00/815hashsama;
DV2PASS1:44/891hashsama/awakeexact, semua controlOff/trueexit0. FailurehelperID
awal teratasi. Probegeometri kemudian mereproduksi offset3mm→12dots (harus24);
renderer diperbaiki, host9PASS<1s/analyze62,8s bersih. Source672-offset frozen
(2file layout/fixture dari672-review), native raster9 Poco aktif di
`build/m53-qr-offset-poco-20261029-2106-20261029-210612` (session21766),
DVraster9 berikutnya. Tunggu trueexit/hash/finally sebelum edit. UI/SQL/offset0
tidak berubah. [Laporan](M53_QR_LABELS_REPORT.md). Setelahnative tutup F1commit/
push lalu F2/F3/G/H, checkpoint bukan stop. .skybee belum update/reset/reseed.

29 Oktober20:53 — F1 review nativePocoUI2PASS1:00/815protectedhashsama/
controlOff/trueexit0. Source672-review frozen (hanya2fileUI/fixture dari awal).
DVfocusedUI2 aktif di
`build/m53-qr-ui-review-dv-20261029-2053-20261029-205253` (session94437),
BackgroundPaused=true. Tunggu trueexit/finally/hash/awakeexact sebelum edit.
Host46PASS61s/printer33PASS69s; reviewhost2PASS21s/analyze129,9s/format2/0.
NativeawalPoco42PASS; DV41PASS1helperUIIDFAIL12:17, decoder lulus/hashes852sama.
[Laporan F1](M53_QR_LABELS_REPORT.md). SetelahDVcurate, normalcommit/push F1,
lalu F2/F3/G/H. Tidak ada update/reset/reseed .skybee; checkpoint bukan stop.

29 Oktober20:47 — F1 native awal source672 ditutup: Poco42PASS8:19/776hashsama;
DV41PASS1UI-helperFAIL12:17/852hashsama/controlOff/awakeexact. Decoder kedua
perangkat lulus. Review memperbaiki form childprinterReturn dan helper reveal
gambar sebelumassert; hostUI2PASS21s/analyze129,9s bersih/format2/0.
Source672-review (hanya2fileUI/fixture berbeda) frozen. Focused nativeUI2 Poco
aktif di `build/m53-qr-ui-review-poco-20261029-2049-20261029-204740`
(session97286); DVfocused berikutnya. Tunggu trueexit/finally/hash sebelum edit.
[Laporan](M53_QR_LABELS_REPORT.md). .skybee belum update/reset/reseed.
F2/F3/G/H tetapaktif; checkpoint bukan stop. OrdinaryPoco aktual0.5.1+8,
.skybee0.5.2+12 (readonly); tidak mengupdate/downgrade package lama.

29 Oktober20:24 — F1 Poco42PASS8:19, termasuk decoder ZXing independen;
776protected entries hashsama/controlOff/trueexit0. Source672 tetap frozen.
DV42 aktif melalui wrapper freshbaseline di
`build/m53-qr-labels-dv-20261029-2024-20261029-202430` (session49596),
BackgroundPaused=true. Tunggu native/finally/hash/awakeexact sebelum edit source.
Host46PASS61s/printerlama33PASS69s/analyze12s/l10n1296/PIN106match.
[Laporan](M53_QR_LABELS_REPORT.md), [panduan ID/EN](M53_QR_LABELS_GUIDE.md).
F2/F3/G/H tetapaktif; .skybee belum update/reset/reseed. Draft audit F2 privat
di build/m53/m53-f2-implementation-notes.md. Checkpoint bukan stop.

29 Oktober — F1 host ditutup46PASS61s (QR28 +E3 jadwal13/runtime5),
regresi printerlama33PASS69s, analyzer12s bersih, l10n1296/877/245/PIN106match.
Source672 frozen. Native42 Poco aktif melalui wrapper di
`build/m53-qr-labels-poco-20261029-2014-20261029-201245` (session3279),
BackgroundPaused=true; tunggu trueexit/finally/hash sebelum perubahan source.
DV berikutnya dengan freshbaseline. [Laporan F1](M53_QR_LABELS_REPORT.md).
Belum kertas/scannerfisik; .skybee belum update/reset/reseed. Lanjut F2/F3/G/H.

29 Oktober19:58 — F1 QR label schema35 WIP setelah E3 `6124326` pushed.
Identitas UUID40karakter case-preserved/lookup bersama, renderer modul integer/
quiet4, profil label terpisah dan existing print queue sudah ditulis. Hostlookup5,
search11, renderer8+queue8 PASS19s; regresi cetaklama33PASS69s setelah fixture
member wajib nomor diperbaiki. UI ID/EN320px/text2, analyzer, validator/migrasi
dan native masih diperiksa; belum kertas/scannerfisik. Delta jadwal E3 wajib
dalam nativeF. [Keputusan F1](decisions/M53_QR_LABELS.md). Lanjut F2/F3/G/H,
checkpoint bukan stop. .skybee belum update/reset/reseed;100produk/50transaksi
hanyaH sesudah backup/keylama terverifikasi.

E3 core31–34 lulus nativePoco44+1permissionSKIP danDV45, datahashlama sama/
kontrolOff. Review scoped supplier event dan nextvisitdate host20 lulus; delta
UI/runtime diuji native bersama F. [Bukti/laporan](M53_SUPPLIER_SCHEDULES_REPORT.md).

Jadwal supplier schema34 memakai projection/riwayat revisi operasional, H-1
kalender toko09.00 terpisah dari due-date dan worker/notification bersama.
Owner preference keuangan, Gudang kunjungan; izin ditolak tidak membatalkan
simpan. [Keputusan](decisions/M53_SUPPLIER_SCHEDULES.md). Host selesai, native
E3 gabungan pending sebelum F.

Kredit supplier E3 schema33 ([keputusan](decisions/M53_SUPPLIER_CREDITS.md)): persetujuan keuangan owner terpisah dari nilai
inventori retur; alokasi awal hanya tagihan asal yang masih tersisa, kelebihan
menjadi kredit belum dialokasikan. Alokasi lintas tagihan eksplisit supplier dan
currency sama. Refund hanya uang aktual diterima, jurnal laci bila benar terlacak;
koreksi append-only membatalkan dependensi finansial sebelum undo fisik.
Validator replay saldo dan snapshot historis wajib; UI host lulus, native E3 pending.

Retur fisik supplier memakai draft aditif32, source-item/batch trace, current average, bounded source eligibility ledger dan exact dependent reversal: [keputusan](decisions/M53_SUPPLIER_RETURNS.md). Kredit/refund tetap fakta keuangan owner terpisah yang dikerjakan berikutnya.

Tagihan/payment supplier memakai schema31 aditif, receipt-source snapshot, owner actualpayment, atomic receiving dan validator replay bounded: [keputusan](decisions/M53_SUPPLIER_FINANCE.md). Retur/kredit/jadwal E3 berikutnya; native E3 wajib sebelum F.

29 Oktober — ralat langsung pengguna: setelah seluruh M5.3 selesai, handoff
.skybee kondisi pertama dibuka dengan reset database lama dan seed sintetis
100 produk beragam, beberapa supplier/pelanggan, 50 transaksi. Cadangan lama
harus dibuat/diverifikasi dahulu; reset belum dilakukan. Lihat
[keputusan handoff baru](decisions/M53_FRESH_EXPLORATION_AMENDMENT.md).

Ralat pengguna29Oktober untuk M5.3 bagian8: output label baru **QR code**,
menggantikan barcode; ketentuan lain tetap. Dikerjakan setelah E3 sesuai urutan,
payload produk stabil/lookup literal dan kualitas fisik tetap diverifikasi:
[keputusan QR label](decisions/M53_QR_LABEL_AMENDMENT.md).

Prasyarat keuangan supplier E3 memakai izin tempo defaultoff dan riwayat
perubahan aditif30, owner-only CAS dengan baca operasional Gudang. Tidak
menginfer payment/utang dari penerimaan lama:
[keputusan izin tempo](decisions/M53_SUPPLIER_TERMS.md). Invoice/payment/retur/
kredit disetujui/jadwal tetap wajib sebagai pekerjaan E3 berikutnya.

Opname M5.3 memakai draft/baseline/batch snapshot aditif29, NULL vs0, Undo50,
recount eksplisit, biaya moving-average serta total pool kosong tepat. Finalisasi
atomik menolak revisi stok/master yang berubah dan menyimpan snapshot immutable:
[keputusan opname](decisions/M53_STOCKTAKE.md). Barang temuan bukan pembelian
atau utang supplier; laporan selisih konsolidasi mengikuti F.

Draft penerimaan banyak barang M5.3 memakai persistensi aditif27–28, scan1unit dasar,
baseline/CAS, satu writer atomic dan direct receipt item provenance. Reversal
seluruh dokumen memerlukan tinjauan semua baris dan dependency check:
[keputusan penerimaan](decisions/M53_RECEIPT_DOCUMENTS.md). Opname dan E3 tetapaktif.
Baseline master dan stok berbeda; NULL baseline stok legacy wajib ditinjau ulang,
tidak dibackfill sebagai angka yang seolah pernah dihitung.

Harga pembelian terakhir dan editor penerimaan tunggal M5.3 mengikuti
[keputusan editor](decisions/M53_RECEIPT_EDITOR.md): sumber actual/reference/
unknown, konversi tepat per basis input, ownership draft dan revision guard.
Dokumen multi-item/opname serta keuangan supplier tetap kebutuhan E berikutnya.

Daftar gudang/supplier master M5.3 mengikuti [keputusan browse](decisions/M53_WAREHOUSE_BROWSE.md):
ranking expiry/stockout/terbaru di SQL, cursor berkonteks, filter gabungan,
supplier master terpisah penerimaan dan peringatan grosir sesuai currency.

Metadata ons100g dan parser ukuran M5.3 mengikuti locale UI terpisah dari
currency, dengan migrasi aditif25 dan snapshot immutable:
[keputusan implementasi](decisions/M53_ONS_LOCALE.md).

Scanner kamera M5.3 mengikuti [kontrak kamera bersama](decisions/M53_BARCODE_CAMERA.md):
lookup literal, konfirmasi/rearm, lifecycle/otorisasi dan pilihan EAN13/UPC eksplisit.

Kas fisik M5.3 mengikuti [kontrak jurnal laci](decisions/M53_CASH_DRAWER.md):
defaultoff, sesi/unknown opening eksplisit, tender/change atomik, provenance
pelunasan/refund, recount/closure append-only dan audit pemilik ber-PIN baru.

Pencarian M5.3 memakai kelayakan jual, exactcode tier, agregat rolling30hari dan
cursor cache/epoch dengan bounded Provider: [kontrak implementasi](decisions/M53_PRODUCT_SEARCH.md).

Member M5.3 memakai ID stabil, normalisasi nomor terpisah dari currency/bahasa,
kompatibilitas utang legacy, paid opt-in dan kunjungan turunan SQL. Hak CRUD dan
arsip hanya pemilik: [keputusan implementasi](decisions/M53_MEMBERS.md).

Tender M5.3 menyimpan rincian deklarasi pecahan dan nominal tanpa rincian secara
terpisah, dengan kompatibilitas retry lama serta editor nominal cepat publik:
[kontrak implementasi](decisions/M53_TENDER.md). Jurnal laci/audit wajib mengikuti D.

Kunci Kasir opsional terpisah dari capability Kelola dan defaultoff, dengan
opaque lock route, fresh owner config, PIN/epoch/commit guard serta preservasi
cart/tender/dirty Back: [keputusan implementasi](decisions/M53_CASHIER_LOCK.md).

Onboarding tujuh langkah memakai marker fresh dan staging non-secret/encrypted,
commit konfigurasi+credential atomik tanpa grant; toko legacy tidak diulang.
Lihat [batas dan invariant penyiapan](decisions/M53_ONBOARDING.md).

Transisi pelacakan mengikuti [scope closure](decisions/M53_TRACKING.md):
saldo/batch/nilai diarsipkan, bukan opname0 atau HPP; expiry berdiri sendiri
dari flag tracking. Laporan selisih wajib mengecualikan link tracking change.

M5.3 biaya unknown mengikuti [kontrak persistensi](decisions/M53_UNKNOWN_COST.md):
flag legacy aditif, canonical nullable, mixed pool tanpa average tebakan, snapshot
lama immutable dan rekonsiliasi eksplisit/audit; coverage pada laporan/ekspor.

26 Oktober — klarifikasi pengguna: Back terkunci dengan form berubah tetap
memunculkan peringatan generik. Tetap terkunci atau buang dan kembali ke Kasir;
tidak commit, tidak membuka data tanpa autentikasi, cart/tender tetap.
[Keputusan dan acceptance](decisions/M53_LOCKED_BACK.md).

26 Oktober 2026 — M5.3 aktif sesuai [kontrak pengguna](decisions/M53_REQUEST.md).
Cakupan A–H mencakup onboarding/preferensi/stok/biaya, akses terpisah, kasir/member,
kas fisik, gudang/supplier/utang/jadwal, output/laporan dan keselamatan data.
M5.4/M5.5/M6 tetap terpisah. Ketentuan lama yang bertentangan digantikan kontrak
ini; data eksplorasi wajib dipertahankan. Progres dan batas pada [checkpoint](M53_CHECKPOINT.md).

Koreksi langsung25Oktober2026: profil tanpa footerFeedVersion yang membawa feed6 (default lama) dibaca sebagai3, termasuk sesudah restart. Nilai lama selain6 tetap. Simpan berikutnya menandai versi sehingga pilihan manual0–8, termasuk6, tetap berlaku. Snapshot job yang sudah disiapkan tidak dinormalisasi; tidak ada rewrite SQL/data bisnis. Data lama tidak membedakan default6 dan pilihan manual6; aturan kompatibilitas ini khusus mengikuti koreksi pengguna. Menggantikan kebijakan mempertahankan bottom6 lama pada catatan sebelumnya.

Tambahan langsung25Oktober2026: sesudah perbaikan cetak, pengguna meminta
feed sebelum header manual/default3 dan pilihan protokol seperti referensi
OpenLabel. Implementasikan ESC/POS Raster/Kolom, TSPL dan CPCL sesuai kontrak
[dukungan protokol](PRINTER_PROTOCOLS_20261025.md). Tidak mengklaim seluruh
merek/protokol proprietary/BLE pada screenshot. Ini perluasan yang diminta
langsung, bukan aktivasi otomatis milestone lain. Profil/snapshot/transaksi
lama dipertahankan, hardware tambahan dicatat unverified.

Tindak lanjut bug25 Oktober2026: output 80 mm MHT-P29L Bluetooth harus mengirim
seluruh raster dan footer dalam satu dokumen tanpa ekor dari job sebelumnya.
Kontrol laju/finalisasi tidak boleh menjadi retry, cutter, pergantian codepage,
atau perubahan transaksi. Profil/lebar/feed tersimpan tetap milik pengguna.
Keberhasilan transport tetap bukan bukti kertas; kalibrasi fisik dicatat terpisah.
Dukungan banyak printer mengikuti protokol/kemampuan, bukan daftar merek.
Tidak ada cabang encoder berdasarkan MHT-P29L. ESC1/ESC2 OpenLabel belum diuji
oleh pengguna dan bukan pemetaan protokol terverifikasi; CPCL/TSPL/BLE tidak
ditambahkan pada scope bugfix awal. Sesudahnya pengguna mengotorisasi
TSPL/CPCL sebagaimana kontrak lanjutan di atas; BLE tetap belum ditambahkan.
Tambahan25Oktober sesudah hasil cetak utuh: ruang kosong akhir struk dapat
diketik manual0–8baris atau−/+, tersimpan per printer;0tanpa tambahanfeed.
Default baru/reset template3baris mengikuti instruksi langsung pengguna.
Kebijakan kompatibilitas legacy6 mengikuti koreksi langsung di atas;
jarak fisik kepala cetak tidak dijanjikan dapat dihilangkan oleh feed0.

Penutupan validasi 24-10-2026 00:19 WIB: verifikasi sesudah temuan Realme dibatasi pada perubahan yang relevan. DV/Poco masing-masing satu kasus migrasi PASS; source fitur dan kebutuhan tetap. Tidak ada fitur dihapus atau downgrade. Batas audit DV terdahulu dicatat pada [Laporan lengkap](REALME_C11_RESUME_20261023.md).

Klarifikasi24Oktober2026: ketersediaan DV/Poco untuk verifikasi berarti hanya
kasus yang terdampak perbaikan temuan Realme, bukan pengujian ulang suite lama.
Tidak memperluas fitur atau tahap. Poco suite60 tidak dijalankan.

Verifikasi tambahan23Oktober: DV8910 dan Poco F6 tersedia sesudah perubahan
Realme. Pengujian terisolasi mempertahankan data/aplikasi Skybee uji mandiri;
tidak mengubah kebutuhan fitur atau mengaktifkan tahap berikutnya.

Instruksi pengujian23 Oktober2026: Realme C11 dilanjutkan dari checkpoint lama
sampai perubahan M5.2 terbaru, otomatis tanpa acceptance manual. Pengguna
menangani izin/setting/reboot bila dibutuhkan; jangan menghapus fitur atau
downgrade demi tes. Bila alternatif tersebut diperlukan, cukup laporkan hasil
dan alasan di laporan akhir. Kebutuhan fitur tetap; M5.3–M6 belum dimulai.

Penutupan22 Oktober2026: implementasi/pemeriksaan tersedia M5.2 A–H dan handoff
Skybee0.5.2+9 selesai. Scope/keputusan tetap mengikuti kontrak22request, tidak
mengaktifkan M5.3–M6. Data eksplorasi dipertahankan; pengguna mengonfirmasi
fingerprint Kelola berhasil. Konfigurasi biometrik tetap aktif, tidak dihapus
untuk smoke PIN; hanya route debug sementara menonaktifkan auto-biometrik.
Lihat [hasil aktual dan batas](M52_REPORT.md).

Audit upgrade debug Skybee memegang satu lease dari pembacaan schema lama,
prepared proof, migrasi sampai verifikasi selesai. Worker debug tidak membuka
DB sebelum seed/foreground proof lengkap. Untuk insiden upgrade pertama M5.2,
pemulihan terarah hanya menerima perubahan monotonik pada
`m5_store.alert_generation` dan `alert_state.evaluation`, setelah ciphertext
snapshot asli cocok dengan seluruh prepared proof. Seluruh baris dan kolom
lama lainnya wajib identik. Proof membedakan fakta bisnis yang cocok dari dua
metadata berubah; tidak reset, mengubah preferensi, atau menulis ulang data.
Aturan ini khusus launcher debug Skybee, bukan kelonggaran restore umum.

Keputusan kalibrasi22 Oktober2026: setelah sampel Iware58 Bluetooth feed6/2
utuh dan feed3dicetak sekali atas permintaan tambahan, pengguna memilih **feed3
yang terbaik**. Opsi coba pada profil58mm menjadi Iware58/3baris; perubahan
hanya mengisi form profil saat diketuk, tetap memerlukan Simpan. Default aman6
untuk profil umum dan seluruh saved profile tidak dimigrasikan otomatis.

Catatan implementasi M5.2: nama rak diselesaikan melalui ID stabil saat write;
rename menaikkan revision produk agar draft lama tidak menimpa label baru.
Migrasi13→14 tetap aditif, label/snapshot historis tidak dinormalisasi ulang.
Calendar memakai `showDatePicker` bawaan Flutter (tanpa plugin kalender baru).
Output telepon mencakup detail piutang; input kontak tetap editor. Lihat
[laporan dan batas pemeriksaan](M52_REPORT.md).

Tambahan langsung pengguna22 Oktober2026: output nomor telepon dapat diketuk
untuk membuka WhatsApp pada nomor kanonik; outputwebsite membuka browser pada
URLhttp/https tervalidasi. Input tetap editor, tanpa membuka app/website saat
mengetik. Hanya tap eksplisit membuka tujuan, tidak mengirim pesan otomatis.

Syarat handoff terbaru22 Oktober2026: uji DV8910 sebelum commit/push dan
pemasangan update debug Skybee terpisah. Pengguna memperbaiki otorisasi DV;
implementasi serta pemeriksaan host/Poco dapat berlanjut.

**22 Oktober2026 — M5.2 AKTIF berdasarkan instruksi unggahan pengguna:**
M5.2 kini perbaikan operasional A–H, bukan redesign. M5.3 planned/scope belum
ditetapkan, M5.4 masukan penggunaan nyata, M5.5 desain visual, M6 rilis/legal.
Kontrak lengkap [M52_REQUEST](decisions/M52_REQUEST_20261022.md), checkpoint
[CURRENT_HANDOFF](CURRENT_HANDOFF.md). Data eksplorasi `.skybee` dipertahankan;
input jumlahawal kosong menyimpan999+flag untracked, biaya acuan snapshot, promo
quantity hanya retail. Commit/push biasa origin/main dan update Skybee setelah
pemeriksaan diotorisasi; tidak force-push/reset/reseed. Checkpoint lama tentang
M5.2 menunggu desain dipertahankan sebagai histori.

Addendum21 Oktober2026 — handoff demo terpisah yang diminta pengguna:
`skybee kasir` memakai package debug `com.example.kasir_app.skybee`, toko
`toko skybee`, PIN dummy pilihan pengguna,100barang dengan variasi kondisi dan
fakta pendukung melalui service. Tidak mengganti identitas ordinary. Seed hanya
sekali di sandbox baru, tidak menimpa data pengujian selanjutnya. Pengguna
menguji mandiri; tidak menunggu laporan hasil atau menjadwalkan follow-up.
[Kontrak/implementasi/bukti](SKYBEE_DEMO_HANDOFF_20261021.md).
Bukan M5.2/M6 atau perubahan identitas rilis.

## Addendum aktif M5.1 / M5.2 — 19 Oktober 2026

Klarifikasi printer20 Oktober2026: pengguna meminta ruang kosong agar footer
mencapai area sobek/potong. Source default feed profil baru menjadi6baris;
kalibrasi tersimpan tetap dipakai (saved3 tidak diubah diam-diam). Footer
diagnostik terlihat setelah tambahan3LF, sebelumnya dilaporkan belum tercetak;
posisi versus flush belum dipastikan. Regresi host/native feed6 kini PASS;
build debug/release0.5.1+8 dan handoff ordinary Poco selesai21 Oktober2026.
Paper baru default6 belum diuji. Lihat [laporan akhir](M51_FINAL_REPORT_20261021.md).
Bukan redesign M5.2.

Kebutuhan baru setelah acceptance M5: [kontrak lengkap A–G](decisions/M51_REQUEST_20261019.md).
M5.1 mencakup metadata ukuran desimal eksak/rak/catatan (bukan penjualan timbang),
biometrik Class3 dan kebijakan sesi, cetak recovery nonpersisten, numpad/tender/
kembalian, ekspor CSV/XLSX, transport USB Host, dan maintenance SQLCipher saat
idle setelah backup valid. Pada19Oktober M5.2 masih planned; kontrak22Oktober
mengaktifkan operasional A–H dan memindahkan desain ke M5.5. M6 tetap rilis/
legal/identitas/Play. Aturan baru menggantikan bagian lama hanya dalam cakupan
tersebut. M5 tidak dibuka kembali atau dinyatakan gagal oleh kebutuhan baru.

Checkpoint A: schema9 menambah size_milli (thousandths, positif sampai
999999999999), size_unit g/kg/ml/l, shelf_location80 dan product_note1000
karakter Unicode. Nilai/unit kosong bersama menjadi null. Input desimal ID koma/
EN titik, maksimal3digit pecahan tanpa grouping. Metadata hanya keterangan,
stok/harga/HPP tetap pcs. Snapshot nullable pada sale_transaction_items menjaga
fakta lama; catatan/rak tidak masuk payload struk. Kontrak lain A–G tetap aktif
meskipun belum diimplementasikan, lihat laporan checkpoint.


Checkpoint B: schema10 management_policy legacy/1m/5m/15m/immediate.
Upgrade menjaga kunci background+idle5menit; fresh install immediate+idle5menit.
Timed grace memakai idle termasuk background, resume tidak memperpanjang;
keyguard/manual lock/restart/PIN/restore tidak dilampaui. Fresh proof sensitif
terikat purpose dan60detik, scoped dialog juga dibatasi generation/deadline.
Class3 CryptoObject per-use/binding lokal terpisah dari SQLCipher/backup;
PIN aplikasi tetap alternatif, tidak menerima weak face/device credential.
Biometrik fisik belum diuji; kode/hasil otomatis dirinci pada checkpoint.


Checkpoint C: cetak kode tersimpan opsional sesudah konfirmasi penyimpanan awal,
melalui fresh auth dan konfirmasi printer/rahasia. Claim60detik satu operasi,
antrean output satu dokumen tanpa persist payload recovery. Mutex output juga
melindungi koneksi manual dan restore; tidak auto retry/fallback. Snapshot struk
pelanggan tidak membawa kode. Key64hex/arsip M5 tetap kompatibel. UI catatan
salinan tersimpan hanya event konfirmasi tanpa isi. QR/mnemonik belum dibuat.


Checkpoint F: schema11 menambah transport profil default Bluetooth untuk data
lama, cursor50 terfilter transport/BINARY. USB Host optional memakai printer
class7/subclass1/protocol1/2/BULK_OUT, izin dan perangkat eksplisit, identitas
attachment/serial unik yang tidak ambigu, output gate lintas engine dan tanpa
retry/fallback otomatis pada hasil ambigu. Adapter di source; diagnostik USB DV
81byte lulus otomatis dan lima baris kertas PASS dilaporkan pengguna. Raster
41717byte/11chunk kemudian diterima; logo/barang/nominal sesuai reported,
footer baru terlihat setelah tambahan3LF. Default6 hanya teruji otomatis;
paper default6/fault fisik belum terverifikasi. Hasil DV0target lama tetap historis,
bukan PASS cetak. Detail/bukti:
[USB Android](M51_USB_ANDROID.md).

Checkpoint D/E/G,20 Oktober2026: implementasi schema12/13 tersedia. D memakai
numpad internal/raw canonical dan CashTender received/applied/change/debt;
konfigurasi maksimum8nominal per currency, input kosong ditolak, tindakan hutang
nol eksplisit. Tender immutable atomik bersama checkout, legacy tidak dibackfill.
E mengekspor snapshot laporan M4 dalam satu read transaction, keyset100row,
CSV UTF8BOM aman formula dan XLSX identifiers/uang sebagai text eksak. SAF laporan
dua fase, PIN setelah pemilih lokasi lalu aksi Tulis eksplisit/readback digest;
cancel mencapai native stream. G menunggu backup valid, idle+charging/delay6jam,
lease backup-work→DB tanpa menunggu, threshold1024free pages/25%, cooldown7hari
sukses/1hari attempt, ruang2×DB+32MiB. VACUUM tidak prune/rekey; checkpoint WAL
tanpa menunggu reader dan ukuran berkas fisik diverifikasi. Status lokal/reset
sesudah restore. Kontrak/bukti dan batas fisik pada
[D/E/G](M51_CASH_REPORT_EXPORT_MAINTENANCE.md). Catatan saat itu M5.2 menunggu
desain; scope aktif22Oktober mengikuti kontrak operasional di atas.

Bangun proyek Flutter lengkap untuk aplikasi kasir, persediaan barang, dan pencatatan piutang pelanggan. Saya seorang programmer dan menggunakan Android Studio. Saya akan memakai aplikasi ini di toko pribadi, memperbaikinya berdasarkan penggunaan nyata, lalu mempertimbangkan rilis di Google Play.

Prioritas produk adalah kemudahan penggunaan: buka aplikasi, cari/scan barang, susun belanja, dan selesaikan transaksi. Fitur opsional muncul saat diperlukan. Aturan data dan perhitungan harus tetap benar tanpa membebani pengguna dengan istilah teknis.

Target utama adalah toko kecil dan minimarket. Toko besar atau supermarket boleh menggunakan aplikasi jika menerima kemampuan dan batasannya. Jangan membatasi penggunaan berdasarkan ukuran toko, menambahkan hard limit jumlah produk/transaksi tanpa alasan teknis, atau mengklaim aplikasi mempunyai kemampuan enterprise yang belum tersedia.

Dokumen ini adalah spesifikasi lengkap hasil akhir, untuk disimpan sebagai `docs/SPEC.md` di proyek. Instruksi eksekusi singkat menentukan tahap yang sedang diminta; spesifikasi keseluruhan tetap menjadi acuan untuk menghindari keputusan yang menyulitkan tahap berikutnya. Jika diminta satu tahap, selesaikan implementasi dan pemeriksaan tahap tersebut lalu laporkan hasilnya, tanpa otomatis mengerjakan tahap lain. Jika diminta seluruh proyek, gunakan milestone dan checkpoint, bukan satu keluaran kode panjang di chat.

Kerjakan implementasi nyata dalam file workspace. Jangan berhenti pada rencana ketika tugasnya meminta implementasi, contoh satu file, pseudocode, atau daftar saran. Pertahankan pekerjaan dan data yang sudah ada. Untuk informasi yang belum tersedia, pilih default yang aman dan dokumentasikan; lanjutkan bagian yang tidak bergantung pada informasi tersebut. Minta informasi hanya jika benar-benar menghalangi keputusan penting. Jangan menganggap integrasi atau pengujian berhasil jika belum dapat dijalankan.

## 1. Teknologi dan batas operasional

- Gunakan Flutter dan Dart dengan versi stabil yang kompatibel, Provider untuk state management, dan SQLite terenkripsi SQLCipher melalui adapter kompatibel `sqflite` untuk Android (keputusan M5, 16 Oktober 2026). Cantumkan versi SDK dan dependency yang dipilih beserta alasan pentingnya.
- Target implementasi dan pengujian pertama adalah Android. Struktur UI dan aturan bisnis disiapkan agar dapat digunakan kembali untuk iOS/web, tetapi kemampuan plugin pada platform lain harus dinyatakan sesuai hasil pemeriksaan. Jangan menjanjikan semua fitur lintas platform sudah bekerja.
- Satu perangkat aktif per toko adalah mode default. M5.5 menambah LAN opsional dengan satu host Android berwenang, Kasir lokal pada host, dan satu klien Gudang. Klien menyimpan draft penerimaan dan mengirim konfirmasi ke writer SQLCipher host. Selama host Android aktif, foreground service dan CPU lease mendukung operasi latar belakang dengan notifikasi generik. Pemilik menghentikan host untuk melepas lease, dan proses baru memerlukan aktivasi ulang. Lihat [kontrak LAN](M55_LAN.md) untuk matriks aksi, TLS, revisi, retry, dan pemulihan.
- Aplikasi tetap dapat menjalankan fitur kasir dan gudang dalam mode satu perangkat tanpa internet, akun aplikasi, server eksternal, atau akun Google. Mode LAN memakai host lokal tanpa kebutuhan internet.
- Google Drive adalah backup/restore opsional, bukan database pusat atau sarana sinkronisasi. Tidak menghubungkan Google tidak boleh menghalangi penggunaan aplikasi.
- Bahasa UI Indonesia/Inggris melalui localization resmi Flutter, dengan pilihan tanpa PIN dan persistensi; ikuti perangkat id/en pada awal, fallback Inggris. Mata uang default IDR scale 0 (kebijakan rupiah bulat), pilihan USD/MYR/EUR scale 2 melalui Pengaturan terproteksi hanya sebelum ada data keuangan. Number locale mengikuti bahasa secara eksplisit id_ID/en_US, terpisah dari currency dan zona waktu. Jumlah barang tetap unit bulat tanpa konversi dus/kilogram/pecahan. Rincian kontrak ada pada bagian 18.
- Zona waktu toko dapat dikonfigurasi, default Asia/Jakarta. Simpan waktu transaksi secara konsisten dan gunakan zona waktu toko untuk laporan, batas hari, kedaluwarsa, dan jadwal backup. Tanggal kedaluwarsa adalah tanggal kalender, bukan timestamp yang bergeser karena konversi UTC.

## 2. Struktur kode dan dokumentasi pemeliharaan

Pisahkan UI/widget, Provider, aturan bisnis/service/use case, repository, serta implementasi database dan integrasi perangkat. Gunakan struktur modular yang sesuai ukuran proyek. Hindari satu `main.dart` atau satu Provider raksasa, tetapi jangan membuat abstraksi yang tidak mempunyai kegunaan nyata.

Provider menyimpan keadaan layar dan menghubungkan UI dengan service. Checkout, restock, pelunasan, dan pembatalan transaksi dikerjakan oleh aturan bisnis yang dapat diuji. SQL dan akses plugin tidak ditanam langsung di widget. Gunakan `Consumer`, `Selector`, atau mekanisme Provider yang sesuai untuk membatasi rebuild.

### Batas tanggung jawab Provider

Larangan satu Provider raksasa merupakan aturan arsitektur, bukan sekadar anjuran tentang panjang file. Jangan membuat `AppProvider`/`StoreProvider` yang sekaligus mengurus keranjang, pencarian, master barang, transaksi, hutang, laporan, PIN, printer, dan backup. `MultiProvider` boleh digunakan sebagai composition root untuk dependency injection; itu tidak berarti semua state digabung menjadi satu object.

Pemisahan berikut menjadi acuan. Nama dapat disesuaikan dengan alasan yang terdokumentasi, tetapi batas tanggung jawabnya harus dipertahankan:

| State/controller | Tanggung jawab |
| --- | --- |
| `CartProvider` | Keranjang/draft, quantity, total tampilan, dan undo perubahan keranjang |
| `ProductSearchProvider` | Query, debounce, hasil suggestion terbatas, loading/error, dan penolakan hasil async usang |
| `CheckoutProvider` | Form pembayaran, pelanggan terpilih, status submit, dan hasil checkout |
| `InventoryProvider` | State layar gudang, filter, cursor halaman, dan pemanggilan operasi persediaan |
| `ReceivablesProvider` | Daftar/detail piutang dan state pencatatan pelunasan |
| `SaleHistoryProvider` | Filter, halaman, dan detail transaksi penjualan |
| `ReportsProvider` | Periode/filter laporan, ringkasan, dan halaman rincian |
| `ManagementSessionProvider` | Status akses pengelolaan dan kedaluwarsa sesi |
| `SettingsProvider` | State formulir pengaturan toko dan konfigurasi fitur |

- Satu state memiliki satu pemilik; jangan menduplikasi keranjang di CheckoutProvider atau seluruh katalog di beberapa Provider.
- Gunakan scope/lifecycle yang sesuai: state kasir/draft bertahan sesuai alurnya; state layar riwayat/laporan dapat dilepas saat layar ditutup. Buka Provider yang diperlukan secara lazy, bukan seluruh fitur aktif sejak startup.
- SQL, pembukaan transaksi database, rumus valuasi/HPP, hashing, upload, dan transport Bluetooth menjadi tanggung jawab service/repository. `CheckoutService` dapat mengoordinasikan beberapa domain dalam satu transaksi database; koordinasi itu tidak dipindahkan ke Provider global.
- Dependensi shared seperti koneksi database, repository, atau service tidak dilarang. Hindari circular dependency antar-Provider dan efek notifikasi yang memicu loop.
- Widget hanya berlangganan state yang diperlukan. Perubahan teks pencarian tidak membangun ulang seluruh keranjang; perubahan quantity tidak menjalankan ulang laporan/gudang. Pastikan nilai yang dipilih Selector dapat dibandingkan dengan benar, misalnya snapshot immutable.
- Setelah commit, lakukan refresh/invalidation pada data yang terdampak secara terarah. Provider bukan sumber kebenaran stok atau piutang; database dan aturan bisnis tetap menjadi sumber kebenaran.

Saya ingin mudah memahami dan mengelola kode:

- Tambahkan catatan singkat pada file/modul utama: tujuan, tanggung jawab, dependensi penting, dan aliran data.
- Gunakan Dartdoc `///` untuk API publik dan operasi bisnis penting; jelaskan parameter, hasil, validasi, exception, serta efek pada data jika relevan.
- Beri komentar pada logika yang tidak jelas: transaksi atomik, snapshot HPP, pembulatan, FEFO, idempotensi, undo, migration, hashing PIN, backup konsisten, dan recovery restore.
- Jelaskan alasan suatu aturan, bukan mengulang setiap baris kode. Tidak perlu komentar pada operasi trivial.
- Tandai lokasi konfigurasi tema, format rupiah, printer, backup, PIN, identitas pengembang, dan dokumen legal. Jangan hardcode rahasia atau konfigurasi produksi di widget.
- Buat README dengan struktur proyek, setup Android Studio, cara run/build/test, dan panduan perubahan umum. Tambahkan dokumentasi skema/aturan bisnis, pemeliharaan/migration, integrasi printer/Google Drive, serta persiapan rilis.
- Jelaskan cara menambah kolom melalui migration, mengubah ambang peringatan, memperbarui dokumen legal, dan mengganti integrasi tanpa merusak data.

Siapkan kontrak repository yang wajar untuk API di masa depan, termasuk hasil pagination dan cursor bertipe. Jangan membuat backend atau sinkronisasi palsu pada versi ini.

### Penamaan domain transaksi

Gunakan tabel `sale_transactions` dengan model/domain `SaleTransaction`, serta tabel detail `sale_transaction_items` dengan model `SaleTransactionItem` dan foreign key `sale_transaction_id`. Repository domainnya bernama `SaleTransactionRepository` atau nama setara yang jelas. Gunakan nama yang sama secara konsisten pada SQL, migration, DTO, alokasi pembayaran, alokasi batch, history, test, dan dokumentasi. Jangan memperkenalkan entitas berbeda bernama `Sale`, `Sales`, dan `SaleTransaction` untuk fakta transaksi yang sama.

`SaleTransaction` adalah transaksi bisnis penjualan. Objek transaksi sqflite adalah transaksi database dan harus dibedakan melalui nama variabel/alias seperti `dbTxn`. Penerimaan gudang tetap `StockReceipt`, stok `StockBatch`/`StockMovement`, dan pembayaran `Payment`. Pemisahan domain berasal dari tanggung jawab dan kontrak, tidak hanya nama tabel; checkout boleh mengubah penjualan, persediaan, dan pembayaran secara atomik.

Jika belum ada database produksi, gunakan nama tersebut sejak migration awal. Jika database lama sudah ada, rename/migrate dengan mempertahankan data dan semua relasi/index; jangan drop-recreate tabel secara destruktif.

## 3. Penggunaan pertama dan mode akses

Ada dua mode penggunaan, bukan dua akun yang wajib login:

1. Kasir terbuka tanpa PIN untuk penjualan dan pencatatan pelunasan.
2. Pengelolaan melalui PIN untuk Gudang, Pengaturan, laporan HPP/laba, backup/restore, dan tindakan koreksi penting.

Hanya pada penggunaan pertama, tampilkan penyiapan singkat untuk persetujuan pengguna, informasi toko, dan pembuatan PIN. Nama toko cukup diisi sekali; alamat, WA, logo, dan footer boleh dilengkapi kemudian. Buat PIN baru dengan konfirmasi, jangan memakai PIN default produksi. Setelah penyiapan, setiap pembukaan aplikasi langsung menuju kasir.

PIN:

- Empat digit, diperlakukan sebagai string agar nol di depan tetap berlaku. Input numerik dan checkbox `Tampilkan PIN`, default tersamarkan.
- Simpan hash dengan salt acak memakai KDF yang sesuai, misalnya PBKDF2-HMAC-SHA256 atau Argon2id dengan parameter yang diperiksa terhadap panduan terkini dan diuji pada perangkat target. Jangan menyimpan PIN plaintext atau hanya SHA-256 cepat.
- Terapkan pembatasan percobaan/jeda progresif. State pembatasan tidak boleh hilang hanya karena aplikasi ditutup.
- Verifikasi hak pengelolaan di service/tindakan penting, bukan hanya menyembunyikan tombol. Kunci kembali saat aplikasi masuk latar belakang atau setelah tidak aktif, dengan default sesi pengelolaan lima menit.
- Ubah PIN memerlukan PIN lama atau mekanisme pemulihan yang sah. Sediakan kode pemulihan acak yang kuat, ditampilkan saat penyiapan dan dapat diperbarui setelah verifikasi. Simpan verifikatornya, bukan kode plaintext; jelaskan penyimpanan kode di luar perangkat. Jangan membuat tombol reset PIN tanpa pemeriksaan.
- Dokumentasikan batas perlindungan PIN pendek dan prosedur jika PIN/kode pemulihan hilang. Jangan menyamakan hash PIN dengan enkripsi database.
- Audit pada versi ini mencatat mode/instalasi dan tindakan, bukan mengklaim identitas individu karena PIN digunakan bersama.

## 4. Desain antarmuka

Gunakan Material 3 dengan dark mode default. Latar arang gelap, permukaan sedikit lebih terang, teks berkontras jelas, dan hijau mint untuk tindakan utama. Contoh arah warna: latar `#14191C`, permukaan `#1E262B`, aksen `#69DBC3`. Verifikasi contrast pairing, jangan hanya mengikuti warna contoh.

- Tulisan isi sekitar 16 sp; nominal total sekitar 28–32 sp. Pesan kesalahan harus terbaca, tidak dibuat sangat kecil.
- Area sentuh utama minimal 48 × 48 dp. Gunakan label untuk tindakan penting; status mempunyai teks/ikon selain warna.
- Mendukung TalkBack, keyboard, pembesaran tulisan, SafeArea, layar sempit, dan orientasi berbeda. Formulir tidak tertutup keyboard dan tidak overflow.
- Tata letak mengikuti lebar ruang aplikasi, bukan sekadar nama perangkat. Pada layar sempit, susun vertikal. Pada ruang lebar yang cukup, pencarian/katalog di kiri dan keranjang di kanan. Pertahankan total/Bayar mudah dijangkau.
- Jangan tampilkan navigasi bawah, dashboard, laporan, HPP, atau menu gudang pada awal kasir.
- Header kasir: nama toko, tombol `Hutang`, dan `Kelola` dengan ikon kunci. Kelola meminta PIN sebelum memperlihatkan pilihan pengelolaan.
- Di Gudang, gunakan bagian `Barang`, `Kategori`, dan `Supplier`, pencarian, serta tombol tambah yang jelas. Riwayat, laporan, dan pengaturan berada dalam pengelolaan.
- Gunakan istilah sehari-hari: `Harga beli`, `Harga jual`, `Barang masuk`, `Sisa hutang`. Identitas internal, nama tabel, dan detail protokol tidak ditampilkan sebagai pekerjaan pengguna.

## 5. Identitas dan master barang

Pisahkan `id` internal, kode toko/SKU, dan barcode:

- `id` wajib, stabil, otomatis oleh lapisan data, unik, dan tidak dapat diedit pengguna. Pilih format yang terdokumentasi dan sesuai kemungkinan migrasi.
- SKU boleh diisi manual atau dibuat otomatis. Tombol `Buat kode` opsional, tetapi menyimpan tanpa mengisinya tetap menghasilkan kode unik. Terapkan constraint unik dan tangani benturan; jangan mengandalkan timestamp saja.
- Barcode kemasan opsional, disimpan sebagai teks untuk mempertahankan nol di depan. Nilai kosong adalah `NULL`. Barcode yang terisi tidak boleh ambigu antarproduk, termasuk produk arsip; arahkan pemulihan jika kode sudah dimiliki produk arsip.
- Nama, harga jual, kategori, alias pencarian, stok minimum, dan pengaturan kedaluwarsa disimpan pada produk sesuai kebutuhan. Jumlah stok default nol, tidak `NULL` dan tidak negatif.
- Simpan nominal jual/bayar dalam integer minor units sesuai currency_code/currency_scale; IDR tetap integer rupiah tanpa x100. Money membawa metadata dan memeriksa mismatch/overflow. Biaya rata-rata memakai fixed-point 10^6 per minor unit terpisah dari scale mata uang; hindari floating point biner dalam bisnis uang. Contoh rupiah pada bagian 10 tetap berlaku untuk IDR.

CRUD Barang, Kategori, dan Supplier:

- Relasi kategori menggunakan `category_id`; UI memilih/mencari nama. Izinkan barang tanpa kategori dengan tampilan `Belum dikategorikan` agar input awal tetap mudah.
- Supplier opsional: `id` otomatis, `name` wajib hanya jika record supplier dibuat, `contact_number` opsional berbentuk teks, serta metadata/arsip internal.
- Supplier aktual terutama dicatat pada penerimaan/restock; `supplier_id` boleh `NULL`. Produk yang sama bisa diterima dari supplier berbeda. Tidak perlu membuat supplier dummy atau mewajibkan pengguna menyimpan sales yang hanya datang sekali.
- Dropdown suggestion untuk relasi dan tambah cepat jika pengguna ingin menyimpan master baru.
- Pencarian pada masing-masing bagian. Daftar produk minimal menampilkan nama, harga jual, stok, dan peringatan relevan. Detail memungkinkan restock, perubahan harga, dan arsip.
- Saat membuat barang, tampilkan nama dan harga jual sebagai input utama. Bagian `Stok awal & harga beli`, `Kode, barcode & kategori`, serta `Peringatan stok & kedaluwarsa` dapat dibuka sesuai kebutuhan. Jika stok awal lebih dari nol, harga beli wajib agar HPP dapat dihitung.

## 6. Kasir, pencarian, dan keranjang

Layar pertama: `Cari barang → Daftar belanja → Total → Bayar`.

Pencarian:

- Satu kolom menerima nama, SKU, atau barcode. Exact match barcode/SKU tidak boleh diganti fuzzy match secara diam-diam.
- Support scanner yang mengirim input seperti keyboard, termasuk akhiran Enter. Pemindaian berhasil langsung menambahkan satu unit dan menyiapkan input berikutnya. Kamera bukan syarat versi ini.
- Scan barang sama menambah quantity pada baris yang sama, bukan membuat baris baru.
- Pencarian nama menggunakan suggestion; pengguna memilih hasil untuk menambahkan barang. Jangan memilih hasil pertama otomatis hanya karena pengguna mengetik.
- Contoh `Le Minerale` dapat ditemukan melalui `mineral`, `lemineral`, `le`, serta `air`/`minum` jika kategori, tag, atau aliasnya relevan.
- Gunakan normalisasi nama, bentuk tanpa spasi, pencarian awalan token, kategori, dan alias. Jangan hanya memuat seluruh tabel lalu menjalankan `contains()` di Dart. Tidak perlu AI untuk pencarian ini.
- Prioritas hasil: kode/barcode tepat, nama tepat, awalan nama/token, alias, kemudian kategori.
- Gunakan debounce sekitar 250–300 ms untuk ketikan; scanner exact match diproses segera. Batasi suggestion dan abaikan hasil query lama yang datang terlambat.
- Pilih index/FTS sesuai kemampuan SQLite target; periksa FTS5 dan sediakan fallback. Index B-tree biasa jangan diklaim otomatis mempercepat `LIKE '%kata%'`. Parameterize SQL dan sanitasi sintaks pencarian.
- Tombol X hanya membersihkan pencarian. Barang tidak ditemukan atau stok habis menampilkan pesan dekat input. Produk habis dapat terlihat di hasil, tetapi tidak dapat ditambahkan.

Keranjang:

- Baris berisi nama, harga satuan, quantity, total baris, tombol minus/plus, dan hapus. Quantity dapat diketuk untuk input angka banyak; unit bulat positif dan validasi stok.
- Total/harga hasil perhitungan tidak diedit langsung oleh kasir. Tambahan barang melampaui stok layak jual ditolak.
- Daftar dapat digulir; total dan tombol Bayar tetap tersedia. Tombol `Kosongkan` meminta konfirmasi jika berisi barang dan memberikan undo yang sesuai.
- Simpan draft keranjang lokal agar restart/crash tidak langsung menghilangkan belanja. Draft belum merupakan penjualan atau pengurangan stok. Validasi ulang draft ketika dibuka.
- Jika harga berubah sejak masuk keranjang, beri tahu dan minta penerimaan harga terbaru sebelum checkout; jangan mengubah total diam-diam. Stok juga selalu diperiksa ulang saat checkout.

## 7. Checkout dan piutang pelanggan

Panel pembayaran memuat total serta pilihan `Lunas`, `Sebagian hutang`, dan `Hutang semua`. Lunas menjadi default.

- Lunas tidak meminta nama/HP, uang yang diserahkan, atau kembalian. Pembayaran yang dicatat sama dengan total; aplikasi tidak mengklaim telah memverifikasi uang fisik atau memproses payment gateway.
- Sebagian hutang menampilkan nominal dibayar, nama pelanggan, HP opsional, dan sisa hutang otomatis. Nominal dibayar harus lebih dari nol dan kurang dari total.
- Hutang semua mencatat dibayar nol dan meminta nama pelanggan; HP tetap opsional.
- Hutang melekat pada transaksi, bukan pada setiap baris barang. `Hutang = total − pembayaran yang dicatat`.
- Gunakan `customer_id`, bukan nama sebagai primary key atau unique key. Nama sama memunculkan suggestion pelanggan untuk dipilih, bukan otomatis menggabungkan semua orang dengan nama sama. Pengguna dapat membuat pelanggan berbeda dengan nama sama.
- HP disimpan sebagai teks dan hanya diminta ketika relevan. Jangan membaca phonebook perangkat.

Daftar hutang adalah halaman dengan pencarian nama, saldo aktif, detail transaksi, dan `Catat pembayaran`. Satu pembayaran dapat dialokasikan ke beberapa transaksi; default lunasi transaksi tertua dahulu dan tampilkan rinciannya sebelum konfirmasi. Pembayaran tidak boleh melampaui saldo yang akan dilunasi. Simpan pembayaran dan alokasinya secara atomik.

Jangan mengedit saldo atau menghapus hutang lunas langsung. Saldo dihitung dari penjualan dan pembayaran; data lunas tidak muncul di daftar aktif tetapi tetap tersedia di riwayat. Koreksi pembayaran dilakukan dengan reversal yang dapat ditelusuri dan perlindungan PIN.

## 8. Atomisitas dan pencegahan transaksi ganda

Semua perubahan checkout berada dalam satu transaksi database:

1. Verifikasi akses/data keranjang dan periksa stok layak jual terbaru.
2. Periksa status produk, harga, biaya, serta batch.
3. Kurangi stok dengan update bersyarat dan periksa jumlah baris yang berubah.
4. Simpan `sale_transactions` dan `sale_transaction_items` dengan snapshot nama/kode, harga jual, quantity, dan HPP saat itu.
5. Simpan alokasi batch dan `stock_history`.
6. Simpan pelanggan bila diperlukan, pembayaran/alokasi, serta referensi piutang.
7. Tandai draft sudah diselesaikan dan commit seluruh perubahan.

Jika satu langkah gagal, rollback seluruh transaksi. Gunakan objek transaksi sqflite secara konsisten. Tambahkan constraint stok nonnegatif dan validasi bisnis; jangan hanya memeriksa angka dari Provider sebelum transaksi.

- Nonaktifkan konfirmasi selama penyimpanan; berikan identitas unik satu upaya checkout dan constraint/idempotensi agar tap ganda atau retry tidak membuat penjualan baru.
- Draft ditandai selesai/dihapus secara konsisten dengan commit. Jika aplikasi mati setelah commit tetapi sebelum UI dibersihkan, pembukaan berikutnya mengenali transaksi sudah selesai, bukan menjual draft lagi.
- Jika checkout gagal, keranjang dan input pembayaran dapat dipulihkan untuk koreksi.
- Hanya setelah commit tawarkan cetak struk. Stok dikurangi tepat sekali; tidak diperbarui lagi setelah cetak.
- Gagal cetak tidak membatalkan penjualan. Cetak ulang membaca transaksi tersimpan dan tidak membuat penjualan/HPP/pengurangan stok baru.
- Pencegahan stok minus berlaku untuk operasi pada database lokal yang sama. Jangan mengklaim ini menyelesaikan checkout serentak pada dua perangkat terpisah.

## 9. Restock, stok opname, dan kedaluwarsa

Restock memasukkan jumlah positif dan harga beli per unit, dengan supplier opsional. Catat penerimaan, detail, batch bila relevan, pembaruan stok/valuasi, dan riwayat dalam satu transaksi. Nilai stok tidak boleh diubah bebas melalui edit produk.

- Stok minimum per produk, default awal 5 dan dapat diubah. Peringatan jika stok layak jual `< min_stock`; sediakan cara menonaktifkan peringatan per produk.
- Produk mempunyai opsi `Pantau kedaluwarsa`. Tanggal dicatat per penerimaan/batch, bukan satu tanggal pada master produk.
- Tanggal boleh tidak dicatat agar pengguna tetap dapat memasukkan barang; tampilkan status `Tanggal belum dicatat` dan jangan menganggap tanggal yang hilang pasti aman atau menghasilkan notifikasi kedaluwarsa palsu.
- Alokasikan penjualan FEFO untuk batch yang bertanggal; tentukan perlakuan batch tanpa tanggal secara konsisten dan dokumentasikan. Jangan tampilkan pengelolaan batch sebagai tugas tambahan pengguna.
- Bedakan stok fisik, stok layak jual, dan stok kedaluwarsa. Default barang tidak layak jual mulai tanggal kedaluwarsa yang dicatat; aturan batas tanggal dijelaskan konsisten pada UI dan pengujian.
- Barang kedaluwarsa tidak otomatis dianggap sudah dibuang. Pengeluaran karena rusak/kedaluwarsa dicatat sebagai penyesuaian stok dan nilai persediaan dengan alasan.
- Notifikasi mendekati kedaluwarsa hanya untuk batch bertanggal dengan jumlah tersisa, dalam rentang lima hari kalender sebelum batasnya.
- Stok opname membandingkan jumlah fisik dengan catatan dan membuat penyesuaian selisih dengan alasan, waktu, serta valuasi. Perlindungan PIN berlaku. Jangan menimpa history atau mengubah transaksi lama.

`stock_history` mencakup stok awal, restock, penjualan, penyesuaian, rusak/kedaluwarsa, dan reversal. Simpan referensi sumber serta delta jumlah/nilai yang cukup untuk rekonsiliasi. Riwayat bersifat append-only; koreksi menambah entri pembalik.

## 10. HPP, harga, dan laporan

Gunakan moving weighted average:

`biaya rata-rata baru = (nilai stok lama + biaya barang masuk) / jumlah stok setelah penerimaan`.

- Average cost berubah karena penerimaan/penyesuaian valuasi yang sah, bukan karena harga jual diedit.
- FEFO memilih batch fisik, sedangkan moving average menentukan HPP. Keduanya digunakan dengan konsisten.
- Simpan nilai persediaan dan presisi biaya; dokumentasikan pembulatan/alokasi residu agar persediaan yang benar-benar habis tidak meninggalkan nilai sisa hanya karena pembulatan.
- HPP setiap penjualan disimpan sebagai snapshot. Restock atau edit harga kemudian tidak menghitung ulang laba transaksi lama.
- Simpan `price_history` untuk perubahan harga jual dengan nilai sebelum/sesudah dan waktu. Harga beli aktual terdapat pada penerimaan; perubahan biaya persediaan tetap dapat ditelusuri.
- Hutang dan pelunasannya tidak mengubah HPP. Pelunasan bukan penjualan atau laba baru. Piutang tak tertagih, jika kelak ditambahkan, bukan HPP barang.

Laporan yang tersedia: penjualan, HPP, laba kotor bulan ini, pembayaran yang dicatat pada periode, saldo piutang, serta ringkasan persediaan. Gunakan label `Laba kotor`, karena biaya operasional belum dicatat. Pisahkan pembayaran piutang lama dari penjualan baru. Pembatalan memperhitungkan pembalikan pada periode yang didokumentasikan, tanpa menghapus fakta transaksi asli.

Grafik dan tabel pemilik mengikuti filter laporan dengan pilihan harian,
mingguan mulai Senin, atau bulanan dalam zona waktu toko. Periode kosong
memakai status Belum ada transaksi. HPP yang belum diketahui ditandai sesuai
kelengkapan baris dan sisa cakupan laba kotor parsial.
Retur masuk pada tanggal posting dan kerugian karantina dipisahkan dari HPP.
Ekspor CSV/XLSX menyertakan seluruh periode sesuai pengelompokan terpilih.

Contoh wajib benar: stok 10 × Rp8.000 ditambah 10 × Rp10.000 menghasilkan biaya rata-rata Rp9.000. Penjualan 3 × Rp12.000 menghasilkan penjualan Rp36.000, HPP Rp27.000, laba kotor Rp9.000. Jika dibayar Rp10.000, saldo piutang Rp26.000; pelunasan berikutnya tidak menambah penjualan atau laba kotor.

## 11. Undo, pembatalan, dan arsip

- Hapus keranjang: snackbar `Urungkan` sekitar lima detik. Undo memulihkan perubahan tersebut tanpa menimpa perubahan lain yang dilakukan sesudahnya.
- Kosongkan keranjang: konfirmasi dan undo dengan aturan yang sama.
- Arsip barang: konfirmasi, ubah `is_deleted`, dan sediakan undo/pemulihan. Barang arsip tidak dapat dijual lagi tetapi transaksi lama tetap terbaca.
- Edit harga: undo hanya jika belum ada perubahan lanjutan yang membuat pemulihan tidak sah; simpan riwayat pemulihan.
- Restock salah: reversal atomik hanya jika belum ada pergerakan stok/valuasi berikutnya yang bergantung padanya. Jika sudah ada, arahkan koreksi melalui penyesuaian yang benar; jangan mengembalikan average lama secara naif.
- Jangan menahan transaksi database terbuka selama menunggu batas waktu undo.
- Penjualan/pembayaran yang sudah commit dikoreksi melalui operasi pembatalan resmi dengan PIN, alasan, dan riwayat. Jangan hard-delete transaksi.
- Untuk versi pertama, pembatalan penjualan penuh hanya diizinkan jika barang benar-benar kembali dan tidak ada pelunasan piutang lanjutan yang membuat pembatalan pembayaran ambigu. Kondisi lain ditolak dengan penjelasan sampai alur koreksinya tersedia.
- Pembatalan penjualan membalik stok, valuasi menggunakan biaya snapshot yang sesuai, HPP, dan catatan pembayaran/piutang secara atomik. Perhitungan rata-rata saat ini diperbarui sesuai nilai stok hasil pembalikan; jangan mengubah HPP transaksi lain yang sudah selesai. Batch kedaluwarsa yang kembali tetap tidak layak jual. Pembalikan catatan pembayaran tidak otomatis memindahkan uang fisik; konfirmasi pengguna harus menjelaskan bahwa pengembalian barang/dana yang relevan ditangani di toko.
- Barang dengan stok tersisa memerlukan penanganan stok sebelum arsip. Kategori yang masih digunakan harus dipindahkan ke kategori pengganti atau pengarsipannya ditolak dengan penjelasan. Supplier arsip tetap dapat dibaca pada penerimaan lama.
- Jangan menghapus riwayat keuangan otomatis demi mengecilkan database. Hindari gambar/riwayat duplikat dan batasi ukuran logo serta retensi backup.

## 12. Struk dan printer

Implementasikan dukungan Android untuk printer thermal Bluetooth ESC/POS yang kompatibel. Pisahkan transport printer dan format struk. Target utama Iware MP-581RL/RPP02N 58 mm melalui Bluetooth Classic SPP; gunakan adapter native yang sesuai versi Android/Flutter, dokumentasikan kemampuan aktual dan uji kertas nyata. BLE/USB serta hardware 80 mm belum didukung atau dibuktikan oleh profil generik saja. Jangan mengklaim semua printer dapat digunakan.

- Pengaturan pencarian/pemilihan perangkat, koneksi, printer tersimpan, test print, profil lebar kertas 58/80 mm, dan lebar cetak aktual yang sesuai printer.
- Izin Bluetooth sesuai versi Android, diminta saat fitur dipakai. Tangani izin ditolak, Bluetooth mati, perangkat terputus, dan timeout. Kegagalan printer tidak menghalangi penjualan. Setelah permintaan izin ditolak, aksi berikutnya memberi petunjuk pengaturan izin aplikasi tanpa mengulang dialog Android terus-menerus; PIN tetap terkunci saat lifecycle meninggalkan resumed dan tidak dibuka otomatis oleh hasil izin.
- Pengaturan font bawaan yang didukung, ukuran normal/besar, tebal, dan logo. Jangan menjanjikan font bebas tanpa jalur raster dan pengujian yang benar.
- Struk memuat logo opsional, nama toko, alamat/WA jika diisi, nomor transaksi, waktu, nama barang, quantity, harga satuan, total baris, total transaksi, pembayaran dicatat, sisa hutang/pelanggan jika relevan, dan footer ucapan terima kasih.
- Preview struk dan cetak ulang dari riwayat. Salinan ditandai `SALINAN`. Jangan menyatakan printer pasti telah mencetak hanya karena data berhasil dikirim; tangani keterbatasan status perangkat dan risiko cetak ganda secara jujur.
- Logo dioptimalkan untuk thermal dan tidak disimpan ulang pada setiap transaksi.

## 13. Backup dan restore

Klarifikasi UI M5,18 Oktober2026: sesudah konfirmasi tujuan Google berhasil atau
akun diputus, daftar versi/cursor milik tujuan sebelumnya diinvalidasi dan status
target jadwal dimuat ulang dari service. Pembatalan/penolakan pemilihan tidak
mengubah tujuan dan persetujuan yang telah tersimpan. Ini penerapan pemisahan
konteks akun, bukan perubahan retensi, aturan restore atau sinkronisasi.

Riwayat pengiriman backup di perangkat ditampilkan sebagai catatan lokal semua
akun dengan penanda tujuan saat ini, tujuan lain/sebelumnya, atau tujuan tidak
tercatat. Pisahkan dari daftar arsip akun Drive tujuan; jelaskan halaman kosong
setelah permintaan daftar berhasil. Retensi arsip Drive tidak menghapus riwayat
pekerjaan lokal.

Kegagalan percobaan backup otomatis terakhir yang tersimpan tetap ditampilkan
saat Pengaturan dibuka kembali, termasuk bila gagal sebelum baris pekerjaan
dibuat. Label menjelaskan bahwa ini riwayat perangkat yang mungkin berasal dari
akun tujuan sebelumnya; tampilkan pesan lokal yang aman, bukan kode internal.

Sediakan ekspor/restore berkas lokal, serta Google Drive opsional. Nama berkas ekspor dapat diisi di dialog aplikasi yang menyesuaikan keyboard sebelum memilih lokasi Android; nama diteruskan sebagai isian awal tanpa mengubah arsip internal. Gunakan snapshot SQLite konsisten; jangan hanya menyalin `.db` aktif dan mengabaikan WAL. Pilih metode yang benar-benar tersedia pada plugin/runtime; bila perlu, hentikan penulisan sebentar melalui koordinator database dan buka kembali dengan aman.

Paket backup memuat database, logo, metadata versi skema/aplikasi, identitas toko, timestamp, dan checksum. Jangan memasukkan token Google, rahasia aplikasi, kode pemulihan plaintext, atau kunci perangkat. Jelaskan bahwa backup memuat data toko/pelanggan. Arsip wajib terenkripsi dan terautentikasi sesuai keputusan M5: recovery kuat yang portable, terpisah dari PIN empat digit dan key Keystore instalasi. Tidak ada fallback arsip plaintext; kehilangan recovery dapat membuat backup tidak dapat dipulihkan.

Saat kode recovery baru atau tersimpan ditampilkan melalui pengelolaan ber-PIN, sediakan tombol Salin ke papan klip pada aplikasi utama maupun paket uji. Salin kode lengkap sebagai 64 karakter heksadesimal tanpa spasi/tanda hubung; tolak kode tidak valid. Penyalinan merupakan tindakan eksplisit, tidak membaca clipboard, tidak membuat/menyimpan kode baru atau mengonfirmasi salinan secara otomatis. Beri feedback Indonesia/Inggris tanpa menampilkan nilai kode di pesan/log dan gunakan penanda clipboard sensitif Android. Pilihan penampilan teks input khusus fixture tidak berlaku pada fitur Salin ini.

Google Drive:

- Hubungkan akun dari Pengaturan dengan izin minimum sesuai kebutuhan. Default gunakan `appDataFolder` untuk backup aplikasi; jelaskan file tersebut dikelola dari aplikasi dan ekspor lokal tersedia untuk file yang ingin disimpan sendiri.
- Backup otomatis mempunyai switch terpisah, default mati. Sebelum aktivasi, jelaskan jenis data yang diunggah dan akun tujuan; pengguna memberikan persetujuan nyata. Mematikan atau memutus akun menghentikan pekerjaan berikutnya.
- Pemilik mengatur pukul target harian di zona waktu toko (bawaan 21.00), batas tunda (1–3 jam, bawaan 3), mode cadangan, consent Drive, dan status otomatis. Perubahan langsung memperbarui target yang tersimpan.
- Saat aktivitas layar aman sebelum deadline, Pemilik dan Kasir boleh memilih **Cadangkan sekarang** atau **Tunda 1 jam** untuk jadwal yang sudah disetujui Pemilik, tanpa PIN. Back atau menutup dialog menunda dengan konfirmasi status. Penundaan terakhir dibatasi deadline, yaitu target awal ditambah durasi maksimum. Setelah deadline, jalankan pada kesempatan aman berikutnya. Gudang tidak memperoleh aksi backup.
- Simpan jadwal, penundaan, keputusan eksekusi, dan hasil untuk UI serta WorkManager. Lewati jadwal yang sudah terpenuhi oleh unggahan terverifikasi ke tujuan Drive yang sama. Worker menghormati penundaan, consent, dan retry. Waktu Android bersifat best effort.
- Saat eksekusi, selesaikan checkout aktif dan pakai antrean akses database yang sama untuk snapshot, checkout dan mutasi LAN. Tunjukkan status snapshot serta penyelesaian backup dan status menunggu pada checkout. Checkout dapat berlanjut setelah lease sumber dilepas. Lihat [matriks B01–B10](M5101_FINAL_REPORT.md).
- Backup manual, status terakhir berhasil/gagal, retry dengan backoff, dan batas retensi yang terdokumentasi, default tujuh versi berhasil. Jangan menghapus versi baik sebelum backup baru terverifikasi.
- Gunakan nama/metadata unik untuk versi dan asal instalasi. Meskipun tidak mendukung sinkronisasi, jangan menimpa berkas backup dari instalasi lain secara diam-diam.
- Dokumentasikan konfigurasi Google Cloud/OAuth, signing certificate, scope, dan konfigurasi build yang diperlukan tanpa mengarang credential. Fitur yang belum dikonfigurasi memberikan penjelasan dan ekspor lokal tetap bekerja.

Restore:

- PIN, pemilihan versi, ringkasan backup, dan konfirmasi karena data aktif diganti.
- Validasi format, checksum, integritas database, foreign key, skema, dan kompatibilitas migration sebelum penggantian. Cegah path traversal saat membaca arsip.
- Buat backup keselamatan lokal sebelum restore. Hentikan transaksi sementara, lakukan penggantian yang aman, dan pulihkan data lama jika gagal.
- Restore penuh, bukan merge dua database. Jangan menyebut restore sebagai sinkronisasi.
- Draft transaksi aktif ditangani dengan konfirmasi yang jelas. Setelah restore, mode pengelolaan terkunci; jelaskan penerapan PIN/kode pemulihan dari backup.
- Acceptance dokumen legal per instalasi dan token Google tidak dianggap otomatis disetujui/dipulihkan dari perangkat lama. Koneksi Google di perangkat baru dilakukan lagi.

## 14. Notifikasi, performa, dan skema

- Gunakan `flutter_local_notifications` untuk stok rendah dan batch mendekati kedaluwarsa. Pemeriksaan kondisi dibuat terpisah dari penayangan notifikasi.
- Minta izin notifikasi saat pengguna mengaktifkannya. Jika ditolak, daftar peringatan dalam aplikasi tetap berfungsi.
- Hindari spam: notifikasi stok ketika memasuki keadaan rendah, rearm setelah stok pulih; untuk kedaluwarsa gunakan deduplikasi dan jadwal yang dapat diperbarui/dibatalkan setelah stok habis atau tanggal berubah. Jangan tampilkan nominal piutang/identitas pelanggan pada notifikasi layar kunci.
- Daftar besar menggunakan keyset/cursor pagination sesuai aturan berikut, lazy loading, urutan deterministik, dan index sesuai query. Jangan memuat seluruh katalog/riwayat ke Provider.
- Aktifkan foreign key, gunakan parameterized query dan migration versi. Uji upgrade data lama tanpa uninstall.
- Tabel konseptual: products, categories, suppliers, customers, sale_transactions, sale_transaction_items, stock_receipts, stock_receipt_items, stock_batches, sale_batch_allocations, payments, payment_allocations, stock_history, price_history, store_settings, audit_log, serta metadata draft/persetujuan yang diperlukan. Sesuaikan detail skema dengan alasan yang jelas; penamaan transaksi penjualan tetap mengikuti bagian 2. Jangan membuat saldo ganda tanpa aturan rekonsiliasi.
- Simpan snapshot transaksi dan referensi sumber untuk rekonsiliasi jumlah stok, nilai persediaan, penjualan/HPP, dan piutang.
- Error UI mengikuti bahasa Indonesia/Inggris yang dipilih, dengan langkah perbaikan. Log teknis tidak membocorkan PIN, token, nama/HP pelanggan, isi backup, atau data transaksi sensitif. Data contoh hanya untuk development/test, tidak disuntikkan ke database produksi.

### Keyset pagination untuk daftar besar

- Default halaman 50 baris. Ambil `pageSize + 1` untuk menentukan `hasMore`; jangan menjalankan COUNT seluruh tabel pada setiap load-more. Return items, next cursor, dan hasMore melalui kontrak repository yang jelas.
- Riwayat penjualan: urutkan `created_at DESC, id DESC`, dengan kedua nilai sebagai cursor; timestamp sama tetap mempunyai tie-breaker unik. `id` tidak boleh dianggap sebagai urutan waktu jika berbentuk UUID. Cursor berikutnya memilih tuple lebih kecil dari baris terakhir.
- Katalog alfabetis: urutkan nama yang sudah dinormalisasi lalu `id`, dengan collation yang sama pada ORDER BY, index, dan kondisi cursor. Nilai sort wajib mempunyai penanganan NULL yang eksplisit. Jangan menggunakan `id > lastId` jika urutannya berdasarkan nama atau waktu.
- Gunakan index komposit yang sesuai query nyata, misalnya `(created_at DESC, id DESC)` untuk riwayat serta `(is_deleted, normalized_name, id)` untuk katalog aktif. Nama kolom boleh mengikuti skema, tetapi semantik sort/cursor harus sama.
- SQL keyset dapat menggunakan pembandingan row-value bila SQLite target mendukungnya, atau predikat leksikografis yang ekuivalen dengan query plan yang diverifikasi.
- Reset cursor/hasil lama ketika query, filter, urutan, atau konteks periode berubah. Cegah load-more bersamaan dan page async usang masuk ke query baru. Jika data yang mengubah sort/filter diedit saat daftar dibuka, invalidasi sesi terkait dan refresh; jangan menjanjikan snapshot sempurna pada dataset mutable tanpa mekanisme snapshot.
- Untuk riwayat append-only, gunakan batas atas sesi jika diperlukan agar transaksi baru tidak menggeser hasil yang sedang ditelusuri; transaksi baru tersedia melalui refresh. Timestamp dan identitas transaksi asli tidak diedit bebas.
- Gunakan cache halaman yang terukur dan terbatas. Batas cache bukan batas jumlah data toko. Jangan mengumpulkan semua baris yang pernah ditelusuri ke satu Provider tanpa batas.
- Jangan memakai OFFSET besar pada katalog, riwayat, ledger, atau rincian laporan. OFFSET hanya boleh untuk daftar kecil yang benar-benar terbatas dengan alasan terdokumentasi. Navigasi langsung ke nomor halaman tidak diperlukan; gunakan scroll/load-more atau berikutnya/sebelumnya sesuai kemampuan cursor.

### Pencarian berperingkat dan ringkasan laporan

- Suggestion kasir dibatasi, default 20 hasil paling relevan per query, tanpa OFFSET. Ini berbeda dari pagination seluruh katalog. Pemindaian kode/barcode memakai exact indexed lookup.
- Jika menyediakan daftar hasil pencarian berperingkat yang panjang, tetapkan strategi paging khusus ranking. Jangan menerapkan cursor nama/ID secara buta pada ORDER BY skor FTS. Konteks query/ranking dan tie-breaker harus konsisten; jelaskan biaya ranking/sorting dan perilaku saat data berubah.
- Keyset mengurangi biaya melewati baris, tetapi tidak membuat semua filter, FTS, GROUP BY, atau SUM otomatis murah. Periksa jalur query masing-masing.
- Total penjualan/HPP/laba/pembayaran dihitung di SQL terhadap seluruh rentang/filter laporan, bukan menjumlahkan halaman rincian yang sedang dimuat. Gunakan batas waktu setengah terbuka `[start, end)` yang dikonversi dari zona waktu toko; hindari fungsi pembungkus timestamp yang membuat index tak terpakai tanpa alasan.
- Rincian laporan dapat menggunakan keyset. Laporan agregat yang diurutkan berdasarkan SUM/ranking mungkin membutuhkan agregasi lebih dahulu; jangan mengklaim index pada tanggal/ID menghilangkan seluruh biaya itu. Tambahkan cache/ringkasan materialisasi hanya bila profiling membuktikan kebutuhan dan invalidation/reconciliation jelas.
- Gunakan `EXPLAIN QUERY PLAN` untuk query penting dan dokumentasikan penggunaan index/sort yang benar. Jangan menganggap setiap tulisan SCAN selalu salah; perhatikan virtual table FTS, covering index, selektivitas, dan biaya nyata.
- Benchmark fixture di database pengujian terpisah, misalnya 10.000 produk dan 100.000 transaksi beserta detailnya. Ukur halaman awal/lanjutan/jauh, pencarian umum, dan ringkasan bulanan. Laporkan ukuran fixture, platform, mode build, query plan, serta latency aktual; jangan mengarang angka atau mengklaim O(1) untuk semua operasi. Jika lingkungan tidak memungkinkan pengukuran perangkat nyata, tandai batas hasilnya.

## 15. Persetujuan pengguna dan kebijakan privasi

Implementasikan `Persetujuan Pengguna` dan `Kebijakan Privasi` berbahasa Indonesia/Inggris mengikuti pilihan UI, dapat dibaca offline. Pisahkan isi dokumen dari widget, beri versi/tanggal efektif, dan sediakan identitas aplikasi/pengembang/kontak/URL sebagai konfigurasi yang harus saya lengkapi. Jangan mengarang identitas atau kontak.

Persetujuan pengguna menjelaskan penggunaan yang sah, batas mode satu perangkat dan satu host LAN berwenang dengan satu Gudang, ketiadaan database cloud, kebutuhan backup, kemungkinan ketidakcocokan printer, backup otomatis yang waktunya dapat tertunda, dan laporan laba kotor yang belum mencakup biaya operasional. Ukuran toko tidak dibatasi; pengguna menilai kesesuaian kemampuan aplikasi. Klausa tanggung jawab harus wajar dan tidak mengklaim dapat menghapus seluruh hak pengguna atau menjamin bebas kesalahan.

Kebijakan privasi mengikuti implementasi aktual: data toko, produk, supplier, pelanggan/HP, transaksi, piutang, pengaturan, data autentikasi Google yang benar-benar digunakan, tujuan pemrosesan, penyimpanan lokal, backup opsional ke akun Google pengguna, pencetakan, retensi, dan penghapusan. Nyatakan data apa yang dapat diakses pengembang dan layanan pihak ketiga secara tepat. Versi awal tidak menambahkan iklan, analytics, tracking, crash-upload otomatis, atau server pengembang yang mengirim data tanpa kebutuhan dan persetujuan.

- Penyiapan pertama menampilkan ringkasan dan tautan dokumen. Checkbox persetujuan syarat tidak dicentang otomatis; membaca kebijakan privasi bukan persetujuan umum untuk semua transfer data di masa depan. Simpan versi syarat yang diterima dan waktu secara lokal.
- Persetujuan Google Drive/backup otomatis terpisah dari persetujuan awal. Izin Android diminta sesuai fitur, bukan semuanya saat startup.
- Dokumen dapat dibuka lagi dari `Tentang/Persetujuan & Privasi`, termasuk melalui tautan pada dialog Kelola sebelum PIN. Pembaca dokumen tidak memperoleh akses pengelolaan.
- Perubahan material dokumen/aliran data mempunyai mekanisme pemberitahuan dan persetujuan ulang bila diperlukan; jangan meminta persetujuan setiap pembukaan.
- Jelaskan arsip master/retensi riwayat, pemutusan Google, penghapusan backup, dan penghapusan data lokal yang benar-benar tersedia. Reset data melalui PIN, konfirmasi yang jelas, dan kesempatan ekspor; tidak menghapus backup Drive diam-diam. Jika data pribadi dapat dianonimkan tanpa merusak riwayat keuangan, implementasikan tindakan terproteksi yang mencakup seluruh salinan lokal terkait, termasuk snapshot/arsip yang relevan; jelaskan salinan backup lama tetap perlu dikelola terpisah.
- Periksa Android Auto Backup/data extraction rules agar database, PIN, dan berkas toko tidak ikut terkirim lewat backup sistem yang bertentangan dengan penjelasan produk. Dokumentasikan batas kendali aplikasi dan aturan platform.
- Siapkan salinan kebijakan untuk halaman publik yang dapat dipasang pada URL aktif, bisa diakses tanpa login, bukan PDF, serta daftar hal yang perlu saya isi sebelum rilis. Jangan memublikasikan halaman atau aplikasi tanpa instruksi saya.
- Buat panduan Data safety berdasarkan aliran data dan SDK aktual, termasuk penggunaan Drive. Jangan otomatis menyatakan `tidak mengumpulkan data` hanya karena penyimpanan utama lokal.
- Periksa ketentuan Google Play/Google OAuth terkini dari sumber resmi sebelum menulis panduan rilis. Dokumen adalah draf yang perlu disesuaikan identitas dan penggunaan sebenarnya; jangan mengklaim kepatuhan hukum atau kelulusan review terjamin.

## 16. Pengujian dan hasil yang harus diserahkan

Utamakan pengujian bermakna untuk aturan data/keuangan, serta pemeriksaan UI dan integrasi. Minimal buktikan:

1. Scan barang sama tiga kali menghasilkan satu baris quantity tiga; barcode nol di depan tetap benar.
2. Simpan barang tanpa SKU/barcode berhasil dengan kode unik. Supplier kosong tidak menghalangi restock.
3. Pencarian contoh Le Minerale bekerja melalui normalisasi/alias/kategori yang relevan; hasil lama tidak menggantikan query terbaru.
4. Stok habis atau quantity melebihi stok ditolak; stok dan batch tidak menjadi negatif.
5. Dua operasi checkout pada database yang sama memperebutkan satu stok terakhir: hanya satu berhasil. Tidak ada klaim jaminan lintas perangkat.
6. Kegagalan salah satu tahap checkout membatalkan sale_transactions, detail, stok, history, serta pembayaran sekaligus.
7. Tap ganda/retry tidak membuat transaksi ganda. Recovery setelah commit sebelum UI selesai tidak menjual draft dua kali.
8. Contoh moving average/HPP/laba/piutang pada bagian 10 benar, termasuk pembulatan dan stok yang habis.
9. Harga/restock baru tidak mengubah snapshot transaksi lama; perubahan harga ketika draft aktif tidak diterapkan diam-diam.
10. Pembayaran sebagian, seluruh hutang, pelunasan bertahap, dan pelanggan bernama sama tercatat benar. Pelunasan tidak menambah penjualan/HPP/laba.
11. Dua batch bertanggal berbeda dialokasikan FEFO; batch habis tidak memunculkan peringatan; tanggal kosong dan batas hari ditangani konsisten.
12. Undo tidak menimpa perubahan lain. Reversal restock ditolak setelah ada dependensi; pembatalan keuangan tetap meninggalkan riwayat dan nilai persediaan yang benar.
13. Arsip produk/kategori/supplier tidak merusak riwayat. Rekonsiliasi stok, nilai, dan piutang cocok.
14. Gagal cetak tidak mengubah penjualan; cetak ulang tidak mengurangi stok. Uji hardware nyata ditandai terpisah jika perangkat belum tersedia.
15. Backup/restore benar-benar mengembalikan stok, HPP, penjualan, piutang, pengaturan, dan logo. Arsip rusak/versi tidak kompatibel ditolak tanpa kehilangan data aktif; restore gagal dapat dipulihkan.
16. Migration instalasi lama berhasil tanpa kehilangan data. Google/notifikasi/Bluetooth ditolak atau belum dikonfigurasi tidak membuat kasir crash.
17. Dokumen legal terbaca offline, consent tidak otomatis, dan backup tidak berjalan sebelum diaktifkan. PIN/mode terkunci dan pembatasan percobaan bekerja.
18. UI dapat dipakai pada HP kecil dan tablet, dengan keyboard/pembesaran teks, tanpa overflow atau tindakan utama tersembunyi. Loading, kosong, gagal, serta sukses mempunyai keadaan yang jelas.
19. Riwayat/katalog dengan timestamp/nama yang sama dipaginasi tanpa kehilangan/duplikasi pada dataset tetap; reset query/filter dan respons async usang ditangani. Mutasi selama sesi mengikuti aturan invalidation yang didokumentasikan.
20. Total laporan tetap mencakup seluruh periode walaupun rincian baru dimuat satu halaman. Query plan dan pengukuran halaman jauh mengikuti strategi keyset, bukan OFFSET yang disembunyikan.
21. Batas Provider sesuai bagian 2: state tidak diduplikasi, pencarian tidak memicu checkout/reload laporan, dan operasi bisnis atomik dapat diuji tanpa widget/Provider global.
22. Model, tabel, foreign key, migration, DTO, test, dan dokumentasi konsisten memakai SaleTransaction/sale_transactions serta SaleTransactionItem/sale_transaction_items. Migration data lama, jika ada, mempertahankan relasi dan riwayat.

Jalankan formatter, `flutter analyze`, dan test relevan. Build Android debug/release atau AAB jika lingkungan mendukung. Laporkan perintah, hasil aktual, dan pemeriksaan yang terhalang; jangan menulis `semua lulus` tanpa bukti.

Hasil akhir: proyek lengkap dengan dependency/build configuration yang diperlukan, migration, test, dokumentasi pemeliharaan, draf dokumen legal, panduan integrasi, serta panduan build dan persiapan Play Store. Jelaskan perubahan, lokasi kode utama, batas kemampuan, konfigurasi yang masih perlu saya isi, dan pengujian hardware/rilis yang tersisa. Berikan penilaian singkat aplikasi berdasarkan implementasi yang benar-benar selesai. Lanjutkan langkah rutin yang diperlukan untuk menyelesaikan tahap aktif tanpa meminta persetujuan ulang; cakupan akhir dokumen tidak mengubah batas tahap yang sedang diminta.

## 17. Alur kerja Codex dan pemeliharaan konteks proyek

- Simpan spesifikasi lengkap ini sebagai `docs/SPEC.md`. Jangan menyalin seluruhnya ke `AGENTS.md`: file itu berisi aturan kerja ringkas dan referensi dokumen, bukan seluruh backlog fitur.
- Pada awal kerja, baca aturan proyek, spesifikasi, serta `docs/PLAN.md` dan `docs/STATUS.md` jika tersedia. Baca ulang bagian relevan sebelum mengubah domain penting atau melanjutkan konteks/session; jangan mengandalkan ingatan chat saja.
- Tulis kode langsung dalam file proyek. Chat berisi ringkasan, bukti validasi, dan keputusan penting; jangan mencoba mengeluarkan seluruh proyek sebagai satu jawaban teks yang dapat terpotong.
- Buat rencana milestone berurutan dengan dependensi, ruang lingkup, kriteria selesai, dan perintah validasi. Satu tahap merupakan hasil yang dapat diperiksa, bukan sekadar kumpulan file bernama benar.
- Buat `docs/REQUIREMENTS.md` sebagai matriks keterlacakan: persyaratan ber-ID stabil, bagian sumber SPEC, milestone, lokasi implementasi, test/bukti, dan status. Status awal pending. Jangan menandai terpenuhi hanya karena judulnya disebut pada README; jangan menandai hardware terverifikasi tanpa pengujian nyata.
- `SPEC.md` menjadi acuan kebutuhan produk; `PLAN.md` adalah rencana yang bisa disesuaikan tanpa mengurangi kebutuhan; `STATUS.md` mencatat hasil aktual. Ketiganya mempunyai peran berbeda. Jika instruksi pengguna mengubah kebutuhan, perbarui keputusan dan dokumen terkait agar konsisten.
- Setelah checkpoint, jalankan pemeriksaan yang relevan, perbaiki kegagalan sebelum melanjutkan bagian yang bergantung padanya, dan perbarui status/requirement matrix. Jika alat atau hardware menghalangi pemeriksaan, catat blocked/unverified dan lanjutkan pekerjaan independen yang masih berada dalam tahap aktif.
- Jika harus berhenti karena batas sesi/tool/lingkungan, simpan file dalam keadaan yang jelas, catat apa yang selesai/belum, perintah terakhir, kegagalan, dan langkah berikutnya. Jangan mengganti kode yang belum dikerjakan dengan placeholder yang diklaim selesai.
- Tahap yang direkomendasikan: (1) fondasi/arsitektur/skema/pagination, (2) pengelolaan/PIN/persediaan/HPP, (3) kasir/checkout/piutang/recovery, (4) laporan/riwayat/koreksi/performa, (5) printer/notifikasi/backup/restore, (6) dokumen legal/penyiapan pertama/validasi rilis menyeluruh. Tahap selanjutnya menggunakan hasil sebelumnya dan menjalankan regresi yang relevan.
- Bila instruksi aktif meminta hanya tahap 1, kerjakan sampai kriterianya selesai dan laporkan untuk review. Menyelesaikan tahap yang diminta merupakan penyelesaian tugas saat itu; tidak perlu mengimplementasikan seluruh backlog atau meminta izin untuk setiap file.


## 18. Localization dan mata uang — perubahan kebutuhan setelah M2

Pekerjaan terpisah sebelum M3, diotorisasi pengguna 12 Oktober 2026. M1–M2 dan database dipertahankan; tidak memperluas tugas ini menjadi M3. Aturan berikut mengubah asumsi Indonesia/IDR saja pada spesifikasi awal; contoh perhitungan rupiah tetap contoh IDR.

1. Flutter resmi flutter_localizations/intl/gen-l10n, ARB app_id/app_en dan l10n.yaml. Semua teks UI yang tersedia termasuk validasi/dialog/snackbar/tooltip/accessibility/loading/error menggunakan key semantik, metadata, placeholder/ICU plural. Generated files tidak diedit manual; nama/data pribadi/footer pengguna tidak diterjemahkan.
2. Pilihan Bahasa Indonesia/English dengan ID/EN, tanpa PIN, berlaku langsung dan tersimpan. Pertama ikuti perangkat id/en, fallback en. Perubahan tidak melepas navigasi, input/draft atau management session. LocaleProvider hanya preferensi bahasa/currency read-only, SettingsProvider tetap form toko.
3. Currency_code string default IDR dan currency_scale metadata dari katalog aplikasi: IDR0 (kebijakan rupiah bulat), USD/MYR/EUR2. Dropdown nama/kode jelas dan terproteksi PIN. Bahasa UI, number locale id_ID/en_US, currency dan timezone terpisah; Inggris tidak memilih USD.
4. Currency berubah hanya tanpa nilai/fakta keuangan terkait, termasuk harga/valuation produk/arsip, receipt, sale, receivable/payment, draft berharga dan ledger/history. Tolak dengan penjelasan migration/konversi khusus; jangan relabel, konversi otomatis atau menghapus data. Bahasa selalu tetap boleh diganti.
5. Money(amountMinor,currencyCode,scale) integer; penjumlahan/pengurangan menolak mismatch, quantity×harga/total memeriksa overflow dengan batas nominal terdokumentasi. USD/MYR15.50 = 1550, IDR12000 = 12000. Biaya presisi 10^6 per minor terpisah dari currency_scale, tanpa double dalam bisnis. Header fakta snapshot menyimpan metadata immutable, detail mewarisi header; laporan/cetak ulang memakai metadata tersimpan.
6. Formatter terpusat intl.NumberFormat dengan locale/code/decimalDigits eksplisit, label kode/simbol tidak ambigu dan form tanpa simbol. Double hanya display boundary dengan batas presisi teruji; legacy 64-bit di luar boundary ditampilkan via digit integer dan simbol locale tanpa kehilangan nominal. Formatting tidak menjadi sumber bisnis/persistensi.
7. MoneyTextInputFormatter mengetik unit utama: 12000 → 12.000 id atau 12,000 en, USD15 → 15.00, USD15.50 en/15,50 id. Pertahankan kosong/trailing decimal/fraction sementara; normalisasi akhir blur/submit. Paste/grouping, backspace/Delete separator, insertion/selection/cursor, composing dan locale switch menjaga nilai tanpa controller-loop. Tolak negatif/desimal berlebih/invalid/overflow/clipboard ambigu. Quantity/PIN/barcode/HP tidak memakai formatter uang.
8. Parser digit/string/integer eksak memvalidasi pemisah/grouping locale dan scale. Kosong bukan nol; repository menerima Money/integer tervalidasi, bukan teks. Saat bahasa berubah, format ulang kanonik memakai codec lama sebelum codec baru; composing ditunda sampai selesai, input sementara dijaga.
9. Migration berversi/atomik dengan integrity/FK, pertahankan driver/enkripsi aktual. M2 aktual sqflite biasa dan integer rupiah/micro-rupiah; backfill IDR0 tanpa x100. Metadata ikut kontrak backup/restore; arsip lama dimigrasi di staging, schema lebih baru/invalid ditolak tanpa mengganti DB aktif. Lihat LOCALIZATION-MONEY dan BACKUP-CONTRACT.
10. Uji persistensi/fallback, round-trip semua locale/currency termasuk 0.01/15/15.50/12000/batas besar, mismatch/overflow, clipboard/cursor/selection/delete/composing, live form locale, larangan currency semua fakta, migration M2 tanpa perubahan stok/HPP/nilai, rollback, teks Inggris panjang dan regresi M1–M2. Jalankan gen-l10n/format/analyze/tests/build relevan; tandai hardware/rilis yang belum diuji. M3–M6 wajib meneruskan Money/localization pada layar/draft/fakta/struk/laporan/notifikasi/legal nanti.


## 19. M3.1 — harga grosir dan input kemasan (13 Oktober 2026)

Perubahan kebutuhan diotorisasi pengguna setelah M3 selesai. M1–M3 dipertahankan; milestone ini tidak mencakup M4. Isi lampiran pengguna berikut merupakan kebutuhan aktif; unit dasar saat ini pcs. Harga grosir pilihan manual, bukan harga kemasan. Backup/restore operasional dan pembatalan penjualan tetap M5/M4 yang belum tersedia; M3.1 memperbarui kontrak dan pelestarian snapshotnya tanpa mengklaim fitur tersebut selesai. Driver saat ini sqflite biasa, tanpa SQLCipher. HP sedang dipakai pribadi: tunggu kesiapan pengguna sebelum pengujian perangkat.

### 1. Harga grosir opsional

Tambahkan harga grosir nullable pada produk, mengikuti representasi Money, currency_code, dan scale yang sudah digunakan. NULL berarti tidak tersedia. Harga yang diisi harus positif.

Di Gudang, tampilkan bagian “Harga grosir — opsional”. Perubahan memerlukan akses pengelolaan dan tercatat pada price_history dengan jenis harga yang jelas.

Berikan peringatan jika harga grosir melebihi harga eceran atau berada di bawah HPP. Jangan mengubah harga otomatis.

### 2. Checkbox Grosir pada kasir

Checkbox “Grosir” hanya muncul pada baris produk yang memiliki harga grosir. Default tidak dicentang dan menggunakan harga eceran.

Ketika dicentang, gunakan harga grosir per satuan dasar barang dan hitung ulang total baris, total transaksi, serta sisa piutang. Ketika dilepas, kembali ke harga eceran.

Checkbox berlaku untuk seluruh quantity pada baris tersebut. Pertahankan satu baris per produk: scan ulang menambah quantity dan mempertahankan mode harga terpilih.

Fitur grosir menggunakan pilihan manual, tanpa minimum quantity atau harga bertingkat pada tahap ini. Harga grosir bukan harga per dus.

### 3. Konfigurasi dus/box opsional

Produk boleh mempunyai konfigurasi kemasan berisi:
- Label dus/box.
- Jumlah satuan dasar per dus/box, berupa integer positif.

Konfigurasi boleh kosong. Produk yang tidak memakai kemasan tetap menggunakan alur input satuan dasar seperti sebelumnya.

Pertahankan satu satuan dasar persediaan per produk, default pcs atau satuan dasar yang sudah digunakan proyek. Jangan membuat produk atau saldo stok terpisah untuk dus dan pcs dari barang yang sama.

Mengubah isi dus pada konfigurasi produk tidak mengubah stok, harga, HPP, atau riwayat yang sudah tersimpan.

### 4. Input stok awal dan restock

Sediakan pilihan unit input: satuan dasar atau dus/box.

Jika memilih satuan dasar, tampilkan input jumlah seperti sebelumnya.

Jika memilih dus/box, tampilkan:
- Jumlah dus/box.
- Jumlah pcs/satuan dasar per dus/box.
- Preview jumlah satuan dasar hasil konversi, hanya baca.

Contoh: 5 dus × 40 pcs menghasilkan 200 pcs.

Isi per dus mengambil default dari konfigurasi produk jika tersedia, tetapi boleh dikoreksi untuk penerimaan tersebut. Koreksi penerimaan tidak otomatis mengubah konfigurasi produk.

Quantity dan isi kemasan menggunakan input digit-only serta validasi integer. Tolak input negatif, pecahan, notasi ilmiah, dan overflow; jangan membersihkan input tidak valid menjadi angka lain secara diam-diam.

Restock memerlukan jumlah positif. Stok awal nol tetap mengikuti aturan pembuatan produk yang sudah ada.

### 5. Harga beli mengikuti unit input

Label harga beli harus jelas:
- Input pcs: “Harga beli per pcs”.
- Input dus/box: “Harga beli per dus/box”.

Untuk penerimaan dus:
quantityBase = jumlahDus × isiPerDus
totalPurchaseCost = jumlahDus × hargaBeliPerDus

Contoh: 5 dus, isi 40 pcs, harga beli Rp120.000 per dus menghasilkan 200 pcs dan total biaya Rp600.000.

Gunakan total biaya tersebut untuk memperbarui nilai persediaan dan moving weighted average. Jangan mengalikan harga per dus dengan jumlah pcs.

Biaya per pcs dapat mempunyai pecahan meskipun mata uang memakai nominal bulat. Pertahankan presisi internal HPP dan aturan residu yang sudah ada; jangan membulatkan biaya per pcs terlalu awal.

### 6. Snapshot penerimaan dan riwayat

Simpan quantity satuan dasar sebagai angka yang digunakan perhitungan stok.

Pada detail penerimaan, simpan juga:
- Jumlah yang dimasukkan pengguna.
- Unit input.
- Isi kemasan saat penerimaan.
- Harga beli beserta unit acuannya.
- Total nilai penerimaan.
- Metadata mata uang/skala yang sesuai.

Gunakan snapshot isi kemasan. Jangan menghitung ulang penerimaan lama dari konfigurasi produk terbaru.

stock_history mencatat perubahan jumlah dalam satuan dasar dan merujuk penerimaan sumber. Penyimpanan penerimaan, batch, stok, valuasi, serta history tetap atomik.

### 7. Stok opname dan tampilan stok

Jika input dus digunakan pada stok opname, konversikan jumlah fisik ke satuan dasar sebelum menghitung selisih. Jumlah fisik nol diperbolehkan; isi kemasan tetap harus positif.

Stok opname tetap memakai aturan penyesuaian valuasi yang ada, bukan diperlakukan sebagai pembelian baru.

Tampilkan stok satuan dasar secara jelas. Jika menambahkan tampilan ekuivalen dus dan sisa pcs, beri label “setara”; hasil pembagian tersebut bukan bukti jumlah dus tertutup secara fisik.

Penjualan pada tahap ini tetap menggunakan quantity satuan dasar. Konversi input gudang tidak otomatis menambahkan penjualan per dus, barcode dus, atau konversi harga jual kemasan.

### 8. Draft, checkout, dan laporan

Simpan pricing_mode grosir/eceran dalam draft. Validasi ulang harga saat draft dibuka dan checkout.

Jika harga berubah atau harga grosir tidak lagi tersedia, tampilkan penjelasan dan minta koreksi. Jangan mengganti mode/harga secara diam-diam.

SaleTransactionItem menyimpan pricing_mode dan snapshot harga satuan yang digunakan. HPP tetap mengikuti biaya persediaan, bukan harga eceran/grosir.

Integrasikan dengan checkout atomik, idempotensi, pembatalan, dan recovery yang sudah tersedia. Perubahan keranjang dinonaktifkan saat checkout disimpan.

Detail transaksi dan struk dapat memberi penanda “Grosir”. Cetak ulang menggunakan snapshot transaksi lama.

### 9. Migration dan kompatibilitas

Buat migration berversi tanpa menghapus atau membuat ulang database. Pertahankan enkripsi yang sudah digunakan.

Default data lama:
- Harga grosir NULL.
- Konfigurasi dus/box kosong.
- Mode transaksi/draft lama retail.
- Quantity stok tetap mengikuti satuan dasar sebelumnya.

Untuk penerimaan lama, isi metadata konversi hanya berdasarkan informasi yang benar-benar tersedia. Jangan mengarang bahwa penerimaan lama menggunakan dus.

Perbarui backup/restore agar konfigurasi serta snapshot baru ikut tersimpan. Undo/reversal restock tetap mengikuti batas dependensi stok/valuasi yang sudah ditetapkan.

### 10. Localization, arsitektur, dan pengujian

Tambahkan seluruh label, bantuan, dan validasi ke ARB Indonesia/Inggris. Jelaskan satuan harga dan preview konversi dengan bahasa pengguna.

Gunakan helper/value object konversi yang dapat diuji dan service persediaan yang ada. Jangan menambahkan Provider global atau menaruh operasi persistensi dalam widget.

Uji minimal:
- Produk tanpa grosir/kemasan tetap bekerja.
- Toggle grosir, scan ulang, perubahan quantity, dan persistensi draft.
- Harga grosir berubah/dihapus ketika draft aktif.
- 5 dus × 40 menghasilkan tepat 200 satuan dasar.
- Harga beli per dus menghasilkan total biaya/HPP yang benar.
- USD/MYR dan biaya per satuan dasar yang mempunyai pecahan.
- Isi dus berubah tanpa mengubah stok atau penerimaan lama.
- Input tidak valid, nol sesuai konteks, dan overflow.
- Penjualan, stok opname, undo/reversal, serta rekonsiliasi setelah penerimaan dus.
- Migration dan backup/restore mempertahankan seluruh nilai lama.

Perbarui SPEC, PLAN, STATUS, REQUIREMENTS, dan dokumentasi pemeliharaan. Jalankan formatter, analyze, test relevan, serta regresi M1–M3 yang terdampak. Laporkan hasil aktual dan berhenti setelah M3.1; jangan otomatis melanjutkan M4.

### Catatan eksekusi/retensi data M3.1

Insiden native runner default-uninstall dicatat di INCIDENT-M31-ANDROID-TEST. Test wajib package fixture terpisah, explicit KASIR_INTEGRATION_TEST=true, --no-uninstall, aapt identity sebelum install dan fail-closed Gradle guard. Fixture DB pada package yang sama tidak melindungi data pengguna. Database operasional lama tidak ditemukan dan user tidak mempunyai backup; preservation tidak dipenuhi oleh workflow awal, tidak ada recovery yang diklaim. Ordinary APK dipasang tanpa launch/initialization baru. Kebutuhan produk/pelestarian data tetap berlaku; catatan insiden tidak mengurangi persyaratan.


### Klarifikasi data pengembangan setelah pemeriksaan M3.1

Pengguna mengonfirmasi data yang dimasukkan dummy, mengizinkan reset DB/create baru untuk pengujian ulang, dan belum akan memasukkan data penting hingga M6 selesai. Perlindungan/pelestarian data tetap kebutuhan akhir. Reset kali ini bukan restore; kontrol isolasi package/no-uninstall dan batas bukti tetap wajib. Referensi pembelajaran LESSONS-LEARNED.

Checkpoint tindak lanjut 13 Oktober 2026:128Windows/84native exit0 melalui workflow terpisah, startup/reopen DB baru V6/integrity/FK dan hash retention baseline dummy terbukti. Tidak ada file DB lama yang tersisa pada reset; bukan recovery. Build release dan isolated empty-cashier startup smoke lulus memakai development signing. OEM/TalkBack/full release/performance/actual restore masih unverified, M4–M6 belum diimplementasikan. Bukti VALIDATION-M31-RECHECK/STATUS/REQUIREMENTS; kebutuhan akhir tetap berlaku tanpa dikurangi oleh hasil pengujian ini.


## 20. Kebijakan implementasi M4 (14 Oktober 2026)

M4 diotorisasi pengguna. Koreksi dicatat pada waktu pembalikan, dengan nilai negatif pada periode pembalikan; periode transaksi asli tidak ditulis ulang. Saldo piutang dan persediaan pada layar adalah snapshot saat ini, terpisah dari angka penjualan/pembayaran periode; persediaan seluruh toko tidak dipersempit filter pelanggan.

Pembatalan penjualan penuh memerlukan attestation barang kembali dan penanganan pengembalian dana di toko, PIN serta alasan. Tolak pelunasan lanjutan yang masih aktif; pengguna dapat membalik pembayaran tersebut dahulu jika memang keliru, lalu membatalkan penjualan. Pembalikan pembayaran mandiri membuka kembali piutang pelanggan tanpa mengubah sale/HPP/stok. Receipt tanpa pelanggan tidak boleh dibalik mandiri karena saldo baru tidak mempunyai pemilik; pembayaran checkout anonim dibalik dalam pembatalan penjualan penuh. Asal receipt lama yang tidak dapat dibuktikan ditandai unknown; fakta/snapshot lama tidak direkayasa. Kondisi fakta tidak konsisten ditolak/ditampilkan rekonsiliasi, tidak diperbaiki diam-diam.

Stream commit database hanya menginvalidasi reader/cursor route-scoped; tidak menjadi Provider global atau menggabungkan state fitur. Ringkasan seluruh rentang SQL, rincian keyset50+1/cache3pages, nilai negatif/profit memakai presisi integer/BigInt. SQL integer overflow dilaporkan, tidak dialihkan ke floating point. Benchmark memakai DB fixture terpisah; ukuran/platform/mode/plan/latency aktual dilaporkan. Google Cloud/printer yang disiapkan pengguna tetap tahap M5. M5-M6 tidak diimplementasikan pada M4.


## 21. Keputusan M5 — 16 Oktober 2026

Permintaan terbaru lengkap disimpan pada [M5_REQUEST_20261016.md](M5_REQUEST_20261016.md); keputusan tersebut mengatasi konflik dengan asumsi awal. Database operasional wajib SQLCipher, key acak instalasi terpisah PIN dan dilindungi Keystore. Backup portable wajib terenkripsi dan terautentikasi, recovery kuat terpisah PIN, snapshot konsisten dan safety backup/restore recovery wajib. Drive tetap opsional appDataFolder, bukan sinkronisasi. Printer utama Iware MP-581RL/RPP02N ESC/POS, generic58/80 sesuai capability, pengiriman setelah commit dan status ambigu tidak diulang otomatis. Notifikasi memakai flutter_local_notifications; scheduler best effort/inexact. ApplicationId/nama/signing/aturan bisnis tidak diganti. M6 tidak dimulai.


### Penyesuaian fixture M5 —17 Oktober2026

Atas permintaan pengguna, kolom input recovery backup pada paket uji terisolasi dapat menampilkan teks biasa untuk memeriksa input. Perilaku ini wajib dibatasi compile-time KASIR_INTEGRATION_TEST=true yang identitas APK-nya diverifikasi; paket operasional tetap menyamarkan input. PIN gate dan larangan logging/penangkapan recovery tetap berlaku, tidak menambah autofill rahasia atau mengubah recovery tersimpan.
