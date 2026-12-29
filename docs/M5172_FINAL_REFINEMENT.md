# Penyempurnaan penutup M5.17.2

**OPEN.** Kandidat `0.5.17+86 / V90`. Baseline `0.5.17+85 / V89`
terpasang pada Poco F6. Penerimaan awal P01–P30 tetap CLOSED.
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
| PR02 | Migrasi V89 dan replay tarif, revisi komponen serta masa kerja | Pengujian host terarah. |
| PR03 | Rp300.000 Januari, Rp350.000 Februari dan pemilihan eksplisit saat perubahan tengah periode | Oracle host lulus. |
| PR04 | Koreksi kasbon, nominal, pembayaran lama, kapasitas, balapan dan pembalikan | Oracle utama host lulus. |
| PR05 | Rollback terarah, retry dan buka ulang | Oracle host lulus. Injeksi transaksi menguji rollback SQL, dengan buka ulang koneksi setelah koreksi. |
| PR06 | Review sumber parsial dan nol manual terkonfirmasi | Oracle host lulus. |
| PR07 | Revisi historis, saldo efektif, dan ekspor historis | Oracle revisi host lulus. Verifikasi ekspor berjalan. |
| PR08 | Realme 100 karyawan/1.200 slip/60 pengesahan | Benchmark ARM32 berjalan. |
| PR09 | Draf kolektif, progres, balapan dan lanjut draf persisten | Oracle dua permintaan host lulus. |
| PR10 | Unit eksak, minor unit, opsi absensi dan ekspor sintetis | Oracle presisi dan rute host lulus. |
| PR11 | V89 → V90, instalasi baru, fitur OFF dan regresi Kasir | Migrasi host lulus. Pemeriksaan perangkat berjalan. |
| PR12 | Restore Aman V89/V90 dan workspace browser | Promosi workspace Chromium lulus. Pengujian SQLCipher fisik berjalan. |
| PR13 | Arsip autentik gagal secara bisnis dan penerima utuh | Penerima Chromium tetap utuh setelah restore arsip yang sengaja menghilangkan komponen ditolak. |
| PR14 | Sumber split shift, lintas malam, cuti, approval dan akses | Suite sumber host lulus. |
| PR15 | README, AGENTS, konsistensi dokumen dan rilis | Aturan tetap ada pada AGENTS. Penutupan, remote dan pemasangan menunggu gerbang wajib. |

## Ruang lingkup bukti

- Windows memakai [oracle penyempurnaan](../test/m5172_final_refinement_test.dart),
  [oracle sumber](../test/m5172_payroll_sources_test.dart) dan
  [rute Pemilik](../test/m5172_payroll_widget_test.dart).
- Chromium memakai [fixture workspace](../integration_test/m5172_payroll_web.dart).
  Percobaan awal tertahan oleh pencocokan SQL katalog setelah trigger
  sintetis dibuat ulang. Pengulangan memakai SQL trigger asal sehingga
  penolakan dibuktikan berasal dari validator payroll.
- DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device),
  Android 11, `192.168.0.102:5555`. Fixture rute layar besar dan arsip
  dijadwalkan terpisah.
- Realme C11, RMX3231, Android 11/ARM32. Fixture memakai beban manual
  setara baseline. Bukti perubahan sumber absensi memakai oracle berbeda.
- Poco F6. Pemulihan Aman memakai paket integrasi terisolasi. Pemasangan
  mandiri +86 menunggu penutupan teknis.
- Bukti P01–P30 tetap berlaku untuk jalur yang tidak berubah. Pengujian
  scanner, kamera, printer, dan suite historis di luar dependensi payroll
  tidak diperlukan untuk penyempurnaan ini.
