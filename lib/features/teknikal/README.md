# Fitur Teknikal (edukasi)

Tab atas **Teknikal** (`/teknikal`, paling kanan) dengan sub tab **Chart · Stoch RSI · MACD**: kartu contoh untuk belajar membaca bentuk. Semua grafik adalah **DATA CONTOH** dari `assets/teknikal/` dan bukan harga pasar. Tab ini tidak membaca Supabase dan tidak memanggil layanan luar.

Acuan: `docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md` (T0 sampai T8) dan artboard 7e di kanvas desain.

## Berkas

| Berkas | Isi |
|---|---|
| `model_contoh.dart` | Model immutable, `SubTabTeknikal`, dan parser ketat `uraiHalamanContoh` yang melempar `GalatAsetContoh` (Dart murni) |
| `logika_teknikal.dart` | `hitungStoch`, `hitungMacd` (memanggil `stochRsi`, `macd` di `lib/core/indikator`), `persilangan`, skala, dan rentang (Dart murni) |
| `data_teknikal.dart` | Provider: memuat aset (`rootBundle`, bisa ditimpa di tes), mem-parse, dan menghitung deret sekali; sub tab terpilih |
| `painter_kartu.dart` | `PainterKartu` (CustomPainter): candle, volume, Stoch RSI, MACD/histogram, dan anotasi |
| `kartu_contoh.dart` | Widget kartu `TampilanKartuContoh` |
| `halaman_contoh.dart` | Isi sub tab `TampilanHalamanContoh`: kepala, seksi, grid, panel Sumber/Bukti, memuat, galat |
| `bar_sub_tab.dart` | Bilah sub tab (meniru `BilahTabDetail`) |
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
6. **Warna %K** biru (`accent`) mengikuti desain. Panel Stoch RSI di chart Utama memakai ungu (`ml`). Perbedaan ini disengaja.
7. **Bar perintah**: `TEKNIKAL` (tanpa kode, USULAN) membuka tab ini tanpa mengubah saham terpilih. `TEKNIKAL KODE` ditolak dengan pesan. Ditambahkan sebagai varian `BukaTeknikal` di `lib/core/perintah/perintah.dart`; kata 8 huruf ini tidak mungkin bentrok dengan kode saham 4 huruf.
8. **Golden**: tidak ada golden baru per sub tab. Sembilan golden tab atas (IHSG, Detail, Orbit) diperbarui hanya karena label Teknikal.
9. **Kolom di jendela sempit** (USULAN): lebar isi < 1100 menjadi paling banyak 2 kolom, < 640 menjadi 1 kolom.
10. **Nama widget** `TampilanKartuContoh` dan `TampilanHalamanContoh`, supaya tidak bentrok dengan model `KartuContoh` dan `HalamanContoh` (dokumen menyebut nama model untuk keduanya).
11. **Galat** memakai kelas sendiri `GalatAsetContoh` (USULAN), bukan `ParsingGalat` yang ditujukan untuk tabel Supabase.
