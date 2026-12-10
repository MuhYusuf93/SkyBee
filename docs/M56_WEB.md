# M5.6 · SkyBee Kasir Web

## Pemulihan origin dan penerimaan preset · 11 Desember 2026

Layanan standar dipulihkan dengan build +29 yang sudah diaudit. SHA arsip dan JavaScript di disk cocok, lalu `/version.json` mengembalikan 0.5.8+29 pada port 8765. Chrome terisolasi memakai pratinjau kandidat yang sudah tersedia untuk menguji pembatalan pratinjau preset, konfirmasi Operasional Lanjutan, dan konfirmasi pengembalian Toko Sederhana. [Bukti audit](M58_CONTINUATION_AUDIT.md).

## Pemulihan origin lokal · 10 Desember 2026

Perintah `dart tools/serve_web.dart 8765` dari checkout utama memulihkan penyajian build lama 0.5.8+29. Endpoint versi mengonfirmasi origin standar. Kandidat `1cab943` lulus uji profil Chrome terisolasi untuk Deep Search, reload draf, edit massal kategori, serta backup terenkripsi dan restore objek kelompok. [Ledger dan batas promosi](M58_FINAL_ACCEPTANCE.md).

## Kandidat penerimaan M5.8 · 10 Desember 2026

Kandidat terpisah lulus uji Chrome untuk Pencarian Katalog, keranjang setelah reload, dan pembuatan SKU terpilih dengan pratinjau harga massal. Riwayat migrasi dan backup Web +29 memakai ruang browser sintetis. Server origin standar tidak merespons saat diverifikasi. Berkas build lama +29 tetap tersedia dan `main.dart.js` cocok dengan arsipnya. Bukti kandidat dan status origin standar tercatat pada [ledger penerimaan](M58_FINAL_ACCEPTANCE.md).

## Pembaruan standar · 9 Desember 2026

Build **0.5.8+29** dari `1d0fcf8` aktif di `http://127.0.0.1:8765/` pada
checkout utama. Gunakan profil dan alamat yang sama untuk melanjutkan
ruang uji. Chrome membuka ruang standar sintetis dan struk dari +23.
Chrome dan Edge mengunduh CSV dengan ID penjualan, SKU, kuantitas dan
nilai yang sama dengan transaksi fixture. 47 berkas statis telah dicocokkan.
Profil browser pengguna tidak dibuka oleh pengujian.

Arsip `build/m58-followup/skybee-kasir-web-0.5.8+29-resumed-preview.zip`
tersedia di checkout utama. SHA-256
`5281122bc351329d01224ced88231438c8ee8174df17858d0614cc85f8253109`.
Build +23 dipertahankan di `build/m58-followup/web-standard-retained-0.5.8+23`.
State browser tetap memakai origin asal. Build standar bersifat lokal.

Pratinjau integrasi +29 menguji migrasi fixture +23 pada Chrome dan Edge.
Aset CanvasKit, SQLite, dan Roboto dimuat dari origin lokal. Registrasi
Google Sign-In pada Web tidak membuka SDK eksternal. Pengunduhan fixture
GitHub tetap dijalankan atas tindakan pengguna. Chrome Android pada
Realme C11 lulus upgrade, checkout dan pemulihan struk setelah reload.
Chrome desktop lulus cadangan Web +29 dengan frasa benar dan salah.
Hasil Web Locks,
pencarian offline setelah muat, dan batas promosi tercatat pada
[laporan integrasi](M58_INTEGRATED_ACCEPTANCE.md).

Kandidat lanjutan dengan skema 58 dibangun terpisah di
`build/m58-followup/web-candidate` untuk verifikasi fixture. Arsip
pratinjau `build/m58-followup/skybee-web-c1-v58-preview.zip` memiliki
SHA-256 `e1d64a7cd4f2ce5881c5015787da564d91499177dae90361b433e1dfeb9404e3`.
Status promosi build tercatat pada [laporan C1](M581_VARIANTS.md).

Pratinjau lanjutan tersedia di
`build/m58-followup/skybee-web-c1-resumed-v58-preview.zip`. Chrome
memeriksa pembukaan kembali fixture +23, SKU kandidat terpilih dan
konfirmasi perubahan harga melalui origin uji. Rincian
[hasil C1](M581_VARIANTS.md).

Edisi Flutter Web menyediakan ruang uji mandiri berbahasa Indonesia dan Inggris. Tema, komponen, peran, layar Kasir, Gudang, dan Laporan menggunakan implementasi UI/UX M5.6 yang sama. Referensi visual adalah PDF revisi 3 dan prototipe HTML SkyBee. Ruang uji ditandai pada bagian atas layar dan menyimpan data dummy per asal situs dan profil browser.

Build pembanding **M5.8 (0.5.8+23)** diperbarui pada 6 Desember 2026. Build itu
menyertakan pencarian adaptif di Kasir dan Gudang lokal. Gunakan alamat dan
profil browser yang sama untuk membuka kembali data uji yang tersimpan.

## Checkpoint pratinjau +29

Pratinjau 0.5.8+29 membuka ruang standar sintetis +23 pada origin dan
profil Chrome yang sama. PIN lama, SKU, dan struk tersimpan tetap bisa
dibuka. Demo tetap terpisah. Chrome dan Edge desktop serta Chrome Android
di Poco F6 dan Realme C11 lulus putaran migrasi demo. Arsip sintetis
menolak frasa sandi salah dan memulihkan data saat frasa benar.

ZIP `skybee-kasir-web-0.5.8+29-integrated-preview.zip` tersedia di
`build/m58-followup` pada worktree `m58-c2-device`. SHA-256
`e7cc0ef6ce8f67a00b7ce7ddc1a8280e1ea7dd761c05e260b70b42606dd96d3a`.
Pada checkpoint pratinjau, `build/web` standar masih +23. Bukti uji ada
pada [laporan integrasi](M58_INTEGRATED_ACCEPTANCE.md).

## Jalankan secara lokal

Dari akar repositori dengan Flutter 3.44.7/Dart 3.12.2:

```powershell
flutter pub get
flutter build web --no-web-resources-cdn --no-wasm-dry-run
dart tools/serve_web.dart
```

Buka `http://127.0.0.1:8765/` di Chrome atau Edge. Server uji mendengarkan loopback. Base path build adalah `/`. Aset SQLite WASM, worker, CanvasKit, dan font disajikan lokal. Jika versi adapter atau aset generator diubah, regenerasikan kedua aset SQLite dengan `dart run sqflite_common_ffi_web:setup --force` dan uji ulang. Hasil build ada di `build/web`. Gunakan arsip +29 yang tercantum di atas. Ekstrak isi arsip ke `build/web` untuk menggunakan perintah server yang sama.

Untuk Chrome Android fisik, gunakan serial yang dikonfirmasi:

```powershell
adb -s <serial> reverse tcp:8765 tcp:8765
```

Buka alamat loopback yang sama pada HP. Masing-masing profil/HP mempunyai data dummy sendiri. Gunakan port dan profil yang sama untuk melanjutkan data. Gunakan satu tab aktif per asal situs. Loopback atau HTTPS diperlukan untuk Web Locks dan Web Crypto. Edisi ini tidak menyediakan sinkronisasi, akun cloud, atau hosting publik.

## Memuat data demo GitHub

1. Jalankan server lokal seperti di atas. Untuk Redmi Note 9 Pro, sambungkan USB
   dan aktifkan jalur `adb -s <serial-yang-dikonfirmasi> reverse tcp:8765 tcp:8765`.
2. Buka `http://127.0.0.1:8765/?demo=github` di Chrome pada desktop atau HP.
3. Pilih **Unduh data demo dari GitHub**. Koneksi internet dibutuhkan saat
   pengunduhan pertama. Gunakan PIN demo **1111** untuk membuka Pengelolaan.

[Unduh berkas SQLite Raw](https://raw.githubusercontent.com/MuhYusuf93/SkyBee/2923e994cd1457b64a395f1cad93155cd5f53725/fixtures/skybee-demo.sqlite).
URL terikat ke commit yang diuji. Berkas berisi 12 barang dan 6 transaksi
dummy dengan nilai penjualan IDR 45.000. Ukurannya 2.117.632 byte.
Berkas publik tidak memuat pelanggan atau verifier PIN. Browser membuat
verifier demo lokal setelah berkas lolos verifikasi. Salinan kerja, data
transaksi tambahan dan cadangan demo memakai ruang tersendiri. Untuk
kembali ke ruang web biasa, buka alamat tanpa `?demo=github`.

Build dengan demo GitHub ada di `build/web`. Arsip terkini ada di
`build/skybee-github-fixture/skybee-web-github-demo.zip`. Fixture
dapat dibuat ulang dengan
`flutter test tools/generate_web_github_fixture_test.dart`. Versi fixture
yang baru perlu dipublikasikan dan dipasangkan dengan URL commit dan
SHA-256 yang baru pada `lib/web/github_demo_fixture.dart`.

## Inventaris fungsi

| Jalur | Perilaku di browser |
| --- | --- |
| Penyiapan, PIN dan peran | Pemilik dan Gudang menggunakan aturan PIN, sesi, pembatasan percobaan dan kode pemulihan yang sama. Tersedia PIN kasir opsional sesuai konfigurasi. Penyimpanan hanya memuat verifier bersalt. Batas lokal dijelaskan di bawah. |
| Kasir, keranjang dan pembayaran | Pencarian, favorit, harga reguler/grosir/promo, pembulatan, uang, transaksi tunai, QRIS manual/statis, piutang, retur, riwayat, dan struk layar menggunakan layanan bersama. Unggah gambar QRIS dengan pemilih berkas. Konfirmasi pembayaran QRIS tetap dilakukan oleh petugas. |
| Gudang | Katalog, produk, rak, supplier, pembelian/penerimaan, draft, batch, stok opname, dan histori menggunakan transaksi, revisi, dan validasi bersama. Foto nota dari kamera dan printer label fisik tersedia di Android. |
| Laporan | Ringkasan, riwayat, laba, dan laporan operasional membaca data toko lokal. Ekspor CSV memakai transaksi snapshot yang sama dengan ekspor Android. XLSX dan pemilih lokasi SAF tersedia di Android. CSV browser dibatasi 8.388.608 karakter, lalu ditolak dengan status kegagalan. |
| Scanner | Pengetikan dan perangkat yang mengirimkan karakter ke browser menggunakan jalur input yang sama. Saat kamera pemindai tidak tersedia, masukkan barcode secara manual. Kamera native dan uji scanner HID fisik browser belum tersedia/terverifikasi. |
| Struk, perangkat dan peringatan | Pratinjau struk tersedia di layar. ESC/POS Bluetooth/USB, konfirmasi struk kertas, biometrik, proteksi tangkapan layar dan notifikasi OS tersedia di Android. Peringatan stok/kedaluwarsa tetap tersedia di aplikasi. |
| Cadangan | Pemilik dapat mengunduh `.skybee-web` dengan frasa sandi terpisah. Pemulihan meminta konfirmasi dan PIN Pemilik segar, memeriksa integritas, skema dan fakta bisnis pada slot terpisah, lalu membuka ulang browser dengan slot yang telah diverifikasi. Batas berkas 32 MiB. Google Drive, arsip SQLCipher Android, serta reset perangkat Android tetap pada edisi Android. |
| LAN dan Wi-Fi Direct | Di luar lingkup edisi web. Ruang web tidak membaca host Gudang atau berbagi stok/penjualan dengan Android. |

## Penyimpanan, keamanan dan akses offline

SQLite WASM menyimpan basis data di IndexedDB. Koneksi tunggal menggunakan koordinator dan skema bersama. Web Lock berlaku untuk seluruh umur dokumen dan mencegah dua tab membuka basis data aktif. IndexedDB memisahkan data per asal situs/profil dan browser dapat menghapusnya melalui pengaturan, mode privat, atau kebijakan penyimpanan. Jika penanda ruang yang pernah dibuka masih tersimpan tetapi berkas aktif hilang, startup menampilkan kegagalan penyimpanan dan tidak membuat basis data pengganti. Nilai integer yang memerlukan konversi ke Dart/JavaScript dibatasi pada rentang aman browser (maksimum 9.007.199.254.740.991); SQLCipher Android tetap memakai batas SQLite 64 bit.

PIN merupakan pembatas akses UI. Basis data aktif web tidak terenkripsi, dan akses lokal ke profil/DevTools dapat melewati kontrol aplikasi. Jangan gunakan data toko sungguhan. `.skybee-web` adalah format khusus ruang uji yang memakai PBKDF2-HMAC-SHA256 600.000 iterasi dan AES-256-GCM. Frasa sandi hanya dipakai dalam operasi aktif. Berkas Android dan web tidak saling dapat dipulihkan. Kehilangan profil/situs dapat menghilangkan data jika berkas cadangan tidak tersedia.

Aplikasi yang sudah dimuat dapat melanjutkan operasi SQLite saat browser diputus dari jaringan. Memuat ulang atau membuka halaman saat offline tidak didukung pada build ini. Jalankan server lagi dan buka dengan alamat asal yang sama. Tidak ada cache aplikasi offline atau mekanisme pembaruan cache yang digunakan.

## Bukti pengujian · 4 Desember 2026

- Desktop Chrome 158.0.8127.91. Penyiapan dengan peran terpisah, Gudang dan Pemilik, produk dummy IDR 12.500, penerimaan 10 pcs, checkout dua pcs tunai IDR 25.000, pemulihan struk setelah buka ulang, satu penjualan di Riwayat/Laporan, dan stok akhir 8 pcs. CSV aktual berisi satu penjualan, pembayaran IDR 25.000, dan 8 pcs. HPP tetap berstatus tidak lengkap karena biaya penerimaan fixture tidak diisi. Gambar dummy berhasil dipilih, disimpan, dan ditampilkan pada pembayaran QRIS dengan konfirmasi kasir manual.
- Chrome desktop. Kembali lewat browser membuka Pengelolaan dari Gudang. Ukuran font Besar dan bilah aksi diperiksa pada viewport 360 × 480 CSS px. Tombol kamera memberi status tidak tersedia dan jalur kembali ke input manual. Penambahan produk saat browser offline tersimpan setelah buka ulang. Muat ulang saat offline gagal. Tab kedua ditolak dan dapat membuka data setelah tab pertama ditutup. Simulasi berkas aktif yang hilang menampilkan kegagalan penyimpanan.
- Cadangan desktop. Arsip terenkripsi diunduh dan frasa sandi salah ditolak. Frasa yang benar dan PIN segar berhasil mengaktifkan slot yang diverifikasi, lalu browser membuka Kasir lagi. Produk yang ditambahkan setelah cadangan hilang dari katalog hasil pulih, sementara stok kembali terlihat 8 pcs.
- Poco F6, Chrome 158.0.8127.42, 406 × 806 CSS px. Penyiapan sampai Kasir selesai pada perangkat fisik, dengan tema gelap.
- Realme C11, Chrome 158.0.8127.94, 360 × 668 CSS px. Penyiapan sampai Kasir selesai pada perangkat fisik, dengan tema terang.
- Regresi host meliputi transaksi, laporan, QRIS, PIN, pemulihan dan kunci Kasir. Hasilnya 74 lulus dan 1 dilewati oleh suite. Formatter dan analyzer selesai tanpa temuan. Build APK debug berhasil dan nama paket terverifikasi `com.example.kasir_app`. APK tidak dipasang. DV8910 dijeda sesuai instruksi pengguna sebelum pengujian native; tiga pengaturan tampilan preflight kembali cocok dan SHA-256 APK fixture lama cocok.
- Uji satu sif dan M5.5 tetap dijeda. Lanjutkan penerimaan browser dengan alur transaksi penuh pada kedua HP, pengujian scanner HID fisik, dan pengujian kuota dan eviksi pada penyimpanan browser penuh. Lanjutkan DV8910 hanya setelah instruksi pengguna.

Log desktop/HP dan bukti lokal terdapat di `build/m56-web/`. Data fixture, arsip uji dan profil Chrome tidak disertakan dalam zip.
