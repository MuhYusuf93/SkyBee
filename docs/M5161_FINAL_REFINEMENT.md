# Penyempurnaan akhir M5.16.1 · CLOSED

Baseline `9be1433a2b1d83afc3e7bd117bacb80438cecd10` pada `main`,
`0.5.16+73 / V83`, pohon kerja bersih dan commit remote cocok.
[Penerimaan dan rollout awal](M5161_ACCEPTANCE.md) tetap menjadi catatan
historis. M5.16 masih OPEN. Tahap 5.16.2–5.16.4 tetap direncanakan.

| Temuan | Pemetaan baseline |
| --- | --- |
| 9.1 | Jurnal menautkan pembalik beban melalui `expense_id`. Join dimensi laporan dibatasi pada `manual:<id>`, sehingga kaki pembalik tanpa akun dana terbuang oleh filter bank maupun kategori. |
| 9.2 | Posting memeriksa saldo pada waktu transaksi dan waktu rekam. Validator V83 mengikuti urutan penyisipan, sehingga kejadian efektif di antara dua ujung belum diuji. |
| 9.3 | Klasifikasi V83 mendukung rusak, kedaluwarsa, hilang, kurang, dan temuan. Revisi mengganti seluruh selisih. Temuan positif dianggap terklasifikasi tanpa bukti asal. |
| 9.4 | Decoder V83 memeriksa format dan aritmetika laba, tetapi tidak mengikat saldo atau cakupan ke konfirmasi yang terpisah. |
| 9.5 | Ringkasan dan Laba memeriksa biaya belum diketahui. Pemasukan dan Pengeluaran tidak memanggil pemeriksaan tersebut. |
| 9.6 | Satu permintaan pemilik memproses satu pasangan penjualan dan komponen pajak. |
| 9.7 | Judul panduan masih memuat +72/V82; status awal dan bukti pemasangan +73/V83 telah tercatat. |

## Kandidat 0.5.16+74 / V84

Migrasi mempertahankan jurnal, snapshot dan operasi V83. Struktur V84
menambah batas sejarah setoran individu, induk dan anak setoran kolektif,
konfirmasi penutupan, serta tautan bukti penyebab stok. Tampilan jurnal yang
diperluas hanya memproyeksikan sepasang kaki dari induk pembayaran.

| Temuan | Keputusan kandidat dan bukti sementara |
| --- | --- |
| 9.1 | Filter akun dan kategori memakai beban sumber yang ditaut. Jenis `expense` memuat beban dan reklasifikasinya. Posting asli dan pembalikan tetap terlihat di rincian. |
| 9.2 | Saldo diperiksa pada tanggal efektif dan batas pembayaran berikutnya. Peristiwa bertimestamp sama dievaluasi sebagai satu batas efektif. Uji Windows menolak setoran mundur Rp8.000 di antara pembayaran Rp10.000 dan pembalikannya. Retur sah setelah pembayaran menyisakan Rp5.000 lebih setor yang belum dipulihkan. |
| 9.3 | Koreksi memilih bagian selisih dan bukti operasi terdahulu. Biaya sisa mengikuti alokasi kanonis. Temuan positif tanpa asal terverifikasi tetap belum terselesaikan. Operasi hilang, rusak, kedaluwarsa, retur dan pengurangan persediaan tetap dibedakan. |
| 9.4 | Snapshot baru terikat audit Pemilik, basis dan rekonsiliasi akun. Penjualan dan HPP diperiksa lagi terhadap batas urutan jurnal penutupan. Bentuk V83 dipertahankan dengan bukti yang tersedia. Konfirmasi dan rekonsiliasi melindungi terhadap inkonsistensi dalam model validasi. Pihak yang dapat membuat ulang seluruh arsip memerlukan kontrol integritas terpisah. |
| 9.5 | Bukti per instrumen dan refund menentukan biaya belum diketahui, nol terkonfirmasi atau parsial. Filter memakai akun sumber untuk bukti dan akun mutasi yang sah untuk biaya yang telah diposting. Tidak ada biaya fiktif untuk melengkapi total. |
| 9.6 | Setoran dapat memakai bank, dompet atau cadangan untuk satu identitas pajak tercatat dan periode lokal. Sumber diurutkan menurut waktu, ID penjualan dan komponen. Preview memeriksa ulang sumber dalam transaksi, pembalikan menyalin alokasi asal. Kas fisik memakai setoran individu. Fixture Windows 1.284 komponen mencatat Rp2.500.000, satu pengeluaran Rp2.000.000 dan sisa Rp500.000. |
| 9.7 | Versi, skema, tautan dan rute pengelolaan diselaraskan di panduan, spesifikasi, rencana, matriks persyaratan, status dan README. |

### Rekonsiliasi angka

| Kasus | Harapan | Hasil fixture |
| --- | --- | --- |
| Beban bank Rp500.000 ditaut sebagian dan penuh | Setelah taut Rp200.000, beban tersaring Rp300.000. Setelah taut penuh, beban Rp0. Pembalikan Rp200.000 membuka kembali beban Rp200.000. | Angka sama pada filter akun, kategori dan jenis beban. Bank hanya berkurang saat beban asal diposting. |
| Klaim beban lintas tanggal | Rp500.000 pada tanggal asal, −Rp500.000 pada tanggal koreksi, Rp0 pada rentang gabungan. | Angka dan snapshot tanggal asal sesuai oracle. |
| Batas pajak Januari | Setoran mundur Rp8.000 ditolak. Retur setelah setoran Rp5.000 menunjukkan Rp5.000 lebih setor. | Mutasi mundur dan arsip yang menyisipkannya ditolak. Saldo dana tidak berubah ketika retur diposting. |
| Koreksi stok terhadap catatan awal | 100 → 95 unit pada Rp15.000. Bukti untuk dua unit menyisakan rugi tiga unit atau Rp45.000. | Rugi Rp75.000 → Rp45.000 → Rp75.000 setelah pembalikan. Stok tetap 95 dan dana sama. |
| Tutup periode | Saldo direkayasa atau penjualan dan laba diedit bersama harus ditolak. | Mutasi saldo tanpa konfirmasi dan edit P&L yang koheren dengan konfirmasi tetapi bertentangan dengan jurnal ditolak pada fixture. |
| Biaya penyedia | QRIS tanpa bukti biaya tampil belum diketahui. Filter yang mengecualikan aktivitas tampil kosong. | Rincian QRIS berisi satu nilai tanpa nominal, dengan akun sumber; filter beban tidak mencakupnya. |
| Pembayaran kolektif | Rp2.500.000 pada 1.284 sumber. Pengeluaran Rp2.000.000. Sisa Rp500.000. | Persis satu kaki dana sebesar Rp2.000.000 dan 1.028 alokasi. Laba sama. Pelunasan berikutnya menyisakan Rp0. |

## Bukti sementara

- Putaran Windows sebelum penyelesaian identitas jurnal kolektif lulus 58
  uji, termasuk arsip V83 berisi fakta, saldo dana snapshot yang diubah,
  perubahan angka penjualan yang koheren, arsip setoran dengan kronologi
  cacat, rollback di tengah alokasi, laporan dan regresi pemasok, retur,
  pajak, Investor, pencairan, serta metadata backup.
- Kandidat lanjutan lulus empat uji inti Windows (141 detik), satu uji
  widget ID/EN (11 detik), dan analisis statis tanpa temuan. Uji inti
  meliputi migrasi arsip V83, anak kolektif yang dihapus, laporan lebih
  setor dalam satuan mikro, dan reklasifikasi lintas tanggal. Putaran
  Windows dan widget beririsan dengan regresi sebelumnya. Pemeriksaan
  tujuh belas entri katalog ID/EN, termasuk placeholder, cocok.
- Chromium lulus pemulihan V84 pada kandidat antara. Waktu verifikasi
  sesudah reload 650 ms. Tahap sebelum reload mencakup rekonsiliasi pajak
  kolektif dengan 1.284 komponen dan pemeriksaan semantik fixture.
- Putaran Chromium lanjutan memulihkan arsip yang memuat induk setoran
  dan anak alokasinya, dengan sisa pajak Rp3.000 pada sumber yang sama.
  Verifikasi sesudah reload 712 ms. [Bukti](evidence/m5161-final/chromium.json).
- Kandidat antara Android `81b48eed15cbb399a7b5231337f2d2ed88bbd45632e4b789fe2b027d4c90b0ba`
  lulus di DV8910 (580.224 ms) dan Realme C11 (589.164 ms). Setiap putaran
  mencakup migrasi, dua mode pemulihan, penjualan lanjutan dan setoran
  kolektif. Preview/commit/rincian pada DV8910 400/4.040/460 ms, dan pada
  Realme 380/4.680/384 ms. Waktu commit termasuk autentikasi fixture.
  [DV8910](evidence/m5161-final/dv-intermediate.json) ·
  [Realme C11](evidence/m5161-final/realme-intermediate.json).

## Putaran penerimaan tiga perangkat

Fixture utama `4d831413009f7691f7415938856c04904ae1154ab441672c8ae09cd6f497208b`
lulus pada ketiga perangkat. Cakupan meliputi V83→V84, tutup periode,
restore Aman dan Sederhana, penjualan dan cadangan lanjutan, kronologi
pajak, serta 1.284 sumber alokasi dengan pembalikan dan pengujian arsip.
Runner tidak mengamati ANR atau crash pada ketiga percobaan. Pemeriksaan
Poco F6 mempertahankan UID dan hash 155 berkas mandiri serta 6 berkas paket
biasa selama pengujian. Nilai stay-awake DV8910 tetap 0.

| Perangkat | Durasi fixture | P95 Ringkasan | P95 antre/lease | P95 eksekusi | Preview / commit / histori kolektif |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX · Android 11 | 599.344 ms | 660 ms | 21 ms | 621 ms | 419 / 4.018 / 461 ms |
| Realme C11 | 606.771 ms | 615 ms | 17 ms | 583 ms | 381 / 5.196 / 383 ms |
| Poco F6 | 440.256 ms | 614 ms | 17 ms | 580 ms | 332 / 3.095 / 383 ms |

P95 Ringkasan memakai sepuluh panggilan fixture kecil, dengan pembanding V83
620/583/551 ms. Pengukuran kolektif adalah satu sampel per perangkat dan
commit mencakup autentikasi ulang. Beban besar laporan 10.000 kaki lama
tetap menjadi baseline terpisah untuk M5.16.3.
[DV8910](evidence/m5161-final/dv-acceptance.json) ·
[Realme C11](evidence/m5161-final/realme-acceptance.json) ·
[Poco F6](evidence/m5161-final/poco-acceptance.json) ·
[daya DV8910](evidence/m5161-final/dv-power.json).

Fixture tambahan `f4016eb7bd7eed46b173456dad254443cce9f2a4564938865cac7c3c2ceb44ba`
memuat revisi satuan lebih setor pada laporan. Pengujian membandingkan
induk dan setiap alokasi setoran, pembalikan, dan nominal Rp5.000 yang
masih perlu ditinjau dari hasil restore. Ketiga perangkat lulus, DV8910
356.862 ms, Realme C11 357.332 ms, dan Poco F6 258.235 ms.
[DV8910](evidence/m5161-final/dv-tax-archive.json) ·
[Realme C11](evidence/m5161-final/realme-tax-archive.json) ·
[Poco F6](evidence/m5161-final/poco-tax-archive.json).

APK debug biasa `com.example.kasir_app` +74 berhasil diverifikasi secara
lokal dengan SHA-256
`69afc9a8332f60a2a5445bc53cc9031e04b8e127aadac91494f246ede09f08bb`.
Nama, versi dan skema aplikasi mengikuti metadata `0.5.16+74 / V84`.

## Pengulangan pengujian

Jalankan `flutter test --no-pub test/m5161_refinement_test.dart test/m5161_integrity_test.dart`
untuk oracle Windows, termasuk perubahan nominal laporan dan arsip yang
ditolak. Fixture Web memakai entrypoint
[`m5161_integrity_web_flow.dart`](../integration_test/m5161_integrity_web_flow.dart)
dan Chrome dengan profil serta penyimpanan terisolasi. Jalankan fixture
Android melalui `tools/test_android.ps1 -PrepareOnly` dan runner ADB
in-place untuk paket integrasi. Fixture utama memakai
[`m5161_integrity_test.dart`](../integration_test/m5161_integrity_test.dart).
Uji lanjutan memverifikasi induk setoran dan alokasi setelah restore Aman
dan Sederhana dengan [`m5161_tax_archive_test.dart`](../integration_test/m5161_tax_archive_test.dart).

## Penutupan

Penerimaan tiga perangkat dan dua moda backup terpenuhi pada 26 Desember
2026. Runner Poco F6 sempat
berhenti sebelum pemasangan karena paket mandiri aktif. Pemilik kemudian
mengizinkan penghentian sementara paket SkyBee saja dan pengujian dilanjutkan
dengan paket integrasi. Penutupan dan sumber APK final berada pada commit
`f87756d20a2317c680aee11322772f1418485698` di `main`.

## Pemasangan mandiri Poco F6

Poco F6 menerima satu pembaruan in-place `com.example.kasir_app.skybee`
dari `0.5.16+73 / V83` ke `0.5.16+74 / V84` pada 26 Desember 2026.
Sertifikat publik dan UID `10384` cocok. Checkpoint SQLCipher terenkripsi
dicocokkan dengan hash basis data sumber. Sebanyak 155 berkas mandiri cocok
sebelum startup dan enam berkas paket biasa cocok sesudah verifikasi.
Audit migrasi membandingkan fakta lama. Audit startup memeriksa 222 tabel,
foreign key dan `quick_check`; layar Kasir terlihat. APK terpasang memiliki
SHA-256 `e0f7419207300b29d7842ec0debf0d32a2595dcb70ed5374b1c92d0e93fa55e0`.
[Identitas APK](evidence/m5161-final/standalone-apk.json) ·
[Bukti pemasangan](evidence/m5161-final/poco-rollout.json).
