# Penyempurnaan penutup M5.6.1

**OPEN.** Baseline `ccc93c2 / 0.5.17+90 / V92`. Kandidat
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
- Pengecualian hanya TalkBack fisik. Scan Bluetooth diuji dengan masukan
  berakhiran aksi pencarian pada fixture dan perangkat. Pemeliharaan skema
  dan data mandiri diperiksa lagi pada pemasangan sesudah penutupan.

## Kepatuhan UI/UX

- Konfirmasi memakai `destructiveButtonStyle`, status memakai
  `SkyBeeColors`, dan pemulihan daftar memakai `LoadFailure`.
  [Panduan UI/UX](SKYBEE_UI_UX_GUIDELINES.md).
- TalkBack fisik **DEFERRED — keputusan Pemilik; milestone khusus belum
  dijadwalkan**. Uji aksesibilitas otomatis dan tiga perangkat tetap wajib.
- Jalur cetak/ekspor dan skema V92 memakai kontrak lama. Galeri dokumentasi
  mandiri tetap memerlukan build yang diaktifkan khusus. Paket mandiri +90
  dilindungi selama pengujian, dan rollout kandidat mengikuti penutupan.
- M5.18 menunggu instruksi Pemilik.
