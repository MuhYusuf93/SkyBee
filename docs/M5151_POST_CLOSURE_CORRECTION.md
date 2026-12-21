# Koreksi pascapenutupan M5.15.1

**CLOSED.** Versi `0.5.15+64 / skema 76`. Dasar `0.5.15+63 / skema 75`
pada commit `e12f695`. Status [penerimaan M5.15.1](M5151_ACCEPTANCE.md)
tetap CLOSED. Penutupan dicatat 2026-12-22T05:40:41+07:00 dan didorong ke
GitHub pada commit `09cd70a` sebelum pemasangan final.

## Perubahan

1. Pratinjau edit menjumlahkan saldo tercatat, pembalikan kaki akun asli dari
   jurnal kanonis, dan mutasi pengganti. Akun asal dan tujuan lama serta baru
   muncul bila terdampak. Untuk akun dengan saldo awal belum diketahui, angka
   menunjukkan mutasi tercatat. Peringatan saldo negatif menggunakan hasil
   akhir untuk saldo yang diketahui. Posting memeriksa ulang saldo dan status
   transaksi asli dalam transaksi database.
2. Di **Pengelolaan → Keuangan → Riwayat keuangan → Detail**, Pemilik dapat
   memilih **Koreksi keterangan transaksi laci**, mengubah kategori atau catatan,
   serta memberikan alasan dan autentikasi segar. Revisi bertambah tanpa
   mengubah posting uang, jumlah, waktu, akun, denominasi, atau sesi. Tampilan
   dan filter memakai klasifikasi efektif, dengan klasifikasi asal serta alasan
   yang tersimpan. Perubahan nominal dan pembatalan fisik tetap dibatasi.
3. **Pemulihan transaksi keuangan** tersedia di ringkasan dan form. Operasi yang
   sudah disiapkan disimpan di workspace dengan satu identitas per pengiriman
   dan status menunggu, gagal, atau tersimpan. Hasil tersimpan tetap tampil
   sampai diakui. Coba lagi memakai identitas dan input yang sama. Pengguna
   dapat membuang upaya yang belum tercatat. Dua transaksi terpisah bisa
   mempunyai input identik. Tidak ada PIN atau bukti autentikasi yang disimpan.
   Coba lagi mengecek ulang izin, akun kasir, generation dan syarat posting.
   Restore mempertahankan identitas hasil lama dan menutup antrean yang belum
   selesai dari workspace asal.
4. Filter status dan peran pencatat berlaku untuk transaksi manual. Histori
   membedakan transaksi aktif, dikoreksi, dibatalkan, dan entri pembalik.
   Sumber otomatis mengikuti dokumen asal. Paginasi dan filter tanggal, akun,
   jenis serta kategori tetap dapat digunakan.
5. Skema 76 menambah tabel revisi keterangan, tabel upaya dan tampilan
   klasifikasi efektif secara aditif. Format enkripsi dan pemulihan tetap
   memakai kontrak Backup Aman dan Sederhana. Validator memastikan kaitan
   revisi dengan posting fisik, identitas operasi, dan audit Pemilik. Arsip
   diperiksa sebelum promosi.
6. Referensi versi, indeks alur FIN-04–08 dan jalur menu diselaraskan dengan
   kandidat di panduan aplikasi dan dokumen proyek terkait.

## Cakupan bukti

Fixture Android terisolasi dibangun dengan `tools/test_android.ps1 -PrepareOnly
-BuildMode profile` pada `integration_test/m5151_post_closure_test.dart`.
Runner ADB mempertahankan fixture, memastikan identitas paket dan data,
serta memulai ulang hanya proses integrasi sebelum commit dan sesudah
commit sebelum pengakuan. Sederhana memuat transaksi manual, kategori
khusus dan arsip, modal, prive, transfer, pembalikan dan pengganti, revisi
laci tertutup, saldo residual arsip dan upaya pemulihan. Inspeksi Aman
mencakup jalur validasi bersama. Fixture juga memeriksa promosi Sederhana
yang sah dan penolakan arsip rusak. Bukti akhir dicatat masing-masing per
perangkat.

| Gerbang | Status |
| --- | --- |
| Windows dan analisis | PASS Flutter analyze, domain, pemulihan, widget, kontrak versi dan jurnal terdampak. Pada 10.000 fakta ringkasan 14,179 ms dan dua halaman 48,224 ms. |
| Web staging | PASS Chromium terisolasi. Restore V76 memuat Rp17.000, menyingkirkan upaya tertunda dan mempertahankan hasil yang tidak terduplikasi. Arsip rusak tidak mengganti basis penerima. [Bukti](evidence/m5151-correction/web-result.json). |
| DV8910 / AX810 / DV8947-KIX | PASS SQLCipher ARM32. Dua restart proses, pratinjau Rp800.000, revisi laci, filter, restore Sederhana dan penolakan arsip rusak. [Bukti](evidence/m5151-correction/dv-fixture.json). |
| Realme C11 | PASS SQLCipher ARM32. Dua restart proses, pratinjau Rp800.000, revisi laci, filter, restore Sederhana dan penolakan arsip rusak. [Bukti](evidence/m5151-correction/realme-fixture.json). |
| Poco F6 | PASS SQLCipher ARM64. Dua restart proses, pratinjau Rp800.000, revisi laci, filter, restore Sederhana dan penolakan arsip rusak. [Bukti](evidence/m5151-correction/poco-fixture.json). |
| Identitas APK mandiri | PASS offline. Paket, versi, sertifikat lama, SHA-256, tiga ABI dan alignment 16 KiB cocok. [Bukti](evidence/m5151-correction/standalone-apk.json). |

Transaksi kasir dan trigger checkout tidak diubah. Rangkaian penerimaan
M5.14/M5.15, printer, scanner, Drive dan foto tidak diulang. Eksperimen
M5.13.2 tetap terisolasi dan M5.15.2–M5.15.4 belum dimulai.

Migrasi sintetis V75→V76 mempertahankan 182 tabel pada ketiga fixture.
Restore Sederhana mempertahankan histori kategori, revisi dan kaitan laci.
Poco memverifikasi identitas dan berkas mandiri serta ordinary sebelum
dan sesudah fixture. Uji Windows mencakup saldo akun lama/baru, kegagalan
commit, revokasi izin dan generation baru. UI memeriksa hasil tersimpan
dan kerahasiaan saldo untuk kasir. Uji jurnal 10.000 fakta memeriksa dua
halaman tanpa duplikasi. Backup Aman diperiksa melalui jalur inspeksi
validasi bersama. Format enkripsi, pemulihan rahasia dan checkout tetap
mengikuti kontrak sebelumnya.

DV8910 memakai stay-awake sementara bila dreaming. Nilai awal, nilai uji
dan pemulihan pengaturan diverifikasi. Tidak ada penghentian penampil
CCTV. Keadaan tayang tidak diperiksa.
[Bukti pengaturan](evidence/m5151-correction/dv-power.json).

## Pemasangan final Poco F6

Satu pembaruan in-place `com.example.kasir_app.skybee` dari `0.5.15+63`
ke `0.5.15+64` selesai setelah CLOSED. Checkpoint terenkripsi diverifikasi
sebelum pemasangan. Identitas paket, sertifikat penandatanganan, UID, versi,
dan hash APK terpasang cocok. Seluruh 139 sidik jari berkas mandiri cocok
sebelum startup dan keenam sidik jari berkas paket ordinary tetap cocok.

Startup lulus tanpa penanda fatal. Migrasi V75→V76 mempertahankan isi 181
tabel asal pada perangkat pemilik. Pemeriksaan startup mencakup 183 tabel,
foreign key valid dan `quick_check` menghasilkan `ok`.
[Bukti pemasangan dan startup](evidence/m5151-correction/poco-final-rollout.json).
