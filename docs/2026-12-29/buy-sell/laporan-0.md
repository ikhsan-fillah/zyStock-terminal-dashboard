# Laporan tahap 0: BUY SELL di Detail

29 Des 2026. Tanpa kode app. `flutter analyze`, `flutter test`, dan build **tidak dijalankan**.

## Cabang dan pangkal

- Tidak ada berkas terlacak yang berubah. `git fetch` berhasil.
- Pangkal: ujung `fitur/desain-desktop-20261228`, commit `0fb2eaa` ("z: hasil uji"). `origin/main` (`87ce34a`) belum memuatnya (tertinggal 70 commit).
- Cabang baru: `fitur/buy-sell-20261229`. Commit `f0c2ef8` "0: paket dokumen" (80 berkas, sekitar 21 MB, sebagian besar PNG acuan).
- `docs/2026-12-29/catatan-maju/` dan `harga-siang/` dibiarkan tak terlacak.

## Pembanding tes

Dari `docs/2026-12-28/desain-desktop/hasil-uji.md`: **4.666 lulus, 13 dilewati** (pembuat gambar), 0 gagal. Dijalankan per kelompok karena memori. Uji sungguhan a sampai h di paket itu masih BELUM DIUJI. Versi `0.9.0+3`.

## Sisa paket lama

`docs/2026-12-27/buy-sell/` tidak ada di repo. Tidak ada kode atau commit `titik_balik` atau `kekuatan_harian`. Kata "BUY SELL" hanya muncul sebagai tempat kosong dari paket desain desktop: `layar_detail.dart:20` (DD60), `tab_halaman.dart:59` (DD25), `arti_label.dart:4`, dan tiga tes di `test/desain/`.

Tes yang menyebut ketiadaan baris "Tanda" atau tab BUY SELL (`test/desain/detail_test.dart`, `sub_tab_test.dart`, `kepala_test.dart`) akan perlu disesuaikan di T6 dan T8 (baris Tanda, sub tab). Tab utama BUY SELL milik paket 2, jadi `kepala_test.dart` tidak berubah di paket ini.

## Butir 5: nama yang diminta

Semua ada. `rutAwalUji` sudah `rutIhsg` (`router.dart:22`), sesuai LB12; komentar DD27 (USULAN) ada di `router.dart:19` dan `pengalihan.dart:8`. Isi dan tanda tangan tiap nama belum diperiksa satu per satu; yang dibaca rinci: `DataChart`, `dataChartProvider`, `ChartHarga`/`IsiChart`, `PanelChart`, `LayarDetail`, `MemoJenuhBawah`, `pembaru_live.dart`, `JenuhChart`.

## Butir 6

### Tempat lapisan siang (SG10)

- Provider baru di berkas baru `lib/features/utama/chart/data_chart_siang.dart` (keluarga per kode): baca bar dari `hargaRepositoryProvider` lewat `dataChartProvider(kode)`, `ref_date` dari `kesegaranProvider`, dan baris harga siang; hasilnya `DataChart.dari(kode, barGabungan)`.
- Penggabungan bar (buang bar > `ref_date`, tambah bar hari ini) sebagai fungsi murni di `lib/core/` (bagian T2, SG4).
- `ChartHarga` dan `PanelChart` mendapat parameter seperti `denganJenuh`, mis. `denganSiang`, bawaan mati. Hanya Detail yang menyalakan, sehingga chart IHSG dan HP tidak berubah.
- `dataChartProvider` dan provider lama lain tidak diubah.

### Tekan dan tahan di kanvas (BS6)

`_AreaGambar` (`chart_harga.dart`) sekarang: `Listener` (scroll = zoom) > `MouseRegion` (crosshair) > lukisan + lapisan crosshair. Tidak ada gestur geser atau ketuk.

Usul: tanda sebagai widget `Positioned` di atas lapisan crosshair, area tekan tinggi minimal 44 px, masing-masing dengan `Listener` sendiri (down, up, cancel), `MouseRegion.onExit`, `Focus` (Spasi ditahan, Enter), dan `Semantics`.

- Rentang muncul saat ditekan. Lepas sebelum 300 ms = klik, buka kartu; sesudahnya tidak (BS6a).
- `PainterCrosshair` mendapat satu `ValueNotifier` "sedang ditahan" dan tidak menggambar selama itu.
- Hover dan zoom tetap jalan karena `MouseRegion` dan `Listener` induk masih menerima kejadian di atas anaknya. Ini dari cara kerja hit test Flutter, belum dicoba; diuji di T6.

`GestureDetector.onLongPress` tidak dipakai: jedanya 500 ms dan tidak memunculkan rentang saat baru ditekan.

### Baris Tanda dan Label di 1080 dan 1280 px

Dihitung dari `ukuran/05` dan `05g` dan lebar tata letak di kode, **bukan diukur di app**. Panel chart = lebar jendela − 12 − 376 (kolom kanan) − 286 bila panel saham terbuka (bawaan: terbuka).

| Lebar jendela | Panel chart, saham terbuka | Panel saham tertutup |
|---|---|---|
| 1080 | 406 | 692 |
| 1280 | 606 | 892 |

| Baris | Butuh (kira-kira) | 1080 terbuka | 1280 terbuka |
|---|---|---|---|
| Tanda: tiga tombol | 281 | muat | muat |
| Tanda: tombol + petunjuk kanan | 590 | tidak muat | pas-pasan |
| Label: delapan tombol | 636 | tidak muat | tidak muat |

Dengan panel saham tertutup, ketiganya muat. Usul (USULAN, perlu putusan sebelum T6/T7): tombol Label turun ke baris kedua bila tidak muat, supaya semua terlihat; petunjuk kanan disembunyikan bila tidak muat dan isinya pindah ke tooltip. Alternatifnya gulir mendatar tanpa bilah seperti toolbar (DD63), dengan risiko tombol paling kanan tidak terlihat.

## Putusan Ikhsan sesudah laporan (29 Des 2026, "sesuai saranmu")

Mengikat untuk T5 sampai T7:

- **Baris Label:** tombol turun ke baris kedua bila tidak muat, sehingga semuanya terlihat.
- **Petunjuk "Klik tanda …":** disembunyikan bila tidak muat, isinya pindah ke tooltip.
- **S/R, Fibo, dan Gap di chart:** tetap dihitung dari bar penutupan, tidak memakai bar hari ini (menjawab PERLU DICEK butir 2).

## PERLU DICEK

1. **Jenuh bawah dan bar hari ini (T5).** `JenuhChart.susun` menandai garis support "berlaku" hanya bila sampai di bar terakhir. Bila diberi daftar tanggal yang memuat bar hari ini, garis yang berlaku, labelnya, dan kata kondisi untuk pembaca layar hilang. Penyusunan harus memakai tanggal penutupan saja.
2. **S/R, Fibo, dan Gap di chart (T5).** Ketiganya dihitung dari `DataChart` yang tampil. LB8 menyebut support dan resist panel tetap dari penutupan, dan panel menerima S/R dari chart (`levelTampilProvider`). HS13d tidak menyebut S/R, Fibo, atau Gap. Usul: ketiganya tetap dari bar penutupan.
3. **Bar belum selesai di Jenuh bawah.** `hasilJenuhBawahProvider` memakai `dataChartProvider`, yang bisa memuat bar hari ini yang belum selesai dari `price_history` (kasus BLTA di SG4). SG10 melarang mengubahnya, jadi dibiarkan; di chart Detail, kondisi dari bar itu tidak boleh ditempel ke bar siang (ikut butir 1).
4. **Baris harga di atas chart (T5).** Teksnya dibentuk dari `barUtamaProvider` (`panel_chart.dart`), bukan dari `DataChart`. LB8 perlu jalur terpisah di `PanelChart`.
5. **Kunci git usang.** `.git/refs/heads/fix/sr-ikuti-candle-terlihat.lock` (0 byte, 23 Nov 2026) membuat `git gc` otomatis gagal sesudah commit. Commit tetap berhasil. Berkas itu tidak saya hapus.
6. **PR #16** belum digabung: `CHANGELOG.md` dan aturan n tidak ada di cabang ini. Berpengaruh di Z2.

## Tidak dikerjakan

Semua kode app (T1 dan seterusnya). Tidak ada SQL dan tidak ada akses Supabase. Tidak di-push.

## Tes yang ditulis

Tidak ada.
