# M5. Chart: delapan indikator, rentang, horizontal

Aturan: MC1 sampai MC13. Acuan 06, 06b, 07. Belum ada tanda BUY SELL. Ini tahap paling mudah merusak yang sudah jalan; baca `data_detail.dart`, `grafik_candle.dart`, `pelukis_candle.dart`, `kartu_chart.dart`, dan `layar_chart_penuh.dart` sampai habis dulu.

## Sumber data
1. Tampil pertama tetap dari `dataDetailProvider` (250 bar, cepat). Begitu `dataChartSiangProvider(kode)` siap, chart memakai `LapisanSiang.data` (sampai 1.300 bar, dengan bar hari ini bila ada).
2. Bungkus keduanya dalam satu provider yang mengembalikan bentuk `DataDetail`, supaya `KartuChart` dan `GrafikCandle` tidak tahu bedanya. Untuk riwayat panjang, `diterima` dan `diminta` diisi supaya `perluBarLama` bernilai salah: tidak ada lagi permintaan bar lama.
3. Support, resist, Fibonacci, gap, dan jenuh bawah memakai bar yang sudah tutup, seperti `scene_chart.dart` sekarang.
4. Riwayat panjang gagal dimuat: chart 250 bar tetap tampil, tanpa galat besar.

## Perpindahan 250 ke 1.300 bar
- `silangDetailProvider` dan `susurDetailProvider` menyimpan **indeks bar**. Saat datanya berganti, indeks yang sama menunjuk tanggal lain. Kosongkan keduanya saat jumlah bar berubah.
- `jendelaDetailProvider` dihitung dari kanan (`geser`), jadi candle yang tampil tidak melompat. Bila bar hari ini bertambah saat pengguna sedang melihat masa lalu (`geser > 0`), tambah `geser` satu supaya layarnya diam.
- MA dan MACD di 250 bar bisa sedikit berbeda dari 1.300 bar. Itu sebabnya nilai di judul bidang baru dianggap akhir sesudah riwayat panjang masuk; tidak perlu tulisan tambahan.

## Tampilan
1. `konfigAwalHp` diubah menurut MC2, dan pilihan disimpan lewat `KonfigDetailNotifier` (kunci baru, masuk `KunciPengaturan.semua`). `gap` tetap mati dan tidak punya tombol.
2. `KartuChart`: urutan tombol MA20, MA50, Bollinger, S/R, Fibo, Volume, Stoch RSI, MACD; 4 kolom, 2 kolom saat teks besar. Baris rentang 30H, 60H, 90H, 120H ditambah.
3. `tinggiChartKartu` sekarang 262 + MACD 82 + Stoch 70. Tambah tinggi untuk Volume dari `ukuran/06-detail-malam.md`. `TataLetakChart.hitung` membagi tinggi menurut bobot, jadi periksa bahwa bidang harga tidak menyusut saat Volume menyala.
4. Pelukis: tambah Volume, Fibonacci, dan warna baru. `_levelSrHp` dari 2 menjadi 3 per sisi sesuai gambar. Garis sinyal MACD dan %D sekarang putus-putus kunyit; ganti menurut MC5. Batang MACD memakai `nadaHistogram`.
5. Batang hari ini tanpa isi (MC9): candle, volume, dan batang MACD. Sekarang candle **turun** digambar berongga oleh `PelukisCandle`; itu diganti menjadi berisi penuh (MC11), supaya candle hari ini tidak tertukar.
6. Chart penuh: tombol gabungan "MA" dipecah jadi MA20 dan MA50; delapan tombol, lima rentang, menu Tanda disiapkan tempatnya. Tata letak **tegak** pada halaman yang sama juga dikerjakan, bukan hanya horizontal.
7. `OhlcDetail`: huruf C jadi H bila bar yang ditunjuk adalah bar hari ini.

## Harus tetap ada
Keping "Tanya", tombol layar penuh, legenda dan garis jenuh bawah, zona Entry, TP dan SL, tulisan "Memuat bar lebih lama…" selama masih 250 bar, `Semantics` naik/turun, dan peredupan candle saat menyusur.

## Jebakan
- Gerakan di chart penuh berbeda dari kartu: `GrafikCandle` di sana dipasang tanpa `susur`, jadi satu jari menggeser chart. Pertahankan.
- `ringkasIhsg`, `_TanggalKepala`, dan `labelChart` ikut membaca data chart; pastikan harga kepala tidak salah saat bar hari ini ada.
- `golden_seluler_ihsg_test.dart` baris 265 memakai `konfigAwalHp.salin(sr: true)`; bawaan berubah, jadi goldennya memang berubah.

## Tes yang ditulis
Nilai akhir MA20, MA50, Stoch RSI, MACD sama dengan `DataChart` desktop untuk BBCA dan UNVR; tiap tombol; semua menyala dan semua mati; pilihan sama di dua layar dan bertahan; rentang tidak mengubah nilai; kurang dari 50 bar; indeks silang dikosongkan saat data berganti; layar tidak bergeser saat bar hari ini datang; riwayat panjang gagal; label tidak saling menimpa di 844x390.
