# SkyBee Uji Eksternal · 0.5.8+31

APK memakai Flutter release AOT, entrypoint `lib/main.dart` dan skema 62 dari
baseline aktif `533b3c1f434d9677f9b1ee809fdde0ca3f631da9`. Nama launcher
**SkyBee Uji Eksternal** dan package `com.example.kasir_app.external`
mempunyai sandbox sendiri. APK menggunakan sertifikat uji khusus. Android
minimum API 24 dengan ABI ARM32, ARM64 dan x86-64.

## Mulai eksplorasi

1. Pasang APK **SkyBee Uji Eksternal** memakai alur instalasi Android yang
   berlaku pada perangkat. Salin arsip `.kasirbackup` ke Unduhan.
2. Selesaikan **Penyiapan toko** pada aplikasi eksternal. Gunakan nama toko
   sementara dan buat PIN, misalnya PIN DEMO **1842**. Untuk menjelajahi
   onboarding dengan database kosong, berhenti sebelum memulihkan arsip.
3. Buka **Kelola → Pengaturan toko → Backup & Google Drive →
   Pulihkan dari berkas**. Pilih **SkyBee-Pasar-Nusantara-DEMO.kasirbackup**.
   Masukkan kembali PIN toko sementara jika diminta. Tempel kode dari
   `Kode-Pemulihan-DEMO.txt` dan tekan **Validasi arsip**.
4. Cocokkan pratinjau **SkyBee Pasar Nusantara DEMO**, 1.500 produk,
   5.000 transaksi dan skema 62. Pada sandbox eksternal yang masih kosong,
   centang persetujuan, pilih **Pulihkan backup**, lalu selesaikan
   autentikasi dan konfirmasi. PIN aplikasi sesudah pemulihan adalah
   **1842**.

Tombol pemulihan langsung sebelum penyiapan menolak arsip pada emulator
release. Arsip yang sama lolos autentikasi dan validasi pada jalur
Pengaturan toko setelah penyiapan. Pemulihan berhasil dan membuka Kasir.
Gunakan jalur Pengaturan di atas untuk data demo. Penyebab penolakan sebelum penyiapan belum dikonfirmasi.

## Konfigurasi

Toko memakai IDR, Asia/Jakarta, profil Kustom, stok sebagian dan pilihan
member wajib dimatikan. Mode cadangan portabel memakai kunci pemulihan
DEMO. Nomor member memakai rentang fiktif terdaftar `555-0100`–`555-0199`.
Riwayat QRIS dan transfer merupakan konfirmasi sintetis.
[NANPA](https://nanpa.com/numbering/555-line-numbers).

Pendaftaran OAuth Android untuk kombinasi package eksternal dan
sertifikat ini belum dilakukan. Google Drive belum diverifikasi pada
APK eksternal. Pemulihan lokal memakai Backup Aman. [Google Play services](https://developers.google.com/android/guides/client-auth).

## Isi dataset dan bukti

| Data | Jumlah terverifikasi |
| --- | ---: |
| SKU dan kelompok | 1.500 SKU, 150 kelompok, 11 SKU arsip, 22 SKU tanpa pelacakan |
| Master dan member | 25 kategori, 20 pemasok, 30 rak, 200 member |
| Riwayat penjualan | 5.000 transaksi selama sekitar 12 bulan, 100 retur penjualan |
| Penerimaan dan pembelian | 300 dokumen penerimaan. Sebanyak 290 diposting dan 10 tersimpan sebagai draft. Bukti database mencatat 1.737 penerimaan termasuk stok awal dan batch tambahan. |
| Pemasok | 100 tagihan, 50 draft retur terkait penerimaan, 40 di antaranya diposting, 8 persiapan retur, 4 penyerahan, 10 kredit dan 5 refund pemasok |
| Operasional | 30 promo, 90 sesi kas, 20 dokumen opname |

Nama, atribut, ukuran, kode, alias, kemasan, pemasok ganda, garansi dan
batch mendekati/melewati kedaluwarsa berasal dari data sintetis. Riwayat
menyertakan tunai, QRIS, transfer, gabungan, kasbon penuh dan sebagian,
retur kondisi baik/karantina, tagihan lunas/sebagian/jatuh tempo, jurnal
kas dan selisih, serta opname draft dan selesai. Pengembalian uang
retur penjualan tersedia sebagai kewajiban tertunda. Kasir bisa memakai
`Indomie Goreng`, `Aqua`, `Kaos`, `Lampu LED` dan `Busi motor` untuk
menjelajahi pencarian Quick, Global dan Scoped.

SQLCipher, versi 62, foreign key, integritas, HPP, stok dan ledger lulus.
Arsip dibuka melalui pemulihan resmi pada fixture tujuan dengan kunci
instalasi berbeda. Jumlah data, nilai stok dan HPP cocok sesudah
koordinator tujuan dibuka kembali. APK release x86-64 pada emulator 16 KiB
lulus penyiapan kosong dan pemulihan lewat Pengaturan. Setelah proses
ditutup, startup dingin menampilkan toko DEMO dan menemukan Indomie Goreng.
Build ARM32/ARM64 diverifikasi pada artefak. Uji runtime perangkat fisik
dicatat sebagai NOT RUN. Analyzer fixture lulus.

| Artefak | Ukuran (byte) | SHA-256 |
| --- | ---: | --- |
| APK release AOT | 100.156.121 | `1d80b6edd15dd56ab9d14a59e7e238764951e265ab082789793d9237aabc51f8` |
| Backup Aman sintetis | 37.204.585 | `700c6e5b0bb89cac3e66a4fa020eb91727340aea915f87dc1f47f46ab42d1727` |

Pemeriksaan APK memvalidasi signer SHA-256
`749dee1f8cede57ad1cd9299e43504c43aec0e2416062e4a3a32a7e88b5c6071`, manifest non-debuggable,
AOT pada tiga ABI, SQLCipher dan alignment ELF/ZIP 16 KiB. Bukti lokal
tersedia pada `build/skybee-external-v31/` dalam `apk-verification.json`
dan `dataset-verification.json`. Pengujian APK release tercatat dalam
`release-ui-verification.json`.

## Reproduksi

- Tetapkan `SKYBEE_EXTERNAL_KEYSTORE` dan `SKYBEE_EXTERNAL_STOREPASS`
  untuk sertifikat uji khusus alias `skybee-external`. Kunci dan frasa
  tidak dimasukkan ke Git.
- Bangun dengan
  `flutter build apk --release --target lib/main.dart --dart-define=KASIR_EXTERNAL_RELEASE=true`.
  Verifikasi memakai `tools/verify_m5_apk.py --kind external`.
- Siapkan `integration_test/skybee_external_dataset.dart` melalui
  `tools/test_android.ps1 -PrepareOnly -TargetPlatform android-x64`
  pada emulator khusus, dengan `KASIR_EXTERNAL_DATASET=true` dan
  `KASIR_FIXTURE_BACKGROUND_PAUSED=true` lewat `-AdditionalDartDefines`.
  Pasang hanya paket integrasi yang diverifikasi dan jalankan
  `com.example.kasir_app.integration/com.example.kasir_app.IntegrationActivity`.
  Ambil keluaran arsip dari cache fixture. Status pengecekan disimpan di
  `cache/external-dataset-status.json`.
