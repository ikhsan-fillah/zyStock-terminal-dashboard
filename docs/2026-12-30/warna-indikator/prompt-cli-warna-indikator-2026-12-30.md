# Warna Stoch RSI dan MACD seperti TradingView, 30 Des 2026

Permintaan Ikhsan 30 Des 2026 09.29 WIB, dengan gambar TradingView (`acuan/tradingview-ikhsan.png`). Kanvas desktop versi `1798597952-fc33`: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg

Satu sesi, satu commit, di cabang `fitur/harga-siang-20261229` (ujung saat dokumen ini ditulis: `c6e9505`), sesudah paket harga siang. Tidak ada SQL.

## Aturan

| Nomor | Isi |
|---|---|
| WI1 | %K hijau `#2E9B57`, tebal 1,8. %D merah `#DB3030`, tebal 1,3. Keduanya garis penuh, %K digambar di atas %D. |
| WI2 | Garis MACD biru `#2F6FED`, tebal 1,8. Garis sinyal merah `#DB3030`, tebal 1,3. Keduanya garis penuh, MACD di atas sinyal. |
| WI3 | Batang MACD empat warna. Di atas nol: membesar `#206559`, mengecil `#65827D`. Di bawah nol: membesar ke bawah `#8F3838`, mengecil `#8D7576`. Tanpa transparansi. |
| WI4 | Rumus: `kuat = sebelumnya == null \|\| (h >= 0 ? h > sebelumnya : h < sebelumnya)`. Nilai yang sama persis dengan sebelumnya dihitung pudar. `sebelumnya` adalah hari bursa sebelum batang itu dari deret penuh, bukan dari jendela yang tampil. Jadi batang paling kiri tidak berubah warna saat digeser. |
| WI5 | Batang hari ini yang belum selesai tetap tanpa isi dengan garis tepi putus-putus. Garis tepinya memakai warna dari WI3. |
| WI6 | Garis 80 dan 20: `#787B86`, tebal 1, putus-putus 5 dan 5. Pita 20 sampai 80 memakai abu-abu `#151D28`, bukan ungu. |
| WI7 | Judul area menyebut nama garis dengan warnanya: "Stoch RSI 14·14·3·3  ━ %K  ━ %D" dan "MACD 12·26·9  ━ MACD  ━ sinyal". Teks "%K garis penuh, %D putus-putus" dihapus. Nama dan tebal garis menjadi pembeda selain warna (aturan f). |
| WI8 | Warna batang volume, candle, MA20, MA50, S/R, dan tanda BUY SELL tidak berubah. |
| WI9 | Tampilan HP tidak berubah. |
| WI10 (U) | Rona garis diambil dari gambar Ikhsan (`#216138`, `#951919`, `#0F48B6`), lalu dicerahkan supaya terbaca di latar zyStock yang lebih gelap. Warna batang persis hasil ukur gambar. |

## Prompt

```
Baca CLAUDE.md, lalu docs/2026-12-30/warna-indikator/prompt-cli-warna-indikator-2026-12-30.md
(aturan WI1 sampai WI10) dan semua gambar di folder acuan/ di sebelahnya.

Cabang: fitur/harga-siang-20261229. Periksa dulu git status dan commit terakhir. Bila ada
perubahan kode yang belum dikomit (berkas baru di docs/ boleh) atau kodenya berbeda dari uraian ini, BERHENTI dan laporkan.
Jangan membuat cabang baru, jangan push, jangan menjalankan SQL.

1. Rumus nada. Buat fungsi Dart murni di lib/core (tanpa import Flutter) yang menerima nilai
   histogram dan nilai hari sebelumnya, lalu mengembalikan enum empat nilai: naikKuat,
   naikPudar, turunKuat, turunPudar (WI4). Tes: membesar, mengecil, berganti tanda ke dua arah,
   nilai sama, nol, dan tanpa nilai sebelumnya.

2. Warna. Tambahkan token WI1, WI2, WI3, WI6 di lib/ui/tema/zy_colors.dart. Jangan mengubah
   nilai ml, warn, accent, volUp, atau volDown karena dipakai bagian lain.

3. Chart Detail dan IHSG: lib/features/utama/chart/painter_chart.dart, kelas PainterRsi dan
   PainterMacd. Terapkan WI1 sampai WI7. Untuk WI4 ambil nilai sebelumnya dari
   data.macdHistogram[s.global(i) - 1] bila indeksnya ada. Perbarui komentar kelas yang masih
   menyebut ungu dan amber.
   Di chart_harga.dart, warna teks nilai Stoch, MACD, dan Sinyal saat kursor di chart dan di
   legenda mengikuti garisnya. %K dan %D masing-masing memakai warnanya sendiri.

4. Belajar teknikal: lib/features/teknikal/painter_kartu.dart, fungsi _stoch dan _macd.
   Terapkan WI1 sampai WI4, dan warna garis batas WI6. Kartu yang hanya berisi histogram ikut
   memakai empat warna. Nilai sebelum bar pertama yang tampil memang tidak ada di
   sini, jadi batang pertama memakai warna kuat.
   Teks di assets/teknikal/contoh_stoch_rsi.json dan contoh_macd.json (hanya empat kalimat ini):
   - "%K garis biru penuh dan %D garis kuning putus-putus" menjadi
     "%K garis hijau dan %D garis merah yang lebih tipis"
   - "%K (biru) melewati %D (kuning)" menjadi "%K (hijau) melewati %D (merah)"
   - "garis MACD (biru penuh)" menjadi "garis MACD (biru)", dan
     "garis sinyal (kuning putus-putus)" menjadi "garis sinyal (merah, lebih tipis)".
     Sesudah "batang = garis MACD − sinyal." tambahkan
     "Batang berwarna kuat saat membesar dan pudar saat mengecil."
   - "garis MACD (biru) melewati garis sinyal (kuning)" menjadi
     "garis MACD (biru) melewati garis sinyal (merah)"
   Perbarui juga catatan nomor 6 di lib/features/teknikal/README.md.

5. Teknikal saham di Detail: lib/features/teknikal_saham. Kartu Stoch RSI dan MACD memakai
   PainterGrafikV2 dan adaptor_grafik.dart. Adaptor itu juga dipakai HP
   (lib/features/seluler/grafik_teknikal_hp.dart), jadi:
   - Jangan mengganti WarnaContoh, putus, min, atau maks yang sudah dikeluarkan adaptor.
   - Beri GrafikKartuWidget dan PainterGrafikV2 parameter gaya opsional berisi warna dan tebal
     dua garis. Tanpa parameter itu, gambarnya sama persis dengan sekarang. Hanya kartu
     Stoch RSI dan MACD di desktop yang mengisinya. Legenda kartu mengikuti.
   - Histogram MACD di kartu ini sekarang tidak digambar, sedangkan di kanvas ada. Tambahkan
     deret histogram dan nilai sebelum bar pertama ke hasil adaptor sebagai field baru yang
     diabaikan HP, lalu gambar dari garis nol ke atas dan ke bawah dengan WI3. Rentang tegak di
     desktop diperlebar bila histogram melewati min atau maks, dihitung di sisi desktop.
     Perbarui catatan nomor 4 di lib/features/teknikal_saham/README.md.
   shouldRepaint harus ikut membandingkan field baru.

6. Beri komentar nomor WI di kode. Selama langkah 1 sampai 5 jangan menjalankan analyze atau
   tes penuh.

7. Pengujian sekali di akhir: dart format, flutter analyze, flutter test.
   - Bila golden berbeda, lihat gambar lama dan barunya dulu. Yang boleh berubah hanya golden
     desktop yang memuat Stoch RSI atau MACD. Golden seluler_* yang berubah berarti WI9
     dilanggar: perbaiki kodenya, jangan perbarui goldennya.
   - Bila ada yang gagal, ulangi hanya tes yang gagal.

8. Satu commit: "WI: warna Stoch RSI dan MACD, batang MACD empat warna". git add per nama
   berkas, termasuk folder docs/2026-12-30/warna-indikator. Tanpa push.

Tutup dengan laporan: selesai, tidak dikerjakan, PERLU DICEK, hasil analyze dan jumlah tes.
```

## Dicek Ikhsan sesudahnya
1. Buka Detail satu saham, bandingkan Stoch RSI dan MACD dengan TradingView untuk saham dan rentang yang sama.
2. Geser chart ke kiri dan kanan. Warna tiap batang MACD harus tetap.
3. Buka tab IHSG, Teknikal saham, dan Belajar teknikal.
