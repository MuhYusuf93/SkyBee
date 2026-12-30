# Panduan UI/UX SkyBee

Gunakan panduan ini untuk merancang, mengubah, dan menerima UI sejak M5.6.1. Berlaku untuk semua peran, preset, build operasional dan alur normal paket mandiri, termasuk pekerjaan M5.18.

## Warna dan komponen

Gunakan `kasirTheme` ([tema aplikasi](../lib/app/theme.dart)) dan `Theme.of(context).colorScheme` untuk kontrol dan permukaan. Gunakan `SkyBeeColors.of(context)` ([role semantik](../lib/app/skybee_colors.dart)) untuk status dan grafik. Pertahankan warna file cetak, PDF, label, logo, foto, kode pindai dan ekspor sesuai kontrak outputnya.

| Peran | Terang | Gelap |
| --- | --- | --- |
| Latar halaman | `#E8EDF2` | `#10161D` |
| Permukaan rendah dan field | `#F8FAFC` | `#1A232D` |
| Kartu dan permukaan standar | `#FFFFFF` | `#202A35` |
| Dialog dan permukaan tinggi | `#EFF3F7` | `#283441` |
| Permukaan tertinggi | `#E3E9EF` | `#303C49` |
| Teks utama | `#14212B` | `#F1F5F9` |
| Teks pendukung | `#465465` | `#BECBD8` |
| Batas kontrol | `#687785` | `#8899AB` |
| Pemisah dekoratif | `#CBD5DF` | `#3E4B58` |

| Palet | Terang primer / teks / terpilih | Gelap primer / teks / terpilih |
| --- | --- | --- |
| Emerald | `#146149` / `#FFFFFF` / `#E5F5EA` | `#79D9B1` / `#082D21` / `#254538` |
| Ocean Blue | `#1759A6` / `#FFFFFF` / `#E7F1FF` | `#8CC1FF` / `#082B52` / `#233F60` |
| Royal Indigo | `#5146A8` / `#FFFFFF` / `#EEECFF` | `#B7B3FF` / `#24194F` / `#3C3662` |
| Golden Honey | `#875015` / `#FFFFFF` / `#FFF2DB` | `#F2C17B` / `#392307` / `#493A2D` |
| Plum | `#863D70` / `#FFFFFF` / `#F8E9F3` | `#EAB2DA` / `#482039` / `#4D3448` |

| Status | Terang teks / permukaan | Gelap teks / permukaan | Contoh |
| --- | --- | --- | --- |
| Berhasil | `#17633A` / `#E5F5EA` | `#8AE3A9` / `#183729` | Penjualan tersimpan, absensi tercatat |
| Perlu perhatian | `#825100` / `#FFF1CF` | `#FFD17A` / `#3F301A` | Modal parsial, stok menipis |
| Gagal atau berbahaya | `#B4232D` / `#FDE8EB` | `#FFADB3` / `#432229` | Muat gagal, hapus permanen |
| Informasi | `#1B5792` / `#E7F1FF` | `#9BC7FF` / `#1D324B` | Status pemulihan, proses terjadwal |
| Netral | `#465465` / `#E8EDF2` | `#BECBD8` / `#303C49` | Arsip, penjualan dibatalkan |

- Terangkan arti dengan label dan, bila membantu, ikon. Contohnya `SkyBeeStatus(label: pesan, colors: SkyBeeColors.of(context).warning, icon: Icons.warning_amber)`. Pengeluaran dan nilai negatif mengikuti arti bisnis. Arah terhadap sumbu, posisi dan angka membantu membaca grafik.
- Grafik memakai deret `SkyBeeColors.chart`, pemisah antarsegmen bila berdampingan, dan label atau tabel nilai yang dapat dibaca. Pertahankan makna grafik pada setiap palet termasuk saat seri berulang.
- Gunakan `FilledButton` untuk tindakan utama, `OutlinedButton` untuk tindakan sekunder yang perlu terlihat dan `TextButton` untuk Batal, Tutup dan aksi ringan. Untuk konfirmasi destruktif nyata, gunakan `destructiveButtonStyle` pada `FilledButton` serta jelaskan dampaknya sebelum menekan tombol. Tombol reset dan hapus permanen memakai pasangan `error`/`onError`.
- Teks umum ditargetkan minimal 4,5:1, teks besar yang memenuhi kriteria 3:1, serta batas kontrol, fokus dan informasi grafis penting 3:1 terhadap permukaan yang bersebelahan. Ukur hasil komposit untuk warna beropacity. Gunakan pemisah halus untuk kelompok noninteraktif dan border kontrol yang lebih tegas. Mode Backup Sederhana mempertahankan latar peringatan merah serta umpan balik getar sesuai pilihan pengguna. [Kontras teks WCAG 2.2](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html) · [Kontras nonteks WCAG 2.2](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html).

## Hierarki, tata letak dan aksesibilitas

- Gunakan `textTheme` untuk judul, nilai utama, body, label dan keterangan. Body dasar 16 sp dan target sentuh umum minimal 48 logical px. Gunakan angka tabular pada kolom dan metrik yang perlu dibandingkan. Pertahankan `TextScaler` sistem dan faktor font aplikasi.
- Gunakan jarak 8–12 untuk hubungan dekat, 16 untuk padding utama, dan 20–24 antarbagian. Utamakan permukaan dan jarak untuk pemisahan. Layar padat seperti Kasir menjaga ruang untuk pencarian, kuantitas, total dan Bayar. Gunakan kolom yang membungkus, `Wrap`, atau scroll jika label panjang, keyboard atau pembesaran mempersempit ruang.
- Jaga urutan fokus sejalan dengan urutan kerja. Beri tooltip bermakna pada tombol ikon, status terpilih atau heading dengan semantik yang sesuai, dan pengumuman seperlunya dengan `liveRegion`. Periksa kontras indikator fokus serta tombol yang dinonaktifkan. Jelaskan prasyarat tindakan ketika diperlukan.
- Gunakan dialog bergulir untuk konsekuensi yang panjang. Letakkan aksi utama dalam jangkauan di layar kecil, termasuk ketika keyboard aktif. **TalkBack fisik DEFERRED** atas keputusan Pemilik. Jangan meminta atau mengubah aktivasi maupun konfigurasinya pada perangkat, termasuk lewat ADB. Pemilik akan menentukan pekerjaan khusus dan waktunya belum ditentukan. Tetap uji semantik, fokus, target sentuh, kontras dan navigasi secara otomatis serta jalankan pengujian UI perangkat yang berlaku.

## Bahasa dan state

- Gunakan katalog ID/EN dan istilah bisnis yang sudah dipakai toko, seperti Kasbon, Stok dan Barang. Gunakan kata kerja yang menerangkan tindakan dan kalimat alami di masing-masing bahasa. Tampilkan akibat bagi pengguna dan jalan pemulihan yang benar-benar tersedia. Jangan menampilkan detail exception, nama service, istilah fixture atau data sintetis di alur normal.
- Tampilkan syarat, konsekuensi, dan pertanyaan yang harus dipahami sebelum bertindak langsung di halaman. Gunakan tombol informasi berlabel untuk definisi atau detail opsional. Tempatkan penjelasan irreversible dalam konfirmasi dan validasi di dekat field. Hindari mengulang label dan konsekuensi di beberapa tempat.
- Gunakan skeleton bentuk daftar hanya untuk menunggu daftar awal yang memang membutuhkan waktu. Pertahankan data yang masih sah saat memuat halaman berikutnya. Gunakan indikator ringan saat pencarian, progres tahap atau progres terukur pada pekerjaan berkas, serta umpan balik singkat di tombol saat simpan. Laporkan kegagalan secara jujur dan perlihatkan tindakan berikutnya jika aman.
- Bedakan kosong awal, nol hasil setelah filter, belum dikonfigurasi, data gagal dimuat, dan status parsial. Pertahankan isian saat gagal. Cegah submit ganda sebelum operasi mulai dan gunakan kontrak idempotensi yang sudah ada. Hindari meminta pengguna mengulangi pembayaran sebelum hasil sebelumnya diketahui. Keberhasilan rutin memakai status atau snackbar dan tidak menghalangi transaksi berikutnya.
- Gunakan `LoadFailure` untuk kegagalan baca yang dapat ditindaklanjuti. Coba lagi mengulang pembacaan yang gagal dengan filter dan kursor yang sama. Muat ulang memulai pembacaan baru dari halaman pertama. Untuk sumber yang hilang atau rujukan usang, arahkan kembali ke daftar atau muat ulang konteks yang sah. Konfirmasi pembalikan memakai kata kerja spesifik, menyebut akibat bisnis, dan mempertahankan alasan serta otorisasi.

## Tampilan dan kesetaraan paket

Rute Pemilik adalah **Pengelolaan → Pengaturan toko → Perangkat & Tampilan → Tampilan → Palet warna**. Pintasan Kasir, menu bahasa ID/EN yang mendukungnya, dan ikon palet Gudang LAN menuju editor perangkat yang sama. Mode Tampilan memiliki Terang, Gelap, Ikuti sistem, dan Otomatis berdasarkan waktu. Emerald digunakan saat instalasi baru dan untuk preferensi lama tanpa palet yang dikenali. Jadwal memakai zona toko dan pilihan palet terpisah dari mode. Pratinjau mengikuti draft. Kembali sebelum menekan Simpan membuang draft.

Palet, mode, jadwal dan font tetap memakai preferensi perangkat atau origin/profil browser. Perubahan tampilan tidak memberi hak toko. Data toko, sinkronisasi LAN, pemulihan cadangan dan berkas output memakai kontrak masing-masing. Periksa startup, autentikasi, form aktif, dialog dan posisi navigasi saat mengganti tampilan.

Paket `.skybee` memakai antarmuka normal yang sama dengan paket operasional. Dokumentasi sintetis hanya tampil pada build dokumentasi yang mengaktifkan `KASIR_SKYBEE_DOCUMENTATION_SAMPLES=true` serta lolos verifikasi identitas debug `.skybee`. Uji otomatis, data simulasi serta kegagalan yang dipaksakan memakai fixture terisolasi. Jalur handoff dan pemeriksaan paket mandiri mengikuti [aturan proyek](../AGENTS.md).

## Gerbang penerimaan

1. Catat komponen bersama yang digunakan dan rute, peran, preset, mode, bahasa serta state yang terdampak. Uji variasi yang mewakili risiko, termasuk seluruh kombinasi untuk perubahan token global.
2. Sertakan uji otomatis yang bisa diulang untuk kontras, layout, semantik, lokalisasi, interaksi dan regresi yang terdampak. Gunakan tampilan aktual dan matriks perangkat wajib sesuai dampak. Catat hasil lulus, gagal, belum diuji dan pengecualian secara terpisah.
3. Dokumentasikan alasan, dampak serta bukti setiap penyimpangan. Pemilik memutuskan penyimpangan yang material. Cantumkan bagian **Kepatuhan UI/UX** dalam penerimaan. Bukti teknis lama dapat dipakai bila kontrak dan dependensinya masih sama.
4. Pertahankan status OPEN bila persyaratan wajib belum lulus. Untuk perubahan dokumentasi atau backend tanpa dampak UI, catat alasan pengujian visual tambahan tidak diperlukan.
