# M5.12 · Poin Belanja & Tingkatan Loyalitas Otomatis

**Status OPEN.** Checkpoint jeda 18 Desember 2026 atas arahan pengguna.
Baseline `86e146d` pada `main`. Kandidat `0.5.12+53`, skema 69,
cabang `codex/m512-loyalty`.

## Matriks keputusan dan pengujian

| ID | Status dan bukti |
| --- | --- |
| LO01, LO19 · T03, T06–T09 | PASS terarah Windows awal untuk penjualan lunas, kasbon, retur parsial/penuh, retry, perolehan dan rekonsiliasi. Split tender, expiry reversal dan regresi luas perlu pemeriksaan lanjutan. |
| LO02–LO07 · T02, T05, T08 | Engine lokal terhubung ke draf/checkout, ledger append-only, konfigurasi dan adjustment Pemilik. Batas dasar lulus. UI dan kombinasi izin/preset akhir belum diverifikasi. |
| LO09–LO13 · T10–T11 | Tier dasar dan kenaikan setelah transaksi lulus fixture. Syarat rentang, grace, histori dan mapping perlu cakupan tambahan. |
| LO14–LO18 · T12–T13 | Fixture lulus harga 8.000/9.000/10.000 dan batas promo SKU. Bentuk UI akhir dan pemilih member belum diuji. |
| LO20 · T04, T14 | Struk teks memuat potongan dan perolehan dari snapshot. Renderer bersama PDF/thermal dan ekspor baru perlu pemeriksaan. |
| LO21 · T01, T15 | Fixture Windows memeriksa migrasi V68→V69, fakta lama terpilih, FK, quick_check dan validator data cadangan. Restore Android/Web belum lulus. |
| T16 | Pembacaan draf fixture Windows, 12 sampel per kondisi, p95 2,030 ms nonaktif dan 3,092 ms aktif. Submit tercatat 22,872 ms dan settlement 8,472 ms sebagai sampel tunggal. Angka ini belum menjadi bukti ARM32 atau kinerja pada histori besar. |
| T17 | APK integrasi +53 berhasil dibangun. Analyzer dan build akhir perlu diulang setelah perubahan. Kandidat mandiri +53 belum dipasang. |

## Hasil device dan titik lanjut

Poco F6 dan DV8910 gagal pada `fixtureNamespaceRequired` sebelum operasi
database fixture. Namespace harness disesuaikan ke pola `test-m51-<nonce>`
yang sudah diterima. Perbaikan belum dibangun atau dijalankan. Catatan lokal
ada di `build/m512-native`. APK integrasi +53 ditinggal in-place tanpa
downgrade. Berkas fixture lama dan UID cocok pada kedua perangkat. Pada
Poco, 123 sidik jari paket mandiri dan enam pada paket biasa cocok.
Realme terdeteksi ADB dan belum dipakai. Paket mandiri pada Poco masih +52.

Lanjut dari pemeriksaan kompilasi/analyzer setelah perubahan terakhir.
Jalankan ulang fixture Windows, lengkapkan matriks skenario loyalitas dan
UI, lalu jalankan native dengan `tools/test_android.ps1 -PrepareOnly` dan
runner in-place yang memeriksa identitas/sidik jari. Verifikasi restore
Aman/Sederhana dan Web, laporan, performa representatif, lalu build dan
pasang paket mandiri sesudah gerbang final. Rekonsiliasi panduan alur lengkap
bersama bukti penerimaan. Metode pembayaran custom tetap ditunda.
