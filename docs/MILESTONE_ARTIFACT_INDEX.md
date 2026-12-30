# Indeks artefak milestone SkyBee

Data byte, status terakhir dan path representatif ada di
[katalog APK](APK_ARCHIVE_CATALOG.json). Alias lengkap dan beberapa versi
pada satu path tersedia lewat `find` dari [panduan arsip](ARCHIVE_POLICY.md).

| Riwayat | Artefak dan ketergantungan | Cara memakai |
| --- | --- | --- |
| M5.6.1 · `0.5.17+91 / V92` | APK mandiri +91 dan rollback +90. [Penerimaan](M561_FINAL_REFINEMENT.md) · [Rollout +91](evidence/m561-final/rollout-poco-91.json) | T1, tetap lokal. Verifikasi SHA-256 sebelum pembanding atau pengujian versi. |
| M5.13.2 · eksperimen Foto Produk | APK profil eksperimen +58 pada worktree `photo-experiment`. | Pembanding opsional jika acceptance nanti perlu perilaku eksperimen lama. Gunakan aplikasi dan dataset uji yang disetujui saat pekerjaan sebenarnya. |
| M5.15.2 · audit startup +66/V78 | APK diagnostik historis pada `build/m5152-audit/skybee-66.apk`. | Kandidat B01. Status aktual mengikuti manifest privat, dan bukti startup tetap lokal. Pembanding versi yang lebih baru ada pada riwayat proyek. |
| M5.8, M5.10 dan kelompok fixture integrasi lama | APK +18, dua blob lama dan pemetaan versi. Runner M5.8 dan `tools/run_m510_android.py` dapat membutuhkan APK prior untuk kasus exact-binary. | T3, lima blob CAS lama tetap lokal. Gunakan `find` dan verifikasi hash sebelum pemulihan. |
| M5.16.4 dan M5.17–M5.17.3 | APK prior fixture +79, 155 pemetaan lanjutan, APK pembanding printer fisik. [Bukti printer](PRINTER_LABEL_COMPATIBILITY_HANDOFF.md) | Pulihkan hash yang diminta runner. Path M5.17.3 `build/m5173/native-legacy/dv/dv-prior.apk` tercatat eksplisit. |

## Contoh persiapan tanpa implementasi

**Foto Produk.** Pembanding stabil +91 tersedia; APK eksperimen +58 tersedia
untuk perbandingan bersyarat. Simpan fixture produksi dan eksperimen
terpisah. Tidak ada APK historis yang perlu diunduh sebelum memulai
pekerjaan ini.

**M5.18 · Bahan Baku & Resep.** Baseline +91/V92 dan rollback +90/V92
tersedia. Tentukan kebutuhan exact-binary untuk migrasi, persediaan serta
keuangan ketika penerimaan M5.18 dirancang. Tidak ada APK historis yang
perlu diunduh sebelum memulai pekerjaan ini.
