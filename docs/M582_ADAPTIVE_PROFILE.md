# M5.8.2 · Profil kebutuhan toko

## Penerimaan kandidat penutupan

Form dan layanan penciptaan produk membaca field wajib dari kebijakan yang sudah diterapkan. Fixture Realme ARM32 lulus lima kasus profil, termasuk no-PIN, member lama dan validasi cadangan portabel sebelum setup selesai. [Matriks aktivasi](M581_582_583_DESIGN.md) dan [ledger](M58_FINAL_ACCEPTANCE.md).

## Rekonsiliasi penerimaan akhir

Realme C11 menyelesaikan alur Simple ke penjualan kas pada fixture ARM32, termasuk pengisian produk pertama dan commit. Satu pengukuran otomasi menghasilkan 22,690 detik startup, 6,923 detik setup, dan 26,421 detik transaksi pertama. Hasil ini mencatat latensi harness debug. [Bukti serta cakupan yang masih terbuka](M58_FINAL_ACCEPTANCE.md).

Kandidat skema 59 menggunakan baris kebijakan toko yang sama untuk preset,
opsi fitur, preferensi form dan kebijakan identitas pelanggan. Perubahan
preset menampilkan selisih dan jumlah data yang perlu ditinjau. Simpan
memeriksa revisi, generasi database, dampak dan otorisasi di dalam transaksi.
Stok, pola kerja, perangkat, dan keamanan tetap memiliki alur masing-masing.
Toko sebelumnya memakai kebijakan lama. Preferensi platform diimpor satu
kali memakai penunjuk instalasi aktif. Setelah pemulihan arsip lama,
preferensi yang tidak ikut diarsipkan memakai default kompatibilitas jika
preferensi instalasi yang sedang aktif tidak dapat dibuktikan.

## Status integrasi terkini

Profil dan identitas pelanggan tersedia pada SkyBee dan Web +29.
Realme membuktikan preflight SQLCipher V57→V60. DV8910 menyelesaikan
penyiapan Sederhana dan checkout kredit lewat fixture mandiri. Pengujian
Drive sebelum setup memakai akun tiruan. [Laporan integrasi](M58_INTEGRATED_ACCEPTANCE.md).

## Alur yang sudah tersedia pada kandidat

- Pengaturan toko → Katalog, Stok & Fitur → Profil kebutuhan toko
  menyediakan Simple, Growing, Advanced, dan Custom. Reset menggunakan
  preset asal. Toko yang dimigrasikan perlu memilih asal secara eksplisit.
- Pengaturan toko → Penjualan & Checkout menyediakan pintasan ke kebijakan
  identitas pelanggan. Simple mengizinkan telepon kosong dengan nama unik.
  Growing dan Advanced mewajibkan nomor canonical unik. Member yang sudah
  ada mempertahankan ID dan dapat dipilih secara eksplisit saat checkout.
- Toko baru menunjukkan identitas dan profil kebutuhan. Pilihan satu pemilik
  lokal dapat selesai tanpa PIN. Mode tersebut membuat sesi lokal melalui
  tahap masuk yang eksplisit. Operasi yang mewajibkan PIN segar membuka
  penyiapan PIN, dengan kode pemulihan yang harus diakui sebelum commit.
- Simulasi memakai contoh produk dan keranjang dalam memori. Membuka, mencoba
  atau menutup simulasi tidak menyimpan perubahan ke database toko.
- Pemulihan awal menerima arsip portabel terenkripsi dari file lokal atau
  daftar arsip Google Drive yang dipilih dengan persetujuan akun. Daftar
  hanya memuat arsip aplikasi yang ditandai selesai. Pengunduhan memeriksa
  ukuran, SHA-256 dan MD5. Pemilihan akun ini tidak menyimpan tujuan backup
  otomatis. Pemulihan menyiapkan dan memvalidasi file dalam lokasi terpisah.
  Pada Android file aktif yang masih kosong dipertahankan sebagai citra
  rollback selama promosi. Pada Web slot yang masih aktif dipertahankan
  sampai slot pasif tervalidasi dan ditetapkan sebagai slot baru.
- Panduan kontekstual tersedia saat mulai mencari, mencatat kasbon,
  membuka laporan dan membaca struk pertama. Katalog kosong menawarkan
  Tambah barang pertama melalui akses Pengelolaan yang berlaku. Checklist
  Pengelolaan memakai fakta toko, dapat disembunyikan dan dibuka lagi.
- Profil menentukan ketersediaan audit kas terperinci, pembuatan tagihan
  supplier baru dan awal retur supplier baru. Perubahan profil tidak
  mengubah konfigurasi audit yang sudah berlaku atau menulis ulang fakta
  supplier. Penyelesaian kewajiban dan draft yang ada tetap tersedia.

## Pemeriksaan

- **PASS** · Analyzer Dart tanpa temuan. Windows lulus sembilan kasus
  gabungan, mencakup tiga kasus profil, empat kasus PIN dan dua fixture
  portable. Rangkaian regresi member lulus seluruh kasusnya.
  Bukti mencakup matriks preset, tolak pratinjau stale, perubahan member
  lintas preset, keterbacaan fakta backup, onboarding pemilik lokal,
  penolakan bukti segar tanpa PIN, serta penyiapan PIN setelah persetujuan.
- **PASS** · Putaran awal Chrome +27 pada profil browser terisolasi menguji
  identitas toko, simulasi, dua halaman tanpa PIN, akses Pengelolaan dan
  form produk ringkas. Putaran pertama alat uji gagal menunggu nama tombol;
  uji ulang memeriksa label yang ditampilkan aplikasi.
- **PASS** · Poco F6 tiga kasus awal C2 dengan database biasa dan 76 hash
  SkyBee identik. Putaran pemulihan final lulus empat kasus pada Poco F6
  dan Realme C11. Realme mengembalikan APK fixture asli serta 639 hash;
  paket biasa dan SkyBee tidak terpasang sebelum maupun setelah uji.
- **FAIL** · Uji pemulihan Drive pertama pada Realme terhenti pada guard
  namespace fixture sebelum pembacaan arsip. Namespace uji diperbaiki tanpa
  mengubah guard. Uji ulang Poco F6 lulus empat kasus, termasuk pemulihan
  portabel dari Drive tiruan. Jejak HTTP hanya GET. Kode salah dan batal
  mempertahankan hash database awal, konfirmasi memulihkan identitas lama,
  dan Pengelolaan tetap terkunci sampai PIN pulihan dimasukkan.
- **PASS** · Chrome +27 membuat arsip terenkripsi pada ruang uji, menolak
  frasa yang salah, membuka toko dari halaman identitas dengan frasa benar,
  dan menemukan SKU sintetis Roti dengan harga lama. Instalasi dan data
  browser standar tidak ikut dibuka. Pengukuran Playwright dari pengisian
  nama sampai judul Kasir terlihat mencatat 3.490 ms dengan satu kunjungan
  simulasi. Angka ini hanya pengukuran harness.
- **BLOCKED** · ADB DV8910 kembali terotorisasi. Tiga percobaan memuat
  paket fixture terisolasi tanpa menjalankan kasus. Dua koneksi WebSocket
  VM tertutup sebelum header lengkap. Tanpa DDS, koneksi mencapai timeout.
  Setiap percobaan mengembalikan APK awal dan memverifikasi 1.496 hash
  berkas fixture. Bukti C1 sebelumnya tetap berlaku.
- **NOT RUN** · Penerimaan C2 terintegrasi, restore dari Drive sebelum
  penyiapan dengan akun Drive nyata, observasi pengguna baru, instalasi
  SkyBee, dan promosi Web standar.
- **PASS** · Fixture Realme C11 mencapai layar penyiapan dalam 20.247 ms.
  Dari pengisian identitas sampai Kasir 7.045 ms. Dari identitas sampai
  penjualan tersimpan dan struk 27.321 ms. Fixture Windows mencatat
  1.900 ms startup, 1.037 ms penyiapan dan 8.071 ms sampai struk pada
  putaran terarah. Satu sampel per putaran memakai interaksi widget
  sintetis dan SQL asli. Batas dua menit terpenuhi pada harness.

C2 masih memerlukan audit seluruh pintasan fitur, kelengkapan alur
pemulihan awal, penerimaan perangkat dan pengukuran onboarding.
