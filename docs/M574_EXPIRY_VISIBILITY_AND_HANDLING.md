# Penerimaan M5.7.4 · Pendataan dan Penanganan Kedaluwarsa

**Status CLOSED.** Seluruh gerbang fungsional dan kinerja lulus pada tiga
perangkat. Rilis mandiri +99 terpasang in-place pada Poco F6 sesudah
penutupan. Baseline produksi `0.5.17+98 / V95` pada `6c9647e`.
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

| ID | Pemeriksaan | Bukti |
| --- | --- | --- |
| EXP-01 | Bawaan empat preset, pengaturan Pemilik, konfigurasi berjalan | Bawaan dan perubahan host diuji. Bukti onboarding M5.8.2 dipakai untuk alur yang tidak berubah. |
| EXP-02 | Pergantian ON/OFF, tampilan dan peran | Uji kebijakan dan regresi host. Bukti UI/perangkat dicatat terpisah. |
| EXP-03 | Batch lama, tanpa tanggal, sisa nol, referensi dan draft | Uji host mengonfirmasi pelestarian tanggal, FIFO/FEFO yang relevan, blok posting draft dan waste individual lama. |
| EXP-04 | Batas hari kalender toko | Fixture berpindah ke tengah malam Jakarta tanpa mengubah hari UTC. Uji historis zona/DST dipakai untuk kalender bersama. |
| EXP-05 | Daftar, keyset, agregat dan nilai | Uji 5.000 SKU dan 15.000 batch host membuktikan 10.000 batch expired, ringkasan seluruh scope dan 60 ID berbeda pada dua halaman. |
| EXP-06 | Waste individual dan kolektif, input invalid | Uji host mencakup sebagian/seluruh batch, beberapa batch per SKU, alasan kosong, duplikasi dan konfirmasi fisik. |
| EXP-07 | Rollback, perubahan harga pool, replay | Uji kegagalan pada batch terakhir mengembalikan seluruh saldo. Retry dengan payload sama memakai ID awal. Payload berbeda ditolak. |
| EXP-08 | Modal rata-rata, tidak diketahui, biaya nol dan ledger | Uji host menghitung stok dan nilai dengan oracle numerik. Penerimaan Backup Aman menguji kontrak audit keuangan. |
| EXP-09 | Pencarian, pemindaian, FEFO, pembalikan dan retur | Regresi fungsi dan pembanding profile 500 SKU pada ketiga perangkat. Scan dan commit layanan di bawah kenaikan 10% setelah koreksi jalur FIFO. |
| EXP-10 | Penerimaan, opname, waste generik serta jalur supplier | Regresi host penerimaan, supplier/LAN, dan opname. Stok reservasi tetap mengikuti guard layanan dan basis data. |
| EXP-11 | Jendela peringatan dan deduplikasi | Uji sink sintetis memeriksa lima pilihan, izin dicabut/diberikan lagi, pemuatan ulang layanan, pergantian tanggal dan pembatalan terarah. Runtime mengikuti tengah malam toko dan jalur notifikasi Android yang sudah dipakai. |
| EXP-12 | Pemilik, Gudang, Kasir, LAN dan biaya | Uji role dan panggilan service langsung. Jalur LAN berupa perluasan informasi izin penerimaan dengan validasi host. |
| EXP-13 | V95→V96 dan Backup Aman/Restore Aman | Jalur pemulihan memakai fixture SQLCipher dan pemeriksaan integritas. Bukti perangkat dicatat per percobaan. |
| EXP-14 | UI/UX dan tiga perangkat | Gerbang pada bagian berikut. |
| EXP-15 | Beban besar, regresi dan batas operasi | Sampel host pada fixture 5.000 SKU/15.000 batch. Tidak ada ambang tambahan. |
| EXP-16 | Integrasi dokumenter M5.18 dan batas milestone | Rencana dan spesifikasi mencatat pemisahan lot dan kebijakan. M5.18 belum dimulai. |

## Pemeriksaan host dan Web

- `flutter analyze --no-pub` bersih pada sumber aplikasi. Audit lokalisasi
  memeriksa 4.066 pesan dwibahasa. Format dan `git diff --check` bersih.
- Fixture host M5.7.4 dan uji widget menyelesaikan enam skenario. Uji
  reservasi terpisah menyelesaikan skenario ketujuh dengan jurnal aktif.
  Reservasi 3 dari 5 pcs membatalkan pratinjau lama. Pengeluaran 2 pcs
  mencatat satu entri stok dengan kaki persediaan −Rp16.000 dan penyesuaian
  +Rp16.000. Tidak ada transaksi penjualan, retur supplier atau mutasi kas.
- Regresi host pada kandidat akhir menghasilkan 108 kelulusan dan satu
  kegagalan di harness pemilih tanggal penerimaan. Harness disesuaikan
  untuk menunggu pembacaan kalender toko. Keempat skenario suite widget
  penerimaan lulus saat diulang, termasuk kasus sebelumnya. Koreksi
  fixture FEFO membaca baris batch habis dari basis data untuk membuktikan
  sisa nol, karena daftar batch aktif memuat sisa positif.
- APK operasional release +99 lulus pemeriksaan paket, ABI ARM32/ARM64,
  alignment 16 KiB dan ikon notifikasi. Build Web dan smoke Chromium/IndexedDB
  V96 lulus untuk pencarian pengaturan, visibilitas,
  pemindaian kode, pengeluaran dan validasi ledger. Build Web memberi
  peringatan aset Cupertino; fixture dan hasil build tetap selesai.
- Sampel ringkasan dan halaman pertama Windows pada 5.000 SKU/15.000 batch
  adalah 126,553–160,900 ms pada uji ulang. Indeks batch bertanggal
  dipakai. Uji terpisah pada 500 SKU menggunakan fixture profile M5.8.4
  dan membandingkan p95 terhadap sampel P8 +98. Batas penerimaan lama
  khusus kampanye M5.8.4 tidak dibuka ulang.

[Katalog lokal T1 dan SHA-256](evidence/m574/builds.json). Build release
  berikutnya menimpa slot keluaran APK operasional diagnostik pertama.
  Hash awal tercatat, salinan exact-binary belum ditemukan. APK operasional
  akhir memiliki jalur khusus dan telah diverifikasi.

## Kinerja pada beban 500 SKU

Satu putaran koreksi ringan mempertahankan FIFO untuk SKU tanpa lot
bertanggal. SKU dengan lot bertanggal tetap melalui FEFO dan pertahanan
kelayakan walau pendataan dimatikan. Putaran pertama Realme mencatat commit
397,772 ms (+13,14%). Putaran berikutnya memenuhi target 10% pada ketiga
perangkat tanpa toleransi tambahan. Setiap kondisi memakai 30 sampel.

| Perangkat | Scan p95 baseline → kandidat | Commit layanan p95 baseline → kandidat |
| --- | ---: | ---: |
| Poco F6 | 150,354 → 154,155 ms (+2,53%) | 167,842 → 180,298 ms (+7,42%) |
| Realme C11 | 360,847 → 362,440 ms (+0,44%) | 351,586 → 370,062 ms (+5,26%) |
| DV8910 | 273,755 → 289,420 ms (+5,72%) | 306,696 → 309,187 ms (+0,81%) |

Quick Gudang, Quick Kasir dan Deep Kasir memenuhi batas profil 500 SKU
untuk lima bentuk kueri yang diukur pada tiap perangkat. [Pembanding
awal](evidence/m574/benchmark-500.json) · [pembanding akhir, penggunaan
memori dan frame](evidence/m574/benchmark-final.json). Sampel mentah putaran
akhir [Poco](evidence/m574/poco-profile-final.json),
[Realme](evidence/m574/realme-profile-final.json) dan
[DV8910](evidence/m574/dv-profile-final.json).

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
Pemilik yang berlaku. Tangkapan layar daftar, tinjauan dan konfirmasi diambil
dari permukaan fixture. PNG berada di `build/m574-evidence/android-final-ui`.
SHA-256 dan panjang file dicatat bersama hasil tiap perangkat.

## Perangkat, keamanan dan rollout

- **DV8910 / AX810 / DV8947-KIX, Android 11** — Wi-Fi Tenda
  `192.168.0.113:5555` terkonfirmasi. Fingerprint firmware cocok,
  `eth0` tanpa carrier, rute shell memakai `wlan0`, dan MAC tetangga host
  cocok. Penampil CCTV tidak dihentikan. Satu percobaan saat perangkat
  dreaming memakai stay-awake sementara 0 → 7 → 0. Pembacaan ulang nol.
  Putaran profile dan fixture akhir berjalan saat Awake dan nilai tetap nol.
  Fixture akhir lulus SQLCipher, Restore Aman, konfirmasi UI, dan beban
  1.000 SKU/3.000 batch. Waktu commit 30 batch 939 ms. Paket operasional
  dan mandiri absen. [Bukti DV8910](evidence/m574/dv-functional.json).
- **Realme C11** — fixture fungsional SQLCipher, Restore Aman, matriks UI
  terpilih dan beban 1.000 SKU/3.000 batch lulus. UID dan sidik jari fixture
  awal cocok. Paket operasional dan mandiri absen. Konfirmasi UI lulus.
  Waktu commit 30 batch 1.095 ms. [Bukti Realme C11](evidence/m574/realme-functional.json).
- **Poco F6** — percobaan awal menemukan proses mandiri aktif dan satu
  fingerprint basis data mandiri berubah selama pengukuran. APK/UID kedua
  paket terlindung tetap sama. Laporan tidak menyimpulkan penyebab perubahan
  basis data. Pemilik mengonfirmasi aplikasi sudah ditutup. Pada percobaan
  berikutnya kedua paket terlindung tidak aktif dan seluruh fingerprint
  yang diukur cocok. Pengujian fungsional, konfirmasi fisik melalui UI dan
  benchmark 500 SKU lulus. Pengujian memakai paket integrasi. Waktu commit
  30 batch 599 ms. [Bukti Poco F6](evidence/m574/poco-functional.json).

Percobaan pertama pada ketiga perangkat mencapai validasi Restore Aman.
Validator menolak karena audit per produk untuk posting kolektif belum ada.
Kandidat berikut menambahkan audit posting per produk dan pemeriksaan
integritas korelasi header. Percobaan kedua pada Poco mencapai UI setelah
Restore Aman, lalu harness berhenti karena pencari menu mencocokkan dua
widget. Harness kemudian menunggu penyiapan layar pada perangkat lambat.
Pada layar TV, percobaan lanjutan mengetuk konfirmasi saat kontrol masih
tertutup tombol bawah. Fixture akhir memusatkan pilihan di area gulir,
memeriksa target sentuh, lalu memeriksa snackbar dan tiga baris histori.
Bukti visual Android memakai Bahasa Indonesia, dengan matriks dwibahasa dan
lima palet diperiksa pada host.

Pembaruan final `com.example.kasir_app.skybee` dari +98 ke +99 selesai secara
in-place di Poco F6 setelah commit penutupan `951b485` terverifikasi di
GitHub. Paket, sertifikat, UID, versi dan SHA-256 APK cocok. Checkpoint
terenkripsi 189 berkas menjalani verifikasi round-trip. Sidik jari data
cocok sebelum startup. Kasir terbuka dan migrasi normal V95 ke V96 lulus
`quick_check`, foreign key dan perbandingan fakta pada 265 tabel awal. Audit
startup melihat 266 tabel, termasuk `expiry_removals` kosong. Metadata
foto dipertahankan. Sentuhan otomatis menuju Gudang pada paket mandiri
terhalang izin input Android, sehingga bukti Gudang tetap berasal dari ketiga
fixture fisik. [Bukti pemasangan Poco](evidence/m574/poco-rollout.json).

APK operasional diverifikasi secara lokal. Uji printer fisik, Google Drive,
biometrik dan Restore Sederhana tidak diperlukan untuk perubahan ini. Bukti
performa M5.8.4 dan empat pengecualian Pemilik tetap berlaku untuk baseline.
