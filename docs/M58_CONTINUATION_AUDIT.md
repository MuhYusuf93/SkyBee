# Rekonsiliasi dan audit kandidat M5.8

## Rekonsiliasi akhir ditutup · 12 Desember 2026

Matriks final menerima seluruh gate C1–C4 pada cakupan yang tercatat. Sumber Windows dan artefak `e49b77d` terintegrasi di main. Timeout fixture role/PIN putaran pertama selesai melalui satu verifikasi Owner yang membuka sesi sekaligus menerbitkan bukti segar. Kasus yang sama lulus di suite akhir dengan asersi yang sama. Skema 61 dan integritas terbukti pada fixture native/Web serta migrasi Owner. Web standar +30 lulus startup dan verifikasi hash. [Bukti dan keterbatasan terukur](M58_FINAL_ACCEPTANCE.md).

## Rekonsiliasi bukti kandidat akhir · 11 Desember 2026

Verifikasi mengikat kandidat runtime `16385db62e3e6e1388256e4aaeaf1d08aede2413`, versi 0.5.8+30 dan skema 61. P95 hasil pengganti 9.786 ms memenuhi pengecualian yang disetujui hanya untuk stres DV8910 50.000 SKU `kopi` → `indomie goreng`. Dua belas operasi bisnis pada lease hasil atau facet lulus dalam satu detik. Bukti Realme `ca49510` tetap berlaku pada jalur satu kata 10.000 SKU. Poco dan Edge memberi bukti migrasi, pemulihan dan fungsi pada fixture. Status regresi, backup operasional dan rollout tercatat pada [ledger](M58_FINAL_ACCEPTANCE.md).

## Lanjutan akhir skema 61 · 11 Desember 2026

Gate Realme pada ca49510 tetap PASS. Edge terisolasi lulus migrasi V60→V61 dan backup terenkripsi beserta restore, checkout, pencarian dan facet sesudah migrasi. Penggantian dua kata DV8910 50.000 SKU terbukti menahan operasi lebih dari lima detik pada lease lama. Koreksi bertahap terbatas tersimpan lokal. Poco lulus restore arsip terenkripsi V57/V60/V61 ke V61 dan migrasi langsung 131 tabel. UI native Kasir dan Gudang lulus pada overlap reservasi dan batch kedaluwarsa. APK fixture awal dipulihkan. [Handoff](M58_C4_HIGH_HANDOFF.md).

## Cakupan penutupan terbaru · 11 Desember 2026

Uji Windows dan fixture SQLCipher DV8910 membuktikan bahwa tagihan lama, draft opname, promo dan fakta penjualan tetap dapat diakses saat aturan baru dinonaktifkan oleh preset Sederhana. Bukti Windows mencakup rekonsiliasi mode stok, kueri dan fokus saat Back, dan overlap kedaluwarsa/reservasi pada Kasir serta Gudang lokal. Rute tambahan yang belum lengkap meliputi akses UI kas dan retur setelah penurunan preset serta label overlap pada seluruh jalur native yang terdampak. Sumber produksi sejak `742a449` tetap sama. Bukti fungsi dan batas penerimaan di [ledger](M58_FINAL_ACCEPTANCE.md).

## Baseline kerja, 11 Desember 2026

Kandidat integrasi `codex/m58-c3` bersih pada `08d8b13f5df2e3fa85c66529afaf3aac8baec206` saat mulai. Remote menunjuk SHA yang sama, dengan selisih 0/0. `main` lokal dan remote tetap `9a54335cf46fc01ca3ab9010201f45a09e4cada4`. Ujung C2 remote `19e3f5a` dan `main` adalah leluhur kandidat. Sumber 0.5.8+29, skema 60. Gunakan worktree `m58-c2/codex-kasir-kit` untuk cabang C3. Worktree lain mencakup `main`, fixture C2 terlepas `1a0ac83` dan dua checkout historis `e57aa7b`; worktree tersebut dipertahankan.

Pemetaan per keputusan tetap di [ledger 36 keputusan](M58_FINAL_ACCEPTANCE.md#jejak-36-keputusan). Ambang, klasifikasi dan keterkaitan bukti per SHA ada di [ledger penerimaan](M58_FINAL_ACCEPTANCE.md). Proses awal tidak memuat tes Flutter aktif. ADB mengonfirmasi Poco F6 `24069PC21G` (arm64/API 36), Realme C11 `RMX3231` (ARM32/API 30/low-RAM) dan perangkat DV8910 `AX810`, produk `DV8947-KIX` (ARM32/API 30).

## Matriks rekonsiliasi

| Kontrak dan sumber | Status | Bukti berlaku dan pekerjaan minimum |
| --- | --- | --- |
| C1, keputusan 1–8 dan 31 · `product_group_service.dart`, `product_group_schema.dart`, `product_groups_screen.dart` | DONE · VERIFIED terarah · PARTIAL UI kandidat | Kandidat sparse, seleksi eksplisit, override tiap SKU, saran kait/lepas, revisi bulk dan histori SKU sudah diterapkan. Windows dan Chrome membuktikan pembuatan dan pratinjau; tambahan bulk atribut lulus di layanan. Tutup penerimaan UI atribut dan label pada rute terdampak tanpa mengulang alur yang sudah terbukti. |
| C2, keputusan 9–16 · `store_profile_settings.dart`, `member_rules.dart`, `store_profile_schema.dart` | DONE · VERIFIED terarah · PARTIAL matriks lintas rute | Bukti mencakup CAS preset, kewajiban master, pilihan member dengan ID, sesi lokal tanpa PIN, setup dan restore. Gunakan matriks desain untuk menutup kombinasi rute/penurunan preset yang belum diverifikasi. Periksa konfigurasi efektif, penolakan operasi baru serta keberlanjutan data lama. |
| C3, keputusan 17–30 · `adaptive_product_query.dart`, `deep_catalog_query.dart`, `deep_cashier_search.dart`, suite TLS `m55_lan_test.dart` | VERIFIED terarah · FAILED kinerja luas | Quick/Global/Scoped, facet dan cursor, alias, HID, optik Cashcow/QR, router dan Wi-Fi Direct punya bukti yang dapat dipakai. Kueri ukuran mencapai toleransi. Kueri tanpa ukuran menahan operasi di antrean basis data. Bandingkan hasil lengkap, lalu ukur 30 sampel UI dan operasi di Poco/ARM32 termasuk kontrol ukuran. |
| Integritas transaksi dan keamanan · `CartService`, operasi penerimaan/retur, `DatabaseCoordinator`, otorisasi LAN | VERIFIED terarah | Cek ulang fakta harga, stok, reservasi, HPP, integritas, idempotensi dan revoke pada tes terdampak. Bukti lama tetap berlaku untuk jalur yang sama. SQL baru harus tetap memakai snapshot dan izin yang sama. |
| Migrasi, backup dan restore, keputusan 31–33 · `schema.dart`, panduan backup dan SQLCipher | VERIFIED terarah | SQLCipher dan rollback DDL telah diuji pada fixture. Restore Android terenkripsi V57→60 dan V60→60 lulus di Poco. Drive nyata lulus pada akun dan profil uji terpisah. Chrome lulus restore terenkripsi. Ulangi jalur terdampak jika schema, data backup atau restore berubah. |
| C4 Windows, keputusan 34–35 | VERIFIED historis · STALE EVIDENCE untuk final | `b4c358e` lulus 1.076 PASS, 0 FAIL, 6 SKIP, exit 0 dan `done.success=true`. Angka itu berlaku pada SHA tersebut. F01 dan timeout LAN terdahulu telah ditutup. Jalankan satu suite final kandidat setelah koreksi dan uji terarah. |
| C4 perangkat | PARTIAL · BLOCKED sebagian | Realme lulus fungsi profil pada varian sebelumnya. APK indeks universal dan ARM32-only ditolak verifier. Kandidat akhir Realme belum terverifikasi. DV lulus fixture mandiri dan LAN router; transport Flutter VM lengkap masih terbatas. Bukti kinerja ARM32 masih memiliki kegagalan ambang. Gunakan runner terverifikasi. |
| C4 Web dan rollout, keputusan 36 | VERIFIED terarah · NOT RUN rollout final · DEFERRED soak M5.5 | Chrome/Edge origin uji lulus alur tercatat, sementara Poco Owner dan Web standar memakai artefak +29 lama. Suite akhir, penerimaan kandidat dan pemeriksaan pemulihan mendahului promosi. Pertahankan data dan paket yang aktif. |

Seluruh status bersumber dari laporan sesuai SHA masing-masing. Hasil kampanye tidak dijumlahkan. [Desain dan matriks profil](M581_582_583_DESIGN.md) · [Regresi Windows](M58_WINDOWS_REGRESSION.md) · [Eskalasi kinerja](M58_C4_HIGH_HANDOFF.md).

## Bukti baru lintas platform

- Chrome di origin sementara dengan profil browser disposable membuktikan pembatalan pratinjau mempertahankan profil efektif, konfirmasi mengaktifkan Operasional Lanjutan, dan konfirmasi kedua mengembalikan Toko Sederhana. APK atau basis data perangkat tidak terlibat. Artefak `final-dec11/web-preview/main.dart.js` SHA-256 `1f01ea795fcc1ab24e5852d7c393003f40ac1eb0396dd7dce3b61a3645a84f1c`. Bukti `build/m58-closure/scheduling/continuation/web-presets-final.log`, exit 0. Upaya sebelumnya berhenti di input DOM atau locator; retry memakai ketikan nyata dan aksi semantics menu. Ini menambah bukti C2 atas build pratinjau yang sudah ada.
- Origin Web standar sebelumnya tidak mendengarkan port 8765. Arsip standar cocok dengan SHA-256 yang tercatat dan JavaScript yang disajikan cocok dengan entri arsip. `dart tools/serve_web.dart 8765` dari checkout utama memulihkan layanan. `/version.json` mengembalikan 0.5.8+29. Promosi kandidat tetap menunggu gate.
- Checkout lain dipertahankan. Checkout utama punya berkas Gemini untracked, dan checkout filter/display punya perubahan lokal. Sumber kandidat dikerjakan hanya pada worktree integrasi.
- Chrome juga membuktikan pratinjau perubahan kemasan pada SKU terpilih, konfirmasi, dan nilai lama yang persisten ketika pratinjau berikutnya dibuka. Pratinjau berikut dibatalkan. Artefak sama dengan uji preset, bukti `build/m58-closure/scheduling/continuation/web-packaging-final.log`, exit 0. Upaya awal menunjukkan nilai terkonfirmasi tersimpan, namun otomasi input berikutnya kehilangan satu karakter. Retry final memakai keystroke terfokus dan aksi semantics. Penerimaan UI atribut rak, pemasok dan garansi tetap tercatat terpisah.
- **PASS Web pada sumber literal.** Build lokal terpisah dari `15eb1e6` memakai `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --output <direktori-pratinjau>` dengan exit 0. Chrome membuka fixture sintetis +29 pada origin uji yang sama, menjalankan Global dan pencarian typo, lalu menambahkan hasil ke keranjang. SHA-256 JavaScript `3c4ed40658d478a939834ff5b6046d1d61dac29a40f815a2f65d630e2321135a`. Bukti `build/m58-closure/scheduling/continuation/web-lexical-{build,cashier}.log`. Build memberi peringatan aset CupertinoIcons. Alur yang diuji selesai dan origin standar tetap memakai build lama.

## Sumber kandidat yang telah diverifikasi

`15eb1e6` mengurangi evaluasi SQL untuk token ASCII. `31a1212` memberi jalur indeks yang membuktikan halaman lengkap dan memakai proyeksi ranking sempit sebagai fallback. Uji cursor membuktikan kelanjutan halaman dan menjaga barang tanpa stok di belakang barang layak jual. Windows mencatat 40 PASS, 1 SKIP opt-in, dan analyzer bersih. Pratinjau Chrome dari `31a1212` memakai origin uji tersendiri. Tidak ada perubahan skema, string UI, transaksi atau jalur restore. [Ledger penerimaan](M58_FINAL_ACCEPTANCE.md) · [Handoff kinerja](M58_C4_HIGH_HANDOFF.md).

## Verifikasi pada kandidat +30

Regresi Windows akhir lulus pada `1d9792a`, dengan 1.084 PASS, 0 FAIL dan 6 SKIP. Realme menerima kembali APK integrasi dengan pengaman Android normal. Fungsi dan integritas pada 10.000 SKU lulus. Kontrol ukuran lulus sasaran. Operasi saat Global typo aktif dan hasil awal alias melampaui ambang. Koreksi `51715af` menuntaskan overflow edit massal pada uji ulang di perangkat. Pada stres DV8910, diagnosis memisahkan biaya penentuan keanggotaan dari pengelompokan; SQL penentuan keanggotaan sendiri melebihi dua detik. [Bukti dan status gate](M58_FINAL_ACCEPTANCE.md) · [Pengukuran bertahap](M58_C4_HIGH_HANDOFF.md).

## Rekonsiliasi snapshot Wi-Fi Direct

Retry lama lulus fungsi. Audit terpisah menemukan database dan kunci TLS yang berubah berasal dari fixture nonce aktif. Satu marker M5.5 sudah berubah sebelum pengukuran retry. Kegagalan pemeriksaan snapshot runner lama tetap dicatat. Bukti ini mendukung penerimaan fungsi dan menerangkan batas snapshot semula. Soak M5.5 tetap dijeda. [Ledger dan bukti audit](M58_FINAL_ACCEPTANCE.md).

## Penerimaan Web +30

Pratinjau lokal pada sumber `58dd820` lulus di Chrome dan Edge. Empat preset berlaku lewat route produksi dengan 24 indikator profil diperiksa per preset, pembatalan tidak menulis, dan reset mempertahankan asal preset. Kemasan SKU terpilih lulus pratinjau, konfirmasi dan persistensi. Pada 390 px, fixture +29 dibuka pada origin uji yang sama, draf bertahan setelah reload, penjualan tunai menyimpan satu barang, dan receipt dengan nomor transaksi yang sama muncul setelah reload. Setup EN mempertahankan locale dan kolom Kasir setelah reload. Restore terenkripsi memulihkan grup. Bukti `build/m58-prepare-final/web-{preset-matrix-retry,packaging,narrow-edge,checkout-resume,en-setup,restore}.log`. Semua langkah ini memakai profil browser sementara. Cek EN terhadap fixture demo lama berhenti pada locator bahasa; uji setup EN mandiri lulus.

## Katalog kecil

Pada 1.000 dan 5.000 SKU, 30 pengukuran per kueri pada masing-masing perangkat mencakup `kopi`, `koppi`, `kopi 600 ml` dan alias `mi goreng unggulan`. P95 terburuk 490 dan 484 ms pada Poco, 643 dan 739 ms pada DV8910. Pemeriksaan penggantian kueri memeriksa hasil nyata dari kueri lama dan teks perantara. Corpus serta pemrosesan checkout sintetis terisolasi. Putaran awal mengalami timeout sesi Pemilik fixture sebelum transaksi tambahan. Hasil kecil yang sudah tertulis dipertahankan dalam `catalogue-{poco,dv}-initial-partial.json`. Ulang hanya facet pada ukuran besar dan stres dengan sesi fixture diperbarui. APK sebelum putaran awal dan sidik jari terlindung cocok.

## Penerimaan native Poco +30

UI Gudang pada SQLCipher lulus pengeditan pemasok utama, rak, kategori, garansi, dan kemasan. Pratinjau menyertakan satu SKU terpilih, mengabaikan SKU kedua, lalu menyimpan pilihan. Pengosongan garansi juga lulus. Identitas, barcode, stok dan HPP tetap cocok. Pemeriksaan revisi, rollback dan pemasok alternatif memakai bukti layanan yang sudah ada. Bukti `native-ui-poco.log`. Uji Global Kasir EN lulus label stok nol, stok referensi kedaluwarsa, tidak dilacak, serta pengabaian SKU arsip dan penambahan satu unit layak jual. Overlap batch kedaluwarsa/cadangan tetap menggunakan uji domain dan widget ID/EN. Bukti `native-eligibility-poco.log`. Uji ulang memperbaiki nama fixture yang ditolak guard dan menunggu hasil SQL sebelum mencari baris. APK asli dan sidik jari cocok setelah setiap putaran.

Web menolak mematikan pelacakan jika 12 SKU terlacak belum direkonsiliasi dan menawarkan jalur mode sebagian. Konfirmasi langsung tidak tersedia. Bukti `web-stock-conflict-final.log`. Penerapan sebagian hingga penyesuaian individual menggunakan bukti transaksi rekonsiliasi pada Windows. Penerimaan rute native lain yang belum diperiksa tetap dicatat menurut cakupan masing-masing.
