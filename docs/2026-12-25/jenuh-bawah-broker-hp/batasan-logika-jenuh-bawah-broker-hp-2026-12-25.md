# Batasan logika HP

Beri komentar `// HB<n>` atau `// HJ<n>`. **(U)** = USULAN, tulis "USULAN" di komentar. Batasan hitungan JB1 sampai JB9, JB11, JB13, dan JB17 di `docs/2026-12-24/jenuh-bawah-broker/` tetap berlaku.

## Umum
**HU1.** Warna baru hanya di `warna_seluler.dart`: Berbalik #7CC0FF, Batal #C3C9DB, dan latar tipisnya. Pantau memakai `kunyit` dan `kunyitTipis`. Tanpa scrollbar, sentuh minimal 48 px, tanpa huruf kapital semua, tanpa ▲▼ (pakai `PenandaArah`).

**HU2.** Teks sistem sampai 200% tidak boleh memotong angka atau kata. Bila tidak muat, baris turun.

**HU3.** Animasi garis support hanya sekali saat bagian dibuka dan mati bila `disableAnimations`.

## Broker
**HB1. Urutan bagian Broker:** Broker summary, Big akum/ritel (`KategoriBigRitelHp`), Big player vs ritel, Broker flow, Net per hari. Yang berubah hanya Broker flow dan Net per hari bertukar tempat. Syarat tampil (`brokerMati`, `brokerCollectProvider`) tidak berubah.

**HB2. Big player vs ritel** punya pilihan Latest, 7D, 1M, 3M. Bawaan 1M (U). State sendiri, tidak mengubah Broker summary. Kuncinya `(kode, rentang: RentangBroker.label, investor: 'all')`.

**HB3.** Tiga balok dari garis nol: ke atas net beli, ke bawah net jual, skala sama. Angka lot satu kali saja, di balok; bila balok terlalu pendek, angkanya di luar balok. Di bawahnya tabel Beli dan Jual dengan broker penyumbang. Satu kalimat arah di atas, dari `hitungTop5` yang ada. Kelompok tanpa data "-", nol sungguhan "0".

**HB4.** Broker terbaca belum semua: tag Sebagian dan kalimat "Baru x dari y broker terbaca, angkanya bisa berubah."

**HB5. Net per hari** menampilkan empat grafik bertumpuk: Semua broker (lot), Asing (lot), Big player (% transaksi), Ritel (% transaksi). Pilihan 5, 15, 30 hari, bawaan 15 (U), menggantikan `hariNetHp` = 5.

**HB6. Satu hari terpilih untuk keempat grafik.** Bawaan hari terakhir. Dipindah dengan panah kiri kanan atau ketuk kolom. Panah berhenti di ujung. Ganti saham atau rentang: kembali ke hari terakhir. Pakai `indeksSorot`, `geserSorot`, `skalaBarisNet`, dan `nilaiSelNet` di `lib/core/broker/grafik_net.dart`.

**HB7. Skala** sama untuk dua grafik lot, dan sama untuk dua grafik persen. Skalanya ditulis di bawah.

**HB8. Tanda hari** tidak berubah artinya: perlu cek (tetap dihitung), bolong, janggal (tidak dihitung). Nilai hari terpilih yang bolong atau janggal ditulis "bolong" atau "janggal", tidak pernah 0. Net asing kosong menulis alasan yang ada sekarang.

**HB9.** Ketuk kolom pada 30 hari hanya selebar sekitar 11 px, jadi panah wajib selalu ada. Label pembaca layar memuat tanggal, nilai, dan tanda hari.

## Jenuh bawah
**HJ1. Satu sumber.** Ikon, kata, warna, dan warna teks di atas blok ada di satu berkas `lib/ui/tema_seluler/`. Kata sama dengan desktop: Pantau, Berbalik, Batal. Ikon digambar dengan `CustomPainter`: Pantau turun lalu datar di atas lantai, Berbalik kurva U di atas lantai, Batal garis menembus lantai.

**HJ2. Detail, pilihan ketiga di Lebih dalam:** Broker, Teknikal, Jenuh bawah. Label "Teknikal saham" menjadi "Teknikal" supaya tiga pilihan muat. Tambah chip lompat "Jenuh bawah" sesudah Broker. Tidak ada untuk IHSG.

**HJ3. Sumber data.**
- Isi bagian Jenuh bawah: `hasilJenuhBawahProvider(kode)`, dipantau hanya saat bagian itu dipilih (U), supaya membuka Detail tidak selalu mengunduh 1.300 bar.
- Pil di bawah harga dan garis support di chart: dari hasil itu bila sudah ada, selain itu dari `kondisiSahamProvider(kode)` (server). Keduanya tidak ada: tidak ditampilkan.
- Bila hasil app dan server berbeda pada tanggal yang sama, itu galat JB9: catat di laporan, jangan disembunyikan.

**HJ4. Blok lantai support.** Blok warna kondisi memuat Support, Tutup, dan jarak dalam persen. Garis harga tutup 30 hari berada di atas blok; tepi atas blok adalah support, jadi garis menembus blok bila tutup di bawah support. Lingkaran kecil menandai hari mulai.

**HJ5. Syarat.** Dua kelompok (Pantau, Berbalik) masing-masing tiga syarat dengan tanda terpenuhi atau belum, nilai, ambang, dan alat ukur batas. Isi dan tanggalnya dari `kelompokSyaratJenuh`. Kelompok Berbalik menunjukkan tiga batang histogram terakhir.

**HJ6. Riwayat 60 hari bursa.** Pita: Pantau pendek, Berbalik tinggi, Batal ke bawah. Daftarnya dari `riwayatJenuh`. Kosong: "0 kondisi dalam 60 hari bursa terakhir."

**HJ7. Lima status** dari `statusJenuh` di `model_tab_jenuh.dart`. Belum dihitung menulis alasan dari `teksBelumDihitung`. Basi tetap menampilkan hasil dengan tanggalnya. Dimatikan memakai `jenuhBawahDimatikanProvider`.

**HJ8. Kalimat wajib** `kalimatKondisiJenuh` selalu tampil di Detail, layar daftar, bagian saring saat chip aktif, dan lembar istilah. Tidak ada kata yang mengajak membeli.

**HJ9. Saring saham.** Chip "Jenuh bawah" sesudah "Sinyal turun", jumlahnya Pantau + Berbalik + Batal, tanpa data "-". `PilihanSaring` sekarang terikat ke `FilterOrbit`; jangan menambah nilai palsu ke `FilterOrbit`. Datanya dari `barisPemindaiProvider`.

**HJ10. Layar daftar.** Tiga blok jumlah yang lebarnya mengikuti jumlah (ada lebar terkecil supaya katanya muat) dan bisa diketuk untuk menyaring; ketuk lagi untuk melepas. Urutan: Terbaru (bawaan, sama dengan `UrutanJenuh.bawaan`), Dekat support, Kode. Tiap baris: ikon, kode, kata dan umur, tutup, perubahan, lintasan jarak, support, syarat yang kurang, dan catatan JB8.

**HJ11. Lintasan jarak** berskala sama untuk semua baris. Jarak lebih besar dari lebar layar dipotong di ujung, angkanya tetap asli. Harga di bawah support tampil di kiri garis support.

**HJ12. Status daftar** dari `statusJenuh` di `daftar_jenuh.dart`: Sebagian menulis "n saham belum masuk, jadi belum dihitung."; Kosong "Kondisi hari ini belum dihitung di server."; nol sungguhan "0 saham dalam kondisi jenuh bawah."

**HJ13. Watchlist saya.** Baris tambahan berisi ikon, kata, dan umur hanya di saham yang punya kondisi. Tinggi kartu lain dan urutannya tidak berubah.

**HJ14. Lembar istilah** ditambah di `Istilah`, dibuka dari tanda tanya dan "Apa artinya?".

**HJ15. Tanpa notifikasi.** Kondisi jenuh bawah tidak masuk ringkasan malam, badge, atau notifikasi.
