# A6: Detail saham inti, chart sentuh, lembar cari, landscape

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`. A4 hijau. Commit `A6-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 3 (tampilan dasar), 4 (data), dan 5 (Tab Detail). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/03-detail-bagian1.png`
- `docs/android/desain/png/03-detail-bagian2.png`
- `docs/android/desain/png/03-detail-bagian3.png`
- `docs/android/desain/png/03-detail-bagian4.png`
- `docs/android/desain/png/07-cari.png`
- `docs/android/desain/png/08-chart.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Baca dulu
`lib/features/detail/layar_detail.dart`, `tab_detail.dart`, `panel_teknikal_detail.dart`, `panel_watchlist_detail.dart`, `bar_cari_kode.dart`, `lib/features/utama/chart/*` (painter_chart, scene_chart, layer_crosshair, tooltip_chart), `lib/core/chart/*` (peta_koordinat, zoom_chart, rentang_chart), `lib/bersama/saham_terpilih.dart`, `lib/core/idx/*`.

## Isi layar (artboard 3)
- Kepala: kode, nama, harga (tick IDX), perubahan, tanggal data, status, tombol ganti saham.
- Chart candle selebar layar, tampilan awal 60 bar, MA20, MA50, toggle indikator, Bollinger, garis level bila ada analisa swing, garis dan MA diberi label teks di tepi kanan (bukan hanya warna).
- Panel MACD dan Stoch RSI kecil yang bisa disembunyikan.
- Strip analisa swing (kunyit) bila ada analisa; ketuk ke Rincian analisa (A9; sebelum A9, tautan disembunyikan).
- Teknikal ringkas seperti artboard 3: jumlah kategori Naik, Turun, Netral, Data kurang, Tidak ada, tanpa skor, memakai ringkasan yang sama dengan tab Teknikal saham (`lib/features/teknikal_saham/`). Hitungan "Tidak ada" baru benar setelah A8.1, jadi sembunyikan kartu ini sampai A8. Dokumen kebutuhan menulis "Teknikal 10 baris"; di sini mengikuti kanvas (USULAN).
- Segmen "Lebih dalam": chip Broker (A7) dan Teknikal saham (A8). Chip yang belum ada disembunyikan.
Volume di `price_history` dalam LEMBAR (1 lot = 100 lembar); tampilkan lot dengan benar.

## Gerakan chart
Pakai painter yang ada; ganti `MouseRegion` dengan sentuh: geser untuk menggulir waktu, cubit untuk zoom, tekan lama lalu geser untuk crosshair, ketuk dua kali kembali ke awal. Kotak OHLC di atas chart, bukan di bawah jari. Jangan mengubah perilaku desktop.
Muat bertahap: mulai 250 bar dan tambah saat digulir ke kiri (USULAN; desktop memuat sampai 1.300). `HargaRepository.bar` tidak punya parameter "sebelum tanggal", jadi menambah berarti ambil ulang dengan `jumlah` lebih besar. Ukur waktu muat dan laporkan.

## Landscape (artboard 8)
Orientasi tidak dikunci. Di landscape, chart Detail dan Analisa boleh layar penuh; tab lain tetap satu kolom lebih lebar.

## Lembar cari saham (artboard 7)
Dari bawah, kolom cari dengan validasi kode 4 huruf (`lib/core/idx/kode_saham.dart`). Urutan: IHSG disematkan, watchlist aktif dengan harga dan status, lalu universe. Hanya memilih, tidak menambah watchlist (K3). Saham terpilih disimpan ke `seluler.saham_terakhir` dan dipakai bersama Analisa.

## Aksesibilitas
Chart punya label pembaca layar berisi ringkasan, mis. "BBCA, tutup 9.450, naik 1,2 persen, data 5 Des". Teks mengikuti ukuran sistem.

## Tes
Painter dan peta koordinat dengan data contoh; gerakan (tap ganda reset, long press crosshair) dengan widget test; lembar cari menolak kode salah; tidak ada tombol tambah watchlist; lima status; landscape tanpa overflow.

## Selesai bila
analyze bersih, tes hijau, di HP chart lancar (laporkan ketersendatan), desktop sama.
