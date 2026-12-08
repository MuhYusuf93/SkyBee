# M5.5 · Wi-Fi Direct Android

Pekerjaan 3 Desember 2026. Wi-Fi Direct menambah pilihan koneksi lokal untuk
Pemilik/Kasir dan satu klien Gudang. LAN melalui router tetap tersedia melalui
layar yang sama. Uji satu sif tetap dijeda. Tidak ada perubahan pada pekerjaan
desain ulang M5.6 untuk kebutuhan ini.

Kandidat skema 60 menambah kasus pencarian ke fixture Direct terisolasi.
Realme C11 sebagai host dan Poco F6 sebagai klien lulus Global, Scoped,
facet, pembacaan kode persis dan pemulihan penerimaan setelah koneksi
putus. Router tetap aktif dan paket operasional terpisah. Rincian
ada pada [laporan pencarian M5.8.3](M583_DEEP_SEARCH.md).

## Kontrak

- Pemilik membuka **Pengaturan toko → Host LAN → Aktifkan host Wi-Fi Direct**.
  Android membuat grup dengan Kasir sebagai pemilik grup. Gudang membuka ikon
  jaringan dari Kasir, memilih **Wi-Fi Direct**, memilih perangkat host, lalu
  menyelesaikan persetujuan Android. Nama perangkat yang harus dipilih tersedia
  di layar host. Bila belum ada pairing toko, pindai
  undangan SkyBee seperti pada LAN. Pembentukan grup Android tidak menambah
  izin Gudang. Undangan, fingerprint TLS, identitas toko/instalasi, slot klien,
  token dan pencabutan tetap memakai layanan M5.5.
- Aplikasi menguji `FEATURE_WIFI_DIRECT` dan kesiapan Wi-Fi. Android 13 ke atas
  meminta Perangkat sekitar. API 24–32 memakai izin Lokasi presisi, dengan
  permintaan presisi dan perkiraan bersama pada API 31–32. Penemuan juga
  memerlukan layanan Lokasi Android aktif. Fitur hardware bersifat opsional.
- Android menentukan peran grup, alamat pemilik grup dan nama antarmuka. Jalur
  ditolak bila pemilik berbeda, antarmuka hilang, alamat tidak berada pada
  subnet grup, atau subnet bertumpang tindih dengan antarmuka aktif lain.
  Listener memakai alamat grup saja. Klien mengikat socket ke alamat grup
  lokal, melakukan TLS dan memeriksa sertifikat sebelum HTTP mengirim data.
  Tidak ada pengikatan jaringan global, perubahan rute sistem, fallback HTTP,
  atau IP/nama antarmuka tetap untuk Wi-Fi Direct.
- **Sambungkan ulang Wi-Fi Direct** membuat sesi Android baru dan memverifikasi
  ulang host yang diotorisasi. **Kembali ke LAN router** memakai alamat LAN yang
  tersimpan. Bila pertama kali dipasangkan melalui Wi-Fi Direct, masukkan
  alamat host LAN ketika beralih ke router. Ganti transport mempertahankan
  token, identitas, draft, serta UUID/payload penerimaan yang belum pasti.
  Retry Direct membaca status jurnal terautentikasi dan memeriksa hash payload
  sebelum pengiriman ulang dengan UUID/payload yang sama.
- Batal menutup penemuan atau koneksi milik sesi. Host menutup listener dan
  lease layanan jika grup hilang. Checkout lokal tetap memakai layanan Kasir.
  Grup Android milik sesi lain tidak diambil alih. Restore/pencabutan tetap
  membatasi akses berdasarkan otoritas instalasi dan sesi Gudang.

## Verifikasi dan checkpoint

Analyzer bersih. Suite host 17 kasus mencakup lima pengujian Direct dan 12
regresi M5.5. Uji pemulihan membuat host commit lalu membuang respons, membaca
hasil melalui endpoint status dengan hash payload yang sama, menolak hash
lain, serta memeriksa replay dan barrier otoritas. Skenario ini diuji otomatis
pada host, lalu hook yang sama diuji pada perangkat fisik seperti di bawah. Checkpoint pengujian lama tetap tersimpan dalam namespace yang terpisah.

Checkout lokal pada Poco lulus setelah grup dan listener Direct tidak aktif.
Satu penjualan tunai mengubah stok fixture dari 5 ke 4, dengan satu penjualan,
satu pembayaran, nol penerimaan dan ledger seimbang. Ini membuktikan checkout
lokal saat tautan Gudang putus. Pemeriksaan N301 mati dilakukan terpisah seperti di bawah.

APK debug ordinary dan `.integration` memuat versi `0.5.6+18`, target API 36,
tiga ABI dan alignment 16 KiB yang diperiksa. Artefak final berada di
`build/m55-direct/ordinary-handoff.apk` dan `build/m55-direct/direct-handoff.apk`.
Bukti awal fisik memakai `direct-manual-final.apk` dan `direct-physical-retest.apk`.
Uji transaksi dan router mati memakai `direct-handoff.apk` pada kedua HP.
JSON pendamping menyimpan SHA dan sertifikat.
Sumber final mencakup label nama perangkat tambahan pada UI. Ordinary hanya
dibangun. Tidak ada instalasi pada paket operasional atau eksplorasi.


| Perangkat | Android | Bukti fisik |
| --- | --- | --- |
| Poco F6 · 24069PC21G | API 36 | Fitur Direct tersedia. Pemilik grup `192.168.49.1/24` pada `p2p0`, listener `41755` hanya pada alamat grup. Restart perangkat memulihkan kemampuan membuat grup setelah kegagalan antarmuka. |
| Realme C11 · RMX3231 | API 30 | Fitur Direct tersedia. ADB sempat putus dan pulih. Klien bergabung pada `p2p-wlan0-2`, alamat `192.168.49.134`, lalu `p2p-wlan0-3`, alamat `192.168.49.179` setelah reconnect. |

**Transaksi fisik Wi-Fi Direct lulus dengan N301 masih menyala.** Pemilik grup
Android dan klien diverifikasi, lalu fixture menukar undangan SkyBee melalui
USB secara privat dan membuka katalog lewat TLS. `ip route get` pada kedua
HP menunjukkan antarmuka P2P untuk alamat sumber dan tujuan transaksi. Host
juga melihat alamat sumber Direct milik Realme. ADB hanya mengontrol fixture.
Packet bisnis tidak dikirim lewat router atau USB.

1. Stok awal 4, dengan satu penjualan dari pemeriksaan checkout lokal tadi.
2. Realme menerima 2 pcs. Hook fixture menutup socket respons sesudah commit.
   Stok host menjadi 6 dengan satu penerimaan. Klien menyimpan satu baris draft
   dan operasi pending. Ini injeksi gangguan respons pada perangkat nyata.
3. Grup P2P diputus. Poco menjual 1 pcs melalui checkout lokal, stok menjadi 5.
4. Grup dibentuk ulang dan klien memakai pairing yang sama pada alamat IP baru.
   Retry melakukan satu pembacaan status terautentikasi. Jumlah permintaan
   posting penerimaan tetap satu dan tidak ada draft/operasi tertunda.
5. Audit akhir 5 pcs, nilai IDR 5.000, satu penerimaan, dua penjualan dan dua
   pembayaran kumulatif. Ledger, integritas dan FK lulus. Bukti
   `paired-route-evidence.json`, `physical-post-commit-before-reconnect.json`
   dan `physical-transaction-final.json`.


**Katalog fisik tanpa router dan internet lulus.** Pengguna mengonfirmasi
N301 dimatikan selama sekitar satu menit. Probe lokal PC memakai ADB USB
ketika chat terputus. Sebelum dan sesudah pembacaan katalog, kedua Android
melaporkan Wi-Fi aktif, tidak terasosiasi ke jaringan infrastruktur, tidak
ada jaringan default, dan grup Direct masih terbentuk. Realme terautentikasi
membaca stok 5. Host melihat sumber `192.168.49.179` pada link Direct. Probe
mencatat rute Realme menuju `192.168.49.1` melalui `p2p-wlan0-3`. Router kemudian
dinyalakan kembali. Bukti `router-off-result.json`. Penerimaan, penjualan dan
injeksi gangguan respons di atas dilakukan ketika router menyala. Pembacaan
katalog adalah operasi yang diuji pada jendela router mati.

Fixture memakai database baru `m5_acceptance_202612030001.db`, namespace
`test-m51-202612030001`, dan paket `com.example.kasir_app.integration`. APK
hanya disiapkan lewat `tools/test_android.ps1 -PrepareOnly` dengan flag
isolasi dan worker dijeda. Paket eksplorasi dan operasional tidak dipasang
ulang. Fixture dapat dikendalikan lewat `build/m55-direct/control.py`; proses
ini tidak mencetak token atau undangan. Bukti awal `poco-group-evidence.json`
merekam alamat dan identitas peran tanpa mengekspor kredensial.

Langkah reproduksi jika uji fisik perlu diulang:

1. Verifikasi model RMX3231 dan baseline hash paket biasa, `.skybee`, fixture
   lama dan berkas checkpoint `files/m55_soak`. Instal hanya APK fixture
   terverifikasi dengan `install -r`, lalu mulai Activity fixture.
2. Gunakan Poco sebagai host, Realme sebagai klien. Temukan Poco dan pilih
   peer yang sesuai. Selesaikan dialog Android bila muncul. Simpan IP lokal,
   IP owner dan antarmuka yang dilaporkan kedua sisi tanpa menyimpan token.
3. Pertahankan USB ADB, pastikan Wi-Fi tetap aktif, putuskan jaringan router
   dan matikan data seluler untuk uji fisik. Periksa jalur OS pada kedua HP.
   Setelah grup terbentuk, gunakan undangan SkyBee dan verifikasi katalog.
4. Mulai dari stok dan jumlah transaksi fixture aktual. Arm `loseResponse` pada host,
   terima 2 pcs pada klien, periksa satu receipt di DB host dan draft ambigu
   pada klien. Putuskan Direct, lakukan penjualan 1 pcs lokal pada host,
   bentuk grup ulang lalu pilih `retry`. Periksa satu status read tanpa
   receipt baru, draft selesai, stok awal +2−1, dan ledger/FK/sequencing.
5. Lepas grup kedua perangkat, hentikan fixture dan bandingkan hash awal/akhir.
   Catat hasil aktual, Android/API, build dan batas yang belum teruji.

Poco mencatat penghapusan grup dari framework Android sebelum perintah cleanup
aplikasi. Setelah itu `WifiP2pNative` berulang kali melaporkan kegagalan membuat
antarmuka P2P. Peluncuran ulang fixture dan siklus Wi-Fi tidak memulihkan
antarmuka. Bukti `poco-os-diagnostic.json` dibatasi pada peristiwa grup dan
pesan kegagalan tersebut. Pemberitahuan persetujuan Android ditangani pengguna karena input ADB ditolak.
Setelah Poco restart, fixture berhasil membangun grup baru. Retest sempat
terhambat saat instalasi sebelum unlock dan saat Quick Settings berada di depan.
Instalasi sesudah unlock dan kondisi fixture di foreground memulihkan alur. DV8910 AX810 API 30 mengiklankan
fitur Direct pada manifest perangkat. DV tidak dijadikan klien pengganti.

## Handoff akhir

Poco dan Realme telah menutup grup Direct. Listener, proses fixture, pemantau
router-off dan kontrol uji sudah berhenti. Pengaturan data seluler sebelum
uji dipulihkan. Audit membandingkan 1.556 entri Poco dan 525 entri Realme
termasuk basis data biasa, eksplorasi, fixture lama dan checkpoint satu sif.
Semua entri cocok. Package terisolasi masih menyimpan fixture Direct, stok 5,
1 penerimaan, 2 penjualan dan 2 pembayaran. Package biasa dan eksplorasi tidak
diinstal ulang. Uji satu sif tetap dijeda. Jangan memakai APK Direct sebagai
driver sif. Jika uji sif diaktifkan lagi, verifikasi status paused dan ambil
baseline baru sebelum memasang driver sif versi yang sesuai.

Titik lanjut bila perlu pengujian Direct tambahan adalah fixture yang sudah
bersih dari operasi/draft tertunda. Buka fixture dengan APK `direct-handoff.apk`,
jalankan audit awal, buat grup dari Poco dan sambungkan Realme. Pairing SkyBee
sintetis tetap tersimpan. Uji transaksi penuh dalam jendela router mati dan
varian Android lain belum dilakukan. Session ini memverifikasi katalog tanpa
router, transaksi Direct fisik, rekonsiliasi setelah reconnect dan checkout
saat link putus.

Acuan platform: [Android Wi-Fi Direct](https://developer.android.com/develop/connectivity/wifi/wifip2p)
dan [WifiP2pManager](https://developer.android.com/reference/android/net/wifi/p2p/WifiP2pManager).


SHA256 APK Fixture: `a29202331d0c342d2726ca3c819f68199150801218b7a0a6d517dae3ec9241a7`.

SHA256 APK Ordinary: `26ecf8f68647188458bf4261e9e2e8e4525ca70de8e5c247c00caab130d1b7b8`.

## Pemasangan pengujian mandiri pada Poco F6 · 3 Desember 2026

APK debug `com.example.kasir_app.skybee` 0.5.6+18 dipasang in-place pada Poco
F6 (API 36) dengan skema 56. Build memuat UI/UX M5.6 dan kontrol Wi-Fi Direct
di layar Host LAN dan Gudang LAN. APK berisi bridge Android dan kontrol
Flutter. Pemeriksaan identitas, kesamaan sertifikat, tiga ABI dan alignment
16 KiB lulus. Semua 1.030 entri source cocok dengan baseline analisis dan
regresi M5.5. SHA-256 APK pada ponsel cocok dengan APK hasil build.

Seluruh 62 sidik jari berkas privat `.skybee`, termasuk basis data toko,
cocok sebelum startup pertama. Kasir terbuka dan menampilkan Lainnya,
pemindai, Filter, dan Bayar. Setelah startup, perubahan sidik jari terbatas
pada berkas basis data, bukti kesiapan startup dan profil Android, sesuai
pola startup build M5.6 sebelumnya. Bukti skema 56 tetap sama. Seluruh 7
entri package operasional dan 1.519 entri package fixture tetap cocok.

APK, verifikasi dan audit pemasangan tersimpan di
`build/m55-direct/skybee-rollout-20261203/`. Uji transaksi Direct fisik
di atas menggunakan fixture terisolasi. Pemasangan pada `.skybee` diuji
sampai layar Kasir. Uji satu sif tetap dijeda.
