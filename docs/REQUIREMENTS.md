# Matriks persyaratan

## M5.7.4 · Pendataan dan Penanganan Kedaluwarsa · CLOSED

| ID | Kontrak |
| --- | --- |
| EXP-01–04 | Preset, konfigurasi lama, visibilitas dan kelayakan kalender yang independen |
| EXP-05–08 | Daftar terindeks, pengeluaran individual/kolektif, rollback, retry dan valuasi |
| EXP-09–10 | FEFO dan regresi pencarian, retur, barang rusak, opname, arsip dan penerimaan |
| EXP-11–13 | Jendela dan reminder, otorisasi lokal/LAN, migrasi dan Restore Aman |
| EXP-14–15 | Kepatuhan UI/UX dan kinerja dengan bukti tiap perangkat |
| EXP-16 | Kontrak M5.18 dan pemisahan domain |

[Status per skenario dan bukti](M574_EXPIRY_VISIBILITY_AND_HANDLING.md).

## M5.8.4 · Adaptive Search Refinement · CLOSED — ACCEPTED BY OWNER

| ID | Kontrak | Verifikasi |
| --- | --- | --- |
| M584-A1 | QWERTY simetris, satu edit per kueri, batas produk 4–18 dan pengaturan 4–32, dengan pengecualian pertukaran tiga huruf pengaturan. | Korpus dan regresi di [laporan](M584_ADAPTIVE_SEARCH_REFINEMENT.md). |
| M584-A2 | Matching normal, filter, scope, alias tersimpan dan konflik pembelajaran dipertahankan. Scanner dan kode tetap persis. | Matriks fungsi di [laporan](M584_ADAPTIVE_SEARCH_REFINEMENT.md). |
| M584-B1 | Kasir Quick/Deep Global dan Scoped mengurutkan satu huruf dengan statistik cache 30 hari sebelum LIMIT. Kode persis, kelayakan, fallback dan cursor terjaga. | Matriks cache, paging dan kinerja di [laporan](M584_ADAPTIVE_SEARCH_REFINEMENT.md). |
| M584-B2 | Quick Gudang lokal satu huruf mendahulukan kode persis lalu waktu pengelolaan sebelum LIMIT. | Uji host kandidat di luar halaman, 1→2→1, kode, transaksi Kasir dan retur. |
| M584-B3 | Terakhir dikelola / Last managed menggantikan Terakhir diubah di slot lama, arah naik/turun, NULL terakhir, kelompok dan Deep lokal. | PASS keyset dua arah dan [matriks perangkat](M584_ADAPTIVE_SEARCH_REFINEMENT.md). |
| M584-V95 | Waktu per SKU atomik, perubahan nyata Gudang saja, histori lama kosong. | PASS migrasi serta Restore Aman pada tiga perangkat, rollback dan retry host di [laporan](M584_ADAPTIVE_SEARCH_REFINEMENT.md). |
| M584-C | QR fisik, Pindai lagi, Code 128 dan kembali lewat UI Poco. | [PASS +96](evidence/m584/managed/poco-camera2.json), dua SKU masing-masing satu. |
| M584-B4 | Saran Gudang tanpa filter mempertahankan ID, skor, urutan, kode persis serta batas koreksi dan halaman. | PASS diferensial [10.002 dan 96 SKU](../test/m584_warehouse_plan_test.dart), termasuk jalur penuh untuk arsip dan filter. |
| M584-G | Tiga perangkat, kinerja bertingkat, UI/UX, isolasi dan rollout terverifikasi. | Gudang 40/40. Empat kondisi ACCEPTED BY OWNER khusus +98. Poco F6 menyelesaikan pemasangan in-place, migrasi dan pemeriksaan singkat Kasir serta Gudang. [Rincian](M584_ADAPTIVE_SEARCH_REFINEMENT.md). |

## Akses pengelolaan tanpa PIN per peran

| ID | Persyaratan | Bukti |
|---|---|---|
| SEC-PIN-01 | Pemilik dan Gudang lokal memiliki kontrol tersendiri. Label mengikuti pilihan tersimpan setelah PIN Pemilik dikonfirmasi. | Lulus UI ID/EN pada Poco F6. [Penerimaan](PERBAIKAN_AKSES_PENGELOLAAN_TANPA_PIN.md) |
| SEC-PIN-02 | Kelola dan gerbang masuk kembali mengikuti pilihan peran. Hak Gudang tetap terbatas dan tindakan sensitif memakai autentikasi baru. | Lulus uji akses, kunci dan masuk kembali, serta pembatasan peran. [Penerimaan](PERBAIKAN_AKSES_PENGELOLAAN_TANPA_PIN.md) |
| SEC-PIN-03 | Migrasi V93 mempertahankan data dan kredensial. Pilihan per pemasangan berawal nonaktif dan kembali nonaktif setelah restore. | Lulus restore portabel dan migrasi in-place Poco F6. [Penerimaan](PERBAIKAN_AKSES_PENGELOLAAN_TANPA_PIN.md) |

Arsip APK hibrida mempertahankan bukti exact-binary dan jalur pemulihan.
Whitelist pelepasan Dropbox memerlukan round-trip byte, status online-only,
dan pemeriksaan perlindungan. Lokasi MEGA lama tetap terwakili.
[Kebijakan dan prosedur arsip](ARCHIVE_POLICY.md).

## M5.13.2 · Foto produk · CLOSED

| ID | Kontrak rekonsiliasi | Verifikasi |
| --- | --- | --- |
| M5132-V94 | V93 resmi mempertahankan kebijakan akses per pemasangan saat upgrade; V94 menambah foto dengan bawaan Mati. | Lulus host, Poco F6, Realme C11 dan DV8910. [Matriks rekonsiliasi](M5132_SCHEMA_RECONCILIATION.md). |
| M5132-RESTORE | Restore V93 resmi dan V94 mempertahankan PIN serta data bisnis, membersihkan kebijakan akses lokal dan memeriksa metadata foto. V93 eksperimental ditolak sebelum promosi. | Lulus manifest dan bentuk skema di host serta restore di Chromium dan tiga perangkat. [Matriks rekonsiliasi](M5132_SCHEMA_RECONCILIATION.md). |

| ID | Kontrak | Bukti dan gerbang |
| --- | --- | --- |
| E01 | APK integrasi terisolasi, identitas dan perlindungan paket. | [Penerimaan](M5132_ACCEPTANCE.md). |
| E02–E03 | Kamera, AF, lampu, picker Android, orientasi dan mutu master. | AF otomatis, foto dengan lampu di tempat gelap, impor PNG setelah PIN dan simpan pengganti lulus di Poco F6. Perbandingan fisik botol dan makanan ringan lulus pada Poco F6. Bukti perangkat lain tetap mengikuti cakupan perangkat. |
| E04–E06 | Migrasi, staging, pemulihan, OFF, kewenangan, UI adaptif, viewport dan batas memori. | Lulus. Tiga perangkat lulus fixture migrasi, pemulihan staging/promosi, rute foto, batas antrean dan checkout dengan placeholder. [Penerimaan](M5132_ACCEPTANCE.md). |
| E07 | Ambang [bertingkat v1](PERFORMANCE_POLICY.md) untuk Quick, Deep dan thumbnail. Target overhead scan/commit ≤10%. Kenaikan absolut ≤50 ms saat target relatif terlampaui memerlukan persetujuan Pemilik. | Diterima berdasarkan bukti historis dengan batas cakupan dan toleransi yang disetujui. Belum ada benchmark V94. Bukti gagal dan run Realme yang terputus tetap tercatat. [Penerimaan](M5132_ACCEPTANCE.md). |
| E08–E09 | Cadangan Aman/Sederhana portabel, kelengkapan foto, ruang penyimpanan, regresi dan perangkat. | Ketiga perangkat lulus arsip di atas 100 MiB pada kedua mode. Pemeriksaan perangkat tersisa dicatat pada [penerimaan](M5132_ACCEPTANCE.md). |
| E10 | Dokumentasi dan pemasangan setelah penutupan. | Lulus. Versi `+93 / V94` terpasang in-place pada Poco F6, dengan checkpoint, startup dan preservasi 264 tabel terverifikasi. [Rollout](evidence/m5132-lineage/poco-rollout.json). |

## Penyempurnaan penutup M5.6.1 · CLOSED

| Temuan | Kontrak penerimaan |
| --- | --- |
| 9.1 | Pesan ID/EN mengikuti fakta proses, risiko dan tindakan berikutnya. |
| 9.2 | Konfirmasi pembalikan atau penghapusan berisiko memakai label tindakan spesifik dan warna semantik. |
| 9.3 | Riwayat membedakan gagal, belum memuat, kosong, filter dan gagal halaman berikutnya. |
| 9.4 | Pemulihan jurnal dan kasbon memakai pembacaan baru atau kembali ke daftar sesuai penyebab. |
| 9.5 | Status stok terlihat pada label ringkas tanpa mengubah fakta bisnis. |
| 9.6 | Bukti lintas modul, aksesibilitas otomatis dan kinerja sebanding pada tiga perangkat. TalkBack fisik **DEFERRED**. |
| Tambahan 1 | Header Kasir mengikuti gulir keranjang sampai tersembunyi dan terbuka kembali di ujung atas. Pencarian, kamera, filter dan bayar tetap terjangkau sesuai keadaan fokus dan alur. |
| Tambahan 2 | Ketukan atau aktivasi keyboard pada histori Pengaturan toko mengisi kueri dan menampilkan hasil, dengan penghapusan histori tetap tersedia. ID/EN dan 10 variasi tema diuji. |
| Tambahan 3 | Pratinjau Tampilan menampilkan Contoh tombol / Example button dengan mode, palet dan font draft, tanpa aksi dan peran semantik tombol. |

Semua baris lulus sesuai cakupan. Pemasangan mandiri +91 di Poco F6 lulus
pemeriksaan startup Kasir, preservasi data, integritas dan preferensi.
[Matriks implementasi](M561_FINAL_REFINEMENT.md) ·
[Bukti pemasangan](evidence/m561-final/rollout-poco-91.json).

## M5.6.1 · Comprehensive UI/UX Refinement & Design System · CLOSED

| ID | Kontrak | Bukti dan gerbang |
| --- | --- | --- |
| UX01 | Baseline, inventaris rute dan audit lintas modul, preset serta peran. | [Inventaris dan register](M561_ACCEPTANCE.md#register-temuan). |
| UX02 | Permukaan Material 3, kontras, fokus, warna semantik dan grafik yang terpisah dari palet. | Uji seluruh sepuluh kombinasi dasar dan pasangan warna aktual. |
| UX03 | Lima palet, pratinjau, kegagalan simpan, kompatibilitas, jadwal, sistem, font dan pencarian Palet warna. | Uji preferensi dan widget, bukti native per perangkat. |
| UX04 | ID/EN, tata letak dan status utama, konfirmasi destruktif, hierarki dan feedback. | Regresi rute aktif dan komponen bersama sesuai dampak. |
| UX05 | Pengalaman end user setara pada APK operasional dan `.skybee`. | Audit dan build kedua paket lulus. Alur bersama dibuktikan pada fixture. Startup paket mandiri diverifikasi saat rollout. |
| UX06 | DV8910, Realme C11, Poco F6 dan pemeriksaan fisik terfokus di Poco F6. | Tiga perangkat lulus. Pemilik mengonfirmasi keterbacaan Poco F6 dan menyetujui pengecualian TalkBack fisik. [Matriks penerimaan](M561_ACCEPTANCE.md#kepatuhan-uiux). |
| UX07 | Panduan permanen dan gerbang penerimaan UI/UX sejak M5.6.1, termasuk M5.18. | [Panduan](SKYBEE_UI_UX_GUIDELINES.md) · [AGENTS](../AGENTS.md). |
| UX08 | Pemasangan final setelah CLOSED, checkpoint terenkripsi, preservasi dan startup. | Lulus pada Poco F6 untuk versi +90/V92. [Pemasangan](evidence/m561/rollout-poco-90.json). |

## Penyempurnaan penutup M5.17.3 · CLOSED

RF01–RF12 lulus untuk `0.5.17+89 / V92` sesuai cakupan tiap lingkungan.
RF12 menyimpan histori kegagalan startup `+88`, persetujuan Pemilik,
dan bukti kelulusan startup serta preservasi sesudah pemasangan korektif.
[Matriks penyempurnaan](M5173_FINAL_REFINEMENT.md) ·
[Bukti pemasangan +89](evidence/m5173-final/rollout-poco-89.json).

## M5.17.3 · Integrasi Keuangan dan Analitik Karyawan · CLOSED

P01–P24 lulus pada kombinasi bukti Windows, Chromium dan tiga perangkat.
P25 lulus untuk penutupan teknis dan pemasangan mandiri Poco F6 setelah
verifikasi commit penutupan di remote.
[Matriks penerimaan](M5173_ACCEPTANCE.md) ·
[Bukti pemasangan Poco F6](evidence/m5173/rollout-poco-87.json).

## Penyempurnaan penutup M5.17.2 · CLOSED

PR01–PR15 melacak replay restore, komponen bertanggal efektif, koreksi
kasbon, konfirmasi data manual, histori, kinerja Realme, draf kolektif,
ekspor privat, regresi dan pembaruan mandiri. Gerbang teknis dan pembaruan
in-place Poco F6 lulus.
[Matriks dan bukti penyempurnaan](M5172_FINAL_REFINEMENT.md).

## M5.17.2 · Penggajian dan Slip Gaji · CLOSED

P01–P18 mencakup kalkulasi, provenance, riwayat, kasbon, pembayaran dan
konkurensi. P19–P26 mencakup preset, rute, ekspor, hak Pemilik dan
privasi. P27–P30 mencakup fresh/upgrade, arsip Aman sah, penolakan
arsip inkonsisten, dan preservasi data penerima. P01–P30 lulus.
DV8910, Realme C11, dan Poco F6 menyelesaikan pengujian wajib.
[Status per persyaratan](M5172_ACCEPTANCE.md).

## M5.17.1 · Jadwal Kerja, Shift, dan Absensi Karyawan · CLOSED

Ketentuan A01–A40 prompt utama dan A41–A49 dari addendum berlaku.
Penyempurnaan V87 menambah gerbang R01–R26.
R21 mencakup verifikasi dengan nama, batas 30 detik dan konfirmasi
setelah penyimpanan. A07/A08 mendapat bukti fisik QR serta Code 128
hingga satu kejadian masuk tersimpan pada Poco F6. R22 mencakup audit
sumber pengajuan tukar shift yang dicatat Pemilik. R24 lulus backup
dan promosi skala besar pada Realme C11 dan Poco F6. Benchmark A49
memeriksa dataset tiga tahun dengan koreksi dan keputusan administratif.
[Matriks penyempurnaan](M5171_FINAL_REFINEMENT.md).
Fondasi [M5.17](M517_FINAL_REFINEMENT.md) tetap CLOSED. Kandidat
V86 mempunyai bukti Windows, Chromium, DV8910, Realme C11 dan Poco F6.
Lima fase fixture Realme lulus setelah perangkat tersambung kembali.
Matriks penyempurnaan mencatat A01–A49 dan R01–R26 lulus pada V88.
R26 mencakup pembaruan mandiri Poco F6 dan verifikasi setelah migrasi.
[Matriks dan bukti M5.17.1](M5171_ACCEPTANCE.md).

## Penyempurnaan akhir M5.17 · CLOSED

| Acuan | Kontrak |
| --- | --- |
| 9.1 · R01–R10 | Periode efektif terkoreksi, fakta asli dan snapshot persis. |
| 9.2 · R11–R14, R18 | Transisi valid, pemulihan lama dan baru, penolakan arsip korup pada staging. |
| 9.4 · R15–R16 | Kalender, masukan lokal dan riwayat koreksi pada rute karyawan. |
| 9.5 · R17, R19–R20 | Lulus pada tiga perangkat. APK fixture Realme C11 berhasil dipulihkan dan diverifikasi. |
| 9.3 | `DEFERRED_BY_OWNER` dan `ACCEPTED_LIMITATION`. |

[Matriks penyempurnaan](M517_FINAL_REFINEMENT.md).

## M5.17 · Manajemen Karyawan · CLOSED

| ID | Kontrak | Bukti |
| --- | --- | --- |
| E01–E04, E31 | Aktivasi atomik, preset dan upgrade yang mempertahankan pilihan. Menu dan Pencarian Cepat Pengaturan mengikuti kapabilitas dan skema. | [Penerimaan M5.17](M517_ACCEPTANCE.md). |
| E05–E14, E25–E26 | Profil independen, kode, status, periode, arsip, rehire dan histori yang persisten. | [Penerimaan M5.17](M517_ACCEPTANCE.md). |
| E15–E24, E32–E34 | Hubungan akun opsional, perlindungan identitas, audit, operasi lokal dan referensi historis. | [Penerimaan M5.17](M517_ACCEPTANCE.md). |
| E27–E30 | V84 → V85, instalasi baru, pemulihan, 100 profil dan regresi Kasir pada perangkat wajib. | [Penerimaan M5.17](M517_ACCEPTANCE.md). |

**Gerbang E28 lulus.** DV8910, Realme C11 dan Poco F6 lulus
pemulihan V84 Aman, V85 Aman dan V85 Sederhana.
Pemasangan mandiri +80 pada Poco F6 lulus setelah penutupan.
[Penerimaan](M517_ACCEPTANCE.md) · [Pemasangan](evidence/m517/rollout-poco-80.json).

## M5.16.4 · Regresi dan kesiapan rilis internal · CLOSED

| ID | Kontrak | Bukti dan gerbang |
| --- | --- | --- |
| M5164-A | Rekonsiliasi pembelian kredit, penjualan campuran, kasbon, retur dan kehilangan stok. | Oracle nominal eksak, jurnal seimbang, retry idempoten, ringkasan operasional dan laporan usaha. |
| M5164-B | Checkout tetap dapat commit saat penulisan CSV dari snapshot. | Profil 10.000 penjualan, pemeriksaan snapshot, pembatalan dan pemeriksaan sesi. |
| M5164-C–E | Dua mode backup, tenggat snooze, penolakan akses, pemulihan dan kompatibilitas tiga perangkat. | [Gerbang dan hasil per perangkat](M5164_ACCEPTANCE.md). |
| M5164-F1 | PDF preset ID/EN lokal dari onboarding dan Mode Operasional. | Dua aset hasil generator, empat preset dan lima bagian. |
| M5164-F2 | Semantik alur dan perbaikan asersi panel lipat. | Pemilik mengecualikan partisipasi manual TalkBack lanjutan. [Penerimaan](M5164_ACCEPTANCE.md#f2--talkback-pada-poco-f6). |
| M5164-F3 | Barcode Code128 pada media bercelah, dengan ukuran halaman dan area cetak yang dapat berbeda. | Validasi media, dekode dan antrean otomatis lulus. Satu cetakan dan tiga cetakan berurutan masih belum diterima secara fisik. Uji dan penyempurnaan perangkat keras ditunda (`DEFERRED_BY_OWNER`). [Serah terima printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md). |
| M5164-G–H | Penutupan berdasarkan bukti, kemudian satu pembaruan mandiri in-place. | [Rekap M5.16](M516_FINAL_REPORT.md). |

## Penyempurnaan akhir M5.16.3 · CLOSED

| Temuan | Kontrak dan bukti |
| --- | --- |
| 9.1 | Varian dinamis lengkap, jumlah ID R-series kanonis tetap 245 sebagai baseline, dan penambahan ID sah diizinkan. Audit dan uji negatif masuk preflight. |
| 9.2 | Progres tampil setelah jeda. Impor mengakui baris sesudah commit dan rekonsiliasi bukti kelompok saat tinjau ulang. Android mengonfirmasi hasil ekspor hanya sesudah verifikasi tujuan. |
| 9.3 | Rekaman +77 DV8910/Poco ditemukan dan ditautkan bersama hasil gabungan. |
| 9.4–9.5 | Profil startup, frame, memori, laporan berskala dan checkout tuntas pada tiga perangkat, termasuk pengulangan umpan balik Realme C11. [Laporan](M5163_FINAL_REFINEMENT.md). |

## M5.16.3 · Arsitektur, lokalisasi dan kinerja · CLOSED

| ID | Kontrak | Pemetaan dan bukti |
| --- | --- | --- |
| M5163-01 | Dispatch ID/EN deterministik dan cakupan reason historis serta placeholder. | ARB, generator dan audit, karakterisasi Windows serta debug/profile Android. |
| M5163-02 | Layanan dokumen dengan fasad stabil, executor yang sama, validasi peran dan ledger atomik. | Impor, opname, draf penerimaan dan retur pemasok. Uji SQL/fasad/LAN dan rollback. |
| M5163-03 | Form dan kasir mempertahankan fokus dan revisi input. Umpan balik lambat mengikuti antrean, lease dan hasil sebenarnya. | Selektor Kasir, bagian Form Produk, indikator lokal dan uji transisi. |
| M5163-04 | V84 ekuivalen untuk instalasi, migrasi, restore dan posting setelahnya. | Modul DDL V25/V26/V55, oracle integritas dan suite migrasi. |
| M5163-05 | Pratinjau dan commit data besar, ekspor serta loyalitas mempertahankan fakta, hasil eksak dan ruang kerja aman. | Indeks sumber satu sesi, snapshot ekspor, halaman riwayat loyalitas dan pengujian skala. |
| M5163-06 | Verifikasi Windows, Chromium, tiga perangkat serta kinerja dengan fixture yang sebanding. | [Matriks dan hasil penerimaan](M5163_ACCEPTANCE.md). Pemasangan mandiri mengikuti CLOSED. |

## Penyempurnaan akhir M5.16.2 · CLOSED

| Temuan | Kontrak |
| --- | --- |
| 9.1 | Harga yang muncul pada pratinjau sama dengan proposal kanonis penerimaan. Versi, satuan, alokasi dan kebijakan yang berubah membatalkan persetujuan lama. |
| 9.2 | Draf yang sama mempertahankan bukti nominal saat konteks pembayaran berubah. Persetujuan yang terdampak diperbarui dan kelebihan nontunai perlu dicocokkan. |
| 9.3 | Kesalahan setelah pengajuan memerlukan bukti dari draf asal. Struk yang terkonfirmasi hanya mengacu pada penjualan asal. |
| 9.4 | Indikator lokal tak tentu tampil setelah jeda sekitar 400 ms dan mengikuti fase yang teramati. |
| 9.5 | Oracle operasional memeriksa fakta lintas transaksi. Checkout yang menunggu melakukan validasi pada saat lease tersedia. |
| 9.6 | Bandingkan jalur yang terdampak pada fixture dan kondisi yang sama, dengan ambang overlap yang telah ditetapkan. |

Windows, Chromium dan ketiga perangkat lulus uji yang berlaku untuk +76/V84.
Pemasangan mandiri pada Poco F6 terverifikasi setelah penutupan.
[Penerimaan penyempurnaan](M5162_FINAL_REFINEMENT.md) ·
[Bukti pemasangan +76](evidence/m5162-final/poco-rollout.json).

## M5.16.2 · Logika operasional dan keandalan UX · CLOSED

| Acuan | Persyaratan | Pemetaan |
| --- | --- | --- |
| §1 | Commit atomik, pemulihan draf asal, tinjauan pembayaran aktual dan tenggat backup. | `CheckoutService`, `CheckoutProvider`, `BackupScheduler` |
| §2 | Tinjauan harga material, promo deterministik, dan konfirmasi baru sesuai revisi. | `CartService`, `CashierStore`, mesin harga adaptif |
| §3 | Pratinjau piutang dan pemisahan retur dari pembayaran refund. | `SaleReturnsService`, layar Retur penjualan |
| §4–5 | Stok dan satuan historis, operasi Gudang LAN, serta hak loyalitas yang konsisten. | `InventoryService`, layanan LAN dan loyalitas |
| §6–7 | Pemulihan struk, otorisasi dan pengaturan, fokus pencarian, Undo serta aksesibilitas. | Kebijakan struk, layar Kasir, profil dan indeks pengaturan |
| §8–9 | Bukti Windows, Chromium dan tiga perangkat. Pemasangan final sesudah CLOSED. | [Penerimaan](M5162_ACCEPTANCE.md) · [Pemasangan mandiri terverifikasi](evidence/m5162/poco-rollout.json). |

## Penyempurnaan akhir M5.16.1 · CLOSED

| Temuan | Kontrak |
| --- | --- |
| 9.1 | Reklasifikasi mempertahankan dimensi analitis dan tidak mengulang mutasi dana. |
| 9.2 | Pembayaran pajak memenuhi batas efektif sumber di sepanjang kronologi yang terkait. |
| 9.3 | Koreksi penyebab dan asal temuan memakai bukti per operasi dan jumlah yang ditinjau. |
| 9.4 | Snapshot baru terikat pada konfirmasi Pemilik, nominal, cakupan, dan basis sumber. |
| 9.5 | Biaya penyedia kosong, nol, belum diketahui dan parsial konsisten dalam laporan dan ekspor. |
| 9.6 | Setoran kolektif mengalokasikan satu pembayaran ke sumber kompatibel secara atomik. |
| 9.7 | Panduan, label, versi, skema dan bukti penerimaan mengikuti kandidat yang diperiksa. |

[Penerimaan penyempurnaan](M5161_FINAL_REFINEMENT.md).

## M5.16.1 · Integritas Bisnis dan Keuangan · CLOSED

| ID | Persyaratan | Bukti |
| --- | --- | --- |
| M5161-01 | Pendanaan penerimaan, utang dan pembayaran aktual atomik dan dapat ditelusuri. | Alokasi terbagi, rollback, pembayaran awal dan penuh, bukti pembayaran terdahulu dan modal barang lulus pada fixture gabungan. |
| M5161-02 | Penyebab dan pembagian selisih stok terstruktur, kerugian diakui satu kali. | Rugi Rp75.000 dan revisi sesudah konfirmasi lulus uji terarah Windows dan Chromium. |
| M5161-03 | Hasil tercatat, cakupan parsial, posisi dan ekspor memakai fakta kanonis. | Angka dasar, hasil setelah koreksi dan basis ekspor lulus uji terarah. |
| M5161-04 | Setoran pajak internal menurunkan kewajiban dan dana dengan alokasi sah. | Setoran sebagian, pelunasan, pembalikan serta satu posting per gerakan laci terverifikasi. |
| M5161-05 | Agregat uang tepat pada batas yang didukung dan lintas platform. | Oracle integer bertanda lulus pada fixture terarah. Pengukuran pembanding tercatat di penerimaan. |
| M5161-06 | Snapshot tutup periode opsional, historis dan dapat dipulihkan. | Snapshot tetap sesudah perubahan pendapatan dan revisi sebab. Restore Chromium terverifikasi. |
| M5161-07 | Kesepakatan mencakup seluruh periode, dengan hak dan keputusan historis terjaga. | Uji batas V83 dan bukti historis V82 lulus di Windows. |
| M5161-08 | Rekonsiliasi independen, izin, migrasi, restore dan pengujian setiap perangkat. | Rekonsiliasi Windows, restore Chromium dan pemulihan pada tiga perangkat lulus. Perbandingan kinerja dilaporkan terpisah. |

[Pemetaan dan penerimaan](M5161_ACCEPTANCE.md).

## Penyempurnaan terarah M5.15.5 · CLOSED

| ID | Kontrak verifikasi |
| --- | --- |
| FIN26.1 | Hak historis peserta yang kemudian tidak memenuhi syarat mengikuti revisi profil, versi kesepakatan, batas hari lokal dan konfirmasi Pemilik. Penyelesaian kewajiban yang sudah tercatat tetap tersedia. |
| FIN27.1 | Restore mencocokkan ID serta nominal alokasi manual satu per satu dengan perintah penetapan sebelum promosi. |
| FIN28.1 | Status peserta saat ini menyaring rincian UI, PDF dan CSV. Cakupan total/grafik usaha dan laporan individual ditulis eksplisit. |
| FIN25.1 | Mutasi aktual laci mengikuti kebijakan pelacakan dan hanya terbentuk sekali. Kasir dan Gudang tidak dapat membaca, mengubah atau mengekspor data Investor. |

[Penerimaan dan gerbang perangkat](M5155_REFINEMENT_ACCEPTANCE.md).

## M5.15.5 · Investor, Kemitraan & Pembagian Keuntungan · CLOSED

| ID | Kontrak |
| --- | --- |
| FIN24 | Profil Pemilik, pemodal, pengelola dan pemberi pinjaman tetap terpisah dari autentikasi. Riwayat dan hak terdokumentasi bertahan setelah arsip. |
| FIN25 | Setoran dan pengembalian modal memakai posting aktual kanonis. Atribusi historis hanya menautkan modal sah, tanpa memindahkan dana. |
| FIN26 | Kepemilikan dan hak bagi hasil memiliki versi efektif independen. Persentase lengkap harus tepat 100%. |
| FIN27 | Simulasi tanpa posting. Penetapan, pembayaran sebagian/penuh dan pembalikan bergantung pada sumber unik, batas hak, cutoff, dan bukti. |
| FIN28 | Enam cakupan laporan, ekspor PDF/CSV, filter, privasi individual, akses Pemilik, migrasi V82 dan validasi arsip. |

[Penerimaan dan bukti](M5155_ACCEPTANCE.md).

## Penyempurnaan terarah M5.15.4 · CLOSED

| ID | Kontrak koreksi |
| --- | --- |
| FIN20.1 | Rasio kredit memakai bruto dan kredit dari transaksi yang sama. Rasio biaya memakai biaya terkonfirmasi dan basis alokasi, termasuk biaya nol eksplisit. |
| FIN23.1 | Perbandingan kelompok memakai periode dan identitas historis yang sama pada layar dan ekspor. PDF/CSV membedakan metrik penyedia dan menyebut ruang lingkup ringkasan profitabilitas. |

[Hasil uji dan bukti tiga perangkat](M5154_ACCEPTANCE.md#penyempurnaan-terarah-9193--closed).

## M5.15.4 · Analitik Keuangan Lanjutan · CLOSED

| ID | Kontrak |
| --- | --- |
| FIN18 | Ringkasan dan tren memakai fakta kanonis, periode lokal, perbandingan setara dan cakupan per metrik. |
| FIN19 | Profitabilitas menampilkan HPP diketahui, laba kotor parsial, kuantitas dasar, klasifikasi produk, margin dan peringkat. |
| FIN20 | Pengeluaran dan aktual biaya penyedia memakai kelompok historis dan basis rasio yang didukung. Arus kas memisahkan dana tertunda, transfer, saldo dan mutasi. |
| FIN21 | Kewajiban dan pencairan memakai sisa dan cutoff, tanggal yang didukung serta rasio biaya tertaut. |
| FIN22 | Pemilik dapat mengatur preset, target, batas biaya dan proyeksi. Jurnal tidak berubah. |
| FIN23 | Analitik dan ekspor PDF/CSV menjaga izin Pemilik, konsistensi snapshot, dan presisi. Migrasi serta penerimaan tiga perangkat, termasuk pemilih PDF/CSV, lulus. |

[Pemetaan dan bukti penerimaan](M5154_ACCEPTANCE.md).

## M5.15.3 · Laporan Keuangan Usaha · CLOSED

| ID | Kontrak |
| --- | --- |
| FIN13 | Ringkasan dan Laba Rugi memakai penjualan, HPP dan jurnal biaya aktual dengan cakupan parsial dan cutover. |
| FIN14 | Arus Kas dan Posisi Keuangan membedakan dana aktual, mutasi, saldo cutoff, serta aset dan kewajiban yang didukung. |
| FIN15 | Pemasukan & Pengeluaran dan Rincian Piutang, Kewajiban & Settlement menyediakan pengelompokan, filter dan sumber tertaut. |
| FIN16 | Pemilik mengelola pilihan laporan dan ekspor dalam profil toko. Pencarian Cepat ID/EN membuka pengaturan terkait. |
| FIN17 | PDF/CSV mengambil snapshot layar, menjaga presisi dan menolak akses atau revisi usang. V79→V80, arsip dan pemilih PDF/CSV lulus pada tiga perangkat. |
| FIN15.1 | Rincian menyamai subtotal kelompok, termasuk akun/kategori kosong, nama historis dan koreksi bertanda. |
| FIN14.1 | Ringkasan, arus kas, posisi dan ekspor memisahkan saldo diketahui, saldo belum diketahui, dana belum cair, serta mutasi periode. |

[Pemetaan sumber dan status penerimaan](M5153_ACCEPTANCE.md).

## Penyempurnaan akhir pascapenutupan M5.15.2

| ID | Kontrak V79 |
| --- | --- |
| FIN09 | Satu pencairan atomik untuk sampai 320 sumber. Refund terbukti dapat dipotong bertahap. Selisih bruto eksternal dipisahkan dari sisa pokok yang didukung. |
| FIN10 | Aksi saat opsi nonaktif dibatasi pada kewajiban atau bukti yang sudah tercatat. Pengamatan dan pencocokan tidak membuat posting. |
| FIN11 | Koreksi kredit append-only, berizin, dan mengikuti dependensi pencairan. Riwayat posisi biaya dapat diakses lintas halaman. |
| FIN12 | Migrasi V78 ke V79, histori V77 yang terdampak, serta validasi arsip native dan Web. Poco F6 menerima satu pembaruan sesudah penerimaan selesai. |

## M5.15.2 · Pencairan Dana & Rekonsiliasi · CLOSED

| ID | Kontrak | Bukti |
| --- | --- | --- |
| FIN09 | Alokasi langsung/tertunda, batch dan sebagian. Pokok, biaya aktual, potongan terbukti dan selisih terpisah. | [Matriks penerimaan](M5152_ACCEPTANCE.md) |
| FIN10 | Pengamatan saldo satu cutoff, bukti fisik laci, pencocokan mutasi dan pembukaan ulang tanpa posting. | [Matriks penerimaan](M5152_ACCEPTANCE.md) |
| FIN11 | Pemilik menyelesaikan pengiriman kasir yang terhambat. Pencairan memakai identitas persisten dan pembalikan tertaut. | [Matriks penerimaan](M5152_ACCEPTANCE.md) |
| FIN12 | V78, validasi arsip dan migrasi dari V76 dan V77. Penerimaan fisik lulus di DV8910, Realme C11 dan Poco F6. | [Matriks koreksi V78 dan histori V77](M5152_ACCEPTANCE.md) |

## Koreksi pascapenutupan M5.15.1

| ID | Kontrak | Bukti |
| --- | --- | --- |
| FIN04/FIN06 | Pratinjau saldo edit memperhitungkan pembalikan dan pengganti. Revisi keterangan laci berizin tanpa gerakan uang baru. | [Penerimaan koreksi](M5151_POST_CLOSURE_CORRECTION.md) |
| FIN04/FIN08 | Identitas pengiriman persisten, pemulihan aman setelah restart, dan arsip Sederhana dengan transaksi V76. | [Penerimaan koreksi](M5151_POST_CLOSURE_CORRECTION.md) |
| FIN06 | Status dan peran manual terpisah dari dokumen sumber otomatis. | [Penerimaan koreksi](M5151_POST_CLOSURE_CORRECTION.md) |

## M5.15.1 · Pemasukan & Pengeluaran

| ID | Kontrak | Bukti |
| --- | --- | --- |
| FIN04 | Transaksi manual bertipe, atomik, mata uang minor dan idempotent. | [Penerimaan](M5151_ACCEPTANCE.md) |
| FIN05 | Kategori immutable secara historis, preset dan akses kasir terbatas. | [Penerimaan](M5151_ACCEPTANCE.md) |
| FIN06 | Satu efek kanonis untuk gerakan laci, koreksi terhubung, history keyset. | [Penerimaan](M5151_ACCEPTANCE.md) |
| FIN07 | Saldo arsip terlihat, resolusi eksplisit dengan transfer nyata dan saldo diketahui. | [Penerimaan](M5151_ACCEPTANCE.md) |
| FIN08 | Skema V75, restore semantik dua arah dan bukti DV8910 susulan. | [Matriks DV8910](M5151_DV8910.md) |

## Koreksi pascapenutupan M5.15

| ID | Kebutuhan | Bukti atau cakupan |
| --- | --- | --- |
| FIN03 · Tunai | Asal laci eksplisit mengikuti pemetaan pada epoch posting, termasuk saat pencatatan fisik mati. Koreksi V73 append-only. | Rekonsiliasi OFF/ON, Kasbon, refund, pembatalan, supplier, V73→V74. |
| FIN02 · Pembukaan akun | Pembukaan akun aktif mendukung nol, nominal dan belum diketahui secara atomik dan berizin. Akun V73 yang belum bergerak dapat dikonfirmasi. | UI, otorisasi, rollback, arsip akun dan retry. |
| FIN01/FIN06 · Kelengkapan | Sumber eligible dan jurnal saling divalidasi. Batas aktivasi berbasis cohort yang tersegel, bukan jam dinding. | Fixture waktu sama, posting nol, korupsi, staging Android/Web dan uji submit ARM32. |

[Laporan penerimaan](M515_POST_CLOSURE_CORRECTION.md).

## M5.15 · Fondasi Manajemen Keuangan Usaha · CLOSED

| ID | Kebutuhan | Bukti atau cakupan |
| --- | --- | --- |
| FIN01 | Jurnal balanced, append-only, idempotensi dan referensi, integer dan cakupan | Pemeriksaan jurnal, rollback dan validasi arsip |
| FIN02 | Cutoff, saldo awal eksplisit, pengarsipan akun dan pemetaan berversi | Fixture V72, posisi awal, stale preview/retry, bukti riwayat |
| FIN03 | Penjualan, Kasbon, pajak, retur, refund, HPP dan MDR | Fixture nominal yang memisahkan penjualan dari pembayaran |
| FIN04 | Penerimaan, perubahan stok, supplier termasuk host Gudang LAN dan jurnal laci | Fixture transaksi dan loopback host/klien |
| FIN05 | Pemilik, ringkasan, riwayat, preset dan pencarian ID/EN | Pemeriksaan service, rute, dan ukuran layar kecil |
| FIN06 | SQLCipher/SQLite, arsip, kinerja dan isolasi perangkat | Matriks [penerimaan dan rollout](M515_ACCEPTANCE.md) |

## M5.14 · Manajemen Pajak · CLOSED

| ID | Kebutuhan | Bukti atau cakupan |
| --- | --- | --- |
| TX01 | Pajak default nonaktif, konfigurasi Pemilik, preset bebas dari pajak, Pencarian Cepat | Fixture V71→72, siklus ganti/reset saat aktif dan nonaktif, serta akses dan widget 320 px/2×. |
| TX02 | Resolusi independen, non-pemungutan eksplisit, edit sebagian, waktu lokal dan pratinjau terjadwal | Matriks mesin, uji epoch zona/store, penolakan bukti basi dan pratinjau ecer, grosir serta admin. |
| TX03 | Nominal campuran, promo, poin, kasbon, Campuran, pembulatan dan checkout atomik | Fixture finansial host dan perangkat. |
| TX04 | Snapshot, retur residual, batal, retry dan dokumen historis | Fixture penjualan dan retur setelah pembukaan ulang. Struk digital serta raster 384 px. Detail retur dari Laporan. |
| TX05 | Laporan menurut riwayat, pembulatan, koreksi bertanda, CSV, HPP dan laba | Rekonsiliasi nominal dan tes ekspor. Pajak tercatat adalah fakta operasional. |
| TX06 | V71→72, kesinambungan V72 +59, Aman/Sederhana, Web, Gudang LAN, Realme dan pemasangan mandiri | [Gerbang dan hasil per target](M514_ACCEPTANCE.md#koreksi-dan-gerbang-penutupan-514). |
| TX07 | Kontrak pajak pembelian dan fakta M5.15 | Antarmuka terdokumentasi. Pencatatan pembelian dan penentuan kreditabilitas ditunda. |

## M5.13.1 · Hierarki dan Pencarian Cepat Pengaturan · CLOSED

| ID | Cakupan | Bukti |
| --- | --- | --- |
| H01–H07 | Delapan kelompok, draf dan tur, isi struk dan logo, editor lama, otorisasi, platform serta notifikasi bersama. | Matriks [penerimaan M5.13.1](M5131_ACCEPTANCE.md). |
| H01 · Ikon | Delapan ikon kelompok, ikon Tentang SkyBee dan Zona bahaya, urutan serta ekspansi yang sama. | Suite widget `m5131_settings_widgets_test.dart` dan [status](STATUS.md#m5131--ikon-pengaturan). |
| S01–S07 | Registry tunggal, pemeringkatan ID/EN, fokus dan kembali, tiga riwayat lokal, waktu pencarian. | Matriks [penerimaan M5.13.1](M5131_ACCEPTANCE.md). |
| R01–R03 | Regresi alur M5.13, data V71, arsip dan kinerja sebelumnya. | [Penerimaan M5.13.1](M5131_ACCEPTANCE.md) dan [audit pemasangan Poco](evidence/m5131/poco-rollout.json). |

### Koreksi pascapenutupan M5.13.1

| ID | Cakupan | Bukti |
| --- | --- | --- |
| C01–C07 | Alias ID/EN, tujuan aktual, kondisi Drive dan PIN, kontrol biaya admin, loyalitas, profil label dan audit inventaris. | [Laporan koreksi](M5131_POST_CLOSURE_CORRECTION.md) · [Inventaris aktif](M5131_INVENTORY.md). |
| C08–C11 | Regresi pencarian dan formulir, pengukuran profil, skema 71, preservasi data dan pemasangan mandiri. | [Matriks koreksi](M5131_POST_CLOSURE_CORRECTION.md#status-verifikasi). |

## M5.13 · Metode pembayaran, MDR dan biaya admin

| ID | Kebutuhan | Bukti penerimaan |
| --- | --- | --- |
| PAY-01 | Master Pemilik, metode stabil, gambar QRIS per instrumen, arsip dan pilihan profil terpisah. | Lulus host dan Android untuk identitas, gambar, arsip, pengaturan dan otorisasi. Default profil dibuktikan di host. |
| PAY-02 | Dropdown kasir, beberapa instrumen dalam Campuran, QRIS sesuai pintasan, konfirmasi manual, total dan audit tunai. | Widget ID/EN lulus pada 320 px. Fixture memverifikasi alokasi tunai/nontunai, rehidrasi draf serta pengujian aturan kas. |
| PAY-03 | MDR per kejadian, presisi minor, tarif bertingkat dan status estimasi, belum diketahui atau nol. | Lulus batas templat, pembulatan, skenario nominal dan satu biaya tetap per pelunasan lintas penjualan. |
| PAY-04 | Biaya admin independen, opt-in Pemilik, total resmi, snapshot, cakupan, retur dan pendapatan terpisah. | Lulus default setiap profil dan upgrade, penolakan modifikasi tanpa izin, kutipan usang, rollback, retur tetap dan persentase. |
| PAY-05 | Piutang, loyalitas, koreksi, retur dan struk menjaga fakta dan riwayat. | Lulus regresi domain, pelunasan, retry, retur metode arsip, basis poin, salinan struk dan ekspor CSV/XLSX. |
| PAY-06 | Migrasi, backup, validasi Web, APK dan kinerja perangkat. | V69→V70, fixture SQLCipher, Backup Aman/Sederhana, restore Chrome, identitas APK dan profil Realme lulus. Bukti dan batas penerimaan dicatat dalam laporan. |
| PAY-07 | Metode pengembalian aktual dan sumber asli opsional. Instrumen arsip memerlukan sumber yang sesuai dan kapasitas cukup. Satu payout per retur. | Fixture V70→V71 menguji pilihan sama/berbeda, tunai, Campuran, instrumen arsip, sumber tidak sah dan retry. |
| PAY-08 | Biaya penyedia refund berversi. Pemilik memakai autentikasi baru dan alasan. Status berupa belum diketahui, nol, atau nominal terkonfirmasi. | Fixture menguji pembatasan akses, konflik revisi, audit, agregasi serta kesetaraan nominal payout dan MDR awal. |
| PAY-09 | Label laba kotor barang ID/EN, cakupan biaya masuk, serta ekspor dan validasi V71. | Fixture label ID/EN dan contoh Rp97.000, regresi ekspor serta validasi backup tercatat dalam laporan koreksi. |

[Bukti dan batas verifikasi](M513_ACCEPTANCE.md).

## M5.12 · Loyalitas dan harga pelanggan

| ID | Cakupan | Bukti penerimaan |
| --- | --- | --- |
| LO01–LO08 | Pembayaran bawaan, konfigurasi poin, ledger, kasbon dan retur | PASS checkout dan pembayaran terarah, penukaran, hak pending, expiry, reversal, retry dan rekonsiliasi lot asal. |
| LO09–LO18 | Tingkatan, kategori, harga per SKU, member dan preset | PASS penghitungan tier, kalender toko, tenggang, retur, assignment, minimum satuan dasar, preset serta UI Kasir/Pemilik ID/EN. |
| LO19–LO21 | Atomisitas, laporan, data lama, backup dan LAN | PASS rollback, PDF/CSV, restore Aman/Sederhana pada DV8910, restore Web, regresi LAN dan audit in-place Poco F6 V68→V69 pada 141 tabel lama. |

[Matriks keputusan dan pengujian](M512_FINAL_REPORT.md).

## M5.11 · Multisatuan adaptif

| Persyaratan | Cakupan | Status |
| --- | --- | --- |
| MU01–MU05, MU15–MU16 | Identitas, revisi, konfigurasi, migrasi dan preset | PASS fixture V68, empat preset, form barang dan kompatibilitas kemasan V67. Audit data toko Poco mencocokkan fakta pada 139 tabel lama. |
| MU06–MU08 | Penerimaan, opname, stok awal, HPP dan kandidat kelompok | PASS fixture 145, 257 dan 140 dasar, rollback stok awal, koreksi/retur pemasok, dan perlindungan edit kelompok. |
| MU09–MU14 | Pencarian, barcode, harga, keranjang, struk, retur dan laporan | PASS resolver, Global/Scoped, Retail First dengan dus tanpa pindai, harga campuran, struk, retur historis dan ekspor dengan akses Pemilik. |
| MU17–MU20 | Transfer, LAN, backup, kinerja dan lintas perangkat | PASS transfer V2, kolom eksternal ID/EN dan rollout +52. Bukti restore, LAN, Web inti dan kinerja Android dipakai ulang. |

[Matriks MU01–MU20 dan T01–T17](M511_FINAL_REPORT.md).

## M5.10.1 · Penjadwalan cadangan otomatis

| ID | Implementasi | Penerimaan |
|---|---|---|
| B01–B04 | `AutomaticBackupPrompt`, `AutomaticBackupStatus`, `BackupScheduler`. Waktu dinamis, satu dialog per kesempatan, tunda satu jam hingga deadline. Pemilik dan Kasir tanpa PIN. | [Matriks dan bukti](M5101_FINAL_REPORT.md#matriks-penerimaan) |
| B05–B06 | Gate checkout dan antrean database, migrasi V67, penundaan dan penanda waktu persisten. | [Matriks dan bukti](M5101_FINAL_REPORT.md#matriks-penerimaan) |
| B07–B08 | WorkManager dan gate lintas engine. Banner snapshot, penyelesaian, dan status tunggu checkout. | [Matriks dan bukti](M5101_FINAL_REPORT.md#matriks-penerimaan) |
| B09–B10 | Consent dan generasi yang sama, retry Keystore, fingerprint serta format arsip yang sama. Bukti M5.10 dipakai kembali. | [Matriks dan bukti](M5101_FINAL_REPORT.md#matriks-penerimaan) |

## M5.10 · Harga adaptif dan promosi

| ID | Cakupan | Status |
| --- | --- | --- |
| P01, P06, P07 | Mesin murni, pemilihan deterministik dan konflik paket | Oracle 80 keranjang, alternatif transaksi/produk dan tie urutan terbalik. |
| P02, P03, P04 | Kategori, pengecualian dan grosir bertingkat | Arsip/reaktivasi dan penolakan Gudang, tier melalui Kasir, kompatibilitas CSV/XLSX M5.9. |
| P05, P08, P09 | Enam tipe, jadwal dan aksi hadiah | Tes jadwal dan konflik, editor ID/EN, CTA Kasir hanya untuk hadiah dengan stok layak. |
| P10, P11, P12 | Guard, retur alokasi dan member satu draf | HPP unknown/nol dan token berubah, split QRIS/tunai, retur nominal dan stok, serta draf member/kasbon. |
| P13, P14, P15 | Simulasi, preset dan fakta analitik | Laba dan 160 keranjang setara, upgrade/downgrade/reaktivasi serta alokasi snapshot/restore. |
| P16 | Performa dan kesetaraan lintas platform | Nominal perangkat cocok. Realme ARM32 p95 scan→keranjang 865,571 ms dan submit yang tiba saat commit impor 1.133,338 ms. Snapshot 101/10.001 produk memenuhi batas khusus Realme 7/20 detik yang disetujui, dengan UI responsif, integritas dan nol ANR. |

[Matriks P01–P16 dan bukti M5.10](M510_FINAL_REPORT.md).

## M5.9 · Katalog dan struk digital

| ID | Persyaratan | Bukti dan status |
| --- | --- | --- |
| M59-A | XLSX/CSV/TSV lokal, header fleksibel, pemetaan ID/EN, profil lokal dan format generik | Parser, kamus dan wizard tersedia. Pemilih Android menyimpan pilihan sementara sampai Pemilik masuk kembali. Kompatibilitas ekspor Kasir Pintar belum diverifikasi. |
| M59-B | Identitas, validasi preset, relasi, stok/HPP, konflik dan transaksi aman | Pratinjau sampai 100 baris, commit atomik paling banyak dua baris, audit tiap kelompok dan tinjauan ulang setelah operasi lain mengubah revisi. |
| M59-C | Template, ekspor round-trip, proteksi formula dan nama file | Ekspor CSV/XLSX serta fixture lintas toko. Android memeriksa izin lagi sebelum penulisan dan membaca kembali hasilnya. Data historis dan saldo di luar kontrak. |
| M59-D | Struk teks/PDF offline dari checkout dan histori. Akses dan kewajiban kertas tetap berlaku. | Jalur snapshot dan PDF terintegrasi. Lihat batas bukti platform pada laporan. |
| M59-E | Penerimaan regresi, UI, perangkat, kinerja dan paket mandiri | **CLOSED.** Realme lulus pemilih fisik dan backup/pembaruan. Sampel checkout lulus, Windows 1.184 lulus, dan paket mandiri +46 terpasang. `c9a2317` terverifikasi pada `main`. [Matriks penerimaan](M59_FINAL_REPORT.md). |

## M5.7.3 · Harga beli referensi dan laba kotor parsial

| ID | Persyaratan | Bukti dan status |
| --- | --- | --- |
| M573-A | Versi aktif dan histori README selaras. Sumber restore Android memakai judul Drive/file dalam ID dan EN. | Audit sumber, regresi picker dan label bilingual. |
| M573-B | Harga yang diisi saat stok nol persisten dengan basis tepat, tanpa mutasi stok. | Fixture opsi/wajib, unit/kemasan, varian, buka ulang, preset dan harga penerimaan aktual. |
| M573-C | Laba parsial dan cakupan memakai snapshot baris bertanda dan nilai aktivitas absolut. | Fixture checkout campuran, retur dan reversal. Metrik total tetap nullable. |
| M573-D | Ringkasan, grafik/tabel, kelompok dan CSV/XLSX memakai definisi/scope yang sama. | Regresi nilai dan status, lokal ID/EN, layar sempit, serialisasi ekspor dan pembatasan akses. |
| M573-E | Migrasi aditif, restore aman, kinerja, APK dan integrasi GitHub terverifikasi. | Lulus pada cakupan otomatis. Tiga perangkat memakai fixture SQLCipher. Paket mandiri +42 terpasang di Poco F6. Batas bukti dicatat di [laporan M5.7.3](M573.md). |

## M5.7.2 · Penyempurnaan penerimaan

| ID | Implementasi dan bukti | Status |
| --- | --- | --- |
| A-01 | `PinBoxes` membatasi empat digit. Uji ketukan identik, hapus satu, koreksi dan kiriman tunggal. | Diimplementasikan |
| A-02 | `PinKeyIsolation` menjaga kontrol autentikasi. Uji HID sintetis, Enter, input IME, aksi semantik, cover rute, layout dan Web. | Scanner HID fisik pada PIN lulus di Poco F6. TalkBack ditunda dan diterima sebagai pengecualian penutupan. |
| A-03 | Wizard dan `OnboardingService` mempertahankan pilihan pemilik tunggal serta aturan banyak peran. Fixture SQLCipher menguji penyiapan tanpa PIN dan pendaftaran kemudian. | Diimplementasikan |
| A-04 | `SecuritySettingsProvider` menyegarkan mode setelah perubahan akses Pemilik. Uji widget mendaftarkan PIN, membuka gate dan memeriksa aksi baru pada rute pengaturan yang sama. | Uji rute lulus |
| A-05 | `BackupEnvelope` dan `BackupService` berbagi pemilihan kredensial dan validasi antara penyiapan dan pengaturan. Aman memakai Kode-A/QR. Sederhana V2 memakai seed portabel setelah persetujuan. Sederhana V1 memakai kunci asal. | Drive nyata A2/B2 dan pemulihan demo asli melalui picker OEM lulus pada Poco. APK eksternal +41 memulihkan A2, B2 dan demo lewat pemilih Android dan lulus startup dingin. |
| A-05 · Indikator mode | Kartu dan bilah atas memakai rona merah lembut saat Sederhana tersimpan serta tetap menyebut nama, ikon, dan risiko. Indikator mengikuti tema dan skala teks. Pemilihan arsip, pembatalan dan kegagalan menyimpan mode tidak mengganti indikator; backup rutin mengikuti persetujuan tersimpan. | Cakupan widget pada checkpoint E.1a. |
| A-05 · Pulsa mode | Satu pulsa saat membuka menu dengan mode Sederhana tersimpan dan setelah berhasil beralih ke mode itu. Android memakai efek sentuh 72 ms jika mendukung durasi dan kontrol amplitudo, lalu memakai pulsa ringan bawaan pada perangkat lain. Preferensi getaran tetap berlaku. | Pengguna menyetujui durasi setelah dua pemicu diperiksa di Poco F6. |
| B-01, B-02, B-03 | Dua dump MIT terpatok dan hash diverifikasi. Generator mereproduksi SQLite v1. Native membuka saat dibutuhkan dan Web memakai SQLite WASM memori. Query plan, ukuran dan waktu dicatat. | Diimplementasikan |
| B-04, B-05 | `StoreAddressCard` dan `AddressEditor` memakai dropdown berjenjang, pemilihan untuk kecamatan ambigu, desa manual, saran kode pos, dan fallback. Uji sintetis memeriksa input, pencarian dan hasil asinkron usang. | Diimplementasikan |
| B-06 | V63 menambah metadata nullable. Fixture SQLCipher membuktikan migrasi V62 dan pemulihan V62/V63. Uji penyiapan dan pengaturan memeriksa alamat siap tampil serta snapshot struk lama. | Uji kompatibilitas lulus |
| C-01, C-05 | Pilihan toko baru/lama memisah identitas dan sumber restore. Pulih dari arsip sebelum PIN/identitas baru. Header penyiapan tanpa pintasan LAN. | Diimplementasikan |
| C-02, C-03 | Mode memakai nilai preset tersimpan dan Simulasi M5.8. Perbandingan detail membuka PDF lokal ID/EN dari onboarding dan Mode Operasional. | [Penerimaan M5.16.4](M5164_ACCEPTANCE.md) |
| C-04, C-07, C-08 | Jalur satu Pemilik boleh menunda PIN. Tinjauan dapat diedit dan dilanjutkan dari draft, hanya berisi pilihan nonrahasia. Langkah mengikuti jalur dan footer muncul setelah penulisan sukses. | Diimplementasikan |
| C-06 | Lembar kredensial PIN Pemilik dengan konfirmasi terpisah. Ekspor mengikuti dukungan platform, draf email tanpa kode, penutup saat background dan perlindungan native. | PDF di emulator lulus. Uji langsung aplikasi penerima dan cetak sistem tetap menjadi pengecualian penutupan. |
| D-01 | Tiga preset menonaktifkan pintasan langsung Kasbon/Retur; Custom mengaktifkan keduanya. Lainnya selalu memuat kedua daftar. Toko berjalan mempertahankan pilihan independen saat menerapkan atau mereset mode, serta pilihan tersimpan saat upgrade dan restore. Simulasi dan sumber perbandingan selaras. | Windows, Web dan pemulihan SQLCipher lulus |
| D-02 | Aksi printer Kasir menunjukkan registrasi, koneksi dengan perangkat terpilih, progres, atau status yang belum pasti. Aksi menuju pengaturan yang sama. Pengamatan Android berbasis peristiwa dan lifecycle. Web menampilkan batas dukungan. | Poco F6 dan MP-581RL membuktikan registrasi, status saat terhubung, titik merah setelah antrean selesai, serta cetak uji 58 mm setelah printer dimatikan dan dinyalakan kembali. |
| D-03 | Kartu favorit mengikuti tinggi tertinggi per baris, harga sejajar, dan varian lengkap dapat dibaca. Riwayat kosong mengikuti naskah yang disetujui, terpisah dari pemuatan, galat, kandidat tak layak jual, dan filter pencarian. Kandidat baru otomatis tampil dari pemeringkatan yang berlaku. | Bukti widget dan perangkat di checkpoint D.2 |
| D-04 | Global mengambil snapshot kueri/filter; Scoped memulai dari kelompok dan petunjuk peringkat awal tanpa filter Kasir yang tidak terkait. Perubahan rute tetap lokal, keranjang bersama, dan Back memulihkan keadaan Kasir. | Windows dan SQLCipher pada tiga perangkat lulus |
| D-05 | Refokus memvalidasi halaman awal Quick Search dengan kueri/filter yang sama. Invalidation dan generasi menahan respons usang. Status loading, kosong dan gagal terpisah. | Regresi hasil usang, harga dan stok lulus |
| D-06 | Input fokus dan saran sama lebar; kamera/Filter kembali saat blur. Editor Quick Search tetap terpasang setelah scan. Kode yang ditolak terseleksi, dan suffix ganda tidak mengulang satu masukan. | HID Quick Search, Global dan Scoped lulus pada Poco F6. Fixture Scoped merekam tepat satu unit untuk satu scan, tanpa transaksi penjualan. |
| D-07 | Exception pertama `bool` pada offset `double?` terkonfirmasi. Ekspansi lokal dan kepemilikan fokus mengatasi benturan PageStorage. Pengeditan, refresh, navigasi, perubahan draft dan simpan lulus Windows, lalu fixture Poco F6. | Diverifikasi pada D.1 |
| D-08 | Skema 64 menyimpan empat pilihan bawaan aktif di tingkat toko. Pratinjau langsung dan snapshot memakai komposisi yang sama serta metadata kode pos bila tersedia. Snapshot lama, reprint dan otorisasi Pemilik dipertahankan. | Fixture SQLCipher dan Web lulus pada D.1. Cetak fisik E.2 mengonfirmasi kode pos, kontak dan catatan kaki struk historis serta penyembunyian kode pos dan kontak pada struk baru. |
| E-01 | `ScreenPrivacy` meredaksi bagian sensitif sebelum proteksi native aktif dan saat ke latar. Cakupan bertingkat dan frame pengganti mengatur kapan `FLAG_SECURE` dilepas. Web mengandalkan redaksi aplikasi, sedangkan penangkapan layar dikendalikan browser/OS. | Fixture rilis sintetis pada Poco F6, Realme C11 dan DV8910 lulus |
| E-02 | Kandidat +41 mencatat 1.159 lulus, 0 gagal dan 6 dilewati tanpa timeout di Windows. Sebanyak 30 uji Android JVM dan smoke Chromium lulus. Pemasangan mandiri in-place, startup dan data terverifikasi pada Poco F6. APK eksternal AOT +41 terverifikasi pada emulator 16 KiB. | UAT manual terpisah dibebaskan oleh Pemilik. Hasil dan pengecualian dicatat pada [finalisasi E.2 dan E.3](M572.md#finalisasi-e2-dan-e3--16-desember-2026). |

## Histori verifikasi paket uji eksternal +31 · 12 Desember 2026

Identitas, sertifikat uji khusus, AOT non-debuggable, tiga ABI dan
alignment 16 KiB lulus. Integritas arsip SQLCipher serta pemulihan
melalui Pengaturan dan restart aplikasi lulus. Pemulihan sebelum
penyiapan gagal pada emulator dan dicatat sebagai keterbatasan jalur.
Google Drive paket eksternal menunggu konfigurasi OAuth tersendiri.
[Verifikasi dan cakupan](SKYBEE_EXTERNAL_RELEASE.md).

## M5.7.1 · Checkout dan kasbon

| Persyaratan | Bukti terarah |
| --- | --- |
| Visibilitas dan reset profil | Nilai awal V61→V62, preferensi lama, revisi, alih preset, reset serta penguncian member dan audit diuji di `m571_checkout_test.dart`. |
| Checkout member dan QRIS | Suite widget menguji pemilihan eksplisit, form member, QRIS tersembunyi pada metode baru, draf lama, Transfer/Gabungan, serta Kasbon semua → Tunai. |
| Keutuhan transaksi | Uji SQL memeriksa penolakan member wajib di commit, identitas yang disiapkan, transaksi berikutnya, rollback dan retry. Uji M5.8 meliputi checkout dengan pencarian dan facet yang mengantre. |
| Riwayat kasbon | Uji SQL memeriksa agregat setelah pelunasan, koreksi, pembatalan dan retur, termasuk cursor dan urutan dua retur pada waktu sama. |
| Migrasi dan pemulihan | Fixture SQLCipher lulus migrasi V61→V62 dan pemulihan arsip V57, V61 dan V62. Arsip Owner lolos pratinjau autentikasi, dan audit upgrade mencocokkan fakta pada 132 tabel asal. |
| Sesi 2A · Kompatibilitas profil | Matriks M5.8 dan bit UI lama dipertahankan. Perubahan pintasan menjaga status, asal, biaya, stok, field wajib, dan identitas toko migrasi. |
| Sesi 2A · Visibilitas audit | Pengaturan, pratinjau, menu kasir dan checkout memakai kewajiban audit yang sama. Uji mencakup jadwal audit, sesi aktif, pergantian hari, penurunan preset, penutupan, dan pratinjau yang kedaluwarsa. |
| Sesi 2B · Umpan balik, istilah, Urungkan | Preferensi lokal independen, suara hanya untuk kegagalan tambah dan commit penjualan, istilah kasir dan pemilik diperiksa terpisah, aksi Urungkan usang dinonaktifkan. |
| Sesi 2B · PIN cepat | Enter memakai stabilisasi yang sama dengan pengiriman otomatis. Uji memasukkan komposisi, koreksi, angka nol awal, digit berulang, dan kode batang panjang. |
| Sesi 2B · Ekspor manual | Nama memakai waktu snapshot dan zona toko, dapat diedit pada ekspor portabel Android, dan tidak memengaruhi pemulihan arsip lama. |
| Sesi 2B · Penerimaan akhir | Windows lulus 1.105 kasus dengan enam skip beralasan. Rollout +31 diverifikasi pada Poco F6 Owner dan Web lokal standar. |

[Checkpoint dan cakupan perangkat](M571_HANDOFF.md).

## Penutupan persyaratan M5.8 · 12 Desember 2026

Keputusan 1–36 direkonsiliasi dengan bukti Windows, Poco, Realme, DV8910 serta browser. Keputusan 35 lulus 1.092 kasus dan enam skip beralasan. Keputusan 36 lulus dengan pemasangan in-place dan promosi Web +30 skema 61. Pengecualian pada keputusan 27 dan 28 berlaku hanya untuk beban yang disetujui. [Matriks 36 keputusan](M58_FINAL_ACCEPTANCE.md#jejak-36-keputusan).

## Toleransi penggantian kueri DV8910 · 11 Desember 2026

Keputusan 28 **PASS** pada runtime `16385db` untuk DV8910 dengan 50.000 SKU. Khusus `kopi` → `indomie goreng`, pengguna menyetujui batas p95 hasil 10.000 ms. Hasil p95 9.786 ms dan 12 operasi bisnis selesai dalam satu detik. Kueri 50.000 SKU lain tetap 4.000 ms. [Bukti](M58_C4_HIGH_HANDOFF.md#verifikasi-replacement-dan-facet-dv8910--11-desember-2026).

## Toleransi alias Realme · 11 Desember 2026

Keputusan 27 menerima hasil UI p95 2.023 ms pada kueri `mi goreng unggulan` dengan 10.000 SKU di Realme C11 sesuai batas khusus 2.050 ms. Keputusan 28 lulus di Realme 10.000 SKU. Koreksi penggantian dua kata DV8910 50.000 SKU menunggu penerimaan kandidat. [Bukti dan ambang](M58_FINAL_ACCEPTANCE.md#kontensi-arm32--11-desember-2026).

## Penerimaan tambahan C2/C3 · 11 Desember 2026

Keputusan 10–11, 18, 20, dan 24 mendapat bukti terarah tambahan. Cakupan baru meliputi penurunan preset Lanjutan ke Sederhana, rekonsiliasi mode stok, fokus dan Back di Kasir serta kedaluwarsa dan reservasi pada batch yang sama. Kegagalan kinerja pada keputusan 28 tetap memblokir keputusan 36. [Matriks 36 keputusan](M58_FINAL_ACCEPTANCE.md#jejak-36-keputusan).

## Regresi kandidat +30 · 11 Desember 2026

Regresi Windows pada `1d9792a` lulus dengan 1.084 PASS dan 6 SKIP yang sama dengan baseline. Kinerja facet stres ARM32 dan cakupan penerimaan perangkat tetap dinilai terpisah. [Bukti Windows](M58_WINDOWS_REGRESSION.md) · [Matriks 36 keputusan](M58_FINAL_ACCEPTANCE.md#jejak-36-keputusan).

## Toleransi dan gate kandidat +30 · 11 Desember 2026

Keputusan 28 memakai toleransi p95 850/1.100 ms khusus barcode→keranjang dan Quick Search saat Global typo berat pada katalog besar. Skenario Global biasa tetap memakai batas sebelumnya. Kandidat +30 disiapkan dengan perilaku `31a1212`, skema 60 dan paket mandiri kompatibel. [Ledger 36 keputusan](M58_FINAL_ACCEPTANCE.md#jejak-36-keputusan) · [Gate dan langkah lanjut](M58_REALME_FINAL_GATE.md).

## Rekonsiliasi kandidat M5.8 · 11 Desember 2026

Matriks audit memisahkan bukti historis dan bukti kandidat, termasuk hasil UI C2 baru untuk pembatalan serta dua perubahan preset melalui konfirmasi. Windows penuh pada `b4c358e` tetap menjadi baseline 1.076 PASS, 6 SKIP. Status kinerja kueri luas dan gate akhir mengikuti [matriks audit](M58_CONTINUATION_AUDIT.md) dan [ledger 36 keputusan](M58_FINAL_ACCEPTANCE.md).

## Bukti penutupan M5.8 · 10 Desember 2026

Facet otomatis dijadwalkan setelah hasil pertama dan pekerjaan usang tidak memasuki SQL utama Kasir. Optimasi SQL ukuran mempercepat Global pada ketiga perangkat acuan. Toleransi praktis yang disetujui pada 11 Desember lulus untuk kueri ukuran, termasuk barcode dan operasi ARM32. Operasi ketika kueri luas aktif tetap melampaui batas pada probe Poco dan DV8910. Ambang Global tetap. Bukti buka ulang, dampak ke operasi bisnis, dan sisa verifikasi Poco dicatat pada [handoff kinerja](M58_C4_HIGH_HANDOFF.md).

Kandidat `1cab943` menutup sebagian kesenjangan implementasi C1–C3. [Ledger penerimaan](M58_FINAL_ACCEPTANCE.md) mencatat hasil per keputusan, ambang kinerja Global yang direvisi pengguna dan gate rollout yang tersisa. Backup dan restore Google Drive nyata lulus pada profil Android uji terpisah dengan data sintetis.

## Lanjutan M5.8 · 8 Desember 2026

| Checkpoint | Kriteria | Status |
| --- | --- | --- |
| C0 | Desain, peta 36 keputusan dan baseline aktual | Delapan kasus lama dan sepuluh tambahan diklasifikasikan. Uji layout Kasir kini selesai tanpa teardown macet. [Regresi Windows](M58_WINDOWS_REGRESSION.md). |
| C1 | Metadata, revisi, operasi kelompok, migrasi dan backup | Kandidat V58 menambah kombinasi SKU eksplisit, saran manual, harga massal, label transaksi baru dan filter di Per Kelompok. Verifikasi perangkat dan sisa gate dirinci pada [laporan C1](M581_VARIANTS.md). |
| C2 | Profil atomik, member, no-PIN, onboarding dan pemulihan awal | Windows, Chrome, Poco F6 dan Realme C11 lulus pemeriksaan terarah awal. Penerimaan lanjutan dilacak pada [laporan C2](M582_ADAPTIVE_PROFILE.md). |
| C3 | Pencarian hibrida, facet, scanner dan integrasi LAN | Query, alias, pagination 27 facet, scanner sintetis, TLS loopback, revisi lintas tahap dan kesetaraan ranking strong/shortlist lulus Windows. Gate UI dan operasi berbeban Realme 10.000 SKU lulus. Verifikasi stres penggantian DV8910 masih terbuka. [Laporan C3](M583_DEEP_SEARCH.md). |
| C4 | Regresi terintegrasi, benchmark dan rollout | SkyBee +29 terpasang in-place pada Poco F6 dengan audit V57→V60. Flutter Web standar +29 aktif di origin sebelumnya. Kandidat akhir sementara mencakup 171 file Windows dengan 1.076 PASS dan 6 SKIP. Latensi Global serta cakupan profil dan perangkat menahan rollout kandidat. [Ledger penerimaan akhir](M58_FINAL_ACCEPTANCE.md). [Laporan integrasi](M58_INTEGRATED_ACCEPTANCE.md). |

Pemeriksaan terbaru mencakup optik barcode dan QR Poco F6, SQLCipher
mandiri DV8910, konkurensi SQLCipher Realme C11, serta pembukaan kembali
ruang standar sintetis Web +23 di +29. Web standar aktif pada +29 dengan startup loopback dan CSV terverifikasi.
Rollout Android dan pemulihan cadangan terbaru tercatat. Sasaran
latensi Global dan cakupan native lengkap DV8910 masih terbuka.
[Laporan checkpoint](M58_INTEGRATED_ACCEPTANCE.md#checkpoint-aman--9-desember-2026).

DV8910 dan Poco F6 dipakai pada putaran awal M5.8. Realme C11 ditambahkan
setelah tersedia kembali. [Catatan perangkat](STATUS.md#m58--pencarian-barang-adaptif--6-desember-2026).

Regresi Windows teranyar pada SHA `f3e5f5b` selesai dengan 1.074 PASS,
1 FAIL, dan 6 SKIP. Rincian reproduksi, klasifikasi, dan batas bukti
tercatat dalam [laporan investigasi](M58_FULL_REGRESSION_INVESTIGATION.md).

## M5.8 · Peralihan dari Hutang semua ke Tunai

| ID | Kriteria penerimaan | Status bukti |
| --- | --- | --- |
| M58-KAS-01 | Beralih ke Tunai melepaskan nominal nol dari Hutang semua. Pengaitan member kembali opsional dan penjualan tunai lunas dapat disimpan tanpa member. Pilihan eksplisit dan kewajiban member untuk piutang tetap berlaku. | Dua regresi widget lulus di host dan fixture Poco F6. Draft tersimpan serta pembayaran tunai lunas diperiksa. APK `.skybee` 0.5.8+24 terpasang in-place dan membuka Kasir pada skema 57. |
| M58-KAS-02 | Hutang semua tersedia di menu Metode pembayaran sebagai satu pilihan. | Dua regresi lulus di host dan fixture Poco F6. Penghapusan tombol panel kas dan pemilihan Hutang semua dari menu diperiksa. |

## M5.8 · Pencarian barang adaptif

| ID | Kriteria penerimaan | Status bukti |
| --- | --- | --- |
| M58-01 | Pencocokan bersama, urutan relevansi, batas typo, angka varian, satuan dan kode persis. | Korpus Windows dan SQLCipher Android memeriksa peringkat, filter, QR/barcode persis, variasi angka dan unit. |
| M58-02 | Saran mengambang, fokus dan stabilitas keranjang. Kasir menambah melalui layanan resmi dan mempertahankan Favorit. | Widget ID/EN pada 320 dp dan skala teks 2× lulus di Poco F6, DV8910 dan Realme C11. Uji koalesensi dan scanner sintetis juga lulus. Chrome pada Web 0.5.8+23 menampilkan saran salah ketik dan menambah barang ke keranjang saat saran dipilih. |
| M58-03 | Gudang lokal mengikuti filter dan pengurutan katalog setelah Enter. Gudang LAN menjaga otorisasi, filter dan versi protokol. | SQL lokal, widget dan TLS loopback memeriksa hasil, cursor, DTO publik dan pencabutan akses. Router fisik lulus dengan Poco F6 sebagai host dan DV8910 sebagai klien. Pengujian Wi-Fi Direct M5.8 masih terbuka. |
| M58-04 | Dua penerimaan terpisah atas saran khusus dan satu baris alias melalui jalur yang sah. | Fixture memeriksa penundaan simpan, replay, alias segera terbaca dan penghapusan. Skema 57 tetap. |
| M58-05 | Profil otomatis, kerja pencarian terukur, diagnostik lokal, build dan uji perangkat. | Benchmark Windows pada enam ukuran dan Realme C11 pada empat ukuran sampai 10.000 produk. Peralihan profil lulus dengan tekanan yang disimulasikan. SkyBee 0.5.8+23 terpasang di Poco F6 dan membuka Kasir pada skema 57. Performa rilis pada perangkat dan kelulusan seluruh suite host masih terbuka. [Laporan](M58_SEARCH.md). |

## M5.7 · Tata letak Backup & Google Drive

| ID | Kriteria penerimaan | Status bukti |
| --- | --- | --- |
| M57-BK-UI-01 | Ringkasan lokal dan Drive, kartu tindakan, dan lipatan terpisah. Aksi simetris dengan target sentuh minimal 48 dp, format angka tabular, serta dukungan tema terang, gelap, dan teks besar ID/EN. | Lulus pada host dan fixture Poco F6, DV8910, serta Realme C11. DV8910 dan Realme C11 masing-masing lulus dua kasus ID/EN. |
| M57-BK-UI-02 | Dialog info, mode backup, retensi, pemulihan, penjadwalan Drive, dan proteksi data tetap memakai alur yang berlaku. | Dialog dan alur UI retensi lulus dalam ID/EN pada ketiga perangkat. Penjadwalan Drive fixture, PIN, dan penolakan arsip lulus pada host. Pembersihan arsip terautentikasi dan pemulihan portabel lulus pada Poco F6. APK `.skybee` 0.5.7+22 terpasang in-place di Poco F6 dan membuka Kasir pada skema 57. |

## M5.7 · Pecahan kembalian pada pembayaran uang pas

| ID | Kriteria penerimaan | Status bukti |
| --- | --- | --- |
| M57-KAS-03 | Perubahan nominal dan pembukaan kembali draft dengan rincian lama menerima uang pas tanpa hitungan kembalian. Audit masih mewajibkan pecahan diterima dan menolak kembalian positif tanpa rincian yang tepat. | Lulus pada fixture host dan SQLCipher Poco F6. Perubahan nominal, draft lama, kembalian audit nol dan penolakan kembalian positif tanpa rincian diverifikasi. |


## M5.7 · Checkout saat pergantian hari

| ID | Kriteria penerimaan | Status bukti |
| --- | --- | --- |
| M57-KAS-01 | Draft tunai yang masih menunjuk sesi lama pulih setelah konteks dimuat ulang, tanpa posting ke jurnal lama. | Lulus di host dan fixture Poco F6. Nominal dan kembalian nol dipertahankan, dan jurnal lama tetap utuh. |
| M57-KAS-02 | Kasir dapat membuka sesi audit hari ini dengan pengakuan sesi lama yang tertunda. Aksi pembukaan tersedia dari checkout. | Lulus di host dan fixture Poco F6. Penjualan tercatat pada sesi baru tanpa otorisasi Pemilik. |


## M5.7 · Matriks putaran pertama

| ID | Kriteria penerimaan | Status bukti |
| --- | --- | --- |
| M57-01 | Toko baru satu orang, migrasi draft, toko lama utuh, tur khusus Pemilik dan sekali per pemasangan | Penyiapan, draft dan tur lulus di Poco F6. Toko lama lulus di Poco F6 dan DV8910. |
| M57-02 | Keranjang berubah membersihkan input dan pecahan; refresh identik dan konfigurasi tetap | Nominal, pecahan dan refresh teruji di host dengan fixture Kasir. |
| M57-03 | Aman/Sederhana terenkripsi, penanda mode terautentikasi, kompatibilitas arsip lama, pemulihan lokal/Drive | Kedua mode, legacy, AAD yang diubah dan restore lulus di Poco F6/DV8910. Drive menggunakan HTTP fixture. |
| M57-04 | QR dan input manual menuju validasi yang sama sebelum konfirmasi pemulihan | QR sintetis, input manual dan penolakan kode salah lulus pada fixture arsip native. Optik kamera terbuka. |
| M57-05 | Rentang penuh, dua ketukan, tahan-seret, perpindahan bulan dan Batal/Terapkan | Arsiran lintas minggu/bulan, tahan-seret, swipe dan Batal/Terapkan lulus di host. |
| M57-06 | Penutup sementara saat resume, panel notifikasi tidak mengunci, latar belakang dan kedaluwarsa sesuai kebijakan | Poco F6 menunjukkan beda siklus panel notifikasi dan Home. Kedaluwarsa dan kunci perangkat teruji dengan simulasi. |
| M57-07 | Mata uang hanya-baca bila terkunci, Rp. di area operasional, Zona bahaya langsung menuju layar konfirmasi | Mata uang dan Zona bahaya lulus di Poco F6/DV8910. Prefiks Rp. diterapkan pada tampilan operasional. |


## M5.6 · APK transfer .skybee

| ID | Persyaratan | Bukti/status |
| --- | --- | --- |
| M56-TR01 | APK lokal memuat arsip terenkripsi Poco, dengan pemulihan eksplisit | SHA-256 arsip sumber dan entri APK cocok. APK ARM64, identitas, sertifikat dan alignment terverifikasi. Jalur kode pemulihan, validasi dan konfirmasi memakai layanan backup yang sama. Analyzer dan 13 tes host lulus. Startup dan restore pada HP penerima belum diverifikasi. |

## M5.6 · Matriks Flutter Web

| ID | Persyaratan | Bukti/status |
| --- | --- | --- |
| M56-W01 | Build terpisah, tema dan UI/UX bersama | Build Flutter Web lokal dan layar nyata pada desktop/Poco/Realme. |
| M56-W02 | Penyiapan, PIN, peran, penerimaan, checkout, histori, laporan | Desktop membuktikan transaksi tunai, dua peran, dan stok 10 → 8. Alur transaksi penuh di HP belum diverifikasi. |
| M56-W03 | Persistensi, satu tab penulis, kegagalan yang terlihat | Reopen desktop dan konflik dua tab terverifikasi. Pengujian kuota/eviksi belum dilakukan. |
| M56-W04 | Unduhan CSV, cadangan dan pemulihan browser | CSV diunduh dan isinya cocok. Cadangan terenkripsi, penolakan frasa salah dan pemulihan slot terverifikasi. |
| M56-W05 | Offline dan dukungan fitur native | Penulisan offline saat halaman aktif terverifikasi. Pembukaan ulang offline tidak didukung. Inventaris mencatat kemampuan dan batas setiap jalur. |
| M56-W06 | Perlindungan Android dan serah terima | Build biasa tetap paket operasional. DV8910 dan uji satu sif dijeda. |
| M56-W07 | Snapshot demo terpisah yang dimuat atas tindakan pengguna | GitHub Raw terverifikasi dengan SHA-256. Chrome desktop membuka 12 barang dan 6 penjualan sintetis, menolak berkas yang berubah, dan membuka ulang salinan lokal tanpa unduhan ulang. Ruang biasa tetap terpisah. |

[Inventaris, perangkat, perintah, dan bukti pengujian](M56_WEB.md).

## M5.6 · Draft barang masuk dari Supplier

| ID | Kebutuhan | Bukti/status |
| --- | --- | --- |
| M56-INV-RECEIPT | Ikon tanpa label teks pada supplier aktif membuka draft baru dengan supplier yang dipilih. Supplier hanya-baca saat draft dibuka ulang. | ID dan penanda kunci ditulis dalam transaksi pembuatan. Layanan dan constraint basis data menolak perubahan. Draft umum dan draft lama tetap memakai pilihan supplier biasa. Uji widget, data dan alur native Realme C11 lulus. |

APK `.skybee` sudah dipasang pada Poco F6. Pemeriksaan migrasi 56 → 57 dan
startup Kasir lulus. Hasil pemasangan dicatat di [status proyek](STATUS.md#draft-barang-masuk-dari-supplier--4-desember-2026).

## Input scanner barcode fisik · 4 Desember 2026

| ID | Kebutuhan | Bukti/status |
| --- | --- | --- |
| Pengujian lanjutan R06-004 | Satu kiriman barcode untuk menambah satu unit, termasuk jika akhiran Enter terkirim dua kali. Pengiriman ulang kode yang sama menambah satu unit lagi. | Regresi widget Kasir dan Draft barang masuk lulus. Kasir mempertahankan pencarian nama. Draft memverifikasi jumlah tanpa mengubah stok sebelum konfirmasi. Uji pengguna dengan Cashcow 4208B pada Poco F6 lulus di Kasir dan draft barang masuk. |

## Tambahan M5.5 · Wi-Fi Direct Android

| ID | Kebutuhan | Bukti/status |
| --- | --- | --- |
| LAN-DIRECT-01 | Transport Android opsional. LAN router tetap tersedia. | Manifest optional dan izin sesuai API. Poco API 36 dan Realme API 30 mendeteksi fitur serta membentuk grup awal. |
| LAN-DIRECT-02 | Kasir pemilik grup, jalur terverifikasi, listener dan socket terbatas. | Grup Poco dan alamat Realme terverifikasi. Katalog terautentikasi lulus saat N301 mati dan kedua HP tanpa jaringan default. Transaksi fisik menggunakan rute P2P dengan N301 menyala. |
| LAN-DIRECT-03 | TLS/identitas, izin Gudang, reconnect dan idempotensi penerimaan. | Uji host source-bound TLS, pin salah, retry/hasil setelah commit dan pengalihan transport lulus. Penerimaan fisik sesudah response loss ditemukan lewat satu pembacaan status setelah reconnect, tanpa posting ulang. |
| LAN-DIRECT-04 | Batal/lepas, status lokal, checkout saat link putus. | Uji lifecycle/izin ditolak, pembatalan callback terlambat dan checkout native Poco lulus. Kegagalan pembuatan ulang antarmuka pada Poco pulih setelah restart. Sesi Direct dilepas dan hash perlindungan cocok. |

Rincian dan pemeriksaan tersisa ada di [laporan Wi-Fi Direct](M55_WIFI_DIRECT.md).
APK pengujian mandiri `.skybee` dengan UI/UX M5.6 dan Wi-Fi Direct terpasang
in-place pada Poco F6. Identitas APK, sidik jari data sebelum startup dan
tampilan Kasir terverifikasi.
Kriteria full-shift yang dijeda tetap berlaku sesuai keputusan pengguna.

## M5.6 — Matriks desain ulang SkyBee Kasir

| ID | Persyaratan | Implementasi dan bukti |
| --- | --- | --- |
| M56-KAS | Cari/pindai/filter, Info rak, Favorit, harga/kuantitas/promo, total dan tindakan | Kontrol Pindai dan Filter radius 12 dp, judul Favorit berupa teks, dan daftar belanja berkartu dengan tombol info rak. Regresi Kasir lulus. |
| M56-PAY | Tunai, QRIS, transfer, Campuran, Piutang, pecahan, Member, struk | Footer Simpan, tinjau dana nontunai, piutang eksplisit dan posting lama. |
| M56-INV | Gudang, kondisi stok, daftar dan detail, tambah/ubah barang | Katalog memakai tab dan filter adaptif, kartu barang, dan footer Tambah. Form menampilkan Nama dan Harga Jual, Biaya & Stok, dan kelompok rincian. Regresi form dan Gudang lulus. |
| M56-CFG | Kelola, pengaturan grup, tampilan perangkat, pintasan dan form | Akses Pemilik untuk preferensi toko, tampilan perangkat milik perangkat. Tiga siklus Toko & Identitas, menu mata uang, dan edit form yang belum disimpan lulus pada host dan fixture Poco F6. APK .skybee diperbarui in-place dan membuka Kasir pada skema 57. |
| M56-REP | Ringkasan periode, saldo berjalan, laba per kelompok | Laba tersedia. Modal awal menunggu definisi dan data. |
| M56-SETUP | Penyiapan awal dan pemulihan, footer dengan ruang keyboard | Alur 7 langkah tetap memakai controller dan layanan produksi. |
| M56-A11Y | Layar pendek/sempit, skala Android, kontras dan fokus | Realme memverifikasi kedua tema Kasir serta kontrol Pindai, Filter, dan Lainnya minimal 48 × 48 dp pada 320 dp dan teks 2×. Petunjuk pencarian terpotong saat tidak aktif pada 360 dp. Cakupan TalkBack dan periferal fisik dicatat terpisah. |
| M56-ISO | Identitas, data, dan checkpoint perangkat | Suite awal Poco F6 dan DV8910 masing-masing 7/7. APK biasa lulus pemeriksaan identitas dan alignment. Revisi .skybee diperbarui in-place pada Poco dan membuka Kasir. Realme menyelesaikan 14 skenario unik dalam dua run fixture. APK fixture awal dan baseline yang dilindungi cocok setelah uji. Uji pemasangan Redmi Note 9 Pro terhambat ruang penyimpanan Android; APK ARM64 dan sertifikat cocok, startup menunggu pemasangan. [Bukti M5.6](M56_REDESIGN.md). |
| M56-REP-ANR | Responsivitas saat membuka, berpindah bagian, dan memindai hasil laporan | Pecah dispatch terjemahan, batasi pembangunan UI pada baris yang terlihat, dan hindari pemuatan ulang ringkasan saat berganti jenis riwayat. Diagnosis dan verifikasi dicatat di laporan M5.6. |
| M56-XLSX | XLSX penjualan dan stok/supplier terbaca dan dapat difilter | Ringkasan scope, tab dengan kolom sesuai data, tanggal lokal, angka dan format mata uang, teks literal, kolom filter, serta nama berkas deskriptif. CSV tetap mempertahankan format lama. |
| M56-UI-DEC | Akses Kasir, form, PIN, Piutang, Member, dan riwayat | Favorit Ringkas, kontrol gulir di luar konten, preferensi form dan checkbox pelacakan, empat kotak PIN dengan satu editor aman, serta kartu dan tabel yang relevan. |

Uji manual TalkBack dan D-pad tercatat terpisah. Uji satu sif M5.5 tetap dijeda.

## Dijeda atas instruksi pengguna · 1 Desember 2026 sekitar01:35 WIB

**Tidak ada pengujian aktif. Pengguna memilih jeda sekarang dan menentukan
metode pengujian nanti.** Jangan mulai ulang otomatis dan jangan menganggap
usulan delapan jam tersegmentasi sudah disetujui. Kriteria lama belum diubah;
keputusan kontinu atau tersegmentasi menunggu instruksi pengguna berikutnya.
Target09:31WIB pada histori di bawah sudah tidak berlaku.

Run20261201013000 berakhir paused: client3menit55,538detik,
host3menit56,266detik;15pembacaan,1receipt,1sale,0transporterror. Audit host
stock12/nilaiIDR12000,57receipt total,1reject historis,51sale/51payment;
12+1−1=12 cocok. Integrity/FK/ledger, HPP dan alokasi pembayaran lulus.
Clientlokal stock5, tanpa receipt/sale/payment host. Pending/draft0 pada kedua
role; listener/CPUlease host released, proses kedua fixture stopped/pid absent.
Collect mencocokkan1537entriPoco dan518entriRealme. Monitor42044 exit0;
pause/collect10840 exit0. USB aman dicabut setelah pemeriksaan akhir ini.

Checkpoint/data/pairing/event dipertahankan pada
build/m55-soak-20261129/20261201013000, termasuk terminal-summary.json,
user-pause.log dan user-pause-collect.log. Tidak ada reset/uninstall/downgrade.
Interval ini maupun sesi lama tetap bukti terpisah. Tidak ada klaim delapan
jam kontinu atau penjumlahan host+client. Bila metode tersegmentasi dipilih
nanti, audit durasi aktif yang didukung bukti dan pisahkan versi build.

## Histori sebelum jeda1Desember

## Run aktif · 20261201013000 · 1 Desember 2026

Kedua role sudah running: host mulai01:31:07.233WIB, client01:31:06.640WIB.
Target8jam kontinu sekitar09:31:08WIB hariini, kemudian audit. Tidak ada rebuild,
install atau reset; SHA APK terpasang dan source1014file tetap cocok. Pairing
lama tersambung. Host background/CPUwake aktif, clientforeground, keduaHP dan
laptoppowered. Monitor terminal **42044**, tools/m55_soak_watch.ps1 tiap15detik.
Artefak build/m55-soak-20261129/20261201013000 (nama folderinduk historis).

Baseline hoststock12/nilai12000,56receipt,reject1,sale/payment50; clientlokal5,
noltransaksihost; integrity/ledger/FK cocok. Jika96receipt/48sale tuntas, harapan
stock60/nilai60000,receipt152,sale/payment98,reject1. Verifikasi hasilaktual,
bukan jadwal. Interval sebelumnya tetap terpisah, bukan bagian8jam ini.

Jika pengguna meminta perangkat, jalankan tools/m55_soak.ps1 -Action Pause
-RunId 20261201013000, tunggu kedua roleterminal/pending0/draft0/lease released,
Collect/hash lalu stopfixture dan konfirmasi USBaman. Jangan menjalankan native
lain/install selama ready/running. Belumkelulusan8jam; terusmonitor hingga
terminal atau userpause. Baselinebaru diambil setelah pemakaian pribadi.
Source SHAa8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.

## Histori sebelum run1Desember

## Pengaktifan kembali · 1 Desember 2026

Pengguna menginstruksikan melanjutkan full-shift. Persiapan memakai runId baru
20261201013000, dengan data dan pairing lama dipertahankan. Driver+18 terpasang
pada Poco/Realme telah diperiksa SHA-nya sama dengan APK terverifikasi; source
1014file masih cocok manifest a8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.
Tidak ada rebuild/install/reset. Checkpoint sebelumnya paused/pending0/draft0,
hoststock12,receipt56,reject1,sale/payment50; clientlokal5/noltransaksi.

KeduaHP dan laptoppowered; LAN.105/.103 tetap. Baseline baru sedangdiambil,
clock8jam belumdimulai sampai kedua role running. Profilpowered/backgroundhost
sama, interval lama1:26:47 dan1:47:19 tetap bukti terpisah, tidak dijumlahkan.
Jika pengguna meminta perangkat, pause kedua role, audit pending/lease/hash,
stopfixture, baru konfirmasi USB aman. Statusmulai/target/monitor ditulis saat
bukti aktual tersedia. Histori penundaan di bawah bukan keputusan terbaru.

## Histori sebelum pengaktifan1Desember

## Dijeda pengguna · 30 November 2026 sekitar21:43 WIB

**Full-shift DIJEDA atas permintaan pengguna untuk pemakaian pribadi. Tidak ada
runner aktif; jangan mulai kembali sebelum instruksi pengguna.** Run20261130201500
berakhir paused pada kedua role. Klien1:26:47.527, host1:26:50.066; bukan8jam.
332pembacaan,18receipt,9sale,0transporterror, maxReadGap17190ms. Medianbaca
693440mikrodetik/p95888699/max2132633; checkout9sampel median224019/max353372.

Audit akhir hoststock12/nilaiIDR12000,56receipt total,1reject historis,
50sale/50payment. Persamaan3+18−9=12 cocok; integrity/FK/ledger/snapshotHPP dan
alokasipembayaran lulus. Clientlokalstock5 tanpa receipt/sale/paymenthost.
Kedua role pending/draft0; listener danCPUlease host released. Collect/hash
cocok1537Poco/518Realme; prosesfixture keduaHP force-stop danpid absent.
Monitor58123exit0; userpause87456exit0. USB aman dicabut sesudah pemeriksaanini.

Data, pairing, checkpoint dan semuaevent dipertahankan pada
build/m55-soak-20261129/20261130201500, termasukterminal-summary.json,
user-pause.log danuser-pause-collect.log. Tidak ada reset/uninstall/downgrade.
Migrasi55→56 pada kedua campaign sebelumnya membuktikan seluruh fakta127tabel
lama cocok. Rehearsal45detik dan intervallama1:47:19 tetap bukti terpisah,
tidak dijumlahkan menjadi8jam kontinu. Jika nanti dilanjutkan, gunakanbaseline
baru/runId baru sesuai data aktual; jangan memulai ulang otomatis.

Target04:16WIB dan statusrunning pada histori di bawah sudah tidak aktif.
M5.5 full-shift tetap terbuka; partialrun ini bukan kelulusan sif. Source driver
beku1014file SHAa8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.

## Histori sebelum jeda terbaru

## Run aktif · 20261130201500 · 30 November 2026

Instruksi mulai kembali telah dilaksanakan. Rehearsal20261130201000 lulus:
stock2+2receipt−1sale=3, ledger/FK/integrity cocok, pending/draft0, pause pada
klien saja membuat watcher menghentikan kedua role dan melepas leasehost.
Collect cocok1537hashPoco/518Realme.127tabel pada setiapcampaign bermigrasi55→56
dengan seluruhfakta lama cocok. Driver+18 hanya testharness; tidak ada perubahan
kode produksi/instalasi ordinary/skybee. Analyzer197,5detik bersih, APK3ABI/16KiB
terverifikasi. Source1014file SHAa8c43c8ba8bf06f001f935b8d749782a152648bcc42a85f341a065e7e5be3cf4.

Run penuh baru20261130201500 running: startaktual host20:16:21.657 dan
klien20:16:21.613WIB, target8jam kontinu sekitar04:16:22WIB1Desember, lalu audit.
Hostbackground, CPUlease aktif (dumpOS tidakDISABLED saatmulai), clientforeground,
keduaHPpowered, LAN.105/.103. Baselinehoststock3/value3000,receipt38,reject1,
sale/payment41; clientlocal5/noltransaksi. Jika96receipt/48sale tuntas:
stock51/value51000,receipt134,sale/payment89,reject1. Faktaakhir wajibdiaudit,
jangan menyatakanPASS dari jadwal. Interval lama1:47:19 tidakdijumlahkan.

Monitor **terminal58123** menjalankan tools/m55_soak_watch.ps1 tiap15detik.
Artefak build/m55-soak-20261129/20261130201500. Saat usermeminta perangkat,
jalankan tools/m55_soak.ps1 -Action Pause -RunId 20261130201500, pastikanstatus
kedua paused/terminal, pending/draft0, lease released, Collect/hash cocok,
baru konfirmasi aman. Jangan uninstall/reset/instalAPK lain selama ready/running.
Watcher20957rehearsal sudahexit0. Fullrun belumlulus; tetapmonitorhinggaterminal.

## Histori sebelum run aktif

## Pengaktifan kembali · 30 November 2026

Pengguna menginstruksikan memulai full-shift kembali dan dapat meminta jeda
untuk pemakaian pribadi. Penundaan sebelumnya dicabut untuk persiapan/run ini.
Interval1:47:19 lama tetap bukti terpisah, tidak dijumlahkan menjadi8jam kontinu.
Data/pairing dilanjutkan dari checkpoint bersih: host stok2, receipt36,
sale/payment40, reject1; clientlokal5, pending/draft0.

Driver hanya `.integration` diperbarui in-place ke+18, tanpa downgrade/reset;
preflight seluruh fakta55→56 sebelum transaksi, audit/baseline baru, rehearsal
pause dan runId baru wajib. Persiapan belum berarti clock8jam sudahdimulai.
Poco/Realme powered padaLAN192.168.0.105/.103. Pemantau15detik mengoordinasi
pause kedua role bila satu paused/stale/gagal; fallbackforeground Activityyang
sama setelah8detik bila pausefile belumdiakui. Tidak ada wakelock produksi baru.
Status mulai aktual/target/checkpoint dan audit final dicatat setelah bukti ada.

## Histori sebelum pengaktifan kembali

<!-- FILTER_DISPLAY_ACTIVE_START -->
## Filter, tampilan dan alur · +18/skema56, tahap belum bernomor

| ID | Persyaratan | Implementasi/bukti/batas |
| --- | --- | --- |
| FILTER-01 | Supplier M2M, kategori, ukuran eksak, harga eceran AND teks | Predicate SQL sebelum ranking/pagination; batas/konversi/metadata kosong/dedupe dan expression index diuji. |
| FILTER-02 | Draft Apply/Reset/Cancel, perflow, async/cursor/master stale, scan terpisah | Dialog/provider dan root Kasir ID/EN lulus; scan luar filter sah, cart/filter bertahan saat tampilan/Kelola. |
| FILTER-03 | Kontrak LAN sama dan scope terotorisasi | Parity61hasil melewati50baris host, endpoint master/revocation dan LAN7kasus native per device Poco/Realme/DV lulus. Bukan klaim dua UI filter18 pada dua HP. |
| DISPLAY-01 | Empat tema, zona/jadwal/midnight/resume, font+aksesibilitas | Controller waktu/DST/race/timer lulus; root320px/Besar+sistem2 IDterang/ENgelap dan native persistensi terpisah lulus. |
| DISPLAY-02 | Lokal perangkat; cart/sesi/pairing tidak direset | SharedPreferences di luar DB/backup/LAN; pairing/draft LAN bertahan saat tampilan berubah; namespace native/security diuji. |
| DOCSHOT-01 | Histori izin tangkapan layar debug `.skybee` | Bukti sakelar dan galeri DEMO dipertahankan di laporan tahap ini. Aturan aktif Android mengikuti E-01, termasuk tangkapan layar biasa pada rilis. |
| FLOWS-01 | Satu dokumen lengkap, inventaris source dan checklist | [Alur](ALUR_LENGKAP_APLIKASI_SKYBEE.md),111file/510 surface/0 missing; bukti sumber dan runtime/hardware dibedakan. Screenshot desain lengkap milik pengguna. |
| UPGRADE-18 | .skybee in-place tanpa kehilangan data/reset | Backup/recovery eksternal dan cert lama cocok; native54/55→56 semua oldrow lulus tiga device, preflight/worker guard tersedia; Poco update-r16→18/skema54→56 lulus, seluruh fakta125 tabel lama dan59 hash pra-first launch/45key-prefs-arsip sesudahlaunch cocok. |

Bukti dan batas aktual: [FILTER_DISPLAY_REPORT](FILTER_DISPLAY_REPORT.md).
**LAN-06/full-shift tetap terbuka, ditunda sampai pengguna menginstruksikan mulai.** Interval sore tidak8 jam,
audit terminal lulus; tidak ada soak aktif. M6 belum diaktifkan.
<!-- FILTER_DISPLAY_ACTIVE_END -->

## Histori sebelum handoff filter/tampilan

Keadaan aktif ditentukan blok di atas. Catatan lama dipertahankan untuk audit;
runner, target waktu dan instruksi pemasangan historis bukan status sekarang.

29November20:20WIB: LAN-06/full-shift tetap **terbuka**. Pengguna menunda
run berikut dan meminta checks perangkat lain didahulukan. Run sore dijeda
manual, terminal audit/hash sudah ditutup; tidak ada run aktif. Detail dan
batas: [M55_SOAK](M55_SOAK.md).

## Matriks M5.5 · kandidat 0.5.5+17

| ID | Persyaratan | Implementasi dan batas bukti |
| --- | --- | --- |
| LAN-01 | Satu host, satu Gudang, mode lokal default | Pengaturan Pemilik, workspace Gudang dan Kasir lokal. Pairing QR serta alur Poco host/Kasir–Realme Gudang lulus fisik 29 November; [bukti dan batas](M55_ACCEPTANCE.md). |
| LAN-02 | Draft offline, satu commit dan stok bebas terkini | `LanWarehouse`, `LanHost`, `InventoryService`, invalidasi inventori serta cursor berbasis revisi. Draft fisik tidak menambah stok; checkout menurunkan stok, draft usang ditolak dan hasil tinjau ulang dikonfirmasi sekali menjadi stok 10. |
| LAN-03 | TLS, pairing singkat, role/epoch dan pencabutan | Sertifikat lokal, fingerprint QR dan token perangkat. Cakupan otomatis serta batas perangkat pada [status](STATUS.md). |
| LAN-04 | Retry tahan putus dan restart | Payload/UUID disimpan sebelum kirim, hasil berhasil satu commit dengan penerimaan, retry identik. Penerimaan WAN terputus dan recovery draft fisik lulus. Host terkunci gagal pada APK awal; foreground service lulus tes native dua HP serta tes fisik satu menit tanpa WAN/USB/pengisian. Pengamatan satu sif belum diuji. |
| LAN-05 | Restore, histori dan batas generasi | Skema 55 aditif, `active_installation` berubah saat restore, jurnal Pemilik untuk rekonsiliasi. |
| LAN-06 | Penggunaan satu sif serta ukuran latensi | Sampel sintetis/hasil fisik singkat pada [acceptance](M55_ACCEPTANCE.md). Run pagi dijeda pengguna sesudah sekitar 25 menit dengan audit/pause aman. Run baru `20261129150000` mulai sekitar 15:00:42 WIB dengan baseline baru, target delapan jam hingga 23:00:42 WIB. [Bukti](M55_SOAK.md). Satu sif/deep doze belum dinyatakan lulus. |

<!-- M54_FOUNDATION_START -->
7 November 2026 WIB — M5.4 masih aktif, source0.5.4+14/schema38.
Fondasi lockout/gate/PIN, recovery24kata kompatibel, form/rak/harga dan
penolakan arsip tersedia. Host85kasusunik lulus melalui runs/retest, bukan satu
run85PASS. Nativefondasi Poco20PASS3FAILharness lalu PIN4PASS; DV23/23PASS08:22.
Semua wrapper selesai/controlOff/exit aktual tercatat; semua oldprotectedhash
tetap sama, awakeDV exact restored. Revisi3 hanya mengubah harnessPIN; manifest
888file05c3648f05069ee24eb91b4663a06ce2c47964b2429c39bf0ad59e11b3100634
terverifikasi sebelum source dibuka kembali. Cleanup1jobfixtureDV PASS scoped
APIWorkManager; bukan resetdata. Lihat [laporan](M54_FOUNDATION_REPORT.md).
Kebijakan/sesi kas tahap2 diimplementasikan; regresi48/48PASS01:26,
UIbaruID/EN2PASS00:31, analyzer104s bersih, l10n1552/947/245 dan PIN106match.
NativekasPoco7/7PASS04:04, oldhashsama/controlOff/exit0. DV7/7PASS04:51,
oldhashsama/awakeexact/controlOff/exit0 pada source889file manifest4
2ae2e9e160de4083aec52bddca88737587160be85b78f33546b3605d24084ca0.
Audit kas source4 ditutup. [Laporan kas](M54_CASH_POLICY_REPORT.md).
Routing input memverifikasi field dan route aktif sebelum mutasi. Setup dan
rotasi PIN mempertahankan input mentah. Sebanyak 81 kasus host lulus melalui
run dan retest. Analyzer bersih, formatter 84 file tanpa perubahan, lokalisasi
1553/948/245 dan hash PIN 106 cocok. Poco mencakup 21 kasus melalui 19 kasus
awal dan dua retest. DV mengulang seluruh 21 kasus dan lulus dalam 2:48 pada
manifest 6. Audit hash dan pemulihan awake ditutup pada kedua perangkat.
Putus ADB pada run DV sebelumnya dicatat beserta audit pemulihan. Pengujian
scanner fisik tetap terbuka. [Laporan input](M54_INPUT_ROUTING_REPORT.md).
Arsip produk, navigasi master, kontrol bahasa promo dan validasi biaya
referensi lulus dalam regresi host 75/75. Analyzer bersih. Adapter fokus
kamera belakang dan fallback telah dikompilasi untuk fixture. Arsip native,
fokus optik, dan HID fisik dijadwalkan pada acceptance tahap 6.
[Laporan operasional](M54_OPERATIONAL_REPORT.md).
Checkpoint 0.5.4+14/skema 44 menambah checkout split dengan konfirmasi
nominal manual, potongan tunai opsional, editor pecahan, dan lookup tanggal
retur. Sebanyak 73 kasus host lulus melalui regresi dan tes ulang. APK debug
biasa lulus verifikasi paket, tiga ABI, dan alignment 16 KiB tanpa instalasi.
Penerimaan tahap 4 lulus 37 kasus host, termasuk scan beruntun 15/12,
Sunco baru 20, koreksi dan retry. Skema 45 menambah capability pembayaran awal
gudang yang terikat pada konfirmasi penerimaan. Regresi dan tes ulang meliputi
43 kasus host. Skema 46 menambah relasi banyak supplier dengan migrasi aditif
dan nilai stok tunggal, diuji dalam 23 kasus host. Skema 47 mereservasi
batch berbasis nota dan membatasi checkout pada stok bebas. Skema 48
menambah karantina lintas supplier dan penyerahan parsial dengan 28 kasus
host lulus. Skema 49 menyimpan halaman foto nota di SQLCipher dan
memvalidasi lampiran pada fixture backup host. Skema 50 menambah histori
pembelian berindeks dan tren biaya per pcs. Regresi opname manual dan scan
lulus di host. Skema 51 menambah sort Gudang dan Favorit Kasir dengan
cache 30 hari yang memperhitungkan retur. Skema 52 menambah histori member
dan filter/sort piutang efektif. Skema 53 menambah penghapusan arsip
berbatas halaman dengan PIN pemilik, pratinjau, dan validasi ulang
dependensi. Skema 54 menyatukan kredit penyerahan tanpa nota dengan ledger
supplier setelah persetujuan pemilik. Tahap 4 lulus host. Tahap 5 mencakup
lembar pemulihan PDF dan QR, tren laba kotor, label Code 128 dan penanganan
hasil pemilihan akun Drive. Poco lulus 22 kasus acceptance dan 13 kasus
keluaran sebelumnya. DV8910 lulus 35 kasus unik dari dua interval,
termasuk empat kasus yang lulus setelah perbaikan bind `null`. Hash
berkas terlindungi cocok. Pengaturan DV dipulihkan dan dibaca kembali.
Versi 0.5.4+14, skema 54, lulus analyzer serta pemeriksaan APK biasa
debug dan release. Cetak, kamera, HID dan Drive nyata masih terbuka.
Realme C11 (ARM32/API 30) lulus 83 pemeriksaan fungsional dan satu
benchmark dengan fixture SQLCipher. Bukti mencakup restore lintas kunci,
retur dan kredit supplier, gate/PIN, routing input, layar sempit ID/EN,
laporan dan ekspor. Hash berkas terlindungi cocok. `.skybee` 0.5.4+14
lulus dua cold start ke Kasir dengan paket, penanda seed dan ringkasan
bisnis terverifikasi. APK Uji Teman dan pemeriksaan fisik tetap terbuka.
Backup manual Drive 0.5.4+15 lulus regresi snapshot SQLCipher dan verifikasi
upload simulasi di Poco. Pemeriksaan izin pengelola memakai koneksi snapshot
yang sudah dikunci dan diulangi sebelum upload. Kebijakan Drive dipertahankan
saat pembaruan `.skybee`. Bukti upload ulang pada akun nyata masih terbuka.
Versi 0.5.4+16 menampilkan penolakan arsip di dekat tombol ketika ada stok
terlacak. Gudang menerima token angka dan Kasir mempertahankan sugesti jika
Search tidak menemukan kode persis. Lima kasus terarah lulus pada setiap
perangkat DV8910 dan Poco F6 dengan fixture terisolasi.
M5.5 khusus multi-device.
[Checkpoint](M54_CHECKPOINT.md), [matriks](M54_ACCEPTANCE.md).
<!-- M54_FOUNDATION_END -->


## M5.4 aktif — 6 November 2026

Instruksi terbaru pengguna mengaktifkan implementasi/pengujian/perbaikan/handoff
M5.4 sesuai [kontrak lengkap](decisions/M54_REQUEST.md). Urutan dan temuan aktual:
[M54_CHECKPOINT](M54_CHECKPOINT.md); matriks35catatan/bukti/batas:
[M54_ACCEPTANCE](M54_ACCEPTANCE.md). Baseline0.5.3+13/schema37/c94a2a2.
Jangan mengulang reset/seed M5.3: data/config/PIN `.skybee` saat ini dipertahankan.
QRIS hanya gambar statis+konfirmasi manual kasir di luar aplikasi. M5.5 khusus
multi-device dan belum dikerjakan; redesign menyeluruh ditunda ke arahan lain.
Bagian historis yang menyebut M5.5 visual tidak berlaku sebagai roadmap aktif.
Seluruh acceptance/handoff M5.4 belum selesai; jangan memakai bukti M5.3 sebagai
hasil M5.4. Arahan pengguna 8 November memindahkan pengujian M5.3 dan M5.4
pada Realme C11 ke sebelum handoff. Beri kabar dan jeda sebelum memasang
paket eksplorasi atau membuat APK eksternal. Gunakan fixture terisolasi
dengan serial Realme yang dikonfirmasi untuk pengujian perangkat.


<!-- M53_ACTIVE_H_START -->
1 November 2026 23:06 WIB — M5.3 A–H SELESAI danhandoff aktual PASS.
Source/APK0.5.3+13/schema37; softwarepushd06f7e1 (G3push5166318). Poco .skybee
updateinplace12→13/certcocok;7oldhashsama sebelumlaunch. Portable safetyencrypted
nativeauth+businessvalidated, archive+RECOVERY eksternalreadbackverifiedSEBELUM
resetterotorisasi. Arsipperlindungan1.541.594bytes tetapSHAcocok sesudahreset.
Paketordinary2entry/integration1336entry hashsemuasama/tidakdiupdate/reset.
5perubahanold.skybee sesuaireset(DB/journal/key/activebackupcode/appbiometric),
0unexpected;historicalseed/upgrademarkers preserved. HactualcontrolOff.
Genuinewizardstep1/7IDEN fieldskosong/two startups+witness/visualreview; ditinggal
siapdipakai. Businessaktif0produk/0sale sengajauntukwizardasli;100produk/50sale,
4supplier/8registeredcustomer aktifATOMIC padaFinishpilihanuser (beberapa menit).
Jangan ulangreset/seed. Hanyauser yang memilihPINbaru; tidakadaPINdefault.
Backup C:/Users/ACER/Documents/SkyBee-Backups/M53-H-20261101-225304/ (recovery
privat, jangancommit/publikasikan). APK build/m53-release-candidate/skybee-kasir-
0.5.3-debug.apk SHA2025aa13491c30c75a01e9cb94e1a41cbc8c67dc227b035eb04fa402039e3a89.
NativeHreview737Poco5PASS08:42/1338oldhash, DV5PASS10:32/1233oldhash/controlOff/
exit0/awakeexact. Host54PASS01:33/tool5/analyze119,5/format14/0/l10n1532/939/245/
PIN106unchanged. Ordinarydebug/release+skybeedebug3ABI/16KiB/signature/licensePASS.
InitialH2PASS3FAIL/PINdummy/fixtureversion serta stalelegacyexpectation disimpan;
postnativehanya hosttest/tooling/runconfig, kodeAPK identikreview737.
[Laporan](M53_EXPLORATION_HANDOFF_REPORT.md), [panduan](M53_HANDOFF_GUIDE.md),
[bukti aktual](evidence/m53-20261026/exploration-actual-handoff.json).
M6publikasi/signing di luar scope. Physicalprinter/2Dscanner/biometricenrollment/
Drivecloudbaru/powercut/natural72h90d tetapunverified; bukanseluruhhardwarePASS.
Gemini_/gemini2_ diabaikan/tidakdiubah. Semua runnerdan kontrolotomatis selesai.
<!-- M53_ACTIVE_H_END -->


<!-- M53_ACTIVE_G3_START -->
1 November 2026 — G3 DITUTUP, schema37/source732. H berikutnya. G2B sudah push e0a5eb7.
Host final61PASS00:56 dengan timeout2m; awal60PASS1timeout30s01:08 disimpan,
bukan assertion bisnis. Analyzer final113,9s bersih, l10n1532/939/245,
PIN106 unchanged. Native Poco3PASS06:01/1310hash lama sama/controlOff/exit0;
DV3PASS08:08/1212hash lama sama/awakeexact/controlOff/exit0 pada source sama.
Kedua wrapper selesai; source boleh diedit untuk H.
Snapshot retry Drive terikat creation receipt/path/SHA asli + native archive,
SQLCipher/invariant validation dan grant/DB/account semula. Sumber invalid tidak
diambil ulang diam-diam. Restore sanitize cache job, pertahankan delivery tombstone.
Fixture A–F mereproduksi bug validator penerimaan menolak retur sah karena null
receipt_id; fix hanya menerima relasi retur/reversal yang punya witness, orphan
adjustment tetap ditolak. Full portable partial +warehouse/task3 dan native pack
actual schema14→private migration melindungi fakta/credential legacy.
[Laporan G3](M53_PORTABLE_BACKUP_REPORT.md). Commit/push G3 kemudian lanjut
lalu H regresi/build/handoff. Draft H100/50 writer privat3PASS00:40 untuk off/
partial/all; itu belum implementasi atomic wizard/backup/admin atau reset nyata.
Tidak ada update/reset/reseed ordinary/.skybee. H hanya setelah backup terenkripsi
serta recovery lama eksternal terverifikasi. Wizard guard/PIN/currency/tracking
pilihan pengguna dipertahankan. Prefix gemini_/gemini2_ diabaikan. Checkpoint bukan stop.
<!-- M53_ACTIVE_G3_END -->


<!-- M53_ACTIVE_G2B_START -->
1 November2026 — G2B runtime ResetToko DITUTUP, schema37/review source725.
Historical host127PASS01:56 + delta3files focused5PASS/analyze82,9s bersih/format3/0,
l10n1531/939/245/PIN106match, JavaJUnit4PASS43ms unchanged.
Review native36 PocoPASS07:49/1199hash lama sama, DV PASS10:27/
1100hash lama sama/awakeexact; controlOff/trueexit0 keduanya, source sama.
AwalPoco29PASS7FAIL09:30/1066hashsama/controlOff/trueexit1 disimpan: Android public
alias ditolak dibandingcanonicalroot. Fix native private preflight sebelumcleanup
+resolveddirectory konsisten, nofollow/allowlist tetap; review36 kedua perangkat
lulus termasuk actualUIIDEN finalcancel/locked dirtyBack/freshPIN/genuinewizard.
[Laporan G2B](M53_STORE_RESET_REPORT.md). G2A sudahpush50b0b3d. Commit/pushG2B,
kemudian G3 full portable A–F/Drive resumed snapshot validation +localcache sanitize,
lalu H handoff100/50. Checkpoint bukanstop. Native sudahtidakaktif;sourcebolehdiedit.
Private auditG3: g3-resume-validation-audit.md, g3-restore-local-cache-audit.md.
H: h-shadow-before-finish-addendum.md +h-launcher-audit-20261101.md, belumimplementasi.
Tidakada ordinary/.skybee update/reset/reseed. Hbaru sesudahseluruhM5.3 +backup/
externalrecovery verified. Currency/tracking/PIN pilihanuser dipertahankan dan
wizardguard tetap. Gemini_/gemini2_ diabaikan. Tidakada pertanyaan tertunda.
<!-- M53_ACTIVE_G2B_END -->


<!-- M53_ACTIVE_G2_START -->
1 November 2026 — G2A fondasi rotasi kunci DITUTUP, schema37/source715.
Host76PASS01:16/analyze108,5s bersih/format620/0/l10n1512/926/245/PIN106match.
Native67 PocoPASS08:56/989hashlama sama dan DVPASS12:03/
1023hashlama sama/awake exact; controlOff/trueexit0 keduanya. Semua pada source sama.
Percobaan DV awal ditolak guard sebelum build/install (define salah), hash sama/
awake exact; bukti asli disimpan. [Laporan G2A](M53_KEY_ROTATION_REPORT.md).
G1 sudah dipush edf315e. Commit/push G2A lalu lanjut G2B ResetToko runtime/UI,
G3 portable seluruh fakta dan H handoff. Source tidak frozen lagi setelah kedua
wrapper selesai. Draft G2B terpisah build/m53/g2-draft; script apply_g2b.py sudah
validasi27file tanpa mutasi. Draft barrier Java4PASS43ms, belum bukti SAF nyata.
G2A menolak bootstrap reset committed tanpa cleanup handler; G2B wajib mengisi
handler idempotent, owner fresh/final warning, backup/printer/report/SQL ordering,
worker guard, config revoke dan inspeksi serialized. Belum ada ResetToko UI runtime.
Tidak ada update/reset/reseed .skybee/ordinary;100/50 hanya H setelah backup dan
recovery lama verified. Gemini_/gemini2_ diabaikan. Checkpoint bukan stop.
<!-- M53_ACTIVE_G2_END -->


<!-- M53_ACTIVE_G1_START -->
1 November 2026 — G1 retensi DITUTUP, schema37/source709 REVIEW. Host42PASS56s,
analyzer13,8s + review85,7s bersih, formatter613/0/l10n1512/926/245/PIN106match.
Native review22 pada source sama: PocoPASS03:52/946hashlama sama,
DVPASS06:07/980hashlama sama/awake exact; controlOff/trueexit0.
AwalPoco21PASS1legacyPhoneFixtureFAIL2:36/910hashsama tetap disimpan. Hanya satu
fixture native phone berubah; produksi/host identik. [Laporan G1](M53_BACKUP_RETENTION_REPORT.md).
Checkpoint commit/push G1 lalu aktif G2A keyjournal/native secrets, G2B ResetToko/UI,
G3 portable seluruh fakta, H handoff. Jangan berhenti di checkpoint.
G2 draft build/m53/g2-draft (23purehostPASS/fakecipher) belum produksi; baca NEXT.md
termasuk wrapped immutable witness, fsync parent secret dan fresh-onboarding worker
guard. Native G1 tidak aktif lagi; source boleh diedit untuk tahap G2 setelah commit.
Tidak ada update/reset/reseed `.skybee`/ordinary;100/50 hanya H setelah backup/
recovery lama verified. Prefix gemini_/gemini2_ diabaikan, tidak diubah/dihapus.
F3 sudah dipush03eb331. Tidak ada pertanyaan tertunda. M5.4/M5.5/M6 di luar scope.
<!-- M53_ACTIVE_G1_END -->

1 November — F3 schema37 DITUTUP: coherent host19PASS01:38/
analyze63.8s bersih/format300/0/l10n1482/905/245/PIN106match.
Final native17 source696 sama: PocoPASS07:10/891hashlama sama,
DV PASS09:42/961hashlama sama/awakeexact, semua controlOff/trueexit0.
Source terakhir mencakup cursor(kind,id)103event/tie source100/UI20/CSV, picker
Semua/arsip/hidden scope dan parent PIN refresh guard lewatmenu nyata. Tidak
mengandalkan full16/UI2 historis untukklaim final. [Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md).
Normalcommit/push checkpoint F3 lalu G1retensi, G2reset/keyjournal, G3portable
restore, Hhandoff. Checkpoint bukan stop. .skybee/ordinary belum update/reset/
reseed;100/50 hanya H setelah backup dan recovery lama verified. G audit privat
m53-g-concrete-audit-20261030.md, g-retention-contract-candidate.md,
g-reset-key-recovery-details.md dan g-addendum-exact-leases-and-inspection.md.
Tidak ada pertanyaan tertunda. M5.4/M5.5/M6 tetap di luar tahap aktif.

30 Oktober — F3 FINAL cursor source696 frozen. Poco FINAL17PASS7:10/891hashlama sama/controlOff/trueexit0 sudahdikurasi.
Host19PASS1:38/analyze63,8s
bersih/format300/0/l10n1482/905/245/PIN106match. Kasus ledger valid cross-table
UUID reuse103 events lulus: original52000/reversal51000/net1000/sisa9000,
seluruh UI20/source100/CSV. Repro lama103→102 disimpan (0PASS1FAIL5s).
FULL17 DV aktif di `build/m53-operational-cursor-dv-20261030-20261030-032503` (session30419),
BackgroundPaused=true. Tunggu trueexit/finally/hash/controlOff sebelum source
edit; FULL17 perangkat lain berikutnya (DVawake exact wajib). Native17 baru
mencakup domain12/actual-menu IDEN UI2/sharedexport3. Native16 lama dan finalUI2
Poco1:29/889hashsama adalah interval historis, bukan proof reader cursor baru.
Manifest/checks cursor696 sudah disimpan. Setelah kedua17 ditutup, commit/push
F3 lalu G/H; jangan stop pada checkpoint. .skybee/ordinary belum update/reset/
reseed;100/50 hanya H setelah backup dan recovery lama verified. Tidak ada
pertanyaan tertunda. G audit privat m53-g-concrete-audit-20261030.md,
g-retention-contract-candidate.md dan g-reset-key-recovery-details.md.

30 Oktober — F3 FINAL cursor source696 frozen. Host19PASS1:38/analyze63,8s
bersih/format300/0/l10n1482/905/245/PIN106match. Kasus ledger valid cross-table
UUID reuse103 events lulus: original52000/reversal51000/net1000/sisa9000,
seluruh UI20/source100/CSV. Repro lama103→102 disimpan (0PASS1FAIL5s).
FULL17 Poco aktif di `build/m53-operational-cursor-poco-20261030-20261030-031348` (session68388),
BackgroundPaused=true. Tunggu trueexit/finally/hash/controlOff sebelum source
edit; FULL17 perangkat lain berikutnya (DVawake exact wajib). Native17 baru
mencakup domain12/actual-menu IDEN UI2/sharedexport3. Native16 lama dan finalUI2
Poco1:29/889hashsama adalah interval historis, bukan proof reader cursor baru.
Manifest/checks cursor696 sudah disimpan. Setelah kedua17 ditutup, commit/push
F3 lalu G/H; jangan stop pada checkpoint. .skybee/ordinary belum update/reset/
reseed;100/50 hanya H setelah backup dan recovery lama verified. Tidak ada
pertanyaan tertunda. G audit privat m53-g-concrete-audit-20261030.md,
g-retention-contract-candidate.md dan g-reset-key-recovery-details.md.

30 Oktober — F3 cursor review WIP, belum handoff. Final UI2 Poco retry
PASS1:29/889 hash lama sama/controlOff/trueexit0 (expectSync fixtureonly;
failure awal0PASS2FAIL1:11/887hashsama tetap tersimpan). Full16 historis Poco
5:25/869hashsama dan DV7:09/927hashsama/awakeexact tetap sah untuk source lama.
Review menemukan bug uang: UUID boleh sama di tabel pembayaran/reversal,
kursor lama kehilangan1 kejadian di batas source100. Repro ledger valid/FKcheck
lulus tetapi count103→102 (host0PASS1FAIL5s). Cursor kini(kind,id), pisahkan raw
group-seek dari aggregate; refund memakai pola sama. Fixedcase1PASS5s membuktikan
103 events/pembayaran52000/reversal51000/net1000/sisa9000, semua UI20 dan CSV.
Full host19 sedang berjalan (session77117, build/m53/f3-cursor-host-final.log);
formatter300/0. Belum ada native aktif/source belum frozen. Setelah host/analyze/
audit tutup, capture manifest cursor696, jalankan FULL17 Poco+DV; ini mencakup
finalUI2 sehingga focusedDV2 lama tidak perlu. Jangan klaim full16 lama menguji
cursor baru. Setelah17 kedua perangkat trueexit/hash/controlOff/DVawakeexact,
tutup F3 commit/push lalu G/H. .skybee/ordinary belum update/reset/reseed;
100/50 hanya H setelah backup+recovery lama verified. Tidak ada pertanyaan
tertunda. G desain privat g-retention-contract-candidate.md dan
g-reset-key-recovery-details.md; baca juga m53-g-concrete-audit-20261030.md.

30 Oktober — F3 final UI source696 frozen (11 file delta presentation/l10n/
fixture; SQL/domain/math identik full16). Actual ReportsScreen entry, filter
Semua/choose/clear, utang supplier arsip2000/noDue dan kunci/unlock IDEN320/text2
host2PASS22s; analyze10,3s bersih/format300/1/l10n1482/905/245/PIN106match.
Full16 sebelumnya PocoPASS5:25/869hashsama dan DVPASS7:09/927hashsama/awakeexact,
semua controlOff/trueexit0; interval awal15PASS1mockFAIL tetap tersimpan.
Focused nativeUI2 Poco aktif di `build/m53-operational-filter-poco-20261030-20261030-023430`
(session43863), BackgroundPaused=true. Tunggu trueexit/hash/finally sebelum
source edit; UI2 DV berikutnya dengan baseline baru/awakeexact. Host repro
parentPIN0PASS1FAIL11s diperbaiki dengan skip parentrefresh locked/Gudang;
test kini lewatmenu sebenarnya, tidak bypass ReportsScreen. Manifest/checks
filter696 sudah disimpan. Sesudah UI2 keduanya, tutup F3 commit/push lalu G/H.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). Data ordinary/.skybee belum
update/reset/reseed;100/50 hanya H sesudah backup+recovery lama verified.
Audit G privat m53-g-concrete-audit-20261030.md, g-retention-contract-candidate.md
dan g-reset-key-recovery-details.md. Tidak ada pertanyaan tertunda.

30 Oktober — F3 full16 review selesai: Poco PASS5:25/869hashsama dan
DV PASS7:09/927hashsama/awakeexact, semua controlOff/trueexit0, source695review.
Review UI terakhir WIP: filter kosong eksplisit Semua, picker readonly20/40
termasuk arsip, filter tersembunyi tidak masuk scope ekspor. Uji lewat menu
ReportsScreen nyata mereproduksi parent refresh menggagalkan PIN unlock
(host0PASS1FAIL11s); provider induk kini skip refresh locked/Gudang. Host UI
setelah perbaikan2PASS22s; fixture diperluas dengan utang riil supplier arsip2000
tanpa due date, final berjalan di build/m53/f3-filter-ui-archived-final.log
(session8086). Analyzer final session baru akan dicatat setelah trueexit. Belum
ada native aktif/source belum dibekukan lagi; selesaikan host/analyze/format/
audit, capture manifest filter696/delta, focused UI2 Poco+DV melalui wrapper,
tutup F3 commit/push lalu G/H. Source SQL/domain/math tetap identik denganfull16.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). .skybee/ordinary belum update/
reset/reseed;100/50 hanya H setelah backup+recovery lama verified. Audit G privat
m53-g-concrete-audit-20261030.md, g-retention-contract-candidate.md dan
g-reset-key-recovery-details.md sudah tersimpan. Tidak ada pertanyaan tertunda.

30 Oktober02:05 — F3 full16 Poco review PASS5:25/869 hash lama sama/
controlOff/trueexit0, sudah dikurasi. Review source695 (hanya1 fixture ekspor
berubah dari host18PASS1:35); host review4PASS23s/analyze155,2s bersih. Native
awal15PASS1mockFAIL5:21/851hashsama tersimpan, bukan dihapus. Full16 DV aktif
di `build/m53-operational-reports-dv-20261030-20261030-020504` (session31855),
BackgroundPaused=true. Source tetap frozen sampai trueexit/hash/finally/awake
exact; jangan edit lib/test/native selama run. Sesudah DV, review UI filter
kosong=SEMUA dan scope ekspor mengabaikan filter yang tersembunyi (catatan privat
build/m53/f3-filter-scope-review-after-native.md), lalu host/focused UI2 kedua
perangkat dengan manifest delta, tutup F3 commit/push, lanjut G/H.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). .skybee/ordinary belum update/
reset/reseed;100/50 hanya H sesudah backup+recovery lama verified. G audit sudah
tersimpan di build/m53/m53-g-concrete-audit-20261030.md, g-retention-contract-
candidate.md dan g-reset-key-recovery-details.md. Tidak ada pertanyaan tertunda.

30 Oktober01:56 — F3 review source695 frozen. Host final18PASS1:35/analyze7s
bersih/format299/0/l10n1480/905/245/PIN106match. Native Poco pertama15PASS1FAIL
5:21: hanya fixture mock tujuan ekspor menolak panggilan native saat unlock;
851 hash lama sama/controlOff/trueexit1. Perbaikan hanya1 file fixture, tidak ada
perubahan produksi. Host review ekspor4PASS23s; analyzer review bersih155,2s/trueexit0. Manifest dan checks review695
sudah dikurasi; hanya1 fixture berubah.
Full16 Poco review aktif melalui wrapper di
`build/m53-operational-reports-poco-review-20261030-20261030-015602`
(session15359), BackgroundPaused=true. Native total16 (domain11/UI2/ekspor3),
bukan17: uji presisi XLSX keempat ada di entry host saja. Tunggu trueexit/finally/
hash/controlOff sebelum source edit; DV full16 berikutnya dengan baseline baru.
[Laporan F3](M53_OPERATIONAL_REPORTS_REPORT.md). Setelah F3 tutup commit/push,
lanjut G/H. .skybee/ordinary belum update/reset/reseed;100/50 hanya H sesudah
backup dan recovery lama verified. Audit G privat m53-g-concrete-audit-20261030.md.

30 Oktober — checkpoint F2 `b0cfc60` sudah dipush. F3 laporan/ekspor WIP,
schema37 menambah lima indeks saja setelah planner36 menunjukkan sort ulang;
query seek37 tanpa temp sort dan migrasi seluruh hash tabel lama tetap sama.
Host domain11 + regresi ekspor4 lulus15/15 dalam1:06; UI ID/EN320/text2 sempat
lulus2/2 sebelum penambahan route lifecycle/camelCase ARB, final sedang diperiksa.
Kasus harness lazy header/pumpAndSettle dicatat, bug refresh saat PIN verification
sudah diperbaiki (jangan refresh route terkunci/tersembunyi). Native F3 belum
dijalankan. [Keputusan F3](decisions/M53_OPERATIONAL_REPORTS.md). Lanjut F3 lalu
G/H; checkpoint bukan stop. Data ordinary/.skybee belum update/reset/reseed;
100 produk/50 transaksi hanya H sesudah backup/recovery lama terverifikasi.

30 Oktober — F2 schema36 ditutup: host43PASS77s/final16PASS26s,
analyze42s bersih/l10n1316/892/245/PIN106match. NativePoco41PASS7:54/817hashsama,
DV41PASS11:27/893hashsama/awakeexact; source683 sama, semua kontrolOff/trueexit0.
[Laporan F2](M53_RECEIPT_POLICY_REPORT.md). Commit/push checkpoint F2 lalu F3
laporan/ekspor, G dan H; checkpoint bukan stop. .skybee belum update/reset/reseed;
100produk/50transaksi hanyaH sesudah seluruh M5.3 dan backup/recovery lama verified.
F3 audit tersimpan di build/m53/m53-f3-audit-next.md. F1 dce435c pushed.

29 Oktober22:08 — F2 host43PASS77s/final16PASS26s/analyze42s bersih,
l10n1316/892/245/PIN106match; source683 schema36 frozen. NativePoco41PASS7:54/
817protectedhashsama/controlOff/trueexit0. DV41 aktif melalui wrapper di
`build/m53-receipt-policy-dv-20261029-2208-20261029-220819` (session93466),
BackgroundPaused=true. Tunggu trueexit/finally/hash/awakeexact sebelum editsource.
[Laporan F2](M53_RECEIPT_POLICY_REPORT.md). F1 dce435c pushed. F3 audit privat
build/m53/m53-f3-audit-next.md; G/H tetapwajib. .skybee belum update/reset/reseed.
Checkpoint bukan stop; lanjut sesudahDV keF2commit/push danF3/G/H.

29 Oktober — F1 checkpoint `dce435ccabb0386421167ff15eac59cad43ccfab`
pushed main. F2 struk wajib schema36 WIP: defaultoff ownerCAS, atomic requirement,
O(1)pendinggate, manualpaper confirmation dan single-sale freshowner exception,
append-only witness/validator portable. Hostdomain13PASS56s; UI IDEN320/text2
sedang diperbaiki harness scoping/async zones, belumnative36. Analyzer awal hanya
curlystyleinfos; finalformat/analyze/native masih wajib. [Keputusan F2](decisions/M53_RECEIPT_POLICY.md).
Tidakada nativeaktif; F1 semua kontrolOff/hashlama sama/DVawakeexact. .skybee
belum update/reset/reseed. Lanjut tutupF2/UI/native laluF3/G/H, jangan stop.

29 Oktober21:17 — F1 QR35 ditutup perinterval: host46PASS61s/printer33PASS69s;
Pocoawal42PASS, DVawal41PASS1helperFAIL, diselesaikan UIreview2Poco/DV PASS
(815/891hashsama). Offset3mm→12dots direproduksi/diperbaiki: hostrenderer9PASS,
nativePoco9PASS<1s/817hashsama danDV9PASS2s/893hashsama/awakeexact. Semua kontrol
Off/trueexit0; source672-offset final, bukan klaimfullrun tunggal sourcebaru.
Analyzer62,8s bersih/l10n1296/877/245/PIN106match. [Laporan F1](M53_QR_LABELS_REPORT.md).
Normalcommit/pushcheckpoint F1 kemudian langsung F2 struk wajib, F3 laporan,
G/H; checkpoint bukan stop. Belum kertas/scannerfisik. .skybee belum update/
reset/reseed;100produk/50transaksi hanyaH sesudah semuaM5.3 danbackup/keylama
verified. OrdinaryPoco0.5.1+8/.skybee0.5.2+12 readonly, tetaputuh.

29 Oktober21:06 — F1 UIreview selesai: Poco2PASS1:00/815hashsama;
DV2PASS1:44/891hashsama/awakeexact, semua controlOff/trueexit0. FailurehelperID
awal teratasi. Probegeometri kemudian mereproduksi offset3mm→12dots (harus24);
renderer diperbaiki, host9PASS<1s/analyze62,8s bersih. Source672-offset frozen
(2file layout/fixture dari672-review), native raster9 Poco aktif di
`build/m53-qr-offset-poco-20261029-2106-20261029-210612` (session21766),
DVraster9 berikutnya. Tunggu trueexit/hash/finally sebelum edit. UI/SQL/offset0
tidak berubah. [Laporan](M53_QR_LABELS_REPORT.md). Setelahnative tutup F1commit/
push lalu F2/F3/G/H, checkpoint bukan stop. .skybee belum update/reset/reseed.

29 Oktober20:53 — F1 review nativePocoUI2PASS1:00/815protectedhashsama/
controlOff/trueexit0. Source672-review frozen (hanya2fileUI/fixture dari awal).
DVfocusedUI2 aktif di
`build/m53-qr-ui-review-dv-20261029-2053-20261029-205253` (session94437),
BackgroundPaused=true. Tunggu trueexit/finally/hash/awakeexact sebelum edit.
Host46PASS61s/printer33PASS69s; reviewhost2PASS21s/analyze129,9s/format2/0.
NativeawalPoco42PASS; DV41PASS1helperUIIDFAIL12:17, decoder lulus/hashes852sama.
[Laporan F1](M53_QR_LABELS_REPORT.md). SetelahDVcurate, normalcommit/push F1,
lalu F2/F3/G/H. Tidak ada update/reset/reseed .skybee; checkpoint bukan stop.

29 Oktober20:47 — F1 native awal source672 ditutup: Poco42PASS8:19/776hashsama;
DV41PASS1UI-helperFAIL12:17/852hashsama/controlOff/awakeexact. Decoder kedua
perangkat lulus. Review memperbaiki form childprinterReturn dan helper reveal
gambar sebelumassert; hostUI2PASS21s/analyze129,9s bersih/format2/0.
Source672-review (hanya2fileUI/fixture berbeda) frozen. Focused nativeUI2 Poco
aktif di `build/m53-qr-ui-review-poco-20261029-2049-20261029-204740`
(session97286); DVfocused berikutnya. Tunggu trueexit/finally/hash sebelum edit.
[Laporan](M53_QR_LABELS_REPORT.md). .skybee belum update/reset/reseed.
F2/F3/G/H tetapaktif; checkpoint bukan stop. OrdinaryPoco aktual0.5.1+8,
.skybee0.5.2+12 (readonly); tidak mengupdate/downgrade package lama.

29 Oktober20:24 — F1 Poco42PASS8:19, termasuk decoder ZXing independen;
776protected entries hashsama/controlOff/trueexit0. Source672 tetap frozen.
DV42 aktif melalui wrapper freshbaseline di
`build/m53-qr-labels-dv-20261029-2024-20261029-202430` (session49596),
BackgroundPaused=true. Tunggu native/finally/hash/awakeexact sebelum edit source.
Host46PASS61s/printerlama33PASS69s/analyze12s/l10n1296/PIN106match.
[Laporan](M53_QR_LABELS_REPORT.md), [panduan ID/EN](M53_QR_LABELS_GUIDE.md).
F2/F3/G/H tetapaktif; .skybee belum update/reset/reseed. Draft audit F2 privat
di build/m53/m53-f2-implementation-notes.md. Checkpoint bukan stop.

29 Oktober — F1 host ditutup46PASS61s (QR28 +E3 jadwal13/runtime5),
regresi printerlama33PASS69s, analyzer12s bersih, l10n1296/877/245/PIN106match.
Source672 frozen. Native42 Poco aktif melalui wrapper di
`build/m53-qr-labels-poco-20261029-2014-20261029-201245` (session3279),
BackgroundPaused=true; tunggu trueexit/finally/hash sebelum perubahan source.
DV berikutnya dengan freshbaseline. [Laporan F1](M53_QR_LABELS_REPORT.md).
Belum kertas/scannerfisik; .skybee belum update/reset/reseed. Lanjut F2/F3/G/H.

29 Oktober19:58 — F1 QR label schema35 WIP setelah E3 `6124326` pushed.
Identitas UUID40karakter case-preserved/lookup bersama, renderer modul integer/
quiet4, profil label terpisah dan existing print queue sudah ditulis. Hostlookup5,
search11, renderer8+queue8 PASS19s; regresi cetaklama33PASS69s setelah fixture
member wajib nomor diperbaiki. UI ID/EN320px/text2, analyzer, validator/migrasi
dan native masih diperiksa; belum kertas/scannerfisik. Delta jadwal E3 wajib
dalam nativeF. [Keputusan F1](decisions/M53_QR_LABELS.md). Lanjut F2/F3/G/H,
checkpoint bukan stop. .skybee belum update/reset/reseed;100produk/50transaksi
hanyaH sesudah backup/keylama terverifikasi.

29 Oktober16:14 — E3 native ditutup: Poco44PASS1permissionSKIP13:03/726hashsama;
DV45PASS16:48/802hashsama/awakeexact, semua kontrolOff. Source652-platform bukti
native historis. Review sesudahnya menambah event supplier khusus (edit cart
bukan pemicu) dan ringkasan tanggal kunjungan mendatang; host20 terverifikasi,
analyze72,3s bersih/l10n1260/858/245/PIN106match. Source652-post-review terpisah;
regresi jadwal delta masuk nativeF, jangan klaim native lama menjalankan delta.
Normalcommit/pushcheckpoint lalu F QR/struk/laporan, G/H. .skybee tidak diupdate,
reset atau reseed. [Laporan jadwal](M53_SUPPLIER_SCHEDULES_REPORT.md).

29 Oktober15:40 — analyzer probe8 bersih130,3s/source652-platform MATCH.
Full45DV (.101) kini aktif melalui wrapper, BackgroundPaused=true; shellsession
23164. Pertahankan freeze source sampai trueexit/hash/finally/awakeexact.
Poco44PASS1permissionSKIP/726hashsama/controlOff; produksi identik antarmanifest.
Selanjutnya curate hasilDV, commit/pushE3 lalu langsung F/G/H; tidak ada reset.

29 Oktober15:39 — Poco E3 gabungan exit0:44PASS/1SKIP13:03. Notifikasi paket uji
nonaktif sehingga probe OS-notification SKIP; native WorkManager dan seluruh
skenario bisnis/UI lulus. 726oldprotectedhashsama/controlOff. Source652 awal
historis disimpan. Review kemudian memperbaiki dua literalID pada probe agar
sesuai namespace native1777; source652-platform hanya beda satu fixture,
produksi/runtime identik. Analyzer8 sedang ditutup; selanjutnya full45DV memakai
wrapper/freshbaseline. Mengulang probe notifikasi Poco akan skip lagi, sehingga
tidak diulang tanpa perubahan izin. .skybee tidak update/reset/reseed; F/G/H lanjut
setelah nativeDV/finally/hash. Bukti supplier-e3-poco-initial.json.

29 Oktober15:20 — jadwal/pengingat schema34 host ditutup: regresi51PASS63s,
final15PASS51s(overlap, jadwal9/UI2/runtime4), analyze17s bersih, format556,
l10n1258/856/245/PIN106match. Source652 frozen; native E3 gabungan45 Poco aktif
melalui wrapper/fresh protected hash, DV berikutnya. Belum hasil native/hash/finally.
[Keputusan jadwal](decisions/M53_SUPPLIER_SCHEDULES.md),
[laporan](M53_SUPPLIER_SCHEDULES_REPORT.md). .skybee belum update/reset/reseed.
Setelah native ditutup, lanjut F QR/struk/laporan, G dan H, jangan stop checkpoint.

29 Oktober — lanjut dari kredit33 `30a0afa` pushed. Jadwal supplier schema34 WIP:
projection+riwayat kunjungan, preferensi H-1 tagihan, worker/notifikasi berbagi
runtime, antarmuka ID/EN dan validasi backup sedang diperiksa. Host schedules
awal gagal compile (signature fixture dan conditional map), diperbaiki; retest
aktif, belum hasil lulus/native. Source640 kredit tetap historis, jangan ditimpa.
Setelah host/UI bersih, native gabungan E3 kedua perangkat melalui wrapper/fresh
hash, kemudian F QR/struk/laporan, G dan H. .skybee belum update/reset/reseed.

29 Oktober14:53 — kredit/refund schema33 checkpoint host selesai: regresi37PASS57s,
focused UI2PASS21s(overlap), analyzer105,5s bersih, format544files, l10n1227/833/245,
PIN106match. Source640 host historis; native31–33 belum, jadwal/H-1 E3 berikutnya
lalu native gabungan sebelum F. Producer retur memakai satu timestamp agar aman
pada clock bergerak. Kedua ADB device terdeteksi; .skybee tidak update/reset/reseed.
[Laporan kredit](M53_SUPPLIER_CREDITS_REPORT.md); F QR/struk/laporan, G/H tetapaktif.

29 Oktober — E3 schema33 kredit/refund supplier WIP, melanjutkan checkpoint
retur32 `8882d0a` yang sudah pushed. Host domain kredit9PASS31s dan regresi
finance/return17PASS38s; UI ID/EN awal gagal dan sedang diperbaiki, belum native.
Approval owner, alokasi eksplisit, refund aktual dan reversal append-only sudah
ada bersama validator replay. Advancing-clock test mengungkap timestamp posting
retur32 tidak konsisten; producer kini memakai satu timestamp per operasi dan
uji siklus host lulus. Log kegagalan awal dipertahankan. Bukti host bukan bukti
Android; native gabungan E3 masih wajib sebelum F. Tidak ada update/reset/reseed
.skybee. Lanjut tutup kredit/UI, jadwal H-1, F QR/struk/laporan, G lalu handoff H
100produk/50transaksi setelah backup lama terverifikasi. Checkpoint bukan stop.

29 Oktober — ralat langsung pengguna: setelah seluruh M5.3 selesai, handoff
.skybee kondisi pertama dibuka dengan reset database lama dan seed sintetis
100 produk beragam, beberapa supplier/pelanggan, 50 transaksi. Cadangan lama
harus dibuat/diverifikasi dahulu; reset belum dilakukan. Lihat
[keputusan handoff baru](decisions/M53_FRESH_EXPLORATION_AMENDMENT.md).

29 Oktober — M53-F bagian8 label diubah pengguna menjadi QR code, menggantikan
barcode; syarat quietzone/modul/scaling/protokol/preview dan bukti hardware tetap.
E3 tetap lebih dahulu dan seluruh F/G/H tetap aktif sampai handoff.

29 Oktober01:15 — prasyarat terms supplier30 selesai scope: host21+UI2PASS,
Poco5PASS1UIFAIL awal lalu UI2PASS, DV6PASS;716/724/794oldhashsama/controlOff/
awakeexact. Source598UIhanyabeda1fixture, runtime sama. Invoice/payment/return/
approvedcredit/schedules serta F/G/H tetapbelumselesai.

29 Oktober00:53 — prasyarat E3 terms30 host21PASS48s/analyze bersih; native6
Poco aktif/DV berikut pada source598. Izin tempo bukan saldo utang; invoice/
payment/return/credit/schedule/F/G/H tetap pending implementasi/acceptance.

29 Oktober00:44 — E2 opname29 pushed92dd4b8. E3 izin tempo supplier30 WIP:
defaultoff/owner-only CAS/history/backup, domain4PASS; UI/native belumtutup.
Ini belum tagihan/pembayaran/retur/kredit/jadwal, yang tetap scope aktif M5.3.

29 Oktober00:10 — E opname29 host34PASS46s dan analyzer bersih; draft/baseline/
batch/Undo/recount/immutablefinal/backup serta UI ID/EN sudah diuji di host.
Source588 frozen, native15 Poco aktif/DV berikut; belum native acceptance29.
E3 supplier, laporan F, keselamatan G serta handoff H tetap aktif.

28 Oktober — E opname schema29 WIP: delapan uji domain host PASS setelah
fixture revision diperbaiki; invocation juga memiliki path test salah (FAIL).
Belum acceptance UI/backup/native29. Receipt27–28 sudah pushed `9c6c66a`.
Poco dan DV tersedia; data Paket Eksplorasi Mandiri wajib baseline protected
baru tanpa reset/reseed. E3/F/G/H tetap aktif sampai handoff M5.3.

28Oktober18:40 — Poco tersedia kembali sesuai pengguna; ADBdevice/model cocok.
Penundaan historis di bawah berakhir. Delta berikut memakai baseline protected
baru, tidak mengembalikan data pribadi ke snapshot/seed lama. Receipt27 host23/
regresi45 PASS, native23DV/Poco sedang diselesaikan; [laporan](M53_RECEIPT_DOCUMENT_REPORT.md).

28Oktober14:00 — Poco F6 dipakai pribadi. [Checkpoint terakhir](M53_POCO_CHECKPOINT.md)
menyimpan d5f7210/schema26 dan7PASS/659hash lama cocok. Delta berikut serta
pemasangan H pada Poco DEFERRED sampai perangkat tersedia kembali. Hasil
historis di bawah tidak menyatakan perubahan baru sudah diuji pada Poco.

26 Oktober — klarifikasi pengguna: Back terkunci dengan form berubah tetap
memunculkan peringatan generik. Tetap terkunci atau buang dan kembali ke Kasir;
tidak commit, tidak membuka data tanpa autentikasi, cart/tender tetap.
[Keputusan dan acceptance](decisions/M53_LOCKED_BACK.md).

26 Oktober 2026 — M5.3 aktif dilanjutkan; checkpoint fondasi tervalidasi.
Matriks rinci kontrak pada [checkpoint](M53_CHECKPOINT.md); belum acceptance.

| ID | Kebutuhan aktif M5.3 | Status/bukti checkpoint aktif |
|---|---|---|
| M53-A1 | Preferensi aman, mode toko, jumlah awal eksplisit, preservasi migrasi14 | Policy+closure saldo/source18: host34/native17 DV lintas run dan Poco17 PASS; qty/batch/value/expiry dipertahankan; lihat M53_TRACKING_REPORT |
| M53-A2 | Onboarding lengkap, biaya unknown dan propagasi laporan | Biaya schema17: host/native core10 + followup/migrasi/UI PASS, lihat M53_COST_REPORT. Onboarding19 host13+cost10 PASS, DV13kasus lintas10+UI3 PASS, Poco13 PASS; resumable/atomic/preset/language/legacy checks (M53_ONBOARDING_REPORT) |
| M53-B1 | PIN aplikasi setiap72jam, biometric tidak mereset interval | Host dan native14 per DV/Poco PASS, termasuk restart/rollback clock sintetis; bukan72jam nyata |
| M53-B2 | Role/capability terpisah, Back dan kunci kasir | Role/capability dan Back warning tersedia; native UI3 per DV/Poco PASS; kunci kasir schema20:21kasus+API1 native22 per DV/Poco PASS (M53_CASHIER_LOCK_REPORT), defaultoff tanpa grant Kelola |
| M53-C | Pencarian/popularitas, uang cepat, member/piutang | Tender21 host/native17 per perangkat PASS. Member22 host20/regresi79/native20 per perangkat PASS. Search23 host51 (17search)/M52focus1/native13 per DV/Poco PASS;680/611hash lama cocok. Lihat M53_TENDER_REPORT, M53_MEMBER_REPORT, M53_SEARCH_REPORT |
| M53-D | Sesi dan pecahan kas, audit, jurnal laci | Source24 host20/native20 per DV/Poco PASS;693/624 hash lama cocok, source516 sama/controlOff. Notes/audit, owner freshPIN/history, atomic payment/refund, unknown opening/closure, backup replay. Lihat M53_CASH_DRAWER_REPORT; supplier E/ekspor F/portable G berikutnya |
| M53-E | Gudang/kamera/opname, retur/tagihan/pembayaran/jadwal supplier | Schema31–34 E3 core: host51PASS/final15PASS(overlap), Poco44PASS1permissionSKIP/726hashsama, DV45PASS/802hashsama/awakeexact/controlOff; source652-platform historis. Post-review scoped reminder event/next visit date host20 + analyze bersih/source652-post-review, delta jadwal11/UI2 nativePoco/DV lulus padaF1; runtime5 tetapbukti host. Bukti supplier-e3-{poco-initial,dv}.json dan supplier-schedules-post-review-checks.json. F/G/H tetap aktif. |
| M53-F | Label/struk wajib dan laporan/ekspor baru | F1 QR35 selesai software perinterval (laporan M53_QR_LABELS_REPORT.md), tanpa klaim scanner/kertas fisik. F2 schema36 selesai host43/final16/native41 tiap perangkat, datahashsama/controlOff (M53_RECEIPT_POLICY_REPORT.md). F3 schema37 selesai FINAL coherent host19PASS01:38/analyze63.8s bersih/l10n1482, native17PocoPASS07:10/891hashsama dan17DVPASS09:42/961hashsama/awakeexact, source696sama/controlOff. Cursor103events/UI20/source100/CSV, archived debt2000/noDue, actual-menu lock/unlock valid. Semua bukti/failure historis pada M53_OPERATIONAL_REPORTS_REPORT.md. G/H tetap wajib. |
| M53-G | Retensi/reset fixture/backup portable semua penambahan | G1/G2A/G2B ditutup; G2B push e0a5eb7. G3 source732 host61PASS00:56 (awal60PASS1timeout30s disimpan), analyzer113,9clean, Poco native3PASS06:01/1310hashlama sama/controlOff/exit0; DV3PASS08:08/1212hashlama sama/awakeexact/controlOff/exit0 source sama. M53_PORTABLE_BACKUP_REPORT.md: full A–F lintas key, schema14 staging migration, resume provenance/auth/grant, retur validator fix/orphan denial, local cache sanitize. H belum dilakukan; data pengguna belum direset. |
| M53-H | Regresi/build/commit/push/update Paket Eksplorasi | SELESAI: source/APK0.5.3+13/schema37/pushd06f7e1; native5Poco/5DV/hashlama sama/controlOff/awakeexact; host54/tool5/analyze/format/l10n/PIN/build3ABI16KiB/signature/license. Actual .skybee inplace→nativeverified portable/external recovery→authorized reset→two startup genuinewizard PASS; otherordinary2/integration1336hashsame. 100/50 active saat realUserFinish, bukan data aktif0/0 sekarang. Laporan/bukti H memuat failure/fix/retest dan hardware/M6 limits. |

Koreksi P25-01 tanggal25Oktober: default6 profil tanpa marker versi harus efektif3 setelah buka ulang. Nilai lama lainnya serta semua pilihan manual tersimpan versi baru tetap; job historis tidak diubah. Kebijakan ini menggantikan frasa bottom lama tetap di histori berikut. Pemeriksaan/handoff+12 selesai; host44/native1 dan profil aktual cold restart PASS.

Tambahan langsung25Oktober: feed atas/bawah0–8manual/−/+, default3; perprinter
ESC/POS Raster/Kolom, TSPL/CPCL kertas kontinu203dpi dan tinggi page bounded.
Snapshot lama tetap, buffer sensitif dihapus saat cancel, transaksi tidak
berubah saat output gagal. Bukti software/hardware dibedakan pada
[laporan](PRINTER_PROTOCOLS_20261025.md); implementasi/pemeriksaan/handoff11 selesai.

| ID | Kebutuhan tambahan25Oktober | Bukti/status |
|---|---|---|
| P25-01 | Feed sebelum header/akhir0–8manual/−/+, default3, perprinter | Host44/native1 PASS; legacy6→3; manual baru tetap; profil aktual cold restart3/3 |
| P25-02 | ESC/POS Raster/Kolom, TSPL/CPCL pilihan eksplisit | Host42/native17 termasuk decoder piksel/page PASS; hardware tambahan UNVERIFIED |
| P25-03 | Memori bounded/page, snapshot lama, wipe/cancel/no retry, fakta bisnis tetap | Queue/recovery/software/native delta PASS; tidak ada fallback otomatis |
| P25-04 | Update Skybee in-place tanpa reset/downgrade/penghilangan fingerprint | v12/schema14 PASS;463hash lama sama sebelum launch, startup/key/prefs/package lain PASS |
| P25-05 | Klaim kompatibilitas mengikuti bukti/kemampuan | ESC/POS Raster Milestone utuh reported; BLE/proprietary/300dpi/die-cut belum didukung; tidak mengklaim semua model screenshot |

Bug25 Oktober2026 — MHT-P29L 80 mm Bluetooth: kalibrasi terpotong/tertunda dan
karakter tak diharapkan dilaporkan pengguna. Verifikasi difokuskan ke framing
raster, pacing dan akhir dokumen pada Poco; hasil fisik berikutnya dikonfirmasi
utuh oleh pengguna.
[Laporan/bukti](PRINTER_80MM_FIX_20261025.md).
Hasil satu sampel fisik dikonfirmasi utuh oleh pengguna. Tambahan: kontrol
manual ruang kosong akhir0–8baris dengan−/+, default profil baru/reset3baris,
nilai tersimpan perprinter tetap. Host form/save/reopen1PASS2s; regresi akhir
26kasus memiliki PASS lintas25PASS/1ekspektasi lamaFAIL lalu1PASS4s. Analyze
bersih101,9s/l10n680keyPASS. Native1form5s/447hash dan handoff10/459hash PASS;
riwayat ini disusul tambahan top/protokol pada11 di atas.

**Validasi lanjutan ditutup 24-10-2026 00:19 WIB.** Realme60skenario memiliki PASS lintas run; AOT ARM32 serta dua endpoint worker PASS. Verifikasi terarah DV1/Poco1 PASS dengan hash lama sama/awake exact. Run DV60yang terlanjur tetap FAILED_ISOLATION satu DB fixture; tidak mengklaim60PASS Poco atau preservation interval DV awal. [Laporan lengkap](REALME_C11_RESUME_20261023.md), [bukti terkurasi](evidence/realme-resume-20261023/validation-results.json).

Koreksi24Oktober2026: verifikasi DV/Poco dibatasi pada perubahan akibat temuan
Realme. DV terlanjur60PASS, audit isolation gagal satu hash DB integration;
Poco belum diuji ulang. Tidak mengklaim endpoint DV bersih atau60PASS Poco.

Tambahan23Oktober: Realme60skenario delta lulus lintas run utama59PASS dan
retest migrasi1PASS; pembanding kini memeriksa seluruh kolom lama dan default
kolom baru. DV8910 dan Poco F6 tersedia untuk verifikasi akhir setelah Realme,
tanpa update/reset/reseed Skybee. Hasil aktual dicatat per perangkat.

Validasi Realme dilanjutkan23 Oktober2026 sampai source M5.2 tanpa manual,
downgrade atau penghilangan fitur. Exact worker tertunda ditemukan succeeded,
257hash lama cocok; reader/cleanup dan delta yang belum diuji sedang berjalan.
[Hasil per perangkat/metode](REALME_C11_RESUME_20261023.md) terpisah dari bukti
Poco/DV; status pending lama tidak otomatis menjadi PASS Realme terbaru.

Penutupan22 Oktober2026: M5.2 A–H, repository dan handoff debug selesai.
Perbaikan704642c dipush; actual helper DV5/Poco5 dan host recovery10/DB-alert15
PASS. Skybee0.5.2+9 terpasang Poco, data/key/seed/biometrik lama terjaga,
dua startup+startup tanpa recovery copy PASS,438file package lain sama/controlOff.
Proof menyebut tepat dua penghitung alert berubah; fakta bisnis lain cocok.
Lihat [laporan/batas](M52_REPORT.md). Checkpoint lama berikut adalah histori.

M5.2 checkpoint22 Oktober2026: A–H tersedia di source0.5.2+9/schema14; acceptance
DV24/Poco25 PASS, ditambah DV publicform2 serta helper upgrade nyata3per device
PASS. Printer/paper, repository dan upgrade Skybee masih berjalan.
Pemetaan22request dan batas bukti ada di [M52_REPORT](M52_REPORT.md). Host26PASS
dan form+metadata18PASS adalah run/subset bertumpang tindih, bukan44kasus unik.
Jangan membaca status DVunauthorized lama sebagai keadaan koneksi sekarang.

M52-D-OUTPUT (tambahan langsung pengguna22 Oktober2026): outputphone→WhatsApp,
outputwebsite→browser melalui tap eksplisit. Input dikecualikan; validasi offline,
nomorE164→wa.me, URLhttp/https; tidak auto-send pesan/auto-open. Implementasi
outputsupplier/customer/receipt/piutang tersedia dan host/native mock PASS;
aplikasi WhatsApp/browser eksternal fisik belum diverifikasi.

## Persyaratan aktif M5.2 — ID stabil

Bukti terbaru: DV acceptance24PASS, ditambah regresi form publik2PASS; host
fullform17PASS75s, output/queue/ekspor26PASS59s, reader CSV/XLSX20row performat
PASS. Poco final25PASS143s; helper upgrade DV3/Poco3 PASS. Run bertumpang tindih.
Handoff aktual sudah PASS dengan metode/batas pada laporan. [Bukti terkurasi](evidence/m52-20261022/validation-results.json). Pemetaan
lengkap modul/perilaku/batas ada di [laporan M5.2](M52_REPORT.md).

| ID | Request | Implementasi/pemeriksaan |
| --- | --- | --- |
| M52-01 | Fokus Cari barang | Route/draft-ready/return Kelola, host/native PASS |
| M52-02 | Tap baris+1, kontrol anak tunggal | Gesture terpisah, host/native PASS |
| M52-03 | Printer kasir tanpa PIN terbatas | Capability khusus, no management grant/logo/recovery; host/native boundary dan installed debug callback smoke PASS |
| M52-04 | Kalibrasi ruang footer | Iware58 Bluetooth6/2/3 submitted masing-masing sekali, paper USER_REPORTED; pengguna memilih3terbaik, opsi Iware3mengisi form; saved profile/defaultumum6tetap |
| M52-05 | Lunas semua hanya mengisi saldo kini | UI saldo berubah/stale confirmation/dirty discard, host/DV PASS |
| M52-06 | Promo quantity hanya retail | Exact half-up/threshold/grosir/snapshot/retry/reversal/export/restore, host/DV PASS |
| M52-07 | Tap luar unfocus, checkbox tetap satu | ManagedTextField/search/toggle/cart, host/DV PASS |
| M52-08 | Warning perubahan dibanding baseline | Revert/save/revocation/public repayment, host/DV PASS |
| M52-09 | Back PIN root kasir, callback terlambat batal | Generation/stack, host/DV PASS |
| M52-10 | Telepon optional/metadata/E164/region | Offline service+UI, host/DV PASS |
| M52-11 | Supplier email/website optional/error aggregate | Migration/form/service/portable, host/DV PASS |
| M52-12 | PIN4kotak/satu input/auto-submit tunggal | Busy/manual fallback/rebuild/wrongPIN, host/DV PASS |
| M52-13 | Kosong→999fiktif+biaya acuan eksplisit | Mode terpisah/physical exclusion/mixed/reversal/transition/restore, host/DV PASS |
| M52-14 | Berat/volume separator eksak | Mappingcurrency/invalidpaste/selection, host/DV PASS |
| M52-15 | Master rak/suggestion/inline add/rename | ID stabil/keyset/inline UI tersedia; service stale-edit/current-ID host/native PASS, tidak seluruh UI fisik diuji |
| M52-16 | Batas jumlah awal6digit+konversi | Formatter+UI+service, host/DV validasi PASS |
| M52-17 | Hard error beli/grosir melebihi eceran | Exactpack/BigInt, host/DV PASS |
| M52-18 | Pesan beli berbeda dari grosir | Domain dan actual purchase UI, host/DV PASS |
| M52-19 | Soft warning ambangcurrency/suppression/reset | Sesudah hardvalid, hanya commit sukses; host/DV PASS |
| M52-20 | Calendar paling awal besok lokal | Built-in Flutter/cancel/revalidate rollover, host/DV PASS |
| M52-21 | Bantuan backup/baterai best effort | Explicit AppInfo intent, tanpa OS bypass; natural21/Doze unverified |
| M52-22 | Lebar58/80mm, dots/margin terpisah | Renderer kedua lebar otomatis PASS; hardware80mm NOT TESTED |
| M52-D-OUTPUT | Outputphone→WhatsApp/website→browser | Tap-only native intent+host/native mock PASS; app eksternal fisik unverified |
| M52-REPO | Audit/selective commit/push biasa |274file dikeluarkan index+1dump baru di-ignore;275localhash sama, scan classified; hygiene f0f8baf/fitur41b3430/perbaikan704642c dipush normal, remote sama |
| M52-HANDOFF | Upgrade `.skybee` tanpa reseed/reset |0.5.2+9 dari704642c terpasang;43tabel fakta bisnis/proof scoped2counter, key/seed/biometrik sama, dua startup+startup tanpa recovery copy PASS; callback debug printer/Kunci/PIN-Back PASS, ADB touch ditolak;438file package lain sama/controlOff |

## Histori checkpoint sebelumnya

Syarat urutan dari pengguna22 Oktober2026: pengujian DV8910 wajib mendahului
commit, push, dan pemasangan update debug Skybee terpisah. DV menunggu perbaikan
otorisasi; host/Poco boleh dilanjutkan, tetapi tidak menggantikan tes DV.

**22 Oktober2026 — M5.2 AKTIF berdasarkan instruksi unggahan pengguna:**
M5.2 kini perbaikan operasional A–H, bukan redesign. M5.3 planned/scope belum
ditetapkan, M5.4 masukan penggunaan nyata, M5.5 desain visual, M6 rilis/legal.
Kontrak lengkap [M52_REQUEST](decisions/M52_REQUEST_20261022.md), checkpoint
[CURRENT_HANDOFF](CURRENT_HANDOFF.md). Data eksplorasi `.skybee` dipertahankan;
input jumlahawal kosong menyimpan999+flag untracked, biaya acuan snapshot, promo
quantity hanya retail. Commit/push biasa origin/main dan update Skybee setelah
pemeriksaan diotorisasi; tidak force-push/reset/reseed. Checkpoint lama tentang
M5.2 menunggu desain dipertahankan sebagai histori.

**21 Oktober2026 — permintaan Skybee demo terpisah:** debug
`com.example.kasir_app.skybee`/label `skybee kasir` terpasang Poco, toko/PIN
sesuai permintaan,100barang (95aktif/5arsip) plus variasi stok/expiry/metadata/
grosir,20sale/2reversal/10customer/14payment/110receipt. Service seed menolak
overwrite; host1PASS7s dan SQLCipher startup integrity/FK/rekonsiliasi PASS,
dua startup dan marker identik. APK3ABI/signature/16KiB/exact installed hash
verified; ordinary regression build tetap package/launcher semula.393hash lama
ordinary/integration cocok, kontrol Off. Pengguna menguji mandiri tanpa perlu
laporan; tidak ada follow-up otomatis. [Bukti dan batas](SKYBEE_DEMO_HANDOFF_20261021.md).
M5.2/M6 tetap tidak dimulai.

**Penutupan21 Oktober2026:** implementasi/pemeriksaan tersedia/handoff
pengembangan M5.1 selesai; [laporan akhir](M51_FINAL_REPORT_20261021.md) dan
[evidence](evidence/m51-20261021/final-results.json) adalah acuan terbaru.
Formatter275/0changed, analyze bersih, host77PASS66s, migrasi8→13terarah1PASS
terpisah, reader129rowPASS, queue native Poco1PASS16s/392hashcocok. Ordinary
debug/release0.5.1+8 verified3ABI/signature/16KiB; debug dipasang in-place dan
dua startup kasir PASS. Snapshot tertutup/key terjaga saat install, tanpa reset.
Audit jeda lama390/391cocok: ordinary DB berubah, pengguna mengonfirmasi sempat
memakai dummy; tidak klaim preservasi byte penuh interval lama. Kontrol Off.
Paper default6/biometrik/SAF OEM/manual PIN/natural worker tetap belum diuji.
Checkpoint pending berikut historis; tabel A–G di bawah telah diperbarui.

**Checkpoint historis20 Oktober2026:** [NEXT_SESSION_M51](NEXT_SESSION_M51.md)
merupakan titik lanjut saat itu. D/E/G implemented/schema13; WAL fisik native
Poco2/DV2PASS dan backup final DV2PASS99s. Kandidat maintenance gagal kini tidak
menggagalkan archive valid (repro1FAIL19s→normal+fault2PASS99s). USB logo/angka
41717byte diterima; manual reported sesuai kecuali footer baru terlihat sesudah
tambahan3LF. Tidak menyimpulkan apakah tertahan/menunggu flush. Default feed baru
6baris (saved3 dipertahankan), perubahan ini **belum regresi akhir/build/handoff**.
Tidak ada klaim M5.1 selesai; ordinary terbaru tetap M5 historis. Audit endpoint
Poco menunggu kabel kembali, Realme dijeda; M5.2 planned/M6 belum dimulai.

## Hasil M5.1 A–G — diperbarui21 Oktober2026

| Persyaratan / milestone | Implementasi | Bukti dan batas |
| --- | --- | --- |
| A — atribut null/desimal, snapshot | ProductAttributes/InventoryService/CheckoutService, schema9 | Host50+UI2PASS; Poco1/DV1 native metadata/backup historis; OEM input belum diuji |
| B — sesi/biometrik/fresh auth | management_policy schema10, Class3 binding lokal/PIN fallback | Host/native Poco/DV tercatat pada laporan A–G; biometrik fisik belum diuji |
| C — recovery opsional nonpersisten | fresh proof/konfirmasi/output mutex, key64hex kompatibel | Host49/focused19, native10per perangkat historis; paper recovery belum diuji; QR/mnemonik opsional ditunda |
| D — tender/numpad/quick per currency | TenderDigits/CashTender/QuickCashService/CheckoutService, schema12 | Host D8, DV D8/Poco D7 sebelum kasus fallback tambahan; backup baru kedua perangkat1PASS. Legacy tender null, exact money/overpay/debt/retry diuji otomatis |
| E — laporan CSV/XLSX | ReportExportService/writer, keyset100/snapshot M4, destination SAF dua fase | Host E4+UIcancel1PASS, E3native Poco/DV; Python/openpyxl129row/64bit/formula/000123 PASS; SAF/OEM nyata belum diuji |
| F — USB | transport explicit/permission/output gate, schema11; default feed6/saved3 | DV raster41717byte/11chunk accepted, logo/barang/nominal sesuai reported; footer terlihat sesudah3LF tambahan, sebab belum pasti. Host77 mencakup queue/default6, native Poco1PASS16s output fake. Paper baru default6/Poco USB/fault fisik belum terverifikasi |
| G — maintenance | candidate setelah backup valid, lease nonblocking/idle/charging, schema13 | WAL native Poco2/DV2PASS; backup final DV2PASS99s termasuk kandidat fault sesudah archive valid. Host77 mencakup G/WAL/schedule. Natural idle/reboot/Doze belum teruji |
| Handoff akhir M5.1 | ordinary0.5.1+8/debug+release | Kedua APK3ABI/16KiB/signature verified; debug in-place Poco, snapshot dan hash DB/key cocok sebelum startup, installed hash sama, dua startup kasir PASS/controlOff. PIN pengelolaan/release runtime belum diuji |
| M5.2 / M5.5 / M6 | M52_REQUEST operasional / UI_REDESIGN_BRIEF visual / rilis terpisah | M5.2 aktif22Oktober; visual M5.5 planned; M6 belum dimulai |

Sumber implementasi, reproduksi/fix dan hasil retest:
[D/E/G](M51_CASH_REPORT_EXPORT_MAINTENANCE.md),
[A–G/handoff](M51_IMPLEMENTATION_REPORT.md). Retest subset bukan kasus unik baru.
Realme dijeda, endpoint worker historis tetap belum terverifikasi. Riwayat hasil
sebelumnya berikut tidak dihapus atau dianggap otomatis lulus pada source baru.

**19 Oktober2026 — cetak aplikasi USB DV PASS:**81/81byte sekali kirim melalui
adapter produksi dalam package integration, native1PASS4s. Pengguna menjawab “ya”
untuk lima baris cetakan baru yang jelas/utuh/tidak terpotong: **PASS manual
reported**, terpisah dari byte accepted dan handoff native root sebelumnya.
Izin Android normal, tanpa root; semua hash lama sama, awake pulih/readback exact,
kontrol Off. Kabel boleh dipindah; selanjutnya Poco/M5.1 dari checklist A–C/F di
source, D/E/G pending. Realme tetap pribadi/dijeda, worker nonce lama belum
diaudit endpoint. M5.2 menunggu desain/M6 belum dimulai.
[Laporan dan bukti](M51_DV_USB_APP_20261019.md).

**19 Oktober2026 — adapter USB DV mengirim81/81byte:** probe aplikasi
package integration debug0.5.1+8 melalui transport produksi1PASS4s; izin Android
normal/UID10115, satu target/sekali write, tanpa root. Hash berkas lama sama dan
awake pulih/readback exact; kontrol Off. **Paper masih menunggu verifikasi
pengguna**, tidak dicetak ulang otomatis. Handoff native root100byte/paper PASS
reported terpisah. Kesiapan window dan helper dialog diperbaiki tanpa melonggarkan
guard aplikasi. [Laporan DV](M51_DV_USB_APP_20261019.md).
Realme dijeda untuk penggunaan pribadi;98native unik PASS lintas run, worker
nonce1792404362140 hasil/cleanup/audit endpoint belum terverifikasi karena ADB
terputus. Setelah paper dikonfirmasi dan kabel dipindah, lanjut Poco/M5.1 dari
checklist: A–C/F adapter di source, D/E/G pending. M5.2 menunggu desain/M6 belum
dimulai. Riwayat sebelumnya dipertahankan.

**19 Oktober2026 — titik berhenti Realme / beralih DV USB:**98kasus native unik
mempunyai PASS lintas full run/focused retest, termasuk UI35, security11,
recovery-output11, alert/notifikasi4 dan antrean cetak10. Host38PASS05:25 +39PASS02:22;
denial1subsetPASS18s, analyzer final11,0s No issues. Kegagalan helper dipertahankan:
namespace/mock/target hit-test/privacy-call dan immediate notification cancel.
Semua hash lama dilindungi sama sampai completed print-queue run. Probe worker
nonce1792404362140 sempat scheduled/PID3467, lalu ADB Realme hilang: hasil,
cleanup dan audit endpoint BELUM TERVERIFIKASI. HP kini dipakai pribadi, antrean
berhenti; jangan setup ulang sebelum audit nonce lama. [Checkpoint Realme](M5_REALME_CURRENT_AUTOMATED_20261019.md).
Pengguna memberikan handoff cetak native USB DV100byte/paper PASS user-reported;
jalur aplikasi Android biasa belum dibuktikan. Lanjut DV, lalu tunggu verifikasi
kertas sebelum perpindahan kabel/Poco dan M5.1. D/E/G tetap pending; M5.2 menunggu
desain/M6 belum dimulai. Riwayat di bawah dipertahankan.

**19 Oktober 2026 — USB dan Realme dilanjutkan:** izin pengguna kini mencakup
USB fisik DV lewat ADB dan tes Realme tanpa langkah manual. Probe USB DV awal
SKIPPED/BLOCKED: Host tersedia, 0 printer/0 byte; perpindahan port masih hanya
root hub. Belum ada kertas untuk diperiksa. Adapter USB/schema11 di source,
host regresi27PASS58s, UI USB2PASS10s/JVM19PASS19s, analyzer No issues6,4s.
Full UI host terhenti saat limit (29 kasus selesai, bukan seluruh suite PASS).
Realme RMX3231/API30/ARM32 terdeteksi; paket uji release6 diperbarui in-place ke
fixture debug8 tanpa launch/reset/downgrade, sertifikat sama. Baseline tertutup
sesudah update tersedia; hash sebelum update release tidak dapat dibaca.
Tes Realme terbaru sedang dipersiapkan, belum PASS. C tambahan host10PASS24s,
epoch Poco1PASS14s/DV1PASS24s dengan hash lama sama/awake pulih. D/E/G M5.1
masih belum diimplementasikan; M5.2 menunggu desain, M6 belum dimulai.
[Laporan Realme](M5_REALME_CURRENT_AUTOMATED_20261019.md),
[arahan perangkat](decisions/M51_DEVICE_TEST_STEERING_20261019.md).

**19 Oktober 2026 — checkpoint C:** jalur recovery nonpersisten/fresh claim/konfirmasi
tujuan dan mutex output diimplementasikan. Host49PASS04:08 + focused19PASS01:13
(subset+3tambahan), analyzer No issues7,5s. Kalibrasi stale PIN direpro1FAIL→fixed;
history tetap terproteksi dan salinan kasir tetap publik. Native Poco10/DV10 PASS
(output tiruan/key publik) dan Poco restore-lease1PASS; semua hash lama yang
dilindungi sama, DV awake pulih exact/kontrol Off. Paper recovery nyata belum
diuji; USB PC manual PASS bukan bukti OTG. QR/mnemonik opsional ditunda.
[Kontrak dan batas](M51_RECOVERY_PRINT.md), [checkpoint](M51_IMPLEMENTATION_REPORT.md).
M5.1 belum selesai: D/E/F/G berikutnya, M5.2 desain/M6 belum dimulai.


**19 Oktober 2026 — B otomatis pada cakupan tersedia:** host sesi/inventory/atribut30PASS,
UI M5 final31PASS03:04 dan31nonUI PASS pada regresi sebelumnya; metadata2PASS.
Poco sesi10PASS/native backup1PASS; DV sesi9PASS/SDK1PASS/backup1PASS. Biometrik
fisik belum diuji. Semua hash lama yang dilindungi sama, DV awake pulih exact,
kontrol Off. Analyzer checkpoint No issues105,1s; full final berikutnya masih
perlu setelah perubahan metadata kecil. USB PC paper PASS dilaporkan pengguna,
OTG Android belum diuji. M5.1 C–G berlanjut; M5.2 desain/M6 belum dimulai.
[Checkpoint dan batas bukti](M51_IMPLEMENTATION_REPORT.md).


**19 Oktober 2026 — M5.1 checkpoint B dan USB PC:** host regresi30PASS03:08,
termasuk UI3 ID/EN/PIN fallback dan9kasus sesi; analyzer No issues105,1s.
Kasus stale capability sesudah rotasi PIN direproduksi dan diperbaiki; native B
serta regresi periferal/headless belum selesai. Satu teks publik USB PC terkirim
81/81byte tanpa error; pengguna mengonfirmasi kertas lengkap/terbaca. Android
OTG belum diuji; Poco berbagi kabel dengan printer. M5.1 belum selesai; M5.2
menunggu desain/M6 tidak dimulai. [USB PC](M51_USB_PC_20261019.md),
[checkpoint](M51_IMPLEMENTATION_REPORT.md). Riwayat hasil di bawah dipertahankan.


Addendum 19 Oktober 2026: kebutuhan baru M5.1 A–G dan bukti masing-masing
dipetakan di [checklist M5.1](M51_IMPLEMENTATION_REPORT.md#checklist-a–g-dan-bukti).
Status saat penambahan IN PROGRESS/PENDING, bukan PASS. M5.2 terpisah PLANNED
menunggu desain melalui [brief](UI_REDESIGN_BRIEF.md). M6 tetap rilis/legal.
Handoff ordinary M5 startup/installed hash otomatis terverifikasi; pemeriksaan
Gudang/Pengaturan pengguna pending. Hasil historis M1–M5 tidak dihapus.

**M5 acceptance utama ditutup,19 Oktober2026:** C32 host58PASS159s/analyzer41.3s No issues; Poco2/DV2 UI native PASS. Audit before/after/final mengautentikasi13arsip,8snapshot worker/23tabel bisnis, strict interval seluruh tabel+policy+arsip sama, startup/alert metadata diperiksa. Disconnected/Off/targetnull; nol work M5 pending pada snapshot sesudah cleanup. Exact originalAPK6 fixture kembali tanpa launch; ordinary/legacy/campaign/ekspor hash terpelihara dan DV awake/APK asal pulih. Manual D-MAN17 dan pembatalan tambahan tetap reported, diverifikasi native terpisah. M5 selesai pada cakupan tersedia; natural21/reboot/Doze/revoke nyata/80mm/OEM/TalkBack dan batas lain tetap UNVERIFIED. M6 tidak dimulai. [Laporan akhir](M5_FINAL_REPORT_20261019.md).**

**C32 host PASS,19 Oktober2026:** status error worker tersimpan belum dirender saat route dibuka kembali. Getter/pesan historis perangkat ID/EN ditambahkan tanpa mutasi SQL/policy. Repro final-helper2FAIL9s→focused2PASS10s/full58PASS159s, analyzer final41.3s No issues. First before/after lazy-finder failures disimpan, tidak disamakan dengan bug tambahan. Poco/DV terdeteksi ulang; native UI/build/audit13arsip/disconnected/closing sedang dijalankan, belum klaim lulus. D-MAN17 dan pembatalan pemilih tambahan tetap reported; jeda bukan baseline beku. M5 belum selesai/M6 tidak dimulai. [C32](M5_PERSISTED_WORKER_STATUS_C32.md), [context](evidence/m5-20261018/c32-update-context.json).**

**D-MAN17 PASS manual dilaporkan pengguna,18 Oktober2026:** Putuskan berhasil, kontrol akun/upload/versi/otomatis hilang, target belum terjadwal dan8riwayat tetap. Sesudahnya pemilih akun sempat dibuka tak sengaja lalu dibatalkan tanpa menghubungkan; teks status akhir tidak dikutip dan metadata tidak diasumsikan beku. Berikut regresi status worker C32 dan audit penutup/pemulihan exact originalAPK6; manual dijeda, kontrol perangkat belum aktif pada persiapan host. M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man17-user-report.json).**

**C31 siap di Poco,18 Oktober2026:** SDK silent-null kini menjadi kebutuhan otorisasi ulang nonretry tanpa UI worker. Before2PASS/2FAIL→focused4/full56PASS150s; analyzer8.2s No issues; Poco4PASS/DV4PASS pada SDK/HTTP sintetis dengan SQLCipher native. DV exactAPK/default hashes/awake dipulihkan. Build3 verified, ordinary tidak dipasang. Audit B nyata sebelum1PASS/strict sesudah1PASS: seluruh tabel,13arsip dan policy sama sesudah metadata PIN fixture yang didokumentasikan; B connected/Off dan targetnull,8runA tetap. Ordinary/default/2ekspor sama; startup kasir terlihat dan0marker pada buffer tersedia. C30-MAN01 label/empty PASS dilaporkan pengguna. First native3PASS/1FAIL fixturePathRequired adalah helper filename yang diperbaiki, guard tetap ketat; raw failure disimpan. Final-helper host4PASS adalah subset, bukan56+4kasus unik. Kontrol otomatis Off; berikut D-MAN17 Putuskan B lalu audit penutup/pemulihan exact originalAPK6. Real revoked-consent/natural21/reboot/Doze/OS-job cancellation/in-flight-change/lintas-origin tetap unverified. M5 belum selesai/M6 tidak dimulai. [C31](M5_SILENT_AUTHORIZATION_C31.md).**

**C30-MAN01 PASS manual dilaporkan pengguna,18 Oktober2026:** heading arsip tujuan menunjukkan halaman kosong; riwayat perangkat berisi8status sukses/tanggal dengan label akun lain/sebelumnya. Paragraf bantuan tidak dikutip terpisah. Tidak ada unggah/restore baru atau bukti cancel job OS dari langkah ini. Berikut C31 native/build/audit; manual dijeda selama antrean, M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/c30-man01-user-report.json).**

**C31 host PASS,18 Oktober2026:** silent Google SDK null sebelumnya menjadi StateError/kegagalan umum (2PASS/2FAIL2s). Exception khusus dipetakan ke driveNeedsAuthorization nonretry, tanpa UI worker; focused4PASS2s/full56PASS02:30 (subset), analyzer 9.3s No issues. Jalur UI seluruh hash DB tetap; penjadwal hanya backup_schedule berubah, tanpa HTTP nyata/unggah atau sukses palsu. Native/build/deploy C31 belum dilakukan. C30 tetap terpasang dan C30-MAN01 label riwayat sedang menunggu pengguna, kontrol perangkat Off. Real revoked-consent/natural21/reboot/Doze belum terverifikasi; originalAPK6 restoration/closing pending. M5 belum selesai/M6 tidak dimulai. [C31](M5_SILENT_AUTHORIZATION_C31.md).**

**C30 siap di Poco,18 Oktober2026:** daftar cloud dipisahkan dari riwayat lokal semua akun, pesan halaman kosong/konteks tujuan id-en ditambahkan tanpa menghapus8catatan. Repro2FAIL9s→focused2PASS9s/fullhost52PASS146s; strengthened7subsetPASS32s; analyzer 6.7s No issues; Poco7PASS/DV 7PASS Drive/history UI mocks; exact prior APK/default hashes/awake restored/read back. Native UI memakai SDK/HTTP tiruan. Audit B nyata before1PASS: identitas berbeda dari8runA, list0, IDA unavailable padaB, autoOff menolak run tanpa unggah dan semua tabel tetap setelah metadata PIN fixture yang didokumentasikan. Strict after1PASS: semua tabel/13arsip/policy sama; B connected/Off dan targetnull. Ordinary/default/2ekspor hash sama; build3 universal verified, ordinary tidak dipasang. Release own cashier terlihat/0marker pada buffer. Kontrol otomatis Off; C30-MAN01 retest heading/empty/8labelakunlain berikutnya. Natural21/reboot/Doze/lintas-origin/job cancellation OS belum terbukti; originalAPK6/closing pending. M5 belum selesai/M6 tidak dimulai. [C30](M5_DRIVE_HISTORY_CONTEXT_C30.md).**

**C30 sedang divalidasi,18 Oktober2026:** D-MAN16 B cloud kosong dengan8status lokal telah dijelaskan dari source; heading/konteks akun dan empty-page id/en diperbaiki tanpa menghapus riwayat. Host52PASS146s, strengthened7subsetPASS32s, analyzer6,7s No issues; Poco7PASS32s, DV sedang berjalan. Pipeline aktif pada package integration,11handover kontrol otomatis On; manual dijeda/B dilaporkan connected/Off. Build3/audit B nyata read-only/strict before-after/startup/deploy C30 masih pending; APK manual terakhir C29. OriginalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. Lihat konteks terkini evidence/m5-20261018/c30-update-context.json dan M5_DRIVE_HISTORY_CONTEXT_C30.md.

**D-MAN16 akun B kosong dilaporkan pengguna,18 Oktober2026:** delapan baris Berhasil diverifikasi/tanggal juga terlihat. Source membuktikan s.remote berasal Drive API dan s.runs berasal backup_runs lokal semua akun; delapan pekerjaan konsisten checkpoint worker sebelumnya, bukan bukti delapan arsip B. Tampilan belum memberi heading/konteks akun riwayat lokal; C30 repro dan penjelasan UI disiapkan, tanpa menghapus riwayat atau mengubah retensi. Belum audit native B/isolation. Manual dijeda; perangkat belum dikontrol otomatis; B connected/autoOff dilaporkan. M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man16-user-report.json).**

**D-MAN15c PASS manual dilaporkan pengguna,18 Oktober2026:** pada C29 Poco, tujuan akun B dikonfirmasi sekali, status Akun tujuan disimpan/otomatis nonaktif, switch Off, target belum terjadwal, kandidat sementara hilang dan7baris arsip A kosong tanpa refresh. Ini validasi fisik UI C29 sesudah ganti akun, bukan bukti daftar cloud B, cancel job OS atau SQL/policy native. Berikut D-MAN16 muat Versi backup Drive pada B dan laporkan jumlah/keadaan kosong/error; jangan unggah/restore/aktifkan otomatis. Kontrol perangkat Off; M5 belum selesai/M6 tidak dimulai; originalAPK6/closing pending. [Bukti](evidence/m5-20261018/d-man15c-user-report.json).**

**D-MAN15b PASS manual dilaporkan pengguna,18 Oktober2026:** akun uji kedua yang berbeda telah dipilih dan diperiksa pribadi; Pilihan akun belum disimpan/Gunakan akun ini terlihat pada C29 Poco. Tujuan B belum dikonfirmasi; tidak membuktikan penyimpanan policy, daftar B atau isolasi cloud. Dialog izin/PIN kondisional tidak diasumsikan muncul. Berikut D-MAN15c konfirmasi sekali, periksa tujuan B/otomatis Off/target belum terjadwal dan daftar7versi lama kosong tanpa refresh. Jangan unggah/restore. Kontrol perangkat Off; M5 belum selesai/M6 tidak dimulai; originalAPK6/closing pending. [Bukti](evidence/m5-20261018/d-man15b-user-report.json).**

**D-MAN15a PASS manual dilaporkan pengguna,18 Oktober2026:** pada C29 Poco, Backup Drive otomatis dibiarkan ON dan Versi backup Drive menampilkan7baris arsip dengan tombol Pilih untuk pemulihan. Ini observasi UI; tidak ada unggah/unduh/restore baru atau pemilihan akun B. Bukti retensi/worker/native sebelumnya tetap terpisah. Berikut D-MAN15b pilih akun uji berbeda hingga kandidat belum disimpan/Gunakan akun ini, tanpa konfirmasi tujuan dahulu. Kontrol perangkat Off; M5 belum selesai/M6 tidak dimulai; originalAPK6/closing pending. [Bukti](evidence/m5-20261018/d-man15a-user-report.json).**

**C29 siap di Poco,18 Oktober2026:** stale versi/cursor akun dan target sesudah accept/disconnect direpro2FAIL8s→focused2PASS8s/fullhost50PASS (subset), analyzer 8.9s No issues; Poco2PASS/DV 2PASS account UI mocks; exact prior APK/default hashes/awake restored and read back. Native UI menggunakan SDK/HTTP/WorkManager tiruan. Ordinary/fixture/bridge universal verified; ordinary tidak dipasang. Strict before1/after1PASS: semua tabel/13arsip/policy identik,8run success/8remoteIDunik, real consent/autoOn terjaga. Own cashier release terlihat/0error marker pada buffer. Worker Google nyata terpisah8upload/retensi7/native reader1PASS3s/preservasi ordinary/default/ekspor PASS dengan pemicu ADB -s hanya nonce, bukan natural21. C28-MAN01R OFF/ON PASS manual; berikut D-MAN15 ganti akun B tanpa upload/restore. Kontrol otomatis Off; originalAPK6/closing pending. Natural21/reboot/Doze/lintas-origin nyata belum terverifikasi. M5 belum selesai/M6 tidak dimulai. [C29](M5_DRIVE_ACCOUNT_CONTEXT_C29.md), [worker](M5_LIVE_DRIVE_WORKER_20261018.md).**

**18 Oktober 2026 — worker Drive nyata PASS (pemicu terkontrol):** Poco PID setup12588 keluar normal, worker26905 melakukan8upload terverifikasi; dua pemanggil key pertama menjadi1run. Retensi scoped1→7 menjaga tujuh terbaru; tidak ada origin lain pada baseline, jadi preservasi lintas-origin nyata belum terbukti. Native reader1PASS3s: semua23tabel bisnis/fakta2sale/HPP36000/piutang20000/stok18 sama; hanya backup_runs/local_backups berubah,5arsip awal utuh dan total lokal13. Ordinary/default fixture/2ekspor publik hash sama, exactC28 kembali; startup produksi diminta. Nol fatal/unhandled/ANR pada buffer PID diperiksa. Job9 dipicu ADB dengan syarat aktif setelah mapping nonce, bukan bukti jadwal alami21. C28-MAN01R OFF/ON tetap PASS manual. C29 menemukan stale daftar/cursor akun/target pada dua repro hostFAIL, source diperbaiki/focused2PASS; regresi/native/build/deploy belum selesai. Akun kedua, natural21/reboot/Doze dan closing masih terbuka; M5 belum selesai/M6 tidak dimulai. [Worker](M5_LIVE_DRIVE_WORKER_20261018.md), [C29](M5_DRIVE_ACCOUNT_CONTEXT_C29.md).

**C28 retest fisik PASS dilaporkan pengguna, 18 Oktober 2026:** koreksi lokasi teks: OFF target belum terjadwal, ON target18/10/2026 21:00 tanpa refresh; static help21:00 bukan nilai target. Kondisi akhir otomatis On. Selama jeda pengguna melaporkan satu Off dan satu On saja; bukan bukti semua metadata tetap atau job tidak berjalan. Poco7f0edea0 dan DV192.168.0.102:5555 terdeteksi ulang; berikut baseline baru dan controlled headless Drive/retensi, bukan mengubah jam sistem atau klaim actual21delivery. Kontrol perangkat belum aktif saat persiapan host. M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/c28-man01r-user-report.json).**

**C28 siap retest manual, 18 Oktober 2026:** projection target dimuat ulang dari service setelah switch; host48PASS133s (focused1 subset), analyzer 7.2s No issues; Poco1PASS; DV 1PASS schedule UI mock; exact prior APK/default hashes and awake restored/read back. Native UI memakai plugin tiruan, bukan upload/job OS nyata. Build ordinary/fixture/bridge verified universal/min24/16KiB/icon/license/signature/negative guard; ordinary tidak dipasang. Strict before/after1+1PASS: seluruh tabel+5arsip+digestpolicy sama, real account connected/autoON dan target21 tersimpan, backup_runs kosong/tidak ada unggah tambahan. C28 installed hash cocok dan own cashier startup/0marker pada buffer diperiksa; kontrol otomatis Off. D-MAN14 pada C27 tetap PASS reported, bukan gagal karena label zona waktu toko. Retest fisik OFF/ON tanpa refresh berikutnya; actual21delivery/headlessGoogle/retensi/lintas akun/reboot/Doze dan closing belum selesai. OriginalAPK6 pending; M5 belum selesai/M6 tidak dimulai. [Laporan](M5_DRIVE_SCHEDULE_UI_C28.md).**

**D-MAN14 PASS manual + C28 host finding, 18 Oktober 2026:** Konfirmasi persetujuan otomatis berhasil, Pengaturan disimpan/switch On/target18Oktober2026 21:00 sesuai laporan. Label zona waktu toko benar; Asia/Jakarta nilai konfigurasi fixture, bukan literal yang diwajibkan pada label. Bukan bukti actual delivery21:00. Secara terpisah host1FAIL5s mereproduksi next_target tersimpan/registered tetapi overview route masih null; ini bug status UI yang tidak dilaporkan terjadi pada percobaan HP tersebut. Provider kini memuat ulang overview dari service sesudah scheduler.refresh. Percobaan sesudah patch melewati assertion state lalu gagal pada helper pencarian baris lazy; helper ditambah scroll tanpa refresh, retest berjalan. Belum klaim native/build/deploy C28. Pengguna diminta berhenti mengoperasikan fixture; kontrol perangkat masih Off selama host. M5 belum selesai/M6 tidak dimulai. [D-MAN14](evidence/m5-20261018/d-man14-user-report.json).**

**D-MAN13 PASS manual dilaporkan pengguna, 18 Oktober 2026:** switch otomatis memunculkan persetujuan arsip toko terenkripsi dengan Batal/Konfirmasi; Batal menutup dialog dan switch tetap Off. Ini belum aktivasi/penjadwalan/unggah/background proof. Berikut D-MAN14 aktifkan melalui Konfirmasi lalu periksa teks Pengaturan disimpan/switch On dan target21:00 zona toko, tanpa Backup sekarang. Jadwal terlihat bukan bukti actual delivery pukul21:00. Kontrol perangkat Off; real worker/retensi/lintas akun dan closing masih pending; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man13-user-report.json).**

**D-MAN12 PASS manual dilaporkan pengguna, 18 Oktober 2026:** akun uji yang sama dihubungkan kembali sesudah restore/audit; konfirmasi tujuan berhasil dan switch otomatis tetap Off. Tidak ada unggah baru atau aktivasi jadwal pada langkah ini. Dialog OAuth/PIN kondisional tidak diasumsikan muncul. Berikut D-MAN13 buka persetujuan otomatis lalu Batal, pastikan switch tetap Off; jangan Konfirmasi/unggah. Kontrol otomatis perangkat Off; jadwal/worker Google nyata/retensi lintas akun dan closing masih pending, M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man12-user-report.json).**

**Restore Drive: audit native PASS, 18 Oktober 2026:** Poco1kasus unik PASS25s; kelima arsip terautentikasi,23tabel bisnis/struk/integrity/FK/SQLCipher/envelope/rekonsiliasi dan logo sesuai; snapshot unggahan berstatus running/katalog3, safety terbaru memuat run sukses/katalog4 sebelum swap, live run/Drive/jadwal/default device bersih. Seluruh fingerprint live tetap selama inspeksi setelah autentikasi fixture yang didokumentasikan. First1FAIL16s dipertahankan: pembanding memakai checkpoint C27 untuk3arsip lama; log membuktikan hanya dua tabel draft berbeda dan semua23tabel cocok checkpoint historisnya. Ini kesalahan tes diperbaiki, bukan bug/repair database aplikasi. Analyzer final No issues8,7s; ordinary/sidecar dan2ekspor publik sama, APK C27 kembali hash persis; legacy baseline dicek pada awal audit. Kontrol otomatis Off; M5 belum selesai/M6 tidak dimulai. Berikut sambungkan ulang akun uji untuk consent/jadwal otomatis, jangan unggah/aktifkan sebelum instruksi. OriginalAPK6/closing pending. [Laporan](M5_DRIVE_RESTORE_VALIDATION_20261018.md), [hasil](evidence/m5-20261018/drive-restore-audit-results.json).**

**D-MAN11 PASS manual dilaporkan pengguna, 18 Oktober 2026:** printer tersimpan kosong; notifikasi aplikasi Off, pengingat5hari dan stok rendah2/minimum5 sesuai pascarestore Drive. Keadaan printer/notification sudah kosong/Off sebelum restore ini, sehingga bukan bukti transisi aktif→reset pada restore Drive tersebut. Pemeriksaan manual pascarestore selesai; audit native5arsip, safety, business23/integrity/FK/cipher dan policy disiapkan. Kontrol perangkat belum aktif pada tahap persiapan host; pengguna diminta tidak mengoperasikan fixture saat antrean otomatis dimulai. OriginalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man11-user-report.json).**

**D-MAN10 PASS manual dilaporkan pengguna, 18 Oktober 2026:** pascarestore Drive terdapat5kartu backup lokal schema8/IDR termasuk satu terbaru sekitar restore; UI Drive hanya menawarkan pilih/ganti akun tanpa tujuan tersimpan/upload/Putuskan/switch otomatis. Ini bukti tampilan, belum autentikasi safety archive atau audit policy/token mandiri. Berikut D-MAN11 periksa printer tersimpan kosong dan notifikasi aplikasi Off/hari5/lowstock2-min5, tanpa menghubungkan/mencetak/menyimpan. Audit native khusus5arsip disiapkan; kontrol perangkat tetap Off selama manual. OriginalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man10-user-report.json).**

**D-MAN09 PASS manual dilaporkan pengguna, 18 Oktober 2026:** PIN backup fixture0001 diterima setelah restore Drive. Laporan Bulan ini/Semua pelanggan sesuai: penjualan42000/HPP36000/laba6000/pembayaran22000/piutang20000/2sale/0batal; stok18/expired0/nilai150000. Ini hasil UI manual, bukan audit DB/integrity/FK/cipher atau autentikasi safety backup. Berikut D-MAN10 periksa5kartu backup lokal (4sebelumnya+1safety), schema8/IDR dan keadaan Drive belum terhubung; jangan membuat backup/memilih akun/restore lagi. Reset printer/notifikasi dan audit native baru tetap pending. Kontrol otomatis Off; originalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man09-user-report.json).**

**D-MAN08R PASS manual dilaporkan pengguna, 18 Oktober 2026:** setelah pemulihan Drive kembali ke Kasir, mengetuk Kelola memunculkan gate/permintaan PIN sebelum menu/data pengelolaan. PIN belum dimasukkan pada langkah ini. Tidak ada bug akses PIN yang terbukti dari kembalinya Kasir tanpa prompt otomatis. Berikut D-MAN09 PIN backup fixture0001 lalu periksa laporan Bulan ini/Semua pelanggan: keuangan42000/36000/6000/22000/20000/2sale/0batal dan stok18/expired0/nilai150000. Hasil angka, safety backup baru, reset policy serta audit native restore Drive masih pending. Kontrol otomatis Off; originalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man08r-user-report.json).**

**D-MAN08 hasil pemulihan Drive dilaporkan pengguna, 18 Oktober 2026:** pemulihan selesai dan kembali ke Kasir di luar Kelola; tidak langsung muncul PIN. Kasir adalah route awal setelah navigator/session reset (lib/app/kasir_app.dart), sehingga tidak ada prompt otomatis di Kasir bukan bug yang terbukti. Gate PIN saat membuka Kelola masih PENDING; belum jelas pengguna sudah mengetuk Kelola. Berikut D-MAN08R ketuk Kelola sekali dan periksa permintaan PIN sebelum data pengelolaan, tanpa memasukkan PIN dahulu. Nilai keuangan/stok, safety backup baru, reset policy/printer/notifikasi dan audit native untuk restore Drive ini belum diverifikasi. Kontrol otomatis Off; originalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man08-user-report.json).**

**D-MAN07R PASS manual dilaporkan pengguna, 18 Oktober 2026:** setelah C27 dikembalikan, pengguna memilih ulang arsip Drive yang sama; tombol Salin→Sembunyikan→Tempel→Validasi menghasilkan status arsip terautentikasi/tervalidasi dan metadata toko sintetis/2barang/2sale/schema8/IDR/AsiaJakarta sesuai. Ini bukti end-to-end copy/paste hingga autentikasi arsip menurut laporan pengguna; belum restore penuh atau audit unduhan mandiri. Preview panel Android tetap UNVERIFIED; koreksi atribusi sebelumnya tetap berlaku. Berikut D-MAN08 restore penuh hanya package integration pada pratinjau ini, dengan safety backup/checkbox/dialog final dan verifikasi relock PIN. Kontrol otomatis Off; originalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/d-man07r-user-report.json).**

**C27 hasil klarifikasi dan penutupan probe publik, 18 Oktober 2026:** Salin/Tempel canonical PASS manual reported. Pengguna menjelaskan kode yang terlihat adalah teks64hex di halaman setelah Tampilkan kode tersimpan; penetapan FAIL preview sebelumnya dikoreksi, histori disimpan. Redaksi panel Android tetap UNVERIFIED, bukan bug aplikasi/OEM terbukti. Probe memakai handler native produksi dan contoh publik; tiga flag ownLabel/sensitive/plainTextMime true pada laporan pengguna dan log PID sendiri. Tidak membaca payload clipboard/kode recovery atau membuka SQL. APK C27 kembali dengan SHA persis;12hash DB/sidecar ordinary+defaultfixture+campaign sama pada interval probe. Kontrol otomatis Off. Berikut D-MAN07R pilih ulang arsip Drive, Salin/Tempel dengan tombol baru lalu Validasi metadata; belum restore. OriginalAPK6/closing kampanye pending; M5 belum selesai/M6 tidak dimulai. [Bukti klarifikasi/probe](evidence/m5-20261018/c27-public-preview-user-report.json).**

**C27 probe preview publik siap di Poco, 18 Oktober 2026:** analyzer No issues9,3s; build release ARM64 fixture melalui safe PrepareOnly PASS39,4s; APK/min24/ABI/16KiB/ikon/license/sertifikat diverifikasi. APK C27 hash cocok disimpan, baseline mentah12berkas DB/sidecar ordinary+defaultfixture+campaign direkam tanpa membuka SQL melalui bridge yang sudah diverifikasi. Probe sementara memakai handler Salin produksi dan hanya contoh publik setelah tap pengguna; kanal diagnosis khusus IntegrationActivity membaca ClipDescription/boolean saja, tidak payload clipboard. Belum ada hasil tap/metadata atau pembandingan hash akhir. Kontrol otomatis Off. Pengguna diminta melaporkan redaksi panel dan3boolean; C27 dipulihkan persis sesudah probe. Restore Drive tetap dijeda; originalAPK6/closing kampanye masih pending.**

**C27-MAN01 hasil manual, 18 Oktober 2026:** tombol Salin dan Tempel canonical tanpa seleksi manual PASS dilaporkan pengguna. Namun kode terbaca pada panel kecil Android segera sesudah Salin (klarifikasi pengguna), sehingga perlindungan preview FAIL reported; penyebab belum ditentukan. Source telah memasang penanda sensitif resmi; belum membuktikan metadata yang diterima OS atau perilaku OEM. Reproduksi lanjutan memakai contoh publik dan metadata saja, tanpa membaca payload clipboard/kode recovery/database. Validasi/restore Drive dijeda. Kontrol otomatis Off; M5 belum selesai/M6 tidak dimulai. [Bukti](evidence/m5-20261018/c27-man01-user-report.json).**

**C27 siap uji clipboard manual, 18 Oktober 2026:** tombol Salin tersedia pada kode baru/tersimpan dalam PIN gate, termasuk aplikasi utama; hasil canonical64hex tanpa spasi/tanda hubung, tidak rotasi/simpan/auto-confirm. Native Android foreground menandai clip sensitif; feedback ID/EN tanpa kode. Host38PASS124s (focused4 subset), analyzerNoissues22,3s/JVM11PASS; Poco6PASS focused recovery UI; DV 6PASS focused recovery UI; prior APK/default hashes and awake restored/read back. Tes otomatis memakai sink clipboard tiruan, tidak membaca/menimpa clipboard OS. Build ordinary/fixture/bridge verified universal/min24/ikon/16KiB/licenses/signature/negative guard; ordinary tidak dipasang. Audit post_drive_upload before/after masing-masing1PASS: semua tabel dan4arsip sama pada interval pembaruan baru, satu run sukses/account cocok, policy connected/autoOff/digest sama, fakta2sale/stok/HPP/integrity/FK/legacy/ordinary/public2exports sesuai. C27 installed SHA cocok dan startup own cashier/0marker pada buffer diperiksa. Kontrol otomatis Off. D-MAN07 sebelum update tetap PASS reported; download/validasi perlu diulang dengan tombol Salin. Clipboard/paste OEM dan actual Drive restore belum lulus. OriginalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. Detail [C27](M5_RECOVERY_CLIPBOARD_C27.md).**

**D-MAN07 PASS manual + permintaan C27, 18 Oktober 2026:** arsip unduhan Drive terautentikasi/tervalidasi dan metadata toko sintetis/2barang/2sale/schema8/IDR/AsiaJakarta sesuai berdasarkan laporan pengguna. Belum restore. Pengguna meminta tombol Salin ke papan klip yang menghapus spasi/tanda hubung, berlaku pada aplikasi utama juga. Implementasi dimulai; restore manual dijeda. Pembaruan paket uji nanti akan mereset pilihan/pratinjau route, sehingga download/validasi perlu diulang sebelum restore; data aktif tidak diganti. Kontrol perangkat masih Off; M5 belum selesai/M6 tidak dimulai. Bukti: [D-MAN07](evidence/m5-20261018/d-man07-user-report.json), [permintaan C27](evidence/m5-20261018/c27-request.json).**

**D-MAN06 PASS manual dilaporkan pengguna, 18 Oktober 2026:** status Arsip dipilih sesuai; kolom Kode recovery backup dan tombol Validasi arsip tersedia. Kolom masih kosong adalah keadaan awal sesuai, tidak diisi otomatis; bukan bug yang dilaporkan. Ini hasil UI download/pilihan arsip nyata, belum autentikasi recovery/pratinjau atau restore, dan belum audit bytes/server mandiri. Berikut D-MAN07: salin kode tersimpan secara pribadi, sembunyikan kembali, Tempel lalu Validasi arsip sekali; periksa metadata tanpa penggantian data. Kontrol otomatis Off; originalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. Bukti: [laporan pengguna](evidence/m5-20261018/d-man06-user-report.json).**

**D-MAN05 PASS manual dilaporkan pengguna, 18 Oktober 2026:** Versi backup Drive menampilkan satu baris arsip dengan nama, waktu, ukuran lebih dari0bytes dan tombol Pilih untuk pemulihan; pemuatan selesai. Ini bukti UI listing nyata setelah upload D-MAN04, bukan download/validasi bytes/restore atau audit server mandiri. Berikut D-MAN06: pilih arsip sekali untuk download, periksa status Arsip dipilih dan kolom recovery/Validasi arsip, tanpa memasukkan kode atau mengganti data. Kontrol otomatis Off; originalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. Bukti: [laporan pengguna](evidence/m5-20261018/d-man05-user-report.json).**

**D-MAN04 PASS manual dilaporkan pengguna, 18 Oktober 2026:** satu backup manual pada C26/Poco menampilkan Upload arsip Drive sudah diverifikasi., satu riwayat baru Berhasil diverifikasi, dan pemuatan selesai; akun uji benar diperiksa pribadi dan otomatis tetap Off. Ini hasil UI unggahan nyata, bukan audit HTTP/server/arsip mandiri. List/download/restore, jadwal dan retensi nyata belum diklaim. Berikut D-MAN05: Versi backup Drive sekali, periksa baris nama/waktu/ukuran/tombol Pilih untuk pemulihan tanpa menekannya. Kontrol otomatis Off; originalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. Bukti: [laporan pengguna](evidence/m5-20261018/d-man04-user-report.json).**

**C26 siap lanjut manual, 18 Oktober 2026:** feedback API-disabled/forbidden dibedakan tanpa respons mentah. Host34PASS128s, analyzer finalNoissues6,6s; Poco20PASS; DV 20PASS; exact prior APK/default sandbox hashes and awake restored/read back. Build universal ordinary/fixture/bridge, ikon/min24/16KiB/licenses/signature/negative guard PASS; ordinary tidak dipasang. Audit post_drive_connected before/after masing-masing1PASS: seluruh tabel dan3arsip identik pada interval baseline baru, akun tetap connected/autoOff dan digest policy sama, fakta2sale/stok/HPP/integrity/FK serta rawlegacy/ordinary/public2exports sesuai. Tidak mengklaim semua tabel sama sepanjang pengguna melihat-lihat. C26 installed SHA cocok; own cashier startup/0error marker pada buffer diperiksa. Kontrol otomatis dihentikan. D-MAN03R accept setelah API aktif tetap PASS reported; belum upload/list/download/restore Drive nyata. Berikut D-MAN04 satu backup manual dengan switch auto tetap Off. OriginalAPK6/closing pending, M5 belum selesai/M6 tidak dimulai. Detail [C26](M5_DRIVE_CONFIGURATION_C26.md).**

**Dilanjutkan 18 Oktober 2026 — D-MAN03R PASS manual dilaporkan pengguna:** setelah Google Drive API diaktifkan, APK C25 yang sama berhasil menyimpan akun tujuan yang benar dan switch otomatis tetap Off. Kegagalan sebelumnya konsisten dengan konfigurasi API belum aktif; exact HTTP lama tidak direkam. Ini hasil alur identifikasi/simpan dilaporkan, belum audit policy mandiri atau upload/list/download/restore/penjadwalan nyata. Pengguna melihat-lihat fitur selama jeda dan melaporkan tanpa perubahan DB/cetak/backup/restore; bukan bukti semua tabel identik, metadata/audit mungkin berubah. C26 host34PASS128s selesai sebelum limit; analyzer sebelumnya tidak dieksekusi karena automatic approval review gagal akibat limit, kini dicoba ulang. C26 belum dipasang, Poco terakhir C25. Kontrol otomatis perangkat masih Off; pemeriksaan independen berjalan. M5 belum selesai/M6 tidak dimulai. Bukti: [D-MAN03R](evidence/m5-20261018/d-man03r-user-report.json), [laporan jeda](evidence/m5-20261018/resume-user-report.json).**

**D-CONFIG01 konfigurasi belum siap, 17 Oktober 2026:** pengguna memeriksa dan melaporkan Google Drive API belum Enabled pada project aplikasi. Diarahkan memilih Google Drive API oleh Google pada skybee-cf8b9 lalu Enable. Aktivasi/hasil retry belum dilaporkan; exact HTTP/reason D-MAN03 tidak ditangkap sehingga belum menyimpulkan satu-satunya penyebab. C26 memperjelas feedback terstruktur API-disabled vs forbidden tanpa membocorkan respons mentah; tes host berjalan, belum native/build/deploy. APK Poco tetap C25. Berikut D-MAN03R setelah API aktif; otomatis perangkat tetap Off, jangan upload/auto dulu. M5 belum selesai/M6 tidak dimulai.**

**D-MAN03 FAIL manual dilaporkan pengguna, 17 Oktober 2026:** konfirmasi Gunakan akun ini pada dua akun uji menghasilkan Operasi Drive belum selesai. Periksa jaringan, otorisasi, dan konfigurasi akun. Pengguna menyatakan kedua akun terdaftar pada audience; identitas tidak disalin. Penyebab belum ditentukan; tujuan tersimpan/API/upload tidak diklaim berhasil. Manual retry dijeda; inspeksi klasifikasi error dan konfirmasi Google Drive API Enabled berjalan. D-MAN01R/02 tetap PASS pada cakupan sebelumnya. Kontrol otomatis perangkat nonaktif; M5 belum selesai/M6 tidak dimulai. Bukti: [laporan pengguna](evidence/m5-20261017/d-man03-user-report.json).**

**D-MAN02 PASS manual dilaporkan pengguna, 17 Oktober 2026:** pemilihan akun Google nyata kembali dengan status Pilihan akun siap, akun yang benar diperiksa secara pribadi, Pilihan akun belum disimpan dan tombol Gunakan akun ini. Belum konfirmasi tujuan tersimpan atau membuktikan Drive identify/API/upload; kemunculan dialog consent/PIN kondisional tidak diasumsikan. Berikut D-MAN03: Gunakan akun ini sekali lalu periksa status tersimpan, akun tujuan yang benar dan Backup Drive otomatis masih Off, tanpa unggah. Kontrol otomatis nonaktif; original APK v6/closing pending; M5 belum selesai/M6 tidak dimulai. Bukti: [laporan pengguna](evidence/m5-20261017/d-man02-user-report.json).**

**D-MAN01R PASS manual dilaporkan pengguna, 17 Oktober 2026:** pemilih Google nyata dibatalkan pada APK C25; teks halaman kini Dibatalkan. dan tombol Pilih atau ganti akun Google tetap tersedia di bawah tiga baris jadwal. Feedback C25 terkonfirmasi pada Poco; D-MAN01 gagal sebelumnya tetap riwayat. Belum memilih akun/membuktikan consent, tujuan tersimpan, API atau upload; dialog PIN kondisional tidak diasumsikan terjadi. Berikut D-MAN02: pilih akun uji hingga pratinjau Pilihan akun belum disimpan/Gunakan akun ini, tanpa konfirmasi tujuan atau unggah. Kontrol otomatis nonaktif; original APK v6/closing pending. M5 belum selesai, M6 tidak dimulai. Bukti: [laporan pengguna](evidence/m5-20261017/d-man01r-user-report.json).**

**C25 siap retest manual17Oktober2026:** cancel Google sekarang dipetakan khusus canceled→Dibatalkan, kandidat sementara diinvalidasi sebelum retry; tujuan/consent tersimpan tetap. Host43PASS97s (focused5 subset), analyzerNoissues6,6s; Poco18PASS; DV 18PASS; exact prior APK/default sandbox hashes and awake restored. Ordinary/fixture/bridge universal/ikon/min24/16KiB/licenses/signature/negativeguard verified; ordinary tidak dipasang. Strict before/after masing-masing1PASS: seluruh tabel+3archiveSHA sama, fakta2sale/stok/HPP/legacy/ordinary/public2exports dan localDrivePolicy disconnected/off/no identity PASS pada checkpoint. C25 installed hash cocok dan startup own cashier/0marker PASS. Kontrol otomatis dihentikan. D-MAN01 feedbackFAIL historis tetap; D-MAN01R actual Google cancel belum. Tidak memilih akun/upload/reset/restore ulang. OriginalAPK6/closing pending; M5 belum selesai/M6 tidak dimulai. Detail [C25](M5_GOOGLE_CANCEL_C25.md).**

**C25 source/host checkpoint17Oktober2026:** D-MAN01 cancel Google menampilkan pesan gagal umum. SDK-canceled repro terarah gagal sesuai mapping; helper3kasus berikut memakai cached Future pada fake clock lama, diperbaiki tester.runAsync tanpa mengubah init produksi. Provider kini memilih m5Cancelled hanya untuk canceled dan menginvalidasi kandidat sementara sebelum retry; akun tujuan/consent tersimpan dipertahankan. Focused5PASS33s; regresi host43PASS97s (termasuk5yang sama, bukan48kasus). Analyzer masih berjalan; native/build/deploy belum. Kedua perangkat terdeteksi, manual tetap dijeda/kontrol perangkat belum dimulai. Tidak memilih akun/unggah/restore/reset; M5 belum selesai/M6 tidak dimulai. Detail M5_GOOGLE_CANCEL_C25.md.

**D-MAN01 PARTIAL/temuan C25 manual17Oktober2026:** pemilih akun Google terbuka dan pengguna membatalkannya. Status kembali berupa Operasi belum berhasil. Periksa izin, koneksi, atau masuk kembali melalui PIN, sehingga feedback pembatalan gagal. Pengguna membaca3baris jadwal belum terjadwal; ini tidak membuktikan kontrol akun tersembunyi atau koneksi OAuth. Identitas/izin/upload/API belum dipilih/dibuktikan. Manual dijeda; reproduksi SDK-canceled dan kandidat akun lama sedang diuji pada host, belum perubahan/deploy aplikasi. Kontrol perangkat otomatis nonaktif sampai antrean scoped berikut; M5 belum selesai/M6 tidak dimulai.

**N-MAN08 PASS manual dilaporkan pengguna17Oktober2026:** baseline notifikasi masih ada pada panel setelah unlock; Off/Simpan menampilkan disimpan, warningstok2/min5 tetap dan notifikasi hilang setelah sekitar10detik tanpa dihapus manual. Tambahan pengguna: izin notifikasi layar kunci kasir_app tests aktif. Ini keterangan izin, bukan bukti konten lockscreen terlihat; N-MAN07 tetap UNVERIFIED/cause unknown. Notifikasi aplikasi kini Off berdasarkan alur manual. N-MAN01–06/08 PASS hanya scope dilaporkan; cold/reboot/Doze/expiry/threshold-rearm fisik tidak diasumsikan. Berikut D-MAN01 buka lalu batalkan pemilih akun Google, laporkan status aktual tanpa identitas akun. Kontrol otomatis nonaktif; M5 belum selesai/M6 tidak dimulai.

**N-MAN07 OBSERVASI manual17Oktober2026:** pengguna memilih Notifikasi tidak terlihat pada layar terkunci. Tampilan/isi lockscreen aplikasi tetap UNVERIFIED (tidak ada konten untuk diperiksa), bukan PASS privacy/FAIL aplikasi atau bukti penyebab pengaturan OEM. Tidak mengubah kebijakan layar kunci. Delivery/shade N-MAN02/06 dan warm PIN N-MAN03/04 tetap PASS pada scope sebelumnya. Berikut N-MAN08: pastikan notifikasi masih ada di panel setelah unlock, lalu Off/Simpan membatalkannya tanpa menghilangkan warning2/min5. Jika baseline notifikasi sudah tidak ada, stop dan laporkan tanpa menganggap cancel lulus. Kontrol otomatis nonaktif; M5 belum selesai/M6 tidak dimulai.

**N-MAN06 PASS manual dilaporkan pengguna17Oktober2026:** Off/Simpan selesai dengan pesan disimpan dan warningstok2/min5 tetap; On/Simpan kembali selesai dan satu notifikasi generik baru terlihat, pengingat5hari. Izin/PIN hanya kondisional bila diminta, tidak menyimpulkan dialog baru benar-benar muncul. Bukti toggle opt-in/delivery, bukan physical threshold recovery/rearm atau cancel pending notification (sebelum Off tidak ada notifikasi). Berikut N-MAN07 periksa notifikasi pada layar terkunci tanpa mengubah pengaturan sistem; lalu cancel melalui switch Off dengan notif masih pending. Kontrol otomatis nonaktif; M5 belum selesai/M6 tidak dimulai.

**N-MAN05 PASS manual dilaporkan pengguna17Oktober2026:** Muat awal dua kali bergantian/tunggu sekitar10detik tanpa perubahan kondisi tidak memunculkan kembali notifikasi yang sudah diketuk. Bukti no-repost pada interval/skenario fisik Poco ini; bukan seluruh restart/Doze/reboot, threshold rearm atau notifikasi kedaluwarsa. Berikut N-MAN06 Off/Simpan lalu On/Simpan, periksa warning tetap dan satu notifikasi baru; jangan tap/hapus. Kontrol otomatis nonaktif; M5 belum selesai/M6 tidak dimulai.

**N-MAN04 PASS manual dilaporkan pengguna17Oktober2026:** PIN0001 setelah warm notification tap membuka halaman Peringatan persediaan; pengingat5hari/notifikasiOn/cardstok2/min5 sesuai dan tidak ada pesan gagal. Bukti unlock/isi halaman setelah gate, bukan cold launch/lockscreen atau dedup. Tidak ada Save/transaksi/perubahan pengaturan baru. Berikut N-MAN05: Muat awal dua kali bergantian tanpa perubahan kondisi, lalu cek notifikasi tidak muncul kembali. Kontrol otomatis tetap nonaktif; M5 belum selesai/M6 tidak dimulai.

**N-MAN03 PASS manual dilaporkan pengguna17Oktober2026:** Home lalu tap notifikasi Pengingat persediaan sekali membuka gate pengelolaan/PIN sebelum rincian barang terlihat; pengguna belum memasukkan PIN sesuai instruksi. Bukti warm/background notification tap menuju gate, bukan cold-start notification launch, unlock/isi halaman atau seluruh lockscreen. Berikut N-MAN04: PIN0001 lalu periksa halaman peringatan, pengaturan5hari/On, card2/min5 dan pesan/status aktual. Kontrol otomatis tetap nonaktif; M5 belum selesai/M6 tidak dimulai.

**N-MAN02 PASS manual dilaporkan pengguna17Oktober2026:** setelah instruksi diperjelas, pengguna memilih Izinkan pada dialog notifikasi aktif, masuk PIN bila diminta dan tidak Simpan ulang; menjawab ya untuk status Pengaturan disimpan/pemuatan selesai dan satu notifikasi Pengingat persediaan dengan isi Buka peringatan persediaan melalui PIN., tanpa nama barang/pelanggan/nominal hutang. Ini delivery/content single-event pada Poco berdasarkan laporan pengguna; bukan bukti grant melalui Settings sebelumnya, dedup lintas restart, lockscreen atau notification-tap PIN. Catatan dialog/PIN sebelumnya dipertahankan. Berikut N-MAN03 Home→tap notifikasi→gate sebelum rincian, belum memasukkan PIN. Kontrol otomatis tetap nonaktif; M5 belum selesai/M6 tidak dimulai.

**N-MAN02 belum selesai17Oktober2026:** pengguna melaporkan Simpan sekali memunculkan dialog izin Android dan halaman ditutup UI PIN; keputusan izin/hasil status/notifikasi belum dilaporkan. Tidak menyimpulkan grant Settings sebelumnya berhasil, bug aplikasi, atau PASS delivery. Instruksi diperjelas: pilih Izinkan pada dialog notifikasi aktif, masuk PIN0001 bila diminta, jangan Simpan ulang, lalu periksa teks status dan notifikasi generik. Kontrol otomatis perangkat tetap nonaktif; N-MAN01 PASS reported tetap.

**N-MAN01 PASS manual dilaporkan pengguna17Oktober2026:** pengguna menjawab ya untuk switch notifikasi On/Simpan sekali→dialog izin Android ditolak→pesan inline Izin belum diberikan. Peringatan di dalam aplikasi tetap tersedia., pemuatan berhenti dan low-stock card2/min5 tetap. PIN dimasukkan bila diminta; tidak mengklaim PIN benar-benar diminta dari instruksi kondisional. Ini bukti manual denial/feedback/in-app warning, bukan otomatis/OS delivery/tap/DB audit baru. Kontrol otomatis tetap nonaktif. Berikut N-MAN02: izinkan notifikasi paket uji melalui Settings Android, kembali/PIN dan Simpan, periksa status serta notifikasi generik tanpa mengetuknya. M5 belum selesai/M6 tidak dimulai.

**Dilanjutkan atas permintaan pengguna17Oktober2026:** ADB/flutter devices mendeteksi Poco7f0edea0/model24069PC21G/API36; hash APK integration cocok C24 cdbefe1e..., POST_NOTIFICATIONS granted=false tanpa USER_SET/USER_FIXED. Pemeriksaan hanya baca, tanpa launch/install/reset/DB open/tes ulang. N-MAN01 diajukan kembali untuk interaksi manusia; hasil belum ada, bukan PASS/FAIL. Kontrol otomatis tetap nonaktif. DV tidak terdaftar ADB pada pemeriksaan ini; tidak dihubungkan/diubah. Sisa notifikasi, real Drive, closing; M5 belum selesai/M6 tidak dimulai.

**Jeda manual atas permintaan pengguna17Oktober2026:** pengguna pergi bekerja. N-MAN01 (penolakan izin notifikasi) belum dilaporkan/dikerjakan; jangan mencatat PASS/FAIL atau mengasumsikan switch/izin berubah. Pengujian dan kontrol otomatis perangkat tidak aktif. Lanjut hanya setelah pengguna siap, mulai dengan memastikan ketersediaan Poco dan kondisi aktual, lalu N-MAN01; jangan ulang restore/reset/tes yang sudah lulus tanpa alasan. Sisa notifikasi, real Drive, closing; original fixture APK v6 masih tersimpan/pemulihan penutup pending. M5 belum selesai/M6 tidak dimulai.

**C24 selesai pada cakupan perbaikan17Oktober2026:** ikon release hilang direpro invalid_icon lalu initPASS Poco/DV; keep.xml dan gate APK mencegah pengulangan. Host10PASS15s, analyzerbersih, ordinary/fixture/bridge verified; ordinary tidak dipasang. Strict install before/after masing-masing1PASS3s: semua tabel+3arsip identik. Actual post_restore audit1PASS: integrity/FK/cipher/reconcile, 23business hashes/2receipts/keuangan-stok, autentikasi3arsip termasuk safety pre-swap/profil+fullqueue, logo dan reset device defaults/Drive PASS; setup error null setelah startup produksi tanpa SQL repair/reset/restore ulang. Ordinary/default/public2exports unchanged pada checkpoint. DV priorAPK dan awake1/900000/0 restored/readback. B17/18 tetap PASS reportedmanual. Kontrol otomatis Poco berhenti; N-MAN01 deny notification berikutnya. Sisa3kelompok: notifikasi, real Drive, closing. M5 belum selesai/M6 tidak dimulai. Detail [C24](M5_NOTIFICATION_RELEASE_C24.md).**

**C24 ditemukan17Oktober2026: audit post_restore1FAIL pada m5PeripheralSetupFailed. Repro release Poco mengembalikan invalid_icon; ikon notifikasi terbuang shrinker, ordinary/campaign byte hashes probe tidak berubah. Perbaikan keep resource, gate APK dan pemulihan status startup sedang diuji. Keuangan/stok/23business hashes sebelum assertion cocok, tetapi safety archive belum diaudit. Manual B17/18 PASS reported tetap; manual dijeda, M5 belum selesai/M6 tidak dimulai. Detail M5_NOTIFICATION_RELEASE_C24.md.**

**B-MAN17/18 PASS manual dilaporkan pengguna17Oktober2026: Printer tersimpan kosong setelah restore; notifikasi persediaan Off/pengingat5hari dan in-app low-stock card2/min5 tetap berfungsi. Ini bukti UI reset/aplikasi tanpa notifikasi, bukan permission denial/OS delivery atau integritas safety. Manual dijeda untuk native post_restore audit (hard-scoped existing DB, no reseed/reset, PIN fixture adds one expected verification audit, current recovery stays entirely inside device process). Formatter/analyzer first helper static-reference error corrected; finalNoissues6,1s. Native audit active, no result yet. M5 unfinished/M6 not started.**

**B-MAN15/16 PASS manual dilaporkan pengguna17Oktober2026: katalog setelah restore menampilkan3 kartu schema8/IDR dengan satu timestamp baru sekitar restore; bagian Google Drive hanya pilihan akun tanpa akun tujuan/upload/disconnect/automatic switch. Ini bukti UI katalog/disconnected controls, bukan dekripsi safety archive atau OAuth nyata/izin sistem. Berikut B-MAN17 saved printer reset dan B-MAN18 notifikasi Off/in-app low-stock warning; jangan menghubungkan/cetak/aktifkan notifikasi dulu. Native audit post_restore masih pending. Kontrol otomatis nonaktif; M5 belum selesai/M6 tidak dimulai.**

**B-MAN13/14 PASS manual dilaporkan pengguna17Oktober2026: backup PIN0001 berhasil membuka Kelola; laporan Bulan ini/Semua pelanggan setelah restore sesuai sales42000/HPP36000/profit6000/pay22000/debt20000/count2/cancel0, physicalstock18/expired0/inventoryValue150000. Bukti UI laporan/PIN, bukan audit full ledger/safety-file. Berikut B-MAN15 daftar local backup expected3 (2lama+calon safety baru) dan B-MAN16 Drive disconnected UI; jangan membuat backup baru atau menghubungkan Google. Native safety/digests/sanitization tetap pending. M5 belum selesai/M6 tidak dimulai; otomatis HP tetap nonaktif.**

**B-MAN12 PASS manual dilaporkan pengguna17Oktober2026: actual restore pada kasir_app tests dikonfirmasi sekali; pesan Pemulihan selesai/Gunakan PIN dari backup muncul dan membuka Kelola meminta PIN lagi. Ini bukti hasil UI/PIN gate, bukan audit safety archive atau rekonsiliasi penuh. Berikut B-MAN13/14 unlock PIN fixture dan laporan setelah restore (42000sales/36000HPP/6000profit/22000paid/20000debt/2sales/0reversal; stock18/expired0/value150000). Safety/printer/Drive/alerts sanitation serta audit post_restore masih pending. Kontrol otomatis nonaktif; jangan memakai pre-restore all-table equality atau old2backup/selected-printer assertions. M5 belum selesai/M6 tidak dimulai.**

**B-MAN11 PASS manual dilaporkan pengguna17Oktober2026: centang persetujuan→Pulihkan backup→dialog final→Batal menutup dialog, preview tetap tanpa pesan pemulihan selesai; hapus centang membuat tombol nonaktif. Ini bukti UI cancel/guard, bukan restore atau audit DB. Berikut B-MAN12 konfirmasi actual restore sekali pada kasir_app tests dari _02 yang sudah tervalidasi, kemudian observasi pesan/halaman dan PIN gate sebelum memasukkan PIN. Tidak ada kontrol otomatis/recovery value capture. Safety backup dan rekonsiliasi aktual tetap menunggu bukti; M5 belum selesai/M6 tidak dimulai.**

**B-MAN10 retry PASS manual dilaporkan pengguna17Oktober2026: salin seluruh kode tersimpan secara pribadi/Tempel ke input arsip _02 menghasilkan status arsip terautentikasi/data tervalidasi dan ringkasan toko sintetis/2barang/2penjualan/schema8/IDR/AsiaJakarta sesuai. Percobaan pertama tetap tercatat ditolak; tepat penyebab input awal tidak diobservasi, bukan bukti arsip rusak. Nilai recovery tidak disalin ke repo/log, tidak ada perintah perangkat otomatis. Ini bukti validasi/pratinjau reported, belum restore. Berikut B-MAN11 cancel dialog konfirmasi restore dan uncheck persetujuan; sisa4kelompok manual masih berjalan. M5 belum selesai/M6 tidak dimulai.**

**B-MAN10 klarifikasi17Oktober2026: pengguna mengidentifikasi bagian recovery backup melalui teks bantuan yang membedakannya dari PIN/recovery PIN. Bagian sumber sesuai, tetapi kelengkapan/identitas nilai dengan arsip belum terbukti. Berikut retry memakai Pilih semua/Salin dari Tampilkan kode tersimpan lalu Tempel ke input validasi arsip _02, tanpa generate/konfirmasi kode baru. Tidak menyalin nilai ke chat/repo/log, tidak ada kontrol otomatis HP. Positive validation/restore masih belum lulus.**

**B-MAN10 belum lulus17Oktober2026: pengguna mencoba nilai yang dianggap recovery lalu Validasi arsip, tetapi pesan penolakan tetap muncul. Pengguna mengirim sebuah nilai di chat; nilainya sengaja tidak disalin ke repository/evidence/log. Sumber dan kelengkapan input belum dikonfirmasi; jangan menyimpulkan arsip rusak, key hilang, atau aplikasi gagal mendekripsi kode yang benar. Source mensyaratkan64hex setelah whitespace/hyphen dihapus. C23 real-archive regression memakai create(code: fixture) tanpa confirmRecovery sehingga tidak merotasi master manual. Diminta klarifikasi sumber salinan saja; tidak ada input/perintah perangkat otomatis. Jangan siapkan kode baru atau restore. Sisa4kelompok manual tetap; M5 belum selesai/M6 tidak dimulai.**

**B-MAN09R PASS manual dilaporkan pengguna17Oktober2026: input recovery dummy terlihat biasa pada paket uji; validasi kode salah menampilkan penolakan arsip yang diminta tanpa preview tervalidasi/pemuatan macet. C23-A feedback dan fixture visibility tervalidasi fisik pada Poco dalam skenario ini; initial generic feedback tetap FAIL historis. Tidak mengumpulkan kode asli atau menganggap restore sudah lulus. Berikut B-MAN10 kode recovery asli dari salinan pribadi untuk validasi/pratinjau saja. Kontrol otomatis perangkat tetap nonaktif. Sisa4kelompok manual: kode benar/restore, notifikasi, real Drive, closing; M5 belum selesai/M6 tidak dimulai.**

**C23 siap retest manual17Oktober2026:** pesan penolakan validasi arsip diperjelas dan preview lama diinvalidasi sebelum retry; recovery inputs terlihat hanya paket uji sesuai permintaan (ordinary masked/PIN gate tetap). Windows22PASS65s; flag-visibility same-case1PASS5s; controlled input same-case1PASS7s; analyzer terbaruNoissues9,5s. Poco13settings+1realarchive PASS59s/16s; DV13+1PASS160s/25s, awake restored/readback. Build ordinary/fixture/bridge universal verifikasi PASS; hanya C23 fixture SHAfba00b55... terpasang Poco. Original strict after FAIL tetap disimpan:4metadata tables berubah di interval pengguna membuka/PIN. Probe1PASS2s membuktikan2management_verified append, credential secrets unchanged/only attempt time, alert gen35→38; semua tabel lain sama. Fresh strict same-C23 roundtrip nonce1792191568561 sebelum/sesudah1PASS3s masing-masing: seluruh tabel+2private archive digests sama, ordinary/default/public2exports unchanged. Ini interval baru, bukan klaim equality interval lama. Startup sendiri482ms/PID471/banner/0marker PASS. Kontrol otomatis dihentikan; B-MAN09R menunggu retry kode dummy dengan input terlihat/status penolakan; kode asli/restore belum. Lima kelompok manual masih tersisa; M5 belum selesai/M6 tidak dimulai. Detail M5_ARCHIVE_REJECTION_C23.md.

**C23 preservation checkpoint17Oktober2026:** host22PASS/fixture visibility1PASS/controlled input1PASS/analyzerNoissues24,3s; Poco13+1PASS/DV13+1PASS awake restored; release artifacts054951 verified. C23 fixture fba00b55... installed, but original before031614→after055222 strict all-table audit FAIL: only alert_state/audit_log/m5_store/management_credentials differ; financial/stock/other tables identical. User explicitly reports opening app/entering PIN during interval. Do not label all-table preservation PASS or erase activity. Metadata-only probe is checking exact changes via counterfactual hashes in memory, no secret output or SQL writes; initial helper used audit time instead of pre-KDF attempt time and failed, now timing-aware retry active. Original baseline/failure retained. Public2 export files original SHA/ordinary endpoints unchanged so far. Manual paused, not yet handed back. Fresh strict quiescent roundtrip planned only after metadata probe PASS. M5 unfinished/M6 not started. Details M5_ARCHIVE_REJECTION_C23.md.

**B-MAN09 PARTIAL/temuan C23,17Oktober2026: pengguna mengonfirmasi input empat kelompok16huruf a sesuai contoh, bukan literal SALAH. Setelah Validasi arsip, delay singkat dan pesan umum Operasi belum berhasil. Periksa izin, koneksi, atau masuk kembali melalui PIN terlihat di atas. Bukan tidak ada feedback; penyebab persis percobaan Poco belum diobservasi. Host2FAIL mereproduksi mapping PlatformException(authentication_failed/platform_io_failed) menjadi m5OperationFailed. Perbaikan+repro native sedang dikerjakan, belum deploy. Pengguna meminta input recovery terlihat khusus pengujian; implementasi akan dibatasi KASIR_INTEGRATION_TEST, ordinary tetap masked. Manual dijeda; jangan input recovery asli/restore selama antrean otomatis. Tidak ada kode recovery asli dikumpulkan. M5 belum selesai/M6 tidak dimulai.**

**B-MAN08 PASS manual dilaporkan pengguna17Oktober2026: memilih Pilih arsip dari berkas lalu membatalkan pemilih Android menghasilkan teks Dibatalkan dan kedua kartu backup tetap. Tidak memilih/memvalidasi/memulihkan arsip; tidak ada bukti restore dari pembatalan. Berikut B-MAN09 impor ekspor _02 dan validasi dengan kode salah yang berformat64hex; hasil penolakan/pesan aktual menunggu. Kontrol otomatis perangkat tetap nonaktif; M5 berlangsung/M6 tidak dimulai.**

**B-MAN07 PASS manual dilaporkan pengguna17Oktober2026: setelah Lanjut, pemilih Android memprefill M5_poco_keyboard_20261017_02.kasirbackup tanpa mengetik ulang; pengguna menyimpan ke Download, teks status Berkas ekspor ditulis dan diverifikasi kembali muncul dan kedua kartu backup tetap. Tidak ada laporan nama bentrok/overwrite. Ini bukti UI/SAF reported, bukan pemeriksaan hash independen berkas _02 atau restore. C22 app-dialog keyboard dan prefill/ekspor tervalidasi manual pada Poco dalam skenario ini; tidak mengklaim layout rename DocumentsUI sistem telah diubah. Berikut B-MAN08 cancel pemilih arsip restore; kontrol otomatis perangkat tetap nonaktif. M5 belum selesai/M6 tidak dimulai.**

**B-MAN06 PASS manual dilaporkan pengguna17Oktober2026: pada dialog Nama berkas ekspor baru di Poco, nama M5_poco_keyboard_20261017_02 tetap terlihat di atas keyboard yang terbuka tanpa menutup keyboard. Bukti terbatas pada dialog aplikasi/langkah ini; bukan perbaikan DocumentsUI sistem atau bukti SAF Save baru/restore. B-MAN07 berikut: Lanjut, periksa prefill ekstensi .kasirbackup, simpan ke Download memakai nama baru tanpa menimpa, periksa teks status verifikasi/kedua kartu tetap. Kontrol otomatis perangkat tetap dihentikan; M5 berlangsung/M6 tidak dimulai.**

**C21+C22 update terverifikasi17Oktober2026:** dialog nama ekspor aplikasi sebelum Android picker dan status/progress backup tetap terlihat sudah dipasang hanya pada paket uji Poco. Windows19PASS54s/JVM11PASS/analyzerNoissues11s/Poco native10PASS1:00/DV10PASS2:12; DV awake restored/readback1/900000/0. Build ordinary/fixture/bridge universal terverifikasi; ordinary tidak dipasang. Audit post_backup sebelum/sesudah masing-masing1PASS3s: semua fingerprint tabel dan SHA dua arsip sama, integrity/FK/fakta2sale/stok/print/default+ordinary hash PASS; ekspor publik SHA tetap2bd806ac... Startup release layar sendiri terlihat/PID676/0marker. Keyboard fisik C22 BELUM diuji, B-MAN06 menunggu nama di dialog aplikasi terlihat di atas keyboard tanpa menutupnya; berhenti sebelum Lanjut. Kontrol otomatis Poco dihentikan. Restore/alerts/Drive nyata/closing masih pending; M5 belum selesai/M6 tidak dimulai. Bukti: M5_EXPORT_FILENAME_C22.md.

**C22 compact layout checkpoint17Oktober:** nama ekspor sekarang di dialog aplikasi/PIN gate sebelum Android picker; source tidak mengubah sistem. Clipping dialog baru ditemukan di native dan diperbaiki (helper terpisah/action Lanjut). Retest bersih Windows19PASS54s/analyzerNoissues11s/Poco native10PASS1:00; JVM11PASS, 517key/244ID. Private sebelum update:2arsip SHA cocok katalog, fakta finansial/stok2sales/integrity/legacy/ordinary PASS. Berkas ekspor publik ditemukan/hash awal dicatat. DV10/build sedang berjalan; belum deploy ke Poco atau menganggap keyboard fisik lulus. C21+C22 digabung dalam update aman, manual dijeda. B-MAN05 ekspor PASS reported; restore/alerts/Drive/closing/M6 belum selesai/dimulai sesuai tahap. Detail M5_EXPORT_FILENAME_C22.md.

**B-MAN05 PASS manual17Oktober2026; C22 nama ekspor:** pengguna mengonfirmasi SAF Save/teks berkas ditulis dan diverifikasi kembali/dua kartu tetap; berkas diberi nama yang disarankan. Nama pada picker Android tertutup keyboard menurut laporan pengguna, harus menutup keyboard berulang untuk melihat input. Source memakai ACTION_CREATE_DOCUMENT milik Android; penyebab layout internal OEM belum ditrace. Implementasi app-side: dialog nama sebelum picker, keyboard-aware/PIN-gated, nama sebagai EXTRA_TITLE bukan path. Host awal1PASS untuk IME/PIN/payload; kasus before pertama terhalang pumpAndSettle/busy helper, bukan repro bug Android. Regresi host/JVM berjalan; belum deploy Poco. Manual dijeda untuk update terisolasi C21+C22 dan audit metadata/dua arsip. Tidak mereset/menghapus data; M6 tidak dimulai.

**C21 checkpoint17Oktober:** manual B-MAN03 status backup dan B-MAN04 cancel ekspor PASS reported. Klarifikasi expectation dialog berarti posisi pesan awal pada Poco tidak terbukti bermasalah; repro scroll otomatis tetap1FAIL→perbaikan source layout. Host16PASS44s/focused kasus sama1PASS4s/analyzerNoissues7s, nativeDV9PASS1:55; awake restored/readback. Build release hanya di komputer berjalan; belum deploy/control Poco. B-MAN05 menunggu ekspor berkas nyata ke Download/nama baru dan konfirmasi teks inline verifikasi, bukan dialog. Dua backup dipertahankan; SAF restore/alerts/Drive/closing belum selesai. Detail M5_BACKUP_FEEDBACK_C21.md; M6 tidak dimulai.

**Klarifikasi B-MAN03 + B-MAN04 PASS manual17Oktober2026:** pengguna mengonfirmasi cancel ekspor menghasilkan teks Dibatalkan (bukan sukses) dan dua kartu tetap. Pengguna menjelaskan semula mengira pesan backup berupa dialog; pesan inline mungkin sudah ada tetapi belum dibaca. Instruksi sebelumnya kurang tegas. Temuan manual tidak membuktikan pesan tidak muncul/proses backup gagal atau viewport awal offscreen. Catatan C21 direvisi: perbaikan visibilitas berdasarkan repro layout otomatis scroll, bukan diagnosis pasti kejadian manual. Host16PASS44s + focused1PASS4s (kasus sama), analyzer No issues7s; native DV berjalan, source belum deploy Poco. B-MAN05 kini diminta ekspor backup teratas ke Download dengan nama baru, cek teks status verifikasi ekspor; hasil pending. Tidak ada kontrol otomatis Poco, M5 berjalan/M6 tidak dimulai.

**B-MAN03 create/status PASS manual reported17Oktober2026; C21 feedback UI terbukti:** pengguna menemukan pesan Backup lokal tervalidasi tersedia setelah menggulir paling atas. Dua kartu backup tetap dipertahankan (klik kedua dilaporkan tidak sengaja); status UI/create reported bukan bukti ekspor/restore. C21: status/progress di header ListView terlepas dari viewport aksi, direproduksi1FAIL widget. Source layout diperbaiki dengan status/progress tetap terlihat di dalam PIN gate; regresi host berjalan, belum deploy Poco. B-MAN04 diminta: Ekspor salah satu kartu lalu Batal pemilih Android/PIN ulang bila perlu, expected Dibatalkan di atas/kedua kartu tetap; hasil pending. Tidak ada kontrol otomatis Poco; M5 berjalan/M6 tidak dimulai.

**B-MAN03 PARTIAL manual17Oktober2026:** pengguna melaporkan kartu backup berisi ID, waktu/schema8/IDR muncul; tombol Buat backup lokal tertekan kedua kali secara tidak sengaja sehingga total dua backup. Pesan sukses belum terlihat. Jangan simpulkan backup gagal atau data keuangan ganda dari dua kartu; dua aksi create terpisah dilaporkan, integritas/ekspor/restore manual belum dibuktikan. Source menaruh s.message di atas ListView; diminta gulir paling atas tanpa membuat backup lagi untuk memastikan pesan ada/offscreen atau memang tidak muncul. Kedua arsip dipertahankan. Tidak ada kontrol otomatis Poco; M5 berjalan/M6 tidak dimulai.

**B-MAN02 PASS manual reported17Oktober2026:** pengguna mengonfirmasi kode recovery existing dapat ditampilkan, salinan pribadi disimpan di luar Poco, lalu disembunyikan dan tidak terlihat lagi. Tidak menerima/menyimpan nilai kode atau screenshot. Ini bukti reveal/private-copy/hide reported, bukan hasil restore atau backup. B-MAN03 diminta: Buat backup lokal sekali, tunggu selesai; expected pesan Backup lokal tervalidasi tersedia dan kartu baru schema8/IDR/waktu. Hasil pending, belum ekspor/restore/Google. Tidak ada kontrol otomatis perangkat; M5 berjalan/M6 tidak dimulai.

**B-MAN01 PASS status manual17Oktober2026:** pengguna membaca Kode recovery backup sudah disiapkan. Kode existing dipertahankan; tidak merotasi/mengganti hanya karena database acceptance baru. Ini bukti status UI, belum bukti pengguna memegang kode/backup atau restore berhasil. B-MAN02 diminta: Tampilkan kode tersimpan, simpan pribadi di luar Poco, Sembunyikan kode pemulihan; laporkan hanya keberhasilan tanpa kode/screenshot rahasia. Hasil pending; belum buat arsip/Google. Tidak ada kontrol otomatis Poco, M5 berjalan/M6 tidak dimulai.

**P-MAN29 PASS manual reported17Oktober2026:** pengguna mengonfirmasi tidak ada permintaan PIN berulang pada dua percobaan paired setelah denial; izin Nearby dipulihkan Allow dan daftar Bluetooth kembali muncul. C20 berstatus fixed/automated+manual validated pada jalur Poco tersebut; P-MAN28 FAIL historis dipertahankan. Ini bukan klaim seluruh model/izin OEM lulus. Tidak ada cetak atau kontrol otomatis. Langkah B-MAN01 diminta: buka Backup & Google Drive, laporkan status recovery required/configured sebelum membuat atau merotasi kode; hasil pending. SAF/restore/notifikasi/Drive dan closing M5 masih tersisa; M6 tidak dimulai.

**P-MAN29 sebagian teramati, dicatat17Oktober2026:** pengguna menekan Perangkat berpasangan dua kali dan melaporkan tidak ada aksi selain pesan Izin Bluetooth belum diberikan; profil RPP02N tetap pada Printer tersimpan. Pesan denial sesuai expected, profil lokal tersimpan bukan hasil enumeration Bluetooth. Tidak menyimpulkan loop PIN sudah hilang dari kalimat tidak terjadi apa-apa; konfirmasi eksplisit no-repeat-PIN dan tahap4 regrant/list diminta. Full retest C20 masih PENDING, izin Allow perlu dipulihkan. Tidak ada kontrol otomatis Poco atau cetak; M5 berlanjut/M6 tidak dimulai.

**C20 update selesai17Oktober — retest manual belum:** loop PIN pada penolakan izin P-MAN28 tetap tercatat FAIL historis. Guard prompt native dan feedback printer telah diperbaiki tanpa melonggarkan PIN: Windows15PASS42s/JVM3+arsip6/Poco native8PASS51s/DV8PASS1:44/analyzer bersih. DV awake pulih/readback1/900000/0. Release ordinary+fixture/bridge build terverifikasi (min24,3ABI,16KiB,lisensi,sertifikat sama); hanya fixture C20 dipasang Poco. Audit post_printer sebelum/sesudah masing-masing1PASS3s, seluruh digest tabel sama: dua nomor struk berbeda, sale42000/HPP36000/payment22000/debt20000/stok18/value150000/jobs sesuai; legacy default hash baseline dan ordinary hash endpoint sama. Ini dua fase satu kasus audit, bukan dua fitur unik atau restore backup. Startup fixturePID28792/banner terlihat/0marker pada buffer yang diperiksa. P-MAN29 kini menunggu uji OEM denial→retry→regrant, tanpa cetak; kontrol otomatis Poco dihentikan. OriginalAPK6/cleanup logo/closing akhir/SAF/alerts/Drive tetap pending; M6 tidak dimulai. Rincian: M5_PERMISSION_FIX_C20.md.

**P-MAN27 PASS manual, dicatat17Oktober2026:** pengguna menjawab ya: Kasir terbuka normal saat Bluetooth mati tanpa menambah barang/penjualan; Bluetooth dipulihkan ON, RPP02N dihubungkan eksplisit dan status connected tanpa cetak otomatis. Pemulihan Bluetooth ON terkonfirmasi pengguna; bukti terbatas pada UI/jendela observasi tersebut, bukan checkout baru atau audit SQL. P-MAN28 diminta: pengguna menolak izin Perangkat di sekitar hanya pada kasir_app tests, mencoba Perangkat berpasangan dan melaporkan pesan/kelangsungan UI. Hasil belum ada; izin perlu dipulihkan sesudah uji. Tidak ada kontrol otomatis perangkat, M5 berjalan/M6 tidak dimulai.

**P-MAN26 PASS manual, dicatat17Oktober2026:** pengguna menjawab ya untuk Bluetooth Poco mati: Periksa koneksi menampilkan pesan Bluetooth mati dan pemuatan berhenti. Ini bukti UI pada jalur tersebut, bukan checkout atau seluruh error Bluetooth. P-MAN27 diminta: buka Kasir saat Bluetooth masih mati tanpa perubahan keranjang/penjualan, lalu pulihkan Bluetooth ON dan hubungkan RPP02N secara eksplisit; cek connected tanpa cetak otomatis. Hasil kasir/pemulihan ON/reconnect masih pending. Tidak ada kontrol otomatis perangkat; audit SQL/SAF/notifikasi/Drive dan penutupan tetap tersisa, M6 tidak dimulai.

**P-MAN25 PASS manual, dicatat17Oktober2026:** pengguna menjawab ya untuk pembatalan discovery: pencarian berhenti, indikator pemuatan hilang dan tombol Perangkat berpasangan dapat ditekan kembali. Tidak menyimpulkan fresh pairing, timeout scan atau semua izin Android lulus. Pengguna menegaskan ya berarti seluruh kondisi pertanyaan sesuai; detail berbeda akan dijelaskan. P-MAN26 diminta: Bluetooth Poco dimatikan oleh pengguna, pilih profil RPP02N lalu Periksa koneksi; expected pesan Bluetooth mati dan pemuatan berhenti. Hasil pending; tidak mencetak/tidak ada kontrol otomatis perangkat. Bluetooth perlu diaktifkan kembali sesudah skenario ini. M5 tetap berlangsung; M6 tidak dimulai.

**Lanjutan dicatat 17 Oktober 2026 — P-MAN23/24 PASS manual dilaporkan pengguna:** laporan sesudah pemulihan cetak menunjukkan penjualan 42.000, HPP 36.000, laba kotor 6.000, pembayaran 22.000, piutang 20.000, dua penjualan dan nol pembatalan; stok gabungan 18 (16 utama + 2 sekunder), kedaluwarsa 0, nilai persediaan 150.000. Tanggal/jam observasi tidak dikarang; ini pencatatan jawaban pengguna pada rangkaian sebelumnya, bukan audit SQL otomatis. Perbandingan dua nomor struk, audit akhir/preservasi, backup SAF/restore, notifikasi dan Drive nyata masih belum selesai. P-MAN25 diminta: Cari perangkat lalu Batal selagi scan; verifikasi pemuatan berakhir dan tombol Perangkat berpasangan dapat dipakai lagi, tanpa mencetak. Hasil pending. Tidak ada kontrol otomatis Poco; M6 tidak dimulai.

**P-MAN22 recovery SALINAN PASS manual:** retail12000/paid12000/debt0/noGrosir/noHPP paper matches current screen number after reconnect; not a new financial sale. P-MAN23/24 aggregate42000/36000/6000/22000/20000/count2 and inventory18/150000 pending. Distinct old/new receipt numbers still require actual history/SQL comparison.

**R12-003/006 P-MAN21 PASS reported reconnect/no auto-print:** power-on+explicit Connect observed without new automatic receipt. P-MAN22 deliberate recovery copy of12000 retail sale pending; distinct-number and financial/stock audit still separate. No automatic retry success inferred.

**R12-003/M5-PRINT P-MAN20 PASS negative manual:** powered-off print shows Data belum terkirim and saved totals unchanged12000/12000/0. Not a successful paper send or crash/log-wide guarantee. P-MAN21 power-on/explicit reconnect/no auto-print pending; failed-job/financial SQL and unique-number verification still pending.

**P-MAN19 offline-printer checkout:** save/totals12000/12000/0 PASS reported while Iware off; user cannot compare old/new number, so distinct-number evidence remains UNVERIFIED pending history/SQL audit. Absence of literal printer-error text is not a general log/crash guarantee. P-MAN20 powered-off first-print failure/status result pending.

**P-MAN18 printer-off setup PASS reported:** physical printer off/new retail1×12000 cart confirmed. P-MAN19 full-paid checkout while off pending; no offline-print/failure outcome claimed from setup alone. Other SQL/report after second sale still pending.

**M5-PRINT conservation P-MAN16/17 PASS manual reports:** sales30000/HPP27000/profit3000/pay10000/debt20000/count1/cancel0/inventory19/0expired/value159000 confirmed after first-print retry/copy. Separate from SQL reconciliation. Next printer-off cashier prep12000 pending; failure/reconnect/offline checkout not yet verified.

**R12-006/005 P-MAN15 PASS physical copy:** user confirms one history SALINAN/same receipt fields and no HPP on paper. Explicit copy is distinct from blocked first-print retry. Report financial/inventory invariants P-MAN16/17 pending; no SQL assertion from paper alone. Other failure/permission/80mm/Drive scenarios remain separate.

**R12-006 P-MAN14 cancel-copy PASS manual:** no new paper/unchanged detail after cancel warning per user. P-MAN15 actual confirmed SALINAN/same receipt values/no HPP pending. Job/financial counts remain for SQL audit, not inferred from dialog alone.

**P-MAN13 history/HPP UI PASS manual:** one all-time synthetic30000 sale/detailHPP27000/paid10000/debt20000 reported after first-print retry. Not SQL count/reconciliation or stock proof. R12-006 P-MAN14 cancel copy dialog/no-paper test pending, actual SALINAN still not printed.

**R12-006/M5-PRINT P-MAN12 manual PASS:** completed first-print repeat produces no new paper/unchanged UI totals per user. Distinct from concurrent two-tap proof and SQL idempotence. P-MAN13 all-time history single sale/detail27000HPP/10000paid/20000debt pending; deliberate SALINAN test still not performed.

**R12-004/005 P-MAN11 PASS manual physical receipt:** logo/same receipt number/customer/grosir3×10000/30000/10000/20000 and readable complete18dot text confirmed. Font18/24/32 samples PASS reported at current58mm profile, not80mm/all devices. P-MAN12 first-print retry after completion/no new paper pending; copy and SQL financial invariants remain separate.

**P-MAN10 post-save receipt PASS manual reported:** saved receipt/customer/wholesale3×10000/30000/10000/20000 confirmed after instructed single Save. Financial database counts/HPP/stock/idempotence not reverified from UI alone. P-MAN11 actual18dot sale receipt/logo/debt paper pending; no copy printed yet.

**P-MAN09 partial-debt form PASS manual:** total30000/paid10000/debt20000 confirmed. P-MAN10 single Save sale and post-commit receipt fields requested, result pending; no persistence/HPP/stock/reprint claims from form alone. Font18 paper still pending.

**P-MAN08 PASS manual cart:** qty3/wholesale total30000 reported for synthetic M5 product;18dot profile instructed saved, actual paper18 pending. P-MAN09 partial-debt preview30000/10000/20000 with synthetic customer pending, no commit requested yet. Receipt snapshots/copy/financial reconciliation not marked complete from cart/form.

**R12-004 P-MAN07 font32 PASS manual:** larger text and complete digits/symbols reported on actual Iware58. Font24 baseline/logo paper also PASS on prior scopes. Font18 physical pending; next user prepares 18-dot profile and synthetic wholesale cart3×10000, no checkout requested yet. Other receipt/copy/failure/80mm remain unverified.

**R12-004/007 P-MAN06 physical logo PASS manual:** user confirms M5 logo and text on paper match at current58mm/default profile. Actual hardware baseline now includes synthetic-logo output, separate from automated raster tests. Logo50/75%, font32/18 and other models/80mm not implied. P-MAN07 font32 only-change/one print pending, no device automation.

**R12-004/007 P-MAN05 PASS manual:** user completes synthetic-logo selection/apply and sees monochrome M5 in preview. Initial trouble finding Preview resolved without code change; no UI failure/root cause inferred. PIN re-entry not explicitly reported. P-MAN06 physical logo+text on unchanged58mm profile pending; no printer/model/size beyond actual proof claimed.

**M5-PRINT/R12-002 C19 manual PASS:** user confirms saved RPP02N retained/selection active/Connected visible beside Connect after release update. Separate from Windows14/nativeDV7 and paper calibration PASS. Next R12-004/007: actual SAF synthetic logo import+preview pending; no logo paper proof yet. No device automation during manual.

**C19 update native selesai:** latest verified releasec8f08688… di Poco startupPASS. Native audit dua fase masing1PASS: all-table fingerprints unchanged, selected profile/printjob retained, financial0, olddefault+ordinary filehash sama baseline. P-MAN03 glyph/digit/€ PASS manual; P-MAN04 UI terbaru/profilpersist pending. Tidak ada reset/uninstall/ordinary deploy/print otomatis. Cleanup satu logo sintetis Download dan closing originalAPK6 masih pending.

**P-MAN03 dikonfirmasi:** pengguna memeriksa kertas yang sama dan menjawab ketiganya sesuai (UJI COBA/angka0/koma+€). **PASS manual reported cetak kalibrasi dasar** Poco+Iware/RPP02N58/384/203/margin8/8/shift0. Perbedaan transkripsi bukan bug karakter. Tidak memperluas ke logo/font/transaksi/copy/failure/80mm. Release C19 terbaru build verified; update+native audit preservasi Poco sedang berlangsung setelah pemberitahuan jeda manual, tanpa cetak/reset/ordinary deploy.

**M5-PRINT/R12-001–004 — fisik dasar:** pengguna melaporkan Cetak UJI COBA berhasil keluar pada Poco+Iware/RPP02N dengan profil58/384/203/margin8/8/shift0. **PASS manual reported untuk output dasar**. Kelengkapan judul/angka0/koma/simbol€ masih diminta verifikasi dari kertas karena transkripsi berbeda template; belum FAIL glyph atau PASS seluruh nominal. Profil adalah konfigurasi, bukan pengukuran DPI/lebar hardware. Wrap tidak otomatis clipping. Logo/struk transaksi/grosir/hutang/copy/failure/80mm belum dibuktikan oleh cetak kalibrasi ini.

**C19 native retest:** DV settingsUI **7PASS1:29**, Windows settings7+queue7 **14PASS**, analyzer No issues; fake peripheral, bukan paper/SPP tambahan. Awake restored. Koneksi Poco tetap bukti screenshot manual; cetak UJI COBA pending. Patch belum release/deploy Poco, M6 tidak dimulai.

**Manual M5 koneksi printer16Oktober:** screenshot pengguna menunjukkan Terhubung ke printer dengan alamat cocok RPP02N: **PASS manual/screenshot untuk status aplikasi** (R12-001–003/M5-PRINT), belum kertas. Cetak UJI COBA1x/inspeksi pending. C19 UI pemilihan/status direproduksi2FAIL→settings7+queue7=14PASS35s/analyzer No issues; native DV sedang diperiksa, patch belum dideploy Poco. Tidak menganggap semua skenario Bluetooth/cetak lulus.

**Manual M5 printer,16Oktober:** pengguna menyatakan RPP02N muncul pada daftar di Poco. R12-001–003/M5-PRINT: **PASS manual reported untuk visibility perangkat saja**; belum diketahui apakah lewat paired atau discovery, belum bukti permission/pairing/SPP/saved profile/paper. Uji Hubungkan/status berikutnya pending; tanpa kontrol otomatis HP. Bukti otomatis sebelumnya tetap terpisah di M5_TEST_REPORT, closing audit belum dilakukan.

**Handover19:18WIB:** latest release ordinary+fixture PASS package/min24/3ABI/native/16KiB/lisensi/signature; ordinary tidak dipasang. DV release startup PASS, defaultDB hash sama/originalAPK dan awake restored. Poco isolated release freshDB siap, startup syntheticUI PASS, ordinary hash sama. Default sandbox post-release belum terverifikasi sampai debug-bridge closing audit; originalAPK disimpan, pemulihan tertunda sampai manual selesai. Pengguna diminta mencari RPP02N; **belum ada hasil hardware/SAF/notifikasi/OAuth nyata**. Tidak ada kontrol otomatis Poco saat manual. Rincian M5_TEST_REPORT; checkpoint lama tetap histori/M6 tidak dimulai.

**Checkpoint M5 sesudah19:00 WIB,16Oktober:** Windows226PASS/2SKIP dan analyzer No issues; Poco KDF4PASS dan88domain SQLCipher unik PASS lintas run (bukan satu fullcleanrun), cipher3/backup1/checkout1/management1PASS. Lintas perangkat nyata DV→Poco1+1PASS/18digest/key independen/relock/safety, tanpa Google. Retry-budget16focusedPASS dan DB fixture guard3PASS. UI profil native helper retest, richer logo/reversal restore dan worker retry lintas PID sedang berjalan. Printer/kertas siap menurut pengguna; paper/SAF/notifikasi/OAuth nyata masih belum terverifikasi. M5 aktif/M6 tidak dimulai; histori di bawah dipertahankan, lihat M5_TEST_REPORT.

**Pembaruan M5 — 16 Oktober 2026 setelah reboot Realme:** modul M5 tersedia dalam file, validasi akhir masih berlangsung. SQLCipher domain Realme **88 PASS**, manual DB+sidecar unchanged dan original APK restored; DV backup WAL/concurrency1 PASS/migration faults5 PASS/worker lintas PID1 PASS. Profile ARM32 sebanding tersedia pada M5_TEST_REPORT. Implementasi dan bukti R12/R13/R14 diperbarui di matriks tanpa mengubah 244 ID. Printer kertas/OAuth Drive/ARM64 Poco/lintas perangkat belum terverifikasi; pending/aktif pada checkpoint lama di bawah adalah histori. Tidak memulai M6.

**Checkpoint M5 16Oktober ~06:17WIB:** Implementasi aktif0.5.0+7/schema8; WindowsM5combined30PASS/Noissuescheckpoint. Nativeawal4PASSsubset, revisiSQLCipher guarddireproduksi gagal karenaString1vsint1 danretestsekarangaktif; tidakmenganggaplatestnativePASS. Restorelease/generationdanbackendUI/Drive/schedulermasihdituntaskan. DVawake wajibrestoreledger; Poco/Realmebelumdiakses. Lihat M5_IMPLEMENTATION_REPORT untukrawfailure/delta/sisa. **M5 belumselesai; M6 tidakdimulai.**

| ID M5 | Persyaratan terbaru | Implementasi/bukti checkpoint | Status |
| --- | --- | --- | --- |
| M5-ENC | SQLCipher/key instalasi terpisah PIN/migrasi tervalidasi/recovery | EncryptedDatabase/DurablePromotion/schema8; native Realme88 PASS, Poco88 unik lintas run+KDF4+cipher3PASS, DV migration5 faults/restore4PASS; profile comparison M5_TEST_REPORT | Implemented/native ARM32+ARM64 pada cakupan teruji; universal ordinary/fixture/bridge package/min24/16KiB verified; ordinary not installed; physical power-loss/M6 signing outside evidence |
| M5-SUBMIT | Dua event pending/retry setelah commit/reopen tidak menggandakan fakta | test/support/m5_checkout_suite.dart; Windows1PASS/nativeDV1PASS; tepat1sale/HPP/stok/debt/history | PASS otomatis; physical doubletap tetap UNVERIFIED |
| M5-PRINT | Snapshot/postcommit/queue/ambiguity/layout/Bluetooth/calibration | Production SPP/queue/raster; Windows settings8+queue7=15PASS, Poco native settings8PASS51s, JVM permission gate3PASS; P-MAN01..28 and SQL post-printer audit1PASS3s, M5_PERMISSION_FIX_C20 | Physical58/logo/font18/24/32/wholesale-debt/retail/SALINAN/failure/reconnect/cancel PASS reported; P28 permission loop FAIL fixed and Poco OEM retest P29 PASS reported; 80mm/partial-write physical UNVERIFIED |
| M5-ALERT | Peringatan persediaan/batch/dedup/notifikasi/PIN | AlertService/AndroidStockNotifications/M5Runtime; host3PASS/headless plugin initialization; N-MAN01–08 reports in M5_POCO_MANUAL_TEST | Poco permission deny/allow, generic notification/tap PIN, no-spam/rearm/cancel PASS reported N01–06/08. N07 lockscreen notification not visible, so lockscreen content inspection UNVERIFIED; OEM/reboot/Doze limits remain |
| M5-BACKUP | Snapshot/portable authenticated archive/SAF/safety restore/recovery | BackupService/PortableArchive/SAF/DurablePromotion; WAL/concurrency/fault native; DV→Poco18digest; B-MAN01–18/local and D-MAN04–11/Drive manual+independent safety audits; C29 strict13archive preservation | Local export/keyboard/cancel/wrong-code/auth/restore/safety manual+native PASS scoped; real Drive roundtrip/manual+native5archive safety audit PASS. Current13local archives hashes verified/unchanged across C29 update; power-loss physical and closing original APK restoration pending |
| M5-DRIVE | Consent/appDataFolder/account/retention7/manual+auto21:00 | D-AUTO-LIVE01 real controlled headless8/retention7; D-MAN15a-c/16 and D-AUTO-ACCOUNT-B01 real B read-only; C30 host52/native7per device/strict13archive update | B0files, identity distinct from8A jobs, prior A file unavailable on B, disabled run guard PASS scoped; physical C30 labels PASS reported C30-MAN01; natural21/OS cancellation/reboot/Doze/other-origin/in-flight-account-change UNVERIFIED  C32 closing: host58/native2per device/build3/13archives authenticated/3-role data audit PASS; D-MAN17 disconnected native confirmed; exact original v6 restored, no M5 pending work at cleanup snapshot; see M5_FINAL_REPORT_20261019 for unverified limits. |

**M5 aktif — 16 Oktober 2026.** Instruksi pengguna terbaru mengotorisasi SQLCipher, printer, notifikasi, backup lokal/Drive dan restore. Acuan lengkap: [M5_REQUEST_20261016.md](M5_REQUEST_20261016.md). Pernyataan berhenti M4/M5 belum dimulai di bawah adalah histori. Implementasi/pemeriksaan M5 belum selesai. Checkpoint dan batas bukti: [M5_IMPLEMENTATION_REPORT.md](M5_IMPLEMENTATION_REPORT.md). M6 tetap di luar lingkup. Poco/Realme sedang digunakan pribadi; beri tahu sebelum pengujian. DV8910 diizinkan sementara tetap-awake untuk tes dengan snapshot/pemulihan pengaturan asli wajib.


**Finalisasi manual/penutup Realme — 16 Oktober 2026:** [Matriks actual dan batas bukti](REALME_C11_MANUAL_RESULTS_20261016.md). Manual Gboard/touch/uang/bahasa/Gudangpreview/PIN/checkout/piutang/laporan/riwayat/Home/lockscreen/TalkBack subset PASS reporteduser. Physicaldouble-submit tetap **BELUM TERVERIFIKASI** sesuai klarifikasi pengguna; receipt tunggal bukan proof dua tap diterima. Nama pelanggan huruf kecil valid, data tidak diubah.

| Persyaratan | Bukti penutup actual | Status dan batas |
| --- | --- | --- |
| Atomik/idempotensi checkout §8 | Windows1/nativeSQL1PASS concurrentrequest→sameID/onesale/payment; syntheticcashierUI2PASS cleanretest | PASS otomatis, bukan physicaldoubletap. RawUIUSD SemanticsHandleFAIL disimpan, penyebab tepat UNVERIFIED_CAUSE; pengulangan tanpa probe lulus tanpa perubahan app/assertion |
| Uang/HPP/piutang/stock/riwayat §7/10/M4 | Strictaudit schema7/FKclean/quickcheck/reconciled,2sale/4pay/4alloc;72000/54000/18000/46000/debt26000/stock14/value126000; olddebt26k/new0; draft1pcs12k | PASS otomatis1kasus/3pengulangan sukses. Digest15tabel identik sepanjang audit/regresi; bukan wholeDBhash/preservation ordinary/backuprestore |
| Input/localization/accessibility/lifecycle §4/18/19 | Manual reportedmatrix dan ownUIrelease draft1/12k, TalkBackfalse/font1,0 terverifikasi setelah pengguna selesai | PASS hanya skenario yang dicoba; automatic errorannounce/seluruhaccessibility/fontfisikbesar/offline-radio belum terverifikasi |
| Repository/isolasi/build | AnalyzeNoissues5,7s/audit367/287/244/vendor106/PythonAST3;221productionfiles unchanged. Native hanya runneraman; releasefixture hash sama sebelum/sesudah install-r; ordinaryabsent | PASS cakupanactual. Rawlint/fixturecaseFAIL diperbaiki helper, noappbusinesschanges; source/licensing/ABI releaseverified. Tidak mengulang full163baseline atau regresi Poco/DV/emulator; tidak memulai M5/M6 |

Semua histori hasil sebelumnya dipertahankan. Pemeriksaan tersedia selesai dengan batas bukti; tidak menandai seluruh acceptance aplikasi PASS. Detail rawfailure/retest/cleanup/logscope ada pada laporan ringkas dan verification.json.

**Koreksi16Oktober — double-submit fisik belum terverifikasi:** pengguna menjelaskan tap pertama Simpan sudah mengganti layar sebelum tap kedua; belum bukti kedua tap mengenai tombol/handler. Receipt tunggal/stok14/laporan2sales tetap reportedmanual sesuai cakupannya, bukan physicaldouble-submitPASS. TalkBack nonaktif/draft1barang12000 dikonfirmasi pengguna. Audit akhir DB/otomatis akan membedakan idempotensi layanan/UI sintetis dari bukti ketukan fisik. Histori sebelumnya dipertahankan dan dikoreksi checkpoint ini.

**Klarifikasi manual Realme16Oktober:** pengguna memastikan MV8YAQO0-7541C750 adalah baris di detail pelanggan lama, daftar aktif hanya1pelanggan. Temuan tambahan ditutup sebagai salah interpretasi nomor penjualan, tanpa patch/duplikasi teramati. TalkBack subset kasir/input/error/dialog/cancel PASS reportedmanual; pemulihan nonaktif/draft1barang12000 menunggu konfirmasi. Audit DB akhir dan restore APK fixture masih pending, bukan acceptance seluruh aplikasi/M5/M6.

**Manual TalkBack dialog Realme16Oktober:** “ya sesuai” untuk fokus/pembacaan dialog preview1000/Batal/saldo tetap26000. PASS reportedmanual pada rangkaian itu. Laporan tambahan MV8YAQO0-7541C750/sisa26000 perlu klarifikasi lokasi; bisa receipt.number dalam detail hutang menurut kode, belum bukti pelanggan tambahan/bug. Pemulihan TalkBack/finalDB belum selesai; jumlah otomatis tetap.

**Manual TalkBack input/error Realme16Oktober:** “ya” untuk Sebagian hutang/input0/Simpan → pesan nominal tidak valid dapat ditemukan/dibaca TalkBack, form tetap terbuka tanpa struk. PASS reportedmanual untuk input/validasi/error yang dapat difokuskan; bukan auto-announcement atau audit DB baru. Dialog preview/cancel1000 pelanggan lama berikutnya pending, tanpa pembayaran baru; pemulihan TalkBack dan finalintegrity belum selesai.

**Manual TalkBack kasir Realme16Oktober:** “ya” untuk aktivasi fisik dan fokus/pembacaan Cari barang/produk/tambah-kurang/total12000/Bayar. PASS reportedmanual pada label dan fokus tersebut; bukan seluruh TalkBack/form/error/dialog. Berikutnya input0 Sebagian hutang dan validasi, hasil pending. Pemulihan TalkBack nonaktif dan audit akhir belum selesai; jumlah otomatis tetap.

**Manual draft pascalockscreen Realme16Oktober:** “ya” untuk kembali kasir tanpa PIN/scan ulang, draft1barang/12000 utuh dan kasir terbuka. PASS reportedmanual untuk rangkaian fisik ini; bukan reboot/kill/recovery DB. TalkBack label/fokus kasir akan dicoba manual, hasil masih pending, kondisi awal nonaktif wajib dipulihkan. Finalintegrity belum dijalankan, jumlah otomatis tetap.

**Manual lockscreen Realme16Oktober:** “ya” untuk kunci layar fisik saat Kelola terbuka/buka kembali → Pengelolaan terkunci/Masukkan PIN kembali. PASS reportedmanual untuk relock pada rangkaian itu, bukan reboot/powerloss. Draft pascalockscreen berikutnya expected1barang/12000; TalkBack/finalintegrity belum diuji. Tidak menambah kasus otomatis.

**Manual draft pascaHome Realme16Oktober:** “ya” untuk Daftar belanja tetap1barang/12000 setelah Home/reunlockKelola/kembali kasir tanpa add ulang. PASS reportedmanual untuk draft pada rangkaian tersebut; bukan force-stop/reboot/powerloss. Berikutnya penguncian layar fisik saat Kelola terbuka expected relock; TalkBack/finalintegrity tetap pending. Tidak menambah kasus otomatis.

**Manual lifecycle Realme16Oktober:** pengguna “ya sesuai” untuk Kelola/Home/kembali terkunci, lalu PIN berhasil membuka Kelola. PASS reportedmanual untuk Home/relock/unlock. Kolom pencarian sebelumnya000123 kemudian kosong dilaporkan; input memang dibersihkan setelah add berhasil, berbeda dari draft. Persistensi qty1/total12000 pascaHome perlu konfirmasi tersendiri. Lockscreen/TalkBack/finalintegrity pending, tidak menambah kasus otomatis.

**Manual persediaan/riwayat lunas Realme16Oktober:** “1. ya, 2. ya” mengonfirmasi nilai persediaan126000 dan riwayat Uji Realme 16 tetap tersedia qty3/total36000/sisa0. PASS reportedmanual, melengkapi daftar aktif setelah lunas; belum rekonsiliasi DB pascamanual. Berikutnya draft1pcs/12000 dan Home/relock Kelola; hasil pending. Tidak menambah kasus otomatis.

**Manual rincian laporan Realme16Oktober:** pembayaran bersih46000/checkout20000/pelunasan26000/piutang26000 dikonfirmasi “ya”; tambahan eksplisit pengguna: stok fisik14/kedaluwarsa0/penjualan2/pembatalan0. PASS reportedmanual sesuai model, bukan ledger DB atau benchmark. Nilai persediaan126000/riwayat lunas berikutnya pending; tidak menambah163kasus otomatis.

**Manual laporan setelah pelunasan,16Oktober:** “ya” untuk Bulan ini/Semua pelanggan → penjualan bersih72000/HPP tersimpan54000/laba kotor18000. PASS reportedmanual, sesuai model dua penjualan; mendukung §10 bahwa pelunasan bukan penjualan/laba baru. Bukan audit ledger DB atau perbandingan laporan sebelum/sesudah yang direkam langsung. Rincian pembayaran/saldo piutang berikutnya pending; tidak menambah kasus otomatis.

**Manual daftar hutang setelah lunas,16Oktober:** “ya” mengonfirmasi Uji Realme 16 tidak muncul di daftar aktif tanpa filter dan Synthetic Realme C11 customer tetap26000. PASS reportedmanual untuk daftar; bukan bukti riwayat lunas/DB preservation. Laporan penjualan/HPP/laba pascapelunasan berikutnya expected72000/54000/18000 pada Bulan ini/Semua pelanggan (jam fixture Oktober), belum hasil. Tidak menambah kasus otomatis.

**Manual pelunasan penuh Realme16Oktober:** “ya” untuk preview16000/satu konfirmasi → saldo pelanggan Uji Realme 16 sebesar0 dan nominal kosong. PASS reportedmanual UI, melengkapi pembayaran sebagian10000 sebelumnya. Daftar aktif sesudah lunas, riwayat, laporan dan rekonsiliasi DB belum diverifikasi baru; berikutnya kembali daftar Hutang tanpa filter, expected pelanggan baru hilang dari daftar aktif/pelanggan lama tetap26000. Tidak menambah kasus otomatis.

**Manual pelunasan sebagian Realme16Oktober:** “ya” untuk satu konfirmasi10000 → dialog tertutup/saldo pelanggan baru26000→16000/nominal kosong. PASS reportedmanual UI, belum ledger DB atau bukti laporan tidak berubah. Berikutnya lunasi16000 expected saldo0; pelanggan lama26000 tetap. Tidak menambah kasus otomatis; finalintegrity/laporan/lifecycle/TalkBack pending.

**Manual preview pelunasan Realme16Oktober:** “ya” mengonfirmasi dialog rincian IDR10.000 setelah input10000 pada pelanggan Uji Realme 16. PASS reportedmanual untuk preview saja, belum konfirmasi/commit. Next “Catat pembayaran ini” sekali expected sisa16000 dan nominal kosong; keuangan DB/laporan belum diverifikasi ulang. Tidak menambah kasus otomatis.

**Manual piutang Realme16Oktober:** pengguna melaporkan dua pelanggan berbeda (Synthetic Realme C11 customer dari fixture lama dan Uji Realme 16 dari checkout manual), masing-masing26000. PASS reportedmanual untuk daftar/saldo, belum ledger DB/pelunasan. HP opsional kosong menampilkan fallback “HP belum dicatat” sesuai §7, dikonfirmasi dari kode; bukan bug perangkat. Berikutnya preview pelunasan10000 pelanggan baru tanpa konfirmasi; pembayaran tidak menambah penjualan/HPP/laba tetap harus diperiksa.

**Manual Realme16Oktober — checkout/stok/draft baru:** “ya” mengonfirmasi Belanja berikutnya mengosongkan keranjang/total0, dan suggestion000123 tanpa submit menampilkan stok layak jual14 (sebelumnya17). PASS manual dilaporkan pengguna untuk hasil UI; jumlah sale/atomicity/rekonsiliasi DB pascamanual belum diperiksa. Tidak menambah163kasus otomatis. Berikutnya detail Hutang pelanggan Uji Realme 16 expected26000, belum pembayaran; pelunasan/laporan/lifecycle/TalkBack/finalintegrity tetap pending.

**Manualcheckout16Oktober:** user"ya" untuk doubletapSimpan→satu hasilUjiRealme16/qty3/total36000/paid10000/debt26000. PASS reportedmanualUI; keunikanjumlahsaleDB/finalrekonsiliasi belum diperiksa ulang. Nextbasketempty/stoklayakjual14 via suggestion tanpaEnter pending; piutang/lifecycle/TalkBack/finalintegrity belum selesai. Tidak menambah hitungan163otomatis atau mengklaim fullacceptance.

**Manual16Oktober dilanjutkan setelah rollback:** pengguna mengonfirmasi pemeriksaan terakhir sesuai, previewGudang5×40=200/harga120000→120.000/scrollIME PASS reportedmanual; defaultkonfig40 diterima. M31-04/05 form baru bukti preview/input saja, belum commit penerimaan. Siapkan checkoutpartialqty3/36000/paid10000/debt26000/customer Uji Realme 16 tanpaSimpan; doubletapcommit/piutang/lifecycle/TalkBack/integritypasca manual masih pending. Bukti di manual-findings.md, bukan penambahan kasus otomatis.

**§19.4/M31-04/07 dikembalikan ke kontrak semula — 16 Oktober 2026:** pengguna mencabut usulan isi dus selalu kosong. Konfigurasi Tambahbarang kosong pada awal, diisi manual lalu menjadi default operasi stok yang dapat dikoreksi. Rollback3UI/controller+3tes+SPEC/catatanM31 selesai; tujuh file trackedfingerprint byte-identik sebelumusulan, earlierfixes terjaga; focusedWindows7PASS/analyzeNoissues/auditPASS. Usulan dan10kasus eksperimennya diarsipkan, bukan kebutuhan aktif. Tidak ada build/install/aksesHP/DB pada rollback; manualtetapdijeda. Pendingnewpolicy di bawah bersifat historis, tidak perlu dilanjutkan.

**Perubahan §19.4,16Oktober2026 — IMPLEMENTASI BELUM FINAL, DIJEDA pengguna:** default isi pcs per dus pada form stok awal/barangmasuk/opname kosong untuk input manual, master/snapshot lama dipertahankan. Tiga file UI/controller dan regresi terkait diubah di repo; focusedWindowsretestexit0, analyze awalNoissues. Native/regresi penuh/releasebuild/install/manual baru belum dijalankan; APKHP masih lama. Laporan harga120000 ditutup sebagai kekurangan satu digit oleh pengguna sendiri. Tunggu instruksi melanjutkan, hasil lama tetap historis sesuai buildnya.

**Manual Realme dilanjutkan, 16 Oktober 2026:** serial/model/API/ABI dan hash APK release yang sama diverifikasi, Gboard/font1,0/TalkBackfalse dicatat; paket dibuka tanpa reset/install. Langkah1 barcode/Done sudah diberikan. Input fisik/TalkBack/lockscreen tetap NOT TESTED sampai hasil nyata diterima; kesiapan/perintah membuka aplikasi bukan PASS manual. Bukti preflight/launch/own UI pada evidence/realme-c11-manual-20261016/. Histori penundaan di bawah tetap berlaku pada waktunya.

**Manual Realme ditunda pengguna, 15 Oktober 2026:** pengguna sedang sibuk dan akan melanjutkan saat luang. Input fisik/TalkBack/lockscreen tetap NOT TESTED; integritas pascamanual belum dilakukan. Tidak ada bukti manual baru atau perubahan hasil otomatis. Tunggu instruksi pengguna sebelum melanjutkan akses HP.

**Checkpoint tambahan Realme15Oktober2026 — otomatis selesai, acceptance fisik menunggu pengguna.** Bukti di bawah menambah histori, bukan menggantikan hasil Poco/DV/emulator. Total163fungsiunikPASS (158core+4crypto+1integrity), benchmark1terpisah; pemeriksaan integrity berulang dihitung sekali. [Laporan Realme](REALME_C11_FINAL_M1_M4_TEST_REPORT.md).

| Requirement terkait | Implementasi / bukti Realme | Status aktual |
| --- | --- | --- |
| M1–M4/M3.1 fungsi |128core +2contoh HPP wajib/pecahan +28value/input native, package integration |158fungsiPASS sebelum dan sesudah backend PIN; 17suite, satu management UI originalFAIL/attempt2PASS dihitung sekali. Windows179PASS/2opt-inSKIP |
| M2-01/02 / R03-007 KDF |PinHasher +MainActivity workerqueue/JNI +Mbed TLS3.6.7;600k/256/salt/verifier tetap |4native kontrakPASS; lima vektor, Dartparity, parameter, verifier lama, worker. Profile/release recovery PASS: PIN median3,110s/3,134s; DV17kasus terkait PASS. Poco/emulator runtime terbaru tidak tersedia |
| M31 UI/grosir/dus |Helper hitTestable/ensureVisible/boundedwait; invariant/mode assertions dipertahankan |Dua FAILpointermiss disimpan; retest1PASS dan postPIN1PASS. Detail penyebab internal overlay/timing belum terbukti, bukan bug HPP/OS |
| Pagination/performa M4 |1kproduk/2ksales SQLite3.28/debug; lima sampel/fullperiod/queryplans |1benchmarkPASS; bukan SLA/release/100kRealme/peakRAM |
| Pemeriksaan repository/ABI |Windows179PASS/2opt-inSKIP; ordinary debug/release tiga ABI dan profile/release fixture ARM32 verified |Build/identity/JNI/ELF/license/zipalign PASS. Narrow CMake awal ditolak gate sebelum install; target-platform alignment diperbaiki. Format153files0changed/analyzeNoissues5,8s/gen/audit/syntaxPASS; guardnegatif expected exit1 tanpa install |
| M3/M4 recovery, checkout, lifecycle |Profile/release4cold+3warm; actualrelease3cold+3warm/3routecycles/details/Home-relock; releasecheckout1warmup+5samples DBnonce |PASS otomatis; PIN profile3,110s/release3,134s; checkoutmedian66,205ms tanpa UI. PSS40.877–53.245KiB snapshot, bukan peak/leak proof. Force-stop bukan reboot/powerloss |
| Uang/HPP/piutang/stok/integritas |Safe-runner integrity sebelum dan sesudah semua otomatis, kasus sama dihitung sekali |PASS schema7/FK0/quick_checkOK/reconciled/sale1/HPP27000/profit9000/debt26000/stock17. Sesudah interaksi manusia belum diuji |
| Input fisik/TalkBack/lifecycle |APK actual cashier release siap, manual langkah1–6; PIN fixture publik0001 |16Oktober barcode/grosir/plusminus/hapusUndo/moneycaret/selection/pasteformatted/ID↔ENform/rapidinputDone dan PIN0001/showhide/unlockmenu PASS reportedmanual. Gudangdus/checkoutdoubletap/lifecycle/TalkBack pending; bukan fullRC-16PASS/tambahan kasus otomatis |
| Isolasi/kompatibilitas data |Ordinary absent awal/akhir; semua deploy .integration via runner aman; crypto membuka verifier lama tanpa rewrite |Tidak ada ordinaryDBhash/preservation/restore untuk diklaim. DBnoncecheckoutdeleted, nonce suite dibersihkan pemilik; fixed manual DB/APKretained. Data/aplikasi lain dan sistem tidak diubah |


**Bukti akhir audit/perbaikan M1–M4 termasuk M3.1 — finalisasi15Oktober2026, pengujian14Oktober.** Histori klausul/bukti tidak dihapus; FIX-* melengkapi requirement yang sama. Audit selesai pada cakupan yang tersedia; batas acceptance tetap dicatat.

| Klausul terkait | Perbaikan / bukti baru | Status checkpoint |
| --- | --- | --- |
| M2-01/02, R03-009/010 akses PIN | FIX-02 compare-and-swap salt kredensial; competing instances/KDF asli | CLOSED: Windows/Poco/DV/emulator race PASS; regresi PIN Poco14PASS; DV14kasus unik via12partial+pagination1+migration1, bukan satu run penuh |
| M2-02 / R03-009 service gate | FIX-05 protected reads sebelum queue/saat eksekusi/setelah IO; barrier revoke + unlock normal | CLOSED: Windows/Poco/DV/emulator PASS; emulator retestindependen1PASS/00:09, interruptedhandshakehistoris tetap disimpan |
| M3-09 / pelunasan dan lifecycle | FIX-01 Provider disposal; commit/rollback/idempotency saldo/stok/FK | CLOSED: Windows/Poco/DV/emulator dua kasus PASS; SQL keuangan/regresi Windows/Poco PASS |
| M2-09 / LC-01/07 / R04-004 layout | FIX-03 slivers + NestedScrollView; FIX-04 scrollable dialog dengan finite viewport | CLOSED kasus terbukti: Windows/Poco/DV/emulator regresi baru PASS; kasus DV53/51px lama kini PASS. OEM/TalkBack tidak diasumsikan |
| FND/M2/LC/M3/M31/M4 fungsi | Windows173PASS/2opt-in SKIP +2benchmarkPASS; Poco128fungsiPASS; DV74fungsiPASS+1mediumbenchmark; emulator30fungsiPASS | Otomatis aktual tanpa retry/focused doublecount. DV/emulator subset selesai, bukan seluruhsuite/singleall-passrunner; batas per-suite pada laporan |
| M3-03 keyboard/scanner / acceptance | INPUT-01 EnterDV Leanback: IMEvisible suffix t; IMEhidden menerima tiga scan000123/cart3/sales0/stock20 | DIAGNOSED jalur ADB/IME, bukan patchbarcode. Physical scanner/OEM UNVERIFIED |
| Isolasi data / M3.1 lessons | safe runner package integration/flag/no-uninstall; Poco main+journal hash tetap; emulator mainhash tetap/journal0byte awal–akhir | VERIFIED baseline yang diuji. DV ordinary absent awal/akhir; DBdiruji DV/emulator kosong akhir, testAPKretained. Insiden data lama tetap unrecovered, bukan restore |
| LC-09/M4-11 pemeriksaan kode | formatter142files0changed; analyzeNoissues7,5s/exit0 pada15Oktober;367IDENkeys/287refs/244stableIDs; PythonAST/PowerShellparse | PASS formatter/analyze/audit/syntax; ordinary debug17,5s/release38,0sPASS, IDcom.example.kasir_app/labelkasir_app/MainActivity dan IntegrationActivityabsent seluruhDEX; guardnegatif expectedbuildexit1/tanpainstall |


Rincian gejala/sebab/dampak/file dan before/after: [M1_M4_BUGFIX_REPORT](M1_M4_BUGFIX_REPORT.md). Manual pengguna tetap MAN-USER-01, terpisah dari bukti otomatis. M5/M6 pending.

Histori sebelum perbaikan: bukti tambahan **DV8910 selesai dengan temuan,14Oktober2026**:118functionalPASS=109SQL/Provider+9UI,2UIFAILmanagement53px/dialogpelunasan51px,1mediumbenchmarkPASS. Windows165+2bench; focused4helper bukan tambahan169. Ad hoc EnterADB+LeanbackFAIL, physical/OEM/TalkBack/restore/fullrelease tidak diasumsikan. Debug/release/profile smallfixture/processrestart, ordinaryAPKidentity/excludedtestclass dan12exactfixturefilescleanup verified; productionpackageabsent awal/akhir. Tidak mengganti buktiPocoF6 atau menaikkan seluruhklausul menjadi compatibleTV. [Matriks per-skenario/bukti/bugs/writeledger DV8910](DV8910_M1_M4_TEST_REPORT.md). Lib/bisnisproduksi tidak diubah;2minimaltestroutingconfig diverifikasi defaultproduksi tetap; M5/M6 pending.

## Pemetaan bukti tambahan DV8910 (tidak mengganti checkpoint HP)

| Requirement stabil | Implementasi/cara uji tambahan | Bukti aktual / batas DV |
| --- | --- | --- |
| FND-05–11 / M2-10 / LC-09 / M3-11 / M31-09 / M4-11 | SQLitefresh/migrationpopulated/rollback/FK/index/immutableguards | PASS11database dan milestoneSQL; fixture, bukan upgradeordinaryabsent/restoreM5 |
| M2-01–08 | Auth/KDF600k/monotonicgate/recovery/CRUD/stock/value/FEFO/append-onlyundo | SQL14PASS; M2-09 managementUI FAIL53px pada assertionlayoutakhir; data/lifecycle assertions tercapai |
| LC-01–08 | SQLcurrency/language, liveformUSD/publicIDEN/guard, WindowsMoneyparser | SQL6+UI1PASS; inputADBsubset diamati; OEM/directTVIMEkeyboard belumverified |
| M3-02–10 | Search/cart/atomiccheckout/faults/payments/snapshots/durablepointer/processretry | SQL30PASS, USDUI1PASS; IDRUIFAIL51px dialogpelunasan. ADBEnterFAIL terpisah; actualdebug/release/profile smallfixtureprocessrecoveryPASS |
| M31-01–08/10 | Nullable/manualwholesale/pack200/exactinputcost/count/immutablefacts/warningcorrectionUI | SQL14+UI5PASS; sharedhelperWindows4/native4PASS, tidak doublecount retries. Physical/OEM/printer belumverified |
| M4-01–09/11–12 | Fullperiod/signedcorrections/precision/calendar/reconciliation/cursor150/generation | Reports24+storage10SQLPASS; syntheticnarrow/wide2xUI2PASS. Tidak menghapus dua kegagalanUI tahaplain |
| M4-10 / R14-024 / R16-021 | Productionqueries/EXPLAIN/medium1k/2k/5samples native, Windowsdefault10k/100k | Native1benchmark/Windows2benchmarkPASS; release/profile samples1sale, bukan mediumfullrelease/peakRAM/SLA |
| M3-07 / R16-016 | Realprocessstop/restart, no duplicate committedsale | PASS specifiedforce-stop scenario; Androidreboot/powerloss/backuprestore NOT TESTED/M5pending |
| LC-10/M4-12/M6 accessibility/release scope | TalkBack/hardware/entireTVlayout/input/productionrelease | TalkBackBLOCKED packageabsent, virtualIMEkeysmetadataemptyBLOCKED, OEM/hardware/complete-release NOT TESTED; manualPoco history retained |
| M5/M6 future clauses | Printer/Drive/notification/backuprestore/legal/identity/publicrelease | OUT OF SCOPE/PENDING; belum dimulai pada task tambahan ini |

Tahap aktif14Oktober2026: **M4 selesai pada lingkup implementasi/otomatis tersedia**, development0.4.0+6/schema7.165Windows/1default benchmark skip +1opt-in benchmark pass;120functionalHP+1benchmark/14suite/runner exit0; analyze/format/gen/audit/doctor/debug+release build, isolated package/ordinary hash, actualV6→V7/reopen old-value fingerprints/FK/quick_check pass, tanpa reset. Bukti [VALIDATION-M4](VALIDATION-M4.md), policy [M4-NOTES](M4-NOTES.md). OEM/TalkBack/full release/restore belum verified; M5–M6 pending, berhenti untuk review. Konfirmasi HP siap bukan manual acceptance M4. Checkpoint/native/manual lama berikut adalah histori sebelum M4.

Checkpoint pemeriksaan ulang M3.1, 13 Oktober 2026: pengguna menjelaskan data dummy, mengotorisasi reset DB/create baru, dan menunda data penting hingga M6 selesai. **128 Windows +84 native (75SQL/9UI) lulus**, native10suite runner exit0 pada HP24069PC21G/7f0edea0; bukan penjumlahan retest yang diinterupsi. Reset scoped tidak menemukan DB/sidecars lama; startup/reopen DB baru schema6/FK/integrity lulus. Ordinary DB hash sama sebelum/sesudah native, isolated release smoke dan install/reopen final. Doctor/format/analyze/debug+release build lulus. Release startup kasir kosong pada package terpisah lulus; development signing, full runtime/performance/AAB/Play signing unverified. Snapshot log scoped tanpa fatal/Flutter/DB exception, dengan pesan platform/vendor/GPU dan buffer UI parsial. MAN-USER-01 tetap manual historis; OEM/TalkBack/actual restore belum diperiksa. Bukti [VALIDATION-M31-RECHECK](VALIDATION-M31-RECHECK.md), [LESSONS-LEARNED](LESSONS-LEARNED.md). M4–M6 pending; DB baru bukan recovery.

Checkpoint M3, 13 Oktober 2026 (M1–M2 dan Localization/Money dipertahankan). ID Rss-nnn stabil mengikuti klausul sumber saat impor awal; jangan renumber saat SPEC berubah. Seluruh paragraf, bullet, langkah acceptance, dan baris kepemilikan Provider di SPEC disertakan, bukan hanya judul bagian. Satu klausul yang memuat beberapa kondisi harus memenuhi seluruh kondisinya sebelum verified. Kolom rencana bukan implementasi yang sudah tersedia.

Status: pending = belum dikerjakan; partial = sebagian fondasi tersedia tetapi kebutuhan akhir belum terpenuhi; implemented = kode ada belum diverifikasi; verified = bukti pada lingkup yang dinyatakan; blocked/unverified = pemeriksaan belum dapat dibuktikan. Bukti Windows FFI dibedakan dari Android sqflite. Detail perintah/result: [VALIDATION-M2.md](VALIDATION-M2.md), checkpoint lama [VALIDATION-M1.md](VALIDATION-M1.md). M3 mempunyai 103 Windows dan 65 kasus Android unik lulus (61 SQL+4 UI, melalui retest fixture); regresi Android/build final dicatat di VALIDATION-M3. Checkpoint M3 historis; status M4 pada bagian M4 di bawah, M5–M6 pending.

## Klasifikasi bukti checkpoint HP

[VALIDATION-PHYSICAL](VALIDATION-PHYSICAL.md) memisahkan MAN-USER-01 (laporan manual pengguna: alur yang dicoba pada emulator/HP berjalan baik, rincian kasus tidak diberikan), AUTO-PHONE-01 (hasil suite integrasi dengan target eksplisit), LOG-PHONE-01 (pemeriksaan log aplikasi), dan UNVERIFIED-01 (keyboard OEM/TalkBack/release/restore dan lingkup tersisa). Laporan manual tidak menaikkan seluruh klausul menjadi verified. Bukti Windows/emulator lama tetap historis; hanya suite yang benar-benar dijalankan mempunyai bukti otomatis HP.

| Bukti | Persyaratan yang didukung | Hasil/batas |
| --- | --- | --- |
| MAN-USER-01 | Alur aplikasi yang dicoba pengguna, rincian belum diberikan | Manual pengguna dilaporkan baik pada emulator dan HP; tidak memetakan seluruh klausul menjadi lulus |
| AUTO-PHONE-01 | FND-05–09/11 (SQL), M2-01–09 (skenario SQL/UI tersedia), LC-02–05/09 (SQL), LC-01–04/07–08 (alur UI tersedia); klausul gabungan tetap mengikuti scope masing-masing | **33 lulus, exit0** pada HP 24069PC21G/7f0edea0 Android 16/API36: 11 M1 + 14 M2 + 6 locale/currency + 2 UI. Tidak menggantikan unit Money/cursor/composing Windows atau seluruh acceptance |
| LOG-PHONE-01 | Evaluasi log saat pengujian, bukan fitur produk | Snapshot PID aplikasi tanpa fatal/unhandled/Flutter error; pesan vendor/GPU/SQLite dan intentional migration errors dicatat di VALIDATION-PHYSICAL |
| UNVERIFIED-01 | LC-07 OEM/manual input, accessibility/TalkBack, R16-016 restore, R16-019 seluruh UI/adaptive, R16-024 release serta lingkup M3–M6 | Pending/unverified; migration fixture bukan restore, input/lifecycle sintetis bukan keyboard OEM |

## Bukti atomik fondasi M1

| ID | SPEC | Persyaratan M1 | Implementasi | Bukti | Status |
| --- | --- | --- | --- | --- | --- |
| FND-01 | §1,2,17 | Flutter Android di folder utama, pertahankan dokumen | pubspec.yaml, android/, lib/main.dart | flutter create/doctor/build, VALIDATION-M1 | verified |
| FND-02 | §2,16.21 | DI dan state scope; widget/Provider tanpa SQL/bisnis | lib/app/, features/foundation/, ARCHITECTURE.md | analyze, shell_test; inspeksi dependency | verified (shell M1) |
| FND-03 | §5,10 | Integer rupiah/fixed-point biaya/overflow | core/domain/value_types.dart, SCHEMA.md | value_types_test, SQL integer CHECK | verified (value/storage, bukan moving average) |
| FND-04 | §1,5 | UUID, quantity, UTC dan tanggal kalender | core/domain/value_types.dart | value_types_test | verified |
| FND-05 | §2,14,16.22 | SaleTransaction/Item/tabel/FK konsisten | features/sale_history/domain/, data/database/schema.dart | database_contract_suite + items mapping | verified |
| FND-06 | §8,14 | FK, constraint, snapshot, idempotency storage, rollback | data/database/, SCHEMA.md | database_contract_suite; bukan checkout service | verified (storage M1) |
| FND-07 | §14,16.16 | Migration nyata v1→v2 tanpa kehilangan relasi | Schema.migrate, DatabaseCoordinator | fixture disk + rollback migration/downgrade; Windows + Android | verified (versi proyek M1) |
| FND-08 | §14,16.19 | Katalog composite keyset BINARY, 50+1, duplicate names | data/repositories/, catalog/domain/ | SQL suite nama duplikat/Unicode/prefix/final/filter | verified |
| FND-09 | §14,16.19 | Riwayat keyset waktu/id, rentang, filter/batas atas sesi | data/repositories/, sale_history/domain/ | SQL suite timestamp duplikat/refresh/customer/[start,end) | verified |
| FND-10 | §14,16.19 | Cache terbatas, load-more guard, reset dan async usang | core/pagination/paged_controller.dart | paged_controller_test + M4 storage/Provider cache150/generation/invalidation Windows/Android; wiring layar M2–M4 | verified (helper) |
| FND-11 | §14,16.20 | EXPLAIN query aktual tanpa OFFSET | keyset_queries.dart, schema index V2 | SQL suite first/continuation/prefix/customer; VALIDATION-M1 | verified (fixture kecil, bukan benchmark) |
| FND-12 | §4,16.18 | Shell Material 3 dark/adaptive, pesan/error/retry, action pending | features/foundation/presentation/, app/theme.dart | shell_test ukuran sempit/tablet/landscape teks 2x + contrast | verified (shell, bukan UI final/TalkBack) |
| FND-13 | §17 | Matriks, status, arsitektur, schema/setup/checkpoint | docs/, README.md | Dokumen dan perintah aktual di VALIDATION-M1 | verified |


## Bukti atomik M2

| ID | SPEC | Implementasi | Bukti aktual | Status |
| --- | --- | --- | --- | --- |
| M2-01 | §3 | PIN setup/KDF/random salt/recovery/change/rate-limit | 14 skenario SQL bersama, verifier bukan plaintext, reopen, real 600k KDF; AUTO-PHONE-01 | verified Windows + Android emulator/HP (debug test) |
| M2-02 | §2,3 | Session service + scoped Provider, monotonic idle, soft IME/lifecycle, route/dialog gates | auth denial/queued writes, wall-clock changes, Android UI input + background sequence | verified |
| M2-03 | §5,11,14 | Master CRUD/nullable category/supplier/unique code/archive/restore | SQL master, archived barcode, supplier berbeda/history, UI kategori | verified |
| M2-04 | §8,9 | Initial/receipt dbTxn + key/payload hash | rollback semua receipt/item/batch/history/value/audit, retry tanpa duplikasi | verified |
| M2-05 | §5,10 | Fixed-point moving value/removal/residue | average 9000, helper cost 27000, price tidak mengubah value, stock zero/value zero | verified (inventory; checkout M3 pending) |
| M2-06 | §9 | Calendar timezone/expired vs physical/undated/upcoming + FEFO primitive | Jakarta UTC boundary, expiry-day exclusion, undated last, waste expired | verified (primitive; sale/notification pending) |
| M2-07 | §9,11 | Opname/waste/reversal append-only + stock revision | exact before value, dependency rejection/idempotency, batch/ledger reconciliation | verified |
| M2-08 | §11 | Price/archive undo expected revision + time window | later change/expired undo rejected, append price history, UI undo refresh | verified |
| M2-09 | §2,4,5,14 | Gudang/settings/dialog/dropdown/history + scoped bounded paging | 3 PIN layouts 2x/keyboard, Android setup/category/dropdown/product/receipt/undo/lock; 54 batch/history pages; AUTO-PHONE-01 SQL/UI | verified (tested scope emulator/HP; keyboard OEM/TalkBack/seluruh UI manual unverified) |
| M2-10 | §1,2,14,15,17 | Additive schema V3, setup/maintenance evidence, minimal backup-system opt-out | v2→v3 & M1 regression, FK, doctor/analyze/tests/debug build; OEM transfer unverified | verified (XML/build scope) |

## Klausul kebutuhan akhir SPEC

| ID | Sumber | Persyaratan/kriteria penerimaan | Milestone | Implementasi atau lokasi rencana | Bukti aktual atau rencana pengujian | Status |
| --- | --- | --- | --- | --- | --- | --- |
| R00-001 | [§0 L3](SPEC.md) | Bangun proyek Flutter lengkap untuk aplikasi kasir, persediaan barang, dan pencatatan piutang pelanggan. Saya seorang programmer dan menggunakan Android Studio. Saya akan memakai aplikasi ini di toko pribadi, memperbaikinya berdasarkan penggunaan nyata, lalu mempertimbangkan rilis di Google Play. | M1–M6 | Rencana: README.md; seluruh modul per PLAN | Rencana: Audit acceptance seluruh SPEC saat M6 | pending |
| R00-002 | [§0 L5](SPEC.md) | Prioritas produk adalah kemudahan penggunaan: buka aplikasi, cari/scan barang, susun belanja, dan selesaikan transaksi. Fitur opsional muncul saat diperlukan. Aturan data dan perhitungan harus tetap benar tanpa membebani pengguna dengan istilah teknis. | M1–M6 | Rencana: README.md; seluruh modul per PLAN | Rencana: Audit acceptance seluruh SPEC saat M6 | pending |
| R00-003 | [§0 L7](SPEC.md) | Target utama adalah toko kecil dan minimarket. Toko besar atau supermarket boleh menggunakan aplikasi jika menerima kemampuan dan batasannya. Jangan membatasi penggunaan berdasarkan ukuran toko, menambahkan hard limit jumlah produk/transaksi tanpa alasan teknis, atau mengklaim aplikasi mempunyai kemampuan enterprise yang belum tersedia. | M1–M6 | Rencana: README.md; seluruh modul per PLAN | Rencana: Audit acceptance seluruh SPEC saat M6 | pending |
| R00-004 | [§0 L9](SPEC.md) | Dokumen ini adalah spesifikasi lengkap hasil akhir, untuk disimpan sebagai `docs/SPEC.md` di proyek. Instruksi eksekusi singkat menentukan tahap yang sedang diminta; spesifikasi keseluruhan tetap menjadi acuan untuk menghindari keputusan yang menyulitkan tahap berikutnya. Jika diminta satu tahap, selesaikan implementasi dan pemeriksaan tahap tersebut lalu laporkan hasilnya, tanpa otomatis mengerjakan tahap lain. Jika diminta seluruh proyek, gunakan milestone dan checkpoint, bukan satu keluaran kode panjang di chat. | M1–M6 | Rencana: README.md; seluruh modul per PLAN | Rencana: Audit acceptance seluruh SPEC saat M6 | pending |
| R00-005 | [§0 L11](SPEC.md) | Kerjakan implementasi nyata dalam file workspace. Jangan berhenti pada rencana ketika tugasnya meminta implementasi, contoh satu file, pseudocode, atau daftar saran. Pertahankan pekerjaan dan data yang sudah ada. Untuk informasi yang belum tersedia, pilih default yang aman dan dokumentasikan; lanjutkan bagian yang tidak bergantung pada informasi tersebut. Minta informasi hanya jika benar-benar menghalangi keputusan penting. Jangan menganggap integrasi atau pengujian berhasil jika belum dapat dijalankan. | M1–M6 | Rencana: README.md; seluruh modul per PLAN | Rencana: Audit acceptance seluruh SPEC saat M6 | pending |
| R01-001 | [§1 L15](SPEC.md) | Gunakan Flutter dan Dart stabil yang kompatibel, Provider scoped, dan SQLCipher melalui API kompatibel sqflite untuk Android sesuai keputusan M5. Cantumkan versi SDK/dependency dan alasan pentingnya. | M1/M5/M6 | Flutter3.44.7/Dart3.12.2; Provider6.1.5+1; sqflite_sqlcipher3.4.1/AAR4.19.1/core4.19.0; DATABASE_ENCRYPTION_AND_MIGRATION | Doctor No issues; Windows226PASS/2SKIP; Realme88/Poco88 unik lintas run native SQLCipher; latest release di M5_TEST_REPORT | Implemented; native ARM32+ARM64 pada cakupan teruji; final release/manual terpisah |
| R01-002 | [§1 L16](SPEC.md) | Target implementasi dan pengujian pertama adalah Android. Struktur UI dan aturan bisnis disiapkan agar dapat digunakan kembali untuk iOS/web, tetapi kemampuan plugin pada platform lain harus dinyatakan sesuai hasil pemeriksaan. Jangan menjanjikan semua fitur lintas platform sudah bekerja. | M1/M5.5/M6 | Mode satu perangkat default; ekstensi LAN opsional dirinci pada LAN-01–LAN-06 | Bukti perangkat dan batas acceptance pada STATUS | kandidat M5.5 |
| R01-003 | [§1 L17](SPEC.md) | Satu toko menggunakan satu perangkat aktif untuk transaksi dan pengelolaan. Beberapa orang boleh bergantian menggunakan perangkat yang sama. Tidak ada sinkronisasi stok antardevice pada versi ini. | M1/M6 | Rencana: app/core/data; konfigurasi platform | Rencana: Offline Android, konfigurasi/permission/platform target | pending |
| R01-004 | [§1 L18](SPEC.md) | Aplikasi tetap dapat menjalankan fitur kasir dan gudang tanpa internet, akun aplikasi, server, atau akun Google. | M1/M6 | Rencana: app/core/data; konfigurasi platform | Rencana: Offline Android, konfigurasi/permission/platform target | pending |
| R01-005 | [§1 L19](SPEC.md) | Google Drive adalah backup/restore opsional, bukan database pusat atau sarana sinkronisasi. Tidak menghubungkan Google tidak boleh menghalangi penggunaan aplikasi. | M1/M5 | DriveBackupService/DrivePolicy/BackupSettings; optional consent/default-off; startup lokal M5Runtime | Drive mock11/settings6 native dan Windows PASS; kasir offline tanpa Google; GOOGLE_DRIVE_SETUP ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; optional disconnected local operation, real OAuth/manual Drive restore and controlled headless8/retention7 verified on documented scopes. No sync. Natural21/revoke/other-origin/cross-device Google remain unverified. |
| R01-006 | [§1 L20](SPEC.md) | Bahasa UI Indonesia/Inggris melalui localization resmi Flutter, dengan pilihan tanpa PIN dan persistensi; ikuti perangkat id/en pada awal, fallback Inggris. Mata uang default IDR scale 0 (kebijakan rupiah bulat), pilihan USD/MYR/EUR scale 2 melalui Pengaturan terproteksi hanya sebelum ada data keuangan. Number locale mengikuti bahasa secara eksplisit id_ID/en_US, terpisah dari currency dan zona waktu. Jumlah barang tetap unit bulat tanpa konversi dus/kilogram/pecahan. Rincian kontrak ada pada bagian 18. | M1/M2 + L10N/Money | LocaleProvider, generated ARB, SettingsService, MoneyCodec/MoneyField | LC-01/02/03/05/07; VALIDATION-LOCALIZATION-MONEY | verified (UI/preferences/Money saat ini; M3 draft/checkout pending) |
| R01-007 | [§1 L21](SPEC.md) | Zona waktu toko dapat dikonfigurasi, default Asia/Jakarta. Simpan waktu transaksi secara konsisten dan gunakan zona waktu toko untuk laporan, batas hari, kedaluwarsa, dan jadwal backup. Tanggal kedaluwarsa adalah tanggal kalender, bukan timestamp yang bergeser karena konversi UTC. | M1/M4/M5 | StoreClock/reports/expiry; DailyBackupTarget/BackupScheduler; BACKUP_RESTORE | Domain locale/reports SQLCipher ARM32+ARM64; kalender DST2/retry3PASS; M5_TEST_REPORT | Implemented; calendar/UTC/DST automated PASS; real scheduled21:00/OEM/reboot UNVERIFIED |
| R02-001 | [§2 L25](SPEC.md) | Pisahkan UI/widget, Provider, aturan bisnis/service/use case, repository, serta implementasi database dan integrasi perangkat. Gunakan struktur modular yang sesuai ukuran proyek. Hindari satu `main.dart` atau satu Provider raksasa, tetapi jangan membuat abstraksi yang tidak mempunyai kegunaan nyata. | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | partial (M3 available scope; remaining clause/future milestone pending) |
| R02-002 | [§2 L27](SPEC.md) | Provider menyimpan keadaan layar dan menghubungkan UI dengan service. Checkout, restock, pelunasan, dan pembatalan transaksi dikerjakan oleh aturan bisnis yang dapat diuji. SQL dan akses plugin tidak ditanam langsung di widget. Gunakan `Consumer`, `Selector`, atau mekanisme Provider yang sesuai untuk membatasi rebuild. | M1/M2–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R02-003 | [§2 L31](SPEC.md) | Larangan satu Provider raksasa merupakan aturan arsitektur, bukan sekadar anjuran tentang panjang file. Jangan membuat `AppProvider`/`StoreProvider` yang sekaligus mengurus keranjang, pencarian, master barang, transaksi, hutang, laporan, PIN, printer, dan backup. `MultiProvider` boleh digunakan sebagai composition root untuk dependency injection; itu tidak berarti semua state digabung menjadi satu object. | M1/M2–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R02-004 | [§2 L33](SPEC.md) | Pemisahan berikut menjadi acuan. Nama dapat disesuaikan dengan alasan yang terdokumentasi, tetapi batas tanggung jawabnya harus dipertahankan: | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | partial (M3 available scope; remaining clause/future milestone pending) |
| R02-005 | [§2 L37](SPEC.md) | `CartProvider`: Keranjang/draft, quantity, total tampilan, dan undo perubahan keranjang | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R02-006 | [§2 L38](SPEC.md) | `ProductSearchProvider`: Query, debounce, hasil suggestion terbatas, loading/error, dan penolakan hasil async usang | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R02-007 | [§2 L39](SPEC.md) | `CheckoutProvider`: Form pembayaran, pelanggan terpilih, status submit, dan hasil checkout | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R02-008 | [§2 L40](SPEC.md) | `InventoryProvider`: State layar gudang, filter, cursor halaman, dan pemanggilan operasi persediaan | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-009 | [§2 L41](SPEC.md) | `ReceivablesProvider`: Daftar/detail piutang dan state pencatatan pelunasan | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate  Audit14Oct: FIX-01 committed payment after disposal; [M1_M4_BUGFIX_REPORT](M1_M4_BUGFIX_REPORT.md); | verified (M3 software/tested scope; OEM/manual unverified) |
| R02-010 | [§2 L42](SPEC.md) | `SaleHistoryProvider`: Filter, halaman, dan detail transaksi penjualan | M1/M2–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R02-011 | [§2 L43](SPEC.md) | `ReportsProvider`: Periode/filter laporan, ringkasan, dan halaman rincian | M1/M2–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R02-012 | [§2 L44](SPEC.md) | `ManagementSessionProvider`: Status akses pengelolaan dan kedaluwarsa sesi | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-013 | [§2 L45](SPEC.md) | `SettingsProvider`: State formulir pengaturan toko dan konfigurasi fitur | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-014 | [§2 L47](SPEC.md) | Satu state memiliki satu pemilik; jangan menduplikasi keranjang di CheckoutProvider atau seluruh katalog di beberapa Provider. | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | partial (M3 available scope; remaining clause/future milestone pending) |
| R02-015 | [§2 L48](SPEC.md) | Gunakan scope/lifecycle yang sesuai: state kasir/draft bertahan sesuai alurnya; state layar riwayat/laporan dapat dilepas saat layar ditutup. Buka Provider yang diperlukan secara lazy, bukan seluruh fitur aktif sejak startup. | M1/M2–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R02-016 | [§2 L49](SPEC.md) | SQL, pembukaan transaksi database, rumus valuasi/HPP, hashing, upload, dan transport Bluetooth menjadi tanggung jawab service/repository. `CheckoutService` dapat mengoordinasikan beberapa domain dalam satu transaksi database; koordinasi itu tidak dipindahkan ke Provider global. | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | partial (M3 available scope; remaining clause/future milestone pending) |
| R02-017 | [§2 L50](SPEC.md) | Dependensi shared seperti koneksi database, repository, atau service tidak dilarang. Hindari circular dependency antar-Provider dan efek notifikasi yang memicu loop. | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | partial (M3 available scope; remaining clause/future milestone pending) |
| R02-018 | [§2 L51](SPEC.md) | Widget hanya berlangganan state yang diperlukan. Perubahan teks pencarian tidak membangun ulang seluruh keranjang; perubahan quantity tidak menjalankan ulang laporan/gudang. Pastikan nilai yang dipilih Selector dapat dibandingkan dengan benar, misalnya snapshot immutable. | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | partial (M3 available scope; remaining clause/future milestone pending) |
| R02-019 | [§2 L52](SPEC.md) | Setelah commit, lakukan refresh/invalidation pada data yang terdampak secara terarah. Provider bukan sumber kebenaran stok atau piutang; database dan aturan bisnis tetap menjadi sumber kebenaran. | M1/M2–M6 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | partial (M3 available scope; remaining clause/future milestone pending) |
| R02-020 | [§2 L54](SPEC.md) | Saya ingin mudah memahami dan mengelola kode: | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-021 | [§2 L56](SPEC.md) | Tambahkan catatan singkat pada file/modul utama: tujuan, tanggung jawab, dependensi penting, dan aliran data. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-022 | [§2 L57](SPEC.md) | Gunakan Dartdoc `///` untuk API publik dan operasi bisnis penting; jelaskan parameter, hasil, validasi, exception, serta efek pada data jika relevan. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-023 | [§2 L58](SPEC.md) | Beri komentar pada logika yang tidak jelas: transaksi atomik, snapshot HPP, pembulatan, FEFO, idempotensi, undo, migration, hashing PIN, backup konsisten, dan recovery restore. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-024 | [§2 L59](SPEC.md) | Jelaskan alasan suatu aturan, bukan mengulang setiap baris kode. Tidak perlu komentar pada operasi trivial. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-025 | [§2 L60](SPEC.md) | Tandai lokasi konfigurasi tema, format rupiah, printer, backup, PIN, identitas pengembang, dan dokumen legal. Jangan hardcode rahasia atau konfigurasi produksi di widget. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-026 | [§2 L61](SPEC.md) | Buat README dengan struktur proyek, setup Android Studio, cara run/build/test, dan panduan perubahan umum. Tambahkan dokumentasi skema/aturan bisnis, pemeliharaan/migration, integrasi printer/Google Drive, serta persiapan rilis. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-027 | [§2 L62](SPEC.md) | Jelaskan cara menambah kolom melalui migration, mengubah ambang peringatan, memperbarui dokumen legal, dan mengganti integrasi tanpa merusak data. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-028 | [§2 L64](SPEC.md) | Siapkan kontrak repository yang wajar untuk API di masa depan, termasuk hasil pagination dan cursor bertipe. Jangan membuat backend atau sinkronisasi palsu pada versi ini. | M1 | catalog/domain, sale_history/domain, core/pagination | FND-08/09/10 | verified (M1) |
| R02-029 | [§2 L68](SPEC.md) | Gunakan tabel `sale_transactions` dengan model/domain `SaleTransaction`, serta tabel detail `sale_transaction_items` dengan model `SaleTransactionItem` dan foreign key `sale_transaction_id`. Repository domainnya bernama `SaleTransactionRepository` atau nama setara yang jelas. Gunakan nama yang sama secara konsisten pada SQL, migration, DTO, alokasi pembayaran, alokasi batch, history, test, dan dokumentasi. Jangan memperkenalkan entitas berbeda bernama `Sale`, `Sales`, dan `SaleTransaction` untuk fakta transaksi yang sama. | M1/M2–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R02-030 | [§2 L70](SPEC.md) | `SaleTransaction` adalah transaksi bisnis penjualan. Objek transaksi sqflite adalah transaksi database dan harus dibedakan melalui nama variabel/alias seperti `dbTxn`. Penerimaan gudang tetap `StockReceipt`, stok `StockBatch`/`StockMovement`, dan pembayaran `Payment`. Pemisahan domain berasal dari tanggung jawab dan kontrak, tidak hanya nama tabel; checkout boleh mengubah penjualan, persediaan, dan pembayaran secara atomik. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R02-031 | [§2 L72](SPEC.md) | Jika belum ada database produksi, gunakan nama tersebut sejak migration awal. Jika database lama sudah ada, rename/migrate dengan mempertahankan data dan semua relasi/index; jangan drop-recreate tabel secara destruktif. | M1/M2–M6 | Fondasi: docs/ARCHITECTURE.md, SCHEMA.md, README.md; Rencana: app/; fitur/application, domain, presentation; docs/ARCHITECTURE | FND-02/05/13; Rencana: Inspeksi dependency + test ownership/lifecycle/rebuild per fitur | partial (M1) |
| R03-001 | [§3 L76](SPEC.md) | Ada dua mode penggunaan, bukan dua akun yang wajib login: | M2/M6 | features/management + cashier shell; onboarding M6 pending | M2-01/02; public shell/PIN gate; sale/legal/integrasi akhir pending | partial (M2) |
| R03-002 | [§3 L78](SPEC.md) | Kasir terbuka tanpa PIN untuk penjualan dan pencatatan pelunasan. | M2/M3 | Public cashier shell; checkout/receivables M3 pending | M2-01/02; public shell/PIN gate; sale/legal/integrasi akhir pending | partial (M2) |
| R03-003 | [§3 L79](SPEC.md) | Pengelolaan melalui PIN untuk Gudang, Pengaturan, laporan HPP/laba, backup/restore, dan tindakan koreksi penting. | M2/M4/M5 | ManagementService/ManagementGate; protected inventory/settings/report/correction/printer/backup services; schema8 | Native domain PIN/lifecycle ARM32+ARM64; backup restore relock; settings UI6 Poco PASS; M5_TEST_REPORT ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; management PIN/restore re-lock and notification tap gate PASS automatic and user-reported scopes. Closing uses public fixture PIN only; no ordinary credential access. |
| R03-004 | [§3 L81](SPEC.md) | Hanya pada penggunaan pertama, tampilkan penyiapan singkat untuk persetujuan pengguna, informasi toko, dan pembuatan PIN. Nama toko cukup diisi sekali; alamat, WA, logo, dan footer boleh dilengkapi kemudian. Buat PIN baru dengan konfirmasi, jangan memakai PIN default produksi. Setelah penyiapan, setiap pembukaan aplikasi langsung menuju kasir. | M2/M6 | features/management + cashier shell; onboarding M6 pending | M2-01/02; public shell/PIN gate; sale/legal/integrasi akhir pending | partial (M2) |
| R03-005 | [§3 L83](SPEC.md) | PIN: | M2/M6 | features/management + cashier shell; onboarding M6 pending | M2-01/02; public shell/PIN gate; sale/legal/integrasi akhir pending | partial (M2) |
| R03-006 | [§3 L85](SPEC.md) | Empat digit, diperlakukan sebagai string agar nol di depan tetap berlaku. Input numerik dan checkbox `Tampilkan PIN`, default tersamarkan. | M2/M6 | management/application/pin_hasher.dart, management_service.dart, management_session_provider.dart, pin_screen.dart; M2-NOTES | M2-01/02; PIN 0001, KDF nyata, reopen/lockout, monotonic/soft IME, rotation/recovery, Android UI | verified (M2; emulator, profil HP/rilis pending) |
| R03-007 | [§3 L86](SPEC.md) | Simpan hash dengan salt acak memakai KDF yang sesuai, misalnya PBKDF2-HMAC-SHA256 atau Argon2id dengan parameter yang diperiksa terhadap panduan terkini dan diuji pada perangkat target. Jangan menyimpan PIN plaintext atau hanya SHA-256 cepat. | M2/M6 | management/application/pin_hasher.dart, management_service.dart, management_session_provider.dart, pin_screen.dart; M2-NOTES | M2-01/02; PIN 0001, KDF nyata, reopen/lockout, monotonic/soft IME, rotation/recovery, Android UI | verified (M2; emulator, profil HP/rilis pending) |
| R03-008 | [§3 L87](SPEC.md) | Terapkan pembatasan percobaan/jeda progresif. State pembatasan tidak boleh hilang hanya karena aplikasi ditutup. | M2/M6 | management/application/pin_hasher.dart, management_service.dart, management_session_provider.dart, pin_screen.dart; M2-NOTES | M2-01/02; PIN 0001, KDF nyata, reopen/lockout, monotonic/soft IME, rotation/recovery, Android UI | verified (M2; emulator, profil HP/rilis pending) |
| R03-009 | [§3 L88](SPEC.md) | Verifikasi hak pengelolaan di service/tindakan penting, bukan hanya menyembunyikan tombol. Kunci kembali saat aplikasi masuk latar belakang atau setelah tidak aktif, dengan default sesi pengelolaan lima menit. | M2/M6 | management/application/pin_hasher.dart, management_service.dart, management_session_provider.dart, pin_screen.dart; M2-NOTES | M2-01/02; PIN 0001, KDF nyata, reopen/lockout, monotonic/soft IME, rotation/recovery, Android UI  Audit14Oct: FIX-05 queued read authorization; [M1_M4_BUGFIX_REPORT](M1_M4_BUGFIX_REPORT.md); | verified (M2; emulator, profil HP/rilis pending) |
| R03-010 | [§3 L89](SPEC.md) | Ubah PIN memerlukan PIN lama atau mekanisme pemulihan yang sah. Sediakan kode pemulihan acak yang kuat, ditampilkan saat penyiapan dan dapat diperbarui setelah verifikasi. Simpan verifikatornya, bukan kode plaintext; jelaskan penyimpanan kode di luar perangkat. Jangan membuat tombol reset PIN tanpa pemeriksaan. | M2/M6 | management/application/pin_hasher.dart, management_service.dart, management_session_provider.dart, pin_screen.dart; M2-NOTES | M2-01/02; PIN 0001, KDF nyata, reopen/lockout, monotonic/soft IME, rotation/recovery, Android UI  Audit14Oct: FIX-02 credential compare-and-swap; [M1_M4_BUGFIX_REPORT](M1_M4_BUGFIX_REPORT.md); | verified (M2; emulator, profil HP/rilis pending) |
| R03-011 | [§3 L90](SPEC.md) | Dokumentasikan batas perlindungan PIN pendek dan prosedur jika PIN/kode pemulihan hilang. Jangan menyamakan hash PIN dengan enkripsi database. | M2/M6 | management/application/pin_hasher.dart, management_service.dart, management_session_provider.dart, pin_screen.dart; M2-NOTES | M2-01/02; PIN 0001, KDF nyata, reopen/lockout, monotonic/soft IME, rotation/recovery, Android UI | verified (M2; emulator, profil HP/rilis pending) |
| R03-012 | [§3 L91](SPEC.md) | Audit pada versi ini mencatat mode/instalasi dan tindakan, bukan mengklaim identitas individu karena PIN digunakan bersama. | M2/M6 | management/application/pin_hasher.dart, management_service.dart, management_session_provider.dart, pin_screen.dart; M2-NOTES | M2-01/02; PIN 0001, KDF nyata, reopen/lockout, monotonic/soft IME, rotation/recovery, Android UI | verified (M2; emulator, profil HP/rilis pending) |
| R04-001 | [§4 L95](SPEC.md) | Gunakan Material 3 dengan dark mode default. Latar arang gelap, permukaan sedikit lebih terang, teks berkontras jelas, dan hijau mint untuk tindakan utama. Contoh arah warna: latar `#14191C`, permukaan `#1E262B`, aksen `#69DBC3`. Verifikasi contrast pairing, jangan hanya mengikuti warna contoh. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-002 | [§4 L97](SPEC.md) | Tulisan isi sekitar 16 sp; nominal total sekitar 28–32 sp. Pesan kesalahan harus terbaca, tidak dibuat sangat kecil. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-003 | [§4 L98](SPEC.md) | Area sentuh utama minimal 48 × 48 dp. Gunakan label untuk tindakan penting; status mempunyai teks/ikon selain warna. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-004 | [§4 L99](SPEC.md) | Mendukung TalkBack, keyboard, pembesaran tulisan, SafeArea, layar sempit, dan orientasi berbeda. Formulir tidak tertutup keyboard dan tidak overflow. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending  Audit14Oct: FIX-03/04 safe area/keyboard/sliver/preview; [M1_M4_BUGFIX_REPORT](M1_M4_BUGFIX_REPORT.md); | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-005 | [§4 L100](SPEC.md) | Tata letak mengikuti lebar ruang aplikasi, bukan sekadar nama perangkat. Pada layar sempit, susun vertikal. Pada ruang lebar yang cukup, pencarian/katalog di kiri dan keranjang di kanan. Pertahankan total/Bayar mudah dijangkau. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-006 | [§4 L101](SPEC.md) | Jangan tampilkan navigasi bawah, dashboard, laporan, HPP, atau menu gudang pada awal kasir. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-007 | [§4 L102](SPEC.md) | Header kasir: nama toko, tombol `Hutang`, dan `Kelola` dengan ikon kunci. Kelola meminta PIN sebelum memperlihatkan pilihan pengelolaan. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-008 | [§4 L103](SPEC.md) | Di Gudang, gunakan bagian `Barang`, `Kategori`, dan `Supplier`, pencarian, serta tombol tambah yang jelas. Riwayat, laporan, dan pengaturan berada dalam pengelolaan. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R04-009 | [§4 L104](SPEC.md) | Gunakan istilah sehari-hari: `Harga beli`, `Harga jual`, `Barang masuk`, `Sisa hutang`. Identitas internal, nama tabel, dan detail protokol tidak ditampilkan sebagai pekerjaan pengguna. | M1/M2/M3/M6 | app/theme + foundation/management/inventory/settings presentation | FND-12 + M2-09; PIN 3 ukuran text 2x/keyboard, Android flow; TalkBack/UI final pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R05-001 | [§5 L108](SPEC.md) | Pisahkan `id` internal, kode toko/SKU, dan barcode: | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-002 | [§5 L110](SPEC.md) | `id` wajib, stabil, otomatis oleh lapisan data, unik, dan tidak dapat diedit pengguna. Pilih format yang terdokumentasi dan sesuai kemungkinan migrasi. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-003 | [§5 L111](SPEC.md) | SKU boleh diisi manual atau dibuat otomatis. Tombol `Buat kode` opsional, tetapi menyimpan tanpa mengisinya tetap menghasilkan kode unik. Terapkan constraint unik dan tangani benturan; jangan mengandalkan timestamp saja. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-004 | [§5 L112](SPEC.md) | Barcode kemasan opsional, disimpan sebagai teks untuk mempertahankan nol di depan. Nilai kosong adalah `NULL`. Barcode yang terisi tidak boleh ambigu antarproduk, termasuk produk arsip; arahkan pemulihan jika kode sudah dimiliki produk arsip. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-005 | [§5 L113](SPEC.md) | Nama, harga jual, kategori, alias pencarian, stok minimum, dan pengaturan kedaluwarsa disimpan pada produk sesuai kebutuhan. Jumlah stok default nol, tidak `NULL` dan tidak negatif. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-006 | [§5 L114](SPEC.md) | Simpan nominal jual/bayar dalam integer minor units sesuai currency_code/currency_scale; IDR tetap integer rupiah tanpa x100. Money membawa metadata dan memeriksa mismatch/overflow. Biaya rata-rata memakai fixed-point 10^6 per minor unit terpisah dari scale mata uang; hindari floating point biner dalam bisnis uang. Contoh rupiah pada bagian 10 tetap berlaku untuk IDR. | M1/M2 + L10N/Money | core/money/, value_types, schema V4, inventory_service | LC-05/06/09, money_test + locale_currency_suite, regresi M2 | verified (M2 inventory; sale/payment service M3 pending) |
| R05-007 | [§5 L116](SPEC.md) | CRUD Barang, Kategori, dan Supplier: | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-008 | [§5 L118](SPEC.md) | Relasi kategori menggunakan `category_id`; UI memilih/mencari nama. Izinkan barang tanpa kategori dengan tampilan `Belum dikategorikan` agar input awal tetap mudah. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-009 | [§5 L119](SPEC.md) | Supplier opsional: `id` otomatis, `name` wajib hanya jika record supplier dibuat, `contact_number` opsional berbentuk teks, serta metadata/arsip internal. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-010 | [§5 L120](SPEC.md) | Supplier aktual terutama dicatat pada penerimaan/restock; `supplier_id` boleh `NULL`. Produk yang sama bisa diterima dari supplier berbeda. Tidak perlu membuat supplier dummy atau mewajibkan pengguna menyimpan sales yang hanya datang sekali. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-011 | [§5 L121](SPEC.md) | Dropdown suggestion untuk relasi dan tambah cepat jika pengguna ingin menyimpan master baru. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-012 | [§5 L122](SPEC.md) | Pencarian pada masing-masing bagian. Daftar produk minimal menampilkan nama, harga jual, stok, dan peringatan relevan. Detail memungkinkan restock, perubahan harga, dan arsip. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R05-013 | [§5 L123](SPEC.md) | Saat membuat barang, tampilkan nama dan harga jual sebagai input utama. Bagian `Stok awal & harga beli`, `Kode, barcode & kategori`, serta `Peringatan stok & kedaluwarsa` dapat dibuka sesuai kebutuhan. Jika stok awal lebih dari nol, harga beli wajib agar HPP dapat dihitung. | M1/M2 | inventory/application/inventory_service.dart; product_form/relation_field/master_list/inventory_screen; schema V3 | M2-03/04; CRUD/NULL/unique/archived barcode/supplier history, dropdown Android | verified (M2) |
| R06-001 | [§6 L127](SPEC.md) | Layar pertama: `Cari barang → Daftar belanja → Total → Bayar`. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-002 | [§6 L129](SPEC.md) | Pencarian: | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-003 | [§6 L131](SPEC.md) | Satu kolom menerima nama, SKU, atau barcode. Exact match barcode/SKU tidak boleh diganti fuzzy match secara diam-diam. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-004 | [§6 L132](SPEC.md) | Support scanner yang mengirim input seperti keyboard, termasuk akhiran Enter. Pemindaian berhasil langsung menambahkan satu unit dan menyiapkan input berikutnya. Kamera bukan syarat versi ini. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (Enter events software; physical scanner/OEM unverified) |
| R06-005 | [§6 L133](SPEC.md) | Scan barang sama menambah quantity pada baris yang sama, bukan membuat baris baru. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-006 | [§6 L134](SPEC.md) | Pencarian nama menggunakan suggestion; pengguna memilih hasil untuk menambahkan barang. Jangan memilih hasil pertama otomatis hanya karena pengguna mengetik. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-007 | [§6 L135](SPEC.md) | Contoh `Le Minerale` dapat ditemukan melalui `mineral`, `lemineral`, `le`, serta `air`/`minum` jika kategori, tag, atau aliasnya relevan. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-008 | [§6 L136](SPEC.md) | Gunakan normalisasi nama, bentuk tanpa spasi, pencarian awalan token, kategori, dan alias. Jangan hanya memuat seluruh tabel lalu menjalankan `contains()` di Dart. Tidak perlu AI untuk pencarian ini. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-009 | [§6 L137](SPEC.md) | Prioritas hasil: kode/barcode tepat, nama tepat, awalan nama/token, alias, kemudian kategori. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-010 | [§6 L138](SPEC.md) | Gunakan debounce sekitar 250–300 ms untuk ketikan; scanner exact match diproses segera. Batasi suggestion dan abaikan hasil query lama yang datang terlambat. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-011 | [§6 L139](SPEC.md) | Pilih index/FTS sesuai kemampuan SQLite target; periksa FTS5 dan sediakan fallback. Index B-tree biasa jangan diklaim otomatis mempercepat `LIKE '%kata%'`. Parameterize SQL dan sanitasi sintaks pencarian. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-012 | [§6 L140](SPEC.md) | Tombol X hanya membersihkan pencarian. Barang tidak ditemukan atau stok habis menampilkan pesan dekat input. Produk habis dapat terlihat di hasil, tetapi tidak dapat ditambahkan. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-013 | [§6 L142](SPEC.md) | Keranjang: | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-014 | [§6 L144](SPEC.md) | Baris berisi nama, harga satuan, quantity, total baris, tombol minus/plus, dan hapus. Quantity dapat diketuk untuk input angka banyak; unit bulat positif dan validasi stok. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-015 | [§6 L145](SPEC.md) | Total/harga hasil perhitungan tidak diedit langsung oleh kasir. Tambahan barang melampaui stok layak jual ditolak. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-016 | [§6 L146](SPEC.md) | Daftar dapat digulir; total dan tombol Bayar tetap tersedia. Tombol `Kosongkan` meminta konfirmasi jika berisi barang dan memberikan undo yang sesuai. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-017 | [§6 L147](SPEC.md) | Simpan draft keranjang lokal agar restart/crash tidak langsung menghilangkan belanja. Draft belum merupakan penjualan atau pengurangan stok. Validasi ulang draft ketika dibuka. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R06-018 | [§6 L148](SPEC.md) | Jika harga berubah sejak masuk keranjang, beri tahu dan minta penerimaan harga terbaru sebelum checkout; jangan mengubah total diam-diam. Stok juga selalu diperiksa ulang saat checkout. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-001 | [§7 L152](SPEC.md) | Panel pembayaran memuat total serta pilihan `Lunas`, `Sebagian hutang`, dan `Hutang semua`. Lunas menjadi default. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-002 | [§7 L154](SPEC.md) | Lunas tidak meminta nama/HP, uang yang diserahkan, atau kembalian. Pembayaran yang dicatat sama dengan total; aplikasi tidak mengklaim telah memverifikasi uang fisik atau memproses payment gateway. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-003 | [§7 L155](SPEC.md) | Sebagian hutang menampilkan nominal dibayar, nama pelanggan, HP opsional, dan sisa hutang otomatis. Nominal dibayar harus lebih dari nol dan kurang dari total. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-004 | [§7 L156](SPEC.md) | Hutang semua mencatat dibayar nol dan meminta nama pelanggan; HP tetap opsional. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-005 | [§7 L157](SPEC.md) | Hutang melekat pada transaksi, bukan pada setiap baris barang. `Hutang = total − pembayaran yang dicatat`. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-006 | [§7 L158](SPEC.md) | Gunakan `customer_id`, bukan nama sebagai primary key atau unique key. Nama sama memunculkan suggestion pelanggan untuk dipilih, bukan otomatis menggabungkan semua orang dengan nama sama. Pengguna dapat membuat pelanggan berbeda dengan nama sama. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-007 | [§7 L159](SPEC.md) | HP disimpan sebagai teks dan hanya diminta ketika relevan. Jangan membaca phonebook perangkat. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-008 | [§7 L161](SPEC.md) | Daftar hutang adalah halaman dengan pencarian nama, saldo aktif, detail transaksi, dan `Catat pembayaran`. Satu pembayaran dapat dialokasikan ke beberapa transaksi; default lunasi transaksi tertua dahulu dan tampilkan rinciannya sebelum konfirmasi. Pembayaran tidak boleh melampaui saldo yang akan dilunasi. Simpan pembayaran dan alokasinya secara atomik. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R07-009 | [§7 L163](SPEC.md) | Jangan mengedit saldo atau menghapus hutang lunas langsung. Saldo dihitung dari penjualan dan pembayaran; data lunas tidak muncul di daftar aktif tetapi tetap tersedia di riwayat. Koreksi pembayaran dilakukan dengan reversal yang dapat ditelusuri dan perlindungan PIN. | M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R08-001 | [§8 L167](SPEC.md) | Semua perubahan checkout berada dalam satu transaksi database: | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-002 | [§8 L169](SPEC.md) | Verifikasi akses/data keranjang dan periksa stok layak jual terbaru. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-003 | [§8 L170](SPEC.md) | Periksa status produk, harga, biaya, serta batch. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-004 | [§8 L171](SPEC.md) | Kurangi stok dengan update bersyarat dan periksa jumlah baris yang berubah. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-005 | [§8 L172](SPEC.md) | Simpan `sale_transactions` dan `sale_transaction_items` dengan snapshot nama/kode, harga jual, quantity, dan HPP saat itu. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-006 | [§8 L173](SPEC.md) | Simpan alokasi batch dan `stock_history`. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-007 | [§8 L174](SPEC.md) | Simpan pelanggan bila diperlukan, pembayaran/alokasi, serta referensi piutang. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-008 | [§8 L175](SPEC.md) | Tandai draft sudah diselesaikan dan commit seluruh perubahan. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-009 | [§8 L177](SPEC.md) | Jika satu langkah gagal, rollback seluruh transaksi. Gunakan objek transaksi sqflite secara konsisten. Tambahkan constraint stok nonnegatif dan validasi bisnis; jangan hanya memeriksa angka dari Provider sebelum transaksi. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-010 | [§8 L179](SPEC.md) | Nonaktifkan konfirmasi selama penyimpanan; berikan identitas unik satu upaya checkout dan constraint/idempotensi agar tap ganda atau retry tidak membuat penjualan baru. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-011 | [§8 L180](SPEC.md) | Draft ditandai selesai/dihapus secara konsisten dengan commit. Jika aplikasi mati setelah commit tetapi sebelum UI dibersihkan, pembukaan berikutnya mengenali transaksi sudah selesai, bukan menjual draft lagi. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-012 | [§8 L181](SPEC.md) | Jika checkout gagal, keranjang dan input pembayaran dapat dipulihkan untuk koreksi. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R08-013 | [§8 L182](SPEC.md) | Hanya setelah commit tawarkan cetak struk. Stok dikurangi tepat sekali; tidak diperbarui lagi setelah cetak. | M3/M5 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; printing follows committed sale. Physical first/copy/failure/reconnect plus independent two-sale stock/HPP/debt audit PASS on Poco58mm. Partial-write/paper-out/80mm physical unverified. |
| R08-014 | [§8 L183](SPEC.md) | Gagal cetak tidak membatalkan penjualan. Cetak ulang membaca transaksi tersimpan dan tidak membuat penjualan/HPP/pengurangan stok baru. | M1/M3 | Rencana: CheckoutService + repository executor dbTxn | Rencana: Concurrent stok terakhir, fault tiap tahap, double submit/crash recovery | pending |
| R08-015 | [§8 L184](SPEC.md) | Pencegahan stok minus berlaku untuk operasi pada database lokal yang sama. Jangan mengklaim ini menyelesaikan checkout serentak pada dua perangkat terpisah. | M1/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R09-001 | [§9 L188](SPEC.md) | Restock memasukkan jumlah positif dan harga beli per unit, dengan supplier opsional. Catat penerimaan, detail, batch bila relevan, pembaruan stok/valuasi, dan riwayat dalam satu transaksi. Nilai stok tidak boleh diubah bebas melalui edit produk. | M2 | inventory_service.dart, stock_rules.dart, inventory presentation; core/time/store_clock.dart | M2-04/05/06/07; receipt rollback/retry, supplier NULL, expiry/Jakarta midnight, waste/count/reconcile | verified (M2) |
| R09-002 | [§9 L190](SPEC.md) | Stok minimum per produk, default awal 5 dan dapat diubah. Peringatan jika stok layak jual `< min_stock`; sediakan cara menonaktifkan peringatan per produk. | M2 | inventory_service.dart, stock_rules.dart, inventory presentation; core/time/store_clock.dart | M2-04/05/06/07; receipt rollback/retry, supplier NULL, expiry/Jakarta midnight, waste/count/reconcile | verified (M2) |
| R09-003 | [§9 L191](SPEC.md) | Produk mempunyai opsi `Pantau kedaluwarsa`. Tanggal dicatat per penerimaan/batch, bukan satu tanggal pada master produk. | M2 | inventory_service.dart, stock_rules.dart, inventory presentation; core/time/store_clock.dart | M2-04/05/06/07; receipt rollback/retry, supplier NULL, expiry/Jakarta midnight, waste/count/reconcile | verified (M2) |
| R09-004 | [§9 L192](SPEC.md) | Tanggal boleh tidak dicatat agar pengguna tetap dapat memasukkan barang; tampilkan status `Tanggal belum dicatat` dan jangan menganggap tanggal yang hilang pasti aman atau menghasilkan notifikasi kedaluwarsa palsu. | M2 | inventory_service.dart, stock_rules.dart, inventory presentation; core/time/store_clock.dart | M2-04/05/06/07; receipt rollback/retry, supplier NULL, expiry/Jakarta midnight, waste/count/reconcile | verified (M2) |
| R09-005 | [§9 L193](SPEC.md) | Alokasikan penjualan FEFO untuk batch yang bertanggal; tentukan perlakuan batch tanpa tanggal secara konsisten dan dokumentasikan. Jangan tampilkan pengelolaan batch sebagai tugas tambahan pengguna. | M2/M3 | stock_rules.dart allocateFefo | M2-06; FEFO primitive diuji; checkout/alokasi SQL penjualan M3 pending | partial (M2) |
| R09-006 | [§9 L194](SPEC.md) | Bedakan stok fisik, stok layak jual, dan stok kedaluwarsa. Default barang tidak layak jual mulai tanggal kedaluwarsa yang dicatat; aturan batas tanggal dijelaskan konsisten pada UI dan pengujian. | M2 | inventory_service.dart, stock_rules.dart, inventory presentation; core/time/store_clock.dart | M2-04/05/06/07; receipt rollback/retry, supplier NULL, expiry/Jakarta midnight, waste/count/reconcile | verified (M2) |
| R09-007 | [§9 L195](SPEC.md) | Barang kedaluwarsa tidak otomatis dianggap sudah dibuang. Pengeluaran karena rusak/kedaluwarsa dicatat sebagai penyesuaian stok dan nilai persediaan dengan alasan. | M2 | inventory_service.dart, stock_rules.dart, inventory presentation; core/time/store_clock.dart | M2-04/05/06/07; receipt rollback/retry, supplier NULL, expiry/Jakarta midnight, waste/count/reconcile | verified (M2) |
| R09-008 | [§9 L196](SPEC.md) | Notifikasi mendekati kedaluwarsa hanya untuk batch bertanggal dengan jumlah tersisa, dalam rentang lima hari kalender sebelum batasnya. | M2/M5 | inventory_service.dart summary upcoming + model/list warning | M2-06; kondisi lima hari/remaining; penayangan notifikasi M5 pending ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented with per-batch remaining quantity/calendar window and alert evaluation/dedup tests; default5days/config preserved. Low-stock OS manual delivery PASS; actual dated-expiry OS delivery not separately verified. |
| R09-009 | [§9 L197](SPEC.md) | Stok opname membandingkan jumlah fisik dengan catatan dan membuat penyesuaian selisih dengan alasan, waktu, serta valuasi. Perlindungan PIN berlaku. Jangan menimpa history atau mengubah transaksi lama. | M2 | inventory_service.dart, stock_rules.dart, inventory presentation; core/time/store_clock.dart | M2-04/05/06/07; receipt rollback/retry, supplier NULL, expiry/Jakarta midnight, waste/count/reconcile | verified (M2) |
| R09-010 | [§9 L199](SPEC.md) | `stock_history` mencakup stok awal, restock, penjualan, penyesuaian, rusak/kedaluwarsa, dan reversal. Simpan referensi sumber serta delta jumlah/nilai yang cukup untuk rekonsiliasi. Riwayat bersifat append-only; koreksi menambah entri pembalik. | M2/M3 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R10-001 | [§10 L203](SPEC.md) | Gunakan moving weighted average: | M2/M3/M4 | stock_rules.dart + inventory_service.dart + price_history/stock_history; M2-NOTES | M2-05/07/08; average 9000, cost removal 27000, residue zero, price edits/undo ledger | verified (inventory M2) |
| R10-002 | [§10 L205](SPEC.md) | `biaya rata-rata baru = (nilai stok lama + biaya barang masuk) / jumlah stok setelah penerimaan`. | M2/M3/M4 | stock_rules.dart + inventory_service.dart + price_history/stock_history; M2-NOTES | M2-05/07/08; average 9000, cost removal 27000, residue zero, price edits/undo ledger | verified (inventory M2) |
| R10-003 | [§10 L207](SPEC.md) | Average cost berubah karena penerimaan/penyesuaian valuasi yang sah, bukan karena harga jual diedit. | M2/M3/M4 | stock_rules.dart + inventory_service.dart + price_history/stock_history; M2-NOTES | M2-05/07/08; average 9000, cost removal 27000, residue zero, price edits/undo ledger | verified (inventory M2) |
| R10-004 | [§10 L208](SPEC.md) | FEFO memilih batch fisik, sedangkan moving average menentukan HPP. Keduanya digunakan dengan konsisten. | M2/M3/M4 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R10-005 | [§10 L209](SPEC.md) | Simpan nilai persediaan dan presisi biaya; dokumentasikan pembulatan/alokasi residu agar persediaan yang benar-benar habis tidak meninggalkan nilai sisa hanya karena pembulatan. | M2/M3/M4 | stock_rules.dart + inventory_service.dart + price_history/stock_history; M2-NOTES | M2-05/07/08; average 9000, cost removal 27000, residue zero, price edits/undo ledger | verified (inventory M2) |
| R10-006 | [§10 L210](SPEC.md) | HPP setiap penjualan disimpan sebagai snapshot. Restock atau edit harga kemudian tidak menghitung ulang laba transaksi lama. | M2/M3/M4 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R10-007 | [§10 L211](SPEC.md) | Simpan `price_history` untuk perubahan harga jual dengan nilai sebelum/sesudah dan waktu. Harga beli aktual terdapat pada penerimaan; perubahan biaya persediaan tetap dapat ditelusuri. | M2/M3/M4 | stock_rules.dart + inventory_service.dart + price_history/stock_history; M2-NOTES | M2-05/07/08; average 9000, cost removal 27000, residue zero, price edits/undo ledger | verified (inventory M2) |
| R10-008 | [§10 L212](SPEC.md) | Hutang dan pelunasannya tidak mengubah HPP. Pelunasan bukan penjualan atau laba baru. Piutang tak tertagih, jika kelak ditambahkan, bukan HPP barang. | M2/M3/M4 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R10-009 | [§10 L214](SPEC.md) | Laporan yang tersedia: penjualan, HPP, laba kotor bulan ini, pembayaran yang dicatat pada periode, saldo piutang, serta ringkasan persediaan. Gunakan label `Laba kotor`, karena biaya operasional belum dicatat. Pisahkan pembayaran piutang lama dari penjualan baru. Pembatalan memperhitungkan pembalikan pada periode yang didokumentasikan, tanpa menghapus fakta transaksi asli. | M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R10-010 | [§10 L216](SPEC.md) | Contoh wajib benar: stok 10 × Rp8.000 ditambah 10 × Rp10.000 menghasilkan biaya rata-rata Rp9.000. Penjualan 3 × Rp12.000 menghasilkan penjualan Rp36.000, HPP Rp27.000, laba kotor Rp9.000. Jika dibayar Rp10.000, saldo piutang Rp26.000; pelunasan berikutnya tidak menambah penjualan atau laba kotor. | M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R11-001 | [§11 L220](SPEC.md) | Hapus keranjang: snackbar `Urungkan` sekitar lima detik. Undo memulihkan perubahan tersebut tanpa menimpa perubahan lain yang dilakukan sesudahnya. | M2/M3/M4 | Rencana: ProtectedCorrectionService + append-only ledger | Rencana: Undo intervening changes, dependency reversal, ledger/rekonsiliasi/arsip | pending |
| R11-002 | [§11 L221](SPEC.md) | Kosongkan keranjang: konfirmasi dan undo dengan aturan yang sama. | M2/M3/M4 | Rencana: ProtectedCorrectionService + append-only ledger | Rencana: Undo intervening changes, dependency reversal, ledger/rekonsiliasi/arsip | pending |
| R11-003 | [§11 L222](SPEC.md) | Arsip barang: konfirmasi, ubah `is_deleted`, dan sediakan undo/pemulihan. Barang arsip tidak dapat dijual lagi tetapi transaksi lama tetap terbaca. | M2/M3/M4 | inventory_service archive/undo/restore + master archive + presentation | M2-03/08; stock/category protection and supplier history; sale eligibility M3 pending | partial (M2) |
| R11-004 | [§11 L223](SPEC.md) | Edit harga: undo hanya jika belum ada perubahan lanjutan yang membuat pemulihan tidak sah; simpan riwayat pemulihan. | M2/M3/M4 | inventory_service edit/undo/reverseReceipt + inventory_operations/price_history | M2-07/08; expected revision, dependencies, exact reversal, no txn during snackbar | verified (M2 inventory) |
| R11-005 | [§11 L224](SPEC.md) | Restock salah: reversal atomik hanya jika belum ada pergerakan stok/valuasi berikutnya yang bergantung padanya. Jika sudah ada, arahkan koreksi melalui penyesuaian yang benar; jangan mengembalikan average lama secara naif. | M2/M3/M4 | inventory_service edit/undo/reverseReceipt + inventory_operations/price_history | M2-07/08; expected revision, dependencies, exact reversal, no txn during snackbar | verified (M2 inventory) |
| R11-006 | [§11 L225](SPEC.md) | Jangan menahan transaksi database terbuka selama menunggu batas waktu undo. | M2/M3/M4 | inventory_service edit/undo/reverseReceipt + inventory_operations/price_history | M2-07/08; expected revision, dependencies, exact reversal, no txn during snackbar | verified (M2 inventory) |
| R11-007 | [§11 L226](SPEC.md) | Penjualan/pembayaran yang sudah commit dikoreksi melalui operasi pembatalan resmi dengan PIN, alasan, dan riwayat. Jangan hard-delete transaksi. | M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R11-008 | [§11 L227](SPEC.md) | Untuk versi pertama, pembatalan penjualan penuh hanya diizinkan jika barang benar-benar kembali dan tidak ada pelunasan piutang lanjutan yang membuat pembatalan pembayaran ambigu. Kondisi lain ditolak dengan penjelasan sampai alur koreksinya tersedia. | M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R11-009 | [§11 L228](SPEC.md) | Pembatalan penjualan membalik stok, valuasi menggunakan biaya snapshot yang sesuai, HPP, dan catatan pembayaran/piutang secara atomik. Perhitungan rata-rata saat ini diperbarui sesuai nilai stok hasil pembalikan; jangan mengubah HPP transaksi lain yang sudah selesai. Batch kedaluwarsa yang kembali tetap tidak layak jual. Pembalikan catatan pembayaran tidak otomatis memindahkan uang fisik; konfirmasi pengguna harus menjelaskan bahwa pengembalian barang/dana yang relevan ditangani di toko. | M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R11-010 | [§11 L229](SPEC.md) | Barang dengan stok tersisa memerlukan penanganan stok sebelum arsip. Kategori yang masih digunakan harus dipindahkan ke kategori pengganti atau pengarsipannya ditolak dengan penjelasan. Supplier arsip tetap dapat dibaca pada penerimaan lama. | M2/M3/M4 | inventory_service archive/undo/restore + master archive + presentation | M2-03/08; stock/category protection and supplier history; sale eligibility M3 pending | partial (M2) |
| R11-011 | [§11 L230](SPEC.md) | Jangan menghapus riwayat keuangan otomatis demi mengecilkan database. Hindari gambar/riwayat duplikat dan batasi ukuran logo serta retensi backup. | M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (immutable retention verified; logo/backup-size/retention policy M5 pending) |
| R12-001 | [§12 L234](SPEC.md) | Implementasikan dukungan Android untuk printer thermal Bluetooth ESC/POS yang kompatibel. Pisahkan transport printer dan format struk. Target utama Iware MP-581RL/RPP02N 58 mm melalui Bluetooth Classic SPP; gunakan adapter native yang sesuai versi Android/Flutter, dokumentasikan kemampuan aktual dan uji kertas nyata. BLE/USB serta hardware 80 mm belum didukung atau dibuktikan oleh profil generik saja. Jangan mengklaim semua printer dapat digunakan. | M5 | features/printer; ReceiptLayout/PrintQueue/StoreLogoService; native PrinterBluetooth; PRINTER_SETUP_AND_CALIBRATION | Windows settings8+queue7 PASS; native Poco settings8PASS51s; P-MAN01..28, post-printer SQL audit1PASS3s; C20 report (historical rows saved evidence/m5-20261017/requirements-printer-before-c20.md) | Implemented; Poco/Iware58mm physical paper PASS reported. 80mm hardware/other models UNVERIFIED. |
| R12-002 | [§12 L236](SPEC.md) | Pengaturan pencarian/pemilihan perangkat, koneksi, printer tersimpan, test print, profil lebar kertas 58/80 mm, dan lebar cetak aktual yang sesuai printer. | M5 | features/printer; ReceiptLayout/PrintQueue/StoreLogoService; native PrinterBluetooth; PRINTER_SETUP_AND_CALIBRATION | Windows settings8+queue7 PASS; native Poco settings8PASS51s; P-MAN01..28, post-printer SQL audit1PASS3s; C20 report (historical rows saved evidence/m5-20261017/requirements-printer-before-c20.md) | Saved selection/status/connect/discovery-cancel/Bluetooth OFF→ON PASS reported P01..27; native Poco8PASS/C20 regression. C20 release update/preservation and Poco OEM deny/retry/regrant PASS manual reported P29. |
| R12-003 | [§12 L237](SPEC.md) | Izin Bluetooth sesuai versi Android, diminta saat fitur dipakai. Tangani izin ditolak, Bluetooth mati, perangkat terputus, dan timeout. Kegagalan printer tidak menghalangi penjualan. | M5 | features/printer; ReceiptLayout/PrintQueue/StoreLogoService; native PrinterBluetooth; PRINTER_SETUP_AND_CALIBRATION | Windows settings8+queue7 PASS; native Poco settings8PASS51s; P-MAN01..28, post-printer SQL audit1PASS3s; C20 report (historical rows saved evidence/m5-20261017/requirements-printer-before-c20.md) | Printer off/not-sent/reconnect/no-autoprint PASS reported; P28 denied-permission PIN loop FAIL. C20 host/JVM/Poco+DV native PASS; Poco OEM denial/retry/regrant PASS manual P29. Partial-write/paper-out physical UNVERIFIED. |
| R12-004 | [§12 L238](SPEC.md) | Pengaturan font bawaan yang didukung, ukuran normal/besar, tebal, dan logo. Jangan menjanjikan font bebas tanpa jalur raster dan pengujian yang benar. | M5 | features/printer; ReceiptLayout/PrintQueue/StoreLogoService; native PrinterBluetooth; PRINTER_SETUP_AND_CALIBRATION | Windows settings8+queue7 PASS; native Poco settings8PASS51s; P-MAN01..28, post-printer SQL audit1PASS3s; C20 report (historical rows saved evidence/m5-20261017/requirements-printer-before-c20.md) | Font18/24/32 and monochrome logo on actual58mm paper PASS user-reported; other geometries/logo sizes/80mm not implied. |
| R12-005 | [§12 L239](SPEC.md) | Struk memuat logo opsional, nama toko, alamat/WA jika diisi, nomor transaksi, waktu, nama barang, quantity, harga satuan, total baris, total transaksi, pembayaran dicatat, sisa hutang/pelanggan jika relevan, dan footer ucapan terima kasih. | M5 | features/printer; ReceiptLayout/PrintQueue/StoreLogoService; native PrinterBluetooth; PRINTER_SETUP_AND_CALIBRATION | Windows settings8+queue7 PASS; native Poco settings8PASS51s; P-MAN01..28, post-printer SQL audit1PASS3s; C20 report (historical rows saved evidence/m5-20261017/requirements-printer-before-c20.md) | Wholesale partial-debt and retail paid physical receipts PASS reported P11/P22; post-printer native SQL facts PASS. Optional address/WA/footer variations not separately verified. |
| R12-006 | [§12 L240](SPEC.md) | Preview struk dan cetak ulang dari riwayat. Salinan ditandai `SALINAN`. Jangan menyatakan printer pasti telah mencetak hanya karena data berhasil dikirim; tangani keterbatasan status perangkat dan risiko cetak ganda secara jujur. | M5 | features/printer; ReceiptLayout/PrintQueue/StoreLogoService; native PrinterBluetooth; PRINTER_SETUP_AND_CALIBRATION | Windows settings8+queue7 PASS; native Poco settings8PASS51s; P-MAN01..28, post-printer SQL audit1PASS3s; C20 report (historical rows saved evidence/m5-20261017/requirements-printer-before-c20.md) | Repeated completed first print blocked, cancel copy/no paper, confirmed SALINAN/recovery copy PASS reported; two-sale HPP/payment/stock/job audit1PASS. Physical concurrent doubletap/ambiguous partial send UNVERIFIED. |
| R12-007 | [§12 L241](SPEC.md) | Logo dioptimalkan untuk thermal dan tidak disimpan ulang pada setiap transaksi. | M5 | features/printer; ReceiptLayout/PrintQueue/StoreLogoService; native PrinterBluetooth; PRINTER_SETUP_AND_CALIBRATION | Windows settings8+queue7 PASS; native Poco settings8PASS51s; P-MAN01..28, post-printer SQL audit1PASS3s; C20 report (historical rows saved evidence/m5-20261017/requirements-printer-before-c20.md) | SAF synthetic-logo import/apply/preview and physical output PASS reported; automated manifest/logo5 cases. Single stored asset/no financial writes covered by code/tests, not inferred solely from paper. |
| R13-001 | [§13 L245](SPEC.md) | Sediakan ekspor/restore berkas lokal, serta Google Drive opsional. Gunakan snapshot SQLite konsisten; jangan hanya menyalin `.db` aktif dan mengabaikan WAL. Pilih metode yang benar-benar tersedia pada plugin/runtime; bila perlu, hentikan penulisan sebentar melalui koordinator database dan buka kembali dengan aman. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore |DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN01..05 manual SAF create/cancel/save, C22 before audit two private archive digests; public export SHA read-only | Native fixture restore scopes PASS; manual local create/SAF cancel+export PASS reported. Filename dialog native10Poco/host PASS, B-MAN06 actual Poco keyboard and B-MAN07 prefill/export PASS reported; SAF import cancel B-MAN08 PASS reported; C23 native bad-key rejection13+1 per-device PASS. B-MAN09R rejection/B-MAN10 correct-code preview PASS reported; B-MAN12–18 actual local restore reported + C24 safety3archive/native audit PASS; real Drive restore pending; not power-loss proof |
| R13-002 | [§13 L247](SPEC.md) | Paket backup memuat database, logo, metadata versi skema/aplikasi, identitas toko, timestamp, dan checksum. Jangan memasukkan token Google, rahasia aplikasi, kode pemulihan plaintext, atau kunci perangkat. Jelaskan bahwa backup memuat data toko/pelanggan. Arsip wajib terenkripsi dan terautentikasi sesuai keputusan M5: recovery kuat yang portable, terpisah dari PIN empat digit dan key Keystore instalasi. Tidak ada fallback arsip plaintext; kehilangan recovery dapat membuat backup tidak dapat dipulihkan. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT | B-MAN12–18 local SAF restore reported + C24 native safety3archives/logo/business23 PASS; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-003 | [§13 L249](SPEC.md) | Google Drive: | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | Drive mock11/calendar2/retry3PASS, headless native probe1PASS; policy/retention/namespace tests; GOOGLE_DRIVE_SETUP/M5_TEST_REPORT; D-AUTO-LIVE01 real worker8uploads/retention7/reader1PASS3s, C29 host50/native2per device/strict13archive PASS ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; real A manual/restore/controlled worker/retention and B read-only separation PASS scoped; D-MAN17 disconnect confirmed native; final13archive/3-role audit and original v6 restoration PASS. See final report for unverified scenarios. |
| R13-004 | [§13 L251](SPEC.md) | Hubungkan akun dari Pengaturan dengan izin minimum sesuai kebutuhan. Default gunakan `appDataFolder` untuk backup aplikasi; jelaskan file tersebut dikelola dari aplikasi dan ekspor lokal tersedia untuk file yang ingin disimpan sendiri. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | Drive mock11/calendar2/retry3PASS, headless native probe1PASS; policy/retention/namespace tests; GOOGLE_DRIVE_SETUP/M5_TEST_REPORT; D-MAN04 upload status/history and D-MAN05 one real Drive archive listing and D-MAN06 downloaded selection UI PASS user report; D-MAN01 cancel generic feedback FAIL→C25 SDK host/native mocks PASS; D-MAN01R cancel/D-MAN02 pending account nyata PASS dilaporkan pengguna; D-MAN03 FAIL; D-CONFIG01 Drive API belum aktif reported; D-MAN03R accept/saved+autoOff PASS reported setelah enable pada C25 yang sama; C26 native policy connected/autoOff dan digest unchanged pada strict update PASS; D-AUTO-LIVE01 real worker8uploads/retention7/reader1PASS3s, C29 host50/native2per device/strict13archive PASS; C30/real B audit native before1PASS and strict after1PASS13archives ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; real appDataFolder OAuth/upload/list/download/restore on integration identity, B0/A-file unavailable separation PASS; local export retained. Ordinary distribution OAuth/runtime not installed or validated. |
| R13-005 | [§13 L252](SPEC.md) | Backup otomatis mempunyai switch terpisah, default mati. Sebelum aktivasi, jelaskan jenis data yang diunggah dan akun tujuan; pengguna memberikan persetujuan nyata. Mematikan atau memutus akun menghentikan pekerjaan berikutnya. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | Drive mock11/calendar2/retry3PASS, headless native probe1PASS; policy/retention/namespace tests; GOOGLE_DRIVE_SETUP/M5_TEST_REPORT; D-AUTO-LIVE01 real worker8uploads/retention7/reader1PASS3s, C29 host50/native2per device/strict13archive PASS; C30/real B audit native before1PASS and strict after1PASS13archives ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; explicit consent/defaultOff, manual On/Off/change-account/disconnect PASS reported; native disconnected guard and post-cleanup no M5 pending work PASS. Prior live OS cancellation transition/in-flight switch unverified. |
| R13-006 | [§13 L253](SPEC.md) | Jadwal memakai target harian zona toko dan batas penundaan yang ditetapkan Pemilik, dengan bawaan 21.00 dan tiga jam. Pemilik dan Kasir dapat menunda atau memulai jadwal berizin tanpa PIN. Status dan deadline dibagi dengan WorkManager. | M5/M5.10.1 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | Drive mock11/calendar2/retry3PASS, headless native probe1PASS; policy/retention/namespace tests; GOOGLE_DRIVE_SETUP/M5_TEST_REPORT; C28 focused1 subset/host48PASS, Poco1/DV1 mocked schedule UI, strict opt-in before/after5archives/policy/target21 PASS; M5_DRIVE_SCHEDULE_UI_C28; D-AUTO-LIVE01 real worker8uploads/retention7/reader1PASS3s, C29 host50/native2per device/strict13archive PASS ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; calendar/UTC/DST/catch-up/retry and schedule projection verified; real headless8 uploads after controlled trigger PASS. C31 needs-auth boundary/C32 persistent UI verified with SDK mocks/native SQLCipher. Natural21/reboot/Doze unverified. |
| R13-007 | [§13 L254](SPEC.md) | Backup manual, status terakhir berhasil/gagal, retry dengan backoff, dan batas retensi yang terdokumentasi, default tujuh versi berhasil. Jangan menghapus versi baik sebelum backup baru terverifikasi. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | Drive mock11/calendar2/retry3PASS, headless native probe1PASS; policy/retention/namespace tests; GOOGLE_DRIVE_SETUP/M5_TEST_REPORT; D-MAN04 upload status/history and D-MAN05 one real Drive archive listing and D-MAN06 downloaded selection UI PASS user report; D-AUTO-LIVE01 real worker8uploads/retention7/reader1PASS3s, C29 host50/native2per device/strict13archive PASS ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; real manual/8headless verified uploads and retention7 PASS; C32 persistent last automatic failure ID/EN/no raw code/PIN gate PASS. Other-origin real preservation and natural scheduler execution unverified. |
| R13-008 | [§13 L255](SPEC.md) | Gunakan nama/metadata unik untuk versi dan asal instalasi. Meskipun tidak mendukung sinkronisasi, jangan menimpa berkas backup dari instalasi lain secara diam-diam. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | Drive mock11/calendar2/retry3PASS, headless native probe1PASS; policy/retention/namespace tests; GOOGLE_DRIVE_SETUP/M5_TEST_REPORT; D-AUTO-LIVE01 real worker8uploads/retention7/reader1PASS3s, C29 host50/native2per device/strict13archive PASS ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; unique8remote IDs/origin namespace/guard and retention scopes verified. Real other-origin baseline was0, so cross-origin preservation claim remains unverified; no sync implemented. |
| R13-009 | [§13 L256](SPEC.md) | Dokumentasikan konfigurasi Google Cloud/OAuth, signing certificate, scope, dan konfigurasi build yang diperlukan tanpa mengarang credential. Fitur yang belum dikonfigurasi memberikan penjelasan dan ekspor lokal tetap bekerja. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | Drive mock11/calendar2/retry3PASS, headless native probe1PASS; policy/retention/namespace tests; GOOGLE_DRIVE_SETUP/M5_TEST_REPORT ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented setup documentation; integration OAuth/certificate/API configuration and real Google scopes verified. API-not-enabled was environment configuration; no invented credentials. Ordinary distribution signing/OAuth remains M6 validation. |
| R13-010 | [§13 L258](SPEC.md) | Restore: | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN08–18 reported; C24 actual post_restore/safety3archives/business23/nativePASS | Implemented; SAF/manual restore + native safety audit PASS on fixture; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-011 | [§13 L260](SPEC.md) | PIN, pemilihan versi, ringkasan backup, dan konfirmasi karena data aktif diganti. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN08–18 reported; C24 actual post_restore/safety3archives/business23/nativePASS | Implemented; SAF/manual restore + native safety audit PASS on fixture; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-012 | [§13 L261](SPEC.md) | Validasi format, checksum, integritas database, foreign key, skema, dan kompatibilitas migration sebelum penggantian. Cegah path traversal saat membaca arsip. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN08–18 reported; C24 actual post_restore/safety3archives/business23/nativePASS | Implemented; SAF/manual restore + native safety audit PASS on fixture; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-013 | [§13 L262](SPEC.md) | Buat backup keselamatan lokal sebelum restore. Hentikan transaksi sementara, lakukan penggantian yang aman, dan pulihkan data lama jika gagal. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN08–18 reported; C24 actual post_restore/safety3archives/business23/nativePASS | Implemented; SAF/manual restore + native safety audit PASS on fixture; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-014 | [§13 L263](SPEC.md) | Restore penuh, bukan merge dua database. Jangan menyebut restore sebagai sinkronisasi. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN08–18 reported; C24 actual post_restore/safety3archives/business23/nativePASS | Implemented; SAF/manual restore + native safety audit PASS on fixture; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-015 | [§13 L264](SPEC.md) | Draft transaksi aktif ditangani dengan konfirmasi yang jelas. Setelah restore, mode pengelolaan terkunci; jelaskan penerapan PIN/kode pemulihan dari backup. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN08–18 reported; C24 actual post_restore/safety3archives/business23/nativePASS | Implemented; SAF/manual restore + native safety audit PASS on fixture; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-016 | [§13 L265](SPEC.md) | Acceptance dokumen legal per instalasi dan token Google tidak dianggap otomatis disetujui/dipulihkan dari perangkat lama. Koneksi Google di perangkat baru dilakukan lagi. | M5 | BackupService/BackupValidation/EncryptedDatabase/DurablePromotion; PortableArchive/SAF; DriveRest/DriveBackupService/BackupScheduler/RetryStore | DV populated logo+reversal/WAL/concurrent/safety1PASS58s; restorefault4/migrationfault5/JVM archive6PASS; DV→Poco nyata1+1PASS18digest; M5_TEST_REPORT; B-MAN08–18 reported; C24 actual post_restore/safety3archives/business23/nativePASS | Implemented; SAF/manual restore + native safety audit PASS on fixture; real Drive restore completion/cashier PASS reported D-MAN08, management gate PIN PASS reported D-MAN08R and PIN/financial/inventory UI PASS reported D-MAN09; independent native facts/5archives/safety/Drive policy PASS D-AUTO-RESTORE01; power-loss fisik unverified |
| R13-017 | §13 keputusan C27 18 Oktober 2026 | Tombol Salin recovery pada aplikasi utama dan paket uji; 64hex tanpa whitespace/hyphen, PIN gate, feedback ID/EN tanpa rahasia; tidak membaca clipboard/rotasi/auto-confirm. | M5/C27 | BackupService.copyRecoveryCode; BackupSettingsProvider/Screen; Android sensitive clipboard; ARB | Focused4 subset/fullhost38PASS; native6 per device pada recovery UI, JVM11PASS, ordinary+fixture build verified dan post-upload preservation audit PASS ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented in main source/build; canonical64hex copy/PIN gate/manual paste-and-authentication PASS; public native sensitive metadata3true. OEM preview masking unverified after user clarification. Exact original fixture v6 now restored intentionally. |
| R14-001 | [§14 L269](SPEC.md) | Gunakan `flutter_local_notifications` untuk stok rendah dan batch mendekati kedaluwarsa. Pemeriksaan kondisi dibuat terpisah dari penayangan notifikasi. | M5 | features/alerts; AlertService/AndroidStockNotifications/M5Runtime; private notification payload and PIN route | m5_alerts_test3PASS; C24 runtime4/retry3/alerts3 hostPASS; release icon repro invalid_icon→initPASS Poco+DV, keep.xml/APK gate; M5_NOTIFICATION_RELEASE_C24 | Implemented; sink/init release PASS on declared scopes; C24 runtime recovery/post_restore audit PASS; N-MAN01 denial/in-app + N-MAN02 dialog grant/single generic delivery PASS reported manual on Poco; N-MAN03 gate+N-MAN04 unlock/page PASS reported warm tap; N-MAN05 no-repost/N-MAN06 toggle/N-MAN08 pending cancel PASS reported; lockscreen content absent despite reported permission, cold/threshold-rearm/expiry OEM UNVERIFIED |
| R14-002 | [§14 L270](SPEC.md) | Minta izin notifikasi saat pengguna mengaktifkannya. Jika ditolak, daftar peringatan dalam aplikasi tetap berfungsi. | M5 | features/alerts; AlertService/AndroidStockNotifications/M5Runtime; private notification payload and PIN route | m5_alerts_test3PASS; C24 runtime4/retry3/alerts3 hostPASS; release icon repro invalid_icon→initPASS Poco+DV, keep.xml/APK gate; M5_NOTIFICATION_RELEASE_C24 | Implemented; sink/init release PASS on declared scopes; C24 runtime recovery/post_restore audit PASS; N-MAN01 denial/in-app + N-MAN02 dialog grant/single generic delivery PASS reported manual on Poco; N-MAN03 gate+N-MAN04 unlock/page PASS reported warm tap; N-MAN05 no-repost/N-MAN06 toggle/N-MAN08 pending cancel PASS reported; lockscreen content absent despite reported permission, cold/threshold-rearm/expiry OEM UNVERIFIED |
| R14-003 | [§14 L271](SPEC.md) | Hindari spam: notifikasi stok ketika memasuki keadaan rendah, rearm setelah stok pulih; untuk kedaluwarsa gunakan deduplikasi dan jadwal yang dapat diperbarui/dibatalkan setelah stok habis atau tanggal berubah. Jangan tampilkan nominal piutang/identitas pelanggan pada notifikasi layar kunci. | M5 | features/alerts; AlertService/AndroidStockNotifications/M5Runtime; private notification payload and PIN route | m5_alerts_test3PASS; C24 runtime4/retry3/alerts3 hostPASS; release icon repro invalid_icon→initPASS Poco+DV, keep.xml/APK gate; M5_NOTIFICATION_RELEASE_C24 | Implemented; sink/init release PASS on declared scopes; C24 runtime recovery/post_restore audit PASS; N-MAN01 denial/in-app + N-MAN02 dialog grant/single generic delivery PASS reported manual on Poco; N-MAN03 gate+N-MAN04 unlock/page PASS reported warm tap; N-MAN05 no-repost/N-MAN06 toggle/N-MAN08 pending cancel PASS reported; lockscreen content absent despite reported permission, cold/threshold-rearm/expiry OEM UNVERIFIED |
| R14-004 | [§14 L272](SPEC.md) | Daftar besar menggunakan keyset/cursor pagination sesuai aturan berikut, lazy loading, urutan deterministik, dan index sesuai query. Jangan memuat seluruh katalog/riwayat ke Provider. | M1/M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-005 | [§14 L273](SPEC.md) | Aktifkan foreign key, gunakan parameterized query dan migration versi. Uji upgrade data lama tanpa uninstall. | M1 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-006 | [§14 L274](SPEC.md) | Tabel konseptual: products, categories, suppliers, customers, sale_transactions, sale_transaction_items, stock_receipts, stock_receipt_items, stock_batches, sale_batch_allocations, payments, payment_allocations, stock_history, price_history, store_settings, audit_log, serta metadata draft/persetujuan yang diperlukan. Sesuaikan detail skema dengan alasan yang jelas; penamaan transaksi penjualan tetap mengikuti bagian 2. Jangan membuat saldo ganda tanpa aturan rekonsiliasi. | M1 | data/database/schema.dart; docs/SCHEMA.md | FND-05/06/07, SQL fixture Windows + Android | verified (skema M1) |
| R14-007 | [§14 L275](SPEC.md) | Simpan snapshot transaksi dan referensi sumber untuk rekonsiliasi jumlah stok, nilai persediaan, penjualan/HPP, dan piutang. | M1/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-008 | [§14 L276](SPEC.md) | Error UI mengikuti bahasa Indonesia/Inggris yang dipilih, dengan langkah perbaikan. Log teknis tidak membocorkan PIN, token, nama/HP pelanggan, isi backup, atau data transaksi sensitif. Data contoh hanya untuk development/test, tidak disuntikkan ke database produksi. | M1–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R14-009 | [§14 L280](SPEC.md) | Default halaman 50 baris. Ambil `pageSize + 1` untuk menentukan `hasMore`; jangan menjalankan COUNT seluruh tabel pada setiap load-more. Return items, next cursor, dan hasMore melalui kontrak repository yang jelas. | M1 | data/repositories, schema V2 | FND-08/09/11 SQL suite | verified (query M1) |
| R14-010 | [§14 L281](SPEC.md) | Riwayat penjualan: urutkan `created_at DESC, id DESC`, dengan kedua nilai sebagai cursor; timestamp sama tetap mempunyai tie-breaker unik. `id` tidak boleh dianggap sebagai urutan waktu jika berbentuk UUID. Cursor berikutnya memilih tuple lebih kecil dari baris terakhir. | M1 | data/repositories, schema V2 | FND-08/09/11 SQL suite | verified (query M1) |
| R14-011 | [§14 L282](SPEC.md) | Katalog alfabetis: urutkan nama yang sudah dinormalisasi lalu `id`, dengan collation yang sama pada ORDER BY, index, dan kondisi cursor. Nilai sort wajib mempunyai penanganan NULL yang eksplisit. Jangan menggunakan `id > lastId` jika urutannya berdasarkan nama atau waktu. | M1 | data/repositories, schema V2 | FND-08/09/11 SQL suite | verified (query M1) |
| R14-012 | [§14 L283](SPEC.md) | Gunakan index komposit yang sesuai query nyata, misalnya `(created_at DESC, id DESC)` untuk riwayat serta `(is_deleted, normalized_name, id)` untuk katalog aktif. Nama kolom boleh mengikuti skema, tetapi semantik sort/cursor harus sama. | M1 | data/repositories, schema V2 | FND-08/09/11 SQL suite | verified (query M1) |
| R14-013 | [§14 L284](SPEC.md) | SQL keyset dapat menggunakan pembandingan row-value bila SQLite target mendukungnya, atau predikat leksikografis yang ekuivalen dengan query plan yang diverifikasi. | M1 | data/repositories, schema V2 | FND-08/09/11 SQL suite | verified (query M1) |
| R14-014 | [§14 L285](SPEC.md) | Reset cursor/hasil lama ketika query, filter, urutan, atau konteks periode berubah. Cegah load-more bersamaan dan page async usang masuk ke query baru. Jika data yang mengubah sort/filter diedit saat daftar dibuka, invalidasi sesi terkait dan refresh; jangan menjanjikan snapshot sempurna pada dataset mutable tanpa mekanisme snapshot. | M1/M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-015 | [§14 L286](SPEC.md) | Untuk riwayat append-only, gunakan batas atas sesi jika diperlukan agar transaksi baru tidak menggeser hasil yang sedang ditelusuri; transaksi baru tersedia melalui refresh. Timestamp dan identitas transaksi asli tidak diedit bebas. | M1/M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-016 | [§14 L287](SPEC.md) | Gunakan cache halaman yang terukur dan terbatas. Batas cache bukan batas jumlah data toko. Jangan mengumpulkan semua baris yang pernah ditelusuri ke satu Provider tanpa batas. | M1/M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-017 | [§14 L288](SPEC.md) | Jangan memakai OFFSET besar pada katalog, riwayat, ledger, atau rincian laporan. OFFSET hanya boleh untuk daftar kecil yang benar-benar terbatas dengan alasan terdokumentasi. Navigasi langsung ke nomor halaman tidak diperlukan; gunakan scroll/load-more atau berikutnya/sebelumnya sesuai kemampuan cursor. | M1/M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-018 | [§14 L292](SPEC.md) | Suggestion kasir dibatasi, default 20 hasil paling relevan per query, tanpa OFFSET. Ini berbeda dari pagination seluruh katalog. Pemindaian kode/barcode memakai exact indexed lookup. | M3 | Rencana: ProductSearchService + search repository | Rencana: exact indexed lookup/20 suggestions/FTS fallback/query rank tests | pending |
| R14-019 | [§14 L293](SPEC.md) | Jika menyediakan daftar hasil pencarian berperingkat yang panjang, tetapkan strategi paging khusus ranking. Jangan menerapkan cursor nama/ID secara buta pada ORDER BY skor FTS. Konteks query/ranking dan tie-breaker harus konsisten; jelaskan biaya ranking/sorting dan perilaku saat data berubah. | M3 | Rencana: ProductSearchService + search repository | Rencana: exact indexed lookup/20 suggestions/FTS fallback/query rank tests | pending |
| R14-020 | [§14 L294](SPEC.md) | Keyset mengurangi biaya melewati baris, tetapi tidak membuat semua filter, FTS, GROUP BY, atau SUM otomatis murah. Periksa jalur query masing-masing. | M1/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-021 | [§14 L295](SPEC.md) | Total penjualan/HPP/laba/pembayaran dihitung di SQL terhadap seluruh rentang/filter laporan, bukan menjumlahkan halaman rincian yang sedang dimuat. Gunakan batas waktu setengah terbuka `[start, end)` yang dikonversi dari zona waktu toko; hindari fungsi pembungkus timestamp yang membuat index tak terpakai tanpa alasan. | M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-022 | [§14 L296](SPEC.md) | Rincian laporan dapat menggunakan keyset. Laporan agregat yang diurutkan berdasarkan SUM/ranking mungkin membutuhkan agregasi lebih dahulu; jangan mengklaim index pada tanggal/ID menghilangkan seluruh biaya itu. Tambahkan cache/ringkasan materialisasi hanya bila profiling membuktikan kebutuhan dan invalidation/reconciliation jelas. | M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-023 | [§14 L297](SPEC.md) | Gunakan `EXPLAIN QUERY PLAN` untuk query penting dan dokumentasikan penggunaan index/sort yang benar. Jangan menganggap setiap tulisan SCAN selalu salah; perhatikan virtual table FTS, covering index, selektivitas, dan biaya nyata. | M1/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R14-024 | [§14 L298](SPEC.md) | Benchmark fixture di database pengujian terpisah, misalnya 10.000 produk dan 100.000 transaksi beserta detailnya. Ukur halaman awal/lanjutan/jauh, pencarian umum, dan ringkasan bulanan. Laporkan ukuran fixture, platform, mode build, query plan, serta latency aktual; jangan mengarang angka atau mengklaim O(1) untuk semua operasi. Jika lingkungan tidak memungkinkan pengukuran perangkat nyata, tandai batas hasilnya. | M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R15-001 | [§15 L302](SPEC.md) | Implementasikan `Persetujuan Pengguna` dan `Kebijakan Privasi` berbahasa Indonesia/Inggris mengikuti pilihan UI, dapat dibaca offline. Pisahkan isi dokumen dari widget, beri versi/tanggal efektif, dan sediakan identitas aplikasi/pengembang/kontak/URL sebagai konfigurasi yang harus saya lengkapi. Jangan mengarang identitas atau kontak. | M6 | Rencana: legal assets/onboarding/settings + docs/release | LC-10 future obligation; actual offline legal/consent pending M6 | pending |
| R15-002 | [§15 L304](SPEC.md) | Persetujuan pengguna menjelaskan penggunaan yang sah, batas mode satu perangkat dan satu host LAN berwenang dengan satu Gudang, ketiadaan database cloud, kebutuhan backup, kemungkinan ketidakcocokan printer, backup otomatis yang waktunya dapat tertunda, dan laporan laba kotor yang belum mencakup biaya operasional. Ukuran toko tidak dibatasi; pengguna menilai kesesuaian kemampuan aplikasi. Klausa tanggung jawab harus wajar dan tidak mengklaim dapat menghapus seluruh hak pengguna atau menjamin bebas kesalahan. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-003 | [§15 L306](SPEC.md) | Kebijakan privasi mengikuti implementasi aktual: data toko, produk, supplier, pelanggan/HP, transaksi, piutang, pengaturan, data autentikasi Google yang benar-benar digunakan, tujuan pemrosesan, penyimpanan lokal, backup opsional ke akun Google pengguna, pencetakan, retensi, dan penghapusan. Nyatakan data apa yang dapat diakses pengembang dan layanan pihak ketiga secara tepat. Versi awal tidak menambahkan iklan, analytics, tracking, crash-upload otomatis, atau server pengembang yang mengirim data tanpa kebutuhan dan persetujuan. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-004 | [§15 L308](SPEC.md) | Penyiapan pertama menampilkan ringkasan dan tautan dokumen. Checkbox persetujuan syarat tidak dicentang otomatis; membaca kebijakan privasi bukan persetujuan umum untuk semua transfer data di masa depan. Simpan versi syarat yang diterima dan waktu secara lokal. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-005 | [§15 L309](SPEC.md) | Persetujuan Google Drive/backup otomatis terpisah dari persetujuan awal. Izin Android diminta sesuai fitur, bukan semuanya saat startup. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-006 | [§15 L310](SPEC.md) | Dokumen dapat dibuka lagi dari `Tentang/Persetujuan & Privasi`, termasuk melalui tautan pada dialog Kelola sebelum PIN. Pembaca dokumen tidak memperoleh akses pengelolaan. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-007 | [§15 L311](SPEC.md) | Perubahan material dokumen/aliran data mempunyai mekanisme pemberitahuan dan persetujuan ulang bila diperlukan; jangan meminta persetujuan setiap pembukaan. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-008 | [§15 L312](SPEC.md) | Jelaskan arsip master/retensi riwayat, pemutusan Google, penghapusan backup, dan penghapusan data lokal yang benar-benar tersedia. Reset data melalui PIN, konfirmasi yang jelas, dan kesempatan ekspor; tidak menghapus backup Drive diam-diam. Jika data pribadi dapat dianonimkan tanpa merusak riwayat keuangan, implementasikan tindakan terproteksi yang mencakup seluruh salinan lokal terkait, termasuk snapshot/arsip yang relevan; jelaskan salinan backup lama tetap perlu dikelola terpisah. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-009 | [§15 L313](SPEC.md) | Periksa Android Auto Backup/data extraction rules agar database, PIN, dan berkas toko tidak ikut terkirim lewat backup sistem yang bertentangan dengan penjelasan produk. Dokumentasikan batas kendali aplikasi dan aturan platform. | M2/M6 | android manifest/res/xml backup opt-out; M2-NOTES | M2-10 XML/code/build; OEM/OS transfer validation M6 pending | partial (M2 prerequisite) |
| R15-010 | [§15 L314](SPEC.md) | Siapkan salinan kebijakan untuk halaman publik yang dapat dipasang pada URL aktif, bisa diakses tanpa login, bukan PDF, serta daftar hal yang perlu saya isi sebelum rilis. Jangan memublikasikan halaman atau aplikasi tanpa instruksi saya. | M6 | Rencana: legal offline/public copy + release configuration | Rencana: URL publik tanpa login, identitas/contact, tanpa publikasi otomatis | pending |
| R15-011 | [§15 L315](SPEC.md) | Buat panduan Data safety berdasarkan aliran data dan SDK aktual, termasuk penggunaan Drive. Jangan otomatis menyatakan `tidak mengumpulkan data` hanya karena penyimpanan utama lokal. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R15-012 | [§15 L316](SPEC.md) | Periksa ketentuan Google Play/Google OAuth terkini dari sumber resmi sebelum menulis panduan rilis. Dokumen adalah draf yang perlu disesuaikan identitas dan penggunaan sebenarnya; jangan mengklaim kepatuhan hukum atau kelulusan review terjamin. | M6 | Rencana: legal assets/onboarding/settings + docs/release | Rencana: Offline legal/version/consent/backup OS/data controls; panduan resmi saat M6 | pending |
| R16-001 | [§16 L320](SPEC.md) | Utamakan pengujian bermakna untuk aturan data/keuangan, serta pemeriksaan UI dan integrasi. Minimal buktikan: | M1–M6 | Rencana: unit/SQL/widget/integration/performance suites | Rencana: Jalankan skenario acceptance klausul ini pada milestone pemilik | pending |
| R16-002 | [§16 L322](SPEC.md) | Scan barang sama tiga kali menghasilkan satu baris quantity tiga; barcode nol di depan tetap benar. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-003 | [§16 L323](SPEC.md) | Simpan barang tanpa SKU/barcode berhasil dengan kode unik. Supplier kosong tidak menghalangi restock. | M2/M3 | M1/M2 suites + feature services/presentation; sisa skenario pada milestone pemilik | FND-05–12 + M2-01–09; SQL Windows/Android, UI flow; scope M3 di VALIDATION-M3; acceptance akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R16-004 | [§16 L324](SPEC.md) | Pencarian contoh Le Minerale bekerja melalui normalisasi/alias/kategori yang relevan; hasil lama tidak menggantikan query terbaru. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-005 | [§16 L325](SPEC.md) | Stok habis atau quantity melebihi stok ditolak; stok dan batch tidak menjadi negatif. | M2/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-006 | [§16 L326](SPEC.md) | Dua operasi checkout pada database yang sama memperebutkan satu stok terakhir: hanya satu berhasil. Tidak ada klaim jaminan lintas perangkat. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-007 | [§16 L327](SPEC.md) | Kegagalan salah satu tahap checkout membatalkan sale_transactions, detail, stok, history, serta pembayaran sekaligus. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-008 | [§16 L328](SPEC.md) | Tap ganda/retry tidak membuat transaksi ganda. Recovery setelah commit sebelum UI selesai tidak menjual draft dua kali. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-009 | [§16 L329](SPEC.md) | Contoh moving average/HPP/laba/piutang pada bagian 10 benar, termasuk pembulatan dan stok yang habis. | M2/M3 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R16-010 | [§16 L330](SPEC.md) | Harga/restock baru tidak mengubah snapshot transaksi lama; perubahan harga ketika draft aktif tidak diterapkan diam-diam. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-011 | [§16 L331](SPEC.md) | Pembayaran sebagian, seluruh hutang, pelunasan bertahap, dan pelanggan bernama sama tercatat benar. Pelunasan tidak menambah penjualan/HPP/laba. | M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate  Audit14Oct: FIX-01 commit/rollback/retry balance and stock; [M1_M4_BUGFIX_REPORT](M1_M4_BUGFIX_REPORT.md); | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-012 | [§16 L332](SPEC.md) | Dua batch bertanggal berbeda dialokasikan FEFO; batch habis tidak memunculkan peringatan; tanggal kosong dan batas hari ditangani konsisten. | M2/M3 | lib/features/cashier/, receivables/, sale_history/; AppServices; SchemaV5; M3-NOTES | M3-01–12; cashier_suite SQL Windows/HP, provider/layout; VALIDATION-M3 actual scope; future/OS hardware separate | verified (M3 software/tested scope; OEM/manual unverified) |
| R16-013 | [§16 L333](SPEC.md) | Undo tidak menimpa perubahan lain. Reversal restock ditolak setelah ada dependensi; pembatalan keuangan tetap meninggalkan riwayat dan nilai persediaan yang benar. | M2/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R16-014 | [§16 L334](SPEC.md) | Arsip produk/kategori/supplier tidak merusak riwayat. Rekonsiliasi stok, nilai, dan piutang cocok. | M2/M3 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R16-015 | [§16 L335](SPEC.md) | Gagal cetak tidak mengubah penjualan; cetak ulang tidak mengurangi stok. Uji hardware nyata ditandai terpisah jika perangkat belum tersedia. | M5 | PrintQueueService/receipt snapshots/PrinterTransport; isolated printer acceptance | P-MAN11–24 reported Poco58mm first/copy/offline/reconnect; SQL two-sale totals42000/HPP36000/stok18; M5_TEST_REPORT | Verified on stated automatic/manual scopes; partial-write/paper-out/80mm unverified |
| R16-016 | [§16 L336](SPEC.md) | Backup/restore benar-benar mengembalikan stok, HPP, penjualan, piutang, pengaturan, dan logo. Arsip rusak/versi tidak kompatibel ditolak tanpa kehilangan data aktif; restore gagal dapat dipulihkan. | M5 | BackupService/BackupValidation/DurablePromotion; SQLCipher and portable authenticated archives | B-MAN08–18 reported; C24 actual restore audit safety3archives/business23/logo/financials; native fault regression historical; M5_NOTIFICATION_RELEASE_C24 ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented; local SAF and real Drive restore user-reported plus independent native safety/business23/logo verification PASS; closing13archives authenticated. Physical power-loss during restore unverified; failure recovery covered by isolated fault tests. |
| R16-017 | [§16 L337](SPEC.md) | Migration instalasi lama berhasil tanpa kehilangan data. Google/notifikasi/Bluetooth ditolak atau belum dikonfigurasi tidak membuat kasir crash. | M1/M5 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | Implemented/tested on isolated migration/domain fixtures and documented permission-denial/configuration/manual scopes. Ordinary DB deliberately not migrated during tests. Further OEM/accessibility/distribution scenarios remain unverified. |
| R16-018 | [§16 L338](SPEC.md) | Dokumen legal terbaca offline, consent tidak otomatis, dan backup tidak berjalan sebelum diaktifkan. PIN/mode terkunci dan pembatasan percobaan bekerja. | M2/M5/M6 | M1/M2 suites + feature services/presentation; sisa skenario pada milestone pemilik | FND-05–12 + M2-01–09; SQL Windows/Android, UI flow; scope M3 di VALIDATION-M3; acceptance akhir M4–M6 pending ; C32 host58/native2per device/13archive3-role audit; [final report](M5_FINAL_REPORT_20261019.md) | M2 PIN/session and M5 opt-in/worker/restore sanitization verified on documented scopes. Final offline legal documents/content/consent publication work in M6 remains pending; no M6 completion claim. |
| R16-019 | [§16 L339](SPEC.md) | UI dapat dipakai pada HP kecil dan tablet, dengan keyboard/pembesaran teks, tanpa overflow atau tindakan utama tersembunyi. Loading, kosong, gagal, serta sukses mempunyai keadaan yang jelas. | M1/M2/M3/M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R16-020 | [§16 L340](SPEC.md) | Riwayat/katalog dengan timestamp/nama yang sama dipaginasi tanpa kehilangan/duplikasi pada dataset tetap; reset query/filter dan respons async usang ditangani. Mutasi selama sesi mengikuti aturan invalidation yang didokumentasikan. | M1/M3/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R16-021 | [§16 L341](SPEC.md) | Total laporan tetap mencakup seluruh periode walaupun rincian baru dimuat satu halaman. Query plan dan pengukuran halaman jauh mengikuti strategi keyset, bukan OFFSET yang disembunyikan. | M1/M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R16-022 | [§16 L342](SPEC.md) | Batas Provider sesuai bagian 2: state tidak diduplikasi, pencarian tidak memicu checkout/reload laporan, dan operasi bisnis atomik dapat diuji tanpa widget/Provider global. | M1–M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R16-023 | [§16 L343](SPEC.md) | Model, tabel, foreign key, migration, DTO, test, dan dokumentasi konsisten memakai SaleTransaction/sale_transactions serta SaleTransactionItem/sale_transaction_items. Migration data lama, jika ada, mempertahankan relasi dan riwayat. | M1–M4 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | verified (M1–M4 software/fixtures/debug scope; physical goods/OEM/full release not claimed) |
| R16-024 | [§16 L345](SPEC.md) | Jalankan formatter, `flutter analyze`, dan test relevan. Build Android debug/release atau AAB jika lingkungan mendukung. Laporkan perintah, hasil aktual, dan pemeriksaan yang terhalang; jangan menulis `semua lulus` tanpa bukti. | M1–M6 | M1–M4 services/repositories/scoped Providers; reports/corrections/history; SchemaV7; M4-NOTES | M4-01–12;165Windows+1benchmark/120functionalHP+1benchmark, migration populated fixtures +ordinary empty-baselineV6→V7/reopen/hash/quick_check/FK; actual scope VALIDATION-M4 | partial (M1–M4 implemented/tested scope; future integrations/OEM/accessibility/release/restore pending) |
| R16-025 | [§16 L347](SPEC.md) | Hasil akhir: proyek lengkap dengan dependency/build configuration yang diperlukan, migration, test, dokumentasi pemeliharaan, draf dokumen legal, panduan integrasi, serta panduan build dan persiapan Play Store. Jelaskan perubahan, lokasi kode utama, batas kemampuan, konfigurasi yang masih perlu saya isi, dan pengujian hardware/rilis yang tersisa. Berikan penilaian singkat aplikasi berdasarkan implementasi yang benar-benar selesai. Lanjutkan langkah rutin yang diperlukan untuk menyelesaikan tahap aktif tanpa meminta persetujuan ulang; cakupan akhir dokumen tidak mengubah batas tahap yang sedang diminta. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-001 | [§17 L351](SPEC.md) | Simpan spesifikasi lengkap ini sebagai `docs/SPEC.md`. Jangan menyalin seluruhnya ke `AGENTS.md`: file itu berisi aturan kerja ringkas dan referensi dokumen, bukan seluruh backlog fitur. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-002 | [§17 L352](SPEC.md) | Pada awal kerja, baca aturan proyek, spesifikasi, serta `docs/PLAN.md` dan `docs/STATUS.md` jika tersedia. Baca ulang bagian relevan sebelum mengubah domain penting atau melanjutkan konteks/session; jangan mengandalkan ingatan chat saja. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-003 | [§17 L353](SPEC.md) | Tulis kode langsung dalam file proyek. Chat berisi ringkasan, bukti validasi, dan keputusan penting; jangan mencoba mengeluarkan seluruh proyek sebagai satu jawaban teks yang dapat terpotong. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-004 | [§17 L354](SPEC.md) | Buat rencana milestone berurutan dengan dependensi, ruang lingkup, kriteria selesai, dan perintah validasi. Satu tahap merupakan hasil yang dapat diperiksa, bukan sekadar kumpulan file bernama benar. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-005 | [§17 L355](SPEC.md) | Buat `docs/REQUIREMENTS.md` sebagai matriks keterlacakan: persyaratan ber-ID stabil, bagian sumber SPEC, milestone, lokasi implementasi, test/bukti, dan status. Status awal pending. Jangan menandai terpenuhi hanya karena judulnya disebut pada README; jangan menandai hardware terverifikasi tanpa pengujian nyata. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-006 | [§17 L356](SPEC.md) | `SPEC.md` menjadi acuan kebutuhan produk; `PLAN.md` adalah rencana yang bisa disesuaikan tanpa mengurangi kebutuhan; `STATUS.md` mencatat hasil aktual. Ketiganya mempunyai peran berbeda. Jika instruksi pengguna mengubah kebutuhan, perbarui keputusan dan dokumen terkait agar konsisten. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-007 | [§17 L357](SPEC.md) | Setelah checkpoint, jalankan pemeriksaan yang relevan, perbaiki kegagalan sebelum melanjutkan bagian yang bergantung padanya, dan perbarui status/requirement matrix. Jika alat atau hardware menghalangi pemeriksaan, catat blocked/unverified dan lanjutkan pekerjaan independen yang masih berada dalam tahap aktif. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-008 | [§17 L358](SPEC.md) | Jika harus berhenti karena batas sesi/tool/lingkungan, simpan file dalam keadaan yang jelas, catat apa yang selesai/belum, perintah terakhir, kegagalan, dan langkah berikutnya. Jangan mengganti kode yang belum dikerjakan dengan placeholder yang diklaim selesai. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-009 | [§17 L359](SPEC.md) | Tahap yang direkomendasikan: (1) fondasi/arsitektur/skema/pagination, (2) pengelolaan/PIN/persediaan/HPP, (3) kasir/checkout/piutang/recovery, (4) laporan/riwayat/koreksi/performa, (5) printer/notifikasi/backup/restore, (6) dokumen legal/penyiapan pertama/validasi rilis menyeluruh. Tahap selanjutnya menggunakan hasil sebelumnya dan menjalankan regresi yang relevan. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |
| R17-010 | [§17 L360](SPEC.md) | Bila instruksi aktif meminta hanya tahap 1, kerjakan sampai kriterianya selesai dan laporkan untuk review. Menyelesaikan tahap yang diminta merupakan penyelesaian tugas saat itu; tidak perlu mengimplementasikan seluruh backlog atau meminta izin untuk setiap file. | M1–M6 | SPEC/PLAN/STATUS/REQUIREMENTS + M2-NOTES/VALIDATION-M2 | M2-10 +M3-01–12; checkpoint aktual; M3 diuji pada scope VALIDATION-M3; aplikasi akhir M4–M6 pending | partial (M1–M3 tested foundation; remaining clause pending) |

## Catatan coverage

Klausul bertanda partial mempertahankan seluruh kebutuhan akhir. Fondasi struktur/schema tidak membuktikan CRUD, PIN, checkout, FEFO/HPP, piutang, agregat, hardware, backup, legal, ataupun rilis. Acceptance §16 tetap memiliki bukti baru pada milestone pemilik. Schema M1 menyediakan tempat data tahap berikutnya tanpa mengimplementasikan operasi tersebut. Koreksi status/bukti dilakukan setelah perintah aktual selesai; lihat STATUS untuk batas aktif dan hambatan.



## Persyaratan tambahan §18 — Localization/Money sebelum M3

ID 244 klausul awal dipertahankan. LC IDs mengikuti 10 klausul baru §18; bukti akhir dicatat di VALIDATION-LOCALIZATION-MONEY, bukan mengganti histori M1/M2.

| ID | Sumber | Persyaratan | Implementasi | Bukti | Status |
| --- | --- | --- | --- | --- | --- |
| LC-01 | §18.1 | Flutter resmi, semua copy ID/EN, semantic metadata/placeholder/plural, user text asli | pubspec/l10n.yaml, ARB/generated, localization.dart/reason_key | gen-l10n/analyze; bilingual layouts + UI + snackbar | verified (scope Windows/Android yang diuji) |
| LC-02 | §18.2 | Bahasa public langsung/persisted, device/fallback; scope dan state tidak hilang | LocaleProvider/SettingsService/LanguageButton/MaterialApp | locale resolver, SQL reopen, live navigator/form/session Android | verified (scope Windows/Android yang diuji) |
| LC-03 | §18.3 | Katalog currency_code/scale; IDR0 others2, independen bahasa/timezone | Money/CurrencyPolicy, SettingsScreen/Service, V4 | SQL default/scale/persist; UI currency/IDEN | verified (scope Windows/Android yang diuji) |
| LC-04 | §18.4 | Guard seluruh data keuangan tanpa relabel/delete/konversi | SettingsService + store_currency_guard + insert guards | SQL fixtures product/value/receipt/sale/payment/draft/history/archives; Android refusal | verified (scope Windows/Android yang diuji) |
| LC-05 | §18.5 | Money minor/metadata/mismatch/overflow, presisi biaya dan snapshot header | core/money/value_types; repository/domain; receipt/history metadata | money_test + USD receipt cost/metadata + M2 regressions; M3 checkout/payment writers and metadata checked by cashier_suite | verified (M3 checkout/payment snapshots; future reports/printing pending) |
| LC-06 | §18.6 | Intl formatter label/form, boundary eksak dan nominal lama | MoneyCodec.format + stored Money readers | all 8 locale×currency round trips/ceiling + SQLite64 display | verified (scope Windows/Android yang diuji) |
| LC-07 | §18.7 | Real-time major typing, partial/paste/delete/selection/cursor/IME | MoneyTextInputFormatter, MoneyField, ProductForm/stock dialogs | money_test + UI composing/live locale + Android form; AUTO-PHONE-01 live form via test input | verified (sintetis Windows/emulator/HP; keyboard/clipboard OEM unverified) |
| LC-08 | §18.8 | Exact parser/strict grouping; repository nontext; old locale before new | MoneyCodec.parse + service/domain boundaries | invalid/grouping/overflow; form canonical before/after | verified (scope Windows/Android yang diuji) |
| LC-09 | §18.9 | V4 additive IDR0 no x100, integrity/rollback, preserve driver; backup contract | Schema/DatabaseCoordinator + BACKUP-CONTRACT | v3 fixture snapshots + failure rollback, FK/quick_check Windows/Android | verified (migration Windows/Android); V5 additive/failure rollback M3 added; actual M5 backup/restore pending |
| LC-10 | §18.10 | Evidence/regression and future Money/localization obligations | tests/integration_test + LOCALIZATION-MONEY + docs | VALIDATION-M3 (103 Windows/65 Android, build/install/audit) +histori VALIDATION-LOCALIZATION-MONEY/PHYSICAL; manual M3 belum dilaporkan; keyboard OEM/TalkBack/release/restore/printing/Drive/legal pending | partial (M3 tested scope; M4–M6 pending) |


## Bukti M3 — state, checkout, piutang, recovery

Manual MAN-USER-01/AUTO-PHONE-01/LOG-PHONE-01 di atas adalah checkpoint sebelum M3. Manual M3 belum dilaporkan. Bukti M3 baru: [VALIDATION-M3](VALIDATION-M3.md). Verified selalu mengikuti scope SQL/software/widget/native yang tercatat, bukan semua keyboard/TalkBack/release/restore. Regresi Android65 kasus unik lulus setelah retest2 fixture readiness; run awal63 pass2 fail tetap tercatat di log. Tidak ada laporan manual M3.

| ID | SPEC | Implementasi | Bukti | Status |
| --- | --- | --- | --- | --- |
| M3-01 | §2,6,18 | Cart/Search/Checkout/Receivables/History scope + public cashier | provider tests/inspection; M3-NOTES | verified ownership software; full UI manual pending |
| M3-02 | §6 | exact barcode/SKU, token/compact/alias/category ranked prefix, dirty index 16 suggestions, FTS5 probe/fallback | cashier_suite SQL real Windows/HP; true/false capability | verified tested search; large benchmark M4 pending |
| M3-03 | §6,16.1/3 | Enter immediate,3 scans one row, stale suggestion/dispose,275 ms debounce | cashier_suite + provider overlap/latest-query + native UI | verified software events; scanner hardware/OEM unverified |
| M3-04 | §6,11 | persistent draft/stock warnings, quantity/total overflow,5s undo revision, price acceptance | SQL persist/reopen/limits/undo/changed price; layout | verified tested scope |
| M3-05 | §7,18 | paid default/no cash/customer; partial/debt; existing customer ID vs new same name; minor/currency form | SQL validation/currency/same names; conditional ID/EN layout/live preview | verified software; 2 M3 UI final HP lulus di VALIDATION-M3 |
| M3-06 | §8 | one dbTxn stock/value/revision/header/items/batches/ledger/payment/draft/audit |10 fault stages rollback;2 independent coordinators last unit | verified local SQL; no multidevice claim |
| M3-07 | §8,16.7 | durable draft checkout_key/hash, completed pointer/guards, retry/recovery acknowledgement | SQL double-submit/hash/reopen, recreateUI native | verified deterministic recovery; allOEM kill/power-loss unverified |
| M3-08 | §9,10,18 | FEFO dated/undated, expiry-day zone,100 batch streaming, moving average snapshot/residual | SQL dated/undated/205batch sold-out;36k/27k/9k/26k | verified calculations; notification M5 pending |
| M3-09 | §7,10 | whole-history derived balance, customer keyset, oldest preview/chunks, atomic payment/allocation | SQL multi-sale/overpay/stale/retry/same-name/3 rollback stages | verified software; protected reversal M4 pending |
| M3-10 | §2,4,10 | protected basic SaleHistory + currency/HPP snapshots/store-time display | repository regression, locked service denies, native UI receipt/debt/history retention | verified base data/service; full reports/filters M4 pending |
| M3-11 | §14,18 | V5 additive metadata/input/pointer/index/guard; no x100 or rewrites | V4 fixture exact rows/draft, intentional failure rollback, FK/quick_check | verified SQL Windows/hasil native di VALIDATION-M3; restore M5 unverified |
| M3-12 | §16,17,18 | bilingual 272 ARB keys, safe semantic errors, docs/analyze/format/test/debug |103 Windows +focused 38; 65 Android melalui retest,gen/format/audit/build final di VALIDATION-M3 | verified checks according to current log; OEM/TalkBack/release/restore/future pending |


## M3.1 — implementasi dan pemeriksaan ulang; histori insiden dipertahankan

M1–M3 dan244ID sumber dipertahankan. Bukti terkini128Windows/84native exit0, termasuk empat UI tambahan, di VALIDATION-M31-RECHECK; gen/audit bilingual historis tetap VALIDATION-M31. **Insiden initial default-uninstall tidak menjadi bukti preservation: database lama tidak ditemukan, pengguna tanpa backup kemudian mengklarifikasi data dummy dan mengizinkan DB baru.** Startup/integrity/reopen baru dan hash retention baseline across isolated tests terbukti; bukan recovery. Ordinary APK final dipasang/dibuka dengan DB baru. Backup/restore operasional M5, cancellation penjualan M4, printer M5 dan OEM/TalkBack/full release acceptance tetap pending/unverified. MAN-USER-01 bukan pengujian manual M3.1.

| ID | SPEC / milestone | Implementasi | Bukti direncanakan | Status |
| --- | --- | --- | --- | --- |
| M31-01 | §19.1 / M3.1 | Nullable Money wholesale, protected changes/typed history/warnings: inventory models/service/stock_rules/product form | SQL changes/protection + helper + actual form Cancel/Continue (above retail/below HPP) | verified Windows/Android SQL dan warning dialogs Windows/native (m31_ui_gaps_suite); manual OEM unverified |
| M31-02 | §19.2 / M3.1 | Manual whole-line mode/scan merge/default retail: CartService/CartProvider/CashierScreen | SQL toggle/quantity/reopen + UI | verified Windows/native toggle/scan/quantity/draft/receipt snapshot |
| M31-03 | §19.3 / M3.1 | Optional pack config, one base pcs balance: ProductInput/InventoryService/V6/form | Config edit does not change stock/value/history | verified Windows/native config/defaults/no stock rewrite/one balance |
| M31-04 | §19.4 / M3.1 | Strict stock input, integer/zero/overflow conversion: StockInput/WholeQuantityFormatter/StockInputFields | 200pcs + invalid input unit/SQL/UI | verified Windows value/formatter/narrow ID–EN widget + native SQL/form conversion; OEM unverified |
| M31-05 | §19.5 / M3.1 | Purchase cost in input unit, exact total first: StockPurchase/InventoryService | 600000 total + USD/MYR fractional per-base/residue | verified Windows/Android exact total/USD/MYR/residue + native per-box price form |
| M31-06 | §19.6 / M3.1 | Immutable input quantity/unit/size/cost/currency snapshot: V6/stock_receipt_items/history UI | Source ledger/batches reconciliation + atomic regression | verified Windows/Android source snapshots/atomic rollback/reconciliation; manual history review pending |
| M31-07 | §19.7 / M3.1 | Count converted to base, existing average valuation: adjustInput/ProductDetailScreen | Pack count/zero/loss/gain no new receipt + reconciliation | verified Windows/Android count/zero/valuation/reconciliation + native count form |
| M31-08 | §19.8 / M3.1 | Persist mode/revalidate/explicit correction/checkout lock/sale snapshot: Cart/Checkout services/providers/receipt | Changed/removed wholesale + explicit UI Cancel/Accept latest prices/retail correction; idempotency/recovery/undo/regression | verified Windows/Android SQL/snapshot dan changed/removed draft UI, no implicit mutation/sale/stock change; empat gaps UI native pass; saving lock Windows; sale cancellation remains M4 |
| M31-09 | §19.9 / M3.1 | Additive migration/defaults/old origin NULL/backup contract: Schema V6/BACKUP-CONTRACT | V5→V6 preservation/rollback/closed DB copy; ordinary baseline hash sebelum/sesudah native; actual M5 restore pending | verified migration/defaults/rollback/closed DB copy fixture Windows/Android; reset/startup/reopen baru schema6/integrity/FK pass; DB hash sama across84native/release fixture/final reopen. Initial incident tetap bukan preservation; authorized fresh dummy DB bukan recovery. Actual archive/restore M5 unverified |
| M31-10 | §19.10 / M3.1 | ARB ID/EN/helper/service scope/maintenance evidence: l10n/tests/docs; test/reset safety scripts; LESSONS-LEARNED | format/analyze/test/debug+release build; native phone/hash/log after discovery | verified pada lingkup otomatis tersedia:128Windows/84native/exit0, analyze/format/doctor/debug+release build, cold startup/reopen/hash-isolation/scoped logs dan release startup smoke. Gen/audit historical tetap tersedia. Partial kebutuhan akhir: full release/performance/production signing/OEM/TalkBack/actual restore belum verified |


Koreksi bukti data-retention: klaim historis no-uninstall/production data untouched pada VALIDATION/STATUS sebelumnya berdasarkan asumsi runner default yang keliru. ISSUE-M31-DATA: database lama tidak ditemukan setelah default-uninstall; pengguna tanpa backup lalu menjelaskan data dummy/mengotorisasi create baru. Recovered=false; tidak lagi menunggu recovery sebagai tujuan pengguna. Hanya baseline DB dummy baru pada run terpisah terbukti byte-retained melalui hash yang cocok; fixture migration/copy tetap tidak membuktikan restore operasional.


## M4 - Laporan, koreksi, riwayat dan performa (selesai pada lingkup otomatis)

| ID | SPEC / milestone | Implementasi | Bukti saat ini / pemeriksaan tersisa | Status |
| --- | --- | --- | --- | --- |
| M4-01 | 10/14/16 / M4 | ReportsService/SqliteReportsRepository whole-period sales/HPP/profit/payments SQL | Moving-average/fullperiod>page/signed corrections/repayment Windows+Android | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-02 | 10/18 / M4 | Signed BigInt gross profit/codec, explicit SQL integer overflow, immutable header currency | USD fraction/residue/negative periods/BigInt formatter Windows; signed SQL and overflow Windows+Android | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-03 | 7/10/11/14 / M4 | Full history period/customer/status and payment ledger/receipt cancellation detail | Keyset ties/customer IDs/status/retained originals/current balances Windows+Android; synthetic detail UI | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-04 | 8/9/10/11/16 / M4 | Protected atomic/idempotent full sale reversal, goods/money attestation, snapshot valuation/batches/ledger/payments | 7sale faults/auth-loss/later movements/expiry/retry/recovery Windows+Android; actual physical goods attestation unverified | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-05 | 7/8/11/16 / M4 | Protected payment reversal mirrors allocations, reopen debt, initial anonymous refusal/followup constraints | 3payment faults/multi-allocation/idempotency/reopened debt/anonymous policy/report invariants Windows+Android | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-06 | 8/9/10/14 / M4 | Read-only whole-dataset reconciliation counts quantities/value/items/batches/payments/debts/returns/FK | Consistent real-service and100kbenchmark fixtures +diagnostic drift/no writes Windows+Android | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-07 | 1/10/14/18 / M4 | StoreClock.dayStart calendar to UTC exclusive next-midnight, snapshot current balances/inventory separate | Jakarta/NY DST/half-open boundary/current inventory customer scope Windows+Android | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-08 | 2/14/16 / M4 | Commit signal/generation guards, route-scoped readers and typed filter/revision cursor | Obsolete-customer reads/cache150/invalidation/upper-bound refresh Windows+Android | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-09 | 2/14/16 / M4 | PagedController3pages150items; report merge2branches51each, BINARY composite tie | 178events/time-kind-ID ties/175headers and3page bounds Windows+Android;10000products/100000sales benchmark | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-10 | 14/16 / M4 | Shared production query builders, EXPLAIN, opt-in10000products/100000sales+details benchmark | Debug WindowFFI/physicalAndroid benchmark pass; sameproductionSQL EXPLAIN/plans/rawsamples/medians in VALIDATION-M4; profile/release unverified | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-11 | 14/16/18/19 / M4 | AdditiveV7/provenance links, unknown legacy origin/attestation, FK/immutable reversal guards | V6facts/provenance/unknown defaults/rollback/guards populated fixtures Windows+Android; actual ordinaryemptybaselineV6→V7/reopen old-values/FK/quick_check pass withoutreset | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
| M4-12 | 2/4/16/17/18 / M4 | Reports/History/Detail/Form Provider scopes, ARB ID-EN/ManagedTextField/maintenance docs and safety scripts | 2UI Windows+Android narrow/wide2x/locale/privacy; analyze/format/gen/audit/doctor/debug+release compile and full regression pass; OEM/TalkBack/release runtime/actualrestore unverified | verified Windows/physical Android on declared automatic scope; VALIDATION-M4 (fixtures/UI/query plans/benchmark/migration/hash/log); OEM/manual goods/full release/restore not claimed |
