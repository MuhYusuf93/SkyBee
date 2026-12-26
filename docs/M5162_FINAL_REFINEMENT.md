# Penyempurnaan akhir M5.16.2 · OPEN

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
  sendiri dalam 26 detik pada sumber yang sama. Analisis statis bersih.
  [Baseline](evidence/m5162-final/windows-baseline.json) ·
  [Regresi dan uji ulang](evidence/m5162-final/windows.json) ·
  [Oracle transaksi](evidence/m5162-final/windows-oracle.json).
- Chromium memakai `integration_test/m5162_checkout_web_flow.dart` dengan
  `SKYBEE_M5162_WEB_FIXTURE=true`. Rollback, dua kegagalan baca, hasil asli
  dan reload V84 lulus. [Bukti](evidence/m5162-final/chromium.json).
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

Penerimaan akhir perangkat, perbandingan kinerja, dan pemasangan versi
mandiri masih mengikuti hasil pengujian kandidat. M5.16.1 tetap CLOSED.
M5.16 tetap OPEN. M5.16.3 dan M5.16.4 belum dimulai.
