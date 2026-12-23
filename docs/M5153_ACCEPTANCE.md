# M5.15.3 · Laporan Keuangan Usaha

**CLOSED, 24 Desember 2026.** Rilis `0.5.15+68 / V80`. Dasar `f6583be`,
versi `0.5.15+67 / V79`. M5.15.2 dan penyempurnaan akhirnya tetap selesai.

## Penyempurnaan terarah 9.1–9.3

Dasar peninjauan `3d1b232`. Penyempurnaan mempertahankan kandidat
`0.5.15+68 / V80` dan migrasi aditif yang sudah diterima.

| Temuan | Kontrak verifikasi |
| --- | --- |
| 9.1 | Pilihan kelompok membawa kunci akun, kategori, nama historis dan label bawaan secara utuh. Dua kelompok biaya aktual menghasilkan Rp7.000 dan Rp2.000. Rincian tanpa pilihan kelompok menghasilkan Rp9.000. Kategori historis 27 kaki tetap berjumlah Rp25.000 setelah pembalikan dan pergantian halaman. |
| 9.2 | Ringkasan Sederhana membuka saldo akun cutoff, termasuk akun arsip. Bank Rp1.000.000 masuk subtotal diketahui. Saldo laci belum diketahui, sedangkan perubahan Rp100.000 tetap terlihat. Dompet nol terkonfirmasi dan dana belum cair Rp50.000 terpisah. Layar dan ekspor mengambil komponen saldo yang sama. |
| 9.3 | DV8910 menjalankan penulisan dan pembacaan kembali PDF/CSV melalui pemilih Android pada paket integrasi. Izin MiXplorer terbatas pada folder lokal pengujian dan dua berkas sintetis. |

Pemeriksaan Windows menjalankan lima uji terarah, termasuk fixture historis,
CSV bertanda, paginasi, saldo campuran, sidik jari fakta dan angka utama
M5.15.3. Analisis statis bersih. Chromium mengulang pemeriksaan nilai,
ekspor PDF/CSV, dan kesamaan sidik jari jurnal. SQLCipher Android menolak
NULL sebagai argumen kueri. Predikat akhir memakai `IS NULL` untuk kunci
kosong dan parameter untuk nilai lainnya.
[Bukti Chromium](evidence/m5153/refinement-chromium.json).

| Perangkat | Bukti penyempurnaan baru |
| --- | --- |
| Poco F6 | PASS untuk detail kelompok Rp2.000 dari dua kaki bertanda, rincian saldo pada Ringkasan, PDF/CSV, dan retensi seluruh sidik jari paket biasa serta mandiri. [Fixture](evidence/m5153/poco-refinement.json). |
| Realme C11 | PASS pada 23 Desember 2026 setelah perangkat tersedia kembali. Fixture ARM32 yang sama dengan DV8910 memverifikasi rincian kelompok Rp2.000 dari dua kaki bertanda, subtotal dana diketahui Rp1.000.000 dan mutasi Rp100.000, PDF 43.538 byte, CSV 6.972 byte, serta kesamaan sidik jari fakta dan data fixture sebelumnya. [Fixture](evidence/m5153/realme-refinement.json). |
| DV8910 | PASS untuk rincian kelompok, Ringkasan, pembuatan PDF/CSV, retensi fakta/sandbox pada ARM32, serta penulisan dan pembacaan kembali lewat pemilih Android. Pemilik memilih dua tujuan di folder uji dengan ikon centang MiXplorer. PDF 43.538 byte dan CSV 6.972 byte lulus pembacaan ulang, verifikasi SHA-256 dan isi fixture. [Fixture](evidence/m5153/dv-refinement.json) · [Pemilih dokumen](evidence/m5153/dv-refinement-document-picker.json). |

Percobaan sebelumnya berhenti di dialog privasi atau batas waktu pemilih.
Pemilik dapat menelusuri folder pada percobaan lanjutan. Mode bantuan
memberikan tiga menit per pemilihan dalam paket integrasi. Setelah
percobaan yang melewati batas waktu, MiXplorer membuat placeholder PDF
0 byte yang kemudian dibersihkan. Percobaan lulus hanya menggunakan dua
berkas sintetis dalam folder lokal khusus. Tidak diperlukan izin akses
seluruh berkas. Kedua berkas dan folder telah dibersihkan. Pengaturan
stay-awake tetap bernilai awal `0`.
[Riwayat batas waktu](evidence/m5153/dv-refinement-picker-assisted-timeouts.json).

APK penyempurnaan diperiksa offline dengan sertifikat dan identitas paket
yang sama. Tidak ada pemasangan mandiri selama status OPEN.
[Bukti APK](evidence/m5153/refinement-standalone-apk.json).

Penerimaan dasar di bawah tetap berlaku untuk jalur migrasi, restore, dan
pemilih Android pada Realme/Poco yang tidak diubah.

## Pemetaan sumber

| Angka | Jenis | Sumber dan batas |
| --- | --- | --- |
| Penjualan operasional | Mutasi periode | Snapshot penjualan, pembatalan, retur, diskon dan pajak barang yang juga dipakai laporan operasional. Tampil terpisah ketika periode melintasi cutover. |
| Penjualan tercatat, HPP dan laba kotor | Mutasi periode | Snapshot yang sama dengan syarat header jurnal penjualan atau koreksi telah diposting. Pendapatan barang bersih dari pajak dan admin. Baris HPP diketahui termasuk nol eksplisit. Laba parsial memakai pendapatan kohort yang diketahui. Cakupan memakai `Σ abs(neto barang yang diketahui) / Σ abs(neto seluruh aktivitas)`. |
| Pendapatan administrasi, pemasukan lain, biaya operasional, biaya penyedia | Mutasi periode | Kaki `admin`, `otherIncome`, `operatingExpense` dan `providerCost`. Koreksi mengikuti tanda jurnal. Biaya ditahan saat pencairan dan revisi biaya refund diakui sesuai posting aktual. Estimasi MDR tidak masuk hasil. |
| Dana tersedia | Saldo per tanggal | Kaki jurnal akun laci, cadangan, bank dan dompet digital. Saldo awal terkonfirmasi diperlukan untuk subtotal diketahui. Akun arsip tetap terpisah. Dana belum cair, akun lain dan gerakan belum terpetakan diperlihatkan dengan batasnya. |
| Arus operasional, investasi dan pendanaan | Mutasi periode | Kaki akun dana aktual, diklasifikasikan oleh jenis sumber. Pencairan memakai nilai bersih masuk. Transfer berpasangan antara dua akun dana tersedia netral di agregat. Pembukaan adalah penyesuaian. |
| Piutang, tagihan supplier, kredit dan refund | Saldo per tanggal dan mutasi | Posisi awal kanonis ditambah kaki jurnal penjualan, pembayaran, alokasi, retur, refund, tagihan dan kredit. Kaki lawan dan saldo pencairan di luar peran terkait tidak digandakan. |
| Dana menunggu pencairan | Saldo per tanggal dan mutasi | Posisi akun `pending` dan kaki pencairan yang didukung, mengikuti status pembalikan di cutoff. Nilai yang tersedia di bank tetap pada akun dana aktual. |
| Persediaan | Saldo per tanggal | Posisi jurnal inventaris pada cutoff dan perubahan historis. Nilai diketahui ditandai parsial bila ada biaya tak lengkap. Nilai master saat ini tidak dipakai sebagai nilai tanggal lampau. |
| Aset usaha dan pokok pinjaman | Saldo tercatat, cakupan parsial | Kaki `businessAsset` dan `loanPrincipal` dari sumber manual, termasuk pembalikan. Tidak ada penilaian pasar, penyusutan atau saldo awal yang diinferensikan. |
| Pajak dipungut dan kliring penyedia | Saldo jurnal terpisah | Kaki `tax` dan `providerClearing`. Bukti ini belum menetapkan seluruh kewajiban yang masih harus dibayar sehingga ditampilkan di luar subtotal kewajiban. |
| Selisih dan observasi | Selisih sumber atau pengamatan | Rumus V79 membatasi sisa pokok yang didukung dan bruto eksternal. Timeline mengecualikan observasi dan tinjauan sesudah batas. Pengamatan dan pencocokan tidak mengubah arus kas. |

Ringkasan sebelum aktivasi memakai riwayat operasional yang sudah ada.
Laporan tidak menulis transaksi. V80 menambahkan kolom opsional
`store_feature_policy.business_report_flags` untuk menampung pilihan
Pemilik lintas backup dan restore. NULL menyatakan ikuti profil toko.
Default rincian/posisi/ekspor adalah 0/0/0 untuk Sederhana, 1/0/1 untuk
Berkembang, 1/1/1 untuk Operasional Lanjutan dan Custom.

## Ekspor dan presisi

Periode lokal inklusif di layar dan `[awal,akhir)` di database. Posisi
menggunakan batas akhir tanggal pilihan. PDF berisi ringkasan, kelompok
dan saldo yang tersedia di layar, dengan margin dan judul berulang.
CSV UTF-8 dengan BOM, koma dan CRLF mengikuti escaping CSV, serta mencegah
formula dari teks yang diawali tanda berbahaya. Nominal numerik negatif
tetap numerik. `amount_micros` adalah integer bertanda dalam sepersejuta
unit minor. `minor_scale` adalah skala mata uang dan `amount_scale`
menyatakan jumlah desimal terhadap unit mata uang. Nominal yang tidak
diketahui memakai kolom kosong dan status cakupan. Metadata, total periode,
saldo per tanggal, komponen saldo, kelompok dan rincian memakai satu tajuk
yang dibedakan oleh `row_type`.

Rincian dibaca dengan keyset. Ekspor batal jika revisi berubah selama
persiapan. Android membuat dokumen kosong melalui pemilih sistem, kemudian
memverifikasi akses Pemilik kembali sebelum menulis dan memeriksa hasil.
Web mengunduh file yang dibuat dari snapshot yang sama.

## Fixture utama

Saldo awal Rp1.500.000. Tiga transaksi ekuivalen memberi Rp1.000.000
penjualan, Rp600.000 HPP, Rp300.000 tunai, Rp400.000 dana tertunda, dan
Rp300.000 piutang. Setelah setoran bersih Rp393.000, biaya aktual Rp7.000,
pemasukan Rp20.000, biaya Rp100.000, modal Rp200.000 dan prive Rp50.000,
target laba kotor Rp400.000, hasil tercatat Rp313.000, arus operasional
Rp613.000, pendanaan Rp150.000, perubahan dana Rp763.000 dan dana akhir
Rp2.263.000. Piutang tetap Rp300.000 dan dana tertunda menjadi nol.

## Penerimaan

| Lingkungan | Status dan lingkup |
| --- | --- |
| Windows | 47 uji terarah lulus. Suite utama berisi 44 uji angka kanonis, HPP parsial, pajak, koreksi, ekspor, dan sesi usang. Dua uji metadata memverifikasi versi rilis/arsip. Satu uji antarmuka pencairan memeriksa selisih pokok Rp3.000, rincian tertaut, serta pengamatan terpisah tanpa gerakan dana. `flutter analyze --no-pub` bersih. |
| Chromium | Backup dan restore workspace, muat ulang, hitung ulang, PDF, CSV dan sidik jari fakta lulus pada fixture terisolasi. [Bukti](evidence/m5153/chromium.json). |
| DV8910 / AX810 / DV8947-KIX | PASS untuk angka, V79→V80, restore SQLCipher, restart, navigasi/detail lanskap 960×540, izin, pembuatan PDF/CSV dan retensi sandbox. Beban 10.000 kaki jurnal mencatat muat 861 ms, filter 878 ms, detail 742 ms, dan CSV 18.299 ms. Percobaan pemilih dasar menampilkan dialog privasi MiXplorer. Penyempurnaan di atas menyelesaikan penulisan dan pembacaan kembali pada kandidat akhir. [Fixture](evidence/m5153/dv-report.json) · [Percobaan awal pemilih](evidence/m5153/dv-picker-pending.json). |
| Realme C11 | PASS untuk angka, V79→V80, restore SQLCipher, restart, navigasi/detail 360×756, izin, PDF/CSV melalui pemilih Android dan retensi sandbox. Beban 10.000 kaki jurnal mencatat muat 965 ms, filter 999 ms, detail 866 ms, dan CSV 21.470 ms. Android membaca kembali 32.024 byte PDF dan 10.130 byte CSV untuk memverifikasi penulisan. [Fixture](evidence/m5153/realme-report.json) · [Pemilih dokumen](evidence/m5153/realme-document-picker.json). |
| Poco F6 | PASS. Uji angka, V79→V80, restore SQLCipher, restart, navigasi dan detail, izin, pemilih dokumen PDF/CSV serta retensi paket terlindungi. Beban 10.000 kaki jurnal mencatat muat 120 ms, filter 112 ms, detail 104 ms, dan CSV 3.742 ms. [Fixture](evidence/m5153/poco-report.json) · [Pemilih dokumen](evidence/m5153/poco-document-picker.json). |

Printer fisik, scanner, katalog foto, Drive aktual dan suite perangkat keras
historis berada di luar dampak. Tidak ada pemasangan ke paket mandiri
`.skybee` selama milestone OPEN.

Kandidat mandiri telah dibangun untuk verifikasi offline. Identitas paket,
versi, sertifikat dan alignment 16 KiB cocok. [Bukti APK](evidence/m5153/standalone-apk.json).

## Pemasangan mandiri Poco F6

Satu pembaruan in-place `com.example.kasir_app.skybee` dari +67/V79 ke
+68/V80 selesai pada 24 Desember 2026, sesudah commit penutupan `2f3e6e5`
tercatat di `main`. Sertifikat, SHA-256 dan UID cocok. Checkpoint terenkripsi
dibuat dan diverifikasi sebelum pemasangan. Sidik jari 145 berkas mandiri
sama sebelum startup. Startup dan migrasi mempertahankan fakta dari 200
tabel, foreign key valid dan `quick_check` menghasilkan `ok`. Enam berkas
paket ordinary juga tetap sama. Ringkasan Keuangan Usaha terbuka pada
aplikasi terpasang dan menampilkan keadaan belum ada cakupan jurnal pada
tanggal yang dipilih. Pemeriksaan ini memakai label layar. Angka laporan
diverifikasi melalui fixture terisolasi. [Bukti pemasangan](evidence/m5153/poco-rollout.json).
