# Riset indikator untuk tab Teknikal edukasi (26 Nov 2026)

Catatan riset untuk artboard "7 · Tab Teknikal edukasi" di kanvas Desain Terminal zyStock. Semua gambar di kanvas memakai DATA CONTOH acak-tetap, bukan harga pasar.

Label: **SUMBER** = dibaca langsung dari halaman yang disebut (dibaca 26 Nov 2026). **BELUM** = belum terverifikasi ke sumber, jangan dikutip sebagai fakta.

## RSI 14
- **SUMBER** TradingView, halaman bantuan RSI: https://in.tradingview.com/support/solutions/43000502338
  - Rumus: RSI = 100 − 100 / (1 + RS), RS = rata-rata kenaikan n hari dibagi rata-rata penurunan n hari. Periode bawaan 14 bar.
  - Batas: menurut Wilder, di atas 70 dianggap overbought dan di bawah 30 oversold. Antara 30 dan 70 disebut netral; sekitar 50 disebut "no trend".
  - Catatan halaman: sebagian trader memakai batas lebih lebar (contoh 80 dan 20), dan itu "entirely at the trader's discretion". Halaman juga menulis bahwa tidak ada satu indikator yang ajaib.
  - Pencipta: J. Welles Wilder Jr., buku *New Concepts in Technical Trading Systems*, 1978 (dikutip dari halaman TradingView yang sama).
- **BELUM** Bahwa RSI Stockbit memakai penghalusan Wilder yang sama. Dicek lewat prosedur teknikal.

## MACD 12 · 26 · 9
- **SUMBER** Britannica Money: https://www.britannica.com/money/macd-moving-average-convergence-divergence
  - Garis MACD = EMA 12 dikurangi EMA 26. Garis sinyal = EMA 9 dari garis MACD. Histogram = selisih garis dan sinyal (ukuran batang menunjukkan seberapa jauh garis di atas atau bawah sinyal).
  - Dikembangkan akhir 1970-an oleh analis teknikal Gerald Appel.
  - Keterbatasan yang disebut halaman: bisa tertinggal karena berbasis data masa lalu; tidak baik saat pasar tidak trending, dan bisa menghasilkan banyak sinyal palsu.
- **BELUM** Nilai awal EMA di platform yang dipakai Ikhsan. Kode app memakai SMA n bar pertama sebagai benih.

## Bollinger Bands 20 · 2
- **SUMBER** TradingView, halaman bantuan Bollinger Bands: https://in.tradingview.com/support/solutions/43000501840
  - Basis: SMA 20. Pita atas dan bawah = SMA 20 ± 2 kali simpangan baku.
  - Halaman tidak menyebut apakah simpangan baku populasi atau sampel.
- **BELUM** Jenis simpangan baku yang dipakai TradingView dan Stockbit. Kode app memakai populasi (`bollinger` di `lib/core/indikator/indikator.dart`).

## Stoch RSI 14 · 14 · 3 · 3
- **SUMBER** TradingView, halaman bantuan Stochastic RSI: https://in.tradingview.com/support/solutions/43000502333
  - Rumus dasar: (RSI − RSI terendah) / (RSI tertinggi − RSI terendah). Default K dan D = 3.
- **BELUM** Jenis rata-rata untuk %K dan %D. Halaman tidak menyebutnya.

## Volume vs rata-rata 20
- Definisi umum: volume bar dibagi rata-rata volume n bar. Ambang 2,0 kali adalah **usulan app** (ditandai USULAN di komentar `volumeVsRataRata`, `lib/core/indikator/indikator.dart`), bukan aturan baku. Tidak ada sumber eksternal yang dibaca untuk ambang ini.

## Catatan umum untuk teks di app
- Istilah "overbought" dan "oversold" dari Wilder dipakai di kanvas sebagai "jenuh beli" dan "jenuh jual", sesuai kata di kode (`ZonaRsi`). Maknanya deskripsi kondisi, bukan arah.
- Semua indikator di atas adalah fungsi dari harga masa lalu. Tab ini tidak menyatakan bahwa indikator memprediksi harga.
