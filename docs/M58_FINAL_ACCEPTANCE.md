# Penerimaan akhir M5.8

## Baseline dan status

**M5.8 masih terbuka.** Cabang integrasi `codex/m58-c3` lokal dan remote bermula pada `bff7a93`, penerus dokumentasi dari baseline Windows `c09a5f6623e83f80e5d330e3b3f24fc5a2d85ff9`. Main pada `9a54335` merupakan leluhur kandidat. Versi aplikasi 0.5.8+29, skema 60. SHA integrasi teruji `b4c358e780f0d7cedae6cb4777019b0254f8635d`. Kode produksi sama dengan `f356b4c`, sumber build kandidat Web dan benchmark.

## Ledger bukti lintas platform

| Gate | Platform | SHA atau identitas artefak | Status | Bukti dan tindakan |
| --- | --- | --- | --- | --- | --- |
| C4 Windows · baseline | Windows | c09a5f6 | PASS | 170 file, 1.075 PASS, 6 SKIP. |
| C4 Windows · kandidat | Windows | b4c358e | PASS | 171 file, 1.076 PASS, 6 SKIP, exit 0 dan done.success=true. Analyzer bersih. |
| C4 Windows · putaran kandidat pertama | Windows | f356b4c | FAIL | 1.075 PASS, 1 FAIL di setup jadwal EN, 6 SKIP. Uji ulang sesudah perbaikan tercatat di atas. |
| C1–C3 perangkat | Poco, Realme, DV8910 | Kandidat V60, SHA per putaran pada laporan asal | PASS terarah | Audit migrasi, kelompok, profil, pencarian dan backup. Cakupan per perangkat berbeda. |
| LAN fisik | Poco ↔ Realme | Kandidat V60, laporan C3 | PASS terarah | Router dan Wi-Fi Direct. Router mati belum diuji. |
| DV8910 | DV8947-KIX ARM32 | f356b4c + harness benchmark | PASS terarah / BLOCKED sebagian | SQLCipher mandiri lulus hingga 10.000 SKU. Transport VM dan pairing router tetap terhambat pada bukti terakhir. |
| Benchmark Global | Poco 50.000 SKU / Realme 10.000 SKU | Kandidat V60, laporan C3 | FAIL sasaran | P95 2.233 / 1.928 ms, debug, 8 sampel. DV8910 terukur di tabel berikut. Latensi UI masih perlu bukti. |
| Web historis dan rollout +29 | Chrome/Edge dan Poco | 1d0fcf8 | PASS historis | Artefak dan SHA-256 pada laporan C4. |
| Web kandidat terisolasi | Chrome desktop | f356b4c | PASS terarah | Fixture lama dibuka pada origin uji yang sama. Pencarian Katalog menampilkan petunjuk fuzzy. Draf belanja tetap ada setelah reload. |
| Web kandidat · C1 | Chrome desktop | f356b4c | PASS | Empat kandidat tercapai setelah pengguliran. Satu SKU dipilih dan ditinjau. Pratinjau harga diterapkan pada SKU tersebut. |
| Realme · retry | RMX3231 ARM32 | Diff Kasir pada f356b4c | PASS | Dua tes onboarding/penjualan dan input HID. APK fixture dipulihkan. 665 hash lama cocok. |
| Realme · awal | RMX3231 ARM32 | Diff Kasir pada f356b4c | BLOCKED | ADB putus sebelum instalasi. Nol kasus dimulai. |
| Feedback Gudang | Windows | f356b4c | PASS | Satu uji widget dengan hasil siap lebih awal dan kegagalan facet yang disuntikkan. |
| Rollout final | Web/Poco/main | — | NOT RUN | Menunggu penerimaan kandidat. |

## Bukti baru, kinerja dan keselamatan

DV8910 ARM32 menyelesaikan harness native mandiri SQLCipher dalam mode debug dengan korpus M5.8 dan delapan sampel per operasi. APK fixture sebelumnya dipulihkan dan 1.504 sidik jari cocok. `quick_check` dan FK lulus. Waktu layanan dalam ms (median atas / p95). Memori adalah RSS pada titik sampel, bukan puncak.

| SKU | Quick indeks | Typo adaptif | Global | Scoped | Facet ukuran Scoped | Facet grup Global | Kode indeks | RSS MiB |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 48 / 58 | 450 / 462 | 602 / 622 | 80 / 85 | 50 / 98 | 344 / 352 | 45 / 49 | 340,7 |
| 1.000 | 43 / 47 | 522 / 527 | 633 / 635 | 70 / 82 | 42 / 44 | 410 / 425 | 39 / 46 | 342,5 |
| 5.000 | 46 / 67 | 835 / 857 | 853 / 856 | 67 / 72 | 40 / 42 | 736 / 743 | 43 / 45 | 344,1 |
| 10.000 | 48 / 84 | 1.561 / 1.600 | 1.441 / 1.457 | 67 / 73 | 38 / 39 | 1.466 / 1.484 | 47 / 50 | 344,8 |

Global melampaui sasaran UX 300–500 ms di semua ukuran DV8910. Typo melewati sasaran sekitar 1 s pada 10.000 SKU. Waktu kode berindeks mengukur pencarian layanan, bukan scan hingga barang masuk keranjang. Windows memiliki bukti transaksi bersamaan, sementara distribusi latensi transaksi/scan pada perangkat, varian build rilis, dan puncak memori masih belum diukur. Realme lulus alur Simple dan input mirip HID. Sampel debug tunggal mengukur startup 22,690 s, setup 6,923 s, transaksi pertama 26,421 s. Sampel ini tidak mengukur waktu pengguna awam.

Baseline V60 meliputi rollback dan retry migrasi fixture, backup portabel native, arsip Web, serta pemulihan +29 yang dilaporkan pengguna sebelum migrasi Poco. Pemasangan lama menjaga 81 sidik jari sebelum startup dan mencocokkan fakta 128 tabel V57 setelah migrasi. Uji Realme terbaru memakai paket fixture terisolasi. Instalasi pertama terhambat ADB. Instalasi ulang lulus dan memulihkan 665 sidik jari dengan APK fixture yang sama.

Bukti setempat di `build/m58-final-acceptance/`: `dv-bench.log`, `realme-ui.log`, `realme-ui-retry.log`, `windows-target.jsonl`, `feedback.jsonl`, `schedule-probe.jsonl`, dan `schedule-fixed.jsonl`. APK benchmark `dv-bench.apk` SHA-256 `201399dc1190344e6988b1d76586fbd93d09199c515be83578a330a90003d7cf`. APK produksi +29 lama dan ZIP Web lama beserta hash tercatat pada [laporan C4](M58_INTEGRATED_ACCEPTANCE.md).

Build Web kandidat `build/web/main.dart.js` SHA-256 `4f16125a19e8579dafd8d2a80444966ce03e6270c4be51cabf807a75a5add280`. Chrome 158 dengan profil disposable membuka data fixture lama dan mempertahankan satu draf belanja setelah reload. Locator narasi fuzzy dikonfirmasi melalui nama aksesibilitas kotak pencarian. Uji browser yang diperluas ke katalog menemukan dua checkbox melalui semantics pada 900 px. Uji ulang dengan menggulir halaman mengamati empat opsi, lalu memilih satu dan memverifikasi perubahan harga terkonfirmasi. Bukti di `web-acceptance.log`, `web-c1-scroll.log`, `web-broad.log`, `web-acceptance-viewport.log`, dan `web-build.log`. Pemeriksaan backup terenkripsi, lokal EN dan layout kecil masih mengandalkan build sebelumnya.

## Regresi Windows kandidat

`flutter test --no-pub --machine --concurrency=3` selesai pada 171 file dengan 1.076 PASS, 0 FAIL, 6 SKIP, tanpa timeout atau kasus belum selesai. Runner berakhir dengan exit 0 dan `done.success=true`. Enam skip tetap dua benchmark M4 opt-in, satu benchmark katalog M5.8 opt-in, serta tiga kasus dengan guard Android. `flutter analyze --no-pub` lulus. Putaran kedua memperbaiki setup jadwal dan menambah nol tes dibanding putaran pertama. Tes feedback Gudang baru menjelaskan satu PASS tambahan dibanding baseline lama. Bukti akhir dan pelepasan pencegahan tidur sementara dirujuk pada [laporan regresi Windows](M58_WINDOWS_REGRESSION.md).

## Keputusan rollout

- **PASS** · Bukti perangkat yang tercatat mencakup fixture SQLCipher mandiri DV8910, onboarding dan HID sintetis Realme, Cashcow barcode dan QR Poco, serta pairing router dan Wi-Fi Direct Poco–Realme pada peran yang diuji. Kandidat Web lulus pemeriksaan terarah dengan profil terpisah.
- **FAIL** · Global Search masih melampaui sasaran latensi pada pengukuran debug yang sebanding. Angka ini mengukur layanan. Putaran Windows pertama kandidat juga gagal pada penyiapan fixture jadwal EN. Putaran sesudah koreksi dicatat terpisah.
- **BLOCKED** · Cakupan Flutter VM lengkap dan pairing router pada DV8910 masih terhambat pada bukti terakhir. Rollout kandidat tertahan oleh hasil kinerja dan cakupan penerimaan yang belum lengkap. Origin standar `127.0.0.1:8765` tidak merespons saat diperiksa. Pemulihan proses latar untuk build lama ditolak oleh kebijakan eksekusi; berkas build +29 masih cocok dengan arsipnya.
- **NOT RUN** · Uji C3 Wi-Fi Direct dengan router dimatikan, persetujuan Drive nyata, matriks aktivasi/kewajiban seluruh rute profil, distribusi latensi saat transaksi pada ARM32, instalasi Poco kandidat, promosi Web kandidat, serta merge main. Soak M5.5 tetap dijeda.

**Rekomendasi** Pertahankan M5.8 terbuka. Gunakan baseline verifikasi dan artefak +29 yang telah diaudit saat menyelesaikan pemeriksaan profil, pengukuran Global dan ketertinggalan DV8910. Integrasi main serta rollout produksi mengikuti gate penerimaan dan bukti pemulihan baru pada saat pemasangan.

## Jejak 36 keputusan

| No. | Komponen | Status | Bukti dan tindakan |
| --- | --- | --- | --- |
| 1 | C1 · Skema katalog dan layanan grup | PASS | Checkout fixture memakai ID SKU. Arsip grup mempertahankan SKU dan keterjualan. |
| 2 | C1 · Pilihan varian dan editor grup | PASS | Fixture memverifikasi pilihan ber-ID dan duplikat canonical. |
| 3 | C1 · Editor grup | PASS | Chrome memverifikasi kontrol label plus/minus. |
| 4 | C1/C2 · Form inventaris | PASS | Chrome +27 memeriksa form SKU ringkas Simple. Windows memeriksa matriks kewajiban. |
| 5 | C1 · Draft kelompok | PASS | Windows memverifikasi matriks sparse. Chrome membentuk empat opsi dan menyimpan satu SKU yang disetujui. |
| 6 | C1 · Layanan inventaris | NOT RUN sebagian | Default dapat ditimpa per SKU. Windows dan Chrome memeriksa pratinjau harga. Windows memeriksa konflik revisi dan rollback. Kode generator membawa pemasok, kategori, rak, harga, kemasan dan garansi. Uji penerimaan edit massal di luar harga masih terbuka. |
| 7 | C1 · Editor SKU lama | PASS | Fixture memeriksa saran tanpa penulisan serta kait/lepas eksplisit dengan ID lama. |
| 8 | C1 · Daftar Gudang | PASS | Daftar kelompok dan SKU memakai cursor. Filter Gudang diterapkan ke SKU sebelum diringkas per kelompok. Grup diurutkan menurut posisi SKU terbaik untuk sort selain nama. |
| 9 | C2 · Layanan profil | PASS | Windows memeriksa preset, asal, reset, pratinjau dan penolakan revisi kedaluwarsa. |
| 10 | C2 · Profil dan member | PASS terarah | Windows dan Android memeriksa matriks serta identitas. Audit UI fitur tambahan menunggu penerimaan. Verifikasi cakupan matriks UI dan rute layanan. |
| 11 | C2 · Kebijakan stok | PASS terarah | Windows memeriksa independensi mode, enforcement dan pola kerja. Penerimaan rekonsiliasi tetap diperlukan. |
| 12 | C1/C2 · Kebijakan katalog | PASS terarah | Chrome C1 memeriksa tiga kontrol. Pratinjau C2 menampilkan perubahan profil serta dampak SKU dan kelompok. |
| 13 | C2 · Onboarding dan pengelolaan | PASS terarah | Chrome memeriksa dua halaman, simulasi dan akses no-PIN. Android memeriksa sesi tanpa PIN dan konversi PIN. Pemulihan serta panduan kontekstual memiliki uji terpisah. |
| 14 | C2 · Pengaturan toko | PASS terarah | Chrome memeriksa jalur Pengelolaan. Hierarki menempatkan identitas, penjualan, katalog, perangkat, Tentang SkyBee dan zona bahaya. |
| 15 | C2 · Inventaris/member/checkout | PASS terarah | Kasus Windows dan Android memeriksa pilihan eksplisit member legacy pada transaksi kredit dan validasi fakta arsip. |
| 16 | C2 · Migrasi konfigurasi | PASS terarah | Toko lama memakai Custom migrasi. Pemulihan preferensi memakai scope instalasi aktif. Penerimaan lintas generasi Web/Android masih terbuka. |
| 17 | C3 · Pencarian dan navigasi | PASS | Windows memeriksa ketiga mode pada DTO pencarian. Pratinjau UI tersedia di kandidat Web. |
| 18 | C3 · Saran Kasir | PASS terarah | Windows memeriksa penanda kelompok pada hasil Quick. Uji lintas perangkat untuk aksi UI belum selesai. |
| 19 | C3 · State scope | PASS | Windows membuktikan 400 g sebagai syarat Global dan 800 g sebagai alternatif Scoped. Kueri awal mengurutkan Scoped. Tombol Pencarian awal dan keluar scope menerapkan perluasan eksplisit. |
| 20 | C3 · State filter | PASS terarah | Rute menyimpan permintaan asal. Penerimaan fokus dan Back lintas rute masih terbuka. Periksa fokus dan navigasi Back. |
| 21 | C3 · Editor filter | PASS terarah | Facet kelompok/varian/ukuran dan editor filter lanjutan tersedia di kandidat. |
| 22 | C3 · Agregasi | PASS | Windows membuktikan count untuk SKU setelah halaman hasil pertama. Loopback host mengembalikan 27 opsi dalam dua halaman tanpa duplikasi dan menolak cursor scope lain. |
| 23 | C3 · Query facet | PASS | Windows memeriksa OR varian, AND ukuran, dan pilihan self-excluding. |
| 24 | C3 · Eligibility SKU | PASS terarah | Kasir memakai eligibility yang sama dan layanan keranjang yang sama. Penerimaan stok dan expiry terintegrasi masih terbuka. Kandidat menampilkan alasan stok tidak mencukupi untuk SKU terlacak dengan saldo layak jual nol. |
| 25 | C3 · Keranjang resmi | PASS | Chrome menambah dari Deep Search ke draf yang sama lalu mencatat satu penjualan. Realme dan Windows memeriksa scan berulang dan suffix ganda. |
| 26 | C3 · Agregasi katalog | PASS | Facet berasal dari SKU yang cocok di scope aktif. Fixture menguji massa dan volume terpisah. |
| 27 | C3 · Alias | PASS | Windows memeriksa alias grup, konflik, barcode tetap persis, dan cursor terinvalidasi. Pembelajaran otomatis diblokir bila ada anggota alternatif aktif. |
| 28 | C3 · Penjadwalan pencarian | FAIL sasaran Global | P95 Global Poco pada 50.000 SKU turun dari 5.007 menjadi 2.233 ms. Realme pada 10.000 SKU turun dari 3.531 menjadi 1.928 ms. Sasaran Global masih terbuka. Kandidat memberi pesan batas fuzzy dan umpan balik hasil/facet terpisah. Saturasi budget aktual, latensi UI, dan cakupan DV8910 masih perlu bukti. |
| 29 | C3 · Input router | PASS sintetis dan optik Poco | Kasir memakai fallback aksi eksplisit saat HID/IME ambigu. Windows dan Realme memeriksa dua scan kode identik dan suffix ganda. Kamera dan fallback manual Kasir diuji sintetis pada 320 px ID/EN. Cashcow Poco F6 menambah dua unit dengan barcode berulang dan satu unit dengan QR produk. |
| 30 | C3 · Kasir/Gudang/LAN | PASS loopback, router dan Wi-Fi Direct | Loopback TLS memeriksa negosiasi deep, kode persis, DTO publik, facet/cursor dan revoke. Router Poco F6–Realme C11 lulus Global/Scoped dan facet. Wi-Fi Direct dengan peran terbalik lulus putus sesi, respons hilang, penjualan lokal, reconnect dan retry penerimaan tanpa duplikasi. |
| 31 | C1 · Migrasi SQLite | PASS fixture | SQLite 57→60 mempertahankan ID dan kolom fakta stok, HPP, member, penjualan, pembayaran, retur, supplier, dan draf aktif. DDL rollback/retry V58 teruji pada Realme dan Windows. Windows juga membuktikan rollback setelah V59 saat DDL V60 mulai dan retry sukses. |
| 32 | C1–C4 · Backup, Web, LAN | PASS terarah | Pemulihan data Poco +29 dilaporkan berhasil. Perlu gate baru jika artefak berubah. |
| 33 | C1–C4 · Urutan checkpoint | PASS rollout lokal / sisa penerimaan dicatat | C1–C3 memiliki bukti terarah. Gate data dan rollout lokal lulus. Latensi Global serta keterbatasan DV8910 dicatat di C4. |
| 34 | C1–C4 · Pengujian | PASS terarah / BLOCKED VM DV8910 | Windows, Chrome, Edge, Poco F6 dan Realme C11 memiliki hasil terarah. DV8910 lulus C1 dan fixture SQLCipher mandiri untuk C2 serta checkout kredit. Transport VM C2 berhenti sebelum kasus. |
| 35 | C1–C4 · Suite Windows | PASS | Windows b4c358e · 1.076 PASS, 6 SKIP, exit 0, done.success=true. |
| 36 | C4 · Rollout | PASS rollout lama | Artefak +29 dari 1d0fcf8. Rollout final mengikuti gate kandidat. |

[Laporan C1](M581_VARIANTS.md) · [C2](M582_ADAPTIVE_PROFILE.md) · [C3](M583_DEEP_SEARCH.md) · [C4 dan artefak](M58_INTEGRATED_ACCEPTANCE.md) · [Windows](M58_WINDOWS_REGRESSION.md).
