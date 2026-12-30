# Fitur Teknikal (edukasi)

Tab atas **Teknikal** (`/teknikal`, paling kanan) dengan sembilan sub tab: **Chart · Stoch RSI · MACD** (JSON versi 1) dan **Candlestick · MA20 · MA50 · Bollinger · ATR · Volume · S/R pivot · Fibonacci · Harian · Mingguan** (JSON versi 2, nama dan urutan USULAN). Isinya kartu contoh untuk belajar membaca bentuk. Semua grafik adalah **DATA CONTOH** dari `assets/teknikal/` dan bukan harga pasar. Tab ini tidak membaca Supabase dan tidak memanggil layanan luar.

Acuan: `docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md` (T0 sampai T8, artboard 7b sampai 7e) dan `docs/teknikal-edukasi/implementasi-sub-tab-baru-2026-11-27.md` (tk15 sampai tk19, artboard 7f sampai 7k).

## Berkas

| Berkas | Isi |
|---|---|
| `model_contoh.dart` | Model versi 1, `SubTabTeknikal`, pembaca `PembacaJson`, dan parser ketat `uraiHalamanContoh` yang melempar `GalatAsetContoh` (Dart murni) |
| `model_contoh_v2.dart` | Model versi 2 (grafik generik), `SubTabV2`, parser `uraiHalamanContohV2` (Dart murni) |
| `logika_teknikal.dart` | `hitungStoch`, `hitungMacd` (memanggil `stochRsi`, `macd` di `lib/core/indikator`), `persilangan`, skala, dan rentang; untuk versi 2 `hitungIndikatorV2`, `hitungPitaV2`, `bandWidth`, `persenB`, `gabungMingguan`, dan letak label (Dart murni) |
| `data_teknikal.dart` | Provider: memuat aset (`rootBundle`, bisa ditimpa di tes), mem-parse, dan menghitung deret sekali; sub tab terpilih |
| `painter_kartu.dart` | `PainterKartu` (CustomPainter): candle, volume, Stoch RSI, MACD/histogram, dan anotasi |
| `painter_grafik_v2.dart` | `PainterGrafikV2`: satu painter generik untuk semua grafik versi 2 |
| `layer_crosshair_kartu.dart`, `layer_crosshair_v2.dart` | Crosshair dan teks baris info, versi 1 dan versi 2 |
| `kartu_v2.dart`, `halaman_v2.dart` | Kartu (satu atau dua grafik, legenda) dan halaman versi 2 |
| `kartu_contoh.dart` | Widget kartu `TampilanKartuContoh` |
| `halaman_contoh.dart` | Isi sub tab `TampilanHalamanContoh`: kepala, seksi, grid, panel Sumber/Bukti, memuat, galat |
| `bar_sub_tab.dart` | Bilah sub tab (meniru `BilahTabDetail`); petunjuk kanan disembunyikan bila tidak muat |
| `layar_teknikal.dart` | Layar rute `/teknikal` |

## Aturan yang dijaga tes
- Paritas: deret Dart sama dengan `acuan` di JSON (toleransi 0,001; selisih nyata paling besar 0,00005 karena acuan dibulatkan 4 desimal), posisi null juga sama.
- Persilangan yang dilingkari dihitung app dan sama persis dengan `lingkaran` di JSON.
- Relasi divergensi (harga dan indikator) sesuai judul kartu.
- Tidak ada kata beli, jual, target, stop loss, entry, atau take profit di teks kartu, dan setiap halaman memuat DATA CONTOH.

## Berbeda dari desain atau dokumen
1. **Bilah sub tab** berbingkai seperti artboard (jarak 8/6, garis 1 px, radius 4, padding tombol 16; permintaan Ikhsan 27 Nov 2026). Perilakunya (fokus, panah, warna aktif) tetap meniru bilah tab Detail, tetapi bentuknya kini berbeda dari bilah Detail yang selebar halaman. Jarak 2 px antartombol di artboard tidak dipakai.
2. **Judul halaman** sudah sama dengan artboard ("21 bentuk chart untuk dipelajari", dan "... untuk dipelajari" untuk Stoch RSI dan MACD, 27 Nov 2026). Diubah di generator (`gen7.py`, `gen_st2.py`, `gen_macd.py`), lalu JSON dibuat ulang; selain `judul`, isi file sama persis byte demi byte dengan versi sebelumnya.
3. **Tag DATA CONTOH** diletakkan di samping label kecil (dokumen mewajibkannya; posisinya USULAN). Di artboard kata "DATA CONTOH" ditebalkan di dalam pengantar; di app pengantar tampil sebagai teks biasa.
4. **Field `catatan`** di JSON tidak ditampilkan karena isinya catatan untuk pengembang ("jangan diberi label sumbu ...").
5. **Warna** memakai `ZyColors` (kebijakan tes), jadi sedikit berbeda dari hex artboard (mis. kartu `panel` vs `#111a26`, naik `up` vs `#3DDC97`).
6. **Warna Stoch RSI dan MACD** (WI1 sampai WI6, 30 Des 2026) sama di kartu contoh dan di chart Utama: %K hijau, %D merah, MACD biru, sinyal merah, batang empat warna.
7. **Bar perintah**: `TEKNIKAL` (tanpa kode, USULAN) membuka tab ini tanpa mengubah saham terpilih. `TEKNIKAL KODE` ditolak dengan pesan. Ditambahkan sebagai varian `BukaTeknikal` di `lib/core/perintah/perintah.dart`; kata 8 huruf ini tidak mungkin bentrok dengan kode saham 4 huruf.
8. **Golden**: tidak ada golden baru per sub tab. Sembilan golden tab atas (IHSG, Detail, Orbit) diperbarui hanya karena label Teknikal.
9. **Kolom di jendela sempit** (USULAN): lebar isi < 1100 menjadi paling banyak 2 kolom, < 640 menjadi 1 kolom.
10. **Nama widget** `TampilanKartuContoh` dan `TampilanHalamanContoh`, supaya tidak bentrok dengan model `KartuContoh` dan `HalamanContoh` (dokumen menyebut nama model untuk keduanya).
11. **Galat** memakai kelas sendiri `GalatAsetContoh` (USULAN), bukan `ParsingGalat` yang ditujukan untuk tabel Supabase.

## Sub tab versi 2 (tk15 sampai tk19)

**Format.** Satu halaman berisi kartu; tiap kartu satu grafik, kecuali Harian · Mingguan dua grafik (harian lalu mingguan). Grafik menyimpan bar, pemanasan, skala log, deret indikator bernama beserta `acuan`, dan anotasi (garis level, garis miring, label, kotak, lingkaran, garis vertikal, panel bawah). Indikator dihitung app lewat `lib/core/indikator`; yang digambar hasil hitung app, bukan `acuan`.

**Dijaga tes.** 44 deret sama dengan acuan (selisih <= 0,001 x max(1, |acuan|)); level S/R dan Fibonacci sama dengan `sr_fibo.dart`; bar mingguan sama dengan gabungan bar harian; semua candle di dalam area candle; tanpa kata anjuran transaksi di teks kartu.

**Berbeda dari desain atau dokumen.**
1. **Latar panel bawah** memakai `ZyColors.bg1` (USULAN); warna artboard tidak ada di `ZyColors`.
2. **Batang volume** memakai `volUp`/`volDown` tanpa opasitas tambahan: kedua token itu sendiri hampir sama dengan naik/turun beropasitas 0,45.
3. **Tepi pita Bollinger** digambar bersama garis indikator (di atas candle), seperti artboard; isinya di bawah candle.
4. **Crosshair** (bagian 3.5, USULAN) dikerjakan di tk18: garis vertikal, lingkaran di tutup, baris info per grafik. Grafik mingguan menulis "Minggu i" (USULAN). Tidak ada lingkaran di nilai indikator.
5. **Bilah sub tab**: sembilan tab selebar 892 px. Petunjuk kanan tampil di semua sub tab pada 1440 dan 1280 (lebar minimum app), dan di 5 dari 9 pada 1100. Bila bilah lebih sempit daripada deret tab, deretnya bisa digulir.
6. **Kolom dan jarak** (USULAN, permintaan kenyamanan baca 27 Nov 2026): 3 kolom seperti Chart (artboard 2 kolom), 2 kolom bila lebar isi < 1100, 1 kolom bila < 640. Jarak antarkartu 16, antarseksi 28, padding kartu 14 sampai 16, tinggi baris teks 1,65; pengantar paling lebar 920. Isi mengisi seluruh lebar jendela (permintaan Ikhsan 27 Nov 2026; batas 1440 dihapus), grafik melebar mendatar dan tingginya tetap. Jarak ini juga berlaku di Chart, Stoch RSI, dan MACD. Info crosshair versi 2 punya baris sendiri di bawah judul (dua baris bila ada indikator). Label S/R "Level ditembus" dipendekkan supaya muat.
7. **Label kecil halaman** diambil dari JSON dan ditulis huruf besar.
8. **`SubTabV2`** terpisah dari `SubTabTeknikal`; `SubTabTeknikal.v2` menghubungkannya (USULAN).

**Perbandingan dengan artboard 7f sampai 7k (27 Nov 2026, app di Windows, lebar 1440).** Bentuk grafik, level, anotasi, dan panel bawah sama. Perbedaan yang tampak:
- Batang panel bawah yang tidak disorot memakai `ZyColors.mute`, sedikit lebih terang dari artboard.
- Latar halaman dan kartu serta naik/turun memakai `ZyColors`; teks kartu sedikit lebih besar, jadi kartu sedikit lebih tinggi.
- Tinggi candle sama dengan sub tab Chart (median per kartu sekitar 18 sampai 25 px). Sejak 3 kolom, lebar badannya juga hampir sama dengan Chart. Candlestick sengaja lebih besar; mingguan juga lebih lebar.

**Teks bertumpuk (diperbaiki 27 Nov 2026 di generator, JSON dibuat ulang).** Yang berubah hanya penempatan; bar dan deret sama persis.
- `gen_sr_fibo.py`: label level yang jaraknya < 11 px dari label di sisi yang sama pindah ke sisi seberang (Fibonacci "Level ikut jendela", "Tanpa gerakan 4%", "Pasar datar"); label level S/R "Level ditembus" di kanan; "jendela 30 bar →" di atas.
- `gen_bav.py`: panel %B "Berjalan di pita atas" 100 px (sebelumnya 80).
- Diperiksa dengan menghitung kotak tiap teks pada lebar grafik 664 dan 584: tidak ada teks yang saling menimpa. Teks masih bisa melintasi garis level atau candle (diberi halo).
- Kanvas desain sudah memuat perbaikan ini (dicek 27 Nov: artboard S/R, Fibonacci, dan Bollinger sama dengan keluaran generator di repo).

**Candlestick: pola di tengah, 10 bar sesudah** (tk21 lalu tk22, keputusan Ikhsan 27 Nov 2026). Tiap kartu 21 bar: 11 bar konteks dan pola (pola berakhir di bar ke-11), lalu 10 bar sesudahnya di kotak kedua berlabel "konfirmasi", "gagal", atau "datar". Sepuluh bar itu rekaan generator; 5 searah, 5 berlawanan, 4 datar adalah pilihan contoh, **bukan peluang**.

**Belum diverifikasi** (bagian 5 dokumen sub tab baru): label 0% dan 100% Fibonacci terhadap TradingView, istilah persilangan MA dan squeeze, definisi pola candlestick, cara gabung mingguan (terutama minggu berlibur), dan ambang rasio volume 2,0.
