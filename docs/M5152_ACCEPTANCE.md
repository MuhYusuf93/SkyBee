# Penerimaan M5.15.2 · Pencairan Dana & Rekonsiliasi

## Koreksi audit · V78 · OPEN

Kandidat koreksi sumber `0.5.15+66 / V78` melanjutkan `84919f4`.
Pemilik mengonfirmasi Realme C11 tersedia kembali. Matriks koreksi wajib lulus
pada DV8910, Realme C11 dan Poco F6 sebelum penutupan. Instalasi mandiri terakhir
yang terverifikasi masih `0.5.15+64 / V76`.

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
Rekonsiliasi, tinjauan dan pencocokan tidak membuat pergerakan kas. Versi
terkoreksi tetap OPEN sampai bukti penerimaan selesai. Bukti historis V77
di bawah ini merujuk kandidat sebelumnya.

### Bukti kandidat koreksi

- Host Windows menguji ulang 13 kasus terarah. Uji baru memuat pencairan
  Rp495.000 dari lot awal Rp500.000 dengan biaya Rp5.000, refund tunai
  Rp40.000 dengan QRIS terpisah, refund lintas dua penyedia, revisi serta
  offset fee, saldo laci ON/OFF, dan satu pencairan 105 alokasi. Jalur
  rekening tujuan alternatif mempertahankan default lama yang diarsipkan.
  Uji akhir juga menolak bruto yang digelembungkan meski payload dan jurnal
  tetap seimbang serta mencegah duplikasi saat pencocokan dibuka ulang
  sebelum sumber asal dikoreksi. [Bukti host](evidence/m5152-audit/host.json).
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
  menyatakan hasil p95 checkout Android.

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
