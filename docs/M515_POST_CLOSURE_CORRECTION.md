# Koreksi pascapenutupan M5.15

Bukti susulan perangkat pada kandidat M5.15.1 dicatat di [matriks DV8910](M5151_DV8910.md).

**CLOSED.** Basis `5ed02d09281a`, 0.5.15+61 / V73. Hasil 0.5.15+62 / V74.

| Dampak | Risiko | Bukti terarah |
| --- | --- | --- |
| Asal tunai, posting dan pemetaan historis | Dana salah akun, gerakan ganda, retroaktif memakai pemetaan baru | Jurnal tunai OFF/ON, sumber eksternal, penjualan, pelunasan, refund, reversal dan supplier |
| Pembukaan akun individual | Saldo fiktif, commit parsial, pemakaian ganda, cutoff berubah | Pemilik, UI ID/EN, nol/nominal/unknown, konflik dan rollback |
| Validasi dua arah | Sumber tanpa jurnal diterima atau histori sah tertolak | Batas waktu sama, sumber nol, korupsi sintetik, restore bertahap V72/V73/V74 |
| Checkout dan pemasangan | Latensi submit ARM32, perubahan data pemilik | Fixture Realme terisolasi dan satu rollout Poco setelah penutupan |

## Perilaku dan migrasi

- **A · Tunai.** Asal `drawer` berasal dari `payment_cash_sources`,
  metode refund tunai yang dipilih, atau kolom sumber/destinasi supplier
  yang sah. Reversal supplier memakai sumber dokumen yang dibalik.
  Sesi dan pecahan tidak dibuat oleh proyeksi keuangan. Pembayaran
  eksternal, asal unknown dan ketiadaan pemetaan tetap belum ditetapkan.
  Migrasi membaca epoch pada header V73, lalu membuat pasangan seimbang
  pada `finance_cash_corrections` dengan FK gabungan ke kaki asli dan
  constraint unik. Nilai bertanda memindahkan klasifikasi tanpa
  mengubah nominal, waktu sumber, pajak, penjualan atau HPP.
  Koreksi dan jurnal asli tampil pada riwayat dan dapat ditelusuri.
- **B · Saldo awal akun.** Akun baru setelah aktivasi menawarkan nol,
  nominal, dan belum diketahui. Konfirmasi Pemilik menggunakan bukti
  yang sama dengan pengaturan keuangan sensitif. Akun dan referensi
  operasi unik diposting dalam satu transaksi. Saldo diketahui memakai
  pasangan akun dan offset awal, termasuk pasangan nol untuk cakupan.
  Akun V73 tanpa pembukaan dan tanpa mutasi dapat membukukan posisi
  awal pada waktu konfirmasi. Akun dengan mutasi tetap menunjukkan
  saldo belum diketahui. Saldo pending tetap terpisah dari dana tersedia.
- **C · Kelengkapan.** Aktivasi baru merekam himpunan identitas sumber
  prapembukaan dan akun pada transaksi yang sama dengan cutoff, lalu
  menyegelnya. Posting sesudahnya memiliki bukti independen berisi ID,
  epoch pemetaan dan zona dalam transaksi sumber, termasuk kejadian nol.
  Staging mengecek sumber ke jurnal, jurnal ke sumber, cakupan
  pembukaan, dan hasil kompensasi yang seharusnya. Penghapusan header,
  kaki dan bukti posting masih terdeteksi dari dokumen sumber yang tidak
  masuk cohort, termasuk ketika penanda audit checkout turut hilang. Waktu identik sebelum dan sesudah cutoff tidak ambigu di V74.

Header dan kaki V73 asli diverifikasi dengan kontrak V73. V74
mempertahankan jurnal lama dan mengoreksi hanya bukti tunai yang pasti.
Pada toko V73 yang sudah aktif, sumber lama tanpa header tidak memiliki
bukti independen urutan commit. Migrasi mencatat pengecualian legacy
tersegel sehingga sumber tersebut tetap terlihat pada sejarah operasional
tanpa dugaan replay. Jaminan kelengkapan penuh mengikuti batas V74.
Restore lama melewati migrasi aditif sebelum basis dipromosikan. Tidak
ada perubahan format enkripsi, mode arsip, credential maupun kebijakan
perangkat pada AGENTS.md.

## Rekonsiliasi dan bukti kandidat

| Gerbang | Bukti baru |
| --- | --- |
| A, saldo laci | Saldo awal Rp500.000 + penjualan tunai Rp100.000 = Rp600.000. Tidak ada posting belum terklasifikasi untuk penjualan ini. Penjualan yang sumbernya tidak diketahui tetap belum terklasifikasi. Campuran menempatkan Rp72.000 pada akun laci. Saat pencatatan fisik ON, Rp95.000 tender dikurangi Rp2.000 kembalian menghasilkan satu gerakan Rp93.000. Pelunasan, refund, pembatalan dan pembayaran supplier diuji pada kontrak yang terdampak. |
| A, preservasi V73 | Seluruh fingerprint tabel lama cocok sebelum login pascamigrasi. Epoch lama memilih Laci A walau pemetaan telah berpindah ke Laci B. Kompensasi Rp100.000 tersimpan satu kali setelah reopen. |
| B, akun | Pembukaan Bank B Rp2.000.000 tercatat tanpa menambah omzet. Cutoff tetap. Pilihan nol dan tidak diketahui berbeda. Uji meliputi akses segar, rollback pada penulisan header, pengarsipan serta izin konfirmasi akun V73 tanpa mutasi. |
| C, kelengkapan | Host menolak sumber tak sah, nominal tidak seimbang, klasifikasi seimbang salah, kaki hilang, seluruh posting dan buktinya hilang, duplikasi serta tautan pembukaan/koreksi salah. Pembukaan di waktu yang sama dengan penjualan menerima keduanya pada sisi cutoff yang tepat. Kejadian nol wajib tetap mempunyai header. |
| Android SQLCipher · Poco | Aman V73 dan V74 dipulihkan dengan kunci target terpisah. Arsip baru dengan posting lengkap yang sengaja dihapus ditolak oleh validator staging. Fingerprint logis basis aktif cocok. Sebelum dan sesudah uji, 6 sidik jari berkas ordinary dan 135 sidik jari berkas mandiri +61 cocok. [Bukti native dan isolasi](evidence/m515-correction/poco-sqlcipher.json) |
| Chrome | Arsip dengan sumber yang kehilangan posting ditolak sebelum konfirmasi/promosi. Slot dan fingerprint basis aktif cocok. Restore V73 lalu startup V74 menghasilkan Rp600.000 pada laci. [Bukti Web](evidence/m515-correction/web-restore.json) |
| Host Windows / SQLite FFI | Enam kasus data dan transaksi terarah lulus. Dua kasus widget yang diperbarui lulus dalam pemeriksaan tersendiri, termasuk pilihan pembukaan baru. Agregat 10.000 posting stok 26,402 ms, dua halaman 89,371 ms saat proses lain aktif. Bukti V72→V74 menunjukkan kompatibilitas dan preservasi tabel lama. [Bukti host](evidence/m515-correction/host.json) |

Bukti lama untuk Quick/Deep Search, printer fisik, Drive aktual, preset
yang tidak berubah dan mode arsip lama yang tidak berubah tetap tercatat
pada [M5.15](M515_ACCEPTANCE.md). DV8910 tidak diperlukan pada koreksi ini.

### Submit · Realme C11 ARM32

Fixture profil terisolasi memakai 10.002 SKU, 120 penjualan awal, satu
sampel dingin dan 16 sampel hangat per mode. Waktu dalam milidetik.

| Mode | p50 | p95 |
| --- | ---: | ---: |
| V73 tanpa aktivasi, pajak OFF | 882,642 | 899,163 |
| V74 tanpa aktivasi, pajak OFF | 882,689 | 899,208 |
| V74 tanpa aktivasi, pajak dan Campuran aktif | 1.016,516 | 1.049,199 |
| V74 dengan jurnal, pajak dan Campuran aktif | 1.049,195 | 1.066,474 |
| V74 dengan jurnal dan Campuran, pajak OFF | 966,028 | 983,262 |

Seluruh mode memenuhi batas p95 ≤1.200 ms. Fixture memakai proyeksi V74
yang sama pada checkout. Penguatan akhir mengubah pemilihan sumber pada
aktivasi, migrasi dan validasi pemulihan, di luar jalur submit. Pengukuran
sebelumnya pada +61 dengan jurnal, pajak dan Campuran memiliki p95
1.065,831 ms dalam putaran terpisah. [Hasil Realme](evidence/m515-correction/realme-checkout.json).


## Keputusan penutupan

**CLOSED.** Tiga koreksi lulus host, UI, Chrome dan SQLCipher. Kinerja
checkout memenuhi gerbang ARM32. Analyzer bersih. APK biasa, APK mandiri
dan build Web diverifikasi pada source aplikasi `44f1aafdc778`.
Versi mandiri +61 dipertahankan selama penerimaan. Satu pemasangan final
in-place di Poco F6 mengikuti penutupan dan integrasi. M5.13.2 tetap
terisolasi dan M5.15.1–M5.15.4 belum dimulai.
[Identitas build](evidence/m515-correction/build-source.json) ·
[APK mandiri](evidence/m515-correction/skybee-apk.json) ·
[APK biasa](evidence/m515-correction/ordinary-apk.json).


## Rollout mandiri

**PASS pada Poco F6.** Setelah commit penutupan `a22d40c72935`
terverifikasi di GitHub main, satu pemasangan in-place +61→+62
mempertahankan paket, sertifikat, UID dan 135 fingerprint berkas sebelum
startup. Checkpoint basis data terenkripsi diverifikasi. APK terpasang
cocok dengan hash kandidat. Migrasi V73→V74 mempertahankan fakta pada
169 tabel lama, dan audit startup memeriksa 176 tabel. Foreign key
valid, quick check `ok`, layar Kasir berhasil dibuka, dan log proses
tidak memuat penanda fatal. Enam fingerprint berkas dan identitas
paket ordinary tetap cocok.
[Bukti rollout](evidence/m515-correction/poco-final-rollout.json).
