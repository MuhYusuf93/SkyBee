# M5.16.4 · Regresi dan kesiapan rilis internal · CLOSED

Baseline `8205e64`, aplikasi `0.5.16+78 / V84` dari `03ff3d1`. Commit
`8205e64` dari Pemilik disinkronkan dengan fast-forward. Batas rilis
tetap internal. Paket mandiri +78 saat ini menjadi pembanding.

| Tahap | Risiko | Cakupan dan bukti awal | Gerbang aktif |
| --- | --- | --- | --- |
| A | P0 · Uang, stok dan idempotensi | Oracle eksak Windows, Chromium dan SQLCipher di tiga perangkat. Uji seeded pembagian, jurnal, laporan dan checkout sesudah restore. | Lulus pada fixture. |
| B | P1 · Lease ekspor CSV panjang | Checkout dan backup berlangsung sebelum CSV selesai. Snapshot tetap konsisten. | Fungsi overlap lulus pada sampel tercatat. P95 overlap dan permintaan yang dimulai tepat saat penyalinan belum ditetapkan. |
| C | P0 · Backup dan pemulihan | Restore Aman/Sederhana, arsip salah dan checkout sesudah restore diuji. Bukti Windows untuk tenggat, penjadwalan dan retensi. | Lulus pada cakupan fixture yang tercatat. |
| D | P0/P1 · Otorisasi dan rilis | Role, penolakan akses, pencabutan Gudang serta jendela privat diuji. | Bukti suite dan perangkat terarah. |
| E | P1 · Perangkat dan LAN | DV8910, Realme C11 dan Poco F6 memakai paket integrasi. LAN fisik DV8910 Host dan Realme Gudang. | Regresi otomatis lulus pada cakupan tercatat. Soak ditunda Pemilik. |
| F1 | P1 · Dokumen preset | PDF lokal ID/EN dari dua entrypoint. | Sumber preset, file dan unduhan Chromium offline terverifikasi. |
| F2 | Aksesibilitas | Tujuh titik semantik di Poco F6 dan regresi asersi ukuran/kemasan lulus sesudah perbaikan. | Pemilik mengecualikan partisipasi manual TalkBack tambahan. Bukti ucapan aktual dipertahankan terpisah. |
| F3 | P1 · Barcode pada media bercelah | Pada 50 × 40 mm kamera mendekode Code128. Satu pekerjaan menghasilkan duplikat dan alarm. Pada kandidat 42 × 32 mm barcode belum melewati bilah sobek. | Regresi software lulus. Uji fisik serta penyempurnaan kompatibilitas ditunda `DEFERRED_BY_OWNER`. [Serah terima printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md). |
| G | P0/P1 · Instalasi, migrasi dan paket | Skema tetap V84. Build lokal memeriksa tiga ABI, alignment dan tanda tangan. | Satu pemasangan mandiri +79 in-place lulus setelah penutupan. [Bukti](evidence/m5164/rollout-poco-79.json). |
| H | Bukti dan penutupan | Matriks, bukti historis, hasil baru dan pengecualian Pemilik dicatat. | Gerbang yang diwajibkan selesai. M5.16.4 dan M5.16 ditutup. |

Pemilik menunda soak mandiri 2 jam dan M5.5 satu sif 8 jam. Keduanya
`DEFERRED_BY_OWNER` dan bukan gerbang penutupan. Bukti sif M5.5 tetap
belum terverifikasi. Uji manual fitur dibatasi ke Poco F6. M5.17, M5.18
dan M6 belum dimulai.

Pada keputusan penutupan, Pemilik menunda seluruh uji dan penyempurnaan
printer fisik yang tersisa. Catatan di bawah mempertahankan hasil pada
saat masing-masing uji dijalankan, termasuk percobaan yang gagal. Tidak
ada uji fisik tambahan pada pekerjaan penutupan ini.

Pemilik mengonfirmasi printer adalah Iware MP-581RL yang sama dan pernah
mencetak label gap dalam operasional toko melalui OpenLabel. Bidang putih
media pada pengujian awal 50 × 40 mm, gap 2 mm dan margin liner 1 mm tiap sisi.
Tangkapan layar pengaturan OpenLabel menunjukkan RPP02N, ESC1, Gap,
203 DPI dan satu kolom untuk template lama 40 × 33 mm. Offset template
lama horizontal +7,5 mm dan vertikal −3 mm. Pemilik kemudian mengonfirmasi
bahwa OpenLabel berhasil dengan gulungan yang berbeda dari gulungan 50 × 40
mm yang diuji saat ini. Data isi label tidak disalin ke repositori.
Dukungan registrasi untuk gulungan 50 × 40 mm dan mode firmware aktif masih
memerlukan bukti langsung.

Pemilik memilih gulungan dengan bidang putih 42 × 32 mm, celah 2 mm,
dan liner 44 mm sebagai kandidat penerimaan. Pada OpenLabel, templat
40 × 35 mm dengan offset horizontal +7,5 mm dan vertikal −1 mm
menghasilkan beberapa salinan yang tidak bergeser menurut Pemilik.
Pengaturan pembanding menunjukkan ESC1, Gap, 203 DPI, 0°, satu kolom,
dan potong setelah mencetak. Foto menunjukkan gambar berada dalam
bidang label dan celah terlihat pada bilah sobek. Ukuran templat dan
offset adalah pengaturan OpenLabel. Profil uji SkyBee memakai ukuran
bidang putih hasil ukur dan akhir label ESC/POS `GS FF`.
[Bukti pembanding](evidence/m5164/openlabel-esc1-protocol.json).

OpenLabel menampilkan ESC1 sebagai profil RPP02N setelah unit dihidupkan
kembali. Menu pemilihan profil juga menampilkan TSPL, ESC2 dan CPCL.
Daftar profil OpenLabel tidak melaporkan mode firmware aktif.

Iware menunjukkan mode label dan struk untuk MP-581RL. Halaman produk
dan referensi Rongta untuk RPP02N menyebut ESC/POS, area 48 mm, dan
varian dengan deteksi black mark. Referensi tersebut tidak menetapkan
firmware unit Iware atau perintah registrasi gap. Daftar OpenLabel
menyebut ESC, CPCL dan TSPL sebagai pilihan berbeda. Uji identitas ESC/POS
menggunakan `GS I` dan tidak menulis konfigurasi. Jawaban identitas,
bila tersedia, hanya membuktikan dukungan kueri tersebut. Tidak ada
perintah vendor tanpa bukti, pergantian mode, kalibrasi atau reset.
[Panduan mode Iware](https://www.youtube.com/watch?v=iIR4MUJqGHk) ·
[FAQ Iware](https://iware.id/faq) ·
[Rongta RPP02N](https://www.rongtatech.com/rpp02n-58mm-thermal-mobile-printer-mini_p32.html) ·
[OpenLabel](https://play.google.com/store/apps/details?id=com.jancsinn.label) ·
[Epson GS I](https://download4.epson.biz/sec_pubs/pos/reference_en/escpos/gs_ci.html).

Poco F6 membuka koneksi Bluetooth Classic SPP ke satu perangkat bernama
RPP02N yang sudah berpasangan. Kueri `GS I` versi dan model belum
menghasilkan respons identitas yang dapat divalidasi. Status uji probe
menyatakan operasi fixture selesai, sementara identitas firmware dan
registrasi gap masih belum terverifikasi. Tidak ada data cetak yang
dikirim. [Bukti probe identitas](evidence/m5164/identity-poco.json).

Foto Pemilik sebelum dan sesudah satu tekanan tombol kertas menunjukkan
satu gap menjadi terlihat di atas bilah sobek dan sebagian bidang putih
berikutnya ikut keluar tanpa cetakan. Perpindahan ini menunjukkan hasil
FEED pada media terpasang. Posisi awal cetak terhadap printhead dan
registrasi otomatis antar pekerjaan belum dapat ditetapkan dari foto.

Pemilik menempatkan gap tepat di bilah sobek. Preflight raster pertama
menolak modul tiga dot sebelum koneksi atau pengiriman karena tidak muat.
Fixture kedua menghitung modul utuh dua dot, memeriksa dekode native yang
tepat, lalu mengirim satu raster ESC/POS `GS v 0` setinggi 80 dot lewat
Bluetooth. Tidak ada perintah feed tambahan, perubahan pengaturan atau
pengiriman ulang. Pemilik awalnya melaporkan hanya setengah barcode
terlihat. Satu tekanan FEED memperlihatkan seluruh barcode dari job yang
sama, di dalam bidang putih. Dekoder independen membaca `0012345678901`
sebagai Code128 dari foto tersebut. Registrasi antarlabel masih memerlukan
uji dari antrean pada pitch 42 mm.
[Bukti pengiriman Poco](evidence/m5164/esc-raster-poco.json) ·
[Dekode foto](evidence/m5164/esc-raster-photo.json).

Pada uji fisik TSPL pertama, fixture mengirim satu job dan Pemilik
melaporkan printer terus mengeluarkan media. Foto memperlihatkan
karakter rusak pada beberapa label, konsisten dengan raster yang
tidak diterjemahkan sebagai gambar. Respons status `00` hanya
membuktikan respons terhadap kueri. Respons tersebut tidak membuktikan
interpretasi seluruh dokumen TSPL. Encoder saat itu memakai `GAP 2,0`,
yang berarti dua inci. Satuan diperbaiki secara eksplisit tanpa menganggap
kesalahan itu sebagai satu-satunya penyebab hasil. Fixture dihentikan.
Pemilik melepas gulungan karena label hampir habis. Tidak ada pengulangan
otomatis atau pekerjaan tiga label. Pemilik kemudian mengklarifikasi
bahwa uji eksperimental boleh dilanjutkan pada kertas termal kontinu.
Pada saat percobaan, gerbang fisik F3 masih diwajibkan.
[Bukti uji fisik TSPL](evidence/m5164/tspl-gap-unitless-poco.json) ·
[Sintaks GAP TSC](https://www.ers-online.co.uk/files/products/files/ers_tspl_tspl2_programming_april21.pdf#page=15).

Profil TSPL gap dapat menyatakan lebar raster terpisah. Pada profil
contoh, `SIZE` 50 × 40 mm dan `GAP 2 mm,0 mm` mendeskripsikan media.
Raster 384 dot (48 mm nominal) tetap di dalam batas printhead. Tanpa
lebar area cetak yang diisi, validator lama tetap menolak raster 400 dot
pada printhead 384 dot. Uji host membandingkan byte raster dengan preview,
memeriksa 10 modul ruang putih Code128 di kedua sisi, serta menolak
profil yang melampaui lebar media, jalur media atau printhead. Hasil
fisik tetap bergantung pada origin koordinat dan registrasi media unit.

Percobaan terbatas memakai raster ESC/POS panjang tetap pada satu label
yang diselaraskan manual. Antrean fixture mengirim 320 baris bidang putih
dan 16 baris kosong setelahnya, tanpa perubahan mode. Foto memperlihatkan
nama uji dan barcode seluruhnya di bidang putih. Dekoder foto membaca
`0012345678998` sebagai Code128. Pemilik melaporkan alarm, dan gap akhir
belum tampak pada bilah sobek. Kamera Poco F6 tetap belum memindai kode
sebelum waktu habis. Pangkal alarm belum diketahui. Uji dihentikan sebelum
tiga label. Dukungan langkah tetap eksperimental ditarik dari kandidat.
Pemilik mengonfirmasi gulungan telah diselaraskan kembali. Buku manual
unit hilang. [Hasil uji fisik](evidence/m5164/esc-fixed-pitch-trial-poco.json).

Windows membaca antarmuka USB kelas printer sebagai `PYN-58L`, VID
`0483`, PID `5720`, revisi perangkat USB `0200`. IEEE 1284 dari unit
melaporkan `COMMAND SET:TSC/ESC/POS`. Ini bukti langsung daftar bahasa
unit melalui USB. Nomor revisi deskriptor bukan versi firmware.
Penyelidikan arsip resmi Iware menemukan paket label dan struk terpisah
untuk 581RL. Pengiriman kueri model TSPL `~!T` lewat USB selesai, tetapi
respons habis waktu. Protokol aktif dan dukungan GAP di Bluetooth masih
perlu diperiksa. Pemeriksaan USB tidak mencetak atau memasang driver.
[Identitas USB](evidence/m5164/iware-usb-identity.json) ·
[Kueri TSPL](evidence/m5164/iware-tspl-query.json) ·
[Folder resmi Iware 581RL](https://drive.google.com/drive/folders/1Fs2w_YukCFuYp4JT4t9V2ouKaXBg6DI3) ·
[Referensi identitas IEEE 1284](https://learn.microsoft.com/en-us/windows-hardware/drivers/ddi/usbprint/ni-usbprint-ioctl_usbprint_get_1284_id).

Setelah OpenLabel terputus, kueri status TSPL `ESC ! ?` di Bluetooth
Classic dari Poco F6 menerima `00`. Manual pemrograman TSC mendefinisikan
respons ini sebagai printer siap. Kueri ini tidak mengubah mode printer.
[Bukti status Bluetooth](evidence/m5164/iware-tspl-bluetooth.json) ·
[Referensi status TSPL](https://device.report/m/f21e1cc8c532dfa7d3838ac4677bfd4b438f37282bd5460b0292b179a72fdec7_optim.pdf#page=98).

APK OpenLabel 4.6.3 yang terpasang di Poco F6 diperiksa secara statis.
Pemeriksaan dibatasi pada APK paket aplikasi. Jalur ESC1 mengemas gambar
sebagai raster ESC/POS `GS v 0` dan menutup pekerjaan label dengan
`GS FF` (`1D 0C`). Pengaturan ukuran celah pada jalur ini tersimpan di
aplikasi dan tidak mengirim perintah kalibrasi. Temuan ini menjelaskan
perbedaan dari percobaan SkyBee yang hanya mengandalkan panjang raster.
Menu perangkat OpenLabel menampilkan profil ESC1 dan tindakan Tes Model.
Menu tersebut tidak menampilkan mode yang sedang aktif pada firmware.
Dokumentasi printer ESC/POS lain menerangkan fungsi akhir label yang
sepadan. Bukti langsung kemampuan sensor tetap berasal dari unit Iware.
[Bukti jalur ESC1](evidence/m5164/openlabel-esc1-protocol.json) ·
[Referensi akhir label ESC/POS](https://www.citizen-systems.com/resource/support/Mobile/Command_Reference/CMP-20_ESC_ComMan.pdf#page=36).

Pada kertas termal kontinu yang dikonfirmasi Pemilik, Poco F6 mengirim
satu raster 64 baris dan perintah feed tetap 96 dot tanpa pencarian celah.
Dua percobaan preflight berhenti sebelum transfer karena ukuran input
dekoder dan batas paket Bluetooth. Foto Pemilik memperlihatkan satu
barcode di bilah sobek. Dekoder independen membaca Code128 `0015162408`
dari bagian yang terlihat. Posisi akhir sensor gap belum tercakup.
[Bukti pada kertas kontinu](evidence/m5164/continuous-raster-poco.json).

SkyBee memisahkan jalur raster ESC/POS bercelah dari struk dan media
kontinu. Profil label meminta konfirmasi printer serta media. Raster
berhenti sesudah isi label sehingga sensor dapat memajukan sisa label.
Satu `GS FF` menutup setiap salinan tanpa perintah pindah mode, kalibrasi,
potong, atau feed tetap. TSPL tetap memakai halaman berukuran fisik.

Setelah Pemilik mengonfirmasi media 50 × 40 mm dengan celah 2 mm,
Poco F6 mengirim satu pekerjaan dari antrean label. Nama uji dan garis
barcode terlihat pada label putih tanpa alarm. Kamera Poco F6 membaca
Code128 `0015162432` secara eksak dan kode merujuk ke satu produk fixture.
Foto pertama memperlihatkan bilah sobek menutupi sebagian barcode.
Foto berikutnya memperlihatkan dua barcode pada satu label, setelah
Pemilik menggeser media secara manual ke celah. Pemilik mendengar alarm
dan mengonfirmasi tombol FEED belum ditekan sebelum duplikat terlihat.
Runner mencatat satu job dengan satu salinan. Fixture tersebut memanggil
antrean sekali. Penyebab duplikat pada printer masih perlu diidentifikasi.
Posisi keluaran dan jumlah cetakan gagal. Uji tiga salinan ditahan.
Tidak ada penjualan, mutasi stok, atau jurnal yang tercatat.
[Bukti satu label dan kamera](evidence/m5164/esc-gap-single-poco.json).

Pada gulungan kandidat 42 × 32 mm, Pemilik mengonfirmasi media terpasang,
OpenLabel terputus, dan printer siaga. Fixture berisolasi pada Poco F6
mengirim satu Code128 sintetis `0015162468` melalui antrean. Foto Pemilik
memperlihatkan label uji masih tertahan di bilah sobek dengan sebagian
tinggi barcode tertutup. Pemindaian kamera melewati tenggat 180 detik.
Posisi penghentian gagal, batas dan margin barcode belum terverifikasi,
dan pekerjaan tiga salinan tidak dijalankan. Sidik jari paket yang
dilindungi cocok. Hasil OpenLabel tetap menjadi pembanding pada media sama.

Pemilik mempertahankan 203 DPI setelah meninjau opsi 300 DPI. Referensi
MP-581RL dan pengujian OpenLabel yang berhasil sama-sama menunjukkan
203 DPI. Lebar 42 mm memerlukan 336 dot pada 8 dot/mm, sedangkan raster
300 DPI memerlukan sekitar 496 dot. Raster 300 DPI tidak dikirim.
Panjang raster, penempatan, dan perintah akhir pekerjaan tetap menjadi
perbedaan yang perlu diuji pada 203 DPI.
[Bukti kandidat](evidence/m5164/esc-gap-42x32-single-poco.json) ·
[Spesifikasi MP-581RL](https://mxkomputerjogja.com/iware-mp581rl-printer-thermal-barcode-resi-struk-kasir-58mm-usb-bluetooth/).

Pada kertas termal kontinu yang dikonfirmasi Pemilik, fixture kemudian
mengirim satu pekerjaan raster sepanjang 272 baris (pitch nominal
34 mm) dari Poco F6 pada 203 DPI. Pengiriman memakai perintah raster
saja. Barcode terlihat utuh di atas bilah sobek. Bagian atas foto awal
terbaca sebagai kode dari uji lama. Kedua barcode pada foto berikutnya
terbaca sebagai kode uji baru `0015162472`. Pemilik mengonfirmasi bahwa
keluaran kedua terjadi tanpa menekan FEED. Duplikasi dapat direproduksi
tanpa perintah akhir label `GS FF`. Jarak maju aktual tidak diukur.
[Bukti pitch kontinu](evidence/m5164/continuous-pitch-poco.json).

Enam uji JVM `BluetoothPrinterIo` lulus. Model link mengonfirmasi data
biner terkirim sekali serta kondisi putus atau interupsi tidak memicu
pengiriman ulang. Hasil ini memeriksa writer SkyBee dan belum mengukur
data pada radio Bluetooth atau mengidentifikasi penyebab duplikasi.

Pada satu uji lanjutan di Poco F6, Pemilik mengonfirmasi termal kontinu
dan OpenLabel terputus. Fixture mempertahankan koneksi Bluetooth tanpa
pengiriman tambahan selama 40 detik setelah satu raster dengan geometri
yang sama. Koneksi masih aktif saat diperiksa sebelum ditutup. Barcode
baru `0015162476` terlihat utuh dan terdekode eksak dari foto. Barcode
di atasnya terdekode sebagai `0015162472` dari uji sebelumnya. Pemilik
mengonfirmasi satu keluaran baru tanpa alarm atau feed tambahan setelah
koneksi ditutup. Kode sintetis berbeda, sehingga hasil ini belum dapat
mengisolasi jeda koneksi sebagai penyebab. Ukuran maju fisik dan registrasi
celah belum terverifikasi. Data paket yang dilindungi cocok.
[Bukti penahanan koneksi](evidence/m5164/continuous-hold-link-poco.json).

Jalur ESC1 OpenLabel mengodekan seluruh tinggi bitmap dalam strip
`GS v 0`, menggabungkan strip dan akhir label `GS FF` dalam satu
pengiriman per halaman, lalu mempertahankan koneksi. Encoder label
SkyBee saat ini mengirim strip 24 baris hanya sampai batas konten
sebelum `GS FF`. Ukuran bitmap aktual OpenLabel di radio dan peran
pengaturan potong pada Iware belum terverifikasi. Uji termal kontinu
tidak memakai `GS FF` atau perintah potong.

Dekode native Code128 sebelumnya lulus dengan raster sintetis 400 dot
pada [DV8910](evidence/m5164/gap-raster-dv.json),
[Realme C11](evidence/m5164/gap-raster-realme.json), dan
[Poco F6](evidence/m5164/gap-raster-poco.json). Setiap uji juga
memverifikasi pelepasan `FLAG_SECURE` saat jendela fixture tetap fokus
dan kecocokan sidik jari paket terlindungi. Uji host tambahan mencakup
renderer label, onboarding, dan Wi-Fi Direct dengan 22 tes lulus.
Dekode membaca raster secara langsung, tanpa kamera atau Bluetooth.

Sesudah lebar cetak dipisahkan, ketiga perangkat lulus rangkaian 13 tes
yang mencakup dekode raster Code128 384 dot untuk halaman TSPL 50 × 40 mm
dan gap 2 mm, semantik tujuh titik, serta jendela privat. Nilai stay-awake
sementara DV8910 kembali terbaca `0`. [DV8910](evidence/m5164/refinement-dv.json) ·
[Realme C11](evidence/m5164/refinement-realme.json) ·
[Poco F6](evidence/m5164/refinement-poco.json).

Pada host Windows, 33 tes terarah lulus untuk onboarding, formulir label,
renderer, serta antrean dan preferensi backup label. Uji UI tambahan
dalam bahasa Indonesia menyimpan lebar fisik 50 mm dan area cetak 48 mm;
pratinjau terukur 384 dot. Uji UI bahasa Inggris juga lulus. `flutter analyze`
bersih. Format JSON profil bertambah opsional tanpa migrasi V84 dan
profil lama tetap melalui jalur validasi awal.

Pada eksperimen langkah tetap, 27 tes Windows lulus. DV8910 dan Realme C11
mencocokkan 336 baris raster ESC/POS dengan gambar TSPL yang didekode,
termasuk 16 baris kosong untuk gap. Hasil otomatis ini tetap historis untuk
eksperimen.
[DV8910](evidence/m5164/fixed-pitch-dv.json) ·
[Realme C11](evidence/m5164/fixed-pitch-realme.json).

Sesudah memperbaiki satuan, 29 tes Windows lulus untuk renderer, frame,
encoder dan feed. Ketiga perangkat menguji `GAP 2 mm,0 mm` dan mendekode
Code128 dari raster 384 dot, tanpa akses printer. DV8910 mengembalikan
stay-awake ke nilai `0`. Sidik jari data paket mandiri dan paket biasa
pada Poco F6 tetap cocok. Chromium merender pratinjau TSPL 384 × 320 dan
memverifikasi perintah gap metrik tanpa akses printer.
[DV8910](evidence/m5164/metric-gap-dv.json) ·
[Realme C11](evidence/m5164/metric-gap-realme.json) ·
[Poco F6](evidence/m5164/metric-gap-poco.json) ·
[Chromium](evidence/m5164/web-label-renderer.json).

Untuk perubahan raster ESC/POS bercelah, 46 tes Windows lulus termasuk
validasi lebar, pratinjau ID/EN, reset konfirmasi saat protokol berubah,
antrean, feed, dan framing. `flutter analyze --no-pub` bersih. Chromium
memeriksa pratinjau 384 × 320, perintah gap TSPL dan akhir label ESC/POS.
DV8910 dan Poco F6 mendekode raster dari kedua jalur tanpa menggunakan
printer. Pengaturan stay-awake DV8910 kembali `0`. Saat Realme C11
tersedia kembali, tiga tes pada APK integrasi ARM32 +79 lulus, mencakup
framing dan dekode kedua protokol serta pelepasan jendela privat.
Build 84,57 detik, runner dengan verifikasi 117,47 detik dan tes di
perangkat sekitar 12 detik. APK fixture terdahulu dipulihkan dalam UID
yang sama dan 1.263 sidik jari berkas cocok. Ketiga perangkat menguji
sumber aplikasi `1f62701` dengan skema kandidat V84. Perubahan setelah
sumber itu terbatas pada fixture dan dokumentasi.
[Chromium](evidence/m5164/web-esc-gap-label-renderer.json) ·
[DV8910](evidence/m5164/esc-gap-dry-dv.json) ·
[Realme C11](evidence/m5164/esc-gap-dry-realme.json) ·
[Poco F6](evidence/m5164/esc-gap-dry-poco.json).

Pada penutupan, `flutter analyze --no-pub` kembali bersih. Sebanyak 31
tes host baru dijalankan ulang pada oracle toko, PDF preset, framing
dokumen dan antrean cetak. Generator PDF cocok untuk kedua bahasa.
Bukti impor, ekspor, pemulihan, LAN, akses dan perangkat dipakai ulang
sesuai cakupan. Tidak ada perubahan baru pada aplikasi, skema atau
dependensi yang mengharuskan pengulangan suite historis secara penuh.

## A · Oracle toko sintetis

`m5164_store_oracle.dart` menjalankan penerimaan 10 × Rp6.000 atas utang
pemasok, penjualan 4 × Rp10.000 dengan pembayaran Rp15.000 tunai dan
Rp5.000 transfer, sisa kasbon Rp20.000, pelunasan Rp8.000, retur layak
jual satu unit dan pengeluaran satu unit rusak. Hasil yang diperiksa
mencakup omzet Rp30.000, HPP Rp18.000, laba kotor Rp12.000, rugi stok
Rp6.000, hasil usaha Rp6.000, kasbon Rp2.000, utang pemasok Rp60.000,
enam unit senilai Rp36.000, tunai Rp23.000 dan transfer Rp5.000.
Fixture juga memeriksa retry checkout, pelunasan, retur dan pengeluaran,
jurnal seimbang, integritas dan FK, laporan operasional serta nilai CSV
laporan bisnis. PDF bisnis diperiksa sebagai keluaran dokumen pada
snapshot laporan yang sama. Windows dan Chromium lulus skenario eksak.

Uji host `m5164_store_oracle_test.dart` juga menjalankan 384 partisi retur
dengan seed `5164`. Pembagian pembanding memakai akumulasi sisa per unit.
Jumlah seluruh retur sama dengan nilai asal. Bukti ini menguji pembagian
integer dan melengkapi oracle jurnal pada transaksi sebenarnya. Seed
`516401` menambah 384 variasi dana tunai/nontunai, pembulatan, kembalian,
kasbon, konversi kemasan, nilai stok residual dan penolakan unit berlebih.

## B · Lease CSV histori

Pada baseline +78, checkout yang diajukan setelah halaman CSV pertama
memerlukan 63,00 detik pada Poco F6 dan 58,58 detik pada Realme C11.
Antrean proses masing-masing 61,99 dan 57,63 detik. Percobaan DV8910
terputus sebelum marker akhir. Kandidat awal +79 melepas lease sumber
sesudah mengekspor salinan SQLCipher. Checkout pada fase penyusunan
berlangsung dalam 0,47 detik di DV8910 dan 1,15 detik di Poco F6.
Akumulasi lease laporan masih 8,33 dan 4,81 detik. Angka tersebut
mencakup penyalinan snapshot dan pemeriksaan otorisasi singkat. Uji ini
belum mengukur checkout yang diajukan saat penyalinan snapshot dimulai.
Koneksi USB Realme C11 terputus pada tahap kandidat. Satu sampel di
setiap perangkat tidak menetapkan p95. Ambang tetap mengikuti dokumen
M5.16.3. [Sampel teredaksi](evidence/m5164/csv-checkout-overlap.json).

Pada pengulangan tiga alur di DV8910, checkout commit ketika CSV sedang
disusun. Penjadwal lalu menangkap database yang memuat checkout tersebut.
Arsip selesai diverifikasi sebelum CSV siap. CSV tetap berisi snapshot
lama dengan 31.127 baris. Durasi checkout sampel ini 1,24 detik, di atas
angka gerbang 1,20 detik untuk ARM32. Ini satu sampel overlap, sehingga
bukan persentil penerimaan. CSV selesai dalam 131,28 detik dari pengajuan
ekspor. Jadwal cadangan memakai waktu sintetis dan arsip SQLCipher nyata
tanpa koneksi Drive. [Bukti DV8910](evidence/m5164/csv-backup-dv.json).

## C–E · Restore, akses dan perangkat

Suite host lanjutan meliputi M5.16.1, M5.16.2, otorisasi, LAN dan
empat suite label. Sebanyak 71 tes lulus. Audit Windows mencakup
kegagalan dan retry checkout, pemisahan akses, konflik LAN, migrasi serta
validasi encoder, media dan antrean label. Bukti LAN ini memakai fixture
sintetis dan tidak membuktikan satu sif perangkat fisik.
Suite host tambahan untuk metadata, retensi, pemulihan upload, staging
impor dan workflow lulus 29 tes. Provenance 106 berkas vendor KDF dan
lisensi APK cocok. Audit generator lokalisasi lulus 18 tes.

DV8910 (AX810, DV8947-KIX, Android 11) mengalami SIGSEGV pada percobaan
profile oracle lengkap. Ulang debug ARM32 berhasil melewati oracle,
pembatalan/galat I/O/penguncian ekspor, penolakan arsip salah dan
verifikasi fakta sesudah restore Aman serta Sederhana. Checkout setelah
restore menolak fixture yang tidak memberi komposisi laci. Koreksi
uji memasok komposisi tunai yang sesuai kontrak. Fixture retry terjaga,
UID tetap, dan kamera CCTV bukan bagian pengujian. Nilai stay-awake
sementara pada uji debug dikembalikan dan terbaca `0`.
Ulang akhir lulus, termasuk checkout setelah restore. [Bukti DV8910](evidence/m5164/restore-dv.json).

Realme C11 menyelesaikan pengukuran baseline. USB sempat terputus pada
pengujian kandidat awal dan tersedia lagi untuk pengulangan terarah.
Checkout overlap selesai dalam 1,116 detik. Arsip otomatis terverifikasi
sementara CSV masih disusun. Uji kinerja sesudah beban, 20 sampel per
metrik, lulus. P95 barcode 450,849 ms, Quick 433,480 ms, Scoped
415,754 ms, checkout 740,140 ms, penerimaan 599,220 ms dan umpan balik
182,722 ms. [Overlap](evidence/m5164/csv-backup-realme.json) ·
[Distribusi](evidence/m5164/checkout-realme.json). Oracle native dan
checkout setelah restore kedua mode juga lulus. [Bukti restore](evidence/m5164/restore-realme.json).

Poco F6 menyelesaikan overlap CSV kandidat awal. Paket manual terisolasi
terpasang dan membuka onboarding. Hash berkas paket biasa dan paket
mandiri yang diperiksa runner sama sebelum dan sesudah pemasangan fixture.
Oracle, penolakan dua arsip, tiga jalur kegagalan CSV, kedua moda restore
dan checkout setelah restore lulus. [Bukti restore Poco](evidence/m5164/restore-poco.json).

Uji fisik LAN DV8910–Realme memakai dua paket integrasi dengan peran
Host/Pemilik dan klien Gudang. Percobaan pertama berhenti pada relay
ADB sebelum undangan tersedia. Setelah memperbaiki penerusan kode
keluar ADB, percobaan kedua ditolak oleh pemeriksaan foreground Host.
Fixture berikutnya menampilkan jendela tes dan memeriksa fokus sebelum
memulai host. Uji lulus pada DV8910 sebagai Host dan Realme C11 sebagai
Gudang. Retry sesudah hilang respons mempertahankan satu penerimaan.
Setelah checkout, Gudang membaca enam unit dengan nilai stok Host
Rp18.000. Pencabutan akses menolak pembacaan berikutnya.
[Bukti tahap LAN](evidence/m5164/lan-dv-realme.json).

## G · Artefak dan pemasangan

Paket mandiri internal +79 dibangun dalam mode debug sesuai guard repo.
Pemeriksaan lokal cocok untuk `com.example.kasir_app.skybee`, versi,
sertifikat pengembangan yang telah dipakai, tiga ABI, alignment ZIP
16 KiB, alignment segmen ELF 16 KiB dan byte PDF bawaan. Guard mandiri
menolak mode profile dan release. Paket +78 yang telah diaudit menjadi
pembanding sebelum pembaruan mandiri Poco F6.
[Bukti APK mandiri](evidence/m5164/standalone-apk.json).

Build release biasa sempat gagal karena registrant yang dipakai ulang
setelah build integrasi. Ulang setelah membangkitkan registrant rilis
berhasil, termasuk sesudah perbaikan form dan kedua jalur label bercelah.
`com.example.kasir_app` release memakai konfigurasi signing internal,
berisi tiga ABI dan memenuhi pemeriksaan ZIP, ELF serta PDF yang sama.
Kedua APK diaudit dari sumber aplikasi `1f62701`. Tidak ada pemasangan
APK biasa. Pemeriksaan alignment
mengikuti [panduan Android](https://developer.android.com/guide/practices/page-sizes).
[Bukti APK biasa](evidence/m5164/ordinary-apk.json).

Setelah penutupan resmi `aebd614`, APK mandiri +79 yang telah diaudit
dipasang satu kali dengan penggantian in-place di Poco F6. Checkpoint
lokal database SQLCipher beserta sidecar yang tersedia terverifikasi
sebelum pemasangan. Paket, sertifikat, UID dan 162 sidik jari berkas
sebelum startup cocok. Startup Kasir berhasil, audit mencocokkan fakta
222 tabel, foreign key valid dan `quick_check` bernilai `ok`. Skema
tetap V84 sehingga tidak diperlukan migrasi. Paket biasa tetap cocok
identitas dan enam sidik jari berkasnya. Checkpoint privat tetap lokal.
[Bukti pemasangan](evidence/m5164/rollout-poco-79.json).

## F1 · PDF preset

`store_mode_pdf_catalog.dart` membaca ARB, `StoreProfileValues.defaults`,
nilai pembanding historis, dan default dari modul Keuangan/Laporan/
Analitik/Investor. Keputusan independen diberi status tersendiri.
`generate_store_mode_pdf.py` membangun dua PDF deterministik, masing-masing
61 baris, empat mode dan lima halaman, beserta salinan tertanam untuk Web.
Audit lanjutan memisahkan default aset/pinjaman dari default transaksi
keuangan manual dan mencantumkan Pencarian Mendalam serta distribusi Investor.
`--check` memverifikasi kesegaran keduanya. Teks setiap halaman berhasil
diekstrak dan 10 halaman diperiksa visual dengan Poppler. Sumber website
historis tetap tersedia untuk pemeliharaan repo.

Android memakai URI `content://` sementara dengan izin baca terbatas.
Tanpa penampil, pengguna dapat memilih simpan lokal. Web memakai bytes
tertanam sehingga permintaan download pertama dari aplikasi yang sudah
dimuat tidak membutuhkan jaringan. Pada Windows, tindakan memakai asosiasi
PDF sistem. Repo menyediakan uji Windows host dan belum memiliki runner
aplikasi Windows.

Sebanyak 16 tes host tambahan lulus untuk empat preset, reset,
simulasi, dan regresi hierarki pengaturan serta pintasan kasir.

## F2 · TalkBack pada Poco F6

Pemilik mengonfirmasi TalkBack aktif. Bilah navigasi Tombol dan fokus
aksesibilitas berwarna hijau pada pilihan bahasa ID dan tombol
**Bandingkan mode operasional** terlihat saat onboarding fixture. UI
hierarchy mengenali tombol dengan label benar, aktif dan dapat difokuskan.
Tangkapan fokus belum menampilkan teks overlay ucapan. ADB menolak
injeksi input keyboard dan sentuhan karena
izin `INJECT_EVENTS`. Pengujian meminta bantuan Pemilik hanya untuk
aksi yang tidak bisa diotomatisasi dengan izin perangkat yang tersedia.
Aktivasi tombol memunculkan pemilih aplikasi Android dengan
`ACTION_VIEW`, MIME `application/pdf`, dan URI FileProvider paket
integrasi. Tampilan dokumen setelah memilih penampil dan ucapan nyata
terbukti sebagian. Pemilik mendengar “penyiapan disembunyikan saat
popup aktif” ketika tombol membuka pemilih Android, lalu “memuat” pada
Firefox. Hierarki aksesibilitas Firefox memperlihatkan judul Indonesia,
teks bagian dan halaman. Ucapan sesudah “memuat” belum dapat dipastikan
karena lingkungan Pemilik ramai. Overlay ucapan belum teramati.
Tombol Kembali mengembalikan penyiapan pada mode yang sama. Fokus hijau
berpindah ke judul **Penyiapan toko**, sehingga tombol perbandingan perlu
difokuskan kembali sebelum diaktifkan.

Atas permintaan Pemilik, navigasi lanjutan dijalankan dari fixture Flutter
yang memeriksa semantik saat TalkBack tetap aktif. Fixture menggerakkan
layar di dalam aplikasi dan tidak mengubah layanan aksesibilitas Android.
Tangkapan layar hanya dibuat ketika paket integrasi berada di depan.
Pengujian semantik dipisahkan dari verifikasi ucapan TalkBack yang aktual.
Percobaan otomatis pertama menjangkau enam titik semantik. Foto fixture
memperlihatkan indikator **Waiting for database access…** dan tombol
pembayaran nonaktif. Tes mengulang pencarian dan pembayaran sampai
commit. Asersi locale dan pencocokan label struk diperbaiki pada fixture
sesudah percobaan pertama. Overlay ucapan belum terlihat pada tangkapan.
Ulang otomatis mencapai ketujuh titik semantik dan memotret semuanya,
termasuk konfirmasi penjualan. Suite tetap gagal satu kasus karena
Flutter melaporkan `Expansible` meminta rebuild saat build. Penyebabnya
saat itu belum teridentifikasi. Tidak ada ANR atau crash. Paket integrasi dihentikan
oleh runner, dan fingerprint paket terlindungi tetap cocok.
[Bukti runner Poco](evidence/m5164/talkback-poco.json).

Pelacakan pada Poco F6 dengan TalkBack nonaktif mereproduksi asersi di
`ExpansionTile` panel `product-attributes`. Saat anak malas dibuat ulang,
`initiallyExpanded` memanggil controller yang masih memiliki listener
tile lama. Default panel sekarang ditetapkan saat memuat kebijakan form.
Controller mempertahankan pilihan saat panel dibuat ulang.
Poco F6 lulus 13 tes gabungan, termasuk penjualan pertama dan ketujuh
checkpoint semantik. TalkBack tetap nonaktif pada pengulangan.
[Bukti regresi Poco](evidence/m5164/refinement-poco.json).

Pemilik telah menonaktifkan TalkBack dan mengecualikan partisipasi
manual tambahan sebagai syarat penutupan. Ucapan TalkBack yang belum
teramati tetap belum terverifikasi. Pengulangan otomatis memverifikasi
perbaikan asersi Flutter secara terpisah.

## Cara reproduksi

- Host utama memakai `test/m5164_store_oracle_test.dart`,
  `test/m5164_store_mode_pdf_test.dart`, `test/m53_onboarding_widgets_test.dart`,
  `test/m5101_backup_scheduler_test.dart` dan `test/m51_report_export_test.dart`.
  Sebanyak 31 tes lulus. `flutter analyze --no-pub` bersih. Audit
  lokalisasi mempertahankan 245 ID R-series asli.
- Fixture Web `integration_test/m5164_store_oracle_web.dart` memakai flag
  `SKYBEE_M5164_WEB_FIXTURE=true`, penyimpanan browser terisolasi, dan
  server lokal. Hasil membandingkan salinan PDF yang tertanam dengan aset
  build. Dua bahasa dan oracle eksak lulus di Chromium. Setelah seluruh
  aplikasi dimuat, jaringan dinonaktifkan di browser fixture. Penekanan
  tombol mengunduh PDF ID yang identik dengan aset build.
  Jalankan `node tools/verify_m5164_web.mjs` sesudah build fixture lokal.
- Build native memakai `tools/test_android.ps1 -PrepareOnly`. Profil CSV
  memakai `integration_test/m5163_report_profile_test.dart` dengan
  `KASIR_M5164_CSV_OVERLAP=true`, `KASIR_PERFORMANCE_FIXTURE=true` dan
  `KASIR_FIXTURE_BACKGROUND_PAUSED=true`. Flag
  `KASIR_M5164_SCHEDULED_CSV_OVERLAP=true` menambah jalur backup otomatis
  dengan pembungkus Drive sintetis. Fixture V84 untuk oracle dan arsip
  memakai `integration_test/m5164_release_test.dart`.
- PDF menggunakan Flutter dan `reportlab==4.4.10`. Jalankan
  `python tools/generate_store_mode_pdf.py --check`. Berkas PDF memakai
  atribut Git biner agar nomor offset dan byte tetap identik antar host.

## Pekerjaan tertunda atas keputusan Pemilik

Registrasi dan terminasi label pada unit Iware belum terverifikasi.
Keluaran ganda, alarm, hasil uji raster dan kondisi media tersimpan di
[serah terima printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md). Milestone
printer terpisah dimulai setelah pengembangan karyawan, absensi dan
penggajian serta bahan baku dan resep produk. Kedua soak tetap
`DEFERRED_BY_OWNER`. Pemilik mengecualikan partisipasi manual TalkBack
lanjutan, dengan bukti observasi yang telah tercatat pada F2.
