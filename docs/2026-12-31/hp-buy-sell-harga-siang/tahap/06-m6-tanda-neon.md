# M6. Tanda BUY SELL dan neon di chart

Aturan: MT1 sampai MT10. Acuan 06, 06b, 06c, 07.

## Berkas
| Berkas | Perubahan |
|---|---|
| `lib/features/detail/buy_sell/susunan_tanda.dart` (baru, tanpa tema) | pindahan `JenisTanda`, `DataTanda`, `susunTanda`, `susunTerkuat`, `labelAtas`, `namaSebabBuy`, dan `namaSisi`, `teksRentang`, `teksUbahPasti` dari `kartu_potensi.dart` |
| `lapisan_tanda.dart`, `kartu_potensi.dart` | mengimpor (dan mengekspor bila perlu) berkas baru; isi lain tidak berubah |
| `pelukis_candle.dart` | neon dan kotak tanda |
| `grafik_candle.dart` | ketuk dan tahan |
| `kartu_chart.dart`, `layar_chart_penuh.dart` | pilihan tanda, delapan label, strip |
| `warna_seluler.dart` | dua warna neon |

## Langkah
1. Pindahkan dulu, tanpa mengubah perilaku. `warnaSisi` tetap di berkas desktop karena memakai `ZyColors`.
2. `titikBalikProvider` memakai `barTutupProvider`, yang memuat `dataChartProvider` 1.300 bar. Selama null, tidak ada tanda.
3. Letak: jangkar dari `DataTanda.tanggalGambar` (bukan `tanggal`), kotak dari `letakTanda`. Tanda yang candlenya di luar jendela tidak digambar.
4. Urutan lukis: zona dan pita, **neon**, candle, garis, kotak tanda, label harga. Neon di dalam `clipRect` bidang harga.
5. Neon: jalur yang sama dengan candle (ekor atas, badan, ekor bawah), dilukis dua kali dengan `strokeWidth` 7 dan 3,2, ujung bulat. Saat slot candle sempit (90H ke atas), lebar lapis luar tidak melebihi jarak ke candle tetangga.
6. Pelukis menerima daftar tanda; `shouldRepaint` ikut membandingkannya. Bandingkan isi, bukan hanya identitas daftar.
7. Ketuk: tambahkan `onTapUp` pada `GestureDetector`. Karena ada `onDoubleTap`, ketukan tunggal tertunda sekitar 300 ms; itu diterima. Area sentuh 44 × 44 berpusat di kotak tanda; bila bertumpuk, pilih yang pusatnya paling dekat.
8. Tahan: bila titik awalnya di area tanda, tampilkan rentang; bila tidak, garis silang seperti sekarang. Melepas menutup keduanya.
9. Strip di bawah chart hilang saat saham, pilihan tanda, atau tanda yang dipilih berubah.
10. Pilihan Mati, Titik balik, Saham terkuat dan label lewat `pilihanTandaProvider` dan `labelNyalaProvider`, dipakai dua layar.

## Jebakan
- Ada DUA `JendelaChart`: kelas di `core/seluler/detail_saham.dart` dan typedef di `data_buy_sell.dart`. Impor yang kedua dengan `hide JendelaChart`. `jendelaChartProvider` milik desktop tidak dipakai di HP.
- `rutChartSeluler` dan kartu berbagi provider, jadi tanda di dua layar pasti sama; jangan membuat keadaan kedua.
- Ubah harga siang membangun ulang tanda tiap menit. Hitungan berat tetap di provider, bukan di `paint`.
- Neon hanya untuk candle bertanda; "candle lain tidak diredupkan" tidak menghapus peredupan saat menyusur.
- Pembaca layar: `DataTanda.ucapan` sudah ada. Karena chart memakai `excludeSemantics`, beri daftar tanda yang terlihat sebagai tombol terpisah di pohon semantik.

## Tes yang ditulis
Jenis dan letak sama dengan desktop dari data contoh; sementara dan gugur di candle hari ini; tidak ada tanda sebelum riwayat panjang; ketuk, tahan, susur, geser, cubit, ketuk dua kali; dua tanda berdekatan; delapan label satu per satu; `lapisan_tanda` desktop tidak berubah; golden Titik balik, Saham terkuat, siang.
