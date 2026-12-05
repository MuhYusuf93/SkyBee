# M5.5 · Kasir dan Gudang di LAN

Lihat [Wi-Fi Direct Android](M55_WIFI_DIRECT.md) untuk transport tambahan M5.5.
Kontrak otoritas, pairing, draft dan penerimaan di dokumen ini tetap berlaku.

## Baseline dan keputusan

Sumber awal berada pada `main`, HEAD `e57aa7b`, versi `0.5.4+16`
dan skema 54. Poco melaporkan paket eksplorasi `com.example.kasir_app.skybee`
versi `0.5.4+16`, target API 36. Sumber kandidat `0.5.5+17` memakai
migrasi aditif 55. Mode satu perangkat tetap default. Kasir berada langsung
di host Android. Acer menjalankan pengujian loopback dengan SQLite FFI dan
mengendalikan perangkat uji. Bukti persistensi SQLCipher memerlukan Android.
Rincian M5.4 tetap pada [checkpoint](M54_CHECKPOINT.md) dan
[matriks acceptance](M54_ACCEPTANCE.md).

## Matriks aksi

| Aksi | Satu perangkat | Host LAN | Gudang LAN terhubung | Gudang LAN terputus |
| --- | --- | --- | --- | --- |
| Baca produk dan stok | Sesuai izin lokal | Kasir dan pengelola sesuai izin lokal | Pencarian awalan nama, halaman 25, stok fisik dan bebas | Halaman terakhir jika masih dalam proses, dengan tanda usang |
| Buat, koreksi, batalkan draft penerimaan | Gudang/Pemilik sesuai kebijakan | Gudang/Pemilik sesuai kebijakan | Simpan di perangkat sebelum kirim | Edit dan batalkan draft yang belum dikirim |
| Konfirmasi penerimaan | Writer inventori lokal | Writer inventori yang sama | Satu dokumen, tanpa pemasok, foto, utang atau pembayaran pemasok | Finalisasi baru tertahan. Operasi ambigu tetap terkunci untuk periksa/kirim ulang ID yang sama |
| Checkout dan cetak | Kasir sesuai kebijakan | Kasir host, printer sesudah commit | Jalankan di host | Kasir host tetap berjalan selama proses dan DB sehat |
| Retur, opname, karantina, pemasok, pembayaran, master | Sesuai izin dan persetujuan yang berlaku | Sesuai izin dan persetujuan yang berlaku | Jalankan di host | Jalankan di host |
| Nyalakan host, undang, cabut, rekonsiliasi, backup/restore | Pemilik | Pemilik | Minta tindakan Pemilik di host | Minta tindakan Pemilik di host |

## Kontrak

- Host mengikat listener TLS ke satu alamat IPv4 privat milik perangkat,
  port 41755. Pertahankan akses port tersebut di LAN router toko. Mode ini memakai koneksi langsung
  melalui alamat literal dan fingerprint sertifikat P-256 per instalasi. QR
  Pemilik memuat fingerprint dan undangan acak sekali pakai selama dua menit.
  Klien menyimpan token acak terpisah sebelum pairing. Host menyimpan hash
  token untuk satu slot Gudang. PIN Gudang digunakan oleh kebijakan lokal,
  sementara setiap permintaan LAN memeriksa slot, epoch peran, cooldown dan
  hard lock. Rotasi PIN/pola tugas dapat mengharuskan cabut dan pairing ulang.
- Draft dan perintah tetap disimpan atomik dalam penyimpanan privat
  terbungkus Keystore, di luar arsip toko. Basis stok dan produk lama
  tetap tersimpan sampai operator meninjau revisi terbaru. Nominal dikirim
  sebagai bilangan bulat satuan biaya mikro, sesuai skala mata uang toko.
- Journal host mengikat toko dan instalasi aktif, perangkat serta UUID
  operasi ke hash payload persis. Baris masuk mengikat payload sebelum
  eksekusi. Dokumen penerimaan, batch, ledger, HPP, audit dan ID hasil
  berhasil berbagi commit `DatabaseCoordinator`. Penolakan bisnis
  mengembalikan perubahan transaksi dan menyimpan hasil penolakan setelah
  rollback. Retry terautentikasi membaca hasil terminal. Duplikasi dengan
  payload berbeda ditolak. Timeout mempertahankan ID dan data, termasuk
  bila respons hilang sesudah commit.
- Kasir memakai jalur `CheckoutService` yang sama. Perubahan persediaan
  menginvalidasi pencarian Kasir setelah commit. Gudang menyegarkan halaman
  aktif saat kembali ke aplikasi atau setiap lima detik selama terlihat.
  Cursor berubah ketika revisi katalog/tanggal toko berubah. Harga, stok
  bebas, reservasi, kedaluwarsa dan pengecualian stok diperiksa di writer host.
- Host harus diaktifkan Pemilik setiap proses baru. Android menggunakan
  foreground service dengan notifikasi generik dan CPU lease selama host
  aktif. Listener tetap mengikuti proses Flutter. Hentikan host melalui
  layar Pemilik untuk melepas lease. Status layar terkunci, pembatasan
  latar belakang OEM dan operasi satu sif memerlukan uji fisik. Android 16
  target API 36 memakai izin INTERNET yang sudah ada pada perangkat ini.
  Rujukan perubahan izin target 37 ada pada
  [dokumentasi Android](https://developer.android.com/privacy-and-security/local-network-permission).

## Menjalankan fixture Poco dan Realme

1. Siapkan satu APK debug UI sintetis melalui runner berikut. Gunakan nomor
   fixture baru untuk setiap kampanye dan verifikasi identitas perangkat serta
   paket. Nama database default paket integrasi sengaja diblokir pada fixture
   ini. Langkah build hanya menyiapkan APK. Untuk smoke otomatis dengan
   produk `M55 Synthetic Rice` dan saldo 5, tambahkan
   `KASIR_M55_MANUAL_SEED=true` hanya pada fixture ini. Sumber fixture
   mendefinisikan PIN uji publik. Paket biasa memakai setup pengguna.

   ```powershell
   $sdk = Join-Path $env:LOCALAPPDATA 'Android/sdk'
   ./tools/test_android.ps1 -DeviceId '<serial-yang-dikonfirmasi>' -AndroidSdkRoot $sdk `
     -TestFiles @('integration_test/m55_lan_manual.dart') -PrepareOnly `
     -AdditionalDartDefines @('KASIR_FIXTURE_BACKGROUND_PAUSED=true', 'KASIR_FIXTURE_DATABASE=m5_acceptance_2026111001.db')
   ```

2. Audit hash database dan berkas privat yang sudah ada pada kedua HP.
   Pasang APK terverifikasi hanya sebagai pembaruan in-place pada
   `com.example.kasir_app.integration` dengan `adb install -r`. Jalankan
   launcher fixture. Di Poco, selesaikan setup dengan data sintetis dan atur
   pola tugas terpisah (3) serta PIN Gudang berbeda dari PIN Pemilik. Tambah
   produk terlacak dan saldo awal. Buka **Pengaturan toko → Host LAN**,
   pilih alamat Wi-Fi, aktifkan, lalu buat undangan Gudang.
3. Di Realme, buka **Gudang LAN** dari ikon jaringan pada onboarding/Kasir,
   pindai QR Poco, dan cari produk sintetis. Simpan draft, lakukan checkout
   di Poco, lalu kirim draft lama dari Realme. Host harus menolak revisi
   lama. Buka baris draft setelah memuat ulang untuk meninjau baseline baru,
   simpan, dan konfirmasikan. Cocokkan saldo bebas, nota, ledger dan biaya.
4. Putuskan uplink WAN router sambil mempertahankan Wi-Fi lokal. Ulangi
   pairing/pembacaan dan penerimaan. Putuskan Wi-Fi Realme ketika draft ada,
   koreksi draft offline, sambungkan kembali, lalu konfirmasi. Uji Poco di
   latar belakang dan terkunci dengan kabel USB dicabut. Catat pengisian,
   kondisi proses, waktu stok muncul, reconnect dan kasus terburuk. Pisahkan
   penguncian layar dari penghentian proses.
5. Ulangi audit hash awal/akhir. Simpan log tanpa QR, token, PIN, atau fakta
   pribadi. Paket biasa dan `.skybee` harus tetap terlindungi.

## Pemindahan dan pemulihan host

Hentikan host lama melalui layar Pemilik. Tinjau waktu snapshot yang sudah
terverifikasi. Pulihkan melalui alur backup/restore yang ada pada target.
Restore merotasi `active_installation`. Pasang ulang Realme ke otoritas baru
setelah rekonsiliasi, dan aktifkan host baru secara eksplisit. Gunakan **Periksa
jurnal penerimaan** di layar Host LAN dengan ID operasi dari klien. Arsip lama
bisa tertinggal dari commit. Jika hasil tidak ditemukan, cocokkan bukti nota,
riwayat dan saldo sebelum mencatat penerimaan. Klien menyimpan operasi ambigu
sampai retry ke host yang sama atau pelepasan yang dikonfirmasi setelah
rekonsiliasi Pemilik. DHCP boleh mengubah alamat host. Aktifkan kembali pada
alamat baru dan ubah alamat klien dengan fingerprint serta otoritas lama.

## Bukti dan batas

Bukti pengujian kandidat dirangkum pada [status aktif](STATUS.md) dan
[acceptance 29 November](M55_ACCEPTANCE.md). Dua UI fisik, penerimaan tanpa
WAN, recovery draft serta checkout berselang penerimaan telah diamati.
Host terkunci tanpa USB/pengisian gagal pada APK awal lalu lulus sesudah
perbaikan pada uji satu menit. Pengamatan satu sif, deep doze dan reboot
fisik host belum dibuktikan pada kampanye ini. Restart listener/otoritas
dan restore terenkripsi diuji terpisah secara otomatis. Printer fisik
dan Drive nyata tetap mengikuti batas acceptance M5.4.
