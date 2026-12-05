# SkyBee Kasir — Filter Kasir, dokumentasi seluruh alur, dan pengaturan tampilan

Gunakan instruksi ini setelah pengujian multi-device M5.5, termasuk full-shift test, selesai. Kerjakan implementasi dan verifikasinya sampai handoff untuk persiapan desain UI/UX. Aku akan mengambil screenshot menu sendiri, lalu mengirim screenshot dan dokumen alur kepada ChatGPT serta Gemini untuk membandingkan usulan desain. Desain final akan dipilih kemudian, termasuk kemungkinan revisi dariku.

## 1. Mulai dari keadaan repo aktual

- Baca AGENTS.md dan instruksi lokal yang berlaku. Periksa Git/worktree, lalu bagian aktif docs/CURRENT_HANDOFF.md, docs/STATUS.md, docs/PLAN.md, dan laporan/matriks acceptance M5.5. Baca bagian relevan SPEC, ARCHITECTURE, REQUIREMENTS, dan LESSONS-LEARNED. Gunakan versi, skema, commit, paket dan hasil pengujian yang benar-benar berlaku saat prompt ini dijalankan.
- Pastikan full-shift test memiliki hasil akhir, runner ditutup, audit data/isolasi selesai, serta temuan gagal sudah ditangani atau dicatat dengan batas yang jelas. Jika tes masih berjalan atau ada kegagalan yang memengaruhi integritas uang/stok, akses, atau transaksi LAN, tuntaskan pekerjaan M5.5 yang sudah diotorisasi dan hambatan terkait sebelum menerapkan perubahan ini. Jika membutuhkan tindakan manual, jelaskan tindakan spesifiknya. Hindari penutupan M5.5 berdasarkan durasi sif saja.
- Saat prasyarat terpenuhi, lanjutkan pekerjaan berikut tanpa meminta konfirmasi ulang. Catat tahap lanjutan sesuai penomoran repo aktual. Nomor milestone berikutnya belum aku tetapkan.
- Gunakan bahasa Inggris untuk chat, progres, ringkasan terminal yang kamu tulis, dan jawaban akhir meski aku bertanya dalam bahasa Indonesia. Gunakan bahasa Indonesia di chat hanya jika aku memintanya secara eksplisit. Semua dokumentasi/laporan Markdown tetap berbahasa Indonesia. UI mengikuti lokalisasi ID/EN yang sudah ada, termasuk string baru. Terapkan konvensi ini secara ringkas di bagian AGENTS.md yang relevan jika belum tercatat.
- Kerjakan perubahan dan tes terarah. Gunakan service/repository, parser uang dan satuan, komponen form, serta pola lifecycle yang sudah ada. Dokumentasikan keputusan yang diperlukan untuk detail yang belum ditentukan. Perluas refactor hanya jika diperlukan untuk mencapai perilaku yang benar.

## 2. Filter produk di menu Kasir

Tujuannya membantu pengguna tanpa barcode scanner menemukan barang di katalog besar. Tambahkan tombol Filter yang mudah dijangkau di area pencarian Kasir. Tombol membuka dialog pop-up yang dapat digulir, dengan empat kelompok filter berikut.

| Kelompok | Perilaku yang diimplementasikan |
| --- | --- |
| Nama supplier | Pilih supplier dari master dengan pencarian serta pemuatan terbatas. Gunakan ID stabil. Default Semua supplier. Gunakan relasi produk–supplier many-to-many yang berlaku. Satu produk muncul sekali meskipun cocok melalui lebih dari satu relasi. |
| Berat/volume | Pilih jenis Berat atau Volume, satuan yang relevan, dan batas minimum/maksimum opsional. Gunakan satuan yang sudah didukung produk, seperti g/kg atau ml/liter. Default Semua. |
| Kategori | Pilih kategori dari master dengan pencarian/pagination sesuai kebutuhan. Gunakan ID stabil, default Semua kategori. |
| Rentang harga | Minimum dan maksimum opsional dalam mata uang toko, dengan formatter serta parser uang yang dipakai aplikasi. Default tanpa batas harga. |

Detail perilaku berikut menjadi dasar implementasi.

- Gunakan satu supplier dan satu kategori per filter untuk versi ini. Gabungkan kelompok yang diisi dengan AND. Gabungkan filter dengan teks pencarian Kasir yang sedang aktif. Jika filter berat/volume diisi, bandingkan hanya dalam dimensi yang sama. Konversi satuan harus eksak sesuai representasi produk, sehingga 1 kg cocok dengan 1.000 g. Gunakan batas inklusif dan validasi minimum tidak melebihi maksimum. Nilai kosong berarti tidak membatasi sisi tersebut. Tolak angka negatif atau input invalid dengan pesan pada field.
- Produk dengan berat/volume kosong tetap ditemukan ketika filter itu tidak aktif. Ketika rentang dimensi tersebut aktif, produk yang atributnya kosong tidak memenuhi filter. Jangan mengisi data produk secara otomatis agar masuk hasil.
- Rentang harga mengacu pada **harga jual eceran per pcs yang tercantum pada katalog**, mengikuti representasi harga yang sudah ada. Jelaskan acuan ini di dialog agar kasir memahami hasilnya ketika tersedia harga grosir atau promo. Harga akhir checkout tetap dihitung jalur transaksi yang berlaku. Gunakan integer/minor units dan hindari perbandingan uang melalui float.
- Dialog memiliki Terapkan, Reset, dan Batal. Perubahan sebelum Terapkan hanya berada pada draft dialog. Batal/Back mengembalikan filter aktif sebelumnya. Reset mengosongkan draft filter, lalu Terapkan mengesahkannya. Setelah diterapkan, tampilkan indikator filter aktif dan cara menghapus semua filter yang mudah ditemukan. Tombol muat ulang hasil mempertahankan filter aktif.
- Pertahankan filter selama alur Kasir masih aktif, termasuk saat dialog dibuka ulang dan kembali dari Kelola. Isolasi state antarperangkat dan toko. Filter tidak mengubah isi keranjang, harga tersimpan, atau transaksi. Jangan memasukkan filter sementara ke konfigurasi toko yang disinkronkan.
- Batasi filter pada pencarian/pemilihan katalog. Jalur scan barcode persis tetap dapat menambahkan barang yang sah di luar filter. Cegah filter membuat scanner terlihat gagal dan pertahankan routing input yang sudah diuji. Jika komponen Favorit berada di luar daftar hasil pencarian, tampilkan batas cakupan filter dengan jelas dan pertahankan tindakan favorit yang sah.
- Jalankan penyaringan pada service/repository atau API host untuk mode LAN, sebelum pagination dan ranking hasil. Jangan memfilter hanya halaman yang sudah dimuat. Cursor mengikat filter, teks pencarian, sort, dan konteks toko/revisi yang diperlukan. Perubahan filter membatalkan hasil async lama dan memulai halaman pertama. Gunakan parameter query, query plan/index relevan, serta cache yang dibatasi. Hindari memuat seluruh produk/supplier/kategori ke memori.
- Terapkan kontrak filter yang sama pada mode satu perangkat dan klien LAN. Host memeriksa scope/izin dan menggunakan data resmi. Jika relasi atau master berubah/diarsipkan, tangani pilihan lama secara eksplisit tanpa diam-diam menampilkan hasil yang diperluas. Status offline/data usang mengikuti kontrak M5.5.
- Kosongnya hasil menampilkan pesan yang jelas beserta tindakan mengubah/menghapus filter. Dialog harus tetap dapat digunakan saat keyboard terbuka, layar kecil, font besar, dan bahasa berganti.

## 3. Tema dan ukuran font

Tambahkan pengaturan Tampilan memakai pola pengaturan serta izin yang sesuai aplikasi. Implementasikan mode tema berikut.

1. Terang manual.
2. Gelap manual.
3. Mengikuti tema sistem.
4. Otomatis berdasarkan waktu.

Untuk mode waktu, gunakan default terang pukul 06.00 hingga sebelum 18.00, dan gelap pada waktu lainnya. Jadikan dua jam tersebut dapat disesuaikan melalui pemilih waktu. Gunakan zona waktu toko yang sudah dikonfigurasi, tampilkan acuan zona waktunya, dan dukung jadwal yang melintasi tengah malam. Tolak dua waktu yang identik dengan pesan yang jelas. Terapkan perubahan saat aplikasi sedang terbuka serta evaluasi ulang pada startup, resume, perubahan jam/zona waktu, atau perubahan pengaturan. Gunakan mekanisme penjadwalan ringan yang dapat dibersihkan saat dispose.

Sediakan pilihan ukuran font Kecil, Sedang, Besar. Gunakan skala konsisten yang sesuai typography proyek dan catat nilai yang dipilih. Jadikan Sedang acuan awal jika belum ada preferensi. Tampilkan contoh teks agar pengguna bisa membandingkan sebelum memilih. Hormati pembesaran teks dari pengaturan aksesibilitas sistem dengan API TextScaler yang sesuai versi Flutter repo. Hindari memaksa skala sistem menjadi 1 atau memotong pembesaran demi menghilangkan overflow.

Simpan tema, jadwal tema, dan ukuran font sebagai preferensi lokal tiap perangkat. Pengguna Kasir dan Gudang dapat memilih ukuran berbeda. Gunakan lokasi persistensi yang sesuai arsitektur dan jelaskan perilakunya setelah restart/restore. Pertahankan preferensi tampilan lama yang valid melalui migrasi bila ada.

Perubahan tampilan tidak boleh membangun ulang sesi transaksi dengan efek samping seperti draft hilang, keranjang di-reset, PIN harus diatur ulang, atau koneksi LAN dipasangkan kembali. Periksa seluruh layar, dialog, tombol, input, tanggal, snackbar, chart dan tabel yang tersedia. Pastikan angka uang, label, error, serta fokus keyboard/TalkBack tetap terbaca dan terjangkau. Pertahankan ukuran sentuh yang layak. Layout dapat bergulir atau menyesuaikan ruang pada font besar. Preferensi font layar berlaku untuk antarmuka aplikasi. Format struk, label, PDF dan ekspor memakai pengaturan output masing-masing.

Pekerjaan ini menjadi pengaturan fungsional untuk mendukung pemakaian dan evaluasi desain. Desain visual menyeluruh menunggu hasil perbandingan yang akan aku pilih.

## 4. Buka akses screenshot pada paket eksplorasi .skybee

Aku mengotorisasi screenshot pada paket eksplorasi pribadi **.skybee** agar dapat mendokumentasikan semua menu. Cari penyebab aktual pemblokiran, seperti FLAG_SECURE, kebijakan jendela/route, plugin privasi, atau konfigurasi varian. Laporkan file dan kondisi yang menyebabkannya. Jangan mengasumsikan penyebabnya hanya dari layar hitam.

Perbaiki pembatasan menyeluruh pada varian .skybee agar halaman biasa, halaman Kelola sesudah autentikasi, form, dialog, filter, serta pengaturan tema/font dapat di-screenshot. Jika diperlukan, gunakan opsi khusus varian eksplorasi bertuliskan Izinkan screenshot untuk dokumentasi yang diaktifkan secara eksplisit. Pastikan identitas/build guard membatasi pengecualian ini ke .skybee. Proteksi varian operasional dan release mengikuti kebijakan yang sudah berlaku.

Untuk layar dengan PIN, recovery, token pairing, atau kredensial nyata, gunakan kondisi tersamarkan atau data demonstrasi sintetis untuk screenshot. Dokumen alur harus mencakup layar tersebut beserta cara mengambil tampilannya secara aman. Hindari mencantumkan rahasia di screenshot, log, atau Markdown. Jika suatu route membutuhkan pengecualian karena menampilkan rahasia, sebutkan route dan alasan spesifiknya dalam panduan screenshot.

Verifikasi hasil screenshot benar-benar menampilkan konten pada perangkat, bukan sekadar flag berubah di source. Jika uji perangkat belum tersedia, tulis belum terverifikasi. Periksa juga perilaku setelah kembali dari route sensitif, resume, dan cold start agar halaman biasa tidak kembali terblokir akibat flag yang tertinggal. Gunakan data sintetis yang sudah tersedia dan pertahankan data eksplorasi saat ini.

## 5. Dokumentasikan seluruh alur aplikasi dalam satu file Markdown

Buat **docs/ALUR_LENGKAP_APLIKASI_SKYBEE.md** dalam Bahasa Indonesia setelah perubahan di atas selesai, sehingga isinya mewakili build yang akan aku screenshot. Dokumen ini harus dapat dipahami ChatGPT, Gemini, dan perancang UI/UX yang belum membaca source.

Inventarisasikan semua jalur pengguna dari source aktual, router/Navigator, menu, tab, dialog, bottom sheet, form, action, gate akses, dan pengaturan fitur. Cocokkan inventaris dengan aplikasi yang dijalankan. Gunakan ID layar/alur yang stabil untuk pemetaan ke screenshot. Sertakan route tersembunyi karena peran, fitur opsional, atau mode perangkat. Bila bagian sudah ada tetapi belum bisa dicoba, jelaskan jalur source dan batas verifikasinya.

Minimal telusuri startup/onboarding, Kasir/pencarian/filter/favorit/keranjang, harga grosir/promo, pembayaran/split/QRIS manual/piutang, riwayat/detail/cetak ulang, retur/garansi/refund, Kelola/PIN/biometrik/lockout/recovery, Gudang/produk/atribut/rak/kategori, penerimaan/batch/expiry/opname/arsip, supplier/nota/foto/tempo/pembayaran/retur/kredit/jadwal, member/piutang/pelunasan, sesi/laci/pecahan kas, laporan/grafik/filter/ekspor, printer/profil/kalibrasi/label, backup lokal/Drive/restore/retensi/reset, pengaturan toko/bahasa/mata uang/tampilan, serta multi-device/host/klien/pairing/pencabutan/koneksi/status operasi/pemulihan. Daftar ini menjadi titik awal. Lengkapi berdasarkan semua fitur dan jalur pengguna yang benar-benar ada di repo.

Untuk setiap menu dan alur, jelaskan informasi berikut.

- Tujuan, peran yang dapat mengakses, prasyarat dan pintu masuknya.
- Urutan layar, tombol dan pilihan, field wajib/opsional, nilai awal, validasi dan pesan penting yang dilihat pengguna.
- Cabang berhasil, batal, Back, input salah, data kosong, izin ditolak, sesi habis, konflik data, serta kehilangan koneksi/retry jika berlaku.
- Kapan draft disimpan, kapan stok/uang/piutang/kas berubah, apa yang harus dikonfirmasi, serta layar tujuan setelah selesai. Sertakan bagian yang berkaitan dengan atomicity/idempotency menggunakan bahasa operasional.
- Perbedaan mode satu perangkat, host/Kasir, klien Gudang, dan mode/peran lain yang sudah didukung. Aksi yang dibatasi pada suatu mode dijelaskan bersama alasan dan jalur yang tersedia bagi pengguna.
- Kaitan ke menu lain, efek terhadap daftar/laporan/histori, dan jalur pemulihan jika proses terputus.
- Perbedaan tampilan terang/gelap/font yang relevan, serta keadaan penting yang perlu di-screenshot untuk merancang ulang layar.

Awali dokumen dengan versi/build/skema/commit, tanggal, daftar istilah dan matriks menu–peran–mode–ID layar. Sertakan peta navigasi ringkas dan diagram Mermaid per alur kompleks bila membantu. Tambahkan detail tertulis agar dokumen tetap dapat dipahami tanpa render Mermaid. Gunakan langkah operasional yang konkret, misalnya Kasir → Cari barang → Filter → Terapkan → Pilih produk → Bayar, lalu jelaskan cabang relevan.

Akhiri dengan checklist screenshot yang merujuk ID layar/alur. Beri nama file yang konsisten, kondisi data sintetis yang diperlukan, langkah membuka layar, serta status tangkapan yang masih perlu aku ambil. Untuk layar yang dapat digulir, sebutkan bagian yang perlu beberapa gambar. Fokus checklist pada layar dan keadaan yang memengaruhi keputusan desain. Identifikasi variasi peran/mode, dialog, empty/error/loading, dan satu contoh font besar serta tema gelap pada layar padat. Screenshot akan aku ambil sendiri, sehingga pekerjaan dokumen tetap dapat diselesaikan sebelum semua gambar tersedia.

Audit kelengkapan menggunakan inventaris source dan daftar entri menu aktual. Pastikan setiap entri memiliki alur atau rujukan alur yang tepat. Tulis temuan alur ambigu atau tidak terjangkau beserta bukti, agar dapat diputuskan sebelum desain. Bedakan perilaku aplikasi yang diamati dengan usulan perbaikan. Sertakan lokasi source penting sebagai jejak penelusuran tanpa menyalin implementasi ke dokumen.

## 6. Pengujian, paket eksplorasi, dan handoff

- Uji filter tunggal/kombinasi, batas harga/berat, konversi satuan, atribut kosong, relasi supplier ganda, hasil di halaman berikutnya, perubahan master, cursor lama, respons async usang, scan persis di luar filter, dan perubahan filter saat keranjang berisi. Bandingkan mode lokal dengan host/klien M5.5 menggunakan jalur normal aplikasi.
- Uji tema manual/sistem/jadwal pada batas waktu, melewati tengah malam, restart dan resume. Uji persistensi preferensi per perangkat. Periksa font Besar bersama pembesaran sistem pada Kasir, checkout, filter, tabel/form Gudang, PIN, laporan, dan pengaturan. Sertakan bahasa Indonesia/Inggris serta layar kecil yang didukung. Periksa pilihan tampilan tidak menambah timer/listener setelah navigasi berulang.
- Jalankan formatter, analyzer, tes relevan, build, dan regresi kritis sesuai repo. Pertahankan aturan runner Android terisolasi, identitas paket, perlindungan data serta audit hash yang berlaku. ADB tersedia di C:\platform-tools\adb.exe. Gunakan Poco F6 dan Realme C11 bila tersedia. DV8910 melalui LAN bisa dipakai untuk regresi yang relevan sesuai izin/runbook. Verifikasi serial sebelum setiap kontrol perangkat. Hindari mengulang seluruh full-shift tanpa alasan baru. Jalankan regresi LAN yang mencakup dampak perubahan ini, dan perluas jika ada perubahan host/transaksi atau kegagalan terkait.
- Setelah kandidat lulus pemeriksaan yang tersedia, siapkan build .skybee untuk dokumentasi. Aku mengizinkan pembaruan in-place .skybee pada Poco yang sudah diidentifikasi untuk pekerjaan ini, mengikuti pemeriksaan sertifikat, backup/verifikasi pemulihan dan preservasi data yang berlaku. Pertahankan toko, transaksi, konfigurasi, PIN, key, dan pairing yang sah melalui jalur migrasi. Berhenti untuk keputusan spesifik jika update memerlukan reset/uninstall, sertifikat berbeda, atau perubahan data di luar migrasi yang aman.
- Verifikasi build terpasang sesuai kandidat, startup mencapai layar yang semestinya, screenshot halaman biasa berfungsi, dan preferensi tema/font tersimpan. Catat batas uji jika perangkat tidak tersedia. Catat paket dan build yang harus aku gunakan agar screenshot cocok dengan dokumen alur.
- Perbarui STATUS, CURRENT_HANDOFF, REQUIREMENTS dan dokumen relevan secara proporsional. Cantumkan hasil awal/tes ulang, apa yang benar-benar diperiksa, dan hambatan yang masih ada. Jadikan dokumen alur lengkap sebagai acuan untuk evaluasi UI/UX berikutnya.
- Di jawaban akhir berbahasa Inggris, berikan tautan/path dokumen alur, APK/build eksplorasi, ringkasan hasil uji, cara menggunakan filter dan Tampilan, cara mengambil screenshot, serta batas yang masih perlu aku verifikasi. Selesaikan implementasi dan dokumen sampai tahap tersebut.
