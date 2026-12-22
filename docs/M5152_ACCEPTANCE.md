# Penerimaan M5.15.2 · Pencairan Dana & Rekonsiliasi

## Koreksi audit · V78 · CLOSED

Koreksi `0.5.15+66 / V78` melanjutkan `84919f4`. Sumber aplikasi untuk APK
final adalah `db09b707e271a1746846ec7e4349d98ac7605a72`.
Matriks fisik selesai pada DV8910, Realme C11 dan Poco F6. Penutupan
dicatat pada 23 Desember 2026 pukul 02.40 WIB. Saat penutupan, Poco F6
masih memakai `0.5.15+64 / V76`. Pemasangan sesudah penutupan dicatat terpisah.

| Temuan | Kontrak perbaikan |
| --- | --- |
| 9.1 | Lot saldo awal positif memakai sumber jurnal, bukti cutoff atau pembukaan individual, dan audit Pemilik. |
| 9.2 | Refund tunai atau langsung yang terbukti tidak mengurangi hak pencairan penyedia lain. Potongan memakai instrumen keluar dan mapping historis. |
| 9.3 | Bruto dibatasi sisa lot terpilih. Tautan tindak lanjut dibatasi pada pokok belum selesai yang berasal dari lot bersama. Pemilik dapat mengklasifikasikan klaim historis yang melampaui bukti dalam tinjauan observasional. |
| 9.4 | Revisi fee memakai selisih yang masih jatuh tempo dan diperiksa ulang saat catat. Kredit penyedia dapat ditautkan ke kewajiban fee yang terbukti pada penyedia sama tanpa menambah posting bank atau biaya. |
| 9.5 | Pemilik dapat menyelesaikan kewajiban lama saat fitur nonaktif. Tujuan aktual boleh berbeda dari default bila akun bank/dompet aktif, tanpa memindahkan default atau histori. |
| 9.6 | Dialog menampilkan posting lokal yang relevan. Pemilik dapat membuka sumber untuk koreksi atau pembalikan. Referensi penerimaan atau biaya yang cocok dan masih terkait ke posting aktif menghalangi pengiriman ganda. |
| 9.7 | Ringkasan sisa tak terklasifikasi menghitung per sumber setelah potongan refund yang sah. Pembalikan mengaktifkan kembali sisa yang terkait. |
| 9.8 | Pilih penerimaan lintas halaman dalam rentang hingga 366 hari dan satu pencairan sampai 250 kaki. Form menampilkan tanggal, sumber, pokok, tujuan aktual, biaya dan cakupan perkiraan. |

Semua perubahan finansial baru mengikuti otorisasi Pemilik dan bukti sumber.
Rekonsiliasi, tinjauan dan pencocokan tidak membuat pergerakan kas. Bukti
historis V77 di bawah ini merujuk kandidat sebelumnya.

### Bukti kandidat koreksi

- Host Windows menguji ulang 13 kasus terarah. Uji baru memuat pencairan
  Rp495.000 dari lot awal Rp500.000 dengan biaya Rp5.000, refund tunai
  Rp40.000 dengan QRIS terpisah, refund lintas dua penyedia, revisi serta
  offset fee, saldo laci ON/OFF, dan satu pencairan 105 alokasi. Jalur
  rekening tujuan alternatif mempertahankan default lama yang diarsipkan.
  Uji akhir juga menolak bruto yang digelembungkan meski payload dan jurnal
  tetap seimbang serta mencegah duplikasi saat pencocokan dibuka ulang
  sebelum sumber asal dikoreksi. Delapan kasus terarah dijalankan ulang,
  dilanjutkan uji fee yang dikonfirmasi nol lalu ditarik, refund setelah
  pencairan asal selesai, dan tinjauan pembulatan yang mempertahankan
  selisih Rp3.000 beserta seluruh saldo. Refund Rp40.000 dari rekening bank
  terpetakan tidak mengubah hak QRIS Rp120.000. Refund luar sistem tanpa
  bukti berikutnya membuat sisa Rp60.000 perlu diperiksa sebelum dicairkan.
  [Bukti host](evidence/m5152-audit/host.json).
- Chromium memulihkan V78 dengan setoran Rp990.000 dan sisa Rp3.000.
  Percobaan ulang tidak menggandakan posting. Arsip yang tidak konsisten
  ditolak sebelum promosi. [Bukti Chromium](evidence/m5152-audit/web-result.json).
- Putaran awal V78 pada Realme C11 dan DV8910 memakai APK profile SHA-256
  `70535f5b7128467cd0d6d5ebc836cede30544c2bce4e52579ae7ad572eda46c7`.
  Masing-masing mempertahankan fakta 184 tabel V76 dan 196 tabel V77,
  menyelesaikan dua restart, memulihkan Sederhana, menginspeksi Aman,
  serta menolak arsip korup tanpa mengganti data penerima. Putaran yang
  menguji kedua restart pada batch 102 alokasi dicatat terpisah.
  [Realme C11](evidence/m5152-audit/realme-first.json) ·
  [DV8910](evidence/m5152-audit/dv-first.json).
- APK mandiri +66 telah diperiksa secara offline untuk identitas paket,
  versi, sertifikat, 3 ABI, alignment 16 KiB, dan hash. Bukti startup baru
  dapat berasal dari pemasangan final sesudah CLOSED.
  [Bukti APK](evidence/m5152-audit/standalone-apk.json).
- Pembuatan penjualan normal tetap memakai pemetaan dan proyeksi tender
  sebelumnya. Tampilan baru dan agregasi pencairan berjalan di jalur
  Pengelolaan. Guard dependensi pembayaran hanya berlaku untuk pembalikan.
  Fixture mengukur jalur pencairan dan sampel nominal checkout, tanpa
  menyatakan hasil p95 checkout Android. Ambang p95 submit 1.200 ms untuk
  pengujian keuangan Android tetap berlaku. [Penerimaan M5.15](M515_ACCEPTANCE.md).

### Penerimaan native batch dan restart

Ketiga perangkat mempertahankan fakta seluruh 184 tabel V76 dan 196 tabel
V77 pada migrasi V78. Fixture juga memeriksa saldo laci ON/OFF, penyedia
terpisah pada Campuran, fee/kredit terbukti, pemulihan kasir terhambat, backup
Sederhana dan inspeksi Aman. Arsip yang tidak konsisten ditolak sebelum
promosi. Pencairan 102 lot melewati dua restart proses. Setelah lanjut dan
retry, saldo bank fixture Rp8.003.000 dan sisa pokok nol pada ketiganya.

| Perangkat fisik | Hasil batch dan restart | Pratinjau rentang | Persiapan, otorisasi, posting, dan pengakuan | Bukti |
| --- | --- | ---: | ---: | --- |
| DV8910 / AX810 / DV8947-KIX | Lulus · Android 11, SQLCipher ARM32 | 241,261 ms | 4.239,314 ms | [Bukti DV8910](evidence/m5152-audit/dv-fixture.json) |
| Realme C11 / RMX3231 | Lulus · pengujian native dilakukan pada perangkat fisik | 233,750 ms | 4.712,665 ms | [Bukti Realme C11](evidence/m5152-audit/realme-fixture.json) |
| Poco F6 / peridot | Lulus · SQLCipher ARM64 | 34,386 ms | 1.029,407 ms | [Bukti Poco F6](evidence/m5152-audit/poco-fixture.json) |

Setiap angka memakai satu sampel profile atas 105 alokasi dengan bruto
Rp4.660.000. Waktu pertama mengukur pembacaan seleksi rentang. Waktu kedua
meliputi penyiapan permintaan, verifikasi baru Pemilik, satu transaksi atomik,
dan pengakuan penyelesaian. Pemantauan kandidat terminal tidak mencatat ANR.
Identitas dan sidik jari fixture lama dipertahankan. Pada Poco F6, 141 berkas
mandiri dan enam berkas ordinary yang diperiksa tetap cocok. Di DV8910 dan
Realme C11 kedua paket tersebut tidak terpasang pada pengguna yang diuji.
[Identitas fixture batch](evidence/m5152-audit/fixture-apk.json).

### Pemeriksaan perubahan akhir

Fixture terpisah memakai sumber aplikasi yang sama dengan APK mandiri.
Jalurnya mencakup ringkasan selisih di tiga layar, navigasi dengan input
arah dan pilih yang disimulasikan pada Android fisik, rekening aktual dalam
riwayat, klasifikasi bruto V77, referensi biaya yang sudah tercatat, serta
fee nol dan observasi yang ditarik. Restore arsip sehat mempertahankan
selisih Rp3.000. Arsip seimbang yang memuat klaim tumpang tindih ditolak
sebelum promosi dan sidik jari penerima tetap sama. Satu sampel per kueri
diambil pada fixture ringkasan dan riwayat berisi satu pencairan dengan
selisih. Waktu kueri bukan pengukuran render atau p95.
[Identitas fixture pemeriksaan akhir](evidence/m5152-audit/overview-apk.json).

| Perangkat | Hasil akhir | Selisih | Riwayat | Kandidat pencocokan | Bukti |
| --- | --- | ---: | ---: | ---: | --- |
| DV8910 | Lulus | 219,559 ms | 218,453 ms | 241,506 ms | [Bukti DV8910](evidence/m5152-audit/dv-overview.json) |
| Realme C11 | Lulus | 198,928 ms | 200,176 ms | 199,632 ms | [Bukti Realme C11](evidence/m5152-audit/realme-overview.json) |
| Poco F6 | Lulus | 36,331 ms | 23,781 ms | 22,395 ms | [Bukti Poco F6](evidence/m5152-audit/poco-overview.json) |

Perintah host terarah mencakup `flutter test --no-pub --concurrency=1
--timeout=4m test/m5152_settlement_test.dart test/m5152_audit_test.dart
test/m515_finance_widgets_test.dart --reporter expanded`. Fixture native
memakai `tools/test_android.ps1 -PrepareOnly -BuildMode profile` dan
`tools/run_m510_android.py --require-inactive-protected --retain-candidate`.
`flutter analyze --no-pub` dan formatter dijalankan pada sumber akhir.
Uji printer, scanner, transport Google Drive dan suite historis yang tidak
terdampak tidak diulang. Bukti V77 hanya dipertahankan untuk histori dan
kontrak yang dependensinya tetap sama, termasuk daftar tujuan pencarian.

DV8910 menjalankan stay-awake sementara pada dua sesi yang mulai dreaming.
Nilai `0` diubah ke `7` hanya selama uji tersebut, lalu nilai `0` dibaca
ulang setelah pemulihan. Sesi batch mulai Awake dan nilai tetap `0`.
Penampil CCTV tidak dihentikan. Keadaan tayang tidak diperiksa.
[Bukti pengaturan daya DV8910](evidence/m5152-audit/dv-power.json).

### Pemasangan mandiri setelah penutupan

Commit penutupan `7f4ececb85543e729a5566087935aa0645bc5aec` telah tercatat
di GitHub sebelum satu pemasangan in-place +64→+66 pada Poco F6, 23 Desember
2026 pukul 02.40.50 WIB. Paket `com.example.kasir_app.skybee`, sertifikat
penandatanganan dan UID cocok. SHA-256 instalasi sama dengan artefak yang
diverifikasi offline. Checkpoint basis data terenkripsi diverifikasi sebelum
pemasangan. Sebanyak 141 sidik jari berkas mandiri cocok sebelum startup,
dan enam sidik jari serta identitas paket ordinary tetap sama.

Startup menampilkan kasir. Migrasi V76→V78 mempertahankan fakta 183 tabel
dari instalasi yang ada. Pemeriksaan startup V78 mencakup 198 tabel,
foreign key valid, `quick_check=ok`, dan tanpa penanda fatal. Seluruh
transaksi uji dijalankan hanya pada paket integrasi. M5.15.1 tetap CLOSED.
M5.15.3 dan M5.15.4 belum dimulai, dan worktree eksperimen M5.13.2 tetap
pada `c69752a`. [Bukti pemasangan mandiri](evidence/m5152-audit/poco-rollout.json).

## Penerimaan historis kandidat V77

**OPEN.** Kandidat `0.5.15+65 / V77`, berdasarkan `4a23f0f`.
Pemilik menyatakan Realme C11 belum tersedia dan meminta milestone tetap OPEN
sampai perangkat diuji. Instalasi mandiri terakhir yang terverifikasi tetap
`0.5.15+64 / V76`, sesuai [bukti rollout M5.15.1](evidence/m5151-correction/poco-final-rollout.json).

## Kontrak kandidat

- Satu akun dana belum cair mewakili satu penyedia. Pemetaan historis menentukan
  kaki akun pada pembayaran penjualan dan Kasbon. Transfer dan dompet memakai
  penerimaan langsung atau tertunda menurut tujuan terpetakan. Metode yang
  memerlukan akun pending tetap memakai aturan yang lama. Konfigurasi tujuan
  pencairan tidak menulis ulang pembayaran. Lot pembukaan individual memerlukan
  posisi awal terkonfirmasi dengan jejak audit. Posisi historis tanpa bukti
  tetap di luar alokasi.
- Alokasi pencairan merujuk kaki tender, bukan total nota. Pokok terbukti
  dikurangi dari akun penyedia. Jurnal menambahkan dana yang benar-benar masuk
  serta biaya aktual terdokumentasi. Potongan dengan sumber refund lama yang
  didukung memakai kembali posisi refund tak terklasifikasi atau clearing biaya.
  Referensi yang aktif unik pada penyedia. Koreksi mencatat pembalikan yang
  meniadakan kaki asal dengan nominal sama, serta mempertahankan histori.
- Selisih bruto dan nominal yang bisa dijelaskan tetap menjadi bagian sisa
  pokok penyedia. Nilai ini tidak diatribusikan secara otomatis pada pembayaran
  tertentu dan tidak dihapus dengan aturan pembulatan. Bukti mutasi dapat
  menyimpan nominal eksternal yang belum didukung pencairan. Tinjauan dapat
  menautkan pencairan lanjutan yang sudah diposting untuk lot terkait. Tinjauan
  saja mempertahankan selisih. Pembalikan pencairan lanjutan membuka selisih
  kembali tanpa menghapus tinjauan.
- Rekonsiliasi membandingkan saldo pada cutoff yang sama, menyimpan hasil
  asli, dan tidak membuat posting. Untuk laci fisik, bukti yang didukung
  berasal dari hasil hitung saat penutupan. Tautan bukti mutasi memakai nominal
  yang masih tersedia pada kedua sisi. Pembalikan sumber menandai tautan untuk
  ditinjau, dan Pemilik dapat membuka ulang dengan alasan. Pengamatan lama
  mempertahankan saldo aslinya ketika hasil perbandingan ulang berubah.
- Resolusi kasir memerlukan otorisasi segar Pemilik dan alasan. Sumber yang
  sudah diposting tetap ada. Pengiriman tanpa posting dihentikan dan ID-nya
  ditolak bila dikirim kembali. Audit tersimpan melewati restore.

## Bukti yang telah dijalankan

| Gerbang | Hasil |
| --- | --- |
| Windows SQLite | PASS 13 kasus terarah. Contoh Rp993.000 bersih dan Rp7.000 biaya, pembalikan, Rp3.000 sisa, penerimaan transfer langsung, perbandingan saldo, tautan yang perlu ditinjau dan dibuka ulang, serta resolusi upaya kasir pending/gagal/tersimpan. Batch sebagian Rp600.000 menyisakan Rp400.000. Potongan refund dan biaya yang sudah diposting menutup posisi clearing tanpa menggandakan biaya. Rute ID/EN dibuka dari pencarian pada lebar 320 px dan skala teks 2×. [Bukti](evidence/m5152/host.json). |
| DV8910 / AX810 / DV8947-KIX | PASS Android 11 SQLCipher ARM32 melalui `192.168.0.102:5555`. Dua restart aktual dan 184 tabel lama utuh. Pemulihan Sederhana, inspeksi Aman, penolakan arsip rusak, dan integritas penerima lulus. [Bukti](evidence/m5152/dv-fixture.json). |
| Realme C11 | BELUM DIUJI. Pemilik menyatakan perangkat belum tersedia. Gerbang penutupan tetap wajib. |
| Poco F6 | PASS SQLCipher ARM64. Dua restart aktual, 184 tabel lama utuh, pemulihan Sederhana dan inspeksi Aman, penolakan arsip rusak, serta integritas penerima. 141 sidik jari paket mandiri dan enam sidik jari paket ordinary cocok. [Bukti](evidence/m5152/poco-fixture.json). |
| Web | PASS staging dan promosi Chromium. Saldo masuk Rp990.000, selisih Rp3.000 masih ada, dan retry tidak menggandakan posting. Arsip rusak ditolak sebelum promosi. [Bukti](evidence/m5152/web-result.json). |
| APK mandiri | PASS identitas offline, sertifikat yang sama, tiga ABI, alignment 16 KiB, dan SHA-256. Paket belum dipasang. [Bukti APK](evidence/m5152/standalone-apk.json). |

Uji arsip dan restart native memakai `integration_test/m5152_settlement_test.dart`
dengan `tools/test_android.ps1 -PrepareOnly -BuildMode profile` lalu runner
ADB in-place pada `com.example.kasir_app.integration`. Pengujian Chromium
memakai `integration_test/m5152_settlement_web_flow.dart`.

Kedua perangkat menguji kandidat profile dengan SHA-256 `0dcd57581e44bcc6b7cfb541fc1002c30c1c2a5f1e3e528bd85cfc1671c1d5dd`.
Fixture mempertahankan UID dan berkas fixture sebelumnya. DV8910 semula
dreaming pada putaran awal. Stay-awake sementara berubah dari `0` ke `7`
lalu kembali ke `0`. Putaran kandidat berikutnya mulai Awake dan pengaturan
tetap `0`. Penampil CCTV tidak dihentikan. Keadaan tayang tidak diperiksa.
[Bukti wakefulness](evidence/m5152/dv-power.json).

`flutter analyze --no-pub` bersih. Suite historis yang tidak terdampak,
printer, scanner, dan transfer Google Drive tidak dijalankan ulang.

Build fixture profile memakai `KASIR_FIXTURE_BACKGROUND_PAUSED=true` dan
nilai unik `KASIR_SETTLEMENT_FIXTURE`. Runner `tools/run_m510_android.py`
memakai penanda `M5152_RESTART_BEFORE`, `M5152_RESTART_AFTER`, serta
`M5152_RESULT`. Pengujian Web memakai `KASIR_M5152_WEB=true` dan profil
Chromium terisolasi. Build fixture hanya boleh dipasang in-place pada paket
integrasi yang identitas dan sertifikatnya telah cocok.

Pencarian pengaturan Android V77 terverifikasi memiliki 165 ID yang berlaku,
empat lebih banyak dari V76. Empat jalur yang ditambahkan memakai skema minimum
V77 dan mengikuti akses Pengelolaan Pemilik.

Pengukuran host pada 10.000 fakta jurnal mencatat 16,685 ms untuk ringkasan
dan 56,291 ms untuk dua halaman. Empat checkout sintetis termasuk persiapan
keranjang selesai dalam 227 ms total pada fixture Windows. Sampel ini tidak
menjadi pengukuran p95 checkout perangkat fisik. Jalur payout dan pencocokan
berjalan melalui Pengelolaan. Guard pembayaran baru memeriksa dependensi
alokasi hanya saat `reverses_payment_id` terisi. Posting checkout dan pemetaan
tender yang normal tetap memakai proyeksi V74–V76.

Kontrak V77 tidak mengubah algoritme atau format enkripsi. CSV, API bank,
sinkronisasi dan pergerakan uang sungguhan berada di luar cakupan. Penerimaan
historis M5.15.1 tetap CLOSED. M5.13.2 tetap terisolasi. M5.15.3 dan M5.15.4
belum dimulai.

## Penyempurnaan akhir pascapenutupan · 23 Desember 2026 · COMPLETE

Penerimaan ini melanjutkan M5.15.2 yang sudah CLOSED. Penyempurnaan
`0.5.15+67 / V79` selesai pada 23 Desember 2026 pukul 05.09 WIB.
Artefak mandiri dibangun dari `78adcb2d09b4dd57b7fb0d1b15a30892dab29f4b`.
Saat penyelesaian, Poco F6 masih memakai `0.5.15+66 / V78`. Bukti pemasangan
sesudah penyelesaian dicatat terpisah.

| Temuan | Kontrak penyempurnaan V79 |
| --- | --- |
| 9.1 | Status preset tetap. Pemilik dapat menyelesaikan lot yang sudah tercatat saat opsi pencairan mati. Pengamatan dan bukti baru di luar selisih yang tercatat tetap mengikuti opsi aktif. Bukti atas selisih lama memakai cutoff, arah dan sisa nominal yang sama. |
| 9.2 | Koreksi penggunaan kredit menambah pembalikan tertaut. Koreksi dependen dilakukan dari yang terbaru. Layar posisi biaya menyediakan pagination dan filter posisi, serta riwayat penggunaan kredit yang dapat dikoreksi. |
| 9.3 | Klaim eksternal Rp150.000 pada lot Rp100.000 yang membayar Rp70.000 mempertahankan Rp50.000 bruto belum didukung dan Rp30.000 sisa yang didukung. Tautan histori dibatasi pokok bersama yang terbukti. |
| 9.4 | Refund Rp500.000 dapat dipotong Rp200.000 lalu Rp300.000. Setelah potongan pertama, Rp300.000 tetap terlihat. Pembalikan dan restore mempertahankan fakta refund, clearing dan saldo. |
| 9.5 | Satu payout menyimpan hingga 320 kaki dalam satu transaksi serta satu posting bank, dengan batas payload 32.768 karakter. Pencairan yang melampaui batas tetap belum tercatat. Editor alokasi menampilkan 25 baris per halaman, dengan nomor nota atau jenis sumber yang jelas. |

### Bukti penyempurnaan

Fixture SQLCipher memakai `integration_test/m5152_settlement_test.dart` untuk
migrasi, refund, kredit, batch dan dua restart. Fixture
`integration_test/m5152_refinement_review_test.dart` menguji jalur yang berubah
sesudah build batch, yaitu pembatasan bukti rekonsiliasi dan kapasitas tautan
klaim historis. Pemisahan ini mempertahankan hasil batch, fee dan refund dari
sumber yang dependensinya sama. Commit perbaikan format akhir hanya menambahkan
kurung kurawal tanpa mengubah jalur eksekusi. Host menguji kasus finansial dan
antarmuka yang terdampak. Chromium memakai `integration_test/m5152_settlement_web_flow.dart`
untuk promosi arsip sehat, retry serta penolakan bruto yang terlalu tinggi
meski jurnal dan payload konsisten. [Bukti Chromium](evidence/m5152-refinement/web-result.json).

Fixture 320 mengambil satu sampel build profile. Waktu pratinjau mengukur
kueri pemilihan lintas halaman, persiapan menyimpan permintaan persisten,
dan waktu posting mencakup otorisasi segar serta commit atomik. Pencairan
lain di luar rentang tetap tertunda. Data fixture memakai 321 penerimaan
yang memenuhi syarat pada cakupan luas untuk memeriksa batas. Angka ini
bukan p95. Jalur checkout biasa dan proyeksi tender tidak berubah. Pemicu
dependensi pembayaran memakai jalur pembalikan. Bukti p95 checkout lama
dipertahankan untuk kontrak yang tidak berubah. Printer, scanner dan
transport Google Drive tidak diuji ulang.

| Perangkat | Batch 320 | Pratinjau / Persiapan / Otorisasi dan posting | Pemeriksaan akhir |
| --- | --- | --- | --- |
| DV8910 | Lulus | 320 ms / 300 ms / 4.377 ms | [Batch](evidence/m5152-refinement/dv-fixture.json) · [Rekonsiliasi](evidence/m5152-refinement/dv-review.json) |
| Realme C11 | Lulus | 317 ms / 265 ms / 5.329 ms | [Batch](evidence/m5152-refinement/realme-fixture.json) · [Migrasi](evidence/m5152-refinement/realme-migration.json) · [Refund dan biaya](evidence/m5152-refinement/realme-fee.json) · [Rekonsiliasi](evidence/m5152-refinement/realme-review.json) |
| Poco F6 | Lulus | 102 ms / 29 ms / 1.066 ms | [Batch](evidence/m5152-refinement/poco-fixture.json) · [Rekonsiliasi](evidence/m5152-refinement/poco-review.json) |

Ketiga perangkat mempertahankan fakta 199 tabel V78 dan 196 tabel V77,
melewati dua restart pada payout 320 alokasi, dan menolak kerusakan arsip
sebelum perubahan data penerima. Pemeriksaan terminal tidak mencatat ANR
atau penanda keluar kandidat. Putaran DV8910 yang mulai dreaming memakai
stay-awake sementara `0`→`7`→`0`. Putaran berikutnya mulai Awake dan tidak
mengubah nilai `0`. Penampil CCTV tidak dihentikan. Keadaan tayang tidak
diperiksa. Pada Poco F6, 143 sidik jari berkas mandiri dan enam sidik jari
paket ordinary tetap cocok pada kedua putaran.
[Bukti gangguan awal Realme](evidence/m5152-refinement/realme-interrupted.json) ·
[Ulang pertama](evidence/m5152-refinement/realme-retry-interrupted.json) ·
[Putaran gabungan terpisah yang terhambat](evidence/m5152-refinement/realme-finance-interrupted.json).

Realme menyelesaikan migrasi, fee, batch dan rekonsiliasi dalam putaran
terpisah setelah gangguan USB. Fixture batch Realme memakai 41 checkout
sintetis dengan tender campuran untuk menyediakan 320 kaki pencairan pada
rentang yang diuji. Jumlah alokasi, transaksi atomik, identitas payout,
postingan bank, biaya, retry dan dua restart diverifikasi secara langsung.
DV8910 dan Poco F6 memakai penerimaan dengan satu tender per nota.
Bukti tidak mencatat perubahan pada identitas fixture atau berkas fixture lama.
[Bukti daya DV8910](evidence/m5152-refinement/dv-power.json) ·
[Host](evidence/m5152-refinement/host.json) ·
[Verifikasi APK offline](evidence/m5152-refinement/standalone-apk.json).

### Pemasangan sesudah penyempurnaan

Commit COMPLETE `49eefeb6fcabeb5f8c11998fedeead8f1af04aff` sudah tercatat
di GitHub sebelum satu pemasangan in-place +66→+67 pada Poco F6, 23 Desember
2026 pukul 05.10.07 WIB. SHA-256 APK yang terpasang cocok dengan artefak
offline. Paket, sertifikat, UID dan checkpoint basis data terenkripsi
terverifikasi. Sebelum startup, 143 sidik jari berkas mandiri cocok. Enam
sidik jari dan identitas paket ordinary tetap sama.

Startup menampilkan kasir. Migrasi V78→V79 mempertahankan fakta 198 tabel
dari pemasangan yang ada. Pemeriksaan startup V79 mencakup 200 tabel.
Foreign key valid, `quick_check=ok`, dan tidak ada penanda fatal. M5.15.2
tetap CLOSED. M5.15.3 dan M5.15.4 belum dimulai, dan worktree eksperimen
M5.13.2 tetap terisolasi.
[Bukti pemasangan +67](evidence/m5152-refinement/poco-rollout.json).
