# Rangkuman: BUY SELL di Detail saham, penutupan dan harga siang

29 Des 2026. Paket 1 dari 3. Menggantikan `docs/2026-12-27/buy-sell/`. Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (2b Detail siang, 10c, K1 sampai K6).

## Kenapa digabung
Paket lama membuat chart, kartu, dan tab dari penutupan saja, lalu harga siang akan membongkarnya lagi. Di sini keduanya dibuat sekali: data harga siang, kepala dan bar saham, candle hari ini, tanda biasa, tanda sementara, dan kedua kartu.

## Putusan Ikhsan (WIB)
| Waktu | Putusan | Batasan |
|---|---|---|
| 29 Des 15.26 | Paket BUY SELL dan Catatan maju lama diganti, digabung dengan harga siang supaya tidak dikerjakan dua kali; analyze dan tes penuh hanya di akhir tiap paket | semua |
| 29 Des 15.17 | Desain desktop harga siang ("gila mantap") | acuan |
| 29 Des 15.19 | Tab pembuka IHSG; nama "Belajar teknikal" dipakai | LB12 |
| 29 Des 15.07 | Tanda sementara cukup "BUY" dalam kotak putus-putus tanpa isi | LB4 |
| 29 Des 14.40 | Klik tanda sementara membuka kartu berisi indikasi pendukung | LB6 |
| 29 Des 14.25 | RSI, Stoch RSI, MACD, MA, Bollinger ikut harga siang | HS13d |
| 29 Des 11.54 | Watchlist tiap 5 menit, semua saham tiap 10 menit | SG2 |
| 29 Des 11.21 | BUY SELL dihitung ulang tiap harga baru, berlabel sementara | HS10, HS11 |
| 28 Des 09.40 | IHSG tidak ada di pemilih saham | LB12 |
| 27 Des 22.14 | Di bawah Rp50 tanpa persen | BS4b |
| 27 Des 22.09 | Tanda memakai angka per saham, klik menampilkan gabungan | BS4a, BS6a |
| 27 Des 21.33 | Potensi awal tetap terlihat; machine learning ditunda | BS6a, BS4 |
| 27 Des 18.16 | Titik balik dan Saham terkuat dengan 8 label masuk app; Jenuh bawah tidak diubah; cara membaca ikut masuk | BS, ST, BT2, IN |
| 27 Des 18.07 | Tekan dan tahan memunculkan rentang; tulisan calon "BUY 26%" | BS5, BS6 |
| 27 Des 16.30 | BUY boleh muncul lagi di dasar yang lebih rendah | BS2 |
| 27 Des 13.00 | Batas atas StochRSI 80; label Distribusi dihapus | ST3, ST5 |

## Usulan yang dipakai
Semua yang bertanda (U) di batasan. Yang paling terasa: pemeriksaan harga tiap 60 detik (SG3); BUY Saham terkuat tidak punya versi siang (HS13a); tanda baru yang ditembus sejak harga pertama tidak ditampilkan (HS11); tulisan "sesi selesai" sesudah 16.36 (SG7).

## Dari gambar yang tidak dibuat
- Baris "Notifikasi HP" di kartu sementara. Dibuat nanti bersama notifikasi HP.
- Batang "Alat coba" dan tag CONTOH.

## Tahap
T1 dan T2 hitungan, T3 data, T4 kepala dan bar saham, T5 candle hari ini dan indikator, T6 tanda dan kartu, T7 Saham terkuat, T8 tab, Z1 pengujian penuh, Z2 uji bersama Ikhsan.

T1 dan T2 menjalankan satu berkas tes kecil masing-masing. Ini penilaian Claude: kalau rumusnya salah dan baru ketahuan di Z1, enam tahap tampilan ikut salah. Bila Ikhsan tetap ingin tanpa tes sama sekali, hapus kalimat "JALANKAN TES INI".

## Yang perlu diketahui
- **Persen itu peluang letak dasar atau puncak, bukan peluang untung.** Tanda penuh baru pasti 10 hari bursa kemudian; bila dibeli saat sudah pasti, hanya 33 sampai 35% yang untung.
- **Tanda sementara yang bertahan bukan berarti harganya naik.** Pada saham Watchlist, 59 hari bursa: BUY yang terlihat pukul 10.00 masih ada saat tutup 89%, pukul 15.00 98%.
- **Saham terkuat belum terbukti untung**: +3,8% per BUY di 2010–2022, dan +2,3% di 2023–2026 dengan rentang −4,3 sampai +8,9. Sekitar sepertiga yang untung.
- Harga Yahoo terlambat sekitar 10 menit dan bukan sumber resmi bursa. Data riset hampir tidak memuat saham delisting, jadi hasil sebenarnya bisa lebih buruk.

## Hasil uji
- Rumus Titik balik dan Saham terkuat: sama dengan paket 27 Des, tidak berubah.
- Cara tanda sementara (HS10) dibanding hitung ulang penuh memakai bar harian: 147 saham, sampai 250 hari bursa. 5.299 sama, 19 lebih, 5 kurang.
- `contoh/siang`: 10 berkas dari harga nyata, dibuat rumus acuan. Jumlah tanda sementara Watchlist (3 masih ada, 3 gugur) dan 12 calon gugur sama dengan kanvas.

## Belum diuji
Kode Dart belum ditulis. Bar 60 detik dan status belum pernah dijalankan sehari penuh di app. Kode app dibaca dari GitHub `fitur/desain-desktop-20261228` (0fb2eaa), bukan dari laptop. Uji sungguhan paket desain desktop sendiri masih berstatus BELUM DIUJI di hasil-uji.md-nya.
