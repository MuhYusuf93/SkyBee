# Indeks artefak milestone SkyBee

Data byte, status terakhir dan path representatif ada di
[katalog APK](APK_ARCHIVE_CATALOG.json). Alias lengkap dan beberapa versi
pada satu path tersedia lewat `find` dari [panduan arsip](ARCHIVE_POLICY.md).

| Riwayat | Artefak dan ketergantungan | Cara memakai |
| --- | --- | --- |
| M5.7.4 · CLOSED · `0.5.17+99 / V96` | [APK integrasi, profile, operasional dan mandiri](evidence/m574/builds.json) | Rilis mandiri T0 lokal, artefak uji T1. [Bukti Poco](evidence/m574/poco-rollout.json). |
| M5.8.4 · CLOSED — ACCEPTED BY OWNER · 0.5.17+98 / V95 | [APK mandiri](evidence/m584/closure/skybee-apk.json) | T1 lokal. +98 terpasang in-place di Poco F6. |
| M5.8.4 · Kandidat teruji · `0.5.17+98 / V95` | [P7 +97](evidence/m584/targeted/builds.json) dan [P8 +98](evidence/m584/targeted8/builds.json) | T1 lokal, profile integrasi dan release biasa. Verifikasi setiap SHA-256. |
| M5.8.4 · histori `0.5.17+96 / V95` | [Finalisasi V95](evidence/m584/managed/builds.json) | T1 lokal. Bedakan APK +95 dan +96 serta mode dan SHA-256. |
| M5.8.4 · histori `0.5.17+94 / V94` | [Dasar dan kandidat awal](evidence/m584/builds.json) · [Putaran 4–6, UI, kamera dan release](evidence/m584/continuation/builds.json) | T1 lokal. Cocokkan hash, karena beberapa APK berbeda memakai +94. Hanya paket integrasi untuk uji. |
| M5.13.2 · `0.5.17+93 / V94` | APK operasional, fixture dan mandiri. Rilis +92/V93 resmi dipertahankan sebagai baseline. [Lineage dan identitas](M5132_SCHEMA_RECONCILIATION.md) · [Penerimaan](M5132_ACCEPTANCE.md) | T1, simpan lokal dan cocokkan SHA-256. Paket fixture dipakai untuk uji perangkat. APK mandiri dan checkpoint hanya untuk alur pembaruan yang diotorisasi. |
| M5.6.1 · `0.5.17+91 / V92` | APK mandiri +91 dan rollback +90. [Penerimaan](M561_FINAL_REFINEMENT.md) · [Rollout +91](evidence/m561-final/rollout-poco-91.json) | T1, tetap lokal. Verifikasi SHA-256 sebelum pembanding atau pengujian versi. |
| M5.13.2 · eksperimen Foto Produk | APK profil eksperimen +58 pada worktree `photo-experiment`. | Pembanding opsional jika acceptance nanti perlu perilaku eksperimen lama. Gunakan aplikasi dan dataset uji yang disetujui saat pekerjaan sebenarnya. |
| M5.15.2 · audit startup +66/V78 | APK diagnostik historis pada `build/m5152-audit/skybee-66.apk`. | B01 terverifikasi terpisah di Dropbox dan MEGA. Pemulihan otomatis menggunakan Dropbox. Bukti startup tetap lokal. |
| M5.8, M5.10 dan kelompok fixture integrasi lama | APK +18, dua blob lama dan pemetaan versi. Runner M5.8 dan `tools/run_m510_android.py` dapat membutuhkan APK prior untuk kasus exact-binary. | T3, lima blob CAS lama tetap lokal. Gunakan `find` dan verifikasi hash sebelum pemulihan. |
| M5.16.4 dan M5.17–M5.17.3 | APK prior fixture +79, 155 pemetaan lanjutan, APK pembanding printer fisik. [Bukti printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md) | Pulihkan hash yang diminta runner. Path M5.17.3 `build/m5173/native-legacy/dv/dv-prior.apk` tercatat eksplisit. |

## Contoh persiapan tanpa implementasi

**Foto Produk.** Pembanding stabil +91 tersedia lokal. APK eksperimen +58
tersedia lokal dan bersyarat bila perlu mereproduksi perilaku eksperimen.
Artefak Dropbox historis tidak diperlukan berdasarkan skenario saat ini.

**M5.18 · Bahan Baku & Resep.** Baseline +91/V92 dan rollback +90/V92
tersedia lokal. Artefak migrasi, persediaan dan keuangan exact-binary
bersyarat pada rancangan penerimaan. Jika hash Dropbox diperlukan,
tooling akan mengambil dan memverifikasi APK saat bekerja. Saat ini
tidak ada APK historis yang perlu diunduh.
