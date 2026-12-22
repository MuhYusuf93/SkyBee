# Penerimaan M5.15.2 · Pencairan Dana & Rekonsiliasi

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
