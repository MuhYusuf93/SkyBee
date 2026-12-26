# Penyempurnaan akhir M5.16.1 · OPEN

Baseline `9be1433a2b1d83afc3e7bd117bacb80438cecd10` pada `main`,
`0.5.16+73 / V83`, pohon kerja bersih dan commit remote cocok.
[Penerimaan dan rollout awal](M5161_ACCEPTANCE.md) tetap menjadi catatan
historis. M5.16 masih OPEN. Tahap 5.16.2–5.16.4 tetap direncanakan.

| Temuan | Pemetaan baseline |
| --- | --- |
| 9.1 | Jurnal menautkan pembalik beban melalui `expense_id`. Join dimensi laporan dibatasi pada `manual:<id>`, sehingga kaki pembalik tanpa akun dana terbuang oleh filter bank maupun kategori. |
| 9.2 | Posting memeriksa saldo pada waktu transaksi dan waktu rekam. Validator V83 mengikuti urutan penyisipan, sehingga kejadian efektif di antara dua ujung belum diuji. |
| 9.3 | Klasifikasi V83 mendukung rusak, kedaluwarsa, hilang, kurang, dan temuan. Revisi mengganti seluruh selisih. Temuan positif dianggap terklasifikasi tanpa bukti asal. |
| 9.4 | Decoder V83 memeriksa format dan aritmetika laba, tetapi tidak mengikat saldo atau cakupan ke konfirmasi yang terpisah. |
| 9.5 | Ringkasan dan Laba memeriksa biaya belum diketahui. Pemasukan dan Pengeluaran tidak memanggil pemeriksaan tersebut. |
| 9.6 | Satu permintaan pemilik memproses satu pasangan penjualan dan komponen pajak. |
| 9.7 | Judul panduan masih memuat +72/V82; status awal dan bukti pemasangan +73/V83 telah tercatat. |

## Kandidat 0.5.16+74 / V84

Migrasi mempertahankan jurnal, snapshot dan operasi V83. Struktur V84
menambah batas sejarah setoran individu, induk dan anak setoran kolektif,
konfirmasi penutupan, serta tautan bukti penyebab stok. Tampilan jurnal yang
diperluas hanya memproyeksikan sepasang kaki dari induk pembayaran.

| Temuan | Keputusan kandidat dan bukti sementara |
| --- | --- |
| 9.1 | Filter akun dan kategori memakai beban sumber yang ditaut. Jenis `expense` memuat beban dan reklasifikasinya. Posting asli dan pembalikan tetap terlihat di rincian. |
| 9.2 | Saldo diperiksa pada tanggal efektif dan batas pembayaran berikutnya. Peristiwa bertimestamp sama dievaluasi sebagai satu batas efektif. Uji Windows menolak setoran mundur Rp8.000 di antara pembayaran Rp10.000 dan pembalikannya. Retur sah setelah pembayaran menyisakan Rp5.000 lebih setor yang belum dipulihkan. |
| 9.3 | Koreksi memilih bagian selisih dan bukti operasi terdahulu. Biaya sisa mengikuti alokasi kanonis. Temuan positif tanpa asal terverifikasi tetap belum terselesaikan. Operasi hilang, rusak, kedaluwarsa, retur dan pengurangan persediaan tetap dibedakan. |
| 9.4 | Snapshot baru terikat audit Pemilik, basis dan rekonsiliasi akun. Penjualan dan HPP diperiksa lagi terhadap batas urutan jurnal penutupan. Bentuk V83 dipertahankan dengan bukti yang tersedia. Konfirmasi dan rekonsiliasi melindungi terhadap inkonsistensi dalam model validasi. Pihak yang dapat membuat ulang seluruh arsip memerlukan kontrol integritas terpisah. |
| 9.5 | Bukti per instrumen dan refund menentukan biaya belum diketahui, nol terkonfirmasi atau parsial. Filter memakai akun sumber untuk bukti dan akun mutasi yang sah untuk biaya yang telah diposting. Tidak ada biaya fiktif untuk melengkapi total. |
| 9.6 | Setoran dapat memakai bank, dompet atau cadangan untuk satu identitas pajak tercatat dan periode lokal. Sumber diurutkan menurut waktu, ID penjualan dan komponen. Preview memeriksa ulang sumber dalam transaksi, pembalikan menyalin alokasi asal. Kas fisik memakai setoran individu. Fixture Windows 1.284 komponen mencatat Rp2.500.000, satu pengeluaran Rp2.000.000 dan sisa Rp500.000. |
| 9.7 | Versi, skema, tautan dan rute pengelolaan diselaraskan di panduan, spesifikasi, rencana, matriks persyaratan, status dan README. |

## Bukti sementara

- Putaran Windows sebelum penyelesaian identitas jurnal kolektif lulus 58
  uji, termasuk arsip V83 berisi fakta, saldo dana snapshot yang diubah,
  perubahan angka penjualan yang koheren, arsip setoran dengan kronologi
  cacat, rollback di tengah alokasi, laporan dan regresi pemasok, retur,
  pajak, Investor, pencairan, serta metadata backup.
- Chromium lulus pemulihan V84 pada kandidat antara. Waktu verifikasi
  sesudah reload 650 ms. Tahap sebelum reload mencakup rekonsiliasi pajak
  kolektif dengan 1.284 komponen dan pemeriksaan semantik fixture.
- Kandidat antara Android `81b48eed15cbb399a7b5231337f2d2ed88bbd45632e4b789fe2b027d4c90b0ba`
  lulus di DV8910 (580.224 ms) dan Realme C11 (589.164 ms). Setiap putaran
  mencakup migrasi, dua mode pemulihan, penjualan lanjutan dan setoran
  kolektif. Preview/commit/rincian pada DV8910 400/4.040/460 ms, dan pada
  Realme 380/4.680/384 ms. Waktu commit termasuk autentikasi fixture.

Gerbang tetap OPEN selama kandidat akhir diperiksa. Runner Poco F6 sempat
berhenti sebelum pemasangan karena paket mandiri aktif. Pemilik kemudian
mengizinkan penghentian sementara paket SkyBee saja dan pengujian dilanjutkan
dengan paket integrasi. Instalasi mandiri menunggu penutupan resmi.
