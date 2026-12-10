# Gate akhir Realme C11 dan persiapan rilis M5.8

## Status dan sumber

**M5.8 OPEN. Realme C11 BLOCKED — DEVICE TEMPORARILY UNAVAILABLE.** Stres facet DV8910 dan cakupan UI tertentu masih terbuka. Branch `codex/m58-c3`, kandidat sumber `19707bb6d8cd8287451b4f016f47af5a22ae5376`, versi 0.5.8+30, skema 60. Pencarian, transaksi dan skema memakai perilaku `31a1212`. Sumber +30 menyelaraskan nomor build dan konstanta pada manifest backup serta layar Tentang. Cabang `70cb6d4` menambahkan koreksi fixture Windows dengan sumber runtime yang sama. [Status tiap keputusan 1–36](M58_FINAL_ACCEPTANCE.md#jejak-36-keputusan) · [Audit implementasi dan bukti](M58_CONTINUATION_AUDIT.md).

Toleransi pengguna khusus operasi yang benar-benar bertumpang tindih dengan typo Global berat pada katalog besar: barcode hingga keranjang dan Quick masing-masing p95 ≤850 ms di Poco serta ≤1.100 ms di ARM32. Batas beban Global biasa untuk kedua operasi tetap 800/1.000 ms. Checkout dan penerimaan 1.000/1.200 ms, Scoped 800/1.000 ms, umpan balik 200 ms. Matriks Global UI dan target idle tetap. [Ledger penerimaan](M58_FINAL_ACCEPTANCE.md).

## Kandidat dan pengamanan

Artefak lokal `build/m58-prepare-final/corrected/skybee-0.5.8+30.apk`, SHA-256 `3a990724af74d268596f5d72b1662294f6a5af6a75ac0eeb29e5e6e8ce0a5d58`. Paket `com.example.kasir_app.skybee`; APK uji mandiri bertanda tangan pengembangan sesuai kontrak, dibangun dalam mode debug sebagaimana disyaratkan Gradle. Sertifikat kompatibel dengan APK Owner yang terpasang. `tools/verify_m5_apk.py` memeriksa paket, versi, library tiga ABI, alignment ELF dan ZIP 16 KiB. Bukti `skybee-verification.json` dan `signing-match.json` pada folder yang sama. APK kandidat disimpan lokal. APK Owner +29 dan data browser standar dipertahankan.

```powershell
flutter build apk --debug --no-pub --target lib/main_skybee_demo.dart --dart-define=KASIR_SKYBEE_DEMO=true
python tools/verify_m5_apk.py --apk build/m58-prepare-final/corrected/skybee-0.5.8+30.apk --kind skybee --expected-version-name 0.5.8 --expected-version-code 30 --output build/m58-prepare-final/corrected/skybee-verification.json
```

## Artefak Web dan pemeriksaan independen

Web +30 berhasil dibangun dengan `flutter build web --release --no-pub --no-web-resources-cdn --no-wasm-dry-run --output <path-absolut-build/m58-prepare-final/corrected/web-preview>`. SHA-256 `main.dart.js` adalah `f15c93cda6db3a2f9976f7af8edd2185f291dae7df0e2a8ea02428b8a0db058b` pada build yang menyelaraskan metadata. `version.json` membedakan build 30 dengan SHA-256 `b2b8ed6ffc0bd703096252843a90c202b34c92101d22d46b4fea97a04f1b4036`. Manifest 47 berkas `build/m58-prepare-final/corrected/web-preview-files.json` memiliki SHA-256 `5c584c98008b57f811ca98e03f7f832a62079588c71d785fd419c55d5dc7098a`. Peringatan aset CupertinoIcons tetap tercatat. Chrome membuktikan keempat preset, pembatalan dan reset, termasuk 24 nilai sakelar dan kolom wajib pada layar profil; penerimaan setiap rute bisnis dinilai terpisah. Edge 390 px lulus pencarian dan persistensi draf setelah upgrade pada origin uji. Chrome juga lulus persistensi kemasan SKU, restore terenkripsi dan setup EN 390 px dengan locale bertahan setelah reload. Log `build/m58-prepare-final/web-*.log`. Origin standar +29 tidak diganti.

## Gate independen yang masih terbuka

Pada DV8910 dengan 50.000 SKU, semua lima pengukuran facet aktif menahan scan, checkout dan penerimaan selama 2,56–2,73 detik. Pada 25.000 SKU tidak terlihat penundaan operasi dua detik. Hasil awal Global 50.000 tetap memenuhi batas UI, dengan RSS puncak 260 MiB, input lengkap dan fakta transaksi cocok. Kondisi ini memblokir penerimaan stres secara terpisah dari Realme. Batas typo hanya berlaku pada Global typo berat dan tidak mengubah hasil ini.

Cakupan yang masih terbuka mencakup penerimaan latihan seluruh kombinasi rute fitur saat penurunan preset, serta pemeriksaan kondisi stok tumpang tindih melalui semua rute native Kasir/Gudang. Matriks Web sudah mengonfirmasi status dan kewajiban sakelar, UI Poco sudah mengonfirmasi jalur bulk, label Global Kasir serta aksi tambah. [Bukti UI dan cakupan](M58_CONTINUATION_AUDIT.md).

Titik investigasi untuk stres ialah durasi agregasi facet yang memegang antrean pada `DeepCashierSearch.deepFacet` → `DeepCatalogQuery.facet`. Probe membuktikan transaksi responsif dalam kondisi biasa dan terblokir saat SQL facet stres aktif. Gunakan pengukuran p95/maksimum per operasi dan fakta transaksi di `build/m58-prepare-final/catalogue-dv-retry.log`. Pisahkan waktu agregasi, waktu antre dan progres UI. Pertahankan shortlist, count facet, validasi snapshot/izin, transaksi atomik, reservasi, dan kandidat hasil. Jangan terapkan perubahan arsitektur tanpa data yang menerangkan dampak itu.

## Regresi Windows dan resumption

Suite penuh kedua menghasilkan 1.083 PASS, 1 timeout akses Gudang, 6 SKIP, dan exit 1. Koreksi fixture `70cb6d4` lulus 11 uji terarah. Putaran tertahan/running dicatat pada `build/m58-prepare-final/full.{jsonl,stderr.log,started.json,finish.json}`. Gunakan `python build/m58-prepare-final/summarize-tests.py full` setelah `full.finish.json` dan `power.json` tersedia. Jangan mulai putaran tambahan jika proses yang sama masih aktif. Bukti awal dan putaran timeout disimpan pada folder `initial-full` dan `corrected-full-with-timeout`. [Laporan Windows](M58_WINDOWS_REGRESSION.md).
## Saat Realme tersedia lagi

1. Tunggu konfirmasi eksplisit pengguna. Cocokkan serial yang dikonfirmasi, model RMX3231, ARM32 dan user target. Verifikasi baseline paket fixture, sertifikat dan sidik jari paket terlindung yang tersedia. Pertahankan pengaman Android. Riwayat `INSTALL_FAILED_VERIFICATION_FAILURE` mencakup APK kandidat indeks universal dan ARM32-only. Bukti `build/m58-closure/scheduling/continuation/native-indexed{,-arm}-realme.log`. Kedua hash APK asli cocok setelah penolakan.
2. Uji sumber terakhir yang terverifikasi. Untuk kampanye besar 30 sampel gunakan `native_matcher.dart.txt` dan `build_native_hybrid.ps1` pada folder `build/m58-closure/scheduling/continuation/`. Gunakan runner terjaga `python -u build/m58-closure/scheduling/closure-run.py realme broad-hybrid` hanya dengan APK yang diverifikasi dari sumber terakhir dan nonce baru. Ganti target build ke serial Realme yang dikonfirmasi jika diperlukan. Ukur `kopi`, `koppi` dan kontrol ukuran, serta operasi, feedback, tail dan fakta transaksi. Tutup verifikasi asal sebagai PASS hanya setelah fixture serta sidik jari awal tervalidasi.
3. Untuk facet aktif, scan berulang dan katalog kecil/stres, gunakan fixture yang tercatat pada ledger. Uji UI native yang tersisa dari matriks audit menggunakan rute produksi dan fixture terisolasi. Jika installer tetap menolak, simpan bukti, konfirmasi hash APK asli, lalu pertahankan gate BLOCKED.
4. Setelah seluruh gate lulus, integrasikan kandidat ke main dan cocokkan tree sumber dengan SHA yang diuji. Gunakan artefak yang identitas dan SHA-nya cocok. Pastikan arsip operasional baru dapat divalidasi dan dipulihkan. Baru jalankan `adb -s 7f0edea0 install -r --user 0 --no-incremental <APK-terverifikasi>` setelah memastikan Owner aktif, versi monotonic, paket, UID dan signer. Verifikasi startup, migrasi dan fakta persisten, tanpa membuat transaksi uji.
5. Simpan salinan artefak Web +29. Tempatkan build Web diterima pada direktori `build/web` checkout standar, dengan database browser tetap di origin yang sama. Jalankan `dart tools/serve_web.dart 8765` dari checkout standar dan periksa versi serta persistensi. Catat hasil, push sumber dan dokumentasi, lalu tutup milestone setelah penerimaan. Soak M5.5 tetap dijeda.
