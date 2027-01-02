# Rangkuman: tab Broker 2x2 dan kondisi "Jenuh bawah"

24 Des 2026. Dua fitur dalam satu cabang, dikerjakan terpisah: tab Broker dulu (B1, B2), lalu Jenuh bawah (J1 sampai J4).

Kanvas desktop: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg
- Artboard 9c `TabBroker`: tab Broker di Detail.
- Artboard 9 `KondisiJenuh`: tab kelima "Jenuh bawah" di Detail.
- Artboard 9b `KondisiDaftar`: filter "Jenuh bawah" di Pemindai saham (tab IHSG).

## 1. Status keputusan
| Hal | Status |
|---|---|
| Susunan tab Broker: Big player vs ritel + Broker flow di atas, Net per hari 2x2 di bawah | PUTUSAN Ikhsan 24 Des 2026 13.30 WIB |
| Desain 9, 9b, 9c jadi dasar kode | Diartikan setuju dari pesan Ikhsan 24 Des 2026 14.04 WIB ("seperti biasanya kalau sudah fix") |
| Semua ambang (20, persentil 10, 3%, 1,2 kali, 5 hari, Rp5 miliar, 36%) | USULAN, belum terbukti. Beri komentar USULAN di kode |
| SQL 025 (tabel kondisi harian) | DRAF. **Perlu setuju Ikhsan sebelum diterapkan** |
| Simbol ◆ untuk Berbalik | Ada di desain, tetapi bentrok arti, lihat bagian 5 |

## 2. Kenapa kondisi, bukan sinyal beli
Aturan masuk dari kondisi ini diuji pada data harian Yahoo dengan biaya 0,15% beli, 0,25% jual, dan 1 tick:

| Periode | Transaksi | Menang | Rata-rata per transaksi |
|---|---|---|---|
| 2010 sampai 2019 | 157 | 41% | −1,20% |
| 2020 sampai 2026 | 95 | 42% | −1,16% |

Dari 324 kombinasi ambang (minimal 100 transaksi), tidak ada yang untung. Karena itu app hanya menampilkan kondisi: tanpa harga masuk, cut loss, target, dan tanpa kata "beli" selain di kalimat peringatannya. Keterbatasan uji: saham yang sudah delisting tidak ikut, jadi hasil aslinya bisa lebih buruk.

## 3. Tab Broker (9c)
- Baris atas: **Big player vs ritel** 500 px, **Broker flow** mengisi sisa lebar.
- Baris bawah: **Net per hari** selebar halaman, empat grafik 2x2 tanpa gulir: net semua (lot), net asing (lot), net Big (%), net ritel (%).
- Dua grafik sebaris memakai skala yang sama supaya tinggi batangnya bisa dibandingkan.
- Kursor di satu hari menyorot hari yang sama di keempat grafik dan menampilkan nilainya di kanan judul.
- Big player vs ritel: angka yang sama tidak ditulis dua kali. Tiga batang, lalu tabel Kelompok, Arah, Broker beli, Broker jual.

## 4. Jenuh bawah (9 dan 9b)
| Kondisi | Arti | Lama tampil |
|---|---|---|
| ◇ Pantau | Jenuh bawah dan dekat support | hari itu + 5 hari bursa |
| ◆ Berbalik | Sesudah Pantau, tiga syarat balik terpenuhi | hari itu + 4 hari bursa |
| ✕ Batal | Tutup di bawah support | hari itu saja |

**Detail saham:** tab kelima "Jenuh bawah" (tiga kolom: Kondisi sekarang, Syarat, Riwayat 60 hari bursa), tag di samping harga yang membuka tab itu, garis support dan penanda di chart, simbol di watchlist.

**Tab IHSG:** tanpa panel baru. Chip "◇ Jenuh bawah n" di Pemindai saham membuka tabel sendiri. Simbol juga tampil di samping kode pada filter lain, dan strip "Hari ini" memuat jumlahnya.

**Sumber angka:**
- Detail dihitung app dari bar chart yang sudah dimuat. Tidak ada kueri baru.
- Watchlist dan tab IHSG dibaca dari tabel server `kondisi_jenuh_harian`. App tidak menghitung angka seluruh saham sendiri (K3), dan kondisi ini butuh minimal 286 bar per saham.
- Selama tabel belum ada, jumlahnya "-" dan simbol tidak tampil. Itu bukan galat.

Contoh isi 23 Des 2026 (109 saham, data Yahoo): 2 Berbalik (BTPS, ADRO), 10 Pantau, 0 Batal.

## 5. Yang perlu diketahui
1. **◆ sudah berarti "netral" atau "tetap"** di Pemindai, berita, Stoch RSI, dan swing. Di watchlist ia berdiri tanpa kata. Paket ini tetap mengikuti desain, tetapi mewajibkan tooltip dan label pembaca layar. Semua simbol diambil dari satu tempat, jadi menggantinya nanti cukup satu baris.
2. **Cabang chat belum ada di `origin/main`** (terakhir commit d11, 24 Des). Cabang itu mengubah `panel_pemindai.dart`, `layar_detail.dart`, `scene_chart.dart`, dan aturan h soal bilah gulir. Karena itu cabang baru berangkat dari sana.
3. **Aksi korporasi:** harga di `price_history` belum tentu disesuaikan. Lonjakan tutup di atas 36% dalam 25 bar terakhir membuat saham ditandai belum bisa dihitung.
4. **App HP** tidak diubah.

## 6. Hasil uji paket ini
- SQL 025 dijalankan di Postgres 16 percobaan (bukan Supabase) dan dibandingkan dengan kode Python acuan: 109 saham pada 8 tanggal akhir, 872 perbandingan, 0 beda. Lama hitung 109 saham sekitar 3 detik.
- Hak akses dicek di database percobaan yang sama: pengguna login hanya bisa membaca, tidak bisa menulis atau memanggil fungsi; tanpa login ditolak.
- Kasus 285 bar, 286 bar, saham tanpa harga, dan harga yang turun seperlima (tiruan stock split) memberi hasil yang diharapkan.
- **Belum diuji:** SQL di Supabase asli, jadwal terhadap jam ingest, dan semua kode Dart (belum ditulis).
