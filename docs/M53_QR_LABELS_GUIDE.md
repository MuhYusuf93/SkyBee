# Label QR barang / Product QR labels

Untuk label bercelah, masukkan ukuran bidang putih pada lebar dan
tinggi label. Isi **Lebar area cetak (mm)** hanya bila area efektif
printer sudah diverifikasi lebih sempit. Misalnya, media putih 50 mm
dengan printhead 384 dot kelas 203 dpi memakai lebar label 50 mm dan
area cetak 48 mm. Lebar ini dipakai oleh preview dan raster. Verifikasi
posisi dan hasil scan pada kertas sebelum memakai profil untuk banyak
salinan.

Panduan source M5.3; Paket Eksplorasi Mandiri diperbarui pada handoff H.
For M5.3 source; the exploration app is updated at handoff H.

## Bahasa Indonesia

Buka Gudang sebagai Gudang atau Pemilik, pilih barang, lalu **Label QR barang**.
Hubungkan dan simpan printer jika belum ada. Pilih bahasa perintah yang benar
menurut printer/panduannya. Pengaturan label terpisah dari struk.

Isi lebar/tinggi, offset, ukuran modul QR dan jumlah 1–100; harga eceran opsional.
Pratinjau memeriksa isi, jumlah, ukuran dan media termasuk feed/celah. Jika
tidak muat, perbesar media atau kurangi offset/harga opsional. Modul QR tidak
diperkecil otomatis. Simpan pengaturan untuk memakainya lagi. Kertas kontinu
memakai feed manual 0–8/default 3. Kertas bercelah memerlukan dukungan TSPL
atau raster ESC/POS dengan `GS FF` yang sudah dikonfirmasi pada unit dan
media yang dipakai. Pengaturan mode dan kalibrasi berada pada printer.

Mulai dengan satu label dan periksa kertas serta hasil pindai. QR membutuhkan
scanner 2D; scanner 1D tidak otomatis dapat membacanya. Barcode lama tetap dapat
digunakan. Identitas QR tetap setelah nama/SKU/harga berubah. Dimensi preview
bukan bukti ukuran cetakan fisik yang terkalibrasi.

**Data terkirim** belum membuktikan kertas keluar. Hasil gagal/ambigu tidak
dikirim ulang otomatis. Periksa printer sebelum memilih pekerjaan baru karena
dapat menghasilkan salinan tambahan. Label tidak mengubah stok, HPP, pembayaran
atau membuat transaksi penjualan.

## English

Open Inventory as Warehouse or Owner, select a product, then **Product QR labels**.
Connect and save a printer if needed. Select the command language supported by
the printer/manufacturer guide. Label settings are separate from receipts.

Enter width/height, offsets, QR module size and 1–100 copies; the current retail
price is optional. Preview checks the content, count, dimensions and media
including feed/gap. Increase media size or reduce offsets/optional price if it
does not fit. QR modules are never automatically shrunk. Save settings to reuse
them. Continuous paper keeps manual feed 0–8/default 3. Gap media requires
confirmed TSPL or ESC/POS raster with `GS FF` support for the printer and
stock. Printer mode and calibration are managed on the device.

Start with one label and check the paper and scan result. QR requires a 2D scanner;
a 1D scanner does not automatically support it. Existing barcodes still work. The
QR identity survives name/SKU/price edits. Preview dimensions do not prove that
the physical printer is calibrated.

**Data sent** does not prove paper delivery. Failed/unknown delivery never retries
automatically. Inspect the printer before creating a new label job, which can
produce additional copies. Labels do not change stock, COGS or payments, and do
not create a sale.
