# M5.16.3 · Arsitektur, lokalisasi dan kinerja · OPEN

`main` dan `origin/main` mulai dari `f9ccb1b`. Sumber produksi pembanding
`14b3781` menghasilkan `0.5.16+76 / V84`. Penerimaan M5.16.1 dan M5.16.2
tetap CLOSED. M5.16 tetap OPEN dan M5.16.4 belum dimulai.

| Tahap | Baseline dan risiko | Batas kerja dan pemeriksaan |
| --- | --- | --- |
| A · Lokalisasi | 3.448 pesan ID/EN, 27 API berparameter, 3.704 baris dispatcher dan 40 switch. Sebagian cabang berkunci benar tidak dapat dijangkau. | ARB dan API Flutter tetap sumber. Hasil generator dibagi kecil. Periksa semua getter, parameter, reason historis, duplikat, stale-output, regresi ID/EN dan JIT/AOT. |
| B · Domain dan skema | Fasad persediaan mempunyai 14 `part`. Dokumen impor, opname, penerimaan dan retur pemasok berbagi akses transaksi dan penulisan stok. | Pindahkan kepemilikan dokumen secara bertahap, pakai executor transaksi pemanggil. Bandingkan fakta dan definisi skema sebelum/sesudah. |
| C · Presentasi | Kasir dan form produk memiliki state lokal besar. Pemisahan kontrol dapat memengaruhi fokus, pengisian awal dan penyimpanan input. | Ukur rebuild. Pertahankan lifecycle pengendali, validasi, fokus, overlay, scroll, Undo dan peran. |
| D–E · Lease/progres | Koordinator memiliki FIFO, gate lintas proses, generasi penggantian dan pengukur waktu lease. Penyimpanan lambat dan backup memiliki sinyal terpisah. | Ukur fase yang benar. Kurangi kerja di lease setelah ada bukti, pertahankan deadline, snapshot dan recovery. |
| F · Data besar | Preview impor membaca ulang seluruh sumber per halaman. Laporan memakai agregasi eksak dan loyalitas membaca riwayat berhalaman. | Ukur 100/1.000/5.000/10.001 SKU dan pertumbuhan riwayat. Uji duplikat lintas halaman, revisi, replay dan konservasi hasil. |
| G · Penerimaan | Baseline overlap profil SQLCipher +76 memakai 10.001 SKU, dua pemanasan dan 20 sampel transaksi. | Ulangi beban setara dan regresi yang terdampak pada Windows, Chromium dan tiga perangkat. APK mandiri hanya dipasang setelah penerimaan. |

[Pembanding +76](M5162_FINAL_REFINEMENT.md) · [Bukti mentah +76](evidence/m5162-final).

## A · Karakterisasi dan lokalisasi

Uji exhaustif awal menemukan 63 getter tanpa hasil terjemahan di setiap
bahasa. Penyebabnya mencakup cabang yang tidak terjangkau serta getter
yang belum ditautkan. Lima label/error yang sudah dipakai belum memiliki
entri katalog, sehingga entri ID/EN ditambahkan. Versi kandidat +77 tetap
V84. Keluaran generator mencakup 3.426 getter dan memisahkan 27 metode
berparameter. Pengujian host ID/EN, pencarian pengaturan, akses PIN, locale
hidup dan Undo mencatat 17 lulus pada tahap A.


### Karakterisasi Android tahap A

| Perangkat | Mode | p95 ID, ms | p95 EN, ms | Ketidakcocokan 12 getter ID/EN |
| --- | --- | ---: | ---: | ---: |
| DV8910 / AX810 / DV8947-KIX | debug | 83.04 → 17.57 | 66.83 → 17.16 | 10 → 0 |
| DV8910 / AX810 / DV8947-KIX | profile | 34.20 → 7.65 | 31.45 → 6.56 | 10 → 0 |
| Realme C11 | debug | 70.70 → 19.32 | 68.87 → 19.35 | 10 → 0 |
| Realme C11 | profile | 38.62 → 14.24 | 37.22 → 6.72 | 10 → 0 |
| Poco F6 | debug | 25.05 → 4.30 | 17.14 → 3.43 | 10 → 0 |
| Poco F6 | profile | 4.35 → 0.80 | 4.02 → 0.73 | 10 → 0 |

Pembanding menggunakan sumber `f9ccb1b`, dengan fixture yang sama dan 2
pemanasan serta 20 sampel per bahasa. Satu sampel berisi 4.800 pemanggilan.
p95 mengambil observasi ke-19 dari 20 yang diurutkan. Pengukuran
`mounted_idUs` dan `mounted_enUs` merupakan waktu kumulatif di dalam
fixture untuk mount MaterialApp dan locale switch. Metrik itu tidak
mengukur startup aplikasi mandiri. Pengukuran awal dan semua sampel
disimpan di [bukti mentah](evidence/m5163). Pada Poco F6 runner membuktikan
berkas dan identitas dua paket terlindungi tetap cocok sebelum/sesudah.

## B · Kepemilikan domain dan skema

| Alur | Sebelum | Pemilik baru dan batas transaksi |
| --- | --- | --- |
| Impor | Ekstensi dengan akses privat langsung ke inventori | `CatalogImportService` memiliki rencana, pratinjau, posting kelompok dan receipt idempotensi. `CatalogInventoryWrites` meneruskan executor ke kebijakan pencatatan produk. |
| Opname | Draf, vektor dan posting menjadi bagian pustaka inventori | `StocktakeService` memiliki sesi, observasi, sebab selisih dan finalisasi. Operasi stok kanonis dipanggil lewat port dengan executor yang sama. |
| Penerimaan | Draf, LAN, pencatatan dan reversal berbagi ruang privat | `ReceiptDraftService` memiliki siklus draf, posting lokal/LAN, pembiayaan dan reversal dokumen. Penulisan stok, HPP, histori biaya dan pembiayaan tetap memakai implementasi kanonis. |
| Retur pemasok | Eligibilitas, reservasi dan posting berbagi ruang privat | `SupplierReturnService` memiliki eligibilitas sumber, reservasi draf, kredit/pengembalian dan reversal. Alur persiapan pengiriman memakai dokumen dan kontrak terpisah yang sudah ada. |

```text
Sebelum
Pemanggil → InventoryService dan seluruh ekstensi → akses privat bersama

Sesudah
Pemanggil → fasad InventoryService → layanan dokumen → InventoryTransactions
                                                          |
                                                          v
                                   executor yang sama → port pencatatan kanonis
```

`InventoryTransactions` menjaga otorisasi sebelum/sesudah SQL, generasi
sesi, validasi maksud dan peristiwa perubahan persediaan. Fasad menyediakan
signature lama selama perpindahan. Kelompok/satuan mempertahankan CAS
produk dan konfigurasi historis. `FinanceService` dan `ManagementService`
tetap menjadi pemilik kontrak pencatatan serta otorisasi. Audit arsitektur
mempertahankan modul terkait yang telah mempunyai batas transaksi; pemisahan
yang hanya memindahkan SQL atau menggandakan aturan tidak diperlukan.

DDL V25/V26/V55 dipindahkan ke modul ukuran/gudang dan Gudang LAN. Urutan
dispatch dan teks SQL tetap. V84 tetap menjadi versi skema. Suite host
lintas domain mencatat 88 lulus, termasuk V83 berisi data, migrasi gagal dan
retry, LAN response-loss/replay, penerimaan, opname, retur pemasok dan impor.
Uji langsung menyuntikkan kegagalan pada finalisasi draf setelah penulisan
stok dan membuktikan rollback, replay yang sama lewat fasad, izin ditolak
serta kecocokan objek SQLite antara pembuatan awal dan jalur bertahap.

## C–E · Tampilan, lease dan status operasi

Kasir memiliki langganan tahap rute, pencarian, keranjang dan aksi Bayar
yang terpisah. Tombol Bayar memakai proyeksi terkait total dan guard. Baris
produk memiliki kunci stabil; pemilihan anggota, kotak harga dan
promo tetap menerima konteks kutipan yang sama. Form Produk memakai widget
atribut ukuran dan unit yang menerima controller dan callback dari form.
Lifecycle fokus, scroll, input belum disimpan dan validasi tetap milik
form induk. Uji tahap arsitektur mencatat 19 lulus termasuk layout ID/EN,
harga diterima, pencarian grup dan lebar layar kecil dengan teks 2x.

FIFO dan gate asli tetap dipakai. Telemetri opt-in memisahkan antrian
di dalam proses, akses gate, kepemilikan executor, kedalaman saat masuk
dan penolakan karena generasi. Waktu dalam gate mencakup open/SQL dan
penutupan yang diperlukan. Callback akuisisi Checkout berasal dari
koordinator setelah cek generasi. Sekitar 400 ms tetap menjadi jeda
tampilan; status membedakan penyiapan keranjang, menunggu database/backup,
menyimpan masukan pembayaran, validasi, commit dan pemeriksaan hasil asal.
Penerimaan, opname, impor dan ekspor memakai indikator tertunda yang
hapus saat berakhir atau layar ditutup. Pembatalan/guard berfungsi segera.
Impor menyebut baris yang ditangani dan jumlah tersimpan berdasarkan
callback sesudah commit.

## F · Jalur data besar

Sesi layar Transfer Katalog menyimpan satu indeks dari sumber immutable,
header, urutan pemetaan dan aturan normalisasi yang relevan. Referensi
sumber berperan sebagai identitas sepanjang satu hasil decode; mengganti
sumber menghasilkan identitas baru. Posisi dan tanda duplikat memerlukan
lima byte per baris sumber. Peta kerja dibuang setelah indeks terbentuk.
Preview halaman berikut mematerialisasi paling banyak 100 baris, memeriksa
ulang otorisasi dan revisi SQL, serta membaca ulang status commit. Uji 10.000
baris memeriksa duplikat pada halaman pertama/terakhir, identitas input
yang berubah, pemetaan ulang dan rencana lama yang harus ditolak.

XLSX menulis satu baris XML lengkap per panggilan sink dengan koordinat
kolom yang dipakai ulang. Query, snapshot, urutan output, teks dan tipe
kolom tetap sama. CSV mempertahankan neutralisasi formula dan batas Web.
Loyalitas memakai keyset yang sama dan halaman lanjutan 400 setelah
halaman pertama penuh (200), dengan kunci hari lokal integer. Penyimpanan
status tier dan invalidasi mengikuti model yang sudah ada. Skema baru
untuk cache tidak diperlukan.

## G · Penerimaan kandidat

Kandidat `0.5.16+77 / V84` sedang diuji melalui paket fixture yang terisolasi.
Status tetap OPEN selama gerbang perlu diselesaikan. Paket mandiri
terverifikasi terakhir adalah +76/V84.
