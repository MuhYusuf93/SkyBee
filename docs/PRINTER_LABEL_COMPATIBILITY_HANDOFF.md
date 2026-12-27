# Serah terima kompatibilitas label Iware MP-581RL

Pemilik menunda seluruh pengujian fisik dan penyempurnaan kompatibilitas
printer yang tersisa (`DEFERRED_BY_OWNER`). Pekerjaan ini dilanjutkan pada
milestone printer tersendiri setelah Manajemen Karyawan, Absensi dan
Penggajian serta Manajemen Bahan Baku dan Resep Produk selesai. Hasil
fisik SkyBee untuk satu label bercelah dan tiga cetakan berurutan belum
memenuhi penerimaan. Kontrak struk, antrean dan profil yang sudah ada
tetap berlaku. Eksperimen langkah tetap dan penahanan koneksi 40 detik
tidak diaktifkan pada aplikasi operasional.
[Catatan penerimaan M5.16.4](M5164_ACCEPTANCE.md).

## Perangkat, media dan pembanding

- Model fisik Iware **MP-581RL** muncul sebagai **RPP02N** pada Bluetooth
  Classic SPP dan **PYN-58L** pada Windows USB kelas printer. USB melaporkan
  VID/PID `0483:5720`, revisi deskriptor `0200` dan IEEE 1284
  `COMMAND SET:TSC/ESC/POS`. Versi dan mode firmware unit belum diketahui.
  Koneksi Bluetooth melalui Poco F6 berhasil. Kueri `GS I` model/firmware
  tidak menghasilkan identitas. Kueri USB TSPL `~!T` habis waktu tanpa
  respons model. Kueri status Bluetooth `ESC ! ?` mengembalikan `00`
  (siap menurut referensi TSPL). Kemampuan mencetak dokumen TSPL lewat
  Bluetooth dan kemampuan registrasi celah masih memerlukan bukti.
  [Bluetooth ESC/POS](evidence/m5164/identity-poco.json) ·
  [USB](evidence/m5164/iware-usb-identity.json) ·
  [Kueri USB](evidence/m5164/iware-tspl-query.json) ·
  [Status Bluetooth](evidence/m5164/iware-tspl-bluetooth.json).
- Resolusi referensi dan uji fisik yang berhasil sebagian adalah **203 DPI**.
  Area raster yang dipakai maksimal **384 dot** atau kira-kira **48 mm**
  pada unit dengan kelas media 58 mm. Lebar bidang putih, lebar liner,
  lebar raster dan offset origin perlu dicatat terpisah. Opsi 300 DPI
  sempat dibahas dan tidak digunakan. [Spesifikasi MP-581RL](https://mxkomputerjogja.com/iware-mp581rl-printer-thermal-barcode-resi-struk-kasir-58mm-usb-bluetooth/).
- Pemilik mengonfirmasi label nominal **4 × 5 cm habis** dan label nominal
  **3 × 4 cm masih banyak**. Pada gulungan pembanding sebelumnya, pemilik
  mengukur bidang putih **42 × 32 mm**, celah **2 mm**, dan margin liner
  **1 mm per sisi**. Ukur ulang lebar melintang, tinggi searah feed,
  liner, celah dan jarak antar awal label saat membuka milestone berikutnya.
  Ukuran nominal saja tidak menetapkan salah satu nilai tersebut. Termal
  kontinu tanpa perekat dapat dipakai untuk diagnostik terbatas setelah
  milestone printer dibuka kembali.
- OpenLabel 4.6.3 berhasil mencetak beberapa salinan tetap sejajar pada
  gulungan pembanding. Profil **RPP02N / ESC1 / Gap**, templat **40 × 35 mm**,
  **203 DPI**, **0°**, **satu kolom**, offset horizontal **+7,5 mm**, vertikal
  **−1 mm**, opsi **Potong setelah mencetak**. Templat lama **40 × 33 mm**
  pada **+7,5/−3 mm** agak bergeser. OpenLabel merender seluruh tinggi bitmap
  dalam strip `GS v 0`, menambahkan `GS FF` pada mode nonkontinu dan
  membiarkan koneksi terbuka. Pengaturan Gap pada jalur ESC1 tersimpan pada
  aplikasi. Pengaturan potong teramati di UI, sementara perilaku terkait
  pada unit ini belum terverifikasi. Menu ESC2, CPCL, TSPL dan PPLB hanya
  menunjukkan pilihan profil aplikasi. Belum ada bukti cocok fisik untuk
  profil alternatif tersebut. [Konfigurasi dan pemeriksaan APK](evidence/m5164/openlabel-esc1-protocol.json) ·
  [Panduan mode Iware](https://www.youtube.com/watch?v=iIR4MUJqGHk).

## Hasil fisik dalam urutan percobaan

| Media dan perintah | Hasil teramati | Bukti |
| --- | --- | --- |
| Label bercelah, raster `GS v 0` 80 dot, Code128 dua dot per modul | Sebagian barcode terlihat saat berhenti. Satu FEED menampilkan sisanya. Foto terdekode eksak. Profil tiga dot ditolak preflight sebelum pengiriman. | [Raster](evidence/m5164/esc-raster-poco.json) · [Foto](evidence/m5164/esc-raster-photo.json) |
| Label bercelah, raster ESC/POS langkah tetap 320 + 16 baris kosong | Barcode berada di bidang putih dan terdekode dari foto. Alarm berbunyi, celah akhir belum terlihat, kamera melewati tenggat. Jalur langkah tetap dikeluarkan dari kandidat. | [Percobaan langkah tetap](evidence/m5164/esc-fixed-pitch-trial-poco.json) |
| Label bercelah, satu dokumen TSPL dengan `GAP 2,0` | Feed berlanjut dan simbol acak tercetak pada beberapa label. Pemilik melepas gulungan. `2` tanpa satuan berarti inci. Perbaikan `GAP 2 mm,0 mm` lulus tes digital. Hasil yang gagal tetap berlaku sebagai catatan dan dokumen metrik belum divalidasi fisik. | [TSPL fisik](evidence/m5164/tspl-gap-unitless-poco.json) · [TSPL metrik](evidence/m5164/metric-gap-poco.json) |
| Termal kontinu, 64 baris `GS v 0` + `ESC J 96` | Satu Code128 terdekode dari bagian yang terlihat. Dua preflight sebelumnya berhenti sebelum transfer karena tinggi dekoder dan batas chunk. | [Termal pendek](evidence/m5164/continuous-raster-poco.json) |
| Label bercelah 50 × 40 mm, raster sampai batas konten + `GS FF` | Kamera Poco F6 mendekode Code128 ke produk fixture. Printer menampilkan barcode sebagian pada awalnya. Satu job menghasilkan dua barcode pada label yang sama dan alarm. Pemilik mengonfirmasi FEED belum ditekan sebelum duplikat terlihat. | [Label 50 × 40](evidence/m5164/esc-gap-single-poco.json) |
| Label bercelah 42 × 32 mm, satu pekerjaan raster + `GS FF` | Barcode masih sebagian di balik bilah sobek dan kamera melewati tenggat. Registrasi, margin serta tiga label belum tervalidasi. | [Label pembanding](evidence/m5164/esc-gap-42x32-single-poco.json) |
| Termal kontinu 203 DPI, sembilan strip `GS v 0`, 272 baris, 13.128 byte, tanpa feed atau eject | Satu job tercatat dan dua barcode baru identik terdekode dari foto, seluruhnya di atas bilah sobek. Pemilik tidak menekan FEED. Jarak maju aktual belum diukur. | [Pitch nominal 34 mm](evidence/m5164/continuous-pitch-poco.json) |
| Raster kontinu dengan geometri yang sama, kode baru dan koneksi dibiarkan tanpa kiriman 40 detik | Satu barcode baru terdekode eksak, koneksi masih aktif tepat sebelum penutupan, lalu tetap satu barcode tanpa alarm atau feed tambahan. Kode yang terlihat di atasnya adalah keluaran uji sebelumnya. | [Penahanan Bluetooth](evidence/m5164/continuous-hold-link-poco.json) |

ID barcode, payload foto dan log perangkat yang disimpan untuk pekerjaan
ini menggunakan kode fixture sintetis. APK pihak ketiga, gambar isi toko,
alamat Bluetooth, dan arsip database pengguna tidak disertakan.

## Kode, uji otomatis dan cara reproduksi

- [Encoder dokumen](../lib/features/printer/application/printer_document.dart)
  mengirim satu `GS FF` per salinan raster ESC/POS bercelah terkonfirmasi.
  TSPL memakai `SIZE` dan `GAP` metrik. [Profil label](../lib/features/labels/domain/product_label.dart)
  memvalidasi dimensi, media, printhead dan konfirmasi profil.
  [Layout](../lib/features/labels/application/qr_label_layout.dart)
  menjaga batas posisi dan quiet zone. Jalur struk kontinu memakai framing
  dan pengaturan feed tersendiri.
- [Writer Bluetooth](../packages/kasir_platform/android/src/main/java/com/example/kasir_platform/BluetoothPrinterIo.java)
  membatasi chunk aplikasi ke 4.096 byte, memecah write menjadi 256 byte,
  dan menunggu 400 ms sesudah flush terakhir. Enam tes JVM
  [writer](../packages/kasir_platform/android/src/test/java/com/example/kasir_platform/BluetoothPrinterIoTest.java)
  lulus termasuk interupsi, tidak mengulang byte yang sudah diterima, dan
  perilaku penutupan. Penerimaan byte oleh transport tidak mengonfirmasi
  keluaran kertas atau jumlah salinan.
- Uji Windows `printer_document_test.dart`, `printer_raster_framing_test.dart`,
  `printer_feed_test.dart`, `m5_print_queue_test.dart`, dan suite label
  memeriksa batas media, framing, warna, preview, formulir, antrean dan
  feed. Bukti regresi Windows terarah mencatat 46 tes lulus. Browser lokal
  membandingkan preview 384 × 320 dengan frame kedua encoder.
  [Chromium](evidence/m5164/web-esc-gap-label-renderer.json).
- [Fixture digital](../integration_test/m5164_gap_label_test.dart) merakit
  dan mendekode Code128 TSPL dan ESC/POS dengan ZXing serta menguji
  pelepasan jendela privat. Gunakan [wrapper Android](../tools/test_android.ps1)
  dengan perangkat terkonfirmasi, `-PrepareOnly`, dan
  `KASIR_FIXTURE_BACKGROUND_PAUSED=true`. Jalankan [runner in-place](../tools/run_m510_android.py)
  dengan marker `M5164_GAP_LABEL_RESULT` dan tanpa flag printer. Bukti
  [DV8910](evidence/m5164/esc-gap-dry-dv.json),
  [Realme C11](evidence/m5164/esc-gap-dry-realme.json), dan
  [Poco F6](evidence/m5164/esc-gap-dry-poco.json).
- Fixture historis dapat dilihat di [probe identitas](../integration_test/m5164_printer_identity_test.dart),
  [raster kontinu](../integration_test/m5164_continuous_probe_test.dart),
  dan [label bercelah](../integration_test/m5164_esc_gap_physical_test.dart).
  Titik perubahan Git `9cfcbc4` memperbaiki unit metrik, `1f62701` menambah
  framing ESC/POS, `2489f78` memilih dimensi pembanding di fixture,
  `f73467d` menambah pitch diagnostik, dan `b2598f7` menambah penahanan
  koneksi dalam fixture. `3cd1422`, `9c8c81a`, dan `cd92998` merekam hasil.
  Flag fixture fisik yang mengaktifkan transfer hanya untuk milestone
  printer mendatang sesudah konfirmasi Pemilik per pekerjaan.

## Saat milestone printer dibuka kembali

1. Mulai dengan identitas unit, dokumentasi vendor, ketersediaan media,
   dan pengukuran aktual. Tetapkan lagi pembanding OpenLabel karena
   dimensi dan offset template diproses oleh aplikasi. Periksa origin
   cetak, offset printhead ke bilah sobek, jumlah baris yang dikirim,
   pembingkaian tiap strip, pemisahan antarpayload dan waktu tutup koneksi.
2. Gunakan termal kontinu untuk percobaan terukur dan terbatas. Periksa
   pengaruh durasi koneksi dengan byte dan kondisi awal yang sama. Uji
   40 detik dan percobaan duplikat memakai kode sintetis yang berbeda.
   Replikasi tunggal menjadi petunjuk waktu pengiriman, sementara akar
   penyebab masih terbuka. Periksa penanganan data oleh Android RFCOMM
   dan firmware sebagai hipotesis. Hindari penyamaan batas konten raster
   dengan posisi penghentian atau asumsi bahwa alarm berasal dari sensor.
   Uji tanpa `GS FF` sudah menunjukkan duplikasi juga dapat terjadi
   tanpa perintah itu. Gunakan koneksi dan feed terbatas tanpa retry.
3. Validasi satu label bercelah hanya setelah ada bukti protokol dan
   registrasi yang cukup. Pada Poco F6 konfirmasi jenis media sebelum
   setiap job. Ukur posisi, dimensi dan celah akhir di bilah sobek, lalu
   pindai kode eksak dan amati terminasi. Lanjut ke tiga label berurutan
   setelah satu label lulus, dengan konfirmasi media baru. Hindari
   pencarian celah pada termal kontinu serta reset, firmware, dan
   kalibrasi tanpa dokumentasi dan otorisasi.
