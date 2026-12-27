# M5.16 · Laporan akhir · CLOSED

| Tahap | Status | Bukti |
| --- | --- | --- |
| M5.16.1 | CLOSED | [Integritas bisnis dan keuangan](M5161_FINAL_REFINEMENT.md) |
| M5.16.2 | CLOSED | [Keandalan operasional](M5162_FINAL_REFINEMENT.md) |
| M5.16.3 | CLOSED | [Arsitektur, lokalisasi dan kinerja](M5163_FINAL_REFINEMENT.md) |
| M5.16.4 | CLOSED | [Regresi dan kesiapan rilis internal](M5164_ACCEPTANCE.md) |

Kandidat internal `0.5.16+79`, skema V84, berasal dari `1f62701`.
Oracle bisnis dan keuangan, ketahanan checkout, impor dan ekspor,
cadangan serta pemulihan dua mode memiliki bukti penerimaan. PDF
perbandingan preset ID/EN cocok dengan katalog aplikasi dan pengunduhan
offline pada Chromium. [Matriks penerimaan](M5164_ACCEPTANCE.md) ·
[Audit APK](evidence/m5164/standalone-apk.json).

| Perangkat wajib | Bukti kandidat yang berlaku |
| --- | --- |
| DV8910 (AX810/DV8947-KIX, Android 11) | Oracle dan checkout setelah pemulihan kedua mode, LAN Host, serta dekode TSPL metrik dan ESC/POS. [Pemulihan](evidence/m5164/restore-dv.json) · [Raster akhir](evidence/m5164/esc-gap-dry-dv.json). |
| Realme C11 | Oracle dan pemulihan dua mode, LAN Gudang, distribusi kinerja sesudah beban dan tiga tes tambahan pada APK integrasi ARM32 +79. [Pemulihan](evidence/m5164/restore-realme.json) · [Kinerja](evidence/m5164/checkout-realme.json) · [Raster akhir](evidence/m5164/esc-gap-dry-realme.json). |
| Poco F6 | Oracle dan pemulihan dua mode, checkout saat CSV, perbaikan asersi panel lipat serta dekode digital label. [Pemulihan](evidence/m5164/restore-poco.json) · [TalkBack](evidence/m5164/talkback-poco.json) · [Raster akhir](evidence/m5164/esc-gap-dry-poco.json). |

Soak mandiri 2 jam dan soak M5.5 satu sif 8 jam berstatus
`DEFERRED_BY_OWNER`. Pemilik juga mengecualikan partisipasi manual
TalkBack tambahan. Fungsi overlap CSV lulus pada sampel yang dicatat.
P95 pada kondisi overlap dan permintaan saat awal penyalinan belum
diukur. [Pengukuran CSV](M5164_ACCEPTANCE.md#b--lease-csv-histori).

Uji fisik dan penyempurnaan kompatibilitas printer berstatus
`DEFERRED_BY_OWNER`. Kegagalan registrasi label Iware, alarm dan cetak
ganda tetap tercatat bersama konfigurasi OpenLabel dan hasil diagnostik
203 DPI. Milestone printer terpisah menyusul setelah Manajemen Karyawan,
Absensi dan Penggajian serta Manajemen Bahan Baku dan Resep Produk
selesai. [Serah terima printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md).

Pembaruan mandiri `com.example.kasir_app.skybee` ke `0.5.16+79` berhasil
sekali secara in-place di Poco F6 sesudah penutupan resmi `aebd614`.
Checkpoint database terenkripsi dibuat dan diperiksa sebelum pemasangan.
APK, sertifikat, UID dan berkas pengguna cocok. Startup Kasir, fakta 222
tabel, foreign key dan `quick_check` lulus. Skema tetap V84. Paket biasa
terverifikasi tetap sama. [Bukti pemasangan](evidence/m5164/rollout-poco-79.json).
