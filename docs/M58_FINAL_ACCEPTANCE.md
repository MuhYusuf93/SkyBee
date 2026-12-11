# Penerimaan akhir M5.8

## Penutupan M5.8 · 12 Desember 2026

**M5.8 CLOSED. Uji coba toko fisik READY.** SkyBee 0.5.8+30 memakai skema 61. Sumber teruji dan sumber artefak sama, `e49b77d4a93b9cf13e00f62fe0f1d1a2dd2b2fb7`. Runtime `16385db62e3e6e1388256e4aaeaf1d08aede2413`. Main terintegrasi fast-forward dan SHA sumber diverifikasi pada GitHub. Soak penuh M5.5 tetap dijeda.

- **PASS Windows.** 1.092 PASS, 0 FAIL, 6 SKIP, exit 0, `done.success=true`, tanpa timeout, kasus tertinggal atau teardown tertahan. Analyzer bersih dan pencegah tidur dilepas. Putaran sebelum koreksi fixture memiliki satu timeout dan tetap tercatat. [Regresi](M58_WINDOWS_REGRESSION.md).
- **PASS pencarian dan transaksi.** Tahap keyset ARM32 memeriksa revisi keanggotaan, izin dan generasi saat snapshot dibaca serta menjatuhkan hasil kueri usang. Biaya dan stok otoritatif tetap ditentukan pada transaksi. Di Realme 10.000 SKU, typo `koppi` p95 1.868 ms. DV8910 50.000 SKU `kopi` → `indomie goreng` lulus pengecualian p95 10.000 ms dengan p95 9.786 ms pada 12 sampel. Umpan balik p95 144 ms dan facet selesai p95 32.156 ms saat hasil sudah dapat digunakan. Seluruh operasi yang tumpang tindih selesai dalam satu detik. Ambang 4.000 ms tetap berlaku untuk beban 50.000 SKU lain. [Bukti kinerja dan reproduksi](M58_C4_HIGH_HANDOFF.md).
- **PASS Poco F6 Owner.** Pengguna melaporkan arsip eksternal +29 berhasil diekspor, divalidasi dan dipulihkan lewat aplikasi. Ukuran dan hash diverifikasi. APK +30 dipasang in-place pada `com.example.kasir_app.skybee` user 0 dengan UID dan signer sama. V60→V61 lulus audit 131 tabel asal, fakta lama cocok, FK valid dan `quick_check=ok`. Kasir tampil setelah startup dingin. Hash arsip eksternal tetap cocok. Fixture Poco sebelumnya memulihkan V57, V60 dan V61 ke V61 serta memeriksa kode salah, pembatalan, integritas stok/HPP dan otorisasi. [Skema](SCHEMA.md).
- **PASS Web standar.** Chrome pada profil terisolasi membuka data sintetis +29, menaikkan ke +30 pada origin uji yang sama serta memeriksa pencarian, keranjang, kelompok dan pemulihan terenkripsi setelah reload. Edge terisolasi memeriksa migrasi V60→V61, facet, checkout dan restore. Origin standar `http://127.0.0.1:8765/` menyajikan +30 dengan hash JavaScript identik. Startup lulus di profil disposable. Pengguna menyatakan tidak ada data Web yang perlu dipertahankan. Penyimpanan browser tetap utuh dan 47 berkas +29 disimpan.
- **NOT RUN dalam putaran final.** Soak penuh M5.5 tetap dijeda. Kampanye Realme, uji Cashcow, LAN router/Wi-Fi Direct dan Google Drive yang sudah lulus dipakai kembali pada cakupan masing-masing dan ditautkan dalam matriks.

Artefak dibangun ulang dari sumber teruji. APK debug mandiri mencakup ARM64, ARM32 dan x86-64, dengan verifikasi ELF/ZIP 16 KiB dan sertifikat yang sama. SHA-256 APK `e85af726b890aa38c5e83a54fd393c078d972d3886229c73c5273e3a40c2f14b`. SHA-256 JavaScript Web `9f8c54bb94934977efc726f87513baa210296f91ab3722f1395f869ea7e47a63` dan manifest 47 berkas `ee8ed1e7ed2b0c337045c60220e6216a274c1118fd6bbe201b1cb66ba2962c81`. Bukti lokal `build/m58-keyset-integrated/release-final/` mencakup `release-verification.json`, `apk-verification.json`, `web-manifest.json`, `owner-rollout.json`, `owner-ui-verification.json`, `web-smoke-verified-locator.log` dan `web-promotion-verification.log`. Dua timeout pratinjau Web berasal dari locator Back. Probe menemukan nama aksesibilitas `Kembali Kembali`. Uji ulang memakai target tombol pada layar Gudang yang terkonfirmasi dan lulus pada artefak yang sama.

## Gerbang Windows lulus · 12 Desember 2026

Sumber rilis yang diuji `e49b77d4a93b9cf13e00f62fe0f1d1a2dd2b2fb7`, runtime `16385db62e3e6e1388256e4aaeaf1d08aede2413`, versi 0.5.8+30 dan skema 61. **PASS Windows**, 1.092 PASS, 0 FAIL, 6 SKIP, exit 0 dan `done.success=true`, serta analyzer tanpa temuan. Build artefak baru berjalan. **NOT RUN** integrasi main, instalasi Owner dan promosi Web standar. [Regresi dan bukti](M58_WINDOWS_REGRESSION.md).

## Validasi kandidat akhir DV8910 · 11 Desember 2026

**PASS integritas serta respons operasi** DV8910 50.000 SKU pada 16385db. Dua belas overlap di fase hasil atau facet, operasi terlama 992 ms, umpan balik p95 144 ms, lease maksimum 800 ms, serta hasil dan hitungan tepat. **PASS ambang khusus penggantian.** Median/p95/maksimum 9.491/9.786/9.786 ms dengan ambang p95 10.000 ms yang disetujui pengguna khusus stres DV8910 50.000 SKU untuk `kopi` → `indomie goreng`. Ambang 4.000 ms berlaku untuk beban 50.000 SKU lainnya. **BLOCKED** integrasi dan rollout hingga regresi akhir dan artefak final lulus. Pengguna melaporkan pemulihan arsip Owner +29 berhasil. SHA-256 dan ukuran arsip eksternal diverifikasi. Pengguna menyatakan tidak ada data Web standar yang perlu dipertahankan. Origin dan penyimpanan browser tetap dipertahankan. M5.8 **OPEN**, uji toko fisik **NOT READY**. [Bukti dan prosedur](M58_C4_HIGH_HANDOFF.md).

## Putusan checkpoint kuota · 11 Desember 2026

**M5.8 OPEN. Uji toko fisik NOT READY.** DV8910 5c4b6dc lulus operasi pada fase hasil pengganti, tetapi p95 UI 9.785 ms dari 30 sampel melampaui target 4.000 ms. Respons operasi ketika facet pengganti aktif pada kandidat 16385db **NOT RUN**. Poco V61, Realme, Web terisolasi, serta 19 uji terarah dan analyzer pada kandidat terakhir **PASS**. Regresi penuh dan rollout **NOT RUN**. Tidak ada pengecualian baru. [Bukti dan pelanjutan](M58_C4_HIGH_HANDOFF.md).

## Checkpoint penerimaan akhir skema 61 · 11 Desember 2026

**M5.8 OPEN. Uji toko fisik NOT READY.** Bukti Realme 10.000 SKU lulus pada runtime ca49510. Web terisolasi lulus migrasi V60→V61, checkout, pencarian, facet, ekspor dan restore terenkripsi melalui reload. DV8910 50.000 SKU masih gagal pada penggantian dua kata dan latensi operasi yang benar-benar bertumpang tindih. Koreksi dua kata disimpan lokal dan penerimaan perangkat belum dijalankan. Poco lulus restore V57/V60/V61 ke V61, migrasi langsung V60 pada 131 tabel, serta UI overlap stok. Regresi akhir **NOT RUN**. Main dan rollout masih menunggu gate wajib. [Handoff](M58_C4_HIGH_HANDOFF.md).

## Gate Realme produksi · 11 Desember 2026

**PASS Realme C11**, kueri koppi pada 10.000 SKU, sumber ca49510. P95 hasil Global 1.868 ms, umpan balik 172 ms dan enam operasi berbeban 571–722 ms. Setiap kondisi mempunyai 30 sampel dan integritas fixture lulus. Runner exit 0 serta memulihkan APK awal dan 18 sidik jari. **M5.8 OPEN** dengan satu sampel penggantian DV8910 50.000 SKU di atas ambang stres. Regresi penuh serta rollout Android dan Web **NOT RUN** pada putaran ini. [Handoff dan bukti](M58_C4_HIGH_HANDOFF.md).

## Penerimaan terarah lanjutan ARM32 · 11 Desember 2026

- **PASS DV8910 50.000 SKU, operasi facet.** 32 overlap. P95 scan pertama/ulang, checkout, penerimaan otomatis 649/653/787/705 ms dan eksplisit 455/461/586/503 ms. Puncak RSS 241 MiB. UI awal kopi p95 1.527 ms, umpan balik 168 ms, delapan sampel. Nilai stok, HPP, FK dan quick_check lulus.
- **PASS fungsi penggantian kueri DV8910.** Satu sampel menunjukkan hasil 5.755 ms dan facet selesai 27.208 ms. Durasi hasil melebihi sasaran UI stres 4.000 ms pada sampel itu. Distribusi p95 penggantian **NOT RUN**. Tidak ada toleransi baru.
- **PASS kandidat strong/shortlist di Windows dan probe SQLCipher.** Rencana probe mempertahankan 240 ID dan peringkat. Penerimaan UI aktual Realme untuk kandidat ini **BLOCKED** sampai perangkat tersedia. Rute dan operasi produksi versi sebelumnya tetap terikat pada SHA masing-masing.
- Regresi Windows penuh, rollout APK dan promosi Web **NOT RUN**. M5.8 **OPEN**. [Handoff](M58_C4_HIGH_HANDOFF.md).

## Checkpoint integrasi produksi keyset · 11 Desember 2026

**M5.8 OPEN.** Kesetaraan facet, validasi mutasi dan migrasi skema 60 ke 61 lulus pada Windows terarah, dengan 53 PASS, 0 FAIL, 1 SKIP opt-in, exit 0 dan done.success=true. Poco F6 10.000 SKU lulus kontrol terarah biasa, typo, ukuran dan facet. APK fixture awal serta data terlindungi cocok.

**PASS Realme untuk lima operasi bisnis** pada 10.000 SKU, termasuk scan berulang, dengan 30 sampel per kondisi. **FAIL UI Realme** dengan p95 2.267 ms terhadap batas 2.000 ms. **PASS kontrol DV8910 10.000.** Pengukuran terbatas 25.000 mencatat p95 scan otomatis 642 ms sesudah koreksi. **FAIL runner DV8910 50.000** pada batas tunggu fixture. Pengukuran bisnis tier tersebut **NOT RUN**. APK awal dan sidik jari terlindungi kembali pada semua perangkat. Browser terisolasi lulus migrasi dan fungsi pencarian terarah. Kandidat runtime 2836c2a. Bukti dan tabel p95 ada pada [handoff](M58_C4_HIGH_HANDOFF.md).

**NOT RUN** regresi Windows penuh, penerimaan toko fisik dan rollout berdasarkan ruang lingkup sesi ini.

## Kontensi ARM32 · 11 Desember 2026

**M5.8 OPEN.** Kueri alias `mi goreng unggulan` di Realme 10.000 SKU lulus toleransi khusus 2.050 ms dengan p95 2.023 ms, maksimum 2.172 ms, umpan balik p95 175 ms dan SKU yang tepat. Ambang awal 2.000 ms tercatat dalam riwayat. Toleransi operasi typo dan seluruh ambang lain tetap berlaku.

Realme dapat memasang kembali APK probe diagnostik dengan verifikasi normal. SQL typo yang dipotong dengan seek tunggal menurunkan maksimum satu statement halaman menjadi 666 ms pada probe statis, tetapi keseluruhan SQL halaman beserta posisi dan shortlist memerlukan 1.827 ms sebelum pekerjaan rute, guard dan pemetaan. Lima sasaran operasi produksi typo tetap belum lulus. Pada DV8910 50.000 SKU, bentuk serupa menurunkan SQL facet terlama dari 2.539 ms menjadi 568 ms pada batch 2.048 dan mempertahankan jumlah facet tepat. Pilot DV8910 dengan lima sampel per operasi selama SQL facet kandidat memberi p95 scan 662 ms, checkout 767 ms dan penerimaan 685 ms. Scan barcode yang sama, HPP dan integritas fixture lulus. Nilai ini berlaku untuk prototipe yang masih memerlukan snapshot dan integrasi rute produksi. Windows terarah 38 PASS, 1 SKIP opt-in dan analyzer bersih. [Pengukuran dan batas bukti](M58_C4_HIGH_HANDOFF.md).

## Penerimaan terarah lanjutan · 11 Desember 2026

**M5.8 OPEN. Uji toko fisik NOT READY.** Aplikasi kandidat tetap 0.5.8+30, skema 60, dengan sumber runtime `51715afed45273ed193cb03f36a0d3fe0bcfa7a9`. Perubahan lanjutan menambah uji dan pengaman runner Android. Bukti aplikasi sebelumnya tetap terikat pada sumber masing-masing.

- **PASS Windows terarah.** 40 PASS, 0 FAIL, 0 SKIP, exit 0, dan `done.success=true`. Penurunan Lanjutan ke Sederhana menolak tagihan baru, perubahan promo aktif, dan draft opname baru. Tagihan lama tetap bisa dibayar, draft lama bisa diposting, promo bisa diarsip, dan fakta penjualan/HPP tetap sama. Rekonsiliasi mode stok mencakup konflik, peralihan melalui mode sebagian, serta penerapan ulang target. Saran Quick dan Global serta Gudang setuju pada stok fisik 4, kedaluwarsa 3, reservasi 2 dan jumlah layak jual 1 saat dua unit yang direservasi berada pada batch kedaluwarsa yang sama. Checkout hanya mengambil batch segar. Layers membuka alternatif grup, Back memulihkan kueri dan fokus serta menjaga draf. Bukti `build/m58-final-closure/functional-retry.jsonl`. `flutter analyze --no-pub` bersih, exit 0.
- **PASS DV8910 SQLCipher.** Dua kasus profil memeriksa penurunan preset dan eligibility kedaluwarsa/reservasi. Hasil `PASS`, exit 0, APK awal kembali dan 1.545 sidik jari fixture cocok. Bukti `build/m58-final-closure/dv-functional.log`. Ini mencakup jalur layanan; bukti widget berasal dari Windows dan kampanye sebelumnya.
- **FAIL instalasi fixture debug Realme.** Verifikasi Android menolak APK, kemudian fallback Flutter menghapus paket integrasi. APK semula dipasang ulang dan hash persis. Sebanyak 724 sidik jari fixture lama tidak cocok setelah reinstall. Paket reguler dan `.skybee` tidak terpasang pada Realme. Runner sekarang menolak instalasi Flutter di atas fixture yang harus dipertahankan. Android juga menolak APK profil terarah pada jalur in-place. Upaya itu berhenti tanpa menghapus APK awal. [Bukti pemulihan dan pengaman](M58_REALME_FINAL_GATE.md).
- **FAIL kinerja, memakai checkpoint High.** Realme `koppi` pada 10.000 SKU gagal untuk lima operasi berbeban. Pengguna menerima p95 alias 2.023 ms dengan ambang 2.050 ms khusus `mi goreng unggulan` pada Realme 10.000 SKU. Fungsi alias lulus, p95 umpan balik 175 ms, dan maksimum UI 2.172 ms. Ambang historis 2.000 ms tetap dicatat; hasil lain memakai batas yang sudah berlaku. DV8910 50.000 SKU mengulang jeda operasi facet 2,56–2,73 detik. Poco dan kueri katalog normal yang sebelumnya memenuhi batas tetap tercatat PASS. [Angka, semantik dan batas bukti](M58_C4_HIGH_HANDOFF.md).
- **BLOCKED** integrasi main dan rollout. **NOT RUN** regresi pada calon final terintegrasi, build distribusi baru, pemulihan operasional baru, pemasangan Poco dan promosi Web. Poco Owner serta Web standar masih +29. Server Web lokal diaktifkan kembali memakai artefak +29 yang sama dan JavaScript yang disajikan cocok dengan hash lokal. Bukti `build/m58-final-closure/web-retained.json`. Soak M5.5 dijeda.

Selesaikan gate kinerja yang gagal dengan koreksi terukur dan ulangi hanya skenario terdampak. Tutup penerimaan UI native yang masih tersisa untuk rute kebijakan profil dan stok. Setelah kandidat memenuhi gate, jalankan regresi Windows penuh pada SHA itu serta verifikasi pemulihan operasional sebelum rollout.

## Persiapan penutupan +30 · 11 Desember 2026

**M5.8 OPEN.** Baseline aplikasi +30 `19707bb` menyelaraskan manifest backup dan layar Tentang dengan nomor build 0.5.8+30 dari `58dd820`. Skema 60 dan perilaku pencarian `31a1212` tetap berlaku. Kompatibilitas restore Web lulus lagi pada artefak terkoreksi. Regresi Windows pada `1d9792a` **PASS** (1.084 PASS, 0 FAIL, 6 SKIP, exit 0, `done.success=true`). Realme C11 kembali tersedia; APK fixture ARM32 +30 diterima dengan verifikasi Android normal. Penerimaan Realme belum lulus karena latensi operasi Global typo aktif. Skenario alias khusus telah diterima sesuai toleransi yang disetujui. Riwayat penolakan APK dipertahankan. [Regresi Windows](M58_WINDOWS_REGRESSION.md). [Gate Realme dan prosedur rollout](M58_REALME_FINAL_GATE.md).

Pengguna menerima toleransi praktis p95 **850 ms Poco / 1.100 ms ARM32** hanya untuk barcode→keranjang dan Quick Search yang bertumpang tindih dengan SQL Global typo berat pada katalog besar. Global biasa tetap memakai **800/1.000 ms** untuk kedua operasi. Checkout/penerimaan **1.000/1.200 ms**, Scoped **800/1.000 ms**, respons awal **200 ms**. Matriks Global UI, target idle, integritas, dan larangan starvation tetap berlaku.

Enam kombinasi kueri dan perangkat dari putaran 30 sampel `31a1212` lulus ketika dinilai dengan kebijakan ini. Maksimum `koppi` barcode/Quick adalah 809,573/816,589 ms pada Poco dan 1.040,986/1.044,145 ms pada DV8910. Tidak ada sampel operasi multi-detik dalam ringkasan putaran itu. Hasil fungsi, stok, HPP, FK dan pemulihan fixture lulus. Bukti rekonsiliasi mikrodetik `build/m58-prepare-final/reclassified-{poco,dv}.json`. Angka dan verdict dengan batas sebelumnya disimpan di bawah sebagai histori. Uji facet aktif, input berulang dan stres dinilai terpisah.

### Facet aktif dan stres ARM32

**PASS beban normal.** Mode profil pada +30, masing-masing 30 sampel dengan waktu antre dihitung. Ulang scan dua kali pada draf yang sama, satu saat SQL Global aktif dan satu saat SQL facet aktif. Hasil tepat dua unit SKU dan total Rp24.000. Checkout dan penerimaan memakai API produksi. Jumlah transaksi, stok 10, HPP, `quick_check`, dan FK cocok.

| Profil | Global scan p95 | Facet scan p95 | Facet checkout p95 | Facet penerimaan p95 | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: |
| Poco, 50.000 SKU | 330 ms | 532 ms | 583 ms | 547 ms | 333 MiB |
| DV8910, 10.000 SKU | 353 ms | 803 ms | 924 ms | 850 ms | 250 MiB |
| DV8910, 25.000 SKU, 5 sampel stres | 734 ms | 1.489 ms | 1.589 ms | 1.520 ms | 252 MiB |
| DV8910, 50.000 SKU, 5 sampel stres | 1.365 ms | 2.609 ms | 2.723 ms | 2.659 ms | 260 MiB |

**FAIL stres 50.000 SKU.** Semua lima pengulangan pada masing-masing operasi facet menunggu lebih dari dua detik. Tidak ada transaksi hilang atau ganda. UI pertama 1.426/3.479/1.689 ms untuk luas/typo/ukuran masih dalam batas stres 4.000 ms. Umpan balik 167–169 ms. Penggantian menuju kueri spesifik pada kondisi stres mencapai 5.596 ms dan facet selesai sekitar 21,46 detik. Tidak ada hasil usang yang menggantikan hasil yang aktif. Batas khusus typo tidak digunakan pada pengukuran facet ini. Kegagalan latensi stres tetap menjadi gate terpisah.

**PASS isolasi.** Kedua runner profil exit 0. APK fixture awal dan sidik jari 1.730 Poco serta 1.539 DV8910 cocok, termasuk pemeriksaan paket terlindung yang tersedia. Bukti `build/m58-prepare-final/catalogue-{poco,dv}-retry.log` dan ringkasan berdampingan. Definisi harness `catalogue_and_facets_retry.dart.txt`. Build `& build/m58-prepare-final/build-catalogue-retry.ps1`, lalu `python -u build/m58-closure/scheduling/closure-run.py <poco|dv> final-catalogue-retry`. Hasil ukuran 1.000/5.000 dan batas awal fixture dicatat di audit.

### Realme C11 · kandidat +30

**PASS** instalasi fixture profil ARM32 melalui verifikasi Android normal. Putaran gabungan mengakhiri jendela 1.000 detik sebelum menulis penanda akhir, lalu berhasil mengembalikan APK fixture awal dengan 705 sidik jari cocok. Hasil tersimpan per kueri tetap dapat dinilai terpisah. Bukti `build/m58-prepare-final/native-realme-final.log` dan `native-realme-final.partial.json`.

- **PASS** hasil pertama pada 1.000/5.000 SKU untuk empat kueri, p95 maksimum masing-masing 635/789 ms dari delapan sampel per kueri. Pada 10.000 SKU, 30 sampel memberi p95 478 ms untuk `kopi` dan 1.674 ms untuk `koppi`. Umpan balik skeleton untuk dua kueri 10.000 SKU terukur 169/178 ms. Pada `kopi` 1.000 dan 5.000 SKU, skeleton terlihat pada 1/8 dan 0/8 sampel. Waktu umpan balik pada sampel lain belum terukur.
- **PASS** integritas stok/HPP, transaksi dan penerimaan, FK, serta pengulangan scan saat Global dan facet aktif. P95 `kopi` facet aktif untuk scan/checkout/penerimaan adalah 895/1.053/973 ms. P95 `kopi` Global aktif untuk scan/checkout/penerimaan/Quick/Scoped adalah 614/870/813/536/567 ms.
- **FAIL** responsivitas `koppi` Global aktif pada 10.000 SKU. P95 scan/checkout/penerimaan/Quick/Scoped masing-masing 1.625/1.827/1.696/1.605/1.514 ms. Seluruh operasi melampaui batas masing-masing; tidak ada sampel operasi mencapai dua detik. P95 idle masing-masing 112/236/145/69/98 ms.
- **PASS** tujuh kasus fixture debug pada `1d9792a`, termasuk profil, identitas, no-PIN, restore V57 dan V60, serta kelayakan Global Kasir. **FAIL** satu kasus edit massal. Dropdown atribut mencatat overflow 19 px pada lebar isi 204 px; asersi fakta produk tetap lulus.
- **PASS** kasus edit massal yang sama pada koreksi `51715af`, 1 PASS, tanpa overflow. Pratinjau, pilihan SKU, konfirmasi, pengosongan dan fakta produk lulus. Windows terarah 23 PASS, analyzer lulus. Bukti `native-realme-final-ui.log`, `native-realme-narrow-bulk.log` dan [laporan Windows](M58_WINDOWS_REGRESSION.md).
- **PASS** kontrol ukuran `kopi 600 ml` dan fungsi alias pada putaran terpisah 30 sampel dari `51715af`, runner exit 0 dengan penanda fixture PASS. UI ukuran p95 823 ms. P95 ukuran berbeban untuk scan/checkout/penerimaan/Quick/Scoped 803/952/864/814/785 ms. **FAIL historis / PASS dengan toleransi disetujui.** UI alias `mi goreng unggulan` mencapai p95 2.023 ms dan maksimum 2.172 ms. Ambang asal 2.000 ms; pengguna menyetujui 2.050 ms khusus skenario ini. Umpan balik alias p95 175 ms lulus. APK awal pulih dan 722 sidik jari cocok. Bukti `native-realme-final-tail.log` dan `native-realme-final.metrics.json` pada direktori persiapan.
- **BLOCKED** rollout tertahan oleh kinerja Realme, stres facet DV8910 dan sisa penerimaan lintas rute. Merge, pemasangan Poco Owner, promosi Web, serta suite penuh sesudah koreksi visual **NOT RUN**.

[Reproduksi Realme](M58_REALME_FINAL_GATE.md) · [Diagnosis ARM32](M58_C4_HIGH_HANDOFF.md).

## Histori sebelum persiapan +30 · 11 Desember 2026

**PARTIAL.** Kandidat aktif `31a1212` pada `codex/m58-c3` meneruskan optimasi literal ASCII `15eb1e6`. Skema 60 dan versi 0.5.8+29 tetap berlaku. Status bukti, rekonsiliasi sumber dan sisa pekerjaan tercatat pada [audit lanjutan](M58_CONTINUATION_AUDIT.md).

- **PASS terarah Windows.** `flutter test --no-pub --machine --concurrency=3 test/m53_search_test.dart test/m583_deep_search_test.dart test/m583_search_feedback_test.dart test/m55_lan_test.dart test/m582_store_profile_test.dart` mencatat 40 PASS, 0 FAIL, 1 SKIP benchmark opt-in, exit 0, dan `done.success=true`. `flutter analyze --no-pub` bersih pada sumber literal yang sama. Bukti `build/m58-closure/scheduling/continuation/targeted-lexical-final.jsonl` dan `analyze.log`. Kampanye penuh 1.076 PASS dan 6 SKIP tetap berlaku untuk `b4c358e`.
- **PASS fungsi native.** Poco F6, DV8910, dan Realme C11 menyelesaikan fixture profil SQLCipher pada sumber literal. Hasil menegaskan SKU, transaksi, stok, nilai persediaan, dan integritas untuk tiga kueri. APK fixture semula dipulihkan dan sidik jari paket terlindung yang tersedia cocok. Verifikator Realme menerima APK fixture baru. Bukti `native-{poco,dv,realme}.log` pada folder yang sama.
- **FAIL kinerja berbeban.** P95 scan→keranjang untuk kopi dan koppi berturut-turut 626/879 ms pada Poco, 1.083/1.387 ms pada DV8910, dan 1.145/1.563 ms pada Realme. Semua hasil UI pertama dan kontrol ukuran pada kampanye literal berada dalam toleransi. Optimasi set metadata tidak dipilih setelah regresi pada probe typo native. [Angka, eksperimen dan reproduksi](M58_C4_HIGH_HANDOFF.md).
- **PASS terarah Web C1/C2.** Chrome pada artefak pratinjau sebelumnya menguji persistensi edit kemasan SKU terpilih, pembatalan pratinjau preset, penerapan Operasional Lanjutan, serta pengembalian Toko Sederhana melalui konfirmasi. Bukti `web-packaging-final.log` dan `web-presets-final.log`. Origin standar kembali melayani artefak +29 yang telah diaudit.
- **PASS Web pada sumber literal.** Build lokal terpisah dari `15eb1e6` memakai `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --output <direktori-pratinjau>` dengan exit 0. Chrome membuka fixture sintetis +29 pada origin uji yang sama, menjalankan Global dan pencarian typo, lalu menambahkan hasil ke keranjang. SHA-256 JavaScript `3c4ed40658d478a939834ff5b6046d1d61dac29a40f815a2f65d630e2321135a`. Bukti `build/m58-closure/scheduling/continuation/web-lexical-{build,cashier}.log`. Build memberi peringatan aset CupertinoIcons. Alur yang diuji selesai dan origin standar tetap memakai build lama.
- **BLOCKED rollout akhir.** Gate latensi operasi kueri luas dan typo masih terbuka. Poco Owner memakai 0.5.8+29. Regresi Windows penuh kandidat, merge dan promosi Web final **NOT RUN**. Soak M5.5 **DEFERRED**.

### Kandidat sumber terkini

`31a121266083de357bb824487cce3716052c08eb` menambah halaman Global Kasir dari indeks jika ada cukup hasil layak jual untuk membuktikan halaman serta kelanjutannya. Jalur lengkap memakai satu snapshot, ranking dan cursor yang sama. Koreksi menjaga data, izin, facet, SQLite V60 dan alur pengguna. Windows terarah 40 PASS, 0 FAIL, 1 SKIP, exit 0, `done.success=true`. Analyzer lulus. [Perintah dan bukti](M58_WINDOWS_REGRESSION.md).

Build pratinjau Web dari sumber ini lulus di Chrome 158. Fixture lama dapat dibuka pada origin uji yang sama dan hasil pencarian bisa masuk ke keranjang. SHA-256 `5c31ee3b639ae0f383739589903dd9fe9d0c3974a06edb9e67defe3e8e4f3a14`. Bukti `build/m58-closure/scheduling/continuation/web-hybrid-{build,cashier}.log`. Web standar dan aplikasi mandiri pada Poco Owner terverifikasi tetap 0.5.8+29.

Realme **BLOCKED** untuk kalkulasi kinerja kandidat terakhir. Verifikator menerima APK putaran literal, set dan pilot proyeksi, lalu menolak APK fixture indeks universal dan ARM32-only. Kedua penolakan mencatat `INSTALL_FAILED_VERIFICATION_FAILURE`. Hash APK asli cocok setelah penolakan. Bukti `native-indexed-realme.log` dan `native-indexed-arm-realme.log`. Soak M5.5 tetap dijeda.

#### Putaran profil pada Poco dan DV8910

P95 dalam ms, 30 sampel per kueri dan kondisi. Batas evaluasi menggunakan mikrodetik asli.

| Perangkat / kueri | Global UI | Scan → keranjang | Checkout | Penerimaan | Quick | Scoped | Gate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Poco / kopi | 489 | 405 | 472 | 395 | 401 | 345 | PASS |
| Poco / koppi | 660 | 808 | 880 | 803 | 806 | 744 | FAIL scan, Quick |
| Poco / kopi 600 ml | 481 | 475 | 565 | 530 | 498 | 420 | PASS |
| DV8910 / kopi | 464 | 350 | 471 | 387 | 315 | 304 | PASS |
| DV8910 / koppi | 1.178 | 1.040 | 1.170 | 1.092 | 1.040 | 976 | FAIL scan, Quick |
| DV8910 / kopi 600 ml | 806 | 743 | 883 | 807 | 746 | 727 | PASS |

Umpan balik p95 163–173 ms. Keduanya lulus fungsi dengan exit 0, 180 penjualan dan 180 penerimaan sintetis per perangkat, kecocokan SKU, stok, HPP, FK, dan integritas. APK awal serta sidik jari fixture 1.726 pada Poco dan 1.535 pada DV8910 terverifikasi. Bukti `native-hybrid-{poco,dv}.log`. SHA-256 APK profil `dcf68bf4300f270e89322f1aa4b104c34967aefd009c81345b76298519f3ce72`. Build melalui `& build/m58-closure/scheduling/continuation/build_native_hybrid.ps1`. Jalankan `python -u build/m58-closure/scheduling/closure-run.py <poco|dv> broad-hybrid`. Status keseluruhan **PARTIAL**. Regresi penuh kandidat dan rollout tetap menunggu gate.

## Baseline dan status

**M5.8 masih terbuka.** Cabang integrasi `codex/m58-c3` lokal dan remote bermula pada `bff7a93`, penerus dokumentasi dari baseline Windows `c09a5f6623e83f80e5d330e3b3f24fc5a2d85ff9`. Main pada `9a54335` merupakan leluhur kandidat. Versi aplikasi 0.5.8+29, skema 60. Baseline regresi penuh `b4c358e780f0d7cedae6cb4777019b0254f8635d`. Kandidat sumber `5dfa1428d9bceede597efdc7485bad3760d9844b` mempertahankan perubahan sebelumnya. Regresi penuh kandidat menunggu gate penerimaan.

## Rekonsiliasi kandidat · 11 Desember 2026

Ambang Global di bawah tetap berlaku. Untuk katalog besar dengan pencarian aktif, toleransi p95 Poco/ARM32 adalah barcode 800/1.000 ms, checkout dan penerimaan 1.000/1.200 ms, Quick dan Scoped 800/1.000 ms, serta umpan balik 200 ms pada kedua kelas perangkat. Target kondisi idle tetap berlaku. Stall berulang, starvation, ANR, dan kegagalan integritas tetap menghalangi penerimaan.

**PASS · Kueri berukuran.** Uji SQLCipher mode profil 30 sampel mencatat p95 Global Realme 839 ms, DV8910 822 ms, Poco 633 ms. P95 kondisi Global aktif untuk barcode/checkout/penerimaan/Quick/Scoped berturut-turut 809/970/876/851/892 ms pada Realme, 744/859/795/744/734 ms pada DV8910 dan 544/620/653/622/498 ms pada Poco. Umpan balik 171–173 ms. Seluruh nilai memenuhi toleransi baru dalam skenario ini. Data penjualan dan penerimaan sintetis konsisten. Hasil kueri tanpa ukuran dinilai terpisah. [Handoff kinerja](M58_C4_HIGH_HANDOFF.md).

**PASS · Fungsi host terarah.** 38 kasus, 0 gagal, 0 skip, `done.success=true` pada rangkaian inventaris, profil, overlay, checkout dan retur pemasok. Bukti `build/m58-closure/final-dec11/functional.jsonl`. Bukti ini menambah regresi pencarian sebelumnya yang mencatat 35 PASS dan satu benchmark opt-in dilewati. Cakupan rute UI, native dan Web dinilai secara terpisah.

**FAIL · Kueri luas `kopi`.** Probe enam sampel mode profil tanpa fence, 50.000 SKU Poco dan 10.000 SKU DV8910. Hasil Global UI memenuhi batas dengan maksimum 981 dan 1.683 ms. Latensi maksimum barcode/checkout/penerimaan/Quick/Scoped berturut-turut 1.018/1.042/1.023/1.011/982 ms pada Poco dan 1.566/1.641/1.579/1.520/1.543 ms pada DV8910. Jeda berulang muncul di beberapa sampel; median barcode sekitar 1.012 dan 1.559 ms. SQLite dan transaksi sintetis lulus. Ini diagnostik enam sampel, sehingga belum menjadi klaim distribusi p95 final. Bukti `build/m58-closure/final-dec11/broad-{poco,dv}.log`. APK awal dan sidik jari fixture dipulihkan. Realme **BLOCKED** oleh `INSTALL_FAILED_VERIFICATION_FAILURE` pada APK fixture terverifikasi; tidak ada pengaturan verifikasi Android yang diubah.

**PASS · Label stok ID/EN.** Dua uji widget pada komponen yang dipakai saran Quick dan baris Global/Scoped memeriksa stok nol, jumlah layak jual yang kurang, overlap expiry dan reservasi, stok tak terlacak, kedaluwarsa referensi, dan arsip. Bukti `build/m58-closure/final-dec11/labels-final.jsonl`. Uji domain terarah memeriksa fakta sumber dan validasi checkout.

**PASS · Preview Web kandidat, cakupan terarah.** Chrome terisolasi memeriksa perpindahan data fixture pada origin yang sama, pencarian dan keranjang, edit kategori terpilih dengan pratinjau dan konfirmasi, tata letak 390 px, serta backup terenkripsi dan restore grup setelah reload. Retry edit kategori lulus setelah locator semula timeout. Retry backup menggunakan input keyboard pada field frasa sandi; unduhan, pemilih berkas dan verifikasi grup lulus. SHA-256 `build/m58-closure/final-dec11/web-preview/main.dart.js` adalah `1f01ea795fcc1ab24e5852d7c393003f40ac1eb0396dd7dce3b61a3645a84f1c`. Bukti `web-current-cashier.log`, `web-bulk-retry.log`, `web-restore-keyboard.log`, dan `web-narrow.log`. Cakupan preset UI lengkap belum tuntas.

**PASS · Restore lintas skema Android.** Dua kasus Poco pada fixture SQLCipher memulihkan arsip terenkripsi skema 57 dan 60 ke skema 60 melalui jalur setup. Arsip sintetis dibuat dengan exporter kandidat. Kode salah dan pembatalan mempertahankan DB tujuan. Setelah restore, periksa integritas, ID SKU, barcode, jumlah tiga, nilai HPP, serta status profil migrasi pada kasus V57. Upaya awal menguji barcode lewat instance Kasir yang penerbit otorisasinya sengaja diinvalidasi oleh restore; retry membuat ulang scope aplikasi sebagaimana startup. APK fixture awal kembali. Audit 1.703 sidik jari fixture, 95 sidik jari SkyBee serta hash DB biasa cocok. Bukti `build/m58-closure/final-dec11/portable-profile-poco-reopen.log`. Google Drive nyata yang diuji pada profil terisolasi tetap menjadi bukti terpisah.

**PASS · Edge preview terarah.** Pencarian katalog, draf dan persistensi pada 390 px lulus di Edge `158.0.4370.61`. Aksi eksplisit perluasan salah ketik, Back dan draf setelah reload lulus terpisah di Chrome ID (`web-typo-expand.log`). Bukti `build/m58-closure/final-dec11/web-narrow-edge.log`. Bahasa ID dan EN lulus pada widget stok bersama. Pengulangan lintas locale pada Web masih terkendala locator menu. Tidak ada kegagalan aplikasi yang terkonfirmasi dari timeout locator tersebut.

**BLOCKED · Rollout.** Kontensi kueri luas masih memerlukan pembuktian dan koreksi sebelum penerimaan, regresi penuh, merge, pemasangan Owner atau promosi Web. `main` tetap `9a54335`. Owner Poco dan origin standar Web memakai 0.5.8+29. Kandidat Web hanya diuji pada origin terisolasi. Tidak ada perubahan data operasional.

## Gate penutupan terbaru

Batas Global yang disetujui pengguna berlaku pada **p95 hasil UI pertama siap pakai, pencarian lokal hangat**. Target 300–500 ms sebelumnya menjadi sasaran UX. Tolok ukur layanan debug historis tetap menjadi data pembanding. Ambang baru hanya untuk Global. Hasil UI dipisahkan dari layanan, jaringan dan penyelesaian facet.

| Katalog | Poco F6 | Realme C11 / DV8910 |
| ---: | ---: | ---: |
| 100 SKU | 700 ms | 1.000 ms |
| 1.000 SKU | 1.000 ms | 1.500 ms |
| 5.000 SKU | 1.500 ms | 2.000 ms |
| 10.000 SKU | 1.500 ms | 2.000 ms |
| 25.000 SKU | 2.000 ms | 3.000 ms |
| 50.000 SKU | 2.500 ms | 4.000 ms |

Katalog 25.000 dan 50.000 SKU pada ARM32 adalah uji stres. Typo pada ukuran biasa diupayakan sekitar 1 s dan hasil terbatas sekitar 2 s pada 10.000 SKU dapat diterima bila UI responsif dan kualitas hasil terjaga.

| Langkah | Status kandidat | Bukti dan sisa |
| --- | --- | --- |
| A1 · Eligibility | PASS terarah | Quick dan Deep Kasir memakai fakta fisik, batch kedaluwarsa, reservasi dan jumlah layak jual. Fixture memeriksa stok parsial, stok nol, referensi kedaluwarsa, untracked dan reservasi sebelum checkout. |
| A2 · Edit massal | PASS terarah layanan | Pratinjau dan revisi mengikat SKU yang dipilih. Harga ecer/grosir dapat ditetapkan, grosir dapat dikosongkan. Kategori, pemasok utama, rak, kemasan dan garansi dapat diubah satu atribut per persetujuan bersama harga. Pemasok alternatif dan fakta stok dipertahankan. Penerimaan UI lintas perangkat masih diperlukan. |
| A3 · Profil | PASS terarah | Field biaya dan jumlah awal kini diperiksa oleh layanan penciptaan produk. Jumlah nol tetap sah. Preset juga menolak promo baru/aktif dan draft opname lanjutan saat fitur terkait nonaktif. Matriks pada laporan desain. |
| A4 · Deep Search | PASS terarah | Gudang mempertahankan hasil saat facet gagal. Uji menunjukkan pindah Global lalu kembali ke query Scoped dan respons Global lama diabaikan. Kasir menawarkan perluasan batas typo secara eksplisit. |
| A5 · Fixture | PASS probe sebelumnya | Probe sebelum alokasi host membuktikan kepemilikan cleanup. Probe tersimpan sebagai bukti lokal. |
| B · Kinerja | PASS beban normal / FAIL typo Realme dan stres DV8910 | Analisis kandidat +30 memakai bukti terbaru pada bagian awal laporan. [Diagnosis terukur](M58_C4_HIGH_HANDOFF.md). |
| C · Penerimaan perangkat | PASS terarah | Realme lulus ketiga guard native. DV8910 sebagai klien router Realme lulus katalog, Global/Scoped, facet dan kode persis. RTT katalog 655 ms dan Deep 1.236 ms pada skenario tunggal. Kedua APK fixture dan sidik jari (685/1.510) cocok setelah pemulihan. Google Drive nyata lulus pada profil uji Poco. Wi-Fi Direct juga lulus saat kedua HP terputus dari jaringan router dan PC tetap daring. |
| C4 · Origin Web | PASS pemulihan origin | Server standar dinyalakan lewat `dart tools/serve_web.dart 8765`. `/version.json` mengembalikan 0.5.8+29. Build yang sudah ada dan origin dipakai kembali. |
| D · Regresi dan rollout | PASS Windows / BLOCKED rollout | `1d9792a` lulus 1.084 tes, 6 SKIP, exit 0, dan `done.success=true`. Rollout +30 menunggu kinerja dan cakupan penerimaan yang masih terbuka. |

### Bukti kandidat `1cab943`

- **PASS** Host. Uji eligibility, pencarian dan LAN 31 PASS dengan satu benchmark opt-in dilewati; uji layanan/form/katalog dan feedback 9 PASS; rute UI pencarian dan onboarding 7 PASS; tes promo, opname, checkout dan kebijakan penerimaan 34 PASS. `flutter analyze --no-pub` bersih. Bukti: `build/m58-closure/{eligibility,phase-a,search-ui}.jsonl` dan `analyze-final.log`.
- **PASS** Realme C11 ARM32. Lima kasus `m58_store_profile_test.dart` lulus. Validasi sebelum setup menggunakan Drive fixture. APK fixture sebelumnya dipulihkan dan 669 sidik jari cocok. Tiga kasus ber-guard Android pada Windows juga lulus di Realme dengan APK awal pulih dan 681 sidik jari cocok.
- **PASS** Chrome lokal terisolasi. Kueri Kasir, draf setelah reload, dialog edit massal kategori dengan konfirmasi, backup terenkripsi dan restore kelompok melintasi reload. Layout 390×750 lulus uji pencarian/draf. SHA-256 `build/web/main.dart.js` adalah `47d035ec2d34e7c03a897b706e8784d9b87bea749956d534dc44244dd8cc5229`. Bukti `web-cashier.log`, `web-bulk-attribute.log`, `web-restore-retry.log`, `web-narrow.log`.
- **FAIL** Realme C11, Global UI buka ulang cepat 10.000 SKU. p95 2.707 ms. Ukuran 100/1.000/5.000 dan 10.000 SKU idle berhasil terhadap batas revisi. Probe antrean mendukung investigasi penjadwalan sebelum perubahan arsitektur. APK profil ARM32 `build/m58-closure/realme-profile.apk` SHA-256 `49b2cdcb2d3cc631ce19105aa71dc3af658cf30a2b0b6786c87ca778d17ed25c`. [Handoff kinerja](M58_C4_HIGH_HANDOFF.md).
- **PASS** Google Drive nyata pada Poco F6, profil `SkyBee Test` (Android user 10), dengan akun khusus yang disetujui pengguna. Fixture sintetis menolak direktori di luar profil uji. APK terverifikasi dipasang melalui Chrome loopback setelah jalur USB ditolak. Fixture mengunggah backup terenkripsi, menemukan versi baru, lalu mengunduhnya. Kode salah ditolak dan pembatalan pratinjau mempertahankan perubahan sesudah backup. Restore terotorisasi mengembalikan SKU awal, menghilangkan penanda yang ditambahkan sesudah backup, dan lulus `quick_check` serta `foreign_key_check`. Bukti `build/m58-closure/poco-drive-resume.log`, tahap `complete`, hasil `PASS`. APK fixture SHA-256 `8dc22e2bf052faf58e778552f7df63d8f70d584f728038f0ff6cbfb037ea2d8b`. Peluncuran ulang diagnostik pada fixture sekali pakai yang sama berhenti di tahap `configure` dengan `AppError`, sebelum pemilih akun. Marker percobaan ulang disimpan di `poco-drive-duplicate-launch.json`. APK fixture awal dipulihkan setelah profil Owner dibuka. SHA-256 `a29202331d0c342d2726ca3c819f68199150801218b7a0a6d517dae3ec9241a7`, 1.681 sidik jari fixture Owner, dan tiga hash APK terlindungi cocok. Server APK sementara dan reverse ADB ditutup.
- **FAIL lalu PASS** Wi-Fi Direct C3 dengan jaringan infrastruktur tidak terasosiasi pada kedua perangkat. Realme C11 menjadi host dan Poco F6 klien. Upaya pertama berhenti saat pembentukan grup dengan `m55DirectFailed`. Retry sesudah kedua HP stabil terputus lulus. Antarmuka P2P diverifikasi untuk kedua sesi. Global mencatat 1.503 ms sebelum putus dan 1.154 ms setelah reconnect; dua SKU Scoped, dua facet ukuran dan kode persis lulus. Respons penerimaan sengaja terputus setelah commit, lalu satu penjualan lokal terjadi saat link putus. Retry memakai pembacaan status dan tidak menambah POST penerimaan. Stok akhir 6, satu penerimaan, satu penjualan, ledger dan integritas lulus. Router tetap menyala untuk PC. Kedua APK awal dan izin dipulihkan. Audit Poco cocok untuk 1.784 sidik jari. Runner retry exit 1 karena snapshot Realme mencakup database fixture yang dipakai ulang dan kemudian diubah oleh transaksi uji. Verifikasi terpisah menunjukkan hanya database serta kunci TLS dari fixture nonce aktif berubah selama retry. Dari 685 hash pada manifest lama, 684 cocok; satu selisih ialah marker hasil M5.5 yang berubah sebelum retry. Realme hanya memiliki paket integrasi. Catat PASS fungsional dan FAIL pada pemeriksaan snapshot awal retry secara terpisah. Bukti tambahan `build/m58-closure/direct-router-off-host-audit.json`. Bukti lokal `build/m58-closure/direct-router-off{,-retry}.log` dan `direct-router-off-result.json`. APK fixture SHA-256 `c4bff015de8adccf14d7b2f0818c92e4cf5c02061f9aec173cae4d42e9bab50b`.
- **NOT RUN** Final Windows untuk kandidat baru, merge main, APK produksi +30, pemasangan Poco dan promosi Web. Basis 1.076 PASS berlaku untuk `b4c358e`. Soak M5.5 tetap dijeda.

## Ledger bukti lintas platform

| Gate | Platform | SHA atau identitas artefak | Status | Bukti dan tindakan |
| --- | --- | --- | --- | --- | --- |
| C4 Windows · baseline | Windows | c09a5f6 | PASS | 170 file, 1.075 PASS, 6 SKIP. |
| C4 Windows · kandidat | Windows | b4c358e | PASS | 171 file, 1.076 PASS, 6 SKIP, exit 0 dan done.success=true. Analyzer bersih. |
| C4 Windows · putaran kandidat pertama | Windows | f356b4c | FAIL | 1.075 PASS, 1 FAIL di setup jadwal EN, 6 SKIP. Uji ulang sesudah perbaikan tercatat di atas. |
| C1–C3 perangkat | Poco, Realme, DV8910 | Kandidat V60, SHA per putaran pada laporan asal | PASS terarah | Audit migrasi, kelompok, profil, pencarian dan backup. Cakupan per perangkat berbeda. |
| LAN fisik | Poco ↔ Realme | Kandidat V60, laporan C3 | PASS terarah | Router fisik dan Wi-Fi Direct saat kedua HP terputus dari jaringan infrastruktur. |
| DV8910 | DV8947-KIX ARM32 | f356b4c + harness benchmark | PASS terarah / BLOCKED sebagian | SQLCipher mandiri lulus hingga 10.000 SKU. Transport VM lengkap tetap terhambat. Pairing router dengan host Realme lulus pada kandidat baru. |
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
- **BLOCKED** · Cakupan Flutter VM lengkap DV8910 masih terhambat. Pairing router DV8910 dengan Realme lulus. Rollout kandidat tertahan oleh penundaan buka ulang cepat dan cakupan penerimaan yang belum lengkap. Origin standar kembali menyajikan build lama +29 melalui server lokal yang didukung.
- **NOT RUN** · Matriks aktivasi/kewajiban seluruh rute profil, distribusi latensi saat transaksi pada ARM32, instalasi Poco kandidat, promosi Web kandidat, serta merge main. Soak M5.5 tetap dijeda.

**Putusan M5.8** OPEN. **Kesiapan uji toko fisik** Kandidat penutupan belum siap. Pertahankan M5.8 terbuka. Gunakan baseline verifikasi dan artefak +29 yang telah diaudit saat menyelesaikan pemeriksaan profil, pengukuran Global dan ketertinggalan DV8910. Integrasi main serta rollout produksi mengikuti gate penerimaan dan bukti pemulihan baru pada saat pemasangan.

## Jejak 36 keputusan

Kandidat implementasi versi 0.5.8+30, skema 61, memakai runtime `16385db62e3e6e1388256e4aaeaf1d08aede2413`. W menunjuk bukti Windows pada `e49b77d4a93b9cf13e00f62fe0f1d1a2dd2b2fb7`, sesuai sesi pada [laporan regresi](M58_WINDOWS_REGRESSION.md). Sumber pendek lain menunjuk versi uji yang tercatat. Bukti historis yang hanya mencatat identitas artefak memakai versi yang dilaporkan.

| No. | Komponen | Status | Bukti dan tindakan | Platform dan sumber |
| --- | --- | --- | --- | --- |
| 1 | C1 · Skema katalog dan layanan grup | PASS | Checkout fixture memakai ID SKU. Arsip grup mempertahankan SKU dan keterjualan. | W · inventaris; SQLCipher Poco, Realme, DV8910 pada C1 |
| 2 | C1 · Pilihan varian dan editor grup | PASS | Fixture memverifikasi pilihan ber-ID dan duplikat canonical. | W · inventaris |
| 3 | C1 · Editor grup | PASS | Chrome memverifikasi kontrol label plus/minus. | Chrome · artefak C1 +26 |
| 4 | C1/C2 · Form inventaris | PASS | Chrome +27 memeriksa form SKU ringkas Simple. Windows memeriksa matriks kewajiban. | W · profil; Chrome · +27 |
| 5 | C1 · Draft kelompok | PASS | Windows memverifikasi matriks sparse. Chrome membentuk empat opsi dan menyimpan satu SKU yang disetujui. | W · inventaris; Chrome `f356b4c` |
| 6 | C1 · Layanan inventaris | PASS terarah native dan Web | Default dapat ditimpa per SKU. Windows dan Chrome memeriksa pratinjau harga. Windows memeriksa konflik revisi dan rollback. Kode generator membawa pemasok, kategori, rak, harga, kemasan dan garansi. Kategori dan kemasan lulus di Chrome. UI Poco lulus pemasok, rak, kategori, garansi dan kemasan, termasuk pratinjau dan pengosongan garansi. Konflik revisi dan rollback lulus pada layanan. | W · inventaris; Chrome · pratinjau C4; Poco · fixture C4 |
| 7 | C1 · Editor SKU lama | PASS | Fixture memeriksa saran tanpa penulisan serta kait/lepas eksplisit dengan ID lama. | W · inventaris; SQLCipher · fixture C1 |
| 8 | C1 · Daftar Gudang | PASS | Daftar kelompok dan SKU memakai cursor. Filter Gudang diterapkan ke SKU sebelum diringkas per kelompok. Grup diurutkan menurut posisi SKU terbaik untuk sort selain nama. | W · inventaris; Chrome · artefak C1 +26 |
| 9 | C2 · Layanan profil | PASS | Windows memeriksa preset, asal, reset, pratinjau dan penolakan revisi kedaluwarsa. | W · profil |
| 10 | C2 · Profil dan member | PASS terarah | Matriks preset Web dan identitas native terverifikasi. Windows membuktikan kas dan retur tetap dapat diakses setelah penurunan, sesi kas lama dapat ditutup, audit baru ditolak, dan retur transaksi lama dapat diposting. Bukti kewajiban, promo dan opname tetap berlaku. | W · profil/retur; Chrome `19707bb`; DV8910 · layanan fixture C4 |
| 11 | C2 · Kebijakan stok | PASS rekonsiliasi terarah | Windows memeriksa mode sebagian, rekonsiliasi per SKU, penerapan target dan perlindungan fakta stok; Web memeriksa pratinjau konflik. | W · profil/stock tracking; Chrome `19707bb` |
| 12 | C1/C2 · Kebijakan katalog | PASS terarah | Chrome C1 memeriksa tiga kontrol. Pratinjau C2 menampilkan perubahan profil serta dampak SKU dan kelompok. | W · inventaris/profil; Chrome · C1 dan C2 |
| 13 | C2 · Onboarding dan pengelolaan | PASS terarah | Chrome memeriksa dua halaman, simulasi, akses no-PIN, pembatalan serta dua penerapan preset. Android memeriksa sesi tanpa PIN dan konversi PIN. Pemulihan serta panduan kontekstual memiliki uji terpisah. | W · profil/onboarding; Chrome `19707bb`; Realme · fixture C4 |
| 14 | C2 · Pengaturan toko | PASS terarah | Chrome memeriksa jalur Pengelolaan. Hierarki menempatkan identitas, penjualan, katalog, perangkat, Tentang SkyBee dan zona bahaya. | Chrome `19707bb` |
| 15 | C2 · Inventaris/member/checkout | PASS terarah | Kasus Windows dan Android memeriksa pilihan eksplisit member legacy pada transaksi kredit dan validasi fakta arsip. | W · profil/member; Realme · fixture C4 |
| 16 | C2 · Migrasi konfigurasi | PASS terarah | Schema 61 memulihkan profil V57 berstatus migrasi. Poco SQLCipher lulus tiga versi arsip. Edge lulus migrasi workspace dan pemeriksaan data setelah restore. Sumber dan cakupan dirinci pada handoff. | W · profil; Poco dan Edge · V61 `200857f` |
| 17 | C3 · Pencarian dan navigasi | PASS | Windows memeriksa ketiga mode pada DTO pencarian. Pratinjau UI tersedia di kandidat Web. | W · Deep Search; Chrome `31a1212` |
| 18 | C3 · Saran Kasir | PASS widget | Quick menampilkan Layers pada grup dengan alternatif. Barang mandiri tidak memiliki aksi tersebut. Ketuk Layers membuka Scoped tanpa menambah isi draf. | W · widget Kasir |
| 19 | C3 · State scope | PASS | Windows membuktikan 400 g sebagai syarat Global dan 800 g sebagai alternatif Scoped. Kueri awal mengurutkan Scoped. Tombol Pencarian awal dan keluar scope menerapkan perluasan eksplisit. | W · Deep Search |
| 20 | C3 · State filter | PASS terarah | Widget Kasir memulihkan kueri dan fokus melalui Back serta mempertahankan draf. Uji Gudang mengembalikan kueri Scoped dan mengabaikan hasil Global yang usang. Cakupan fokus ini terverifikasi pada widget. | W · widget Kasir dan Gudang |
| 21 | C3 · Editor filter | PASS terarah | Facet kelompok/varian/ukuran dan editor filter lanjutan tersedia di kandidat. | W · Deep Search; Chrome · pratinjau C4 |
| 22 | C3 · Agregasi | PASS | Windows membuktikan count untuk SKU setelah halaman hasil pertama. Loopback host mengembalikan 27 opsi dalam dua halaman tanpa duplikasi dan menolak cursor scope lain. | W · Deep Search/LAN |
| 23 | C3 · Query facet | PASS | Windows memeriksa OR varian, AND ukuran, dan pilihan self-excluding. | W · Deep Search |
| 24 | C3 · Eligibility SKU | PASS Windows dan Poco native | Overlap batch dan reservasi lulus lewat Quick, Global, Gudang lokal dan checkout. Poco fixture V61 memeriksa label Global Kasir, detail Gudang, jumlah yang ditolak dan HPP checkout. Label ID/EN lulus pada widget Windows. | W · label dan profil; Poco `200857f` |
| 25 | C3 · Keranjang resmi | PASS | Chrome menambah dari Deep Search ke draf yang sama lalu mencatat satu penjualan. Realme dan Windows memeriksa scan berulang dan suffix ganda. | W · Kasir; Chrome · pratinjau C4; Realme `f356b4c` |
| 26 | C3 · Agregasi katalog | PASS | Facet berasal dari SKU yang cocok di scope aktif. Fixture menguji massa dan volume terpisah. | W · Deep Search |
| 27 | C3 · Alias | PASS | Windows memeriksa alias grup, konflik, barcode tetap persis, dan cursor terinvalidasi. Pembelajaran otomatis diblokir bila ada anggota alternatif aktif. | W · Deep Search; Realme `51715af` untuk pengecualian alias |
| 28 | C3 · Penjadwalan pencarian | PASS | Realme `ca49510` lulus 30 sampel per kondisi. DV8910 `16385db` lulus 12 overlap, tiap operasi selesai dalam satu detik. Penggantian khusus `kopi` → `indomie goreng` lulus p95 9.786 ms terhadap batas 10.000 ms yang disetujui. | Realme `ca49510`; DV8910 `16385db` |
| 29 | C3 · Input router | PASS sintetis dan optik Poco | Kasir memakai fallback aksi eksplisit saat HID/IME ambigu. Windows dan Realme memeriksa dua scan kode identik dan suffix ganda. Kamera dan fallback manual Kasir diuji sintetis pada 320 px ID/EN. Cashcow Poco F6 menambah dua unit dengan barcode berulang dan satu unit dengan QR produk. | W · input Kasir; Realme `f356b4c`; Poco · uji fisik C4 |
| 30 | C3 · Kasir/Gudang/LAN | PASS loopback, router dan Wi-Fi Direct | Loopback TLS memeriksa negosiasi deep, kode persis, DTO publik, facet/cursor dan revoke. Router Poco F6–Realme C11 lulus Global/Scoped dan facet. Wi-Fi Direct lulus saat kedua HP terputus dari jaringan infrastruktur, termasuk putus sesi, respons hilang, penjualan lokal, reconnect dan retry tanpa duplikasi. | W · LAN; Realme/Poco `1cab943`; Realme/DV8910 · uji router C4 |
| 31 | C1 · Migrasi SQLite | PASS terarah | Poco SQLCipher V60→V61 mempertahankan 131 tabel asal. Windows membuktikan rollback V61 dan retry. Bukti perangkat lama V57→V60 tetap terpisah. | W · rollback V61; Poco `200857f` |
| 32 | C1–C4 · Backup, Web, LAN | PASS fixture / PASS pemulihan Owner dilaporkan | Poco SQLCipher lulus V57/V60/V61→V61 dan Edge lulus backup/pemulihan terenkripsi. Pengguna melaporkan arsip baru Owner berhasil dipulihkan pada +29. File eksternal dan hash diverifikasi. Bukti Drive dan LAN sebelumnya tetap berlaku. | Poco dan Edge · V61 `200857f`; Poco Owner +29 · laporan pengguna |
| 33 | C1–C4 · Urutan checkpoint | PASS | C1–C3 diverifikasi sebelum penutupan C4. Regresi akhir, cadangan, artefak dan rollout lulus. | W, Poco, Realme, DV8910, Chrome dan Edge sesuai baris terkait |
| 34 | C1–C4 · Pengujian | PASS terarah | Realme ca49510, Poco SQLCipher V61 dan Edge terisolasi lulus untuk cakupan yang dicatat. DV8910 memiliki pengukuran SQLCipher dan rute produksi per sumber. | W; Poco/Edge `200857f`; Realme `ca49510`; DV8910 `16385db` |
| 35 | C1–C4 · Suite Windows | PASS | `e49b77d` menghasilkan 1.092 PASS, 0 FAIL, 6 SKIP, exit 0 dan `done.success=true`. Nol timeout, nol kasus tertinggal. Pencegah tidur dilepas. | W · suite penuh `e49b77d` |
| 36 | C4 · Rollout | PASS | +30 terpasang in-place pada Poco Owner. Skema 61, 131 tabel asal, integritas dan startup lulus. Web +30 aktif pada origin standar. Main di-fast-forward dan diverifikasi di GitHub. | Poco Owner dan Web standar `e49b77d` |

[Laporan C1](M581_VARIANTS.md) · [C2](M582_ADAPTIVE_PROFILE.md) · [C3](M583_DEEP_SEARCH.md) · [C4 dan artefak](M58_INTEGRATED_ACCEPTANCE.md) · [Windows](M58_WINDOWS_REGRESSION.md).
