# Pengukuran gap pada riwayat harga (17 Des 2026)

Dijalankan atas persetujuan Ikhsan 17 Des 2026: kueri BACA-SAJA ke `price_history` lewat `execute_sql` (izin kueri baca-saja yang lama sudah habis; izin ini untuk pengukuran gap saja). Tidak ada tulis.

## Data
- 155 saham (tanpa simbol makro), 177.398 bar harian, 31 Okt 2016 sampai 16 Des 2026. Tidak ada nilai kosong, volume nol, atau harga naik lebih dari 35% sehari; 5 hari turun lebih dari 35% (dikeluarkan dari pengukuran). Dua baris OHLC tidak logis.
- Apakah harga sudah disesuaikan untuk split dan dividen BELUM diverifikasi (Q12).
- Gap yang diukur dibentuk sejak 17 Des 2021. Gap dikeluarkan bila selisih tanggal dengan bar sebelumnya lebih dari 6 hari atau pergerakan tutup atau buka lebih dari 35%.

## Definisi
- Gap naik: `low` hari ini > `high` kemarin. Zona = (high kemarin, low hari ini). Gap turun: kebalikannya.
- Ukuran = lebar zona dibagi `high` kemarin (naik) atau `low` kemarin (turun).
- Tersentuh: bar sesudahnya masuk ke zona. Terisi penuh: bar sesudahnya melewati sisi jauh zona.
- Gap "terbuka" pada hari t: belum ada bar sesudah gap sampai hari t yang menyentuh zona.

## A. Seberapa sering gap terisi (gap >= 3%; angka dalam persen, hanya gap dengan riwayat sesudahnya cukup panjang)

| Gap | Hitungan | 10 bar | 20 bar | 60 bar | 120 bar | 250 bar |
|---|---|---|---|---|---|---|
| naik, tersentuh | 1.167 sampai 901 | 65,6 | 72,7 | 77,5 | 79,9 | 80,7 |
| naik, terisi penuh | | 49,4 | 58,4 | 67,0 | 71,1 | 72,8 |
| turun, tersentuh | 1.192 sampai 745 | 73,1 | 78,5 | 83,2 | 86,8 | 89,5 |
| turun, terisi penuh | | 49,7 | 58,9 | 72,7 | 79,2 | 85,1 |

- Ambang 2% dan 3% hampir sama (naik terisi penuh 20 bar: 59,6 dan 58,4); ambang 2% menambah sekitar 19% lebih banyak gap. Ambang 5%: 56,0 (naik, 20 bar).
- Gap >= 10% lebih lambat dan lebih jarang terisi: naik terisi penuh 35,3 (10 bar), 41,0 (20 bar), 64,2 (250 bar).
- Jadi gap tidak "pasti" terisi: sekitar 27% gap naik >= 3% belum terisi penuh setelah 250 bar.

## B. Gap naik terbuka di bawah harga saat harga turun tajam

Peristiwa: bar dengan tutup >= 15% di bawah high 20 bar terakhir (28.460 bar-hari pada 148 saham, sejak 17 Des 2021). Gap naik >= 3% yang masih terbuka dan zonanya di bawah tutup. Hasil: persen peristiwa yang dalam 20 atau 60 bar berikutnya `low`-nya mencapai puncak zona gap. Pembanding: peristiwa yang sama tanpa gap terbuka di bawah, dan persen yang turun sejauh angka itu.

| Kelompok | Rata-rata jarak | Saham | Capai 20 bar | Capai 60 bar | Pembanding tanpa gap (20 / 60 bar) |
|---|---|---|---|---|---|
| gap terbuka <= 10% di bawah | 6,3% | 55 | 72,2 | 77,9 | turun >= 5%: 70,3 / 81,0; >= 10%: 48,2 / 66,1 |
| gap 10 sampai 20% | 15,2% | 50 | 48,3 | 61,7 | turun >= 15%: 31,8 / 52,5 |
| gap 20 sampai 35% | 27,3% | 45 | 26,4 | 45,7 | turun >= 20%: 20,8 / 41,3; >= 30%: 9,2 / 23,0 |
| gap > 35% | 62,2% | 38 | 3,9 | 12,2 | turun >= 40%: 3,7 / 11,9 |

Bacaan: untuk gap 10 sampai 35% di bawah, peluang dicapai kira-kira 10 sampai 17 poin lebih tinggi daripada tanpa gap pada jarak serupa. Untuk gap <= 10% tambahannya kecil di 60 bar. Untuk gap > 35% tidak terlihat dorongan yang jelas (rata-rata 62% di bawah, perbandingannya dengan turun 40% tidak sebanding).

## Batas kesimpulan
- Peristiwa tumpang tindih (bar-hari berturut-turut dari episode yang sama), jadi hitungan bukan episode bebas.
- Hanya 155 saham dalam tabel; belum tentu mewakili seluruh pasar. Belum diuji: gap turun di atas harga, imbalan tiga candle, zona asal reli, pengaruh kondisi IHSG.
- Gap berada di harga yang pernah diperdagangkan, jadi dorongannya bisa bercampur dengan efek "level lama" biasa. Bukan bukti sebab-akibat.
- Bukan saran investasi.

## Kueri
Dijalankan dengan `execute_sql` baca-saja. Kueri A: gap per arah, ukuran minimal (2, 3, 5, 10%), dan horizon (10 sampai 250 bar) dengan `row_number()` per saham, gabungan ke bar sesudahnya (maks 250 bar), dan hitungan terpotong bila riwayat sesudahnya kurang dari horizon. Kueri B: peristiwa `close <= 0.85 * max(high 20 bar)`, gap naik >= 3% terbuka dengan puncak zona di bawah tutup (ambil yang terdekat), hasil `min(low)` 20 dan 60 bar ke depan terhadap puncak zona, dan kontrol tanpa gap terbuka. Kueri B pertama kehabisan waktu; versi yang berhasil menggabungkan per saham (`join` pada `ticker`) alih-alih subkueri berkorelasi.
