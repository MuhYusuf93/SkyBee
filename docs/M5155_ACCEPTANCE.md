# M5.15.5 · Investor, Kemitraan & Pembagian Keuntungan

**CLOSED pada 24 Desember 2026.** Dasar `6d7d7c1`. Rilis
`0.5.15+71 / V82` memakai migrasi aditif dari `0.5.15+70 / V81`.

| Peristiwa | Fakta sumber dan dampak |
| --- | --- |
| Setoran dan pengembalian aktual | Sumber manual yang disegel dengan tautan peserta. Mutasi dana dan pasangan modal tercatat sekali. Sesi serta denominasi laci mengikuti kebijakan yang berlaku. |
| Alokasi fakta modal lama | Atribusi dari sumber setoran manual yang didukung. Sisa sumber tetap tersedia dan pembalikan sumber dengan tautan aktif ditolak. Saldo awal umum dan prive tidak otomatis dianggap modal individual. |
| Kesepakatan | Versi bertanggal dari struktur kepemilikan dan hak bagi hasil yang independen. Basis kepemilikan dari modal memerlukan pilihan dan verifikasi. |
| Simulasi | Pembagian tepat dengan sisa terbesar dan tie-break ID peserta. Jumlah yang ditahan tetap di usaha. Tidak ada posting atau kewajiban sebelum penetapan. |
| Penetapan | Keputusan efektif satu kali untuk periode/sumber yang diperiksa, dengan alokasi dan versi tercatat. Jurnal menambahkan kewajiban dan distribusi ekuitas. |
| Pembayaran | Pergerakan dana aktual mengurangi kewajiban sampai batas hak. Pembalikan pembayaran memerlukan pergerakan balik yang nyata. Penetapan baru dapat dibalik setelah semua pembayaran efektif diselesaikan. |
| Laporan | Total cutoff, fakta periode, identitas sumber dan status cakupan dibedakan. Laporan individual menyaring sejak kueri dan tidak menyertakan bukti pribadi atau angka peserta lain. |

Opsi aktif secara bawaan pada Operasional Lanjutan dan Custom. Pencarian
ID/EN membuka pengaturan yang sama. Pengelolaan merupakan pekerjaan
Pemilik. Tidak ada langkah onboarding wajib atau akses investor terpisah.
Data tidak menyatakan kepemilikan legal atau hasil yang secara hukum boleh dibagi.

## Gerbang

| Lingkungan | Status |
| --- | --- |
| Windows | Dua uji baru, dua regresi laporan M5.15.3 dan satu regresi analitik M5.15.4 lulus pada sumber aplikasi `20e375d`. Analisis statis bersih. [Bukti](evidence/m5155/host.json). |
| Chromium | Migrasi V81→V82, pemulihan workspace sintetis, laporan individual, PDF/CSV dan isolasi fakta lulus. Tidak ada deployment Web. [Bukti](evidence/m5155/chromium.json). |
| DV8910 / AX810 / DV8947-KIX | **LULUS**. Migrasi, buka ulang database, restore sederhana dan aman, tampilan, otorisasi, serta baca balik PDF/CSV setelah dua konfirmasi Pemilik pada MiXplorer. Nilai stay-awake tetap sama. [Bukti](evidence/m5155/dv8910.json). |
| Realme C11 | **LULUS**. Migrasi, buka ulang database, restore sederhana dan aman, tampilan, otorisasi, serta baca balik pemilih PDF/CSV. [Bukti](evidence/m5155/realme-c11.json). |
| Poco F6 | **LULUS**. Migrasi, buka ulang database, restore sederhana dan aman, tampilan, otorisasi, serta baca balik pemilih PDF/CSV. Percobaan ulang menunggu jendela fixture kembali fokus setelah pemilih Android. Sidik jari paket biasa dan mandiri cocok. [Bukti](evidence/m5155/poco-f6.json). |
| Mandiri Poco F6 | **LULUS**. Satu pembaruan in-place setelah penutupan ke +71/V82. Checkpoint terenkripsi, paket, sertifikat, UID, data, startup, migrasi dan navigasi Investor & Kemitraan terverifikasi. [Bukti APK](evidence/m5155/standalone-apk.json) · [Bukti pemasangan](evidence/m5155/poco-rollout.json). |

Pada Poco F6, Pemilik memakai preset Berkembang dan membuka Investor &
Kemitraan dari Pengaturan Investor & Kemitraan melalui Pencarian Cepat.
Layar menampilkan prasyarat aktivasi Keuangan dan opsi toko. Verifikasi
dilakukan tanpa mengubah pengaturan atau mencatat transaksi di toko.

Fixture menggunakan empat peran. Rp100 juta modal lama dialokasikan
Rp50 juta, Rp30 juta, dan Rp20 juta tanpa posting baru. Kepemilikan
50/30/20 dan hak bagi hasil 60/25/15 diuji sebagai versi terpisah. Dari
Rp10 juta yang disetujui, Rp3 juta ditahan dan Rp7 juta ditetapkan sebagai
Rp4,2 juta, Rp1,75 juta, dan Rp1,05 juta. Pada penetapan Rp3 juta yang
terpisah, pembayaran Rp1 juta menyisakan Rp2 juta. Pembayaran Rp2 juta
berikutnya melunasinya. Uji juga meliputi pembalikan sah dan pembayaran
kembali. Setelah setoran serta pengembalian aktual, modal tercatat bersih
Rp109 juta. Ekspor individual memuat modal Rp39 juta dan kewajiban belum
dibayar Rp1,75 juta, dengan identitas dan angka peserta terkait saja.

| Perangkat | Simulasi | Penetapan | Pembayaran | Enam laporan | Restore sederhana / aman |
| --- | ---: | ---: | ---: | ---: | ---: |
| DV8910 | 231 ms | 2.970 ms | 2.855 ms | 408 ms | 49.957 / 51.192 ms |
| Realme C11 | 260 ms | 3.550 ms | 3.314 ms | 424 ms | 59.378 / 60.928 ms |
| Poco F6 | 84 ms | 1.470 ms | 1.205 ms | 251 ms | 24.877 / 25.569 ms |

Durasi berasal dari satu eksekusi fixture per perangkat. Lingkup regresi
baru meliputi laporan keuangan, analitik/ekspor, migrasi dan arsip yang
menggunakan jalur terdampak. Bukti penerimaan lama untuk fitur lain tetap
berlaku. Printer, scanner, promo, loyalitas dan foto produk tidak termasuk
uji ini karena jalurnya tidak terdampak.
