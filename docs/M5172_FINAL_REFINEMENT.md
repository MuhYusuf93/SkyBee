# Penyempurnaan penutup M5.17.2

**CLOSED.** Versi `0.5.17+86 / V90` terpasang dan terverifikasi pada Poco F6.
Penerimaan awal P01–P30 tetap CLOSED. Source penyempurnaan `d385d4f`.
Penutupan teknis `89f8bbe` terverifikasi di `origin/main` sebelum pemasangan.
[Penerimaan awal](M5172_ACCEPTANCE.md) ·
[Bukti pemasangan baseline](evidence/m5172/rollout-poco-85.json).

## Hasil peninjauan kode dan kontrak

| Temuan | Hasil dan perubahan | Bukti |
| --- | --- | --- |
| 9.1 | Replay lama dapat melewatkan komponen yang dikeluarkan dari snapshot dan baris hitung. V90 memeriksa input, rujukan, baris, klaim, scope, ledger dan cutoff historis. | PR01, PR02, PR12, PR13 |
| 9.2 | Pemilihan lama memakai revisi master terbaru. Kandidat memakai tanggal efektif dalam cakupan kerja. Bila terjadi perubahan di tengah periode, Pemilik memilih satu revisi berlaku untuk seluruh periode. | PR02, PR03 |
| 9.3 | Penyesuaian umum tidak mengubah saldo alokasi. Koreksi bertipe menulis revisi slip, delta alokasi dan audit dalam satu transaksi. | PR04, PR05 |
| 9.4 | Kehadiran satu unit belum membuktikan kelengkapan. Draf meminta konfirmasi eksplisit saat jumlah kerja manual memengaruhi hitungan. Nol sengaja dapat dikonfirmasi. Perubahan sumber relevan memicu tinjau ulang. | PR06, PR14 |
| 9.5 | Navigasi lama berhenti sesudah satu revisi terdahulu. Kandidat menyediakan akses berurutan ke semua revisi, kembali ke revisi terkini dan pagination event/koreksi. | PR07 |
| 9.6 | Jalur draf menyiapkan timeline komponen dalam satu kueri dan mengurangi pembacaan ulang slip serta otorisasi persisten per transaksi. Revalidasi grant, transaksi per karyawan dan audit tetap berlaku. | PR08 |
| 9.7 | Membuka ulang dialog kolektif dapat memberi ID baru. Kandidat melanjutkan draf menurut periode, karyawan dan masa kerja. Konflik beberapa draf lama meminta tinjau. | PR09 |
| 9.8 | Form dan ringkasan memakai nilai desimal lokal dan satuan tampilan. PDF menyediakan pilihan ringkasan absensi, dengan awal tidak dipilih. | PR10 |
| 9.9 | Exception SQL disuntikkan di antara penulisan revisi dan koreksi. Buka ulang menguji konsistensi serta retry. Fixture sumber memakai jalur absensi yang sama dengan produksi. | PR05, PR14 |
| 9.10 | Aturan README ditambahkan pada AGENTS. Dokumen aktif memisahkan penerimaan awal, penyempurnaan, dan bukti pemasangan. | PR15 |

### Perhitungan dan provenance

Oracle sintetis memakai kasbon Rp1.000.000, bruto Rp3.650.000 dan
pengurangan lain Rp100.000. Angsuran Rp250.000 menghasilkan neto
Rp3.300.000. Koreksi menjadi Rp100.000 menghasilkan sisa kasbon
Rp900.000, neto Rp3.450.000, pembayaran aktual Rp3.300.000, dan sisa
kewajiban Rp150.000. Kenaikan angsuran dapat menghasilkan lebih bayar
yang terlihat di slip. Pelepasan alokasi dan pembalikan menggunakan
rantai alokasi yang sama. Pelacakan finance/laci/investor terpisah dari
jurnal operasional payroll, sesuai cakupan M5.17.2.

V90 menyimpan penanda kontrak dan batas revisi tarif, komponen serta masa
kerja yang terlihat saat hitung. Baris V89 dipertahankan dengan kontrak
legacy. Tanggal efektif komponen V89 tidak diketahui. Replay memakai
rujukan V89 dan fakta historis yang dapat dibuktikan. Timestamp yang sama
pada sumber absensi lama mempunyai batas pembuktian urutan. Perubahan
fakta terbaru tidak mengganti isi slip final yang lama.

## Matriks penerimaan

| ID | Pemeriksaan | Status bukti |
| --- | --- | --- |
| PR01 | Snapshot tanpa referensi komponen, aritmetika tetap konsisten | Oracle host lulus. |
| PR02 | Migrasi V89 dan replay tarif, revisi komponen serta masa kerja | Host dan restore native lulus. Koreksi retroaktif yang dicatat sesudah finalisasi mempertahankan nominal lama. |
| PR03 | Rp300.000 Januari, Rp350.000 Februari dan pemilihan eksplisit saat perubahan tengah periode | Oracle host lulus. |
| PR04 | Koreksi kasbon, nominal, pembayaran lama, kapasitas, balapan dan pembalikan | Oracle utama host lulus. Fakta finance, cash drawer, dan investor identik sebelum dan sesudah. |
| PR05 | Rollback terarah, retry dan buka ulang | Oracle host lulus. Injeksi transaksi menguji rollback SQL, dengan buka ulang koneksi setelah koreksi. |
| PR06 | Review sumber parsial dan nol manual terkonfirmasi | Oracle host lulus. |
| PR07 | Revisi historis, saldo efektif, dan ekspor historis | Host menelusuri revisi, Chromium merender PDF historis tanpa saldo aktif, dan rekap memakai slip efektif. |
| PR08 | Realme 100 karyawan/1.200 slip/60 pengesahan | Benchmark ARM32 selesai. p95 hangat pembuatan 100 draf turun dari 48,282 dtk menjadi 37,239 dtk. |
| PR09 | Draf kolektif, progres, balapan dan lanjut draf persisten | Host membuktikan satu ID untuk dua permintaan dan buka ulang. Realme menampilkan progres `1 / 2` di rute produksi. |
| PR10 | Unit eksak, minor unit, opsi absensi dan ekspor sintetis | Oracle presisi dan rute host lulus. PDF ID/EN ditinjau, dengan absensi ditampilkan hanya pada sampel yang memilihnya. |
| PR11 | V89 → V90, instalasi baru, fitur OFF dan regresi Kasir | Migrasi dan preset lulus di host, migrasi SQLCipher lulus di Poco F6 dan Realme, serta Kasir lulus di tiga perangkat. |
| PR12 | Restore Aman V89/V90 dan workspace browser | Poco F6 mempromosikan arsip V89 asli fixture dan V90 dengan koreksi. Realme meluluskan V90 dengan koreksi. Chromium mempromosikan workspace V90. |
| PR13 | Arsip autentik gagal secara bisnis dan penerima utuh | Poco F6 dan Chromium menolak arsip dengan komponen yang sengaja dihilangkan. Data penerima tetap utuh. |
| PR14 | Sumber split shift, lintas malam, cuti, approval dan akses | Suite sumber host lulus. |
| PR15 | README, AGENTS, konsistensi dokumen dan rilis | Aturan README, dokumen teknis, bukti kandidat, penutupan remote dan pemasangan +86 terverifikasi. |

## Ruang lingkup bukti

- Windows meluluskan 22 tes pada suite payroll, sumber, rute dan regresi
  migrasi/restore. Lima oracle penyempurnaan lulus dalam pengulangan setelah
  penambahan skenario koreksi tanggal efektif yang dicatat sesudah finalisasi.
  Analyzer melaporkan nol masalah.
  [Oracle penyempurnaan](../test/m5172_final_refinement_test.dart),
  [oracle sumber](../test/m5172_payroll_sources_test.dart) dan
  [rute Pemilik](../test/m5172_payroll_widget_test.dart).
- Chromium memakai [fixture workspace](../integration_test/m5172_payroll_web.dart).
  Percobaan awal tertahan oleh pencocokan SQL katalog setelah trigger
  sintetis dibuat ulang. Pengulangan memakai SQL trigger asal sehingga
  penolakan dibuktikan berasal dari validator payroll.
- DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device),
  Android 11, `192.168.0.102:5555`. Rute layar besar, pengesahan,
  pembayaran, kontrol Pemilik/Gudang, proteksi jendela, dan Kasir lulus.
  APK dan data fixture dipulihkan dengan UID tetap. Penampil CCTV kembali
  terverifikasi di foreground. Aplikasi CCTV tidak dihentikan dan nilai
  stay-awake tetap `0`. Isi tayangan tidak diperiksa.
- Realme C11, RMX3231, Android 11/ARM32. Fixture memakai beban manual
  setara baseline. Lulus migrasi, promosi arsip Aman V90, penolakan arsip
  autentik dengan omission, progres draf, akses, proteksi jendela, dan
  Kasir. APK lama, UID, dan sidik jari fixture dipertahankan. Tidak ada
  ANR atau exit kandidat yang diamati sebelum cleanup. Bukti perubahan
  sumber absensi memakai oracle berbeda.
- Poco F6. Migrasi V89, arsip Aman V89, arsip Aman V90 dengan koreksi,
  penolakan omission, buka ulang, grant pra-restore, Kasir, role dan proteksi jendela lulus pada
  paket integrasi. APK dan UID fixture kembali ke baseline. Sidik jari
  paket operasional dan mandiri cocok. Runner tidak merekam ANR atau exit
  sebelum cleanup.
- Build Android operasional dan APK mandiri +86 lulus pemeriksaan package,
  versi, ABI, sertifikat dan alignment 16 KiB. Build Web produksi lulus.
  Hash fixture dan APK kandidat tersimpan dalam [hasil mentah](evidence/m5172-final/results.json).
- Bukti P01–P30 tetap berlaku untuk jalur yang tidak berubah. Pengujian
  scanner, kamera, printer, dan suite historis di luar dependensi payroll
  tidak diperlukan untuk penyempurnaan ini.

## Benchmark Realme C11

Dua build profile ARM32 memakai fixture deterministik yang setara pada
Realme C11 dengan SQLCipher, 100 karyawan, 12 periode, 1.200 slip, dan 60
pengesahan. Kandidat memakai orkestrasi V90 dan menambahkan instrumentasi
fase. Oracle absensi terarah berdiri sendiri karena beban skala memakai
input manual. APK integrasi benchmark kandidat diukur sebelum pembekuan
source akhir. Hash APK masing-masing fase dicatat dalam hasil mentah.

| Operasi | Baseline pertama / p50 / p95 (dtk) | Kandidat pertama / p50 / p95 (dtk) | Sampel hangat per versi |
| --- | ---: | ---: | ---: |
| Buat 100 draf | 48,699 / 48,183 / 48,282 | 36,307 / 36,490 / 37,239 | 11 |
| Hitung satu slip | 0,483 / 0,483 / 0,484 | 0,349 / 0,350 / 0,350 | 11 |
| Baca seluruh halaman periode | 0,583 / 0,583 / 0,584 | 0,534 / 0,533 / 0,550 | 11 |
| Render PDF | 0,232 / 0,102 / 0,102 | 0,266 / 0,105 / 0,105 | 3 |

p95 draf kolektif turun 22,9%. Penyiapan data memerlukan 130,728 dtk
(baseline 132,823 dtk). Seluruh benchmark kandidat 659,611 dtk (sekitar 11
menit), baseline sekitar 13 menit 35 detik. RSS kandidat 187,0 MiB pada
titik ukur (baseline 182,0 MiB). Instrumentasi kandidat mengukur agregat
80,217 dtk untuk lookup draf, 67,302 dtk untuk fakta kepegawaian, 32,476 dtk
untuk tarif dan komponen, 19,842 dtk untuk hitung serta konfigurasi toko,
dan 80,259 dtk untuk penulisan serta audit. Sebagian waktu transaksi dan
otorisasi berada di luar titik ukur fase. Total lease 1.653 kali dengan
655,774 dtk ditahan dan 0,051 dtk menunggu, sehingga penundaan antrean
bukan sumber durasi yang dominan pada fixture sekuensial ini.

Regresi Kasir kandidat lulus dengan lookup barcode 0,134 dtk, pencarian
0,400 dtk, dan commit checkout 1,117 dtk. Angka baseline berturut-turut
0,134 dtk, 0,399 dtk, dan 1,101 dtk. Setiap angka Kasir adalah satu sampel,
sehingga perbandingan hanya membuktikan hasil fungsional dan merekam
durasi yang diamati.
[Hasil mentah](evidence/m5172-final/results.json) ·
[Baseline Realme](M5172_ACCEPTANCE.md#bukti-perangkat-dan-rollout).

## Pemasangan mandiri Poco F6

Satu pemasangan in-place `com.example.kasir_app.skybee` memperbarui
`0.5.17+85 / V89` menjadi `0.5.17+86 / V90`. SHA-256 APK, sertifikat,
UID, serta 175 sidik jari berkas sebelum startup cocok. Checkpoint
SQLCipher diverifikasi sebelum pemasangan dengan material pembuka yang
dilindungi Windows DPAPI pengguna saat ini. Migrasi mempertahankan fakta
252 tabel lama dan startup memeriksa 253 tabel, termasuk tabel koreksi
baru. `quick_check`, foreign key dan tampilan awal Kasir lulus. Paket
operasional terpisah tetap identik pada 11 berkas yang diperiksa.
[Bukti pemasangan +86](evidence/m5172-final/rollout-poco-86.json) ·
[Penutupan teknis di GitHub](https://github.com/MuhYusuf93/SkyBee/commit/89f8bbebe6afc8ee1a567e8a02258daffb70021f).
