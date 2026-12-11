# Gate akhir Realme C11 dan persiapan rilis M5.8

## Gate Realme diterima untuk rilis · 12 Desember 2026

Bukti Realme C11 `ca49510` tetap berlaku untuk rute satu kata 10.000 SKU pada rilis 0.5.8+30. P95 `koppi` 1.868 ms, 30 sampel per kondisi. Pengecualian alias `mi goreng unggulan` tetap 2.050 ms sesuai persetujuan. Rilis akhir memakai koreksi khusus dua kata pada katalog ARM32 besar, dengan regresi Windows lulus pada `e49b77d` dan rollout pada Poco Owner serta Web lokal selesai. [Penerimaan lintas platform](M58_FINAL_ACCEPTANCE.md).

## Rekonsiliasi gate perangkat · 11 Desember 2026

Gate Realme C11 tetap **PASS** pada `ca49510`. Jalur satu kata dengan 10.000 SKU memakai hasil uji yang sudah diterima. Gate DV8910 telah lulus pada `16385db` dengan toleransi khusus penggantian stres 50.000 SKU yang disetujui. Status build final dan kesiapan rollout tercatat di [ledger penerimaan](M58_FINAL_ACCEPTANCE.md).

## Gate produksi Realme lulus · 11 Desember 2026

Sumber ca49510, ARM32 SQLCipher, 10.000 SKU, koppi. P95 hasil Global 1.868 ms dengan batas 2.000 ms. Umpan balik p95 172 ms. P95 scan pertama/ulang, checkout, penerimaan, Quick dan Scoped saat SQL aktif 659/646/722/649/599/571 ms. Setiap kondisi memakai 30 sampel, dengan 180 overlap SQL terkonfirmasi. Lease pencarian maksimum 543 ms. Ketepatan SKU, kuantitas, transaksi, stok, nilai persediaan, FK dan quick_check lulus. Runner exit 0 dan APK awal serta 18 sidik jari cocok. [Handoff dan bukti](M58_C4_HIGH_HANDOFF.md).

Penerimaan lanjutan mempertahankan bukti ca49510. Koreksi DV8910 menargetkan pencarian tanpa filter dua kata pada katalog ARM32 besar. Putaran Realme memakai satu kata pada 10.000 SKU, sehingga strategi, ambang dan angka penerimaannya tetap berlaku. [Verifikasi lanjutan](M58_C4_HIGH_HANDOFF.md).

## Pemisahan ranking kandidat produksi · 11 Desember 2026

Pada 10.000 SKU, empat pasangan A/B SQLCipher mempertahankan 240 ID dan rank. Total rencana ranking turun dari 1.716–1.796 ms ke 1.382–1.414 ms. Lease terpanjang turun dari 657–673 ms ke 485–495 ms. A/B tidak mengukur UI produksi kandidat. Kandidat memisahkan tier kuat dari penilaian weak untuk shortlist global dan memverifikasi keduanya pada Windows. Penerimaan UI nyata dan operasi bersamaan pada kandidat ini **BLOCKED** sampai Realme kembali tersedia. APK fixture lama dan 16 sidik jari cocok setelah probe terakhir. [Handoff dan langkah uji berikutnya](M58_C4_HIGH_HANDOFF.md).

## Kandidat keyset produksi · 11 Desember 2026

**FAIL putaran integrasi awal**, 30 sampel per kondisi pada Realme C11, Global typo koppi pada 10.000 SKU. P95 scan/checkout/penerimaan/Quick/Scoped = 1.333/895/813/771/734 ms. P95 rute hingga hasil pertama 2.217 ms terhadap batas 2.000 ms. P95 umpan balik 169 ms. Lease pencarian maksimum 722 ms. P95 antre lease operasi scan tertinggi 659 ms, tetapi scan diikuti penulisan keranjang yang dapat mengantre di belakang tahap lain. APK fixture awal dan enam hash cocok. Bukti build/m58-keyset-integrated/realme-keyset-run.log. Revisi FIFO lulus lima operasi yang sama serta scan berulang dengan 30 sampel per kondisi. P95 748/900/797/756/723 ms, scan berulang 734 ms. P95 antre scan 650 ms, lease pencarian maksimum 711 ms. **FAIL UI** dengan p95 2.267 ms dan maksimum 2.586 ms. P95 umpan balik 169 ms. Runner exit 0, APK awal dan delapan sidik jari cocok. Bukti build/m58-keyset-integrated/realme-fair-keyset-run.log.

## Verifikasi ulang Realme · fokus kontensi ARM32

Realme RMX3231 kembali terhubung pada user Android 0. Tiga fixture SQLCipher mode profil diterima melalui verifikasi normal, seluruhnya memakai paket integrasi dan pemasangan ADB in-place. Hash awal kembali pada tiap putaran. Cadangan awal menunjukkan 0 berkas berulang setelah insiden lama; putaran berikut cocok untuk 2 dan 4 sidik jari. Bukti dan cadangan lokal di `build/m58-arm32-focused/`. Temuan awal tidak mengubah status insiden lama.

Proyeksi satu kali menurunkan maksimum satu statement halaman typo menjadi 666 ms pada probe 10.000 SKU. Total statement sekitar 1.827 ms sebelum guard snapshot, pemetaan dan UI. Penerimaan operasional Realme masih **FAIL** berdasarkan lima hasil produksi pada putaran sebelumnya. Uji 30 sampel sesudah koreksi produksi **NOT RUN**. Alias `mi goreng unggulan` tetap lulus ambang khusus p95 2.050 ms. [Diagnosis dan langkah lanjut](M58_C4_HIGH_HANDOFF.md).

## Insiden fixture debug · 11 Desember 2026

Upaya uji fokus profil memakai `tools/test_android.ps1` pada fixture yang masih terpasang. Flutter mengirim `--no-uninstall` untuk teardown. Android menolak APK debug dengan `INSTALL_FAILED_VERIFICATION_FAILURE`, lalu Flutter menjalankan fallback `Uninstalling old version...`. Upaya kedua juga ditolak, sehingga tes berhenti sebelum badan kasus. Perilaku ini dikonfirmasi di `android_device.dart` pada SDK Flutter lokal.

APK integrasi awal dipasang kembali melalui ADB dengan verifikasi normal. SHA-256 `a29202331d0c342d2726ca3c819f68199150801218b7a0a6d517dae3ec9241a7` sama. Dari 724 hash awal, 0 cocok sesudah pemasangan kembali. Berkas fixture lama tidak berhasil dipulihkan. Paket SkyBee reguler dan `.skybee` absen pada Realme. Bukti `build/m58-final-closure/realme-downgrade.log`, `realme-fixture-recovery.json`, serta `retained-fixture-guard.log`. Pengaman runner baru diuji di perangkat dan berhenti sebelum build atau install ketika fixture terpasang. Untuk fixture yang dipertahankan, pakai `-PrepareOnly` dan pemasangan ADB in-place tanpa fallback uninstall.

Upaya profil melalui jalur aman membangun APK ARM32 yang terverifikasi, tetapi Android mengembalikan `INSTALL_FAILED_VERIFICATION_FAILURE` lagi. Runner berhenti pada pemasangan dan hash APK awal tetap cocok. Penurunan preset dan eligibility overlap di Realme **BLOCKED** pada putaran ini. Bukti `realme-functional{,-build}.log` dan `realme-in-place-rejection-integrity.log` di direktori yang sama. APK profil SHA-256 `0a2b65ee62cd82052a434792b68abd761cdd381868cd08a66b3c0067a622e55c` lulus kedua kasus pada DV8910, dengan pemulihan 1.545 sidik jari dan exit 0. Untuk mengulang probe yang sama, jalankan `python build/m58-final-closure/create-eligibility.py`, `& build/m58-final-closure/build-eligibility.ps1`, lalu `python -u build/m58-final-closure/run-in-place.py dv realme-functional-final`. Gunakan runner hanya dengan perangkat yang dikonfirmasi dan data fixture terisolasi.

## Status dan sumber

**M5.8 OPEN.** Realme C11 kembali tersedia setelah konfirmasi pengguna. Hash APK fixture ARM32 +30 yang terpasang cocok dengan artefak lokal. Putaran gabungan mencapai batas runner. APK fixture awal pulih dan 705 sidik jari cocok. Operasi berbeban typo 10.000 SKU melampaui ambang. Alias `mi goreng unggulan` pada Realme 10.000 SKU diterima dengan ambang khusus p95 2.050 ms. Putaran kontrol ukuran dan verifikasi UI edit massal lulus. Hasil lengkap per skenario tercatat pada ledger. Stres facet DV8910 dan cakupan UI tertentu masih terbuka. Branch `codex/m58-c3`, kandidat sumber `19707bb6d8cd8287451b4f016f47af5a22ae5376`, versi 0.5.8+30, skema 60. Pencarian, transaksi dan skema memakai perilaku `31a1212`. Sumber +30 menyelaraskan nomor build dan konstanta pada manifest backup serta layar Tentang. Cabang `70cb6d4` menambahkan koreksi fixture Windows dengan sumber runtime yang sama. [Status tiap keputusan 1–36](M58_FINAL_ACCEPTANCE.md#jejak-36-keputusan) · [Audit implementasi dan bukti](M58_CONTINUATION_AUDIT.md).

Toleransi pengguna khusus operasi yang benar-benar bertumpang tindih dengan typo Global berat pada katalog besar: barcode hingga keranjang dan Quick masing-masing p95 ≤850 ms di Poco serta ≤1.100 ms di ARM32. Batas beban Global biasa untuk kedua operasi tetap 800/1.000 ms. Checkout dan penerimaan 1.000/1.200 ms, Scoped 800/1.000 ms, umpan balik 200 ms. Matriks Global UI dan target idle tetap. [Ledger penerimaan](M58_FINAL_ACCEPTANCE.md).

## Kandidat dan pengamanan

Koreksi tata letak dropdown edit massal terverifikasi pada `51715afed45273ed193cb03f36a0d3fe0bcfa7a9`. Artefak APK mandiri dan Web di bawah dibangun sebelum koreksi visual itu. Pakai untuk referensi verifikasi, lalu bangun artefak dari sumber yang diterima ketika seluruh gate siap.

Artefak lokal `build/m58-prepare-final/corrected/skybee-0.5.8+30.apk`, SHA-256 `3a990724af74d268596f5d72b1662294f6a5af6a75ac0eeb29e5e6e8ce0a5d58`. Paket `com.example.kasir_app.skybee`; APK uji mandiri bertanda tangan pengembangan sesuai kontrak, dibangun dalam mode debug sebagaimana disyaratkan Gradle. Sertifikat kompatibel dengan APK Owner yang terpasang. `tools/verify_m5_apk.py` memeriksa paket, versi, library tiga ABI, alignment ELF dan ZIP 16 KiB. Bukti `skybee-verification.json` dan `signing-match.json` pada folder yang sama. APK kandidat disimpan lokal. APK Owner +29 dan data browser standar dipertahankan.

```powershell
flutter build apk --debug --no-pub --target lib/main_skybee_demo.dart --dart-define=KASIR_SKYBEE_DEMO=true
python tools/verify_m5_apk.py --apk build/m58-prepare-final/corrected/skybee-0.5.8+30.apk --kind skybee --expected-version-name 0.5.8 --expected-version-code 30 --output build/m58-prepare-final/corrected/skybee-verification.json
```

## Artefak Web dan pemeriksaan independen

Web +30 berhasil dibangun dengan `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --output <path-absolut-build/m58-prepare-final/corrected/web-preview>`. SHA-256 `main.dart.js` adalah `f15c93cda6db3a2f9976f7af8edd2185f291dae7df0e2a8ea02428b8a0db058b` pada build yang menyelaraskan metadata. `version.json` membedakan build 30 dengan SHA-256 `b2b8ed6ffc0bd703096252843a90c202b34c92101d22d46b4fea97a04f1b4036`. Manifest 47 berkas `build/m58-prepare-final/corrected/web-preview-files.json` memiliki SHA-256 `5c584c98008b57f811ca98e03f7f832a62079588c71d785fd419c55d5dc7098a`. Peringatan aset CupertinoIcons tetap tercatat. Chrome membuktikan keempat preset, pembatalan dan reset, termasuk 24 nilai sakelar dan kolom wajib pada layar profil; penerimaan setiap rute bisnis dinilai terpisah. Edge 390 px lulus pencarian dan persistensi draf setelah upgrade pada origin uji. Chrome juga lulus persistensi kemasan SKU, restore terenkripsi dan setup EN 390 px dengan locale bertahan setelah reload. Log `build/m58-prepare-final/web-*.log`. Origin standar +29 tidak diganti.

## Gate independen yang masih terbuka

Pada Realme dengan 10.000 SKU, operasi Global typo aktif melampaui lima ambang operasi. Pada DV8910 dengan 50.000 SKU, semua lima pengukuran facet aktif menahan scan, checkout dan penerimaan selama 2,56–2,73 detik. Pada 25.000 SKU tidak terlihat penundaan operasi dua detik. Hasil awal Global 50.000 tetap memenuhi batas UI, dengan RSS puncak 260 MiB, input lengkap dan fakta transaksi cocok. Kondisi ini memblokir penerimaan stres secara terpisah dari Realme. Batas typo hanya berlaku pada Global typo berat dan tidak mengubah hasil ini.

Cakupan yang masih terbuka mencakup penerimaan latihan seluruh kombinasi rute fitur saat penurunan preset, serta pemeriksaan kondisi stok tumpang tindih melalui semua rute native Kasir/Gudang. Matriks Web sudah mengonfirmasi status dan kewajiban sakelar, UI Poco sudah mengonfirmasi jalur bulk, label Global Kasir serta aksi tambah. [Bukti UI dan cakupan](M58_CONTINUATION_AUDIT.md).

Titik investigasi untuk stres ialah biaya menentukan SKU yang cocok saat facet memegang antrean pada `DeepCashierSearch.deepFacet` → `DeepCatalogQuery.facet`. Probe membuktikan transaksi responsif dalam kondisi biasa dan terblokir saat SQL facet stres aktif. Gunakan pengukuran p95/maksimum per operasi dan fakta transaksi di `build/m58-prepare-final/catalogue-dv-retry.log`. Pisahkan waktu agregasi, waktu antre dan progres UI. Pertahankan shortlist, count facet, validasi snapshot/izin, transaksi atomik, reservasi, dan kandidat hasil. Jangan terapkan perubahan arsitektur tanpa data yang menerangkan dampak itu.

## Regresi Windows dan resumption

Suite akhir `flutter test --no-pub --machine --concurrency=3` pada `1d9792aaf07324bffd94ff119693e98056f71577` menghasilkan 1.084 PASS, 0 FAIL dan 6 SKIP. Exit 0, `done.success=true`, tanpa timeout atau kasus belum selesai. Pengaman daya dilepas. Gunakan kembali bukti ini jika pohon sumber aplikasi dan tes tidak berubah. Bukti `build/m58-prepare-final/full.summary.json` dan laporan [Regresi Windows](M58_WINDOWS_REGRESSION.md).

## Kampanye setelah Realme kembali tersedia

Sumber `1d9792a`, user Android 0 pada RMX3231. Build `& build/m58-prepare-final/build-realme-final.ps1` memakai `tools/test_android.ps1` dengan `-TargetPlatform android-arm -BuildMode profile -PrepareOnly`. Runner `python -u build/m58-closure/scheduling/closure-run.py realme realme-final-30` memeriksa paket integrasi, tanda tangan, APK awal dan sidik jari fixture. Bukti `build/m58-prepare-final/native-realme-final{,-build}.log`. Probe katalog tersimpan di `realme-final-fixture.dart.txt` pada direktori yang sama. Runner gabungan mencapai batas 1.000 detik, exit 1. Putaran menerbitkan bukti sampai `koppi` 10.000 SKU sebelum pemulihan. Salinan `native-realme-final.partial.json` tersedia lokal. SHA-256 fixture profil `7230fb66212d8a246607906170dcaa6f6daf056a8318ab7538501d091756702e`. Pemulihan cocok dengan hash APK awal `a29202331d0c342d2726ca3c819f68199150801218b7a0a6d517dae3ec9241a7`. Verifikasi UI memakai `run-realme-ui.ps1` dengan sumber `realme-final-ui.dart.txt` yang sementara disalin ke `integration_test/m58_realme_final_ui_test.dart`. Sesudah pemulihan terverifikasi, putaran kontrol ukuran dan alias berjalan melalui `& build/m58-prepare-final/build-realme-final-tail.ps1 -Indices '2:3'` lalu `python -u build/m58-closure/scheduling/closure-run.py realme realme-final-tail`. Putaran terpisah pada `51715af` lulus fungsi, exit 0, dan memulihkan 722 sidik jari. SHA-256 APK profil kontrol `2ace024d3b3295e2a7a655f80f6399adf500973df12d1cb218c1984eb0f6907e`. Bukti di `native-realme-final-tail.log`. Alias lulus ambang khusus 2.050 ms dengan p95 2.023 ms, maksimum 2.172 ms dan umpan balik p95 175 ms. Ambang asal 2.000 ms tercatat sebagai riwayat. Batas ini hanya berlaku pada `mi goreng unggulan` di Realme dengan 10.000 SKU.

## Prosedur pengujian dan rollout

1. Pada pengujian berikutnya, cocokkan perangkat yang dikonfirmasi, model RMX3231, ARM32 dan user target. Periksa paket, penanda tangan, hash APK awal dan sidik jari fixture. Riwayat penolakan versi sebelumnya tersimpan di `build/m58-closure/scheduling/continuation/native-indexed{,-arm}-realme.log`. Verifikasi Android tetap mengikuti alur normal.
2. Pertahankan sumber serta bukti yang sudah lulus. Sesudah koreksi yang terukur, rerun 30 sampel kinerja Global `koppi` Realme dan stres facet DV8910 dengan latch awal SQL, p95, latensi ekor dan pemeriksaan integritas. Jalankan kontrol `kopi` dan ukuran bila jalur terkait berubah. Periksa otorisasi, snapshot, pembaruan query, serta kesetaraan hasil dan hitungan facet sebelum memakai perubahan produksi.
3. Tutup cakupan UI native yang masih tercatat pada audit. Jika instalasi ditolak, pertahankan hash APK awal dan laporkan kegagalan verifikasi sesuai bukti. Hasil verifikasi sebelumnya tetap terikat pada SHA dan artefaknya.
4. Setelah seluruh gate lulus, integrasikan kandidat ke main dan cocokkan tree sumber dengan SHA yang diuji. Gunakan artefak yang identitas dan SHA-nya cocok. Pastikan arsip operasional baru dapat divalidasi dan dipulihkan. Baru jalankan `adb -s 7f0edea0 install -r --user 0 --no-incremental <APK-terverifikasi>` setelah memastikan Owner aktif, versi monotonic, paket, UID dan signer. Verifikasi startup, migrasi dan fakta persisten, tanpa membuat transaksi uji.
5. Simpan salinan artefak Web +29. Tempatkan build Web diterima pada direktori `build/web` checkout standar, dengan database browser tetap di origin yang sama. Jalankan `dart tools/serve_web.dart 8765` dari checkout standar dan periksa versi serta persistensi. Catat hasil, push sumber dan dokumentasi, lalu tutup milestone setelah penerimaan. Soak M5.5 tetap dijeda.
