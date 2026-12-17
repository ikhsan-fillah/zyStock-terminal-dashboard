# Analisa saham naik tinggi (rancangan, 17 Des 2026)

Permintaan Ikhsan 17 Des 2026: analisa khusus saham yang sedang naik kuat. App menyaring sendiri 5 saham terbaik dari kategori Big akum. dan sinyal NAIK, menganalisa semuanya, lalu pengguna memilih 0 sampai 5 untuk disimpan (0 = batal). Alasannya: memilih sendiri bias, dan saat pasar baru naik kandidatnya terlalu banyak.

## Alur
1. Kandidat = baris Pemindai yang lolos filter "Big akum." DAN bersinyal NAIK (skor aturan 4o, belum di-backtest, bukan prediksi), pada tanggal data terbaru. Saham yang datanya tertinggal tidak ikut.
2. App mengambil paling banyak 5 teratas. Saham yang sudah punya analisa B untuk tanggal itu dilewati dan diganti peringkat berikutnya.
3. Kelima saham dianalisa satu per satu (analisa B, prompt dan validasi yang sama), dengan progres dan tombol batal. Hasil yang lolos validasi TIDAK langsung disimpan.
4. Hasil tampil sebagai kartu (zona, SL, TP, keyakinan, argumen). Pengguna mencentang 0 sampai 5, lalu menyimpan. Hanya yang dicentang masuk ke `swing_analisa`; yang tidak dicentang dibuang. Saham yang gagal atau tertolak validasi tampil dengan alasannya dan tidak bisa dicentang.
5. Tidak ada kandidat: layar menulis "tidak ada kandidat" dengan jumlah yang lolos per kriteria, bukan daftar kosong.

## Status keputusan
- PUTUSAN (Ikhsan 17 Des 2026): app yang menyaring 5 terbaik; pengguna memilih 0 sampai 5 sesudah analisa.
- USULAN (dipakai bawaan, belum dijawab): "sinyal naik" = sinyal Pemindai (skor 4o); urutan peringkat = rasio skor/maks, lalu skor, lalu rasio volume, lalu kode; saham tertinggal tidak ikut; saham yang sudah dianalisa diganti peringkat berikutnya.
- Peringkat bukan penilaian mutu dan bukan saran investasi. Keyakinan Claude belum terkalibrasi, jadi tidak dipakai untuk meranking.

## Batasan yang tetap berlaku
- Kunci global G4 (satu analisa pada satu waktu), pembatalan G12, validasi G14, dan kuota harian G5 (5 analisa tersimpan per hari WIB, dibagi dengan analisa manual). Analisa yang tidak disimpan tidak terhitung kuota tetapi memakai pemakaian langganan Claude. Jumlah yang boleh dicentang dibatasi sisa kuota hari itu.
- Izin tulis (aturan b): insert `swing_analisa` hanya dari fitur analisa otomatis versi B, hanya setelah lolos validasi. Mode ini dianggap bagian dari fitur yang sama; tidak ada SQL baru. Perlu konfirmasi Ikhsan bahwa cakupan izin itu cukup.
- Data broker hanya ada untuk saham ber-B, jadi kandidatnya terbatas pada saham itu.

## Tahap
- naik1 (selesai): `lib/core/pemindai/kandidat_naik.dart` memilih dan mengurutkan kandidat; murni, bertes.
- naik2: memisahkan "analisa sampai lolos validasi" dari "simpan" di notifier analisa B tanpa mengubah perilaku analisa tunggal.
- naik3: notifier batch (5 saham berurutan, progres, batal) dan simpan hasil terpilih.
- naik4: layar (tempat entri, kartu hasil, centang 0 sampai 5, simpan).
