# Analisa saham naik tinggi (rancangan, 17 Des 2026)

Permintaan Ikhsan 17 Des 2026: analisa khusus saham yang sedang naik kuat. App menyaring sendiri 5 saham terbaik dari kategori Big akum. dan sinyal NAIK. Revisi Ikhsan 18 Des 2026: kelimanya ditampilkan dulu dan pengguna memilih mana yang dianalisa Claude (tidak semua langsung dianalisa); hasilnya lalu dipilih 0 sampai 5 untuk disimpan (0 = batal). Alasannya: memilih sendiri bias, dan saat pasar baru naik kandidatnya terlalu banyak.

## Alur
1. Kandidat = baris Pemindai yang lolos filter "Big akum." ATAU bersinyal NAIK (skor aturan 4o, belum di-backtest, bukan prediksi), pada tanggal data terbaru. Saham yang datanya tertinggal tidak ikut.
2. App mengambil paling banyak 5 teratas. Saham yang sudah punya analisa B untuk tanggal itu dilewati dan diganti peringkat berikutnya.
3. Kelima kandidat tampil dulu di dialog "Pilih yang dianalisa" tanpa memanggil Claude. Pengguna mencentang saham yang mau dianalisa (bawaan tidak ada; paling banyak sisa kuota simpan hari itu), lalu menekan "Analisa N terpilih". Hanya saham tercentang yang dianalisa satu per satu menurut urutan peringkat (analisa B, prompt dan validasi yang sama), dengan progres dan tombol batal. Hasil yang lolos validasi TIDAK langsung disimpan. "Tutup tanpa menganalisa" membatalkan tanpa memanggil Claude.
4. Hasil tampil sebagai kartu (zona, SL, TP, keyakinan, argumen). Pengguna mencentang 0 sampai 5, lalu menyimpan. Hanya yang dicentang masuk ke `swing_analisa`; yang tidak dicentang dibuang. Saham yang gagal atau tertolak validasi tampil dengan alasannya dan tidak bisa dicentang.
5. Tidak ada kandidat: layar menulis "tidak ada kandidat" dengan jumlah yang lolos per kriteria, bukan daftar kosong.

## Status keputusan
- PUTUSAN (Ikhsan 17 Des 2026): app yang menyaring 5 terbaik; pengguna memilih 0 sampai 5 sesudah analisa.
- PUTUSAN (Ikhsan 18 Des 2026): sebelum analisa, pengguna memilih dulu mana dari 5 kandidat yang dianalisa Claude; tidak semua langsung dianalisa. Tidak mengubah izin tulis: hanya hasil yang dipilih pengguna yang di-insert.
- USULAN (dipakai bawaan, belum dikonfirmasi): jumlah centang untuk dianalisa dibatasi sisa kuota simpan hari itu (menganalisa lebih banyak dari yang bisa disimpan sia-sia); tidak ada yang tercentang di awal.
- PUTUSAN (Ikhsan 17 Des 2026): "sinyal naik" = sinyal Orbit (aturan awal 4o, belum di-backtest).
- PUTUSAN (Ikhsan 17 Des 2026, naik8): syaratnya Big akum. ATAU sinyal NAIK, bukan keduanya, karena Big akum. hanya terisi untuk saham yang brokernya di-collect sehingga saham yang naik jarang tersorot. Percobaan pertama dengan syarat "keduanya" menghasilkan 0 kandidat.
- PUTUSAN (Ikhsan 17 Des 2026): batas analisa B tersimpan per hari WIB naik dari 5 menjadi 10. Isi satu putaran tetap 5 saham.
- PUTUSAN (Ikhsan 17 Des 2026): tombol "Salin permintaan" di header panel Analisa digantikan tombol "Analisa naik tinggi" (salin permintaan tetap ada di dialog Analisa dengan Claude sebagai "cara lama", dan di panel ringkas Detail).
- PUTUSAN (Ikhsan 17 Des 2026): izin tulis fitur ini termasuk pengecualian analisa otomatis versi B (dicatat di CLAUDE.md aturan b). Tidak ada SQL baru; RLS `swing_analisa_tambah_sendiri_versi_b` sudah cukup.
- PUTUSAN: saham yang gagal atau ditolak validasi tampil dengan alasannya, tidak bisa dicentang, dan tidak diganti peringkat ke-6. Jumlah centang dibatasi sisa kuota hari itu.
- USULAN (dipakai bawaan): urutan peringkat = tingkat (keduanya, lalu NAIK saja, lalu Big akum. saja), lalu rasio skor/maks, skor, rasio volume, kode; Big akum. saja tidak menyaring sinyal netral atau turun (layar menampilkan sinyalnya); saham tertinggal dari tanggal data terbaru tidak ikut; saham yang sudah dianalisa untuk tanggal itu diganti peringkat berikutnya.
- Peringkat bukan penilaian mutu dan bukan saran investasi. Keyakinan Claude belum terkalibrasi, jadi tidak dipakai untuk meranking.

## Batasan yang tetap berlaku
- Kunci global G4 (satu analisa pada satu waktu; kunci batch tetap terpasang selama pengguna memilih kandidat, dan penjaga keluar app tidak menganggap tahap memilih sebagai analisa berjalan), pembatalan G12, validasi G14, dan kuota harian G5 (10 analisa tersimpan per hari WIB, dibagi dengan analisa manual). Analisa yang tidak disimpan tidak terhitung kuota tetapi memakai pemakaian langganan Claude. Jumlah yang boleh dicentang dibatasi sisa kuota hari itu.
- Izin tulis (aturan b): insert `swing_analisa` hanya dari fitur analisa otomatis versi B, hanya setelah lolos validasi. Mode ini dianggap bagian dari fitur yang sama; tidak ada SQL baru. Cakupan izin ini sudah PUTUSAN (17 Des 2026).
- Data broker hanya ada untuk saham ber-B, jadi kandidatnya terbatas pada saham itu.

## Tahap (selesai 17 Des 2026, belum di-push)
- naik1: `lib/core/pemindai/kandidat_naik.dart` memilih dan mengurutkan kandidat; murni, bertes.
- naik2: batas harian analisa B 5 menjadi 10.
- naik3: `analisaTahan` dan `simpanTahan` di notifier analisa B: analisa sampai lolos validasi tanpa menyimpan, lalu simpan terpisah (kuota diperiksa ulang tepat sebelum insert). Analisa tunggal tidak berubah.
- naik4: `analisa_naik_notifier.dart`: putaran 5 saham berurutan, batal, pilih 0 sampai 5, simpan terpilih. Penanda `kunciBatchAnalisaBProvider` menutup celah antar saham (G4).
- naik5: tombol "Analisa naik tinggi", dialog hasil (centang, rencana ringkas, tag status), penjaga keluar app ikut menjaga putaran dan hasil yang belum dipilih.

- naik9 (18 Des 2026): keadaan `NaikPilih`; `mulai()` hanya memuat kandidat, `alihAnalisa` mencentang, `analisaTerpilih` menganalisa yang dipilih; dialog "Pilih yang dianalisa"; tes notifier, widget, dan penjaga keluar.

## Belum
- Belum diuji dengan Claude sungguhan di `.exe` (tes memakai penjalan palsu). Satu putaran memakai satu kali pemakaian langganan Claude per saham yang dicentang (paling banyak 5) walau yang disimpan lebih sedikit.
- Hasil yang menunggu dipilih hanya ada di memori app; menutup app membuangnya (penjaga keluar menanyakan dulu).
- Tidak ada di HP.
