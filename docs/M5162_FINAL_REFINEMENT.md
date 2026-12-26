# Penyempurnaan akhir M5.16.2 · CLOSED

Baseline audit `ec4a22de608e68cb968d0cc951aa64106db13c0c`, versi
`0.5.16+75 / V84`, sama dengan `main` dan remote saat pekerjaan dimulai.
Pembanding awal M5.16.1 adalah `aaebb0745700c6894923089bed8f35f929b62cc9`,
versi `0.5.16+74 / V84`. [Penerimaan +75](M5162_ACCEPTANCE.md) tetap
berlaku sebagai riwayat. Kandidat `0.5.16+76` tetap memakai V84 sehingga
data lama memakai skema dan aturan restore yang sama.

| Temuan | Gejala dan perubahan |
| --- | --- |
| 9.1 | V84 +75 menolak preview adaptif Rp10.000 → Rp11.000 walau fakta tetap stabil. `CashierStore` menghitung harga dasar proposal dengan aturan yang juga dipakai `CartService` saat menerima. `CartSnapshot` memeriksa revisi, identitas, faktor satuan dan fakta alokasi saat consent diterapkan. |
| 9.2 | V84 +75 mengosongkan nominal Rp10.000 saat biaya admin mengubah tagihan menjadi Rp12.000. `CheckoutProvider` mempertahankan editor tunai, rincian dan pembayaran eksternal untuk perubahan konteks pada draf yang sama. Hitung ulang selisih dan cabut konfirmasi yang terpengaruh. Pengosongan keranjang menghapus nominal untuk transaksi itu. |
| 9.3 | V84 +75 menggolongkan `AppError` setelah commit sebagai kegagalan biasa. Status pengajuan ditahan oleh `CartProvider` selama draf aktif. Pembacaan terproteksi merujuk draf dan generasi asal. `CashierScreen` dapat membuka struk yang terkonfirmasi atau menyediakan pemeriksaan lagi sesudah kembali dari Bayar. |
| 9.4 | Status tertunda berasal dari validasi, mulai simpan, pemeriksaan hasil atau lease snapshot. `CheckoutScreen` menampilkan satu indikator tak tentu sekitar 400 ms setelah operasi dimulai. |
| 9.5 | Fixture Windows menggabungkan penerimaan kemasan, promo, poin, pajak, admin, pembayaran campuran, gangguan, struk dan retur. Fixture Android mengantrikan edit sah sebelum checkout saat snapshot menahan sumber, serta mengulang kontrol tanpa perubahan. |
| 9.6 | Fixture profil membandingkan +74, +75 dan kandidat dengan 10.001 SKU sintetis dan satu promo aktif. Kondisi uji, antrean dan durasi eksekusi dicatat per perangkat. |

## Rekonsiliasi terarah

- Tinjauan harga dari Rp10.000 ke Rp11.000 dan kemudian Rp9.000 memakai
  proposal yang ditampilkan. Revisi produk berbeda pada nominal sama
  memerlukan proposal baru. Stok nol sebelum penerimaan menolak proposal.
- Biaya admin Rp2.000 meninggalkan tender Rp10.000 dan sisa Rp2.000 hingga
  kasir memasukkan Rp13.000. Setelah simpan, kembalian Rp1.000. Pembayaran
  campuran menyimpan tunai Rp1.500, transfer Rp6.500 dan dompet Rp2.000.
  Tagihan Rp8.000 meninggalkan kelebihan nontunai Rp500. Setelah pencocokan,
  kasir memasukkan transfer Rp4.500 dan mengonfirmasi lagi dompet Rp2.000.
  Tidak ada penjualan atau refund yang diposting sebelum rekonsiliasi.
- Dua kemasan berisi dua unit memberi bruto Rp40.000, diskon Rp4.000,
  barang neto Rp36.000, pajak Rp3.600 dan admin Rp2.000. Terapan tunai
  Rp21.600 dan transfer Rp20.000 menutup Rp41.600 dengan kembalian Rp400.
  HPP Rp12.000, stok 10 → 6, poin 0 → 3. Retur satu kemasan memakai
  nilai historis barang Rp18.000 dan pajak Rp1.800, mengembalikan stok ke 8
  dan menyisakan satu poin. Kewajiban Rp19.800 dibayar terpisah melalui
  refund. Jurnal, hasil/struk asli, satu penjualan dan relasi SQL cocok.
- Struk sintetis gagal terhubung sebelum pengiriman. Percobaan SALINAN
  memakai snapshot penjualan yang sama. Status terkirim belum memenuhi
  kewajiban kertas hingga langkah konfirmasi kasir disimulasikan.

## Uji yang dapat diulang

- Windows memakai `test/m5162_refinement_test.dart` dan regresi SQL,
  UI Kasir, mesin harga, settlement, struk, pajak, loyalitas dan scheduler
  yang relevan. Putaran gabungan mencatat 117 lulus dan satu timeout.
  Skenario arsip kategori dan akses Gudang yang timeout lulus saat diulang
  sendiri dalam 26 detik pada sumber yang sama. Sesudah penjagaan generasi
  diperluas hingga pelepasan aktivitas pembayaran, 22 uji terarah yang
  beririsan lulus dalam 112 detik. Analisis statis kandidat akhir bersih.
  [Baseline](evidence/m5162-final/windows-baseline.json) ·
  [Regresi dan uji ulang](evidence/m5162-final/windows.json) ·
  [Oracle transaksi](evidence/m5162-final/windows-oracle.json).
- Chromium memakai `integration_test/m5162_checkout_web_flow.dart` dengan
  `SKYBEE_M5162_WEB_FIXTURE=true`. Rollback, dua kegagalan baca, hasil asli
  dan reload V84 lulus. Waktu 1.630 ms untuk alur pertama dan 337 ms untuk
  buka ulang adalah satu sampel masing-masing. [Bukti](evidence/m5162-final/chromium.json).
- Android memakai `tools/test_android.ps1 -PrepareOnly -BuildMode profile`
  untuk paket `com.example.kasir_app.integration`. Runner ADB memasang
  in-place dan memeriksa kembali aplikasi terlindungi. Pengujian proses
  berhenti dua kali dengan sengaja pada marker fixture. Struk/Drive dalam
  fixture memakai transport simulasi.
- Benchmark memakai `integration_test/m5162_checkout_performance_test.dart`
  dengan `KASIR_FIXTURE_BACKGROUND_PAUSED=true` dan
  `KASIR_M511_SEARCH_TRACE=true`. Dua putaran pemanasan diikuti 20 sampel
  per operasi. Barcode sampai masuk keranjang, Quick dan Scoped berjalan
  ketika SQL Global `kopi` aktif. Checkout mengukur pengajuan dari form
  yang sudah memiliki nominal tepat sampai struk. Umpan balik mengukur
  kemunculan skeleton pertama hanya pada putaran yang menampilkannya.
  Ambang yang berlaku tercantum pada [panduan aplikasi](ALUR_LENGKAP_APLIKASI_SKYBEE.md).

## Pemeriksaan Android terarah

Ketiga perangkat memulihkan tepat satu penjualan Rp125.000 dengan tender
yang sama, HPP Rp50.000 dan stok 3 → 2. Dua penghentian terencana menguji
rollback dan pembukaan ulang setelah commit dengan dua pembacaan hasil yang
gagal. Tidak ada ANR atau crash terminal pada putaran tersebut. Putaran UI
menampilkan fokus pencarian dan tombol Filter/Scan Camera sesuai keadaan,
satu dialog tinjauan grosir Rp165.000 → Rp176.000, serta tinjauan harga dasar
Rp10.000 → Rp11.000 sampai commit. Indikator tertunda muncul saat pengajuan
ditahan dan hilang sesudah struk.

| Perangkat | Pulih sesudah restart, satu pengukuran | P95 tambah dan hitung ulang, 20 sampel | Konfirmasi tinjauan grosir hingga Bayar, satu pengukuran |
| --- | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX, Android 11 | 6.094 ms | 182.853 µs | 300.971 µs |
| Realme C11 | 6.544 ms | 251.634 µs | 429.873 µs |
| Poco F6 | 3.199 ms | 120.021 µs | 211.468 µs |

P95 tambah/hitung ulang +75 memakai 20 sampel pada skenario yang sama,
181.252 µs di DV8910, 279.692 µs di Realme dan 122.465 µs di Poco. Jalur
ini mengukur tampilan keranjang dan kutipan harga. Gerbang checkout aktif
Global ditentukan oleh benchmark terpisah. Uji UI memakai input sintetis.

Pada tiga perangkat, perubahan harga Rp10.000 → Rp11.000 yang masuk antrean
sebelum checkout membuat penawaran lama ditolak. Draf lama mempertahankan
Rp10.000 yang sudah dimasukkan. Checkout dengan penawaran baru selesai
ketika verifikasi setelah lease snapshot masih ditahan. Arsip Aman berisi
penjualan pertama saja. Workspace berisi dua penjualan. Arsip Sederhana
juga lulus inspeksi, dan pengulangan scheduler tetap menghasilkan satu backup.

Kontrol tanpa perubahan otoritatif juga lulus pada tiga perangkat. Checkout
kedua selesai Rp10.000 ketika verifikasi arsip masih ditahan. Uji Windows
menambahkan antrean perubahan stok menjadi nol di depan checkout. Penjualan
tidak terbentuk dan tender Rp10.000 tersedia dari draf yang sama sesudah
lease dilepaskan.

## Kinerja saat Global aktif

Kandidat menggunakan fixture SQLCipher profil yang sama dengan pembanding
+74 dan +75. Masing-masing memakai 10.001 SKU, satu promo, dua pemanasan
dan 20 sampel untuk setiap jalur operasi. Nominal tepat Rp9.000 sudah
masuk sebelum pengukuran checkout. APK pembanding memakai kode transport
integrasi +76 agar tidak memerlukan downgrade. Sumber aplikasi dan skemanya
tetap sesuai versi pada kolom pengukuran.

| Perangkat | Checkout p95 +74 → +75 → +76 | Checkout +76 p50 / maks. | Antre / eksekusi p95 +76 | Barcode / Quick / Scoped p95 +76 | Umpan balik p95 +76 |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 | 576,546 → 581,158 → 576,023 ms | 569,156 / 609,432 ms | 289,944 / 295,125 ms | 358,206 / 338,625 / 320,803 ms | 192,855 ms, 20 sampel |
| Realme C11 | 808,103 → 796,009 → 798,237 ms | 769,812 / 808,421 ms | 373,367 / 417,948 ms | 499,459 / 462,094 / 424,407 ms | 192,860 ms, 20 sampel |
| Poco F6 | 286,048 → 289,383 → 372,610 ms | 245,058 / 383,379 ms | 105,386 / 261,839 ms | 160,900 / 125,731 / 129,952 ms | 187,318 ms, 3 sampel |

Gerbang barcode/Quick/Scoped 800 ms (Poco) dan 1.000 ms (ARM32), checkout
1.000/1.200 ms, serta umpan balik 200 ms terpenuhi pada pengukuran ini.
Umpan balik hanya dicatat jika skeleton muncul. Nilai p95 antre dan eksekusi
dihitung dari distribusi masing-masing. Poco mencatat kenaikan p95 checkout
83,227 ms, terutama pada bagian eksekusi, sementara nilai maksimum turun
117,002 ms dibanding +75. Pengulangan A/B dengan fixture sama mengukur
p50/p95/maks. +75 sebesar 275,597/400,644/401,912 ms dan +76 sebesar
277,182/372,435/383,031 ms. Eksekusi p95 pada pengulangan turun dari
282,385 ke 257,931 ms. Arah selisih terhadap +75 berubah, dan kedua
putaran kandidat memenuhi ambang. Pemeriksaan jalur sukses menemukan
penyimpanan input, commit dan pembacaan keranjang yang sama.

[Artefak Android](evidence/m5162-final/android-artifacts.json) ·
[DV8910 +76](evidence/m5162-final/dv-perf-76.json) ·
[Realme +76](evidence/m5162-final/realme-perf-76.json) ·
[Poco +76](evidence/m5162-final/poco-perf-76.json) ·
[A/B Poco +75](evidence/m5162-final/poco-perf-75-replay.json) ·
[A/B Poco +76](evidence/m5162-final/poco-perf-76-replay.json).

## Penerimaan APK akhir

Paket integrasi profil dari `14b3781237c4ec051fa7c9209dccf46c1f230468`
menjalankan `m5162_final_acceptance_test.dart` pada ketiga perangkat.
Masing-masing menuntaskan suite pemulihan dengan dua penghentian proses
terencana, tinjauan dan pembayaran pengguna, serta edit di antrean snapshot.
Durasi terminal menghitung proses terakhir setelah dua restart terencana.

| Perangkat | Durasi terminal | Verifikasi hasil asal setelah restart | P95 tambah/hitung ulang dalam suite gabungan |
| --- | ---: | ---: | ---: |
| DV8910 | 85 s | 6.012 ms | 188.186 µs |
| Realme C11 | 113 s | 6.560 ms | 372.181 µs |
| Poco F6 | 40 s | 3.194 ms | 136.202 µs |

Angka gabungan diambil setelah pemulihan dalam proses yang sama. Angka
sebelumnya berasal dari suite UI terpisah, dengan kondisi awal berbeda.
Tidak ada exit tak terduga atau ANR. Pemasangan fixture mempertahankan UID
dan berkas awal. Selama uji Poco, 158 berkas mandiri dan enam berkas paket
operasional tetap cocok. `stay-awake` DV8910 terverifikasi tetap 0.
[DV8910](evidence/m5162-final/dv-native-final.json) ·
[Realme](evidence/m5162-final/realme-native-final.json) ·
[Poco](evidence/m5162-final/poco-native-final.json).

APK biasa dan mandiri dibangun serta diverifikasi secara lokal.
[Identitas APK biasa](evidence/m5162-final/ordinary-apk.json) ·
[Identitas APK mandiri](evidence/m5162-final/standalone-apk.json).

## Pemasangan mandiri Poco F6

Satu pembaruan in-place `com.example.kasir_app.skybee` dari +75 ke +76
dipasang pada 27 Desember 2026 setelah commit penutupan `86c1496`
terverifikasi pada `origin/main`. Skema tetap V84. APK terpasang cocok
dengan artefak bertanda tangan yang sama, dan UID `10384` tetap cocok.
Checkpoint basis data terenkripsi dan hash 158 berkas mandiri cocok
sebelum startup. Layar Kasir terbuka. Audit startup memeriksa fakta pada
222 tabel, foreign key dan `quick_check=ok`. Enam berkas paket operasional
terverifikasi cocok dan tidak ada penjualan uji pada data Pemilik.
[Bukti pemasangan](evidence/m5162-final/poco-rollout.json).

M5.16.1 tetap CLOSED dan M5.16 tetap OPEN. M5.16.3 dan M5.16.4 belum dimulai.
