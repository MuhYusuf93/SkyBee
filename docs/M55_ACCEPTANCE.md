# Acceptance M5.5 · 29 November 2026

## Konfigurasi dan sumber

Kampanye dilanjutkan atas instruksi pengguna setelah sesi 10 November
ditunda sebelum pairing fisik. HEAD masih `e57aa7b`, kandidat
`0.5.5+17`/skema 55 pada worktree yang sudah berisi implementasi M5.5.
Manifest sumber dan bukti kampanye ada di `build/m55-20261129/`.
Dokumen ini mempertahankan batas bukti kampanye sebelumnya pada STATUS.

| Perangkat | Target terverifikasi | Lingkup |
| --- | --- | --- |
| Poco F6 | 24069PC21G, API 36 | Host Android/Kasir serta suite kontrak SQLCipher |
| Realme C11 | RMX3231, API 30 | UI Gudang LAN dan audit persistensi |
| DV8910 | AX810, API 30 | Suite kontrak SQLCipher tambahan pada fixture sintetis |
| Acer | Flutter 3.44.7/Dart 3.12.2, Windows | Build, ADB dan pengumpulan bukti |

ADB eksplisit `C:/platform-tools/adb.exe` versi 37.0.1. Runner SDK
menggunakan SDK Android lokal dengan ADB
versi 37.0.0. Kedua binary diperiksa sebelum uji. Operasi native memakai
`tools/test_android.ps1`, flag isolasi, jeda worker dan `--no-uninstall`.
Tidak ada pemasangan paket operasional atau eksplorasi pada kampanye ini.

## Matriks bukti

| Skenario | Status kampanye |
| --- | --- |
| Kontrak Poco dengan SQLCipher | Lulus 6/6 dalam 4:29. Hash 1.492 entri awal cocok, runner selesai. |
| Kontrak DV8910 dengan SQLCipher | Lulus 6/6 dalam 7:02. Hash 1.347 entri awal cocok, runner selesai. |
| Pairing QR dua UI fisik | Lulus sampai baca katalog. UI Realme teramati Tersambung dengan M55 Synthetic Rice dan stok bebas 5/5. WAN masih terhubung. |
| Draft lokal tanpa menambah stok | Lulus pada UI. Pengguna mengonfirmasi draft 2 pcs mempertahankan stok 5, kemudian konfirmasi menjadi 7. Readback UI menemukan draft 2 pcs, biaya 1.000, dan stok bebas 7/7 sesudah commit. |
| WAN terputus dengan LAN tetap hidup | Lulus pembacaan stok 7 dan penerimaan 1 pcs menjadi 8 pada sesi pairing tetap. Dilaporkan pengguna, readback UI cocok. |
| Host latar belakang/terkunci tanpa USB | Gagal pada APK awal, lulus tes ulang sesudah foreground service. Poco di Home lalu terkunci satu menit, USB dilepas, tidak mengisi daya dan WAN putus. Pengguna mengonfirmasi penerimaan 1 pcs berhasil menjadi stok 10 selama Poco tetap terkunci. Ini uji singkat, bukan bukti satu sif/deep doze. |
| Checkout host dan receiving klien | Lulus pengamatan UI: draft disimpan pada stok 10, penjualan tunai 1 pcs di Poco menjadi 9, penolakan draft lama mempertahankan draft. Sesudah tinjau/simpan ulang dan konfirmasi, status Terkonfirmasi dan stok 10. Audit akhir dilanjutkan. |
| Pencabutan, reconnect, harga dan reservasi | Kontrak otomatis dan uji fisik dicatat terpisah. Probe Acer pada host LAN aktif memakai TLS 1.3 dan menolak permintaan asing tanpa identitas. |
| Integritas, biaya dan hasil operasi sesudah uji | Audit akhir Poco lulus: stok 10, nilai IDR 10.000, lima receipt unik, satu penolakan revisi, satu penjualan dan satu pembayaran. Integritas/FK, ledger, snapshot HPP dan alokasi pembayaran cocok. |
| Satu sif | Belum diuji; pengguna menunda ke waktu lain pada 29 November |

## Fixture UI kampanye

Paket `com.example.kasir_app.integration`, DB baru
`m5_acceptance_202611290155.db`, namespace workspace
`test-m51-202611290155`. APK `manual-ui.apk` dibangun melalui
runner dan diverifikasi paketnya. SHA256
`18c98cbc91bb26655d1178b66151bdf8df8e161226cb87db88c10619a935b2d8`.
Satu produk sintetis bernama `M55 Synthetic Rice`, stok awal 5,
harga jual IDR 20.000 dan biaya IDR 1.000/pcs. Seluruh penerimaan
manual pada skenario awal memakai biaya IDR 1.000/pcs agar audit kuantitas
dan nilai persediaan dapat dibandingkan dengan tepat.

Entry point `m55_lan_physical_audit_test.dart` memakai fixture bernama
yang sudah ada dan nilai harapan eksplisit. Pemeriksaan mencakup
integritas/FK, rekonsiliasi laporan, jurnal retry, dokumen posted,
atribusi Gudang, stok dan ledger serta jumlah penjualan/pembayaran.


## Hasil awal dan tes ulang

Analyzer awal menemukan getter `balanced` yang salah pada entry point audit
kampanye baru. Tipe hasil rekonsiliasi produksi memakai `consistent`.
Entry point diperbaiki dan `dart analyze` khusus file audit lulus.
Tidak ada perubahan aturan bisnis aplikasi pada perbaikan ini.

Suite Poco memakai TLS loopback dan persistensi SQLCipher asli. Enam
kasus meliputi draft/checkout, putus sebelum commit, respons hilang
sesudah commit/restart host, TLS/pencabutan/epoch, harga/reservasi,
serta backup/restore terenkripsi. Enam submit serentak untuk satu ID
mengembalikan satu hasil pada sampel 4.899 ms. Ini sampel debug loopback,
bukan ukuran latensi jaringan fisik.


Probe LAN `foreign-lan-probe.json` memeriksa penolakan sertifikat host oleh
trust store klien asing. Probe kedua sengaja membuka transport tanpa
kepercayaan sertifikat untuk mengirim permintaan katalog kosong tanpa
kredensial. Host menolaknya dengan batas otoritas sebelum membaca data
bisnis. Probe ini melengkapi pairing fisik dan tidak membawa token pairing.


Suite DV8910 lulus enam kasus pada SQLCipher. Sampel enam submit ID
yang sama selesai dalam 5.902 ms dan menghasilkan satu penerimaan.
Proses fixture dihentikan setelah audit. Activity viewer yang aktif sebelum
uji kembali menjadi foreground menurut readback WindowManager. Percobaan
start langsung ke activity internal ditolak karena tidak exported, sehingga
keberhasilan pemulihan foreground ditetapkan dari readback tersebut.
Tidak ada perubahan pengaturan awake sistem pada interval ini.


## Tahap fisik yang sudah diamati

Pengguna mengonfirmasi pairing QR dan stok awal 5. Pada penerimaan
pertama, draft 2 pcs disimpan dan saldo tetap 5. Konfirmasi berhasil
menaikkan saldo ke 7. Pemeriksaan hierarchy UI Realme cocok dengan hasil
tersebut. Pengisian tahap ini mencakup tindakan pengguna dan input ADB
pada fixture. Tahap WAN dan layar terkunci selanjutnya dilakukan pengguna
agar interaksi perangkat tidak beradu.

Topologi yang dilaporkan pengguna pada N301 adalah SG1008D pada LAN 1,
laptop pada LAN 3 dan indikator WAN aktif. Instruksi pengujian mempertahankan
kedua port LAN serta daya router. Pengguna diminta mencabut hanya kabel
WAN, menonaktifkan data seluler sementara, lalu memulihkan sambungan dan
pengaturan setelah pengamatan. Status putus WAN ditetapkan dari laporan
pengguna, terpisah dari pemeriksaan aplikasi.


## Gangguan koneksi yang sedang diperiksa

Sesudah stok 7 dikonfirmasi, UI Realme sempat menampilkan host tidak
terjangkau dan saldo terakhir 7/7. Pada interval pemeriksaan, kedua
ponsel tetap mempunyai alamat Wi-Fi yang sama dan ping Realme→Poco
menerima 2/2. Proses fixture Poco tetap ada, tetapi port 41755 tidak
terlihat mendengarkan dan tidak dapat dihubungi dari Acer. Tidak ada
baris unhandled/fatal pada filter log proses. Status aplikasi host dan
tahapan kabel masih dimintakan konfirmasi pengguna. Penyebab serta
hasil WAN/lockscreen belum ditetapkan. Ringkasan tersanitasi ada pada
`connection-interruption.json`.


Pengguna mengonfirmasi kabel WAN diputus, lalu dipasang kembali.
Pengguna juga menghentikan/mengaktifkan host saat pemulihan. Port host
kembali terjangkau dan UI menampilkan Tersambung. Karena kedua tindakan
tersebut terjadi sebelum readback, pemulihan koneksi belum diatribusikan
pada WAN maupun restart listener secara terpisah.

Sesudah transport pulih, retry pairing Realme menghasilkan
`Akses Gudang tidak tersedia`. Ini dibedakan dari kegagalan transport.
Pemulihan dilanjutkan melalui pencabutan slot oleh Pemilik dan undangan
baru. Operasi penerimaan pertama sudah diakui pengguna dengan stok 7.
Pengamatan WAN bersih perlu diulang memakai sesi pairing yang tetap.


## Hasil WAN dan layar terkunci pada APK awal

Pengulangan memakai pairing yang tetap berhasil membaca stok 7 ketika
WAN diputus. Penerimaan 1 pcs dengan biaya IDR 1.000 berhasil menjadi 8.
Pengujian berikutnya menempatkan Poco di Home, mencabut USB, dan mengunci
layar tanpa pengisian daya selama satu menit. Realme kehilangan sambungan
sebelum finalisasi draft 1 pcs, sehingga konfirmasi nonaktif. ADB juga
tidak lagi menampilkan serial USB Poco selama interval ini.

Pengguna membuka Poco kembali ke foreground. Sesi yang sama pulih dan
tombol konfirmasi aktif. Draft tersebut dikonfirmasi satu kali dan stok
menjadi 9. Ini membuktikan pemulihan draft pada skenario ini, sekaligus
mencatat kegagalan kestabilan host latar belakang pada APK awal.

## Perbaikan dari temuan fisik

- UI pencabutan perangkat sekarang menampilkan konfirmasi setelah commit.
  Tes widget memastikan pesan terlihat, slot kosong dan klien lama ditolak.
- Host Android memakai foreground service tipe `connectedDevice` serta
  CPU wake lock selama mode host aktif. Service tidak membuka database atau
  jaringan sendiri. TLS, otorisasi dan SQL tetap pada jalur yang sama.
  Stop/penutupan host melepas lease. Service tidak memulai ulang host setelah
  proses mati dan memiliki token aktivasi agar engine lama tidak mematikan
  lease baru.
- Notifikasi memakai teks generik ID/EN, tanpa nama toko, nominal atau
  kredensial. Aktivasi membutuhkan Activity foreground. Deklarasi permission
  mengikuti [ketentuan Android](https://developer.android.com/about/versions/14/changes/fgs-types-required).
- Tes kegagalan aktivasi memastikan socket dibersihkan. Tes native memeriksa
  foreground service dan pelepasan CPU lease. Pengulangan fisik sesudah
  perbaikan lulus pada interval satu menit yang dirinci di bawah.

Probe ICMP yang mencoba mengikat langsung ke wlan0 ditolak izin
`SO_BINDTODEVICE`. Hasil probe itu tidak dipakai untuk menyimpulkan
ketiadaan internet. Kondisi WAN pada uji fisik didasarkan pada kabel
dan data seluler yang diatur pengguna.


Audit native pertama sesudah pemulihan menghasilkan stok 9, nilai
9.000.000.000 mikro, tiga penerimaan LAN, nol penolakan, nol penjualan
dan nol pembayaran. Integritas/FK serta ledger lulus, dan audit menerima
atribusi Gudang untuk setiap receipt. Ini adalah bukti SQLCipher untuk
tiga posting yang dilakukan sampai recovery draft. Posting ulang sesudah
perbaikan akan diaudit pada interval tersendiri.


## Verifikasi perbaikan

Regresi Windows sesudah perubahan lulus 10/10 dalam 3:31, termasuk
kegagalan aktivasi, feedback pencabutan, receiving UI dan migrasi.
Analyzer lulus. Tes native lifecycle awal ditolak saat fixture belum
menghadirkan layar owner yang terlihat. Harness kemudian menggambar
layar nyata dan memverifikasi focus sebelum aktivasi. Guard foreground
produksi dipertahankan.

Tes ulang native Poco lulus 1/1 dalam 16 detik. Service dan CPU lease
aktif, pembaca Gudang tetap terotorisasi setelah sesi Owner dikunci,
token stop asing diabaikan, serta stop melepas service dan CPU lease.
Sebanyak 1.513 entri terlindungi cocok. Suite loopback SQL/retry
menggunakan dependency lifetime fixture, dan tidak dipakai sebagai
bukti lifecycle Android. Bukti lifecycle memakai host produksi pada
interface privat asli.


Audit Realme pada DB lokal menerima stok 5, nilai 5.000.000.000 mikro,
nol receipt LAN, nol penjualan dan nol pembayaran. Workspace klien
memegang pairing dan hasil receipt host, tanpa operasi tertunda atau
baris draft. Ini memeriksa bahwa tiga penerimaan fisik tidak diposting
ke DB lokal klien. Tes lifecycle native Realme juga lulus dalam 44 detik.
Kedua tes menyelesaikan audit 499 entri yang sudah ada dengan hash cocok.

APK UI sesudah perbaikan `manual-ui-foreground.apk` memiliki SHA256
`035893e0b5b3c6cc6460079b209882153336c33e33e81a4824b387e77d9a3d7c`.
Build melalui runner terisolasi dengan namespace DB kampanye yang sama,
lalu dipasang in-place di Poco dan Realme. Data kampanye dilanjutkan dari
stok 9. Manifest sumber baru ada pada `source-foreground-manifest.json`.


Build debug biasa sesudah perbaikan juga lulus. Identitas tetap
`com.example.kasir_app` versi 0.5.5+17 dengan ABI arm64-v8a,
armeabi-v7a dan x86_64. Manifest memuat service connectedDevice (0x10),
dan ZIP alignment 16 KiB terverifikasi. APK biasa tidak dipasang.
SHA256 `ordinary-foreground.apk`
`06b49884a1ceb80fce5128dc5ac60707206a17fedac75f85c386ad298b1976b7`.

## Tes ulang fisik dan interleaving checkout

Pada APK perbaikan, pengguna mengaktifkan host Poco dan Realme membaca
stok 9 melalui pairing tersimpan. Native service teramati foreground
tipe connectedDevice. Pengguna memutus WAN, menempatkan Poco pada Home,
melepas USB dan mengunci layar tanpa pengisian daya. Sesudah satu menit,
penerimaan 1 pcs dari Realme berhasil menjadi stok 10 selama Poco tetap
terkunci. WAN dan USB kemudian dipasang kembali.

Pengguna menyimpan draft 1 pcs pada Realme lalu menjual 1 pcs di Poco
dengan harga IDR 20.000 sehingga stok 9. Pengguna sempat tidak mengenali
pesan perubahan produk; readback UI menemukan pesan aktual
`Barang berubah. Muat ulang terlebih dahulu.` dengan draft tetap ada.
Dialog `Konfirmasi barang masuk` yang berikutnya adalah konfirmasi
posting, bukan dialog tinjau revisi. Setelah panduan membuka baris draft,
meninjau data terkini dan menyimpan ulang, pengguna mengonfirmasi status
`Terkonfirmasi`, referensi receipt dan stok 10. Tidak ada mutasi melalui
ADB selama alur sentuh tersebut. Audit SQLCipher akhir memeriksa lima
receipt, satu penjualan/pembayaran serta penolakan revisi.

## Audit akhir

Interval Poco F6 pukul 06.56.30 lulus satu kasus audit native.
Hasil: stok 10, nilai 10.000.000.000 mikro, lima receipt LAN yang unik,
satu penolakan `productChangedReloadFirst`, satu penjualan dan satu pembayaran.
Integritas, foreign key dan rekonsiliasi laporan lulus. Penjualan mempertahankan
quantity 1, harga/total IDR 20.000 dan HPP IDR 1.000; alokasi pembayaran
IDR 20.000. Semua receipt memiliki atribusi Gudang dan dokumen posted.
Tidak ada operasi admitted tanpa hasil. Sebanyak 1.514 entri sebelum
interval cocok sesudahnya dan runner selesai.

Pemanggilan wrapper sebelumnya pada Poco F6 pukul 06.56.02 dibatalkan
pada fingerprint awal setelah nama define DB yang salah ditemukan; build,
install dan audit belum dimulai. Interval tersebut bukan hasil test. Runner
yang lulus menggunakan `KASIR_FIXTURE_DATABASE` dan guard DB bernama.

Pengguna menunda uji satu sif ke waktu lain. Batas yang masih terbuka:
stabilitas durasi panjang/deep doze, reboot fisik host, serta pengukuran
latensi fisik berulang. Pengukuran debug loopback tetap dipisahkan dari
respons UI manual dan tidak dianggap benchmark jaringan toko.

Regresi akhir `final-ui-regression.log` lulus 10/10 dalam 2:58. Tes widget
receiving kini menjalankan checkout setelah draft disimpan, memeriksa
penolakan serta draft yang tetap ada, membuka tinjau revisi lewat baris draft,
menyimpan ulang lalu memastikan satu receipt dan satu penjualan. Sampel
Windows debug 12 siklus pada run ini: submit hingga stok terbaca median bawah
43,783 ms/maksimum 54,834 ms; checkout 16,480/20,092 ms; restart listener
hingga pembacaan pertama 16,901 ms. Ini bukan latensi fisik dua ponsel.
Analyzer terarah untuk delta dua file uji bersih, formatter sembilan file
tanpa perubahan, dan `git diff --check` lulus. Analyzer penuh sebelumnya
bersih pada sumber produksi foreground yang sama.

`source-final-manifest.json` berbeda dari manifest foreground hanya pada
dua file uji: audit kampanye dan suite bersama LAN. APK foreground UI/biasa
tetap mewakili kode produksi akhir. Hash artefak dibaca kembali dan cocok.
Audit seluruh kampanye membandingkan 1.509 entri awal Poco serta 496 entri
awal Realme, semuanya cocok; DB kampanye baru dipisahkan dari file lama
yang dilindungi. Bukti ada pada `manual-*-final-hashes.log` dan snapshot JSON.

Audit akhir Realme pukul 07.03.02 lulus satu
kasus: DB lokal masih stok 5/nilai IDR 5.000, nol receipt, penolakan,
penjualan dan pembayaran. Integritas/FK dan ledger cocok. Workspace
klien tetap paired, tidak memiliki draft atau operasi pending dan
menyimpan referensi receipt host. Sebanyak 500 entri sebelum interval
cocok sesudahnya; runner selesai. Lima receipt kampanye berada pada
host, tidak diduplikasi ke DB lokal Gudang.

Sesudah audit, APK UI foreground yang hash/paketnya diverifikasi dipasang
kembali in-place pada kedua ponsel. Tidak ada uninstall atau reset, dan
aplikasi tidak diluncurkan setelah pemulihan APK. Kedua proses fixture
dihentikan sehingga listener/CPU lease tidak ditinggalkan aktif. WAN/USB
sudah dipasang kembali oleh pengguna setelah tes layar terkunci. Data dan
pairing kampanye tetap tersedia untuk uji satu sif pada waktu lain.
