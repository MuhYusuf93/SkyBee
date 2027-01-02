# Penerimaan M5.7.4 · Pendataan dan Penanganan Kedaluwarsa

**Status OPEN.** Baseline produksi `0.5.17+98 / V95` pada `6c9647e`.
Kandidat `0.5.17+99 / V96` dikembangkan dari `origin/main` di worktree
terpisah karena checkout awal tertinggal 54 commit dan memiliki perubahan
lokal. Rilis sebelumnya tetap menjadi acuan histori dan benchmark M5.8.4.

## Cakupan dan keputusan

- `expiry_visible` tetap sumber visibilitas. Daftar batch, filter Gudang,
  ringkasan rutin dan input tanggal memakai kebijakan ini. Toko lama tetap
  memakai nilai aktualnya. Tanggal, histori, saldo dan kontrak FEFO berlanjut.
- Fitur katalog menampilkan kontrol utama untuk Pemilik. Jendela 3/5/7/14/30
  hari dan reminder disimpan pada `m5_store` dengan default jendela lima
  hari. Preferensi lama di luar pilihan tetap dapat dipertahankan. Sakelar
  notifikasi umum tetap berada pada pengaturan perangkat.
- Penanganan Kedaluwarsa berada pada menu Lainnya di Gudang lokal. Kursor
  mentautkan tanggal, identitas dan cakupan. Tombol pilih semua hanya memilih
  batch yang dapat dikeluarkan pada halaman aktif. Jumlah yang sudah
  dicadangkan untuk retur tidak termasuk kuantitas yang bisa dikeluarkan.
- Pengeluaran memakai satu konfirmasi fisik, satu identitas operasi, satu
  transaksi dan kunci idempoten. Histori per batch dan penyebab stock cause
  dibukukan melalui jalur waste yang sama dengan aksi individual. Kegagalan
  atau perubahan saldo/revisi/reservasi memerlukan pemuatan ulang.
- Saldo mengikuti moving weighted average dan presisi yang sudah berlaku,
  termasuk sisa pembulatan pada penghabisan pool. Gudang lokal dapat
  meninjau dan memutasi stok sesuai capability. Nilai hanya ditampilkan
  pada jalur baru untuk Pemilik. Klien LAN tetap memakai penerimaan host,
  dan tidak memperoleh endpoint daftar, histori atau mutasi kolektif.
- Retur supplier mengikuti rute dan validasi yang berlaku. Pengeluaran
  persediaan tidak menerbitkan pembayaran, kredit supplier atau refund.
  Koreksi yang tersedia mengikuti layanan dan hak akses yang berlaku.
- M5.18 mendokumentasikan penggunaan kembali prinsip tanggal kalender,
  kelayakan, FEFO dan pratinjau transaksi. Implementasi bahan baku, resep,
  produksi, onboarding dan Mode Kasir berada di luar pekerjaan ini.

## Rekonsiliasi persediaan

Fixture host menguji 20 pcs dengan nilai Rp160.000, terdiri dari 5 expired
dan 15 layak jual. Setelah pengeluaran 5 pcs, fisik dan layak jual masing-masing
15 pcs, expired nol, dan nilai Rp120.000. Pengurangan Rp40.000 berasal dari
pool bernilai Rp8.000 per unit. Satu pengeluaran kolektif menulis tiga baris
waste pada dua SKU. Rp3.600 per pcs pada SKU campuran dihitung dari
2 × Rp1.000, 3 × Rp3.000, dan 5 × Rp5.000, bukan dari harga beli batch
yang dikeluarkan. Penerimaan berikutnya membatalkan pratinjau lama.
Skenario modal belum diketahui dan biaya nol terkonfirmasi memeriksa
nilai `NULL` dan nilai nol sebagai fakta yang berbeda.

Kaki jurnal pada sumber `stock_history` memakai persediaan dan penyesuaian
stok menurut kontrak Keuangan Usaha. Bukti saldo, delta, hubungan operasi,
audit sumber, dan pemeriksaan integritas diperiksa sebelum penutupan.
Penerimaan ulang arsip V96 memvalidasi korelasi header, audit dan seluruh
baris yang ditautkan.

## Matriks EXP

| ID | Pemeriksaan | Status sebelum finalisasi |
| --- | --- | --- |
| EXP-01 | Bawaan empat preset, pengaturan Pemilik, konfigurasi berjalan | Bawaan dan perubahan host diuji. Bukti onboarding M5.8.2 dipakai untuk alur yang tidak berubah. |
| EXP-02 | Pergantian ON/OFF, tampilan dan peran | Uji kebijakan dan regresi host. Bukti UI/perangkat dicatat terpisah. |
| EXP-03 | Batch lama, tanpa tanggal, sisa nol, referensi dan draft | Uji host mengonfirmasi pelestarian tanggal, FIFO/FEFO yang relevan, blok posting draft dan waste individual lama. |
| EXP-04 | Batas hari kalender toko | Fixture berpindah ke tengah malam Jakarta tanpa mengubah hari UTC. Uji historis zona/DST dipakai untuk kalender bersama. |
| EXP-05 | Daftar, keyset, agregat dan nilai | Uji 5.000 SKU dan 15.000 batch host membuktikan 10.000 batch expired, ringkasan seluruh scope dan 60 ID berbeda pada dua halaman. |
| EXP-06 | Waste individual dan kolektif, input invalid | Uji host mencakup sebagian/seluruh batch, beberapa batch per SKU, alasan kosong, duplikasi dan konfirmasi fisik. |
| EXP-07 | Rollback, perubahan harga pool, replay | Uji kegagalan pada batch terakhir mengembalikan seluruh saldo. Retry dengan payload sama memakai ID awal. Payload berbeda ditolak. |
| EXP-08 | Modal rata-rata, tidak diketahui, biaya nol dan ledger | Uji host menghitung stok dan nilai dengan oracle numerik. Penerimaan Backup Aman menguji kontrak audit keuangan. |
| EXP-09 | Pencarian, pemindaian, FEFO, pembalikan dan retur | Regresi layanan yang terdampak dijalankan. Bukti beban fisik sebanding perlu verifikasi terpisah. |
| EXP-10 | Penerimaan, opname, waste generik serta jalur supplier | Regresi host penerimaan, supplier/LAN, dan opname. Stok reservasi tetap mengikuti guard layanan dan basis data. |
| EXP-11 | Jendela peringatan dan deduplikasi | Uji host memakai sink sintetis. Notifikasi sistem Android yang benar-benar muncul merupakan bukti terpisah. |
| EXP-12 | Pemilik, Gudang, Kasir, LAN dan biaya | Uji role dan panggilan service langsung. Jalur LAN berupa perluasan informasi izin penerimaan dengan validasi host. |
| EXP-13 | V95→V96 dan Backup Aman/Restore Aman | Jalur pemulihan memakai fixture SQLCipher dan pemeriksaan integritas. Bukti perangkat dicatat per percobaan. |
| EXP-14 | UI/UX dan tiga perangkat | Gerbang pada bagian berikut. |
| EXP-15 | Beban besar, regresi dan batas operasi | Sampel host pada fixture 5.000 SKU/15.000 batch. Tidak ada ambang tambahan. |
| EXP-16 | Integrasi dokumenter M5.18 dan batas milestone | Rencana dan spesifikasi mencatat pemisahan lot dan kebijakan. M5.18 belum dimulai. |

## Kepatuhan UI/UX

Rute menggunakan tema SkyBee dan warna semantik bahaya/peringatan terpisah
dari palet. Daftar berisi tiga pilihan tab, pencarian nama/kode/barcode,
status kosong dan retry. Layar tinjauan menampilkan satuan dasar, jumlah
tersedia dan nilai sesuai akses. Konfirmasi fisik berawal mati, tombol
dinonaktifkan ketika belum sah, kembali tidak melakukan mutasi, dan
keberhasilan memakai snackbar.

Matriks otomatis mencakup Emerald, Ocean Blue, Royal Indigo, Golden Honey,
dan Plum, mode terang/gelap, ID/EN, skala teks 1,25, lebar 320 px, semantik
label serta target sentuh. TalkBack fisik **DEFERRED** atas keputusan
Pemilik yang berlaku. Bukti tampilan fisik diambil dari permukaan aplikasi
fixture tanpa mengambil isi layar pribadi.

## Perangkat, keamanan dan rollout

- **DV8910 / AX810 / DV8947-KIX, Android 11** — Wi-Fi Tenda
  `192.168.0.113:5555` terkonfirmasi. Fingerprint firmware cocok,
  `eth0` tanpa carrier, rute shell memakai `wlan0`, dan MAC tetangga host
  cocok. Tidak ada tindakan force-stop CCTV atau perubahan perangkat.
- **Realme C11** — serial terkonfirmasi, pengujian memakai paket integrasi.
- **Poco F6** — percobaan awal menemukan proses mandiri aktif dan satu
  fingerprint basis data mandiri berubah selama pengukuran. APK/UID kedua
  paket terlindung tetap sama. Laporan tidak menyimpulkan penyebab perubahan
  basis data. Pemilik mengonfirmasi aplikasi sudah ditutup. Pada percobaan
  berikutnya kedua paket terlindung tidak aktif dan seluruh fingerprint
  yang diukur cocok. Pengujian memakai paket integrasi.

Percobaan pertama pada ketiga perangkat mencapai validasi Restore Aman.
Validator menolak karena audit per produk untuk posting kolektif belum ada.
Kandidat berikut menambahkan audit posting per produk dan pemeriksaan
integritas korelasi header. Percobaan kedua pada Poco mencapai UI setelah
Restore Aman, lalu harness berhenti karena pencari menu mencocokkan dua
widget. Hasil per perangkat pada sumber terakhir dicatat setelah uji ulang.

Tidak ada pemasangan `com.example.kasir_app.skybee` selama OPEN. Uji printer
fisik, Google Drive, biometrik dan Restore Sederhana tidak diperlukan untuk
perubahan ini. Bukti performa M5.8.4 dan empat pengecualian Pemilik tetap
berlaku untuk baseline. Tidak dilakukan pengejaran ulang ambang historis.
