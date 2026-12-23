# M5.15.5 · Investor, Kemitraan & Pembagian Keuntungan

**OPEN.** Dasar `6d7d7c1`, versi mandiri `0.5.15+70 / V81`.
Kandidat `0.5.15+71 / V82` memakai migrasi aditif.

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
| DV8910 / AX810 / DV8947-KIX | Verifikasi paket integrasi sedang berjalan. |
| Realme C11 | Verifikasi paket integrasi sedang berjalan. |
| Poco F6 | Uji mencapai pemilih PDF/CSV setelah pemeriksaan keuangan dan restore. Percobaan belum lulus karena penulisan CSV dimulai sebelum jendela fixture kembali fokus. |
| Mandiri Poco F6 | +70/V81. APK +71 lolos pemeriksaan paket, versi, sertifikat, ABI dan alignment sebelum pemasangan. Pembaruan final mengikuti penutupan. [Bukti APK](evidence/m5155/standalone-apk.json). |
