# Kebijakan penerimaan kinerja SkyBee

Kebijakan **bertingkat v1** disetujui Pemilik pada penerimaan M5.13.2.
Terapkan pada pengujian berikutnya dan penilaian ulang bukti yang memenuhi
syarat. Arsip hasil lama tetap memakai interpretasi ambang asal.

| Profil dan beban representatif | Quick p95 maks. | Deep p95 maks. | Thumbnail dingin p95 maks. |
| --- | ---: | ---: | ---: |
| Perangkat berkemampuan tinggi | 1.000 ms | 2.000 ms | 1.500 ms |
| Perangkat terbatas, normal 100–1.000 SKU | 1.200 ms | 2.000 ms | 1.500 ms |
| Perangkat terbatas, besar 5.000 SKU | 1.500 ms | 2.500 ms | 1.500 ms |
| Perangkat terbatas, stress 10.000 SKU | 1.800 ms | 3.000 ms | 2.500 ms dengan cakupan foto penuh |

Sasaran Quick untuk stress perangkat terbatas adalah ≤1.500 ms. Batas keras
tetap 1.800 ms. Selain stress 10.000 SKU dengan foto penuh, batas thumbnail
dingin 1.500 ms. Thumbnail hangat selalu ≤500 ms. Kelompokkan perangkat
berdasarkan kemampuan terukur dan beban. Jumlah SKU adalah titik uji
representatif. Uji beban normal bila relevan dan beri status belum diukur
pada tier tanpa bukti. Kebijakan ini tidak mengubah perilaku runtime.

Quick diukur dari input terakhir hingga hasil teks dapat digunakan, termasuk
debounce adaptif, antrean, SQL, ranking dan render. Laporkan debounce tersendiri
apabila tersedia dan pertahankan durasi penuh untuk penilaian. Deep diukur
dari tindakan pencarian hingga hasil terlihat. Thumbnail diukur dari baris
teks yang bisa digunakan hingga bitmap nyata. Pertahankan timeout dan sampel
gagal dalam bukti. Foto, termasuk foto hilang atau rusak, tidak menghalangi
teks/aksi, pemindaian barcode, checkout dan navigasi. Pemindaian barcode
tepat memakai jalurnya sendiri tanpa debounce pencarian teks. Kontrak
akurasi, batas operasional yang sudah berlaku, stok dan transaksi tetap wajib.

Target overhead p95 scan dan commit layanan tetap ≤10% terhadap baseline
sebanding. Laporkan persentase dan selisih ms. Jika kenaikan >10% dan ≤50 ms,
tinjau konsistensi, variasi, batas absolut yang berlaku dan dampak praktis.
Hanya persetujuan eksplisit Pemilik yang dapat menerima toleransi tersebut.
Catat sebagai toleransi dengan target 10% terlampaui. Kenaikan material yang
persisten dan melewati kedua kriteria, pelanggaran batas absolut, atau
kegagalan akurasi/stabilitas menghalangi penerimaan. Commit layanan berbeda
dari latensi pembayaran end-to-end. Simpan rujukan baseline rilis untuk
mendeteksi akumulasi overhead antar milestone.

## Batas putaran penyempurnaan

Sebelum pekerjaan optimasi dimulai, klasifikasikan penyebab dan kompleksitas,
tentukan anggaran pengujian/upaya dan gunakan kembali bukti yang sah.

| Kompleksitas | Putaran maksimum |
| --- | ---: |
| Ringan, penyebab diketahui | 2 |
| Menengah, perlu profiling | 3 |
| Kompleks, melibatkan beberapa komponen | 5 |

Setiap putaran meliputi profiling atau bukti, satu koreksi terarah,
pengujian dampak dan evaluasi. Berhenti lebih dini apabila sasaran tercapai
atau manfaat tambahan tidak proporsional. Saat mencapai batas, simpan
perbaikan terverifikasi dan hasil mentah, laporkan diagnosis, dan pertahankan
status OPEN bila gerbang wajib gagal. Pemilik menentukan revisi ambang atau
putaran tambahan setelah berdiskusi dengan ChatGPT. Instruksi finalisasi
M5.13.2 menetapkan **nol putaran tambahan**.
