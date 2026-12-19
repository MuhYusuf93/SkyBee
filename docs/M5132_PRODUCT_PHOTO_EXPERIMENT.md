# M5.13.2 · Eksperimen foto produk

## Keputusan

**Tunda penerapan konfigurasi saat ini.** Pengalaman foto cukup cepat untuk SKU
yang diukur, tetapi beberapa pengukuran kasir melewati sasaran overhead.
Inklusi master memperbesar arsip dan memperlama pemulihan. Kamera fisik,
siklus pemulihan penuh dan keamanan file aset belum tervalidasi. Jika eksperimen
dilanjutkan, pertahankan default Mati dan ukur ulang jalur kasir dengan hasil
pencarian teks; pertimbangkan foto dahulu pada detail dan editor. Opsi backup
manual perlu diuji tersendiri sebelum dipertimbangkan untuk backup terjadwal.

Cabang eksperimen dapat ditinggalkan tanpa migrasi atau perubahan instalasi
operasional. Keputusan penerapan permanen, skema atau indeks aset, enkripsi,
penyertaan dan jadwal backup, dukungan Web/LAN, penggabungan serta pemasangan
memerlukan persetujuan pemilik.

Baseline GitHub dan worktree utama: `9ea669bf4729b18b2eef21d360baae3d21c16063`.
Branch: `experiment/m5132-product-photos`. Build pembanding A menonaktifkan fitur saat
kompilasi dengan `KASIR_M5132_BASELINE=true`. A dan kandidat memakai Flutter profile,
versi 0.5.13+58, skema 71, dan launcher fixture `com.example.kasir_app.photoexperiment`.
Paket operasional, `.skybee` dan `.integration` tidak dipasang ulang. Fixture Android
menggunakan data sintetis, alias kunci terpisah, User 0, dan APK ber-ABI ARM32/ARM64/x64
dengan sertifikat yang diverifikasi dan alignment 16 KiB.
APK profile A 145.438.990 B dan kandidat B/C/D 201.211.508 B. Dari selisih
55.772.518 B, payload ZIP terkompresi bertambah 2.752.512 B, seluruhnya dari
anggota `libapp.so` pada tiga ABI. Sisanya 53.020.006 B adalah selisih
overhead/non-payload APK profile. Angka APK ini perlu dipisahkan dari estimasi
APK produksi. Pembangunan release di luar lingkup.
APK universal B/C/D di Poco dan DV memakai checkpoint sumber
`c90d215`. Retest ARM32 dan kontrol/perbandingan 10.002 SKU tercatat
dengan identitas tersendiri. Uji 20 SKU memverifikasi perubahan terakhir
tanpa menggantikan pengukuran 100–10.002 SKU.
[Identitas A](evidence/m5132/baseline-identity.json) dan
[identitas B/C/D](evidence/m5132/candidate-identity.json).

## Prototipe dan kualitas

Pada fixture, Pengaturan Toko → Katalog & Stok → Foto produk menyediakan
sakelar pemilik. Entri khusus fixture adalah entri ke-139 dengan kata kunci
ID/EN. Empat preset (Sederhana, Berkembang, Operasional Lanjutan, dan Custom)
berawal **Mati** pada uji host. Mode Mati menyembunyikan slot tanpa membaca
atau menghapus foto. Editor produk memakai kamera internal atau pemilih
dokumen Android. Kamera memakai memori privat dan picker menyalin hanya foto
yang dipilih. Uji kapabilitas sistem dicatat terpisah dari penggunaan fisik.

Kepemilikan foto mengikuti ID produk, termasuk untuk semua satuannya; tidak
ada gambar pada struk, transaksi, laporan atau indeks pencarian. Foto arsip
tetap tersedia; penghapusan permanen memicu pembersihan setelah commit bisnis.
Penyimpanan menggunakan pointer atomik yang menunjuk versi JPEG privat per
produk. Uji host mencakup penggantian yang ditolak, pembatasan input, dan
pemulihan/pembersihan terarah yang tidak menghapus foto produk lain. Risiko
sisa mencakup rekonsiliasi aset dengan DB setelah proses mati dan percobaan
penulisan pada disk penuh. Cache JPEG maksimal 2 MiB, satu pekerja decode
thumbnail, dan antrean 24. Bitmap Flutter dan memori native di luar batas
cache tersebut. Kelayakan viewport, memori rendah, penggabungan permintaan
kembar serta pemulihan setelah memory pressure masih perlu diukur.

Master dan thumbnail adalah JPEG baru tanpa metadata sumber, dengan batas input
10 MiB dan 12 megapiksel. Master prototipe 800 px q79, thumbnail 160 px q75.
Foto di direktori privat saat ini berupa file biasa di luar perlindungan SQLCipher.
Sebelum produksi, putuskan kontrak enkripsi aset dan siklus kunci. Pemakaian
penyimpanan internal, audit key store, atau pemisahan direktori saja tidak menguji
perlindungan terhadap perangkat yang di-root. Tidak ada dependensi baru.

Berikut p50 ukuran master dari 18 kemasan sintetis, tanpa pembulatan angka sumber.
p95, maksimum, p50/p95 encoding/decode, dan RSS host tersedia di [data kualitas](evidence/m5132/quality.json).

| Sisi terpanjang | JPEG q75 p50 | JPEG q82 p50 |
| --- | ---: | ---: |
| 640 px | 20.177 B | 25.850 B |
| 800 px | 31.020 B | 41.669 B |
| 960 px | 47.992 B | 63.377 B |

Thumbnail p50 2.853 B dan p95 3.292 B pada seluruh matriks. Sebagai estimasi,
10.000 foto 800/q75 dengan median thumbnail berarti sekitar 339 MB desimal untuk
payload file, sebelum metadata sistem berkas, cache, file sementara, dan backup.
Pemodelan sintetis ini tidak mewakili keseluruhan variasi kamera toko. Atlas
menyediakan panel ukuran detail serta thumbnail untuk penilaian visual pemilik.
Pada atlas 165 px, nama merek utama terbaca pada ketiga resolusi. Pada
thumbnail 44 px warna, bentuk dan identitas visual lebih menonjol daripada
teks kecil. Uji berikutnya dapat membandingkan 640/q75 sebagai opsi lebih
ringan dengan 800/q79 yang dipakai prototipe saat ini.

![Perbandingan visual foto sintetis](evidence/m5132/quality-preview.png)

## Pengukuran Android

Quick diukur dari input sampai baris produk tampak dan dapat disentuh.
Deep diukur dari aksi membuka rute global sampai baris produk dapat disentuh.
Masing-masing memakai 12 sampel hangat setelah satu pemanasan; nearest-rank
menghasilkan p95 = maksimum pada n=12. Scan diukur dari aksi IME hingga baris
keranjang terbangun, dan commit dari panggilan submit layanan SQLCipher
(n=5 masing-masing, p95 = maksimum). Pengukuran commit tidak termasuk modal
pembayaran, cetak, tindakan pengguna atau pemindai fisik. Angka foto adalah
selang observasi teks SKU pertama sampai thumbnail tampak. Angka yang sudah
terlihat saat observasi teks, pending, cold lokal, frame dan RSS tercatat
terpisah pada JSON. Cache OS tidak dipaksa dingin. Seluruh viewport, scroll
panjang, CPU/PSS terperinci, dan ragam kueri fuzzy/scoped tidak terwakili.

**A** adalah kontrol profile dengan kompilasi fitur OFF. **B** kandidat Mati,
**C** kandidat Nyala-kosong, dan **D** kandidat Nyala dengan cakupan 100%,
50%, dan 20% berturut-turut pada katalog 100, 1.000, dan 5.000. Perangkat
tetap memakai dataset sintetis dan jalur lokal yang sama. **E** adalah pembanding
tambahan dengan foto Quick/Deep disembunyikan dan foto di luar pencarian aktif.
Foto B dengan file tertahan juga tidak menaikkan penghitung permintaan
pada katalog 100. Ketiga perangkat memakai fixture di User 0.

| Perangkat | Katalog | Quick A / B / C / D p95 | Deep A / B / C / D p95 | Foto D hangat / dingin ms |
| --- | ---: | --- | --- | --- |
| Poco F6 | 100 | 442 / 429 / 425 / 438 | 276 / 279 / 271 / 278 | 32 / 17 |
| Poco F6 | 1.000 | 461 / 426 / 443 / 428 | 270 / 288 / 316 / 302 | 32 / 14 |
| Poco F6 | 5.000 | 473 / 444 / 481 / 489 | 312 / 310 / 305 / 312 | 32 / 27 |
| Realme C11 | 100 | 610 / 608 / 624 / 606 | 758 / 757 / 805 / 747 | 33 / 26 |
| Realme C11 | 1.000 | 633 / 648 / 613 / 613 | 836 / 780 / 757 / 773 | 31 / 2 |
| Realme C11 | 5.000 | 844 / 864 / 877 / 845 | 853 / 865 / 851 / 879 | 46 / 3 |
| DV8910 | 100 | 635 / 640 / 651 / 618 | 891 / 912 / 900 / 892 | 37 / 36 |
| DV8910 | 1.000 | 620 / 628 / 650 / 652 | 953 / 943 / 918 / 956 | 41 / 21 |
| DV8910 | 5.000 | 797 / 844 / 862 / 816 | 990 / 1.000 / 999 / 982 | 37 / 2 |

Seluruh hasil Quick dan Deep A/B/C/D pada matriks 100–5.000 SKU
memenuhi batas absolut. Kandidat D terburuk 845 ms untuk Quick dan
982 ms untuk Deep. Thumbnail D hangat terburuk 46 ms p95; satu pengamatan
per kondisi setelah invalidasi lokal mencapai maksimum 36 ms. Sembilan
kondisi D menyelesaikan seluruh thumbnail SKU acuan. Tabel mencakup retest
Realme setelah optimasi; bukti percobaan Realme pertama tetap tersedia.

Target utama pencarian Quick ≤1.000 ms dan Deep ≤2.000 ms. Rujukan
workload Global/checkout historis tersedia pada [alur kasir](ALUR_LENGKAP_APLIKASI_SKYBEE.md#alur-pencarian).
Metode, data, dan batas katalog rujukan berbeda dari pengukuran ini.
Target sekunder
foto hangat ≤500 ms dan dingin ≤1.500 ms berlaku hanya untuk interval SKU
yang benar-benar terukur. Perbandingan relatif memakai p95 mentah,
sehingga persentase dapat sedikit berbeda dari selisih angka tabel yang
dibulatkan. Checkout D memasang penundaan baca foto sintetis 3 detik. A tidak
mempunyai permintaan foto. Dengan sampel kecil, selisih mengukur rangkaian
ini dan belum mengisolasi penyebab bagi selisih kecil atau pencilan.

| Perangkat | Katalog | Scan A → D p95 ms | Commit A → D p95 ms |
| --- | ---: | --- | --- |
| Poco F6 | 100 | 126 → 159 (+26,9%) | 98 → 112 (+14,5%) |
| Poco F6 | 1.000 | 150 → 182 (+21,2%) | 107 → 110 (+2,4%) |
| Poco F6 | 5.000 | 212 → 215 (+1,2%) | 153 → 127 (-16,7%) |
| Realme C11 | 100 | 409 → 398 (-2,6%) | 250 → 379 (+51,6%) |
| Realme C11 | 1.000 | 364 → 377 (+3,4%) | 270 → 270 (+0,2%) |
| Realme C11 | 5.000 | 493 → 434 (-12,0%) | 281 → 323 (+14,9%) |
| DV8910 | 100 | 301 → 268 (-11,1%) | 233 → 245 (+5,3%) |
| DV8910 | 1.000 | 297 → 347 (+16,7%) | 226 → 237 (+4,8%) |
| DV8910 | 5.000 | 420 → 443 (+5,5%) | 266 → 244 (-8,2%) |

Poco 100/1.000 SKU dan DV8910 1.000 SKU melewati sasaran relatif scan 10%.
Realme 100/5.000 SKU melewati sasaran commit 10%. Pada Realme 100 SKU,
p95 commit naik 250 → 379 ms dengan n=5, sehingga satu hasil terlama
membawa ketidakpastian atribusi. Hasil itu tetap dihitung.
Tidak ada ANR yang tercatat dari PID yang diuji pada rangkaian utama.

RSS D saat observasi adalah 376–390 MB pada Poco, 167–200 MB pada Realme
dan 283–304 MB pada DV8910. Frame >32 ms: 0–2 dari 519–579 (Poco),
85–96 dari 911–1.128 (Realme), dan 32–39 dari 946–1.104 (DV8910).
Pada 5.000 SKU, A→D berubah dari 4/551 menjadi 0/579 (Poco),
85/1.145 menjadi 96/1.128 (Realme), dan 35/1.114 menjadi 39/1.104
(DV8910). Angka frame berasal dari Flutter, bukan ANR sistem.

Pembanding E di Poco F6 tidak mengajukan permintaan foto dari Quick/Deep.
Foto tetap tersedia di luar pencarian. Tabel membandingkan p95 dalam APK
ARM64 tambahan yang sama.

| Katalog | D Quick / Deep ms | E Quick / Deep ms |
| ---: | --- | --- |
| 100 | 441 / 266 | 426 / 260 |
| 1.000 | 429 / 309 | 411 / 262 |
| 10.002 | 578 / 443 | 576 / 462 |

Kontrol A ARM64 pada 10.002 SKU mengukur Quick 593 ms dan Deep 421 ms. A → D: scan 201 → 198 ms (-1,7%) dan commit 106 → 126 ms (+18,6%). Kontrol stres dijalankan terpisah setelah D/E.

APK tambahan Poco mengukur CPU proses pada 10.002 SKU (D 1.502 tick
user dan 312 tick sistem, E 1.493 dan 300). I/O yang dibebankan kernel
D 0 B baca/tulis, E 0 B baca dan 61.440 B tulis; cache halaman OS
dapat menjelaskan angka baca nol. RSS, frame, cache dan queue tersedia
per kondisi. PSS, simpangan baku sampel dan viewport penuh belum diukur.

Sebanyak 1.000 master sintetis memakai 54.692.938 B master dan
3.203.270 B thumbnail. Master p50/p95/maksimum 54.834/58.124/58.429 B;
thumbnail 3.132/3.706/3.771 B. Ekstrapolasi 10.000 foto setara adalah
579 MB desimal sebelum metadata file, cache dan backup. Estimasi
sebelumnya untuk q75 menggunakan pola sumber dan parameter berbeda.

### Perangkat, isolasi dan CCTV

- Poco F6 (Android 16, ARM64) menyediakan fitur AF dan flash menurut Android.
  Audit A/B/C/D mencocokkan identitas dan sidik jari 6 file paket biasa,
  130 file `.skybee`, dan 2.107 file `.integration`.
- Realme C11 RMX3231 (Android 11, ARM32) menyediakan AF dan flash menurut Android.
  Audit mencakup paket tercantum `.integration`; paket biasa dan `.skybee`
  tidak tercantum pada profil pengujian. Uji pendahuluan 20 SKU berhenti karena
  assertion harness menghitung mutasi draf/index normal. Harness perbaikan
  mengambil baseline setelah kasir dibuka dan membandingkan tabel produk,
  satuan, stok, penjualan serta versi. Uji pendahuluan tidak menjadi dasar p95.
- DV8910 adalah satu perangkat fisik AX810 / DV8947-KIX, Android 11, endpoint
  192.168.0.102:5555. Pemeriksaan tunggal dilakukan saat kedua APK siap.
  Aktivitas depan adalah DreamActivity Android. Tidak ada penampil CCTV
  yang teridentifikasi, dihentikan, dijeda, atau perlu dibuka kembali.
  Pertandingan memakai kondisi tanpa intervensi CCTV. Detail perubahan
  sementara stay-awake dan verifikasi pemulihan dirujuk pada bukti fase.
  Audit A mencocokkan 1.914 file paket integrasi yang sudah ada.

Stay-awake DV8910 terverifikasi 0 → 7 → 0. [Bukti fase DV8910](evidence/m5132/dv-phase.json).

[Poco F6 A](evidence/m5132/baseline-poco-fixture.json) · [Poco F6 B/C/D](evidence/m5132/candidate-poco-fixture.json) · [Poco F6 A 10.002](evidence/m5132/stress-baseline-poco-fixture.json) · [Poco F6 E/10.002](evidence/m5132/supplemental-poco-fixture.json) · [Poco F6 uji akhir 20 SKU](evidence/m5132/validated-smoke-poco-fixture.json) · [Realme C11 A](evidence/m5132/baseline-realme-fixture.json) · [Realme C11 B/C/D](evidence/m5132/candidate-realme-fixture.json) · [Realme C11 ulang ARM32](evidence/m5132/arm32-retest-realme-fixture.json) · [DV8910 A](evidence/m5132/baseline-dv-fixture.json) · [DV8910 B/C/D](evidence/m5132/candidate-dv-fixture.json).

## Backup dan kompatibilitas

Arsip bisnis kedua mode tetap portabel versi 2. Fixture memeriksa backup
tanpa foto, membuka dan memulihkan arsip ke database SQLCipher sintetis baru,
serta memeriksa integritas dan produk acuan. Inklusi diuji lewat paket
pendamping per arsip berisi master dan manifest yang divalidasi, terikat
pada digest arsip bisnis. Thumbnail diturunkan ulang. File bisnis tetap
dapat digunakan sendiri. Paket pendamping adalah format uji terpisah; kunci
Sederhana dibuat khusus proses pengujian dan tidak membuktikan pemulihan
foto portabel lintas perangkat. Aturan enkripsi dan distribusi kunci masih
menunggu rancangan produksi. Tidak ada foto yang diunggah ke Drive.

| Perangkat | Mode | B bisnis | Buat / pulih bisnis (s) | B dengan foto | Buat / pulih tambahan (s) |
| --- | --- | ---: | --- | ---: | --- |
| Poco F6 | Aman | 2.656.350 | 4,70 / 10,37 | 8.138.996 | 0,53 / 27,66 |
| Poco F6 | Sederhana | 2.656.386 | 4,43 / 10,55 | 8.139.032 | 0,52 / 27,94 |
| Realme C11 | Aman | 2.656.351 | 9,81 / 28,21 | 8.138.997 | 1,85 / 49,81 |
| Realme C11 | Sederhana | 2.656.383 | 9,87 / 29,25 | 8.139.029 | 1,97 / 50,07 |
| DV8910 | Aman | 2.656.353 | 8,50 / 23,45 | 8.138.999 | 1,69 / 201,81 |
| DV8910 | Sederhana | 2.656.385 | 8,40 / 24,26 | 8.139.031 | 1,67 / 202,05 |

Pada Poco, opsi inklusi fixture diaktifkan dan dinonaktifkan untuk kedua
mode. Pasangan arsip bisnis lain ditolak dan staging kegagalan dibersihkan.
Checkout ketika snapshot bisnis memegang lease selesai dalam 4,06 s
(Aman) dan 4,11 s (Sederhana); callback sumber terukur 3,94 s dan 3,97 s.
Tahap foto dimulai setelah arsip bisnis selesai. Waktu pengambilan lease
dan checkout selama kerja foto belum diukur tersendiri.
[Bukti overlap Poco](evidence/m5132/supplemental-poco-fixture.json).

Percobaan awal Realme memerlukan 254,36 s untuk memeriksa 100 master
Backup Aman dan membangun ulang thumbnail, lalu sesi berakhir saat
berganti mode. Retest memperbarui otorisasi sebelum pemilihan mode
dan melewati pengodean ulang master saat membuat thumbnail.
Uji ulang Backup Aman Realme mengukur 49,81 s (sekitar 80% lebih singkat), Sederhana 50,07 s.
DV8910 dengan algoritme awal memerlukan sekitar 202 s di kedua mode. Algoritme baru belum diuji ulang pada DV8910.
Uji akhir Poco 20 SKU memeriksa kedua mode setelah validasi diperketat. Uji host menolak master hilang ketika referensinya masih tercatat dan memeriksa staging terhapus.

Puncak RSS proses berada pada data mentah. Ruang disk sementara
puncak, backup foto skala 10.000 dan kunci pemulihan foto lintas pemasangan
belum tervalidasi. Uji host scheduler mencakup jam lokal, snooze, restart
dan pemilih pemulihan untuk arsip bisnis. Scheduler dengan foto belum
diuji. Drive nyata tidak digunakan. Inklusi 100 foto meningkatkan ukuran
gabungan menjadi sekitar 3,06× ukuran arsip bisnis saja.

Build Web dan fixture Chrome lokal memulihkan workspace sintetis skema 71,
membuka riwayat serta pengaturan dan tidak menawarkan penjadwalan Drive.
Chrome melaporkan aset font simbol cadangan yang absen. Model Web tetap
membuka arsip bisnis tanpa paket foto. Foto Web/LAN dan sinkronisasi aset
ditunda untuk keputusan tersendiri. Kompatibilitas LAN fisik pada eksperimen
belum diuji. [Hasil Chrome](evidence/m5132/web.json).

## Gerbang penerimaan eksperimen

| Gerbang | Status | Rincian |
| --- | --- | --- |
| E01 | PASS untuk run lengkap | Identitas APK, isolasi worktree dan audit paket perangkat cocok. |
| E02 | BLOCKED fisik | AF/flash Poco dan Realme dilaporkan OS; DV melaporkan kamera eksternal. Subjek sintetis, uji tap fokus/flash dan putaran SAF pilih/batal/ditolak belum tersedia. |
| E03 | PASS sintetis | Matriks JPEG q75/q82, ukuran dan atlas; foto kemasan nyata belum dicakup. |
| E04 | BLOCKED sebagian | Hash fakta bisnis, penolakan penggantian dan pembersihan terarah dibuktikan. Integrasi edit/arsip/purge, disk penuh, dan crash/restart masih kurang uji. |
| E05 | PASS fixture | Empat preset Mati, hasil pencarian membuka sakelar pemilik, status persisten dan foto tersimpan. OFF tidak membaca foto. |
| E06 | PASS terbatas | Quick/Deep dan commit berjalan selama foto ditunda; uji host antrean, gambar rusak/hilang dan hasil basi lulus. Favorit/Gudang, teks 2×, dan tekanan memori belum lengkap. |
| E07 | FAIL sasaran overhead | Beberapa sel scan/commit melebihi 10%; batas absolut pencarian dan hasil tambahan ditampilkan. |
| E08 | BLOCKED sebagian | Arsip tanpa foto pulih dalam dua mode; probe master diuji. Pemulihan foto lintas pemasangan, disk puncak, jadwal foto dan backup 10k belum lengkap. |
| E09 | PASS terarah | Analyzer, regresi host, dan Chrome restore sintetis lulus. Printer/scanner fisik dan LAN nyata belum diukur. |
| E10 | PASS | Bukti dan rekomendasi tersedia untuk keputusan pemilik. |

## Validasi host

- Analyzer bersih dan formatter dijalankan pada semua file Dart yang berubah.
- 59 tes host unik lulus: lima untuk encoding/lifecycle foto, dua untuk
  Pengaturan khusus foto, satu generator, lima indeks Pengaturan lama,
  35 regresi Pengaturan/harga/pembayaran/retur/kamera barcode/arsip/editor,
  dan 11 regresi penjadwal/pemilih restore. Eksekusi ulang tidak dihitung ganda.
- Kamera fisik, impor SAF nyata, printer fisik, scanner fisik, Drive,
  dan jaringan perangkat nyata tercatat terpisah dari bukti host.
- Referensi lease Realme yang disetujui untuk M5.10 adalah 7 detik
  pada 101 SKU dan 20 detik pada 10.001 SKU. Ukuran dan perangkat pada
  pengukuran overlap Poco berbeda. [Rujukan M5.10.1](M5101_FINAL_REPORT.md).

## Reproduksi

Gunakan SDK/toolchain proyek. Paket, SHA dan ABI APK harus diverifikasi sebelum
runner. Periksa kesiapan DV8910 hanya pada fase uji yang benar-benar siap,
dan pulihkan stay-awake ke nilai awal bila diubah.

```powershell
flutter test --no-pub test/m5132_photo_catalog_fixture_test.dart test/m5132_product_photos_test.dart test/m5131_settings_search_index_test.dart
flutter analyze --no-pub

$sdk = Join-Path $env:LOCALAPPDATA 'Android/Sdk'
$base = @('KASIR_M5132_FIXTURE=true','KASIR_FIXTURE_BACKGROUND_PAUSED=true')
tools/test_android.ps1 -DeviceId <ID-terkonfirmasi> -AndroidSdkRoot $sdk -TestFiles integration_test/m5132_photo_test.dart -BuildMode profile -PrepareOnly -AdditionalDartDefines ($base + 'KASIR_M5132_BASELINE=true')
# Simpan app-profile.apk sebagai baseline, lalu ulangi dengan -AdditionalDartDefines $base.
python tools/verify_m5_apk.py --kind photos --expected-version-code 58 --expected-version-name 0.5.13 --apk <APK> --output <IDENTITAS-JSON>
python tools/run_m510_android.py --sdk $sdk --adb "$sdk/platform-tools/adb.exe" --apk <APK> --output <DIREKTORI> --version-code 58 --version-name 0.5.13 --result-marker M5132_RESULT --deadline-seconds 2200 --photo-experiment --retain-candidate --require-inactive-protected poco
# Untuk kandidat, tambahkan --photo-input build/m5132/photo-fixture.pack.
```

Jalankan A sebelum B/C/D pada tiap perangkat. Perbandingan tambahan E/10.002
memakai `KASIR_M5132_SUPPLEMENTAL=true` dan `KASIR_M5132_STRESS=10002`.
Gunakan APK tersendiri dan folder keluaran tersendiri. Kontrol stres A
menambahkan KASIR_M5132_BASELINE=true, KASIR_M5132_STRESS_ONLY=true
dan KASIR_M5132_SKIP_BACKUP=true. Retest ARM32 memakai target android-arm
dan workload B/C/D yang sama. Uji akhir 20 SKU memakai KASIR_M5132_SMOKE=true
untuk memeriksa backup setelah validasi referensi master diperketat. Untuk uji sakelar
khusus opsi foto, jalankan `flutter test --no-pub --dart-define=KASIR_M5132_FIXTURE=true --dart-define=KASIR_INTEGRATION_TEST=true test/m5132_photo_settings_test.dart`.
Bukti JSON merekam metrik mentah mikrodetik, sampel, p50/p95/maksimum,
frame, RSS, cache, jumlah file dan status pemeriksaan. Bandingkan pengukuran
berdasarkan ukuran katalog dan jenis aksi yang sama.
