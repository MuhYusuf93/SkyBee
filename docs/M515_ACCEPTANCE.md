# M5.15 · Fondasi Manajemen Keuangan Usaha

Bukti susulan perangkat pada kandidat M5.15.1 dicatat di [matriks DV8910](M5151_DV8910.md).

[Koreksi pascapenutupan V74](M515_POST_CLOSURE_CORRECTION.md).

Status **CLOSED**. Basis Git `14afc94`, **0.5.14+60 / skema 72**. Kandidat
**0.5.15+61 / skema 73**.

## Pemetaan sumber dan rencana bukti

| Sumber / identitas | Perubahan dan risiko | Pemeriksaan kandidat |
| --- | --- | --- |
| Penjualan, pembayaran dan alokasi, retur, payout, pembatalan | Nominal neto, pajak, HPP, kasbon dan referensi koreksi harus tepat; tidak ada posting saat rollback atau retry | Fixture transaksi terarah dan pengukuran submit Realme dengan/tanpa aktivasi |
| Riwayat stok, faktur, pelunasan, kredit dan pengembalian supplier | Nilai persediaan berbeda dari utang dan pembayaran; termasuk penerimaan host LAN | Fixture stok/supplier dan loopback host-klien |
| Jurnal fisik laci | Tender/setoran tercatat sekali; hitung fisik merupakan observasi | Fixture komposisi dan gerakan mandiri, jejak sumber |
| Akun, pemetaan, cutoff dan pengaturan | Saldo tidak diketahui, revisi, akses, preset dan rute pencarian | Unit/service, UI ID/EN, 320 px / 2× |
| Skema dan arsip | V72 populasi tetap setara; penulisan atomic, restore dan kegagalan aman | Windows, SQLCipher fixture Poco dan Web; arsip lama serta Aman/Sederhana kandidat |
| Ringkasan dan riwayat | Seluruh akun teragregasi; halaman indeks dengan tie-breaker stabil | Dataset sintetis, query plan dan waktu |

Poco mandiri mengikuti [kebijakan pemasangan](../AGENTS.md#validasi-dan-pelaporan).
Bukti awal berasal dari [M5.14](M514_ACCEPTANCE.md). Printer fisik, Drive aktual,
DV8910 dan pencarian produk tidak memerlukan pengulangan bila jalurnya tidak
berubah. M5.15.1–M5.15.4 belum dimulai.

## Kontrak sumber dan contoh rekonsiliasi

| Jenis / identitas sumber | Postingan dan cakupan |
| --- | --- |
| `sale:<sale_transactions.id>` | `checkout_completed` muncul sesudah alokasi, tender, barang dan pajak final. Tiap `payment_events.ordinal` masuk akun yang berlaku pada epoch pemetaan. Sisa adalah piutang. Neto barang dan admin dipisah dari pajak termasuk/tambahan. Reduksi kas memakai nominal snapshot. HPP persediaan dan referensi barang tak terlacak memakai pasangan tersendiri. |
| `collection:<payments.id>`, `paymentReversal:<payments.id>` | `payment_cash_sources` diposting setelah alokasi piutang, dan mengecualikan pembayaran checkout dari keluarga pelunasan. Pengembalian memakai sumber aktual. Penerimaan atau pembalikan pembayaran hanya menukar piutang dan dana. |
| `saleReturn:<sale_returns.id>` | Retur mengoreksi neto barang, admin, pajak, HPP, piutang dan kewajiban refund dari snapshot asal. Karantina memisahkan biaya kehilangan dari pengembalian stok. |
| `refund:<sale_return_refunds.id>`, `saleReversal:<sale_transaction_reversals.id>` | Payout aktual melunasi kewajiban refund. Pembatalan penuh membalik penjualan, HPP dan pajak satu kali, dengan pembalikan pembayaran sebagai fakta terpisah. Referensi instrumen lama dipertahankan pada sumber; payout QRIS/kartu tetap tidak terklasifikasi ketika sumber debit tidak terbukti. |
| `refundFee:<refund_fee_observations.audit_id>` | Revisi membukukan selisih terhadap nilai aktual sebelumnya ke biaya penyedia dan rekening antara. Observasi nol dan observasi kosong dibedakan; nilai kosong menarik pengakuan aktual sebelumnya. Estimasi penerimaan hanya dibaca dari `payment_events` dan tidak membentuk debit biaya. |
| `stock:<stock_history.id>` | Nilai/mikro minor masuk persediaan. Penerimaan dan retur supplier memakai posisi pendanaan stok. Opname, kehilangan dan penyesuaian nonpenjualan memakai akun perubahan stok. Baris stok dari penjualan, retur penjualan atau pembatalan dikecualikan karena jurnal sumbernya mencatat pasangan persediaan/HPP. |
| `supplierInvoice`, `supplierVoid`, `supplierPayment`, `supplierPaymentReversal` | Dokumen faktur menentukan utang; penerimaan barang saja tidak membuktikan pendanaan. Pembayaran menurunkan utang; bukti kas fisik tertaut memakai pemetaan laci. Deklarasi bank tanpa akun tujuan yang terbukti tetap tidak terklasifikasi. |
| `supplierCredit`, `supplierCreditReversal`, `supplierAllocation`, `supplierAllocationReversal`, `supplierRefund`, `supplierRefundReversal` | Masing-masing memakai ID dokumen supplier. Kredit, alokasi terhadap utang, refund aktual dan pembalikan memindahkan posisi terkait. Semua nilai percabangan memakai fakta sumbernya sendiri. |
| `drawer:<cash_drawer_events.id>` | Hanya gerakan laci mandiri, setoran/serah-terima dan observasi hitung ulang. Selisih fisik tidak menambah pendapatan atau biaya. Penjualan/pelunasan/supplier/refund yang telah menjadi posting ekonomi memakai bukti laci pada sumber asal. |
| `opening:<peran atau finance_accounts.id>` | Menaut ke operasi pembukaan idempoten. Akun lawan pembukaan menjaga saldo awal keluar dari omzet dan biaya periode. Jumlah besar dapat dibagi ke komponen deterministik. |

Semua posting baru berjalan di transaksi yang memegang sumber.
`finance_opening` merupakan tanda aktivasi tunggal. Konfirmasi menghitung
ulang posisi dan revisi akun sebelum mencatat waktu cutoff di zona toko.
Perubahan sumber yang mengubah posisi menolak pratinjau lama. WAL dan
restart tidak memerlukan replay posting. Prapembukaan tetap memakai
riwayat operasional, sehingga pelunasan setelah cutoff menggeser piutang
awal tanpa memposting omzet lama. Waktu sumber disimpan apa adanya dalam
UTC, dengan zona toko atau sesi laci untuk tanggal bisnis. Tanggal dokumen
supplier tetap dapat ditelusuri pada sumber.

Lima tabel baru adalah `finance_accounts`, `finance_mappings`,
`finance_opening`, `finance_entries` dan `finance_lines`. Pemetaan append-only
memakai epoch. Indeks membatasi pencarian pemetaan terakhir, urutan jurnal
`source_at DESC, sequence DESC`, detail berdasarkan sumber, dan kelompok
akun. Foreign key baris bersifat deferred sampai header tersegel dan
trigger menolak jurnal yang tidak seimbang. Unit minor dan sisa HPP
(maksimum 999.999 mikro per unit minor pada setiap baris) dijumlahkan
secara integer terpisah, dengan offset yang memiliki arti operasional.
Ringkasan mengagregasi seluruh ledger sejak cutoff. Halaman jurnal memuat
25 kejadian dan satu probe kelanjutan. Validator arsip membandingkan
penjurnalan dengan proyeksi fakta asli pada epoch yang disimpan.

Fixture sintetis membuat penerimaan supplier Rp1.000.000, dengan
Rp950.000 nilai persediaan tersisa pada cutoff dan utang Rp1.000.000.
Piutang historis Rp90.000 berpindah ke Bank A saat pelunasan. Penjualan
Campuran berikutnya menerima Rp222.000 yang terbagi Rp100.000 QRIS
tertunda, Rp50.000 Bank A, dan Rp72.000 tunai di luar laci tercatat.
Barang neto Rp200.000, pajak Rp22.000, dan pasangan HPP/persediaan
Rp100.000. Retur separuh mengoreksi Rp100.000 barang, Rp11.000 pajak
serta Rp50.000 HPP dan membuat kewajiban refund Rp111.000. Payout hanya
menghabiskan kewajiban dan mengurangi dana Rp111.000. Pembayaran supplier
Rp250.000 menyisakan utang Rp750.000 tanpa perubahan HPP. Pengamatan
fee 0, 700, 300, kosong, 200 berakhir pada Rp200 biaya aktual dan tidak
memotong rekening bank. Fixture laci mencocokkan tender Rp95.000,
kembalian Rp2.000, satu gerakan SALE Rp93.000, dan setoran Rp20.000.
Saldo pembukaan Rp2.000 dan recount yang hanya mengukur menghasilkan
saldo tercatat Rp75.000.

Saldo rekening adalah saldo operasional tercatat, dengan cakupan dari
pembukaan dan tujuan yang benar-benar didukung sumber. Pajak tercatat
merupakan fakta terusan dan HPP parsial terpisah dari HPP diketahui.
Rincian penyelesaian penyedia, imputasi rekening historis, pelaporan
menurut ketentuan, pajak pembelian, pemasukan/pengeluaran manual dan analitik
keuangan belum tersedia pada M5.15.

## Bukti kandidat

| Gerbang | Hasil |
| --- | --- |
| Host Windows/SQLite | **PASS.** Tujuh kasus transaksi dan data meliputi V72 populasi, rollback, cutoff basi/retry, saldo nihil/unknown, kasbon, biaya aktual, pajak inklusif/eksklusif, admin, pembulatan, retur, pembatalan, laci dan Gudang LAN dengan respons hilang. Arsip berisi jurnal seimbang yang sumbernya disalahklasifikasikan ditolak. Dataset 10.000 jurnal stok mengukur agregasi penuh 20,648 ms dan dua halaman 7,860 ms. Kueri keyset memakai indeks periode dan menahan 25 baris per halaman. [Bukti](evidence/m515/host.json) |
| Pencarian dan rute Pemilik | **PASS.** 155 ID, bertambah empat dari 151. ID dan alias EN membuka pratinjau saldo awal yang belum aktif pada 320 px dengan teks 2×. Hasil pajak pada kelompok yang sama tetap tersedia. |
| Chromium dan arsip Web | **PASS.** Basis transaksi berbasis V72 dibuka pada V73. Dokumen arsip rusak ditolak sebelum pengalihan slot. Arsip sah dipulihkan, restart memilih workspace hasil restore dan mencocokkan satu penjualan, barang Rp100.000 serta persediaan Rp50.000. [Bukti](evidence/m515/web-restore.json) |
| Realme C11 profil ARM32 | **PASS.** Checkout memakai paket integrasi, 10.002 SKU, 120 penjualan awal, 1 sampel awal dan 16 hangat per mode. UID dan berkas fixture lama cocok. Paket biasa dan mandiri tidak terpasang pada perangkat ini. [Bukti](evidence/m515/realme-checkout.json) |
| Migrasi dan arsip SQLCipher · Realme C11 | **PASS.** Fixture V72 berisi piutang, persediaan dan supplier. Seluruh 165 sidik jari tabel lama cocok setelah upgrade. Buka dan pemeriksaan integritas migrasi memerlukan 2.465 ms. Restore Aman V72, Aman V73 dan Sederhana V73 lulus ke alias kunci target yang terpisah. Arsip Aman rusak ditolak dan fingerprint target tetap sama. UID dan 413 berkas fixture lama cocok. [Bukti](evidence/m515/realme-sqlcipher.json) |
| Build dan analisis | **PASS.** Analyzer bersih. Build Web operasional dan dua identitas APK sesuai 0.5.15+61. Commit sumber aplikasi `9274420ae792`. [Identitas sumber dan build](evidence/m515/build-source.json) |
| Poco F6 penerimaan kandidat | **NOT RUN.** Mandiri sedang terbuka, sehingga pemeriksaan berhenti sebelum memasang fixture. Pemeriksaan native dipindah ke Realme dengan SQLCipher pada paket integrasi. |
| APK mandiri +61 | **PASS offline.** Identitas, penandatangan, minSdk, tiga ABI dan alignment verifikasi. Build audit startup digunakan untuk kandidat final, tanpa pemasangan selama tahap OPEN. [Bukti](evidence/m515/skybee-apk.json) |
| APK biasa +61 | **PASS offline.** Identitas, penandatangan, minSdk, tiga ABI dan alignment verifikasi. [Bukti](evidence/m515/ordinary-apk.json) |

Checkout Realme dalam milidetik. Pajak aktif memakai Campuran dan admin
Rp2.000. Mode pajak OFF dengan jurnal aktif memakai admin yang sama.
Setup katalog dan riwayat memerlukan sekitar 4 menit 26 detik. Pratinjau,
autentikasi dan konfirmasi cutoff memerlukan total 4.630 ms. Waktu tersebut
mencakup autentikasi Pemilik.

| Mode | p50 submit | p95 submit |
| --- | ---: | ---: |
| Kontrol V72, pajak OFF | 849,557 | 866,800 |
| V73 belum diaktifkan, pajak OFF | 882,744 | 884,158 |
| V73 belum diaktifkan, pajak aktif dan Campuran | 1.016,141 | 1.032,421 |
| V73 jurnal aktif, pajak aktif dan Campuran | 1.032,471 | 1.065,831 |
| V73 jurnal aktif, pajak OFF dan Campuran | 965,822 | 982,608 |
| Historis +60, pajak aktif dan Campuran | 982,419 | 999,012 |

Kandidat memenuhi batas submit p95 ≤ 1.200 ms. V73 OFF tanpa aktivasi
naik sekitar 2% pada p95 terhadap kontrol dalam putaran ini. Jalur
aktif dengan pajak dan Campuran menambah sekitar 33 ms pada p95 terhadap
mode V73 aktif pajak yang belum dikonfigurasi. Perbandingan +60 historis
memuat variasi antarputaran. Trigger kasir berhenti pada guard aktivasi
untuk toko belum aktif dan memakai lookup sumber serta pemetaan terindeks
untuk toko aktif. Quick/Deep, barcode ke keranjang, pairing printer,
cetak fisik, DV8910 dan transfer Drive tidak diuji ulang karena tidak
terdampak. Bukti terdahulu tetap pada [M5.14](M514_ACCEPTANCE.md).

Regresi tambahan **PASS** pada tiga kasus terarah untuk kredit dan
refund supplier, pembalikan stok, serta HPP barang tidak terlacak.
Nilai persediaan Rp700.000 dan HPP Rp200.000 tetap cocok setelah
kredit supplier Rp150.000. Selisih Rp50.000 berada pada pendanaan stok
yang belum terklasifikasi. Refund dan pembalikannya tidak menambah
pembayaran supplier. HPP yang dahulu tidak diketahui tetap demikian
meskipun harga referensi barang telah diisi.

## Keputusan penutupan

**M5.15 CLOSED**. Gerbang host, UI, Web, SQLCipher, arsip, checkout
ARM32, dan identitas APK telah terpenuhi. Source aplikasi
`9274420ae792b229acc252e39c4ccad7dbaebf12` dipakai untuk kandidat
**0.5.15+61 / skema 73**. Commit penerimaan menambah bukti dan uji
terarah pada fixture lama tanpa perubahan source produksi.
M5.13.2 masih dijeda dan terisolasi. Tahap M5.15.1–M5.15.4 tetap
direncanakan.

Rollout mandiri dicatat terpisah dan baru diizinkan setelah penutupan
diintegrasikan. Poco F6 mempertahankan versi +60 selama pengembangan.

## Rollout mandiri setelah CLOSED

**PASS pada Poco F6.** Satu pemasangan in-place +60→+61 untuk
`com.example.kasir_app.skybee` setelah commit penutupan `81d5a77fc6b3`
masuk ke GitHub main. Sertifikat cocok. SHA-256 APK terpasang cocok
dengan kandidat. UID dan 133 sidik jari berkas cocok sebelum startup.
Checkpoint satu berkas database terenkripsi diverifikasi dan disimpan
lokal. Audit startup V72→V73 memverifikasi 164 tabel faktual.
Audit build V73 memverifikasi 169 tabel. Kedua pemeriksaan melaporkan
foreign key valid dan quick check `ok`.

Pemeriksaan visual otomatis awal kehabisan waktu saat aplikasi tidak
berada di latar depan. Pada pemeriksaan lanjutan, task yang sama dibawa
ke depan, lalu kontrol Pengelolaan dan Kasir teramati. Tidak ada pemasangan
ulang, reset, transaksi bisnis atau penanda fatal pada log proses yang
diperiksa. Versi dan waktu paket biasa serta waktu modifikasi database
mendahului rollout. Pembandingan akhir fingerprint byte terhadap baseline
paket biasa tidak terekam karena skrip awal berhenti pada pemeriksaan layar.
[Bukti rollout](evidence/m515/poco-final-rollout.json).
