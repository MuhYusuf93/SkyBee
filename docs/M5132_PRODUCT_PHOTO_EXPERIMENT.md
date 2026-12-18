# M5.13.2 · Eksperimen foto produk

## Keputusan sementara

**Tunda penerapan (NO-GO sementara).** Bukti saat checkpoint belum menutup gerbang perangkat,
keamanan aset dan kinerja kasir. Cabang eksperimen dapat ditinggalkan tanpa migrasi atau
perubahan instalasi operasional. Keputusan penerapan permanen, skema/indeks aset, penyertaan
dan jadwal backup, dukungan Web/LAN, penggabungan serta pemasangan memerlukan persetujuan pemilik.

Baseline GitHub dan worktree utama: `9ea669bf4729b18b2eef21d360baae3d21c16063`.
Branch: `experiment/m5132-product-photos`. Build pembanding A menonaktifkan fitur saat
kompilasi dengan `KASIR_M5132_BASELINE=true`. A dan kandidat memakai Flutter profile,
versi 0.5.13+58, skema 71, dan launcher fixture `com.example.kasir_app.photoexperiment`.
Paket operasional, `.skybee` dan `.integration` tidak dipasang ulang. Fixture Android
menggunakan data sintetis, alias kunci terpisah, User 0, dan APK ber-ABI ARM32/ARM64/x64
dengan sertifikat yang diverifikasi dan alignment 16 KiB.
APK profile A 145.438.990 B, kandidat 201.211.508 B (selisih 55.772.518 B).
Perubahan ukuran anggota ZIP `libapp.so` hanya sekitar 2,75 MB gabungan
tiga ABI; selisih APK lengkap belum dapat diatribusikan ke kode atau
diproyeksikan ke APK produksi. APK kandidat checkpoint dibuat sebelum
perapian lint terakhir; bangun ulang dari commit untuk pengukuran final.
[Identitas A](evidence/m5132/baseline-identity.json) dan
[identitas kandidat](evidence/m5132/candidate-identity.json).

## Prototipe dan kualitas

Pemilik memilih sakelar foto yang default **Mati** pada fixture Android. Pengaturan
ditambahkan sebagai entri ke-139 di fixture. Mode Mati menyembunyikan slot dan tidak
membaca foto. Editor produk memakai kamera internal atau pemilih dokumen Android.
Resolusi dan kepemilikan suatu foto mengikuti ID produk, termasuk untuk semua satuannya.
Penyimpanan privat per toko memakai pergantian generasi atomik. Foto arsip tetap
tersedia; penghapusan permanen memicu pembersihan sesudah commit bisnis. Uji host
mencakup penggantian yang ditolak, pembatasan input, dan pembersihan terarah.
Beragam permukaan memakai cache JPEG maksimal 2 MiB, satu pekerja decode dan 24
permintaan tertunda. Angka ini tidak termasuk bitmap Flutter dan memori native.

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

![Perbandingan visual foto sintetis](evidence/m5132/quality-preview.png)

## Pengukuran Android

Pengukuran Query Quick dimulai saat input dan berhenti saat baris teks muncul dan
dapat disentuh. Deep dimulai saat tombol eksplisit ditekan dan berhenti saat baris
Deep dapat disentuh. Masing-masing 12 pengulangan hangat setelah satu pemanasan.
Dengan nearest-rank, p95 = maksimum untuk n=12. Scan dimulai dari aksi IME sampai
baris keranjang terbangun; checkout diukur pada submit layanan SQLCipher (n=5
masing-masing), di luar waktu modal, cetak atau interaksi printer. Waktu foto
adalah selang dari observasi teks sampai thumbnail SKU pertama, bukan seluruh
viewport. Puncak RSS adalah puncak proses sejak startup dan mencakup pekerjaan
sebelumnya. Metode ini belum mencakup PSS, CPU per fase, I/O atau scroll panjang.

| Perangkat / A | Katalog | Quick p50 / p95 ms | Deep p50 / p95 ms | Scan p95 ms | Commit p95 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Poco F6 | 100 | 351 / 442 | 187 / 276 | 126 | 98 |
| Poco F6 | 1.000 | 339 / 461 | 190 / 270 | 150 | 107 |
| Poco F6 | 5.000 | 353 / 473 | 193 / 312 | 212 | 153 |

Poco F6 A lulus gerbang absolut Quick ≤1.000 ms dan Deep ≤2.000 ms.
RSS pada tahap observasi 359–384 MB desimal. Frame >32 ms teramati
2/534, 1/509, dan 4/551. Tidak ada ANR pada proses uji A.
Audit sebelum/sesudah mencocokkan 6/130/2.107 sidik jari file paket biasa,
`.skybee` dan `.integration` beserta identitas paketnya.
[Bukti Poco A](evidence/m5132/baseline-poco-fixture.json).

Realme C11 menjalankan uji awal dengan 20 SKU, termasuk Quick/Deep Mati,
Nyala-kosong dan Nyala-berfoto. Harness pertama berhenti saat perbandingan
menyeluruh memasukkan perubahan draf/index rutin yang berasal dari mount kasir.
Pemeriksaan perbaikan mengambil baseline setelah mount lalu membandingkan
versi skema dan hash tabel produk, satuan, stok serta penjualan. Uji awal tersebut
belum membuktikan kelulusan regresi. Pengukuran B/C/D dan selisih terhadap
A belum divalidasi pada saat checkpoint. Target foto hangat 500 ms dan
dingin 1.500 ms tetap sekunder. Katalog 10.002 belum diuji.

DV8910 adalah satu perangkat fisik AX810 / DV8947-KIX, Android 11,
endpoint 192.168.0.102:5555. Fase ditunda pada checkpoint pemakaian;
belum dilakukan pemeriksaan ketersediaan untuk eksperimen. Nama/paket CCTV,
force-stop, pembandingan saat CCTV dijeda, dan verifikasi pembukaan kembali
belum dilakukan. Pengaturan stay-awake tidak disentuh pada checkpoint.

## Backup dan kompatibilitas

Fixture Poco A membuat arsip tanpa foto dan memulihkannya pada SQLCipher baru.
Pemeriksaan integritas dan produk contoh lulus. Backup Aman 2.656.352 B
(3,540 d buat; 10,368 d periksa/pulihkan), Backup Sederhana 2.656.385 B
(4,642 d buat; 10,105 d periksa/pulihkan). Format portabel kedua mode
masih versi 2. Kandidat membuat paket pendamping terautentikasi terpisah
yang terikat SHA-256 arsip bisnis, menerima master saja dan membangun kembali
thumbnail. Kode ini hanya probe fixture. Pemulihan dengan foto, pembuktian
korupsi/omisi, lease, ruang disk puncak, antrean checkout dan skala 10k
belum divalidasi pada checkpoint. Biaya upload belum diuji; Drive nyata dan
scheduler tidak digunakan. Pilihan yang layak dievaluasi berikutnya adalah
inklusi manual opsional setelah ukuran, waktu, dan kontrak pemulihan kunci teruji.

Build Web dan fixture Chrome lokal memulihkan workspace sintetis skema 71,
membuka riwayat serta pengaturan dan tidak menawarkan penjadwalan Drive.
Chrome melaporkan aset font simbol cadangan yang absen. Foto tetap
khusus fixture Android; kompatibilitas LAN nyata dan sinkronisasi foto
belum diukur. [Hasil Chrome](evidence/m5132/web.json).

## Gerbang checkpoint

| Gerbang | Status | Rincian |
| --- | --- | --- |
| E01 | PASS untuk fase Poco A | Worktree dan paket khusus; audit data/identitas cocok. DV tertunda. |
| E02 | BLOCKED | Kapabilitas AF/flash Poco tercatat dari package manager. Tap fokus, flash, picker batal/ditolak, dan privasi output kamera belum dibuktikan pada perangkat. |
| E03 | PASS terbatas | Matriks host 18 sumber dan atlas; pengukuran CPU dan atribusi selisih ukuran APK menyusul. |
| E04 | BLOCKED | Host lulus input cacat, penggantian ditolak, pembersihan terarah. Siklus editor/perangkat, crash serta disk penuh belum tuntas. |
| E05 | BLOCKED | Indeks/pemeringkatan Pengaturan dan default fixture lulus host/bukti awal. Pengujian sakelar lengkap dengan preset di perangkat menyusul. |
| E06 | BLOCKED | Rute kasir berjalan pada A dan smoke parsial. Uji checkout sambil foto tertunda dan UI gudang/favorit belum tuntas. |
| E07 | BLOCKED | A Poco selesai. Perangkat lain dan perbandingan A/B/C/D belum lengkap. |
| E08 | BLOCKED | Arsip tanpa foto kedua mode lulus pada Poco A; uji paket pendamping, lease dan konkurensi belum lengkap. |
| E09 | BLOCKED | Sembilan tes host terarah lulus, Web Chrome lulus restore sintetis. Analyzer bersih setelah koreksi. Regresi bersama tambahan belum tuntas. |
| E10 | PASS sebagai checkpoint | Bukti yang selesai tersimpan. Keputusan peluncuran, penggabungan, dan penutupan milestone tetap terbuka. |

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

Setelah checkpoint, pakai urutan A sebelum B/C/D per perangkat, simpan JSON
hasil dan verifikasi ulang paket/pengaturan. Bandingkan p95 kasir terhadap
batas absolut serta overhead sasaran 10% dari A sejenis. Ulangi uji foto
dingin dan viewport, serta ukur antrean checkout/lease backup sebelum
mengubah rekomendasi. Lakukan uji fisik kamera/SAF hanya dengan subjek
dan sumber sintetis. Tunggu persetujuan pemilik untuk perubahan permanen.
