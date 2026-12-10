# Eskalasi kinerja Global Deep Search M5.8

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
