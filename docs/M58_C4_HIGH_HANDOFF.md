# Eskalasi kinerja Global Deep Search M5.8

## Integrasi keyset ARM32 · 11 Desember 2026

Baseline dd37c2def14b6db633460c75cac54af495456ecd di codex/m58-c3. Kandidat lokal 0.5.8+30 memakai skema 61. Migrasi aditif menambah epoch keanggotaan agar perubahan kode, nama, harga, kategori, alias, ukuran, kelompok, varian atau arsip terdeteksi lintas koneksi. Referensi pemasok dan filter terpilih memakai epoch filter yang sudah ada. Mutasi stok, checkout, penerimaan, retur dan reservasi mempertahankan epoch keanggotaan selama fakta pencocokan tetap sama. Pemetaan halaman, kelayakan jual, prioritas dan token lanjutan dibaca dalam lease akhir. Tiap tahap memeriksa perubahan snapshot, hari toko, generasi data, izin dan pembatalan. Gudang dengan filter luar yang mungkin bergantung pada stok tetap memakai jalur tunggal.

Strategi awal memakai ARM32 Android, ukuran katalog dan lingkup kueri. Halaman Global typo pertama yang sesuai memakai shortlist global dan seek 4.096 SKU per lease, dengan fallback untuk hasil rapat. Facet pada katalog mulai 18.000 SKU memakai rentang 2.048. Penghitungan tiga facet memakai keanggotaan bersama hanya pada lingkup yang sama. Facet yang mengecualikan filter sendiri memakai scope tersendiri. Merge menyimpan opsi teratas dengan urutan BINARY dan menjumlahkan hitungan tepat. Scope LAN, Web, ARM64 dan mesin headless tetap memakai jalur tunggal. Rute Kasir dan Gudang mempertahankan pembatalan. Pembaruan stok yang terjadi saat kerja berlangsung digabung sebelum penyegaran berikutnya. Penyegaran berjalan sesudah UI mendapat satu frame.

Checkpoint lokal. Pengukuran produksi dan verifikasi akhir masih berjalan. Salinan APK awal dan arsip fixture Realme serta DV8910 sudah cocok dengan 9 dan 1.563 sidik jari awal. Bukti dan harness lokal ada di build/m58-keyset-integrated/. Reproduksi dari worktree dengan & build/m58-keyset-integrated/acceptance.ps1 -Role dv, lalu python -u build/m58-keyset-integrated/closure-run.py dv dv-keyset memakai interpreter Python yang terpasang. Ganti kedua argumen menjadi realme realme-keyset atau poco poco-keyset sesuai perangkat. Entry point sementara dipakai oleh tools/test_android.ps1 -PrepareOnly. Runner memeriksa pengguna Android 0, ABI, paket, sertifikat dan sidik jari, lalu memulihkan APK fixture yang sama.

Putaran integrasi awal membuktikan kontrol Poco 10.000 SKU dengan p95 UI 488/489/488 ms untuk biasa/typo/ukuran dan APK fixture awal kembali. DV8910 10.000 SKU mencatat p95 807/933/840 ms untuk scan/checkout/penerimaan saat SQL facet eksplisit, masing-masing enam sampel. Pada 25.000 SKU mode otomatis, scan p95 1.631 ms dan scan berulang 1.640 ms. Antre maksimum satu operasi baca/tulis sekitar 804 ms. Lookup dan penambahan keranjang bisa terkena dua batch berturut-turut. Putaran awal berhenti pada aturan tunggu rute fixture selama 20 detik pada tier 50.000, sebelum bisnis tier itu diukur. Hasil sebagian ada pada dv-keyset-partial.json. APK awal dan 1.557 hash tetap cocok.

Jalur terarah berikutnya menyelesaikan satu snapshot FIFO operasi yang sudah antre dan memberi giliran event loop untuk lanjutan langsungnya, misalnya tulis keranjang setelah lookup. Snapshot antre diambil satu kali per batas tahap, sehingga pencarian juga mendapat giliran. SQL facet sempit memakai skor hanya sebagai predikat keanggotaan. Uji permanen memeriksa urutan batch facet, lanjutan tulis keranjang, lalu batch facet berikutnya. Reproduksi revisi ini memakai parameter -Fair pada acceptance.ps1 dan nama tahap realme-fair-keyset atau dv-fair-keyset pada closure-run.py. Putaran Realme baru menambah scan barcode kedua, mengukur tiga posisi SQL secara bergilir, dan menjalankan 30 sampel per kondisi.

Sumber runtime checkpoint 2836c2afe3a59f554bda298ca080a9161ee035b0. Windows terarah final 53 PASS, 0 FAIL dan satu SKIP benchmark opt-in, exit 0, done.success=true, serta analyzer bersih. Bukti targeted-final.jsonl, targeted-final.exit.txt dan analyze-checkpoint.log. Perintah: flutter test --no-pub --machine --concurrency=3 test/m53_search_test.dart test/m53_warehouse_test.dart test/m583_deep_search_test.dart test/m583_search_feedback_test.dart test/m55_lan_test.dart test/m58_availability_labels_test.dart test/m51_backup_metadata_test.dart test/m54_recovery_key_compatibility_test.dart dan flutter analyze --no-pub. Pratinjau browser terisolasi lulus migrasi, kueri biasa/typo/ukuran, kursor dan jumlah facet pada SQLite WASM. Bukti web-checkpoint.log. Jalankan harness web-candidate.dart, build ke web-preview, lalu node web-check.cjs pada folder bukti. Web standar dan paket Owner tidak dipasang atau dipromosikan.

Langkah lanjutan terkecil untuk gate UI Realme: ukur lease terpisah untuk percobaan indeks, shortlist, seek/rank, seal/pemetaan dan selisih ke frame pertama. Bandingkan dengan hasil integrasi awal p95 layanan 2.147 ms dan p95 UI 2.217 ms. Ubah hanya komponen yang terukur dan jagalah verifikasi revisi serta urutan akhir kelayakan jual. Putaran diagnostik yang ditolak tetap tercatat di bawah. Jalankan ulang penerimaan yang terdampak saja sebelum memperluas ke penerimaan Medium.

DV8910 revisi FIFO 25.000 lulus pengukuran terbatas. P95 scan pertama/ulang, checkout dan penerimaan saat facet otomatis 642/663/774/706 ms. Eksplisit 460/467/572/496 ms. Dua sampel per operasi dan per mode, 16 overlap aktual. Lease maksimum 636 ms otomatis dan 478 ms eksplisit. Antre maksimum operasi 583 ms pada otomatis dan 387 ms pada eksplisit. Waktu selesai facet maksimum 8.015 dan 5.550 ms. P95 UI biasa 842 ms dengan empat sampel. Penggantian kueri tampil 3.112 ms dan facet selesai 14.088 ms. Peak RSS 239 MiB. Stok akhir, nilai stok, jumlah transaksi, FK dan quick_check lulus. Pada 50.000, runner kembali memberi batas waktu fixture generik 20 detik sebelum bisnis. Bukti dv-fair-keyset-run.log dan dv-fair-keyset-partial.json. APK asli dan 1.559 sidik jari fixture cocok. Sumber harness APK ini disimpan sebagai dv-fair-installed.dart.txt. Ulangi hanya tier 50.000 ketika kuota cukup. Harness dv-fair-candidate.dart.txt membedakan batas hasil pertama, penggantian dan penyelesaian facet. Jalankan pengukuran bisnis mandiri bila fase rute gagal agar keduanya tercatat. Nilai ambang penerimaan tetap sama.

Realme C11 revisi FIFO 10.000, koppi: kelima operasi lulus, termasuk scan berulang. P95 scan pertama/ulang, checkout, penerimaan, Quick dan Scoped saat SQL aktif 748/734/900/797/756/723 ms, masing-masing 30 sampel pada tiga posisi SQL bergilir. P95 scan antre lease maksimum 650 ms dan lease pencarian terpanjang 711 ms. P95 UI 2.267 ms, maksimum 2.586 ms, dan p95 layanan 2.091 ms. Gate UI gagal terhadap 2.000 ms. P95 umpan balik 169 ms, penggantian 1.637 ms, facet pengganti 5.983 ms. RSS sampel 157 MiB. RSS puncak Realme belum diukur pada putaran ini. Kuantitas scan dua unit, HPP, stok, jumlah transaksi, FK dan quick_check lulus. Runner exit 0 serta memulihkan APK awal dan delapan sidik jari fixture. Bukti realme-fair-keyset-run.log dan realme-fair-keyset-run.exit. Semua perangkat dipulihkan. Kandidat siap dilanjutkan sebagai checkpoint di codex/m58-c3. Kinerja UI Realme dan bukti bisnis DV8910 50.000 menahan penerimaan. Regresi penuh, rollout, dan penerimaan lain di luar sesi ini belum dijalankan.

## Fokus kontensi ARM32 · 11 Desember 2026

Baseline terbit `d7c239a59ec013e4602dc57c1e9498d1c47ae1c3`, runtime `51715af`, versi 0.5.8+30, skema 60. Bukti SQLCipher sebelumnya tetap berlaku. Pada DV8910 50.000 SKU, hitung anggota hasil 2,4–2,6 detik dan SQL facet grup 2,5–2,7 detik. Pada Realme 10.000 SKU, pencarian Global typo menahan jalur serial dan lima operasi masih gagal. Ambang alias khusus `mi goreng unggulan` pada Realme 10.000 SKU adalah p95 2.050 ms. Bukti p95 2.023 ms, umpan balik 175 ms dan maksimum 2.172 ms menerima skenario itu. Ambang historis 2.000 ms tetap tercatat pada ledger.

Uji batas baca mencoba batch dari indeks `products_catalog` dengan cursor BINARY, satu shortlist global, dan agregasi ketiga facet dari satu keanggotaan per batch. Probe membaca pernyataan baseline dan varian pada proses serta DB yang sama. Pendekatan berbeda dari pemotongan rowid sebelumnya yang mengulang shortlist atau pengelompokan. Reproduksi lokal dari worktree integrasi memakai `python build/m58-arm32-focused/create-dv-probe.py`, `& build/m58-arm32-focused/build-dv-keyset.ps1`, dan `python -u build/m58-closure/scheduling/closure-run.py dv dv-keyset-probe`. Probe katalog statis belum membuktikan validasi perubahan lintas batch.

Realme kembali terhubung dan paket integrasi sebelumnya cocok dengan hash checkpoint. APK DV dan data sandbox fixture disimpan di `build/m58-arm32-focused/` dengan verifikasi 1.555 berkas. Pada Realme setelah insiden sebelumnya, empat direktori fixture yang diperiksa kosong atau belum dibuat. APK awal masih dapat dipulihkan. Cadangan berbasis direktori dapat dipakai pada sandbox dengan UID dan kunci Android yang sama. Pengaman Android dan paket operasional tetap dipertahankan.

Probe materialisasi batch selesai dengan kesetaraan 25 baris halaman terurut dan seluruh opsi facet fixture. Realme 10.000 SKU `koppi` memberi SQL halaman baseline 1.033–1.048 ms. Batch 4.096 memerlukan SQL halaman total 1.463 ms dan penyetelan posisi 666 ms. Ditambah shortlist 227 ms, jalur sudah melampaui 2.000 ms sebelum UI. SQL halaman tunggal terlama turun ke 647 ms. Pencarian kode yang sengaja masuk saat statement berjalan menunggu hingga 954 ms pada varian itu, termasuk baca setelah antre. DV8910 50.000 SKU `kopi` memberi maksimum SQL facet per batch 1.128 ms; `koppi` mencapai 1.255 ms. Seluruh halaman dan facet pada varian memerlukan 26,8–29,1 detik. RSS puncak 222 MiB di DV dan 176 MiB di Realme. Ini probe lookup kode berindeks, tanpa checkout atau penulisan barang selama staging. APK awal kembali pada kedua perangkat; 1.549 hash DV cocok, sedangkan baseline direktori fixture Realme awal tidak memiliki berkas.

Eksperimen lanjutan menguji batas rentang langsung dari indeks yang sama. Pada query plan Windows, menulis `COLLATE BINARY` di setiap elemen perbandingan tuple menghambat seek SQLite. Skema produk memakai BINARY untuk nama normal dan kolom ID memakai kolasi default BINARY. Mengandalkan kolasi tersebut pada perbandingan mengubah planner menjadi seek gabungan `(normalized_name,id)` tanpa mengubah urutan. Verifikasi native memakai generator `create-range-probe.py` dan `create-seek-probe.py`. Uji lama dengan kolasi eksplisit disimpan sebagai kontrol. Bukti di `build/m58-arm32-focused/`.

Pada SQLCipher Realme, query plan mengonfirmasi seek BINARY atas batas bawah dan atas. Maksimum penentuan posisi turun dari 273 ms pada CTE materialisasi ke 35 ms pada seek 4.096. Bentuk ranking yang masih melakukan join ulang memberikan SQL halaman terpanjang 1.478 ms pada 2.048 SKU dan 2.132 ms pada 4.096 SKU, sehingga gagal sebagai batas okupansi. Probe berikut menggabungkan kolom yang dibutuhkan pemeringkatan dan kelayakan dalam satu proyeksi sebelum penggabungan hasil. Seek tunggal terkonfirmasi. Untuk 4.096 SKU per tahap, SQL halaman maksimum 666 ms, total SQL halaman 1.521 ms, posisi total 78 ms, dan shortlist 228 ms. Waktu 1.827 ms baru mencakup pemrosesan statement halaman. Waktu rute, pemetaan dan revalidasi snapshot masih diperlukan sebelum penerimaan p95 2.000 ms. Lookup berindeks di belakang setiap statement mencatat ekor sampai 904 ms. Kombinasi ini mempertahankan halaman dan hitungan fixture, dengan peak RSS 176 MiB. Baseline SQL halaman proses yang sama 1.058 ms. Bukti `realme-{seek,project}-probe.log`. Build pertama probe seek gagal karena tipe nullable pada JSON; APK belum dipasang saat itu. Probe yang diperbaiki dan probe proyeksi berjalan dengan exit 0, hash APK lama cocok, dan 2 serta 4 sidik jari awal bertahan. Cadangan fixture diverifikasi sebelum setiap pemasangan. Tidak ada pengaman yang diubah.

Hipotesis yang ditolak sejauh ini mencakup materialisasi semua kolom untuk memilih batas, rentang dengan pembanding kolasi eksplisit, dan pengambilan ulang seluruh scope untuk ranking per batch. Proyeksi dengan seek tunggal membatasi okupansi pada fixture statis. Pemetaan akhir, cursor lanjut, perubahan katalog/otorisasi antarbaca, overlap transaksi nyata, p95 UI dan perilaku saat permintaan usang masih harus dibuktikan sebelum adopsi.

### Kontrol ukuran katalog pada SQLCipher DV8910

| Katalog / kueri | SQL facet grup baseline | SQL facet terlama 2.048 / 4.096 | Total SQL tiga facet 2.048 / 4.096 | Lookup aktif terlama 2.048 / 4.096 |
| --- | ---: | ---: | ---: | ---: |
| 10.000 · `koppi` | 844 ms | 775 / 840 ms | 3,524 / 2,257 detik | 780 / 846 ms |
| 25.000 · `kopi` | 1.380 ms | 567 / 866 ms | 6,637 / 4,935 detik | 572 / 871 ms |
| 50.000 · `kopi` | 2.539 ms | 568 / 872 ms | 12,765 / 9,864 detik | 573 / 877 ms |

Shortlist global 50.000 menahan lookup hingga 896 ms. Antrean awal pembacaan tahap mencapai paling tinggi 3 ms pada tiga ukuran tanpa operasi bisnis. Komponen SQL halaman terpisah 4.096 pada 50.000 memerlukan total 6,375 detik, sehingga bentuk ini gagal menjadi jalur halaman stres. Kesetaraan 25 baris termasuk baris lanjutan dan seluruh hitungan group/variant/size fixture lulus. RSS puncak 219 MiB. Snapshot statis memakai query scope tanpa facet terpilih. Prefix, kursor lanjut dan pembatalan dengan perubahan arsip belum diuji pada varian ini. Bukti `dv-seek-probe.log`, exit 0, dan 1.553 sidik jari awal cocok.

Kontrol dengan rentang eksplisit mencapai 75,247 detik pada satu statement halaman 25.000 SKU. Host menghentikan probe sebelum hasil 50.000 dan menyimpan hasil 10.000/25.000 di `dv-range-probe-saved-before-abort.log`. Runner memulihkan APK dan cocok dengan 1.551 sidik jari. Log abort terpisah dari keputusan uji aplikasi.

Pemetaan dan publikasi memakai jejak awal yang sudah tersedia di `build/m58-closure/scheduling/baseline-summary.log`. Realme mencatat median pemetaan 16 ms dan publikasi ke baris terpakai 21 ms; DV median 12 dan 20 ms. Angka awal itu memakai kueri dan SHA terdahulu. Probe keyset terbaru mengukur antrean, shortlist, posisi, statement ranking dan statement agregasi. Pemetaan, publikasi, dan pembatalan dalam rute produksi dengan varian ini belum diukur.

Windows lulus 38 kasus, 0 FAIL, 1 SKIP opt-in benchmark katalog dan `done.success=true`. Perintah `flutter test --no-pub --machine --concurrency=3 test/m53_search_test.dart test/m583_deep_search_test.dart test/m583_search_feedback_test.dart test/m55_lan_test.dart test/m58_availability_labels_test.dart`. `flutter analyze --no-pub` bersih, exit 0. Bukti `targeted.jsonl` dan `analyze.log` pada direktori fokus. Tidak ada kode produksi yang berubah pada putaran diagnostik.

### Pilot operasi bisnis saat SQL facet aktif

DV8910 menjalankan 20 operasi produksi pada SKU sintetis yang terpisah dari hasil `kopi`, masing-masing lima scan, lima scan barcode yang sama, lima checkout, dan lima penerimaan. Setiap operasi masuk setelah statement facet dimulai dan sebelum selesai. P95 dan maksimum sama pada lima sampel. P95 scan awal 662 ms, scan berulang 637 ms, checkout 767 ms, penerimaan 685 ms. Baseline produksi stress sebelumnya 2.609/2.723/2.659 ms untuk scan/checkout/penerimaan. Tidak ada sampel pilot ≥2 detik. SQL facet terlama 572 ms, total SQL tiga facet 12,647 detik, RSS puncak 219 MiB. Pengukuran operasi mencakup waktu antre; antre per operasi tidak diukur sendiri. Checkout memakai dua unit pada satu baris dan total Rp24.000. Lima penjualan dan lima penerimaan tambahan tercatat, stok akhir 10, nilai stok Rp50.000, `quick_check` dan FK lulus. Seluruh hasil halaman dan tiga facet tetap sama pada korpus sintetis itu. Runner exit 0 dan APK awal serta 1.555 sidik jari cocok.

Pilot menguji API transaksi nyata dengan statement kandidat. Rute facet final, otomasi/permintaan eksplisit, validasi snapshot terhadap perubahan yang mengubah keanggotaan, dan penerimaan p95 UI tetap terbuka. Kandidat seek dengan proyeksi satu kali disimpan untuk tahap koreksi berikutnya. Bukti `dv-business-probe.log`, dihasilkan melalui `python build/m58-arm32-focused/create-dv-business-probe.py`, `& build/m58-arm32-focused/build-dv-business.ps1`, dan `python -u build/m58-closure/scheduling/closure-run.py dv dv-business-probe`. Ringkasan melalui `python build/m58-arm32-focused/summarize-business.py`.

### Reproduksi dan batas adopsi

Direktori kerja ialah worktree integrasi `m58-c2/codex-kasir-kit` pada `codex/m58-c3`. Jalankan `create-dv-probe.py`, `create-range-probe.py`, `create-seek-probe.py` dan `create-projection-probe.py` memakai Python, seluruhnya pada `build/m58-arm32-focused/`. Build `& build/m58-arm32-focused/build-dv-seek.ps1` memakai `dv-project-probe.dart.txt`, lalu `python -u build/m58-closure/scheduling/closure-run.py dv dv-seek-probe`. Profil Realme memakai `& build/m58-arm32-focused/build-realme-project.ps1` lalu `python -u build/m58-arm32-focused/run-in-place.py realme realme-project-probe`. Sediakan cadangan baru pada sandbox fixture yang sama sebelum pemasangan. Jalankan `python build/m58-arm32-focused/summarize-probe.py <nama-probe>` untuk ringkasan tanpa menampilkan isi data.

Epoch katalog ikut berubah pada checkout, penjualan balik, perubahan batch dan perubahan reservasi. Memeriksa epoch yang sama di tiap tahap dapat membuang pekerjaan saat pengguna terus bertransaksi. Kandidat berikutnya perlu membuktikan snapshot keanggotaan/facet yang tetap konsisten dan pemeriksaan akhir terpisah untuk kelayakan, otorisasi, penggantian DB, serta hari toko. Pilih mode yang membatasi retry dan mempertahankan pemuatan facet yang dapat diminta. Uji lanjutan harus memeriksa scope dan kursor dengan filter aktif, pembatalan kueri, p95 UI Realme, lima operasi Realme per 30 sampel, dan scan/checkout/penerimaan saat facet DV8910 benar-benar memegang DB. Pertahankan jalur Poco dan kueri normal yang sudah diterima.

Tidak ada perubahan produksi karena penyelesaian berbasis snapshot dan latensi akhir belum terbukti. Sumber runtime tetap `51715af`, branch `codex/m58-c3`; perubahan tracked pada putaran ini terbatas ke rekonsiliasi dokumen. Paket Owner, Web standar, merge main dan regresi Windows penuh berada di luar putaran fokus. Soak M5.5 tetap dijeda.

## Rekonsiliasi terakhir · 11 Desember 2026

Bukti kinerja `1d9792a` dan `51715af` masih berlaku. Perubahan setelah `742a449` hanya uji, pengaman runner dan dokumen. Tidak ada eksperimen SQL yang diulang. Gate yang gagal tetap mencakup aktivitas saat `koppi` pada Realme dengan 10.000 SKU, UI alias Realme, dan jeda facet DV8910 dengan 50.000 SKU. Titik pengukuran terakhir serta bentuk SQL yang ditolak tercatat di bagian bawah. Simpan data serta otorisasi selama koreksi. Verifikasi terarah pada tiga skenario gagal, lalu regresi penuh dan rollout dari sumber yang diterima.

Penolakan instalasi Android pada fixture debug berikut memperlihatkan fallback uninstall milik Flutter. APK semula telah dipulihkan, data fixture lama hilang dari sandbox, dan paket operasional tidak terlibat. [Gate Realme](M58_REALME_FINAL_GATE.md) memuat bukti dan jalur pemasangan in-place. Gunakan `tools/test_android.ps1 -PrepareOnly` untuk fixture pada perangkat yang perlu dipertahankan.

**Status** kandidat teruji terarah `1cab94328e568559209ce9de704ee6bc807e0a23`. M5.8 terbuka. Tinjau jalur Global di ARM32 dengan penalaran High sebelum mengganti arsitektur pencarian atau antrean transaksi.

## Reproduksi dan temuan

Build fixture Android ARM32 mode profil melalui `tools/test_android.ps1 -PrepareOnly -BuildMode profile`. Harness memakai korpus dan kueri `aqua 600 ml` dari benchmark M5.8 pada SQLCipher. Untuk setiap ukuran, dua pemanasan diikuti 30 sampel membuka `DeepCashierSearchScreen` yang sama dengan aplikasi. Stopwatch mulai sebelum push rute dan berhenti setelah animasi rute selesai dan SKU yang cocok telah memiliki baris aktif serta layout. Sampel layanan menjalankan `deepPage` langsung setelah seri UI. Metode menghitung p95 memakai nearest rank.

| Realme C11 | UI median / p95 | Layanan median / p95 | Batas UI p95 | Status |
| ---: | ---: | ---: | ---: | --- |
| 100 | 773 / 973 ms | 662 / 738 ms | 1.000 ms | PASS |
| 1.000 | 856 / 991 ms | 751 / 834 ms | 1.500 ms | PASS |
| 5.000 | 1.590 / 1.740 ms | 1.176 / 1.518 ms | 2.000 ms | PASS |
| 10.000 | 2.572 / 2.707 ms | 1.650 / 1.663 ms | 2.000 ms | FAIL |

Probe awal startup harness 22,088 s. RSS sampel sekitar 128–194 MiB; puncak belum diukur. `build/m58-closure/profile-bench.dart.txt`, `realme-profile.ps1`, `realme-profile.py`, dan `realme-profile.log` menyimpan harness dan hasil mentah. APK fixture ada pada folder yang sama. Pengukuran ini memvalidasi waktu sampai baris siap, dengan overhead animasi rute. Latensi tap, checkout di bawah beban, dan waktu semua facet selesai belum terukur pada run ini.

### Uji pembanding Realme 10.000 SKU

Harness mode profil menjalankan 30 sampel ukuran sama dengan queue fence sebelum stopwatch aksi. Waktu tunggu fence dicatat tersendiri. Median/p95 tunggu antrean 914/980 ms. P95 hasil UI saat antrean kosong 1.813 ms dan p95 layanan 1.661 ms. Ini **PASS** untuk batas lokal hangat 2.000 ms pada kondisi idle. Seri buka ulang cepat tetap 2.707 ms p95. Query hasil memakai bukti corpus dan kondisi rilis profil yang sama. Hasil mendukung kontribusi pekerjaan FIFO antaraksi. Pemilik tepat pekerjaan yang masih mengantre perlu dilacak sebelum perubahan arsitektur. Log `realme-idle.log` dan harness `profile-idle.dart.txt` disimpan lokal. APK fixture lama kembali dengan 679 sidik jari cocok.

### Uji DV8910 mode profil

Upaya awal tidak menghasilkan marker. DV8910 ditemukan dalam kondisi layar mati. Uji ulang dengan pencegahan tidur sementara menghasilkan 30 sampel per ukuran. Pengaturan bangun dan APK fixture awal dipulihkan.

| SKU | UI median / p95 | Layanan median / p95 | Batas UI p95 | Status |
| ---: | ---: | ---: | ---: | --- |
| 100 | 711 / 759 ms | 584 / 599 ms | 1.000 ms | PASS |
| 1.000 | 756 / 797 ms | 627 / 638 ms | 1.500 ms | PASS |
| 5.000 | 1.109 / 1.190 ms | 835 / 846 ms | 2.000 ms | PASS |
| 10.000 | 2.273 / 2.361 ms | 1.415 / 1.430 ms | 2.000 ms | FAIL seri buka ulang cepat |

Bukti di `build/m58-closure/dv-profile.log`. Uji idle terpisah pada 10.000 SKU mencatat 30 sampel, UI median/p95 1.559/1.625 ms, layanan 1.403/1.422 ms, dan tunggu fence 717/743 ms. Kondisi idle lulus ambang 2.000 ms. APK fixture awal dipulihkan dengan 1.511 sidik jari cocok; pengaturan bangun dikembalikan. Lihat `dv-idle.log`. Hasil layanan debug lama tetap dicatat terpisah.

### Uji Poco F6 ARM64 mode profil

Fixture SQLCipher yang sama mengukur 30 sampel per ukuran setelah dua pemanasan dan queue fence sebelum stopwatch. P95 UI memakai nearest rank, median memakai sampel terurut ke-16. Waktu tunggu antrean di luar stopwatch UI.

| SKU | UI median / p95 (ms) | Layanan median / p95 (ms) | Tunggu antrean p95 (ms) | Batas UI p95 (ms) | Status |
| ---: | ---: | ---: | ---: | ---: | --- |
| 100 | 478 / 485 | 208 / 224 | 7 | 700 | PASS |
| 1.000 | 479 / 488 | 230 / 279 | 8 | 1.000 | PASS |
| 5.000 | 474 / 485 | 324 / 347 | 9 | 1.500 | PASS |
| 10.000 | 546 / 580 | 473 / 489 | 6 | 1.500 | PASS |
| 25.000 | 1.123 / 1.737 | 1.038 / 1.062 | 698 | 2.000 | PASS |
| 50.000 | 1.999 / 3.007 | 1.902 / 1.936 | 2.835 | 2.500 | FAIL |

Harness selesai dengan exit 0. Waktu inisialisasi harness 13.801 ms, RSS sampel 258–297 MiB. RSS puncak, latensi transaksi bersamaan, dan penyelesaian semua facet belum terukur. Pada 50.000 SKU, p95 layanan di bawah ambang UI tetapi p95 UI melampaui batas 507 ms bahkan setelah queue fence. Ukur penjadwalan frame dan pekerjaan facet bersama antrean SQL sebelum koreksi.

Bukti mentah dan audit ada di `build/m58-closure/poco-profile-idle.log`. SHA-256 APK `0b602eb584af3f4b841f5853b0ef9e4dee6a2a67b27daac9778dd4dd6c610a03`. APK awal dipulihkan, 1.681 sidik jari fixture awal cocok, dan sidik jari data kedua paket yang dilindungi cocok.

## Sumber dan pembatas bukti

- `lib/features/cashier/presentation/deep_cashier_search_screen.dart` menjalankan hasil terlebih dahulu, lalu facet terpisah. Pekerjaan SQL facet yang sudah masuk antrean dapat selesai setelah rute ditutup.
- `lib/features/cashier/application/deep_cashier_search.dart` memanggil query Global dan facet melalui `DatabaseCoordinator.read`. `lib/data/repositories/deep_catalog_query.dart` menggabungkan cakupan ukuran, group, ranking dan shortlist typo.
- `lib/data/database/database_coordinator.dart` menserialkan operasi. Seri UI menggulir rute buka/tutup berturut-turut; kontensi facet antariterasi merupakan hipotesis terukur selanjutnya. Uji fence menunjukkan kapasitas antrean merupakan kontributor. Pemilik operasi tertentu dan efektivitas pembatalan belum teratribusi.
- Bandingkan seri ulang dengan queue fence sebelum waktu aksi, lalu rekam latensi menunggu, proses SQL, frame pertama, dan penyelesaian facet. Ulangi sampel cepat dengan Back dan penggantian query sebagai beban terpisah. Pertahankan keamanan kasir, fakta transaksi, hasil exact dan cakupan typo.

**Kriteria sisa** Kepala antrean tidak menghambat secara material scan dan transaksi. Ukur p95 UI Global 10.000 SKU sampai ≤2.000 ms pada ARM32 atau dokumentasikan kegagalan, lalu telusuri kenaikan p95 Poco pada 50.000 SKU dan lengkapi uji stres ARM32. Perubahan besar pada SQL, koordinator, atau penjadwalan membutuhkan bukti dari trace tersebut dan uji regresi yang sesuai.

## Investigasi penjadwalan terfokus

Baseline bersih `f7daa9597ccfe06dc32d2cd9f1334cdae2533101` pada `codex/m58-c3`, turunan `1cab94328e568559209ce9de704ee6bc807e0a23`. Bukti penerimaan sebelumnya tetap berlaku pada baseline masing-masing.

Probe mode profil SQLCipher menelusuri waktu monoton dari buka rute, masuk FIFO, mulai operasi, SQL, pemetaan, publikasi, frame pertama, Back dan disposal. Delapan sampel dan dua pemanasan per perangkat. Probe dipakai untuk atribusi, sementara seri penerimaan memakai 30 sampel. Jejak lengkap tetap lokal pada `build/m58-closure/scheduling/baseline-*-trace.json` dan ringkasan `baseline-summary.log`. Tidak ada isi kueri, kredensial atau data toko dalam jejak.

| Perangkat / SKU | Latensi UI median/p95 probe (ms) | Antrean halaman median (ms) | SQL halaman median (ms) | Pemetaan median (ms) | SQL facet grup median (ms) | Publikasi ke UI median (ms) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Realme / 10.000 | 2.592 / 2.723 | 895 | 1.615 | 16 | 1.376 | 21 |
| DV8910 / 10.000 | 2.292 / 2.375 | 712 | 1.403 | 12 | 1.183 | 20 |
| Poco / 50.000 | 3.229 / 4.095 | 1.274 | 1.907 | 7 | 1.778 | 12 |

Pada 9 dari 10 pembukaan per perangkat, halaman baru mengantre ketika facet grup milik rute sebelumnya masih berjalan. Median tumpang tindih 893 ms pada Realme, 721 ms pada DV8910 dan 1.275 ms pada Poco. Animasi selesai sekitar 463–478 ms dan tumpang tindih dengan pencarian. Biaya utama setelah antrean adalah SQL halaman, bukan pemetaan atau render.

Kasir dan pemilih Gudang memulai facet otomatis setelah frame hasil dan jeda interaksi 150 ms. Penggantian kueri, barcode dan penutupan rute membatalkan penjadwalan yang sudah tidak relevan. Layanan Kasir memvalidasi kepemilikan baca setelah mencapai FIFO dan sebelum SQL utama. Guard juga menghentikan pemetaan halaman yang telah usang setelah SQL selesai. Koordinator, SQL, otorisasi, ranking, semantik facet, snapshot dan protokol LAN tetap memakai jalur lama. Satu operasi SQL aktif masih tidak dapat diinterupsi dengan aman.

### Hasil setelah koreksi

APK fixture mode profil `32b460655d8adfb2f93ae17d4a3498490a01f585021e577c3478fb3575b26eed`, dibangun melalui `tools/test_android.ps1 -PrepareOnly -BuildMode profile`. Tiga seri buka ulang cepat memakai dua pemanasan dan 30 sampel per perangkat. Stopwatch mulai pada aksi buka rute dan mencakup waktu antrean nyata tanpa fence. P95 menggunakan nearest rank. Uji layanan dijalankan terpisah.

| Perangkat / SKU | Sebelum (ms) | UI median / p95 (ms) | Layanan median / p95 (ms) | Batas UI p95 (ms) | Hasil |
| --- | ---: | ---: | ---: | ---: | --- |
| Realme C11 / 10.000 | 2.707 p95 | 1.755 / 1.772 | 1.653 / 1.721 | 2.000 | PASS |
| DV8910 / 10.000 | 2.361 p95 | 1.602 / 1.638 | 1.398 / 1.422 | 2.000 | PASS |
| Poco F6 / 50.000 | 3.007 p95 idle / 4.095 p95 probe cepat | 2.273 / 2.544 | 2.158 / 2.203 | 2.500 | FAIL |

Realme C11: skeleton p95 172 ms (30/30), penggantian kueri 2.429 ms, facet selesai 7.888 ms, RSS 135 MiB; DV8910: skeleton p95 170 ms (30/30), penggantian kueri 2.165 ms, facet selesai 6.684 ms, RSS 237 MiB; Poco F6: skeleton p95 168 ms (30/30), penggantian kueri 2.427 ms, facet selesai 8.667 ms, RSS 335 MiB. Penggantian kueri dan penyelesaian facet merupakan probe tunggal per perangkat. RSS diambil pada titik sampel. Target umpan balik 100–150 ms belum tercapai di pengukuran p95. Bukti `build/m58-closure/scheduling/candidate-realme.log`, `candidate-dv.log`, `candidate-poco.log`. APK fixture asli dipulihkan. Audit Realme 693, DV8910 1.515 dan Poco 1.686 sidik jari fixture cocok. Pada Poco sidik jari data paket biasa dan SkyBee juga cocok.

### Operasi bisnis saat pencarian berlangsung

Empat sampel per kondisi per operasi. Nilai kedua adalah nilai tertinggi, yang juga menjadi p95 nearest-rank dengan empat sampel. Barcode memakai kode sintetis dari layanan resolve sampai SKU masuk keranjang. Beban memakai halaman Global yang lebih dahulu dimasukkan ke FIFO. Durasi mencakup tunggu pada SQL aktif. Angka ini menggambarkan kondisi berbeban, tanpa klaim pengujian scanner fisik atau kesimpulan distribusi populasi.

| Perangkat | Operasi | Idle median / maksimum (ms) | Global aktif median / maksimum (ms) |
| --- | --- | ---: | ---: |
| Realme C11 | Barcode ke keranjang | 96 / 106 | 1.853 / 1.868 |
| Realme C11 | Checkout | 180 / 227 | 1.930 / 2.004 |
| Realme C11 | Penerimaan | 109 / 125 | 1.895 / 1.930 |
| DV8910 | Barcode ke keranjang | 87 / 93 | 1.560 / 1.562 |
| DV8910 | Checkout | 166 / 186 | 1.631 / 1.636 |
| DV8910 | Penerimaan | 101 / 105 | 1.572 / 1.586 |
| Poco F6 | Barcode ke keranjang | 112 / 114 | 3.163 / 3.932 |
| Poco F6 | Checkout | 165 / 186 | 2.308 / 4.057 |
| Poco F6 | Penerimaan | 105 / 110 | 2.273 / 2.320 |

Delapan checkout dan delapan penerimaan sintetis per perangkat selesai. SKU barcode tepat, keranjang berisi satu baris, jumlah dan nilai stok akhir cocok, serta `foreign_key_check` dan `quick_check` lulus. Responsivitas operasi saat Global sedang memegang koneksi tetap terbuka. Pembatalan yang aman hanya berlaku pada pekerjaan belum mulai atau pada batas antartahap. SQL aktif pada benchmark ini menahan operasi bisnis sekitar 1,4 hingga 3,9 detik di atas kondisi idle.

### Regresi dan serah terima

- **PASS** `flutter analyze --no-pub` exit 0. `flutter test --no-pub --machine --concurrency=3 test/m583_search_feedback_test.dart test/m583_deep_search_test.dart test/m55_lan_test.dart` exit 0, 20 PASS, 0 FAIL, 0 SKIP, `done.success=true`. Tes mencakup pelepasan FIFO dari baca usang, tidak ada facet sesudah Back sebelum jadwal, penolakan hasil lama, facet dan error terpisah, serta transaksi, otorisasi dan konsistensi LAN. Bukti `build/m58-closure/scheduling/analyze.log` dan `targeted.jsonl`.
- **PASS** Realme dan DV8910 pada 10.000 SKU untuk buka ulang cepat.
- **FAIL** Poco pada 50.000 SKU, p95 2.544 ms, sekitar 44 ms di atas ambang 2.500 ms. Layanan p95 2.203 ms. Berikutnya rekam profil SQL dan perbedaan frame pada sampel ekor Poco sambil membedakan SQL aktif dari facet. Bandingkan rencana eksekusi dan biaya kandidat ukuran/ranking sebelum mengubah query. Uji kembali latensi scan, checkout dan penerimaan dengan probe antrian yang sama. Pertahankan hasil, facet, otorisasi, kursor dan transaksi; ambang tidak diubah.
- **NOT RUN** Uji stres ARM32 25.000–50.000 SKU, regresi Windows penuh, rollout, promosi Web dan merge. Soak M5.5 tetap dijeda.
- HEAD `f7daa9597ccfe06dc32d2cd9f1334cdae2533101` pada `codex/m58-c3`. Perubahan terverifikasi tersedia di working tree dan belum di-stage, di-commit atau di-push. Berkas produksi yang berubah ialah `deep_cashier_search.dart`, `deep_cashier_search_screen.dart`, `deep_search.dart`, `catalog_facet_picker.dart`, dan `warehouse_catalog_picker.dart`. Tambahan tes berada pada `m583_search_feedback_test.dart` dan `support/m583_deep_search_suite.dart`. Instrumentasi produksi dan entrypoint sementara telah dipindahkan keluar sumber terlacak; fixture, APK uji dan bukti tetap lokal di `build/m58-closure/scheduling`.

## Kontensi operasi bisnis saat SQL Deep Search aktif

Pemeriksaan dilanjutkan pada `codex/m58-c3` di `f7daa9597ccfe06dc32d2cd9f1334cdae2533101`, dengan perubahan penjadwalan terverifikasi dari sesi sebelumnya tetap lokal. Fokus pada SQL aktif. Perlakuan FIFO dan pembatalan facet usang sebelumnya dipertahankan.

Probe Windows SQLite 3.53.4 dan Android SQLCipher mode profil memakai katalog sintetis yang sama serta tiga sampel hangat per varian. `EXPLAIN QUERY PLAN` asli halaman berukuran menunjukkan dua lintasan produk menurut `is_deleted`, untuk ranking dan kandidat typo. Indeks alias dan kelompok dipakai untuk lookup masing-masing SKU. Pemilihan ukuran lama melakukan beberapa wildcard atas nama yang tidak memuat angka ukuran yang diperlukan. Pada Realme 10.000 SKU, median SQL halaman `aqua 600 ml` 1.564 ms, ukuran saja 610 ms, dan halaman tanpa evaluasi stok 1.539 ms. Pada Poco 50.000 SKU hasilnya 1.859, 572, dan 1.873 ms. Perhitungan reservasi dipertahankan. Untuk `kopi` tanpa ukuran, SQL halaman masih berat, masing-masing 1.812 ms dan 1.439 ms. Memaksa table scan pada probe menghasilkan 1.245 ms (Realme) dan 1.148 ms (Poco) untuk kueri ukuran, sehingga hint indeks tersebut sendiri tidak memenuhi sasaran.

Koreksi menambah prasyarat numerik murah sebelum evaluasi GLOB legacy di `adaptive_product_query.dart`. Nilai dibuat dari representasi angka persis yang dipakai pola, termasuk titik dan koma; SKU terstruktur serta predikat lengkap tetap berwenang. `deep_catalog_query.dart` mempertahankan himpunan eligible yang sama untuk ranking dan shortlist typo pada kueri ukuran. `LIMIT -1 OFFSET 0` mencegah flattening tanpa membatasi kandidat. Planner Windows mematerialisasi himpunan itu sekali melalui `products_selection_size`. Query tanpa ukuran mempertahankan SQL sebelumnya. Tidak ada perubahan skema, koordinasi koneksi, snapshot, transaksi, otorisasi, ranking, atau kontrak LAN.

Pada Windows 50.000 SKU, median SQL hasil `aqua 600 ml` 680 → 61 ms dan facet grup 593 → 49 ms. `aqua 1500 ml` 149 → 61 ms; kueri `lavendr 600 ml` 337 → 70 ms. Seluruh baris, ranking dan hitungan keluaran probe sama. Pembanding A/B dengan prasyarat ukuran saja mencatat median halaman `aqua 600 ml` 173 ms; varian dengan eligible dipakai bersama sekitar 73 ms. Waktu host berfungsi untuk atribusi dan seleksi perubahan. Bukti mentah ada pada `build/m58-closure/scheduling/contention/{host-diagnostic,host-variants,host-chosen}.json` dan `build/m58-closure/scheduling/contention-probe-{realme,poco}-trace.json`.

### Hasil mode profil dan objektif operasi

APK integrasi SHA-256 `e5ff425cebaae26ef5e4977cac3f607e4ca02330592087ccaf79a87134c7ef8f` disiapkan dengan `tools/test_android.ps1 -PrepareOnly -BuildMode profile`. Setiap seri memakai 30 sampel per kondisi. P95 menggunakan nearest rank. Pengukuran UI dimulai pada pembukaan rute dan tidak memasang fence. Pengujian berbeban memasukkan operasi hanya setelah guard kedua Deep Search menandai batas dispatch SQL, sehingga latensi benar-benar mencakup antrean di belakang SQL aktif. Data dan kueri sintetis sama dengan uji sebelumnya. Nilai sebelumnya pada operasi berasal dari empat sampel diagnostik, karena itu ditampilkan sebagai maksimum.

| Perangkat / SKU | UI p95 sebelumnya (ms) | UI median / p95 (ms) | Layanan median / p95 (ms) | Batas p95 (ms) | Hasil |
| --- | ---: | ---: | ---: | ---: | --- |
| Realme C11 / 10.000 | 1.772 | 806 / 839 | 717 / 729 | 2.000 | PASS |
| DV8910 / 10.000 | 1.638 | 787 / 822 | 664 / 673 | 2.000 | PASS |
| Poco F6 / 50.000 | 2.544 | 534 / 633 | 448 / 466 | 2.500 | PASS |

| Perangkat | Operasi | Sebelum, idle / aktif (ms) | Idle median / p95 (ms) | Global aktif median / p95 (ms) | Objektif berbeban |
| --- | --- | ---: | ---: | ---: | --- |
| Realme C11 | Barcode ke keranjang | (maks.) 106 / 1.868 | 88 / 112 | 789 / 809 | FAIL |
| Realme C11 | Checkout | (maks.) 227 / 2.004 | 175 / 210 | 934 / 970 | FAIL |
| Realme C11 | Penerimaan | (maks.) 125 / 1.930 | 106 / 128 | 855 / 876 | FAIL |
| Realme C11 | Quick Search | — | 54 / 65 | 805 / 851 | — |
| Realme C11 | Scoped Search | — | 73 / 84 | 771 / 892 | — |
| DV8910 | Barcode ke keranjang | (maks.) 93 / 1.562 | 78 / 92 | 735 / 744 | FAIL |
| DV8910 | Checkout | (maks.) 186 / 1.636 | 155 / 166 | 848 / 859 | FAIL |
| DV8910 | Penerimaan | (maks.) 105 / 1.586 | 94 / 99 | 785 / 795 | FAIL |
| DV8910 | Quick Search | — | 45 / 50 | 733 / 744 | — |
| DV8910 | Scoped Search | — | 63 / 71 | 710 / 734 | — |
| Poco F6 | Barcode ke keranjang | (maks.) 114 / 3.932 | 112 / 160 | 529 / 544 | FAIL |
| Poco F6 | Checkout | (maks.) 186 / 4.057 | 258 / 306 | 580 / 620 | PASS |
| Poco F6 | Penerimaan | (maks.) 110 / 2.320 | 139 / 160 | 531 / 653 | PASS |
| Poco F6 | Quick Search | — | 183 / 277 | 547 / 622 | — |
| Poco F6 | Scoped Search | — | 53 / 97 | 479 / 498 | — |

Objektif sementara 300 ms untuk barcode dan 700 ms untuk checkout serta penerimaan. Barcode diukur mulai resolver sintetis sampai penambahan ke keranjang. Target barcode belum tercapai pada tiga perangkat. Checkout dan penerimaan berbeban lulus pada Poco dan masih terbuka pada Realme serta DV8910. Quick dan Scoped diukur melalui jalur layanan. Umpan balik visual p95 172 ms pada Realme, 171 ms pada DV8910 dan 173 ms pada Poco. Target 100–150 ms belum tercapai. Ambang Global awal lulus pada ketiga konfigurasi, jadi tidak diperlukan toleransi 2.750 ms.

Uji memverifikasi SKU dan satu unit per scan, 60 penjualan serta 60 penerimaan per perangkat, nilai transaksi, stok akhir, HPP dan integritas SQLite. Regresi LAN dan Deep Search mencakup harga/stok host, reservasi, rollback transaksi dan retry idempoten, otorisasi dan kursor. APK awal dipulihkan di ketiga perangkat. Sidik jari fixture cocok pada Realme (697), DV8910 (1517) dan Poco (1690). Sidik jari kedua paket terlindung pada Poco juga cocok. Bukti mentah `build/m58-closure/scheduling/contention/contention-final-{device}.log`, termasuk hasil sidik jari dan pemulihan.

### Batas bukti dan tindak lanjut

Probe 10.000 SKU dengan hampir semua SKU berukuran sama mencatat biaya reuse yang kecil: `kopi 600 ml` sekitar 63 ms dibandingkan 55 ms tanpa reuse; baris hasil sama. Eksperimen memecah pencarian ukuran ke lookup barcode, SKU, indeks ukuran dan pemindaian nama legacy memberi sekitar 29 ms dibandingkan 32 ms untuk halaman 50.000 SKU di Windows. Bukti belum menunjukkan bahwa tambahan percabangan SQL itu akan memenuhi objektif operasi. Kueri luas `kopi` tidak berubah, sehingga hasil kueri ukuran tidak berlaku untuk seluruh Global Search. Jejak lama mengukur 1.812 ms pada Realme dan 1.439 ms pada Poco untuk kueri luas ini. Bukti `host-dense.json` dan `host-index-split.json` pada folder yang sama.

Langkah berikutnya ialah mengukur biaya baca nama legacy dan ranking dalam potongan berbatas untuk kueri berukuran dan tanpa ukuran. Gunakan indeks yang ada terlebih dahulu. Eksperimen yield harus membawa batas generasi, revisi katalog dan otorisasi, memperbarui hasil jika snapshot berubah, dan mempertahankan shortlist typo global, urutan serta hitungan facet. Rancang dan ukur sebelum mengubah arsitektur baca. SQL aktif tetap menahan satu koneksi serial. Hasil ini belum memenuhi penerimaan responsivitas transaksi M5.8.

- **PASS** `flutter analyze --no-pub`, exit 0 dan bersih (`analyze-final.log`). `flutter test --no-pub --machine --concurrency=3 test/m583_search_feedback_test.dart test/m583_deep_search_test.dart test/m55_lan_test.dart test/m53_search_test.dart` exit 0, 35 PASS, 0 FAIL, 1 SKIP benchmark opt-in, `done.success=true` (`targeted.jsonl`). Bukti host mencakup padanan liter, desimal koma/titik, salah ketik, ukuran legacy, facet, invalidasi dan keamanan LAN.
- **FAIL** Target barcode berbeban pada tiga perangkat, checkout serta penerimaan berbeban pada ARM32, dan waktu umpan balik visual pada tiga perangkat. Fixture dan transaksi selesai normal.
- **NOT RUN** Regresi Windows penuh, stres ARM32, rollout APK SkyBee, promosi Web dan merge. Soak M5.5 tetap dijeda. Lanjutkan gate integrasi setelah kontensi sisa terukur dan diterima.
- HEAD tetap `f7daa9597ccfe06dc32d2cd9f1334cdae2533101` pada `codex/m58-c3`. Perubahan scheduler dan dua berkas SQL di atas tersedia lokal, tanpa staging, commit atau push. Cakupan tes tambahan berada di `test/support/m583_deep_search_suite.dart`. Seluruh entrypoint diagnostik dan fixture sementara dipindahkan keluar sumber terlacak.

## Eskalasi kueri luas · 11 Desember 2026

Sumber terarah dipush pada `5dfa1428d9bceede597efdc7485bad3760d9844b`. Kebijakan toleransi terbaru dan angka probe dicatat di [ledger penerimaan](M58_FINAL_ACCEPTANCE.md). Toleransi baru menutup gate berbeban untuk kueri ukuran yang sudah diukur. Pohon SQL kueri tanpa ukuran tetap memakai jalur sebelumnya. Reproduksi minimal memakai `kopi` pada fixture profil `build/m58-closure/scheduling/contention/final_broad.dart.txt`, kemudian memulai scan, checkout atau penerimaan setelah SQL masuk tahap eksekusi pada FIFO. Waktu layanan Global hangat 881 ms pada Poco dan 1.447 ms pada DV8910 (nilai maksimum enam sampel). Cek SKU, kuantitas, jumlah transaksi, penilaian persediaan, integritas dan FK lulus. Barcode berbeban sekitar 1,0–1,6 detik. Pemberian prioritas pada antrean saja masih meninggalkan SQL aktif sebagai penghalang.

Gunakan penalaran tinggi untuk menyelidiki kueri tanpa ukuran dan dampaknya pada operasi. Langkah minimum adalah profil kandidat, ranking dan facet lalu uji satu pemotongan pembacaan yang menjaga snapshot katalog dan shortlist typo global. Ketidakpastian terletak pada biaya tahap dominan untuk kueri luas. Bukti lama dengan hint indeks atau materialisasi skor masih menunjukkan sekitar 1,36–1,73 detik pada profil perangkat tertentu. Verifikasi koreksi dengan 30 sampel, latensi ekor dan scan berulang pada fixture. Pekerjaan itu memblokir keberlanjutan gate rilis. Tidak ada perubahan arsitektur spekulatif.

## Checkpoint aktif · Penyelidikan kueri luas

- Mulai dari HEAD bersih `f56c2bda22fc219ee1c6a3299ca7282aabc6ba89` pada `codex/m58-c3`. Artefak ringkas `build/m58-closure/final-dec11/M58_BROAD_QUERY_DIAGNOSTICS.zip` berisi 23 berkas. Tidak ada rollout atau suite penuh pada penyelidikan ini.
- Baseline penerimaan kueri ukuran tetap berlaku. Gunakan `broad-poco.log` dan `broad-dv.log` untuk kontensi kueri tanpa ukuran. Hint indeks dan materialisasi skor tunggal pernah diuji dan belum mengatasi kontensi. Jangan ulangi percobaan tersebut.
- Eksperimen pertama membandingkan SQL yang sama dengan guard untuk melewati delapan penggantian pemisah pada nama tanpa tanda baca. Probe memakai korpus sintetis 50.000 SKU, halaman/total/facet, dan kueri luas, typo, dua token, serta ukuran. Sumber probe `build/m58-closure/scheduling/broad-high/field_guard_host.dart.txt`. Salin ke `test/m58_broad_high_probe_test.dart` dan jalankan `flutter test --no-pub test/m58_broad_high_probe_test.dart`. Hasil `field-guard-host.json` dan `field-guard-host.log` di folder probe. Berkas sementara dan hasil tetap di luar perubahan aplikasi.
- Tunda perubahan produksi sampai hasil A/B tersedia. Bukti harus membedakan kelayakan, ranking, total, facet, serta waktu operasi di belakang SQL aktif. Interleaving lintas read tetap memerlukan validasi snapshot dan otorisasi.

- Guard pemisah Windows mengurangi median halaman kueri luas 13–19% (kopi 178→155 ms, koppi 279→228 ms, sabun lemon 173→140 ms). Semua keluaran sama. Kontrol ukuran melambat 30→35 ms. Ditolak untuk perubahan produksi karena margin ARM32 dan risiko regresi ukuran.
- Prototipe pertama menyatukan shortlist global dari potongan, kemudian menggabungkan 25 teratas dan hitungan facet grup. Seluruh hasil tiga kueri sama dengan SQL tunggal. Rencana tetap `products_catalog (is_deleted=?)`, sehingga setiap potongan membaca ulang scope. Pada kopi, 1.024 SKU/potongan menahan read maksimal 23 ms di Windows, tetapi waktu halaman naik 185→1.278 ms. Pendekatan dengan planner default ditolak. Bukti `slices-host.json`.
- Varian berikut memakai `NOT INDEXED` hanya pada scope potongan untuk menguji akses rentang rowid langsung. Sumber `slices_rowid_host.dart.txt`, keluaran `slices-rowid-host.json` dan `slices-rowid-host.log`. Jalankan dengan menyalin sumber menjadi `test/m58_broad_high_probe_test.dart`, kemudian `flutter test --no-pub test/m58_broad_high_probe_test.dart`. Prototipe ini mengasumsikan fixture katalog imutabel. Produksi masih memerlukan perlindungan commit, versi eksternal, penutupan handle dan otorisasi.

- Akses rowid langsung terkonfirmasi lewat `SEARCH p USING INTEGER PRIMARY KEY (rowid>? AND rowid<?)`. Pada 50.000 SKU Windows dengan potongan 1.024, halaman kopi 888 ms vs 175 ms baseline; maksimum per SQL 18 ms. Biaya total masih tinggi. Percobaan lanjutan membatasi bind shortlist global ke ID milik potongan yang sedang dinilai, melalui satu argumen JSON, dengan semantik ranking yang sama. Sumber `slices_local_shortlist_host.dart.txt`; salin ke entrypoint uji yang sama dan jalankan perintah probe di atas. Bukti `slices-local-shortlist-host.{log,json}`. Belum ada perubahan aplikasi.

- Shortlist per potongan memakai JSON mengembalikan ranking dan facet yang sama. Pada kopi (2.048 SKU/potongan), 537 ms vs 186 ms baseline; maksimum SQL halaman 20 ms. Perbaikan terhadap varian rowid sebelumnya praktis nol. Bukti `slices-local-shortlist-host.json`.
- Probe native terbatas membandingkan 4.096 dan 8.192 SKU/potongan, dengan lookup barcode berindeks dijadwalkan ketika page SQL aktif. Jalankan dari worktree ini: `& build/m58-closure/scheduling/broad-high/build_slices.ps1`, lalu `python -u build/m58-closure/scheduling/closure-run.py dv broad-slices` dan `python -u build/m58-closure/scheduling/closure-run.py poco broad-slices`. APK profile diverifikasi oleh `tools/test_android.ps1 -PrepareOnly`; runner membatasi pemasangan ke fixture dan memulihkan APK serta audit hash. `slices_native.dart.txt` berisi probe yang dapat dibangun ulang. Pengukuran ini bukan penerimaan scan ke keranjang atau transaksi penuh.
- **PASS kesetaraan diagnostik; FAIL kelayakan pemotongan.** Pada Poco (50.000 SKU) dan DV8910 (10.000 SKU), halaman terurut dan facet grup fixture sama. Maksimum waktu lookup yang antre di belakang SQL untuk kopi/koppi: Poco 170/218 ms (4.096) dan 231/286 ms (8.192), DV8910 676/1.130 ms dan 855/1.423 ms. Untuk kopi/koppi, durasi halaman Poco 2.352/2.987 ms dan 1.702/2.076 ms; DV8910 2.115/3.002 ms dan 1.570/2.321 ms. Halaman monolitik kopi/koppi 936/1.289 ms pada Poco dan 1.424/1.830 ms pada DV8910. Dengan facet, jalur potongan membutuhkan 2.708–4.735 ms di Poco dan 2.571–4.928 ms di DV8910. Biaya total dan waktu yang masih tertahan pada typo ARM32 menutup pendekatan ini. Lookup ini hanya probe basis data bersampel terbatas; toleransi p95 barcode ke keranjang Poco/ARM32 800/1.000 ms dan transaksi 1.000/1.200 ms tetap berlaku. Bukti `slices-native-{poco,dv}.log`: sidik jari kedua paket terlindung cocok; APK fixture semula dipulihkan dengan 1.712/1.521 sidik jari cocok.
- **PASS kesetaraan ranking; pendekatan strong-first ditunda.** Windows 50.000 SKU, median tiga sampel: kopi 189 ms baseline vs 156 ms strong + 17 ms shortlist + 21 ms weak; koppi 305 vs 249 + 17 + 38 ms; sabun lemon 180 vs 130 + 4 + 31 ms; sabun leman 173 vs 125 + 5 + 32 ms. Semua halaman hasil gabungan identik. Dua kueri tanpa typo dapat mengisi halaman Kasir dengan 25 SKU layak jual di tier <8 tanpa weak; hitungan dan facet tetap memerlukan pencocokan lengkap. Tidak cukup untuk jalur umum. Sumber `phase_breakdown_host.dart.txt`, bukti `phase-breakdown-host.{log,json}`. Reproduksi dengan menyalin sumber ke entrypoint uji Windows yang sama. Hapus entrypoint sementara setelah uji.
- **Titik lanjut.** Jalur produksi masih di baseline `f56c2bd`; tidak ada perubahan aplikasi pada checkpoint ini. Semua sumber probe, log lengkap dan JSON berada di `build/m58-closure/scheduling/broad-high/` pada worktree `C:/Users/ACER/.codex/worktrees/m58-c2/codex-kasir-kit`. Untuk runner native gunakan Python yang tersedia pada host, saat ini `C:/Users/ACER/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe`, memakai argumen tepat di atas. Jangan ulangi guard, pemotongan rowid, atau pemisahan tier tanpa hipotesis baru. Eksperimen terarah berikutnya: ukur apakah indeks istilah sintetis yang menghasilkan superset kandidat dapat mengecilkan pemindaian untuk kopi dan koppi. Buktikan kelengkapan kandidat prefix/substring/singkatan, alias SKU/grup dan shortlist typo sebelum verifikasi oleh SQL otoritatif; ukur juga kasus kandidat padat dan biaya tulis. Ini hanya kelayakan fixture, tanpa migrasi. Alternatif beberapa read tetap harus memvalidasi epoch katalog/filter, generasi dan otorisasi, hari toko dan perubahan eksternal, serta mempertahankan kursor kolasi BINARY dan facet kardinalitas tinggi. Setelah ada koreksi layak, ukur 30 sampel dengan scan berulang, checkout dan penerimaan pada fixture serta kontrol kueri ukuran. Realme tetap **BLOCKED** oleh verifikasi APK terdahulu; suite penuh, rollout dan promosi Web **NOT RUN**.

## Audit lanjutan · Jalur pencocokan ASCII

Percobaan Windows pada 50.000 SKU membandingkan SQL baseline `08d8b13`, pencocokan literal pada kolom asli, pemetaan metadata sebagai set, serta kombinasi. Keempat varian menghasilkan halaman terurut, seluruh ID/tier, dan facet grup yang identik untuk 13 kueri. Median SQL halaman dalam ms: kopi 199/89/184/62; koppi 325/105/308/95; sabun lemon 170/82/149/56; kontrol kopi 600 ml 29/29/30/28. Tiga sampel hangat, urutan A/B diputar. Data mencakup punctuation, singkatan, alias, kategori, grup aktif/arsip, Unicode, NUL, angka dan ukuran. Bukti `build/m58-closure/scheduling/continuation/matcher-ab-host.{json,log}`; percobaan fixture awal dengan kolom kategori yang salah tersimpan terpisah.

Kandidat menerapkan varian literal saja di `adaptive_product_query.dart`. Penggantian pemisah dengan spasi tidak menciptakan atau menghapus substring huruf ASCII beruntun. Untuk satu token, compact, inisial dan singkatan tetap diverifikasi dengan aturan lama setelah pemeriksaan urutan huruf. Jalur ukuran, wildcard typo, cap kandidat, urutan dan scope SQL tetap memakai kriteria sebelumnya. Varian set belum diadopsi karena memerlukan bukti jalur scope kecil dan katalog alias padat. Skema dan antrean tetap sama.

Reproduksi A/B di baseline `08d8b13`: jalankan `python build/m58-closure/scheduling/continuation/create_matcher_probe.py`, salin `matcher_ab_host.dart.txt` di folder itu ke `test/m58_matcher_ab_test.dart`, lalu `flutter test --no-pub test/m58_matcher_ab_test.dart`. Setelah selesai, bersihkan hanya enam file generated `m58_probe_{lexical,sets,combined}_{matcher,query}.dart` dan entrypoint milik probe. Kode dan data produksi tidak diperlukan oleh probe.

Uji SQLCipher profil kandidat memakai `python build/m58-closure/scheduling/continuation/create_native_probe.py`, `& build/m58-closure/scheduling/continuation/build_native.ps1`, kemudian `python -u build/m58-closure/scheduling/closure-run.py <poco|realme|dv> broad-matcher` per perangkat; Python lokal tercatat pada checkpoint sebelumnya. Harness fixture memakai katalog 50.000/10.000 SKU, 30 sampel UI dan operasi per kueri untuk kopi, koppi dan kontrol kopi 600 ml. Runner memverifikasi paket integrasi/signing/ABI dan memulihkan APK fixture. Hasil aktual menunggu runner. Penerimaan masih tertahan.

### Pencocokan alias dan kategori pada Global

Probe kedua terhadap kandidat literal memakai guard ID grup nullable dan himpunan alias/kategori yang dapat dipakai ulang pada satu pernyataan SQL. Kesetaraan keluaran mencakup fixture asli dan fixture padat dengan minimal satu alias per SKU serta kategori pada sepertiga SKU. Median halaman baseline literal/guard/set (ms): kopi 94/80/60 dan koppi 108/99/92 pada fixture pertama; kopi 143/125/96 dan koppi 186/158/148 pada fixture padat. Kontrol ukuran 31/31/30 dan 39/36/37. Bukti `metadata-ab-host.{json,log}`, generator `create_metadata_probe.py` dan entrypoint `metadata_ab_host.dart.txt` di direktori bukti. Tidak perlu mengulang uji ini untuk kandidat yang sama.

Kandidat lanjutan memakai guard grup serta set metadata hanya pada pencarian Deep tanpa scope pembatas dan dengan token ASCII yang memenuhi syarat. Kandidat tetap membatasi hasil pada SKU yang diizinkan. Tahap ini tidak menulis indeks atau memakai cache lintas snapshot. APK profil baru disiapkan melalui `& build/m58-closure/scheduling/continuation/build_native_metadata.ps1`. Jalankan `python -u build/m58-closure/scheduling/closure-run.py <poco|realme|dv> broad-metadata` sesudah fixture sebelumnya dipulihkan untuk perangkat itu. Jangan jalankan dua pemasangan bersamaan pada perangkat yang sama.

### Bukti perangkat dan eksperimen tambahan

Varian literal lulus verifikasi fungsi profil pada Poco, DV8910 dan Realme. Realme berhasil memasang APK fixture baru melalui jalur normal, sehingga blokir verifier lama tidak berulang pada artefak ini. Masing-masing kueri memproses 30 sampel per kondisi dan memeriksa SKU, 180 penjualan, 180 penerimaan, HPP, stok serta integritas. Sidik jari paket terlindung yang tersedia cocok. APK fixture semula dipulihkan dengan 1.714/1.523/699 sidik jari Poco/DV/Realme. Untuk kopi lalu koppi, p95 scan→keranjang dalam ms ialah Poco 626/879, DV 1.083/1.387, Realme 1.145/1.563. Kontrol ukuran lulus pada tiga perangkat. Bukti `native-{poco,dv,realme}.log`. Gate operasi luas/typo masih FAIL. `result=PASS` dari harness berarti asersi bisnis selesai.

Probe union kandidat berbasis indeks menahan shortlist global dan menghasilkan keluaran identik, tetapi memperlambat setiap kueri luas yang diuji. Contoh halaman koppi 92→124 ms dan varian padat 52→135 ms di Windows. Ditolak. Probe lain mematerialisasi ID dan dua skor saja, kemudian mengambil SKU cocok. Halaman koppi 92→69 ms (sparse) dan 139→90 ms (padat), tetapi halaman kueri luas lain dan facet cenderung melambat. Belum diadopsi. Bukti `candidates-ab-host.{log,json}` dan `projection-ab-host.{log,json}` serta generator bernama sama di direktori bukti.

Kandidat set lulus 40 PASS dan satu skip benchmark opt-in pada `flutter test --no-pub --machine --concurrency=3 test/m53_search_test.dart test/m583_deep_search_test.dart test/m583_search_feedback_test.dart test/m55_lan_test.dart test/m582_store_profile_test.dart`, exit 0 dan `done.success=true`. `flutter analyze --no-pub` exit 0, tanpa temuan. Log `targeted-metadata.jsonl` dan `analyze-metadata.log`. Putaran literal awal punya satu error kolom SKU fixture yang kemudian dikoreksi dan lulus uji terarah. Pada Poco, set metadata sudah menunjukkan kemunduran kopi (scan p95 857 ms vs 626 ms). Jangan promosikan berdasarkan kecepatan Windows saja. A/B SQLCipher pada proses dan fixture yang sama dipersiapkan untuk membandingkan set, guard dan materialisasi sempit dengan varian literal.

### Keputusan checkpoint dan uji proyeksi ranking

Sumber literal terverifikasi disimpan sebagai `15eb1e6e8bdf9786455924342b750fbe5b902a5f`, dengan uji khusus substring, tanda baca, inisial dan singkatan. Putaran ulang sumber ini menghasilkan 40 PASS dan 1 SKIP opt-in, tanpa FAIL, exit 0 dan `done.success=true`. Chrome juga lulus Global dan typo pada build terpisah dari SHA tersebut. Bukti `targeted-lexical-final.jsonl` dan `web-lexical-cashier.log`.

Varian set dipertahankan sebagai `metadata-source.diff`, tanpa perubahan sumber aktif dari eksperimen itu. Ketiga fixture selesai dan pulih. P95 scan kopi/koppi terukur 857/1.210 ms pada Poco, 1.038/1.503 ms pada DV dan 1.090/1.754 ms pada Realme. Query plan native set membangun beberapa subquery list dan dapat memindai shortlist lagi. A/B dalam proses yang sama memisahkan hasil ini dari perbedaan kondisi putaran. Pada Poco median halaman literal/set 745/682 ms untuk kopi dan 912/1.070 ms untuk koppi. Pada DV 956/914 ms dan 1.238/1.345 ms. `native-plan-{poco,dv}.log` memuat query plan serta kesetaraan hasil.

Probe penggunaan ulang shortlist dan guard cadangan kosong pada pernyataan yang sama mempertahankan hasil. Pada DV perbedaan median halaman kopi sekitar 43 ms atau kurang, koppi sekitar 38 ms atau kurang. Ditolak karena belum menutup defisit. Bukti `native-reuse-{poco,dv}.log`. Tidak ada perubahan pada predikat cadangan produksi. Ketiga perangkat memulihkan APK awal setelah fixture kandidat set, dan verifikasi sidik jari lulus. Percobaan tambahan juga memulihkan APK awal.

A/B proyeksi ID/ranking pada DV memberi 866 ms vs literal 956 ms untuk kopi dan 860 ms vs 1.238 ms untuk koppi. Pada Poco proyeksi memberi 902 vs 745 ms dan 766 vs 912 ms. Uji pilot membatasi proyeksi pada halaman Global Kasir tanpa scope pembatas, dengan shortlist typo aktif dan tanpa ukuran. Facet dan scope terbatas memakai bentuk SQL standar. Guard grup hanya melewati subquery pada SKU tanpa grup. Jangan adopsi tanpa bukti operasi aktual karena hasil mentah bervariasi. Sumber eksperimen `apply_projection_candidate.py` dan `build_native_projected.ps1` di folder bukti. Gunakan `python -u build/m58-closure/scheduling/closure-run.py <poco|realme|dv> broad-projected`. Pilot memakai delapan sampel per kondisi, sehingga hanya menentukan kelayakan untuk kampanye 30 sampel. Sumber terverifikasi tetap tersimpan terpisah pada `15eb1e6`.

### Pilot proyeksi dan halaman lengkap dari indeks

Pilot proyeksi menyelesaikan asersi transaksi dan pemulihan APK pada ketiga perangkat. Untuk kopi/koppi, maksimum delapan sampel scan→keranjang adalah 700/558 ms Poco, 1.002/983 ms DV8910, 1.141/1.132 ms Realme. Sampel delapan memberi p95 yang sama dengan maksimum. Realme masih melampaui ambang untuk scan dan beberapa operasi. Bukti `native-projected-{poco,dv,realme}.log`, source `projected-source.diff` dari `15eb1e6`. Windows terarah 40 PASS, 1 SKIP, exit 0 dan `done.success=true` pada varian ini.

Uji berikut memakai indeks kode, nama utuh, alias persis dan prefix untuk satu kata ASCII di Global Kasir. Halaman boleh memakai subset hanya jika tersedia satu baris tambahan dan semua baris yang dipakai berada dalam bucket layak jual. Semua tier lain berada di bawah subset tersebut. Jika syarat gagal, query lengkap berjalan dengan scope, cursor dan hari yang sama. Eksperimen juga membatasi proyeksi skor ke baris cocok. Uji terarah `test/m583_deep_search_test.dart` mencakup transisi dari hasil indeks ke fallback pada halaman lanjutan. Kesalahan kompilasi impor dan fixture untracked tercatat terpisah, lalu uji lulus. Build dan runner pilot: `& build/m58-closure/scheduling/continuation/build_native_indexed.ps1` lalu `python -u build/m58-closure/scheduling/closure-run.py <poco|realme|dv> broad-indexed`. Diff kandidat tersimpan pada `indexed-source.diff` dari `15eb1e6`.

### Hasil indeks, koreksi fallback, dan batas Realme

Pilot indeks menyelesaikan kueri kopi jauh lebih cepat. Maksimum delapan sampel scan→keranjang 314 ms pada Poco dan 347 ms pada DV8910. Fallback proyeksi yang hanya mematerialisasi baris cocok menambah beban typo pada DV8910 (maksimum scan 1.353 ms dibanding 983 ms pada pilot proyeksi sebelumnya). Hapus filter sparse, pertahankan halaman terindeks dan proyeksi ranking sempit yang sudah diukur. Pratinjau halaman terindeks tetap wajib membuktikan satu baris tambahan yang layak jual. Empat uji Deep Search lulus dengan kasus batas stok dan cursor yang berpindah ke fallback. Bukti `targeted-hybrid.jsonl`.

Realme menolak pemasangan fixture indeks universal dan fixture ARM32-only dengan `INSTALL_FAILED_VERIFICATION_FAILURE`. Kedua upaya memakai tool pengujian resmi dan verifikasi APK normal. Hash APK asli cocok sesudah penolakan. Pengaman Android tetap dipakai dan tidak ada perubahan data operasional. Kotlin/SQLCipher kandidat lain pernah lulus pada Realme, sehingga blokir ini melekat pada pemasangan artefak terkini. Bukti `native-indexed-realme.log` dan `native-indexed-arm-realme.log`.

Kandidat gabungan disimpan pada `hybrid-source.diff` dari `15eb1e6`. Jalankan `& build/m58-closure/scheduling/continuation/build_native_hybrid.ps1` lalu `python -u build/m58-closure/scheduling/closure-run.py <poco|dv> broad-hybrid` untuk 30 sampel. Tunggu pemulihan fixture sebelumnya tepat pada perangkat yang dipakai. Gate Realme pada sumber ini masih BLOCKED. Jangan promosikan atau mengulang pemasangan Realme tanpa perubahan prasyarat. Kondisi sebelumnya tidak menyatakan bahwa pengujian baru telah lulus.

## Checkpoint akhir sesi · kandidat 31a1212

`31a121266083de357bb824487cce3716052c08eb` menyimpan jalur indeks dengan syarat halaman lengkap, proyeksi ranking sempit sebagai fallback, dan uji urutan keyset ketika ada SKU kehabisan stok. Formatter, 40 uji Windows terarah dan analyzer lulus. Chrome 158 lulus pada pratinjau build dari sumber yang sama. Skema 60, peran, stok yang berwenang dan aturan cadangan pemasok tetap berlaku.

Poco dan DV8910 menyelesaikan putaran profil 30 sampel `broad-hybrid` dengan exit 0. APK fixture semula dipulihkan, 1.726/1.535 sidik jari fixture cocok, dan paket terlindung yang tersedia cocok. Realme lulus fungsi pada beberapa varian sebelumnya. Pada putaran indeks terbaru, dua APK yang telah diverifikasi ditolak Android. APK awal cocok setelah kedua penolakan. Kandidat gabungan belum diuji pada Realme. [Ledger penerimaan](M58_FINAL_ACCEPTANCE.md#kandidat-sumber-terkini).

**Titik lanjut.** Gunakan branch `codex/m58-c3` dan direktori lokal `build/m58-closure/scheduling/continuation/`. Jangan ulangi optimasi yang ditolak di atas. Pada `koppi` p95 scan melebihi batas 7,882 ms di Poco dan 40,285 ms di DV. Quick melebihi batas 5,878 dan 40,096 ms. Ukur biaya probe indeks kosong dibandingkan fallback pada koneksi dan katalog yang sama. Pertimbangkan melewati percobaan halaman indeks ketika probe prefix berindeks yang murah menunjukkan kapasitas halaman tidak tercapai. Fallback tetap wajib untuk semua tier dan SKU sah. Realme memakai jalur verifikasi resmi dan memerlukan perubahan kondisi verifier sebelum pengujian kandidat baru. Jika ada koreksi terukur, ulangi hanya cakupan yang terdampak terlebih dahulu. Regresi Windows penuh kandidat, pemasangan Owner dan promosi Web **NOT RUN**. Soak M5.5 **DEFERRED**.

## Persiapan +30 · toleransi typo dan temuan stres facet

Pada kandidat `58dd820`, pengguna menyetujui p95 850/1.100 ms hanya untuk barcode→keranjang dan Quick saat Global typo berat pada katalog besar. Data 30 sampel `31a1212` lulus dengan ambang itu. Maksimum `koppi` scan/Quick 810/817 ms Poco dan 1.041/1.044 ms DV8910. Optimasi tambahan prefix kapasitas tidak diperlukan untuk hasil itu.

Pengujian facet aktif baru memakai `catalogue_and_facets_retry.dart.txt` pada `build/m58-prepare-final/`. Pada katalog biasa, seluruh operasi lulus dan 120 overlap tercatat per perangkat. Pada DV8910 50.000 SKU, lima repetisi per operasi facet mencatat 2,56–2,73 detik. SQL Global aktif untuk kueri luas memberi scan maksimum 1,365 detik pada stress yang sama. Penundaan berasal dari fase tunggu saat facet memegang operasi baca pada koordinator. Pengukuran tidak memisahkan waktu antre dan eksekusi SQL internal secara langsung. Hasil benar, FK dan integritas lulus, 260 MiB peak RSS, tanpa kehilangan scan/duplikasi transaksi pada pengulangan. Reproduksi, tabel hasil dan batas bukti [di ledger](M58_FINAL_ACCEPTANCE.md). Realme tetap tidak tersedia. Jalur produksi yang telah diukur dipertahankan saat menyiapkan +30.

## Perangkat tersedia kembali · kandidat 1d9792a

Windows penuh lulus dengan 1.084 PASS, 0 FAIL dan 6 SKIP pada `1d9792aaf07324bffd94ff119693e98056f71577`. Runner exit 0, `done.success=true`, dan pengaman daya dilepas. Pohon runtime sama dengan `19707bb`. [Bukti Windows](M58_WINDOWS_REGRESSION.md).

Realme kembali tersedia dengan persetujuan pengguna. APK integrasi profil ARM32 +30 diterima tanpa mengubah pengaman Android. Bukti dari putaran gabungan serta pemulihan tersedia di `build/m58-prepare-final/native-realme-final.log`. Untuk mereproduksi, jalankan `& build/m58-prepare-final/build-realme-final.ps1`, lalu `python -u build/m58-closure/scheduling/closure-run.py realme realme-final-30`. Sumber probe ialah `realme-final-fixture.dart.txt`. Klasifikasi tersedia melalui `python build/m58-prepare-final/classify-realme-final.py`. Sumber fixture UI tersimpan sebagai `realme-final-ui.dart.txt` dan `run-realme-ui.ps1`. Jalankan UI hanya sesudah runner profil mengembalikan APK asli dan mencocokkan sidik jari.

Probe diagnostik facet pada DV8910 membandingkan lima bentuk SQL dalam proses yang sama, memakai prosesor ARM32 dan SQLCipher aktual. Sumber `dv-facet-plans.dart.txt`, build `& build/m58-prepare-final/build-dv-facet-plans.ps1`, eksekusi `python -u build/m58-closure/scheduling/closure-run.py dv dv-facet-plans`, bukti `build/m58-prepare-final/dv-facet-plans.log`. Probe membandingkan hasil lengkap group, variant dan size untuk `kopi`, `koppi` dan ukuran dengan hasil baseline yang persis sama. Angka SQL mentah hanya untuk pemilihan hipotesis. Jangan ulangi pemotongan rowid atau indeks kandidat umum tanpa bukti baru. Belum ada perubahan produksi. Rollout Poco, merge dan promosi Web **NOT RUN**.

DV8910 menyelesaikan A/B dengan exit 0 dan 1.541 sidik jari fixture cocok setelah pemulihan. Seluruh hasil facet identik. Dua pengukuran hangat per kombinasi memberi 2,495–2,538 detik untuk SQL facet `kopi` baseline dan 2,626–2,689 detik untuk `koppi`. Scan tabel terbaik masih 2,361 dan 2,515 detik, sebelum biaya operasi bisnis. Penghapusan join ulang dan materialisasi shortlist hanya mengubah puluhan milidetik. Tidak ada varian yang diadopsi. Kontrol ukuran 1,064–1,243 detik. Rencana eksekusi menunjukkan pemindaian katalog terpisah untuk shortlist dan keanggotaan. Probe tahap `dv-facet-stages.dart.txt` memisahkan biaya relatif eligibility, shortlist, count hasil, dan agregasi grup; estimasi tiap tahap memakai rencana eksekusi tersendiri. Untuk mereproduksi, jalankan `& build/m58-prepare-final/build-dv-facet-stages.ps1` lalu `python -u build/m58-closure/scheduling/closure-run.py dv dv-facet-stages`.

Probe tahap berikutnya lulus, exit 0 dan 1.543 sidik jari fixture cocok setelah pemulihan. Tiga pengukuran hangat per kueri menunjukkan biaya terbesar sudah ada saat menghitung keanggotaan hasil, sebelum pengelompokan facet.

| DV8910 · 50.000 SKU | Eligibility, batas bawah | Shortlist saja | Hitung hasil | Facet grup |
| --- | ---: | ---: | ---: | ---: |
| `kopi` | 899 ms | 883–885 ms | 2.406–2.437 ms | 2.502–2.509 ms |
| `koppi` | 894–900 ms | 888–892 ms | 2.611–2.627 ms | 2.637–2.699 ms |

Facet menjumlah tepat 11.364 dan 240 SKU, sama dengan hitungan hasil. Cakupan eligible 45.455, shortlist global 240 untuk tiap kueri. Tabel mengukur durasi tiap pernyataan secara terpisah. Waktu antrean sudah dicatat dalam putaran operasi sebelumnya. Bukti `build/m58-prepare-final/dv-facet-stages.log`. Langkah lanjutan perlu menekan biaya penentuan SKU yang cocok atau membatasi waktu setiap pembacaan tanpa mengubah shortlist global, epoch katalog/filter, scope dan otorisasi. Uji di SQLCipher ARM32 terlebih dahulu, kemudian ukur lagi scan, checkout dan penerimaan selama facet aktif. Jangan ulangi varian join, scan tabel atau materialisasi yang sudah terukur di atas.

Pada Realme dengan katalog 10.000 SKU, `kopi` lulus dalam 30 sampel per kondisi, dengan p95 scan/checkout/penerimaan/Quick/Scoped berbeban 614/870/813/536/567 ms. Facet grup aktif mencatat scan/checkout/penerimaan 895/1.053/973 ms dan 120 operasi tumpang tindih terkonfirmasi. Untuk `koppi`, UI p95 1.674 ms lulus ambang 2.000 ms. Operasi Global aktif **FAIL**, dengan p95 1.625/1.827/1.696/1.605/1.514 ms menurut urutan yang sama. Bahkan batas 1.100 ms khusus typo berat untuk scan dan Quick terlampaui. Tidak ada sampel operasi ≥2 detik pada kedua kueri. Ketepatan SKU, jumlah transaksi, stok, nilai persediaan, FK dan integritas lulus. Bukti dari putaran gabungan tersedia di `build/m58-prepare-final/native-realme-final.partial.json`.

### Koreksi UI Realme dan batas verifikasi

Fixture UI +30 pada `1d9792a` menghasilkan 7 PASS dan 1 FAIL. Uji edit massal menjalankan seluruh asersi fakta, tetapi Flutter melaporkan overflow horizontal 19 px saat isi dropdown dibatasi 204 px. Koreksi `51715afed45273ed193cb03f36a0d3fe0bcfa7a9` mengatur lebar dropdown dan tampilan hint. Uji ulang kasus yang sama pada Realme lulus, exit 0, dan 721 sidik jari fixture cocok sesudah pemulihan. Windows terarah 23 PASS dan analyzer bersih. Bukti `build/m58-prepare-final/native-realme-{final-ui,narrow-bulk}.log` dan `narrow-bulk-targeted.jsonl`. Cakupan kode hanya widget edit massal. Suite Windows penuh tetap terikat pada `1d9792a` sampai putaran akhir berikutnya.

Putaran Realme gabungan mencapai batas 1.000 detik. APK asli kembali, 705 sidik jari cocok. Kontrol ukuran dan alias 10.000 SKU dipisahkan agar kasus yang berhasil tidak diulang. Untuk mereproduksi dari worktree integrasi, jalankan `& build/m58-prepare-final/build-realme-final-tail.ps1 -Indices '2:3'` kemudian `python -u build/m58-closure/scheduling/closure-run.py realme realme-final-tail`. Kontrol ukuran dan alias selesai dengan penanda fixture PASS, exit 0 dan 722 sidik jari cocok sesudah pemulihan. Kueri ukuran lulus, dengan p95 UI 823 ms dan operasi berbeban 785–952 ms. Alias melampaui batas UI 2.000 ms dengan p95 2.023 ms dan maksimum 2.172 ms. P95 layanan alias 2.019 ms dan umpan balik 175 ms. Bukti `native-realme-final-tail.log` dan `native-realme-final.metrics.json`. Ulangi kasus gagal sesudah tersedia kandidat koreksi terukur.

**Titik lanjut.** Sumber aplikasi `51715af` pada `codex/m58-c3` memuat satu koreksi visual. Perilaku pencarian hasil pembanding tetap terkait dengan `1d9792a`. Untuk kandidat performa berikutnya, ukur pernyataan yang menentukan keanggotaan dan uji pengurangan kerja yang mempertahankan seluruh tier, alias, ranking, shortlisting typo global, scope dan snapshot. Jika prototipe memerlukan beberapa pembacaan, buktikan validasi revisi, generasi dan otorisasi sebelum dan sesudah pembacaan, serta pengaruhnya terhadap restore dan penutupan. Kemudian verifikasi operasi berbeban Realme dan DV8910 dengan fixture local pada `build/m58-prepare-final/` dari worktree integrasi. Tutup cakupan UI yang masih tercatat pada [audit](M58_CONTINUATION_AUDIT.md). Jalankan suite Windows penuh dan bangun ulang artefak distribusi pada sumber akhir. Integrasi main, pemasangan Owner dan Web standar tetap menunggu seluruh gate. Soak M5.5 tetap dijeda.
