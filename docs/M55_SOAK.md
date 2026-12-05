# Pengujian satu sif M5.5

Skrip fixture menerima serial melalui `SKYBEE_SOAK_HOST_DEVICE` dan
`SKYBEE_SOAK_CLIENT_DEVICE`. Untuk aksi `Schedule`, atur juga
`SKYBEE_SOAK_HOST_ADDRESS` ke alamat LAN host fixture. Skrip menggunakan SDK
dari `ANDROID_HOME` atau lokasi SDK Android bawaan Windows.

## Dijeda atas instruksi pengguna · 1 Desember 2026 sekitar01:35 WIB

**Tidak ada pengujian aktif. Pengguna memilih jeda sekarang dan menentukan
metode pengujian nanti.** Jangan mulai ulang otomatis dan jangan menganggap
usulan delapan jam tersegmentasi sudah disetujui. Kriteria lama belum diubah;
keputusan kontinu atau tersegmentasi menunggu instruksi pengguna berikutnya.
Target09:31WIB pada histori di bawah sudah tidak berlaku.

Run20261201013000 berakhir paused: client3menit55,538detik,
host3menit56,266detik;15pembacaan,1receipt,1sale,0transporterror. Audit host
stock12/nilaiIDR12000,57receipt total,1reject historis,51sale/51payment;
12+1−1=12 cocok. Integrity/FK/ledger, HPP dan alokasi pembayaran lulus.
Clientlokal stock5, tanpa receipt/sale/payment host. Pending/draft0 pada kedua
role; listener/CPUlease host released, proses kedua fixture stopped/pid absent.
Collect mencocokkan1537entriPoco dan518entriRealme. Monitor42044 exit0;
pause/collect10840 exit0. USB aman dicabut setelah pemeriksaan akhir ini.

Checkpoint/data/pairing/event dipertahankan pada
build/m55-soak-20261129/20261201013000, termasuk terminal-summary.json,
user-pause.log dan user-pause-collect.log. Tidak ada reset/uninstall/downgrade.
Interval ini maupun sesi lama tetap bukti terpisah. Tidak ada klaim delapan
jam kontinu atau penjumlahan host+client. Bila metode tersegmentasi dipilih
nanti, audit durasi aktif yang didukung bukti dan pisahkan versi build.

## Histori sebelum jeda1Desember

## Run aktif · 20261201013000 · 1 Desember 2026

Kedua role sudah running: host mulai01:31:07.233WIB, client01:31:06.640WIB.
Target8jam kontinu sekitar09:31:08WIB hariini, kemudian audit. Tidak ada rebuild,
install atau reset; SHA APK terpasang dan source1014file tetap cocok. Pairing
lama tersambung. Host background/CPUwake aktif, clientforeground, keduaHP dan
laptoppowered. Monitor terminal **42044**, tools/m55_soak_watch.ps1 tiap15detik.
Artefak build/m55-soak-20261129/20261201013000 (nama folderinduk historis).

Baseline hoststock12/nilai12000,56receipt,reject1,sale/payment50; clientlokal5,
noltransaksihost; integrity/ledger/FK cocok. Jika96receipt/48sale tuntas, harapan
stock60/nilai60000,receipt152,sale/payment98,reject1. Verifikasi hasilaktual,
bukan jadwal. Interval sebelumnya tetap terpisah, bukan bagian8jam ini.

Jika pengguna meminta perangkat, jalankan tools/m55_soak.ps1 -Action Pause
-RunId 20261201013000, tunggu kedua roleterminal/pending0/draft0/lease released,
Collect/hash lalu stopfixture dan konfirmasi USBaman. Jangan menjalankan native
lain/install selama ready/running. Belumkelulusan8jam; terusmonitor hingga
terminal atau userpause. Baselinebaru diambil setelah pemakaian pribadi.
Source SHAa8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.

## Histori sebelum run1Desember

## Pengaktifan kembali · 1 Desember 2026

Pengguna menginstruksikan melanjutkan full-shift. Persiapan memakai runId baru
20261201013000, dengan data dan pairing lama dipertahankan. Driver+18 terpasang
pada Poco/Realme telah diperiksa SHA-nya sama dengan APK terverifikasi; source
1014file masih cocok manifest a8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.
Tidak ada rebuild/install/reset. Checkpoint sebelumnya paused/pending0/draft0,
hoststock12,receipt56,reject1,sale/payment50; clientlokal5/noltransaksi.

KeduaHP dan laptoppowered; LAN.105/.103 tetap. Baseline baru sedangdiambil,
clock8jam belumdimulai sampai kedua role running. Profilpowered/backgroundhost
sama, interval lama1:26:47 dan1:47:19 tetap bukti terpisah, tidak dijumlahkan.
Jika pengguna meminta perangkat, pause kedua role, audit pending/lease/hash,
stopfixture, baru konfirmasi USB aman. Statusmulai/target/monitor ditulis saat
bukti aktual tersedia. Histori penundaan di bawah bukan keputusan terbaru.

## Histori sebelum pengaktifan1Desember

## Dijeda pengguna · 30 November 2026 sekitar21:43 WIB

**Full-shift DIJEDA atas permintaan pengguna untuk pemakaian pribadi. Tidak ada
runner aktif; jangan mulai kembali sebelum instruksi pengguna.** Run20261130201500
berakhir paused pada kedua role. Klien1:26:47.527, host1:26:50.066; bukan8jam.
332pembacaan,18receipt,9sale,0transporterror, maxReadGap17190ms. Medianbaca
693440mikrodetik/p95888699/max2132633; checkout9sampel median224019/max353372.

Audit akhir hoststock12/nilaiIDR12000,56receipt total,1reject historis,
50sale/50payment. Persamaan3+18−9=12 cocok; integrity/FK/ledger/snapshotHPP dan
alokasipembayaran lulus. Clientlokalstock5 tanpa receipt/sale/paymenthost.
Kedua role pending/draft0; listener danCPUlease host released. Collect/hash
cocok1537Poco/518Realme; prosesfixture keduaHP force-stop danpid absent.
Monitor58123exit0; userpause87456exit0. USB aman dicabut sesudah pemeriksaanini.

Data, pairing, checkpoint dan semuaevent dipertahankan pada
build/m55-soak-20261129/20261130201500, termasukterminal-summary.json,
user-pause.log danuser-pause-collect.log. Tidak ada reset/uninstall/downgrade.
Migrasi55→56 pada kedua campaign sebelumnya membuktikan seluruh fakta127tabel
lama cocok. Rehearsal45detik dan intervallama1:47:19 tetap bukti terpisah,
tidak dijumlahkan menjadi8jam kontinu. Jika nanti dilanjutkan, gunakanbaseline
baru/runId baru sesuai data aktual; jangan memulai ulang otomatis.

Target04:16WIB dan statusrunning pada histori di bawah sudah tidak aktif.
M5.5 full-shift tetap terbuka; partialrun ini bukan kelulusan sif. Source driver
beku1014file SHAa8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.

## Histori sebelum jeda terbaru

## Run aktif · 20261130201500 · 30 November 2026

Instruksi mulai kembali telah dilaksanakan. Rehearsal20261130201000 lulus:
stock2+2receipt−1sale=3, ledger/FK/integrity cocok, pending/draft0, pause pada
klien saja membuat watcher menghentikan kedua role dan melepas leasehost.
Collect cocok1537hashPoco/518Realme.127tabel pada setiapcampaign bermigrasi55→56
dengan seluruhfakta lama cocok. Driver+18 hanya testharness; tidak ada perubahan
kode produksi/instalasi ordinary/skybee. Analyzer197,5detik bersih, APK3ABI/16KiB
terverifikasi. Source1014file SHAa8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.

Run penuh baru20261130201500 running: startaktual host20:16:21.657 dan
klien20:16:21.613WIB, target8jam kontinu sekitar04:16:22WIB1Desember, lalu audit.
Hostbackground, CPUlease aktif (dumpOS tidakDISABLED saatmulai), clientforeground,
keduaHPpowered, LAN.105/.103. Baselinehoststock3/value3000,receipt38,reject1,
sale/payment41; clientlocal5/noltransaksi. Jika96receipt/48sale tuntas:
stock51/value51000,receipt134,sale/payment89,reject1. Faktaakhir wajibdiaudit,
jangan menyatakanPASS dari jadwal. Interval lama1:47:19 tidakdijumlahkan.

Monitor **terminal58123** menjalankan tools/m55_soak_watch.ps1 tiap15detik.
Artefak build/m55-soak-20261129/20261130201500. Saat usermeminta perangkat,
jalankan tools/m55_soak.ps1 -Action Pause -RunId 20261130201500, pastikanstatus
kedua paused/terminal, pending/draft0, lease released, Collect/hash cocok,
baru konfirmasi aman. Jangan uninstall/reset/instalAPK lain selama ready/running.
Watcher20957rehearsal sudahexit0. Fullrun belumlulus; tetapmonitorhinggaterminal.

## Histori sebelum run aktif

## Pengaktifan kembali · 30 November 2026

Pengguna menginstruksikan memulai full-shift kembali dan dapat meminta jeda
untuk pemakaian pribadi. Penundaan sebelumnya dicabut untuk persiapan/run ini.
Interval1:47:19 lama tetap bukti terpisah, tidak dijumlahkan menjadi8jam kontinu.
Data/pairing dilanjutkan dari checkpoint bersih: host stok2, receipt36,
sale/payment40, reject1; clientlokal5, pending/draft0.

Driver hanya `.integration` diperbarui in-place ke+18, tanpa downgrade/reset;
preflight seluruh fakta55→56 sebelum transaksi, audit/baseline baru, rehearsal
pause dan runId baru wajib. Persiapan belum berarti clock8jam sudahdimulai.
Poco/Realme powered padaLAN192.168.0.105/.103. Pemantau15detik mengoordinasi
pause kedua role bila satu paused/stale/gagal; fallbackforeground Activityyang
sama setelah8detik bila pausefile belumdiakui. Tidak ada wakelock produksi baru.
Status mulai aktual/target/checkpoint dan audit final dicatat setelah bukti ada.

## Histori sebelum pengaktifan kembali

## Melanjutkan setelah kandidat filter/tampilan +18

Arahan eksplisit30November: full-shift **ditunda sampai pengguna menginstruksikan
untuk memulainya**. Tidak ada run aktif atau jadwal mulai otomatis. Suite native filter/tampilan memakai
.integration+18 pada Poco, Realme dan DV; DB/arsip lama milik run sif diaudit
hash-nya dan tidak direset. APK terakhir adalah listener suite terisolasi,
bukan jaminan UI driver sif/manual sedang aktif. Jangan membuka listener itu
untuk menjalankan sif secara manual.

Sebelum run8jam berikut: rebuild driver soak dari source/skema terkini dan
verifikasi applicationId/versionCode/cert; sesuaikan guard Install yang masih
mengharapkan+17. **Jangan downgrade package+18 ke APK+17**, uninstall atau
mengubah DB lama untuk mengatasi penolakan versi. Audit migrasi bila DB sif55
dibuka oleh driver56, ambil baseline baru, periksa stock/receipt/sale/pending
aktual dan gunakan runId baru. Interval lama tidak digabung menjadi8jam.

Koordinasikan pause **kedua role** saat satu HP dipakai pengguna; pengamatan
sore menunjukkan pause tombol pada klien tidak otomatis menghentikan jadwal
host. Pantau heartbeat/checkpoint kedua HP dan audit operasi akhir. Penolakan
pause host40detik pada interval sebelumnya tetap temuan terbuka untuk uji
background panjang; bukan otomatis dianggap terselesaikan oleh suite native
singkat atau update tampilan. Tidak ada jadwal run baru yang dibuat di sini.

## Penutupan interval sore · 29 November 20:18 WIB

**Full-shift ditunda lagi atas keputusan pengguna pukul20:20; lanjut pemeriksaan
perangkat lain dahulu.** Pengguna mengonfirmasi menekan Pause safely pada Realme
sekitar16:48. Run `20261129150000` tidak lulus delapan jam kontinu. Klien
berjalan1:47:19.532,412reads,22receipt,0transporterror; maksimum jarak baca
17.473ms. Host tetap melakukan32penjualan selama5:17:33.812 hingga dihentikan
aman pada20:18. Interval berbeda ini tidak dijumlahkan/disebut satu sif.

Audit terminal SQLCipher: host stok2/nilai IDR2.000,36receipt total,1penolakan,
40penjualan/40pembayaran. Persamaan12+22−32=2 cocok. Ledger/integritas/FK
lulus; klien lokal tetap stok5 tanpa transaksi host. Kedua role paused,
draft/operasi pending0; listener/service/CPU lease host released. Proses
fixture kedua HP dihentikan. Collect mencocokkan1513hash Poco dan498Realme
terhadap baseline sore. Tidak ada reset/install/uninstall pada penutupan ini.

Monitor desktop terakhir berhasil16:47 lalu mencatat unavailable; sesi terminal
75148 sudah tidak tersedia ketika chat dilanjutkan20:16. Status lama tidak
dipakai sebagai bukti tes masih aktif. Android mencatat proses Realme kemudian
LOW_MEMORY pada17:35, sesudah pause yang sudah dikonfirmasi pengguna; itu bukan
penyebab pause yang diasumsikan. Host tidak mengakui pausefile dalam40detik;
service masih foreground, power dump menunjukkan wakelock DISABLED. Membawa
task fixture host yang sama ke foreground membuat pause diakui dan lease
dilepas. Ini batas observasi background panjang, bukan bukti delapan jam atau
diagnosis penyebab OEM. Jadwal berikut memerlukan monitoring ulang dan
koordinasi pause kedua role ketika pengguna menekan tombol pada satu HP.

Bukti terminal pada `build/m55-soak-20261129/20261129150000/`, termasuk
`*-status.json`, `*-after.json`, `*-events.jsonl` dan observer-errors.
Full-shift tetap terbuka untuk jendela baru nanti. Pekerjaan filter/tampilan
paralel boleh melanjutkan native terisolasi sesudah audit penutupan ini.

## Lanjutan sore — run 20261129150000

Pengguna meminta lanjut sekitar 14:57 WIB, 29 November. Kedua device
terverifikasi, alamat Wi-Fi sama, offset jam 0/-1 detik terhadap Acer,
dan SHA APK terpasang cocok dengan driver final. Sumber driver juga
cocok dengan manifest akhir. Tidak ada build/install/reset baru.
Baseline berkas baru diambil pada kedua HP untuk memisahkan pemakaian
pribadi selama jeda dari mutasi pengujian berikutnya.

Run baru dijadwalkan delapan jam kontinu melalui kontrol sandbox; waktu
mulai aktual dan hasil dibaca dari `build/m55-soak-20261129/20261129150000/`.
Run pagi yang dijeda tetap bukti interval singkat, tidak dijumlahkan.
Kedua perangkat diberi daya. Pengguna tetap dapat meminta pause aman.
Belum ada klaim delapan jam lulus pada tahap aktivasi ini.

Kedua driver teramati `running` dengan mulai aktual sekitar 15:00:42 WIB,
target durasi monotonik delapan jam sampai sekitar 23:00:42 WIB. Monitor
terminal 75148 pada sesi ini menyalin checkpoint tiap menit. Host telah
dipindahkan ke Home; foreground service dan CPU lease aktif. Baseline
SQLCipher baru cocok: host stok 12/nilai IDR 12.000, receipt 14, penolakan
1, penjualan/pembayaran 8; DB lokal Realme stok 5 tanpa transaksi host.
Harapan jadwal penuh adalah tambahan 96 receipt dan 48 penjualan, sehingga
stok 60/nilai IDR 60.000, receipt total 110, penjualan/pembayaran 56,
penolakan tetap 1. Audit akhir wajib memeriksa fakta tersebut dan durasi
aktual; status mulai bukan kelulusan sif.

29 November 2026. Pengguna mengaktifkan uji satu sif delapan jam dan dapat
meminta jeda ketika perangkat akan dipakai. Persiapan dan rehearsal bukan
bagian dari delapan jam. Status terminal dan waktu aktual harus dibaca dari
artefak, bukan diperkirakan dari waktu percakapan.

## Profil dan batas

- Poco F6 sebagai host/Kasir dan Realme C11 sebagai klien Gudang, pada LAN
  N301 yang sama. Kedua perangkat diberi daya. WAN tersambung kecuali ada
  pengamatan lain yang dicatat. Uji singkat tanpa WAN/USB/pengisian tetap
  merupakan bukti terpisah pada [acceptance](M55_ACCEPTANCE.md).
- Driver engineering `integration_test/m55_lan_soak.dart` hanya dibangun
  melalui `tools/test_android.ps1 -PrepareOnly`, pada `.integration`, dengan
  flag isolasi/jeda worker dan DB sintetis yang sudah ada. Tidak memakai
  integration binding, stub HTTP, wakelock tambahan atau writer SQL sendiri.
  Layar dashboard fixture berbeda dari UI produk; produksi LAN, TLS pinning,
  SQLCipher, penerimaan, cart dan checkout tetap dipakai.
- DB kampanye `m5_acceptance_202611290155.db` serta workspace terkait boleh
  berubah karena pengujian. Hash semua berkas bisnis lama lain di paket
  biasa, `.skybee` dan fixture tetap dibandingkan. Pengecualian hanya DB
  kampanye (termasuk sidecar), wrapped workspace Gudang kampanye, serta gate
  dan WorkManager yang sudah dikecualikan runbook. Tidak ada reset/uninstall.
- Profil delapan jam: baca katalog dari Realme tiap 15 detik, penerimaan
  1 pcs/biaya IDR 1.000 tiap lima menit, penjualan 1 pcs/harga IDR 20.000
  tiap sepuluh menit dengan offset agar jadwal normal tidak saling menimpa.
  Harapan jadwal lengkap: 96 penerimaan dan 48 penjualan tambahan. Nilai
  final dihitung dari baseline run, bukan menganggap stok selalu 10.
- Audit SQLCipher dilakukan pada awal, tiap sepuluh menit dan akhir.
  Pemeriksaan mencakup integritas/FK, ledger, receipt unik, hasil operasi,
  snapshot harga/HPP, jumlah pembayaran serta DB lokal klien yang tetap
  tidak berisi transaksi host. Host memeriksa service dan CPU lease.
- Tidak menganggap uji powered sebagai bukti deep doze atau delapan jam
  tanpa pengisian. Tidak melakukan reboot atau mengubah pengaturan daya,
  jaringan, firewall maupun aplikasi operasional.

## Checkpoint dan jeda

Kontrol berada di sandbox fixture `files/m55_soak/control.json` dengan
`runId`, role dan jadwal eksplisit. Checkpoint `status.json` diganti secara
atomik; `events.jsonl` memuat waktu, runId, jenis aksi, jumlah dan latensi
tanpa token/QR/PIN. Bukti Acer berada di `build/m55-soak-20261129/<runId>/`.

Gunakan `tools/m55_soak.ps1 -Action Pause -RunId <runId>` ketika pengguna
meminta jeda. Script meminta klien berhenti dahulu dan menunggu hasil
in-flight sebelum meminta host menutup listener serta lease. Operasi
yang belum pasti tetap disimpan dengan UUID/payload lama untuk rekonsiliasi;
jangan membuat receipt baru atau menghapus draft guna melanjutkan uji.
Konfirmasi status terminal dan service berhenti sebelum mengaku sudah jeda.

Hasil interval sebelum jeda tetap sah, tetapi dua interval terpisah tidak
digabung menjadi bukti delapan jam kontinu. Melanjutkan endurance membutuhkan
runId/baseline baru serta delapan jam kontinu yang baru. Jangan menjalankan
`Schedule` pada driver yang masih ready/running atau memiliki operasi/draft
tertunda. `Collect` menyalin checkpoint/event dan membandingkan hash.

## Persiapan dan hasil

Baseline kedua HP telah diambil sebelum pemasangan driver. Build awal gagal
karena import `path_provider` yang tidak ada; tidak ada install pada build
gagal. Driver kemudian memakai path sandbox fixture yang diturunkan dari
lokasi DB dan memeriksa package. Analyzer ulang bersih dan build terisolasi
lulus. Tidak ada perubahan kode produksi pada penambahan driver ini.

Rehearsal memakai jadwal singkat tersendiri, disusul pemeriksaan pause.
Waktu mulai/akhir sif aktual dan hasil terminal akan ditambahkan setelah
kedua HP siap serta rehearsal lulus. Belum ada klaim satu sif lulus.

## Run delapan jam — dijeda atas permintaan pengguna

Pengguna meminta jeda untuk memakai perangkat pribadi dan menunggu sinyal
aman sebelum mencabut USB. Kedua driver mengakui `paused` sekitar 07:56 WIB.
Host mencatat 24 menit 44,756 detik; klien 24 menit 41,859 detik. Ada lima
receipt dan tiga penjualan tambahan, 95 pembacaan, nol transport error,
serta tidak ada draft/operasi pending. Host lease `released` dan service
tidak lagi ada. Monitor berhenti. Ini **bukan kelulusan delapan jam**.

Audit hash setelah jeda cocok untuk 1.513 entri Poco dan 498 Realme.
Kedua proses fixture kemudian dihentikan dan diperiksa tidak lagi hidup.
Data/pairing/checkpoint dipertahankan, tanpa reset/uninstall. Perangkat
siap dicabut dari USB setelah pemberitahuan akhir kepada pengguna.

Audit terminal host: stok 12/nilai IDR 12.000, 14 receipt unik, satu penolakan
revisi historis, delapan penjualan dan delapan pembayaran. Integritas/FK,
ledger, snapshot HPP dan alokasi pembayaran cocok. DB lokal Realme tetap
stok 5 tanpa receipt/penjualan host. Median baca 688.709 mikrodetik, p95
916.646 dan maksimum 1.175.499; jeda baca maksimum 16.225 ms. Median
checkout 234.556 mikrodetik, maksimum 383.710 pada tiga sampel.

Checkpoint dan event dipertahankan di direktori run. Sebelum melanjutkan,
ambil baseline perangkat baru karena pengguna dapat memakai perangkat
selama jeda. Jalankan delapan jam kontinu dengan runId baru, tanpa
menjumlahkan interval ini dengan interval berikutnya. Jangan otomatis
mengaktifkan host atau menjalankan ulang transaksi saat pengguna sibuk.

### Konfigurasi dan histori mulai

RunId `20261129073100` mulai 29 November sekitar 07:31:33 WIB. Jadwal
berakhir sekitar 15:31:33 WIB, diikuti audit/cleanup. Kedua checkpoint
teramati `running`, host memiliki service/CPU lease aktif, dan klien sudah
mencatat satu receipt. Ini adalah status mulai, bukan bukti kelulusan sif.
Host dipindahkan ke Home melalui intent, tanpa perubahan setting. Kedua
perangkat diberi daya dan ADB tetap tersambung; bukan uji tanpa USB.

Baseline host setelah rehearsal/probe: stok 10, receipt LAN 9,
penolakan revisi 1, penjualan/pembayaran 5. Jika jadwal penuh selesai
tanpa gangguan, harapan akhirnya stok 58/nilai IDR 58.000, receipt 105,
penjualan/pembayaran 53, dan penolakan tetap 1. DB lokal Realme tetap
stok 5 tanpa receipt/penjualan host. Harapan ini harus dibandingkan dengan
audit akhir; jangan menyatakan hasil berdasarkan hitungan jadwal saja.

Rehearsal awal menghasilkan tiga receipt dan tiga penjualan (stok kembali
10), 17 pembacaan tanpa transport error, median baca 613.758 mikrodetik
dan maksimum 1.181.744 mikrodetik. Hash 1.513/498 entri terlindungi cocok.
Durasi awal memakai deadline wall-clock; driver diperbaiki memakai durasi
monotonik penuh serta mencatat actualStartMs agar tidak kehilangan sebagian
detik dari interval. Rebuild/analyzer lulus. Probe pada build akhir dihentikan
sesudah satu receipt dan satu penjualan: kedua role `paused`, operasi/draft
kosong, host lease `released`, audit seimbang dan hash 1.513/498 cocok.

Build driver final SHA256:
`df08f0ce834e219cf28ccbeda5e1af547cf0c49ba53da58e9781b592117f8248`.
Manifest sumber final dan log build/analyzer ada di `build/m55-soak-20261129/`.
Monitor Acer (session terminal 1651 pada sesi ini) menyalin checkpoint
setiap menit ke direktori run, tanpa membuka data/kredensial pribadi.
Jika melanjutkan dari sesi baru, periksa status aktual kedua HP; jangan
mengandalkan session ID yang mungkin sudah berakhir atau mengganti APK.
