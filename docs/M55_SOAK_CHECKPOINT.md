# Checkpoint soak aktif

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

## Pemeriksaan1jam · 30November21:16:33WIB

Run20261130201500 tetaprunning keduarole:230read,12receipt,6sale,0error,
maxReadGap17190ms. Audit hoststock9/value9000,receipt50,reject1,sale/payment47,
ledger/integrity/FKcocok; clientlokal5/noltransaksi. Pending/draft0, leaseactive.
OSwakelockkasir:lan-host masihada/enabled; labelLONG menandakan durasihold,
bukanDISABLED. Targettetap1Desember04:16:22WIB+audit. Belumkelulusan8jam.
Monitor58123masihaktif, janganfinal/stopmonitor sebelumterminal/userpause.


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
