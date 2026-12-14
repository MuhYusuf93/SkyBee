# Laporan filter, tampilan dan dokumentasi alur

Aturan izin tangkapan layar aktif ada di [DISP-02](ALUR_LENGKAP_APLIKASI_SKYBEE.md#alur-pengaturan)
dan [checkpoint E.1](M572.md#checkpoint-e1--privasi-regresi-dan-kinerja).
Pengujian sakelar debug di laporan ini merupakan bukti historis.

Ditutup 30 November 2026 WIB; pemeriksaan native/build/upgrade pada 29 November,
pixel Pemilik pada 30 November. Build **0.5.6+18, skema 56**, baseline Git
`e57aa7b5f68c18c5b226e5ae5a11914d3674b842` ditambah source aktual M5.5.
Nomor milestone lanjutan belum ditetapkan. Implementasi dan pemeriksaan yang tersedia telah ditutup; batas yang belum
diuji dicatat secara eksplisit.

## Cakupan dan arahan pengguna

Permintaan lengkap: [FILTER_DISPLAY_REQUEST](decisions/FILTER_DISPLAY_REQUEST.md).
Pengguna mengotorisasi staging paralel saat sif M5.5 berlangsung, kemudian
mengonfirmasi pause manual Realme pukul 16:48 dan memilih pemeriksaan perangkat
lain dahulu, full-shift di lain waktu. Arahan chat tersebut menentukan urutan
aktif, menggantikan prasyarat waktu pada dokumen permintaan. Tidak ada soak
aktif atau delapan jam yang dinyatakan lulus. Run sore ditutup aman pukul
20:18, audit transaksi/ledger/hash selesai; rincian di [M55_SOAK](M55_SOAK.md).
M5.5 belum ditutup keseluruhan dan M6 belum dimulai.

Worktree kandidat `codex-kasir-filter-display`, branch
`codex/filters-display-flows`, berasal dari salinan tepat 2.284 berkas source
checkout asli. Manifest awal dan ZIP source M5.5 sebelum integrasi berada di
`codex-kasir-kit/build/filter-display-parallel/`. ZIP SHA256
`62c4a008e127ee877fb8d24bd0811f446714b53f34957262c4cb52e986394349`.
Tidak ada instalasi baru selama interval sif aktif. Integrasi akhir memakai
perbedaan terhadap manifest awal serta rekonsiliasi dokumen, bukan menimpa
seluruh checkout. Semua `gemini2_*` dipertahankan.

## Implementasi dan keputusan

Filter hanya pencarian/pemilihan katalog, AND dengan teks. Harga adalah harga
eceran per pcs, bukan harga promo/grosir saat checkout. Berat/volume dinormalisasi
eksak ke thousandths g/ml; ons = 100 g. Batas inklusif, sisi kosong tidak
membatasi, dimensi berbeda tidak dicampur, metadata kosong tidak memenuhi filter
dimensi aktif. Supplier M2M memakai EXISTS sehingga satu produk tampil sekali.
SQL berparameter diterapkan sebelum ranking/LIMIT. Index ekspresi sama dengan
predicate; keyset memakai urutan dan tie-breaker konsisten.

Pencarian master mengembalikan 25+1 nama/ID, cache UI maksimal75. Cursor mengikat
query/filter/order/generasi/epoch; master atau relasi berubah menginvalidasi
cursor, pilihan hilang/arsip dan currency berubah ditolak eksplisit. Perubahan
filter membatalkan respons lama. Draft dialog Apply/Reset/Cancel terpisah dari
filter aktif; filter bertahan selama alur Kasir, termasuk kembali dari Kelola.
Scan persis dan Favorit tetap memiliki cakupan terpisah yang dijelaskan UI.
Keranjang dan harga transaksi tidak dimutasi oleh filter.

Skema56 bersifat aditif: index, `catalog_filter_epoch`, trigger master/relasi.
Tidak mengubah fakta uang/stok lama. Host dan klien Gudang memakai predicate
sama. Endpoint master hanya nama/ID dengan authorization Gudang. Capability
`selectionVersion=1` mencegah klien baru diam-diam menerima hasil tanpa filter
dari host lama. Tidak ada checkout remote atau scope keuangan tambahan.

Tampilan disimpan di SharedPreferences privat perangkat
`kasir-local-appearance`, di luar DB/cadangan toko/LAN; test memakai namespace
terpisah. Default Sistem/Sedang. Font .90/1/1.15 dikomposisi dengan TextScaler
sistem, termasuk nonlinear, tanpa clamp. Jadwal default06–18 dapat diubah,
mendukung lintas tengah malam, zona toko/IANA dan DST. Controller hanya memiliki
state tampilan, maksimal satu timer20detik saat aktif, dispose/background
membersihkannya dan resume mengevaluasi ulang. Startup read, save serial, perubahan
zona/font dan gagal IO tidak menimpa preferensi valid secara diam-diam.
Navigator, services, cart, sesi dan pairing mempertahankan lifecycle lama.

## Screenshot dan keamanan

Penyebab aktual: `ManagementGate._privacy` menahan lease selama route hidup,
termasuk sesudah login, dan `protectedScreen` native mengaktifkan FLAG_SECURE
untuk semua lease tanpa membedakan browsing/sensitif. Kini browsing dan overlay
sensitif memiliki scope sendiri, dibersihkan saat dispose. Pengecualian hanya
package `com.example.kasir_app.skybee` debug, setelah toggle **Izinkan screenshot
untuk dokumentasi** disimpan eksplisit ketika foreground. Ordinary/release dan
integration tidak mendapat pengecualian itu.

PIN, recovery nyata, kamera/input recovery berisi, undangan/token pairing dan
editor PIN tetap sensitif. Galeri dokumentasi khusus debug.skybee memakai
PIN0000/24 marker DEMO/QR non-invitation; tidak membaca credential nyata.
Panduan menjelaskan route sensitif dan cara menggunakan galeri sintetis.
Bukti pixel perangkat dicatat terpisah di bagian instalasi akhir; perubahan
flag di source saja tidak dianggap bukti screenshot.

## Bukti pengujian host

Log berada di `build/filter-display/` kandidat. Suite di bawah saling memiliki
kasus yang beririsan; jumlahnya **tidak dijumlahkan sebagai kasus unik**.

| Pemeriksaan | Hasil dan batas |
| --- | --- |
| Filter SQL/provider | `selection-retest.log`10/10: filter AND, batas/konversi, metadata kosong, M2M, master/cursor/async. |
| Controller tampilan | `appearance-initial.log`7/7: waktu/midnight/DST, restart/persistensi, timer/dispose, startup/font/zona, gagal IO, nonlinear scaler. |
| Dialog filter | `dialog-retest.log`4/4: Apply/Reset/Cancel, input invalid/range, ID/EN320px/system2/keyboard200. |
| Root dan layar padat | `appearance-dense-scrolled.log`2/2,32detik: Kasir, checkout, Gudang/form, laporan, settings, Tampilan dan PIN; ID terang/EN gelap320px, Besar + sistem2. Cart/filter dipertahankan, scan di luar filter sah. |
| Regresi fokus | `focused-regression.log`57/57,3:02: selection, dialog, appearance, search service/provider/UI, checkout idempotent, PIN raw, lock/navigation, backup resume/account/generation barriers. |
| LAN, pairing dan migrasi | `lan-appearance-migration-final.log`12/12,3:24: parity, revocation, replay/lost response, stock, stale review, lifecycle, pairing/draft tetap saat tampilan berubah, seluruh kolom/baris lama55→56 dan FK/integrity. |
| Pagination LAN | `lan-filter-pagination-retest.log`1/1,14detik:61produk cocok, beberapa halaman lokal vs batas50 host, g/kg, supplier M2M tanpa duplikasi, metadata kosong dan master stale. |
| Upgrade foreground/worker | `skybee-foreground-worker-guard.log`5/5,10detik: preflight54/55→56, prepared retry/tamper, startup setelah perubahan bisnis sah, worker ditolak sebelum proof lengkap. |
| Analyzer | SourceR4 bersih114,1detik; `analyze-final.log` sesudah formatter bersih90,2detik. |
| Regresi source final | `format-regression-final.log`24/24,47detik; enam file suite filter/dialog/controller/root/upgrade/worker. Ini pengulangan terarah sesudah format, tidak menambah count unik di atas. |
| Lokalisasi |1858 kunci bilingual,1142 referensi statis,245 ID kebutuhan lama lulus. |
| PIN/crypto |106 berkas upstream tetap sama, lisensi APK identik, MbedTLS3.6.7 pinned. |
| Inventaris alur |111file UI/510lokasi surface/0file hilang pada `audit_ui_flows.py`; pemindai tekstual bukan proof runtime semua kombinasi. |

Temuan awal disimpan dalam log, tidak dihapus atau dihitung lulus: fixture
product_suppliers salah kolom created_at; finder TextFormField salah API;
root fixture belum menunggu auth/re-auth sesudah startup dan keluar Kelola;
seed pagination belum menyebut initialQuantity0; dua suite host bersamaan
berebut sqlite3.dll. Semua diperbaiki pada harness lalu diulang sesuai tabel.
Test root juga menemukan proyeksi publik settings belum memuat `time_zone`;
metadata zona kalender baca-saja ditambahkan, tanpa membuka PIN/keuangan.

## Native Android dan preservasi

Semua suite memakai `tools/test_m51_android.ps1` → `tools/test_android.ps1`,
serial/model terverifikasi, SDK eksplisit, isolated package `.integration`,
`KASIR_INTEGRATION_TEST=true`, worker fixture paused dan `--no-uninstall`.
Wrapper mengaudit semua hash berkas bisnis/arsip/key lama pada ordinary,
.integration dan .skybee sebelum/sesudah; tidak hanya DB baru milik test.
WorkManager DB dan gate lock dikecualikan sebagai metadata transport/runtime.
TV awake sementara dikembalikan ke snapshot setelah setiap suite.

SourceR4:1013 file, manifest SHA256
`c91469fb35619fa438993234b9233ee072472b86c4e39dc7796d1cb453d5574c`.
Poco prefs awal r2/r3 lalu LANr3, lifetimeR4; tambahan worker guard R4 tidak
mengubah jalur integration yang worker-nya paused. Source tidak diedit selama
queue native. ControllerR3 dijeda sesudah audit akhir PocoLAN melalui hold
manifest, lalu dipulihkan persis; traceback missingmanifest adalah pause
controller, bukan assertion native gagal.

| Perangkat | Prefs/security/migrasi | LAN/filter | FGS/lifetime | Audit akhir |
| --- | --- | --- | --- | --- |
| Poco F6 |4/4 melalui r2(3)+r3(1), termasuk54/55→56 |7/7r3 |1/1r4 | Semua hash lama cocok, control off |
| Realme C11 |4/4r4 |7/7r4 |1/1r4 | Semua hash lama cocok, control off |
| DV8910 |4/4r4 |7/7r4,8:31 |1/1r4,35detik | Semua hash lama cocok, awake restored, control off |

Native LAN menjalankan host/client TLS sesungguhnya pada masing-masing device,
dengan SQLCipher dan platform native, melalui service aplikasi. Ini bukan
klaim dua UI pada dua HP berkomunikasi untuk fitur filter+18. Bukti fisik dua
HP/WAN terputus/host terkunci pada M5.5+17 tetap bukti tersendiri; full-shift
8 jam, reboot host dan semua variasi OEM/TalkBack/printer/Drive belum ditutup.

Semua10 interval wrapper ditutup exit0,12 kasus per device; ringkasan
`native-summary-final.json` memeriksa count pada log dan seluruh pasangan hash,
bukan statusstring saja. Baseline hash per interval: Poco1514/1514/1514/1533,
Realme498/498/517, DV1362/1362/1381. Bertambahnya baseline berasal dari artefak
baru milik test sebelumnya, tidak dihitung sebagai file bisnis baru pengguna.
Realme LAN8:56/lifetime45detik; DVLAN8:31/lifetime35detik.

Sesudah queue exit, source R4 diverifikasi dan diarsipkan. Formatter read-only
pada778file menemukan7file kandidat dan3file legacygemini. Hanya7kandidat
tersebut diformat; legacygemini/gemini2 tidak diubah. Verifikasi format ulang0
perubahan, analyzer final bersih dan24 regresi lulus. `source-provenance-final.json`
membatasi delta pascanative tepat7 path format, bukan perubahan logika baru.
Manifest source final1013 file SHA256
`47089ebc0c0c5f5ef791ed514b87ba240b452cb491670058e95905080f171ff6`.

## Perlindungan .skybee sebelum update

Poco terpasang awal0.5.4+16/skema54. APK lama dibaca kembali dan sertifikat
SHA256 cocok kandidat:
`002029d011716641cfb6c8490df92d309920c38be4150770ed14423dd37fcd4c`.
Debugger compiler untuk APK lama memakai worktree baca-saja e57aa7b+16;
tidak ada hot reload/restart, build atau install dari worktree itu.

Pengguna menyelesaikan Owner verification asli. Safety archive dibuat lewat
work gate dan database exclusive yang berlaku, tanpa retensi/penghapusan arsip
lama, kemudian inspect/verify/dispose native memverifikasi crypto, bisnis dan
ledger. Tidak ada restore live. Arsip3.230.077byte, SHA256
`4f9baaa78ec8d91651251d6bbc6447fe222f2fb5180bf76dfdc0611ba8f23220`.
Ringkasan:107produk,52sale,10member,53cart_drafts, bukan asumsi seed.

Salinan terenkripsi dan kode pemulihannya disimpan secara lokal di lokasi
terpisah.
Readback byte/hash cocok; native inspect kedua memakai recovery dari salinan
eksternal juga PASS. Recovery/PIN/key tidak ditulis ke Markdown, log atau chat.
Input ADB exec-in awal mismatch transport, diperbaiki ke shell-T/stdin sesudah
probe nonrahasia dan pemeriksaan byte; tidak diperlakukan sebagai backup PASS.
Bukti aman: `skybee-protection-native.json`, `skybee-protection-external.json`.

Preflight baru mempertahankan semua fakta lama54/55→56 di bawah satu lease:
capture seluruh kolom/baris, migrate, compare, FK dan quick_check. Prepared proof
memungkinkan retry setelah interruption; tamper/unknown schema diblokir.
Worker yang dipicu package-replaced menunggu proof foreground lengkap sebelum
membuka DB. DB hilang dengan marker lama ditolak tanpa membuat toko kosong.
Fresh seed hanya untuk instalasi yang benar-benar baru. Riwayat marker lama
serta alur audit13→14 tidak diubah.

## Build, pemasangan dan bukti pixel akhir

Ketiga APK final0.5.6+18 lulus identitas package/launcher, sertifikat, notification
resource, tigaABI dan ELF/ZIP16KiB. Ordinary release non-debuggable tetapi masih
memakai sertifikat pengembangan yang ada; bukan penandatanganan distribusi M6.
Ordinary debug/release hanya build, tidak dipasang ke package operasional HP.

| Artefak | Berkas final | SHA256 |
| --- | --- | --- |
| Ordinary debug | [kasir-0.5.6-18-ordinary-debug-final.apk](../build/filter-display/kasir-0.5.6-18-ordinary-debug-final.apk) | `d35f8e3041dd8fd81a99ac934be4d526a87522baa3d656e4d9ce09355af0c3ed` |
| Ordinary release | [kasir-0.5.6-18-ordinary-release-final.apk](../build/filter-display/kasir-0.5.6-18-ordinary-release-final.apk) | `239bc532be082933675139e56d6a827e2789d40c905cfa3a4d5709a4f2f17235` |
| Eksplorasi .skybee debug | [skybee-kasir-0.5.6-18-debug-final.apk](../build/filter-display/skybee-kasir-0.5.6-18-debug-final.apk) | `2f5aab308b591bb993db6d5a533c42fe8cbdc475281401d311c7d660953fe66a` |

**Poco .skybee sudah diperbarui in-place16→18, skema54→56.** Sebelum first launch,
59 hash berkas privat lama seluruhnya sama. Preflight memverifikasi semua fakta
pada125 tabel lama, FK dan quick_check. Sesudah launch,45 berkas key/preferensi/
arsip lama juga cocok. Tidak ada reset, uninstall, downgrade atau restore langsung.
Bukti: `skybee-installed-update.json`, `skybee-installed-upgrade-proof.json`,
`skybee-key-archive-comparison.json`. Native crypto lama yang dipakai membuka
DB tetap sah; toko, transaksi, config, credential, pairing dan draft lama
masuk dalam perbandingan seluruh kolom/baris, bukan hanya jumlah produk.

Opt-in screenshot awalfalse diverifikasi lalu diaktifkan melalui callback UI
Switch dan Simpan. PixelPNG diperiksa melalui viewer pada Kasir, Filter,
Tampilan Sistem/Sedang, Gelap/Besar, Jadwal/Besar, Terang/Sedang, galeriDEMO,
kembali dari PIN, resume/cold start serta Pengelolaan Pemilik sesudah auth asli.
Contoh teknis ada di `build/filter-display/screenshots/`; bukan checklist desain
lengkap yang akan diambil pengguna. Route PIN nyata hanya diuji FLAG_SECURE,
tidak difoto. Back asli melepas flag dan Kasir kembali dapat ditangkap.

Jadwal memiliki satu timer saat aktif, nol ketika background, satu sesudah
warm resume PID yang sama. Coldstart PIDberbeda mempertahankan Jadwal/Besar,
Asia/Jakarta dan optintrue serta screenshot Kasir berisi, cart lama tetap ada.
Pengaturan akhir dikembalikan **Sistem/Sedang/optintrue**, diverifikasi ulang pada
native SharedPreferences30 November dan pixel Kasir. Tidak ada checkout/reset
keranjang untuk pemeriksaan screenshot. Tidak ada hotreload/restartkode.

Autentikasi Owner29 November diterima service dan scope browsing sudah tidak
SECURE, tetapi guard tangkapan awal mencari judul Kelola sementara judul nyata
adalah Pengelolaan. Guard diperbaiki agar memeriksa empat menu Pemilik yang
sebenarnya; tidak mengubah authorization. Sesudah proses app berakhir malam,
30 November APK terpasang diperiksa SHA-nya masih sama, app dibuka kembali, gate
PinScreenasli diterima dan PNGPengelolaan benar-benar berisi. Tidak ada PIN
aktual dibaca/ditebak. Frame input/IME yang belum selesai ditolak guard lalu
ditunggu; keyevent HOME ADB ditolak, intent HOME berhasil sehingga warm resume
memiliki bukti PID/lifecycle tersendiri. Kontrol callback UI dan widget tests
bukan bukti IME/TalkBack/scannerfisik. Semua loggagal harness dipertahankan.

APK build awal18 sebelum helper/worker guard adalah **stale**; artefak yang
diserahkan hanya berkas `*-final.apk`. Tidak ada publikasi/push atau instalasi
ordinary dalam pekerjaan ini. Manifest1013 file source final mengikat artefak;
source R4 native berbeda hanya formatting tujuh file yang dicatat provenance.

## Handoff dan batas yang masih terbuka

Dokumen desain tunggal:
[ALUR_LENGKAP_APLIKASI_SKYBEE](ALUR_LENGKAP_APLIKASI_SKYBEE.md), memuat peran/mode,
field, validasi, draft/commit, error/retry, Mermaid,111file source map dan
checklist screenshot ber-ID. Inventaris510 surface bukan kunjungan runtime
seluruh kombinasi. Footer Pengelolaan tentang fitur tahap berikut masihteks
historis; printer/backup sebenarnya tersedia pada jalur yang dijelaskan guide.
Tidak dilakukan redesign menyeluruh sebelum keputusan pengguna.

Integrasi source ke checkout asli dilakukan selektif terhadap manifest2284file,
dengan guard hash untuk runtime dan penyimpanan seluruh body dokumen asli yang
berubah pada sif. Hasil final integrasi/evidence dicatat pada checkpoint dan
`build/filter-display-parallel/integration-result.json`; source kedua checkout
harus cocok dengan manifest1013 file sebelum handoff selesai.

**Arahan eksplisit30 November: full-shift ditunda sampai pengguna memberi
instruksi untuk memulainya.** Tidak ada run8 jam aktif/terjadwal. M5.5 keseluruhan
belum ditutup; background panjang/deepdoze, reboot host, latensi fisik berulang,
dua UI filter18 lintas dua HP serta hardware/akun yang tidak diuji tetap terbuka.
Tidak ada klaim M6 atau seluruh aplikasi selesai. Hasil M5.5fisik+17 tetap
terpisah dari native+18 masing-masing perangkat dan tidak dijumlah sebagai8 jam.
