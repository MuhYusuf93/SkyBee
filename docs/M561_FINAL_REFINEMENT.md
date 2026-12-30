# Penyempurnaan penutup M5.6.1

**CLOSED.** Baseline `ccc93c2 / 0.5.17+90 / V92`. Kandidat
`0.5.17+91 / V92` mengikuti milestone awal yang telah ditutup.
[Penerimaan awal](M561_ACCEPTANCE.md) · [Rollout awal](evidence/m561/rollout-poco-90.json).

## Matriks temuan

| ID | Prioritas | Baseline | Solusi aktual dan verifikasi |
| --- | --- | --- | --- |
| 9.1 | P1 | Istilah database, snapshot, integer, Keystore dan commit tampil pada jalur operasional. | Pertahankan key semantik dan ubah katalog ID/EN untuk status checkout, Backup, laporan, startup dan reset. Gunakan hasil belum pasti untuk penghapusan dan hindari menjanjikan kelanjutan pembayaran. Reset menampilkan akibat dan recovery, sedangkan dampak pada akun/perangkat tersedia pada tombol informasi. Backup Sederhana menampilkan risiko akses berkas pada kartu aktif. |
| 9.2 | P1 | Pembatalan transaksi dan tagihan memakai gaya primer dan konfirmasi generik. | Gunakan pasangan warna bahaya pada pembatalan penjualan, pelunasan, tagihan dan pembayaran supplier, pembalikan kredit/retur supplier, penerimaan, jurnal/pencairan dan pembalikan payroll. Buka pembatalan penjualan dari aksi sekunder. Konfirmasi rutin tetap primer. Alasan, bukti dan otorisasi mengikuti alur lama. |
| 9.3 | P1 | Riwayat dapat menampilkan galat dan kosong bersamaan, dan Coba lagi muncul ketika tidak gagal. | Riwayat memakai state yang saling eksklusif, penghapusan filter, muat ulang halaman pertama dan retry baca yang sesuai. Gagal halaman lanjutan mempertahankan baris dan kursor. Galat picker asal barang supplier juga tidak tampil bersama empty. |
| 9.4 | P2 | Jurnal dan detail kasbon hanya menampilkan error. | `LoadFailure` menampilkan pesan berikon, live region dan aksi. Jurnal mengulang halaman atau me-refresh kursor usang. Detail jurnal dan kasbon membuka ulang pembacaan yang gagal dan memberi pilihan kembali ketika rujukan sudah hilang atau usang. |
| 9.5 | P2 | Status stok menggunakan satu warna teks dan barang tanpa pelacakan memakai label teknis dengan angka 999. | Warna perhatian, bahaya dan informasi menggunakan token dari tema. Label dan susunan ringkas dipertahankan. Barang tanpa pelacakan mencantumkan **Stok tidak dilacak** pada daftar. |
| 9.6 | P2 | Probe sebelumnya berfokus pada editor Tampilan. | Tambah fixture rute riwayat, jurnal, kasbon karyawan, stok dan dialog. Profil performa memakai data sintetis dan build yang sebanding. Bukti hasil dicatat sesudah pengujian. |

## Tambahan Pemilik

| Perubahan | Penyebab dan implementasi | Pemeriksaan |
| --- | --- | --- |
| Header adaptif Kasir | Header utama menjadi sliver tanpa mode mengambang pada gulir keranjang. Kolom pencarian tetap terpasang di atas daftar bersama kontrol kamera dan Filter saat kolom tidak fokus. Toolbar kembali setelah gulir daftar kembali ke atas. Tombol Bayar tetap memakai bilah bawah. [Rute Kasir](../lib/features/cashier/presentation/cashier_screen.dart). | Fixture ID/EN pada 360 dan 980 logical px memeriksa posisi baris pencarian, header pada arah gulir balik pendek dan sampai ujung, perubahan inset keyboard, klien input yang sama, dua scan SKU yang sama, serta membuka dan kembali dari Bayar. |
| Histori Pencarian Pengaturan toko | Handler tap luar kehilangan fokus pada pointer down. Daftar bergantung pada fokus dan dapat hilang sebelum pointer up. `TextFieldTapRegion` menyatukan histori dengan kolom pencarian, dan fokus turunan mempertahankan histori saat navigasi keyboard. [Rute pencarian](../lib/features/settings/presentation/settings_quick_search.dart). | Dua entri diuji dengan down/up pada frame terpisah untuk lima palet × dua mode × dua bahasa. Uji hasil kueri, Tab dan Enter, target sentuh 48 px, serta penyimpanan Hapus riwayat. |
| Label contoh pada Tampilan | **Lihat rincian / View details** menjadi **Contoh tombol / Example button**. Permukaan contoh tetap `DecoratedBox` dengan teks biasa. [Pratinjau](../lib/features/settings/presentation/appearance_screen.dart). | Matriks Tampilan memeriksa tema draft, label sesuai bahasa, peran semantik dan aksi tap, skala font sementara dan absennya simpan selama pratinjau. |

## Kasus yang menentukan pilihan implementasi

| Kasus | Sebelum | Sesudah dan alasan |
| --- | --- | --- |
| Checkout menunggu backup (`scheduledBackupCheckoutWaiting`) | Menjanjikan transaksi dilanjutkan. | **Menunggu pembuatan cadangan toko…** menjelaskan proses aktif sampai hasil diketahui. Status pembayaran dan urutan lease tetap mengikuti layanan. |
| Laporan operasional (`reportAmountOutOfRange`) | Pesan menyebut batas tanpa menjelaskan kapan saran berlaku. | Sarankan memperpendek periode hanya untuk nilai yang dihitung berdasarkan tanggal. Uji overflow memakai kode layanan yang benar dan pelaporan tetap memakai aritmetika eksak. |
| Startup (`m5DatabaseKeyMissing`, `m5DatabaseKeyUnavailable`, `m5DatabaseUnlockFailed`) | Istilah Keystore, database, dan key instalasi muncul pada layar awal. | Terangkan keadaan kunci keamanan dan data toko dengan petunjuk yang didukung tiap hasil. |
| Reset (`m53ResetOutcomeCheck`, `m53ResetArchivesKept`) | Pesan hasil belum pasti menyebut kondisi commit. | Terangkan cara membedakan data asal dan penyiapan toko. Risiko kehilangan data toko dan jalur pemulihan tetap terlihat, dampak pada akun dan perangkat ada pada bantuan. |
| Backup Sederhana (`m53BackupResumeInvalid`, `backupSimpleFileAccess`) | Snapshot teknis dan informasi kerahasiaan kurang langsung. | Buat cadangan baru hanya saat cadangan sebelumnya hilang, berubah atau tidak dapat diperiksa. Tampilkan risiko bahwa pemegang berkas dapat mengakses isinya sebelum membuat cadangan. |
| Jurnal Keuangan dan detail kasbon | Rute jurnal khusus juga memulai pembacaan ringkasan yang tidak dipakai. Pada uji native, pembacaan ulang kasbon dapat gagal sebelum frame berikutnya memasang penangan hasil. | Pembacaan ringkasan hanya untuk rute ikhtisar. Pembacaan ulang jurnal, detail jurnal dan detail kasbon dimulai pada frame yang berlangganan ke hasil. Uji ulang juga memberi jeda setelah tombol pemulihan ditekan untuk memeriksa kegagalan cepat. |

Pengelompokan aksi berisiko meliputi pembatalan penjualan/pelunasan,
penerimaan, tagihan dan pembayaran supplier, kredit dan retur supplier,
jurnal manual, pencairan, serta pembayaran dan draf payroll. Aksi penerbitan
dan konfirmasi supplier biasa mempertahankan gaya primer. Pembatalan dialog
tetap memakai aksi sekunder. Cakupan perubahan kata juga meliputi hasil
opname, kebijakan struk, akses data toko yang sedang dipakai, dan data yang
memerlukan versi aplikasi lebih baru.

## Bukti visual

Tangkapan widget memakai rute aktual, palet Plum, data sintetis dan ukuran
420 × 840 logical px. Subtitle Gudang menekankan stok rendah dan unit
kedaluwarsa, serta menghilangkan angka internal pada barang tanpa
pelacakan. Pemeriksaan tangkapan juga menemukan label dropdown rapat
dengan Filter, sehingga jarak keduanya diperbaiki.

| Layar | Baseline +90 | Kandidat +91 |
| --- | --- | --- |
| Gudang terang | [Sebelum](evidence/m561-final/visual/baseline-stock-light.png) | [Sesudah](evidence/m561-final/visual/candidate-stock-light.png) |
| Gudang gelap | [Sebelum](evidence/m561-final/visual/baseline-stock-dark.png) | [Sesudah](evidence/m561-final/visual/candidate-stock-dark.png) |
| Dialog pembatalan terang | [Sebelum](evidence/m561-final/visual/baseline-correction-light.png) | [Sesudah](evidence/m561-final/visual/candidate-correction-light.png) |
| Dialog pembatalan gelap | [Sebelum](evidence/m561-final/visual/baseline-correction-dark.png) | [Sesudah](evidence/m561-final/visual/candidate-correction-dark.png) |

[Fixture pengambilan bukti](../test/m561_final_visual_test.dart) membuka
dialog pembatalan pada host Gudang sintetis untuk membandingkan komponen
yang sama. Uji interaksi terpisah memeriksa pembatalan penjualan, pelunasan
dan konfirmasi supplier rutin tanpa mengirim tindakan final.

## Verifikasi

- Windows menguji pemulihan Riwayat Penjualan, jurnal dan kasbon lewat
  kegagalan baca fixture, pencarian Pengaturan toko, sticky header Kasir,
  kontrol pratinjau, kontras dan status stok. Regresi mencakup alur checkout,
  Backup terjadwal, supplier, payroll, nominal laporan, barcode, pencarian
  cepat dan dalam, serta favorit. Pada tes Kasir 320 px dan teks 2×, tinggi
  baris pencarian dibatasi terhadap ruang yang tersisa ketika keyboard tampil.
  Tes favorit menutup panel saran tanpa mengosongkan kueri sebelum membaca
  area keranjang. Tes menu mengembalikan gulir sampai header utama terlihat.
- Putaran Windows mencatat 78 lulus dan empat gagal awal. Keempat skenario
  tersebut lulus pada uji ulang setelah perbaikan tinggi baris dan cara
  fixture menggulir atau mengenali hasil. Analisis Flutter dan audit
  3.988 pesan lokal serta 199 berkas rute lulus. Build rilis Web dan uji
  startup Chromium pada profil sementara lulus untuk dua mode warna.
- Baseline +90 lulus profil perangkat setelah probe menunjuk viewport
  Gudang melalui data produk aktual. Upaya awal DV8910 dan Realme memakai
  finder gulir yang tidak menemukan target. APK, UID dan berkas fixture awal
  dipulihkan sebelum mengulang. Hasil +90 yang digunakan berasal dari probe
  terkoreksi pada ketiga perangkat.
- Probe menanam 256 SKU sintetis dan mencatat lima sampel per metrik
  pada tiap perangkat. Startup Kasir diukur dari pembukaan ulang koneksi
  SQLCipher hingga kolom pencarian dan draf siap. Waktu launch Android
  dicatat terpisah karena mencakup peluncuran activity fixture, dengan
  `WaitTime` saja pada perangkat yang tidak melaporkan `TotalTime` dan
  status cold. Perbandingan ini tidak mencampur sampel Windows lama dengan
  Android. Gunakan median serta maksimum yang teramati pada lima sampel.
- Median (*baseline* → kandidat, dalam ms) di bawah ini menggunakan
  perangkat dan beban yang sama. Perbaikan berikutnya pada rute jurnal
  dan kasbon diverifikasi pada fixture UI terpisah. Jalur pengukuran
  startup, kueri katalog, checkout dan Gudang tidak berubah.

| Perangkat | Koneksi dan Kasir | Kueri katalog | Checkout | Baris Gudang | Geser Gudang |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 | 1.665,5 → 1.664,1 | 130,4 → 136,6 | 221,4 → 221,8 | 354,5 → 416,0 | 63,9 → 35,9 |
| Realme C11 | 2.046,0 → 2.014,5 | 154,6 → 159,8 | 267,6 → 276,1 | 393,3 → 417,9 | 53,3 → 59,2 |
| Poco F6 | 486,2 → 475,4 | 78,8 → 92,6 | 115,3 → 289,6 | 198,4 → 170,7 | 56,9 → 52,4 |
| Poco F6, uji ulang | 617,2 → 501,2 | 79,6 → 85,1 | 175,4 → 179,5 | 204,0 → 166,6 | 56,7 → 58,5 |

- Probe checkout Poco mengulang baseline dan kandidat setelah selisih
  median awal 174,3 ms. Putaran ulang memberi selisih 4,1 ms dan maksimum
  turun dari 256,4 ke 215,8 ms. Sampel awal tetap dicatat. DV8910
  memerlukan geser untuk menampilkan baris pada semua sampel kandidat.
  Pengukuran geser setelah baris tampil membaik. Realme mencatat satu
  geser 166,3 ms dan startup maksimum 2.893,1 ms. Data lima sampel tidak
  cukup untuk inferensi p95. Pemeriksaan ini menguji katalog berukuran
  256 SKU tanpa kontensi dan tidak menggantikan gerbang katalog besar.
- Pengecualian hanya TalkBack fisik. Scan Bluetooth diuji dengan masukan
  sintetis berakhiran aksi pencarian pada fixture perangkat. Pemeliharaan skema
  dan data mandiri diperiksa lagi pada pemasangan sesudah penutupan.

## Hasil tiap perangkat

| Perangkat | Profil SQLCipher Android | Suite UI aktual ID/EN |
| --- | --- | --- |
| DV8910 (hardware) / AX810 (reported model) / DV8947-KIX (reported device) — Android 11 | Lulus lima sampel per seri untuk +90 dan +91. | **Lulus**. Gudang, dialog, Riwayat Penjualan, jurnal, kasbon, Kasir, histori Pengaturan dan pratinjau. Penampil CCTV tidak dihentikan; aktivitasnya kembali ke latar depan setelah fixture selesai. Isi tayangan tidak diperiksa. |
| Realme C11 | Lulus lima sampel per seri untuk +90 dan +91. | **Lulus**. Cakupan sama, termasuk pilihan histori pada dua bahasa dan 10 kombinasi tema per bahasa. Layar kunci sempat menunda fixture. Fixture kemudian selesai dan APK awal cocok. |
| Poco F6 | Lulus lima sampel per seri untuk +90 dan +91, termasuk sampel ulang yang memeriksa variasi checkout. | **Lulus**. Uji gesture memakai lintasan di dalam area daftar, dengan kontrol Kasir tetap terjangkau. Paket operasional dan `.skybee` cocok sebelum dan sesudah fixture. |

Semua suite UI menggunakan kode aplikasi `9174c24`. Fixture Realme memakai
skrip gesture sebelumnya yang lulus. DV8910 dan Poco memakai fixture dengan
gestur dalam batas area gulir. Hash APK, waktu launch Android, sampel mentah,
hasil uji, identitas dan pemeriksaan preservasi tercatat di [bukti Android](evidence/m561-final/native.json).
Log dari putaran performa dapat mencatat kegagalan bagian UI yang dijalankan
sesudah penanda hasil performa. Hasil akhir UI diambil dari suite terpisah
yang selesai lulus. Bukti penerimaan +90 dipakai ulang untuk kontrak tanpa
perubahan seperti format keluaran cetak/ekspor, lintasan restore lama,
semantik pilihan tampilan, dan pengaturan jadwal. Tidak ada perubahan skema
atau migrasi di kandidat. Pengujian baru tidak mengirim keluaran printer,
mengunggah ke Drive, atau memakai akun/data asli.

APK operasional dan mandiri lulus pemeriksaan identitas, sertifikat,
versi tersemat, tiga ABI dan alignment 16 KiB. Build Web dan smoke Chromium
memakai sumber yang sama dengan kedua APK. [Bukti build](evidence/m561-final/builds.json).

## Pemasangan final Poco F6

Pembaruan mandiri `0.5.17+90 → 0.5.17+91` terpasang sekali secara
in-place setelah commit penutupan `7e134dd` diverifikasi di GitHub.
Checkpoint memuat basis data SQLCipher dan material kunci yang
dilindungi DPAPI Windows. SHA-256 APK terpasang, sertifikat, UID dan
182 berkas awal diperiksa sebelum startup. Startup Kasir lulus, skema
tetap V92, data 263 tabel cocok, `foreign_key_check` dan `quick_check`
lulus, serta preferensi Tampilan cocok secara semantik dan byte.
[Bukti pemasangan](evidence/m561-final/rollout-poco-91.json).

## Kepatuhan UI/UX

- Konfirmasi memakai `destructiveButtonStyle`, status memakai
  `SkyBeeColors`, dan pemulihan daftar memakai `LoadFailure`.
  [Panduan UI/UX](SKYBEE_UI_UX_GUIDELINES.md).
- TalkBack fisik **DEFERRED — keputusan Pemilik; milestone khusus belum
  dijadwalkan**. Uji aksesibilitas otomatis dan tiga perangkat tetap wajib.
- Jalur cetak/ekspor dan skema V92 memakai kontrak lama. Galeri dokumentasi
  mandiri tetap memerlukan build yang diaktifkan khusus.
- M5.18 menunggu instruksi Pemilik.
