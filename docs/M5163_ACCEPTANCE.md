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
hidup dan Undo mencatat 17 lulus. Pengukuran Android masih berlangsung.
