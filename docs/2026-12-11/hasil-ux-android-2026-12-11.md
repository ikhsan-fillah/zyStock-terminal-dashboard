# Hasil UX Android, 11 Des 2026

Cabang: `fitur/android-ux-20261211` (dari cabang Android terbaru). Tidak ada push.
Prompt: `prompt-cli-android-ux-2026-12-11.md` (UX0 sampai UX5). Rangkuman desain:
`rangkuman-fitur-mobile-2026-12-11.md`.

Semua tahap hanya membaca data dari Supabase. Satu-satunya yang disimpan adalah
preferensi di HP (riwayat Cari dan susunan kartu tab IHSG), lewat
`PengaturanSeluler` dengan daftar kunci yang diizinkan.

## Daftar commit

| Tahap | Commit | Ringkasan |
|---|---|---|
| UX0 | (tanpa kode) | Persiapan: cabang dibuat, kode dipetakan |
| UX1a | `6634f9a` | Watchlist saya berlabel jumlah saham berdata broker |
| UX1b | `c006f37` | Ketuk tab aktif menggulir halaman ke atas |
| UX1c | `a80aa9f` | Riwayat Cari dan chip Watchlist saya di lembar Cari |
| UX1d | `962c391` | Badge jumlah "perlu keputusan" di tab Analisa |
| UX1e | `fad27a1` | Pintasan tekan lama ikon app dan kanal notifikasi berbadge |
| UX2 | `7866293` | Peta panas di tab IHSG dan layar lengkap |
| UX3 | `7476801` | Detail: chip lompat, bilah menempel, geser antar saham |
| UX4 | `70ff5bf` | Intip (tekan lama) dan Penjelasan istilah |
| UX5 | `9d82030` | Atur kartu tab IHSG |

## UX5: yang dikerjakan

- `lib/core/seluler/susunan_ihsg.dart`: model murni `SusunanIhsg` dan enum
  `KartuTabIhsg` (sepuluh kartu). Urutan deklarasi enum adalah urutan bawaan, sama
  dengan tab IHSG sebelum UX5.
  - Kartu IHSG terkunci: tidak bisa disembunyikan, tidak bisa dipindah, dan tidak
    ada kartu lain yang bisa melewatinya ke atas. Simpanan yang melanggar ini
    diperbaiki saat dibaca.
  - Kartu baru yang belum ada di simpanan disisipkan di belakang kartu bawaan
    terdekat sebelumnya yang sudah ada. Kartu yang sudah dihapus dari kode
    diabaikan. Duplikat dibuang. Isi rusak memberi susunan bawaan dan tidak pernah
    melempar.
- Penyimpanan: kunci baru `seluler.susunan_ihsg` di `KunciPengaturan` (dan di
  daftar `semua`), `PengaturanSeluler.susunanIhsg` dan `simpanSusunanIhsg`.
  Susunan bawaan menghapus kuncinya. Provider: `susunanIhsgProvider`.
- Layar `LayarAturIhsg` (`/pengaturan/kartu-ihsg`): `ReorderableListView` bawaan
  dengan pegangan titik enam (48 dp), saklar per kartu, ikon gembok dan tag "Selalu
  tampil" untuk IHSG, ringkasan "N dari M kartu tampil", dan tombol "Kembalikan
  urutan awal" (mati bila sudah bawaan). Baris masuk lewat Pengaturan > Lainnya >
  "Kartu tab IHSG". Pada teks sistem besar, tag "Selalu tampil" turun ke bawah
  keterangan supaya tidak meluap.
- Tab IHSG (`susunKartuTabIhsg` di `layar_ihsg_seluler.dart`) membaca susunan.
  Kartu tersembunyi tidak dibangun, jadi datanya tidak dibaca di layar.
  Ubin Analisa swing dan ML IHSG tetap berdampingan bila bersebelahan dan tampil
  dua-duanya; bila hanya satu yang tampil atau keduanya terpisah, ubinnya penuh
  lebar (`BagianSwingMl(swing:, ml:)`).
- `KepalaLayar` mendapat parameter `keterangan` (baris kecil di bawah judul).

Ringkasan malam sudah diperiksa: `pemeriksa_malam.dart` membaca repositori
langsung (harga, orbit, ringkasan, swing, watchlist), bukan provider yang dipakai
kartu di layar. Jadi menyembunyikan kartu tidak menghentikan pengambilan data untuk
ringkasan malam.

Susunan kartu bukan data milik akun, jadi tidak dihapus saat keluar akun (berbeda
dengan riwayat Cari).

## Susulan sesudah UX5: keterangan hidup di layar Atur

`layar_atur_ihsg.dart` membaca `kodeWatchlistBrokerProvider` dan
`dataPetaPanasProvider` (sumber yang sama dengan kartunya, tanpa kueri baru).
Hanya kartu yang tampil yang dibaca. Data belum terbaca atau gagal: keterangan
statis, bukan angka karangan. Tiga tes ditambah di `atur_ihsg_test.dart`.

## Tes UX5

- `test/core/seluler/susunan_ihsg_test.dart`: urut ulang, IHSG tidak bisa
  disembunyikan atau dipindah, tidak ada yang melewati IHSG, reset, simpan dan baca
  ulang, kartu baru di posisi bawaan, kartu terhapus diabaikan, simpanan yang
  melanggar aturan diperbaiki, isi rusak.
- `test/features/seluler/atur_ihsg_test.dart`: layar (jumlah, gembok, saklar,
  seret, reset, dibaca ulang dari simpanan, tanpa penyimpanan, teks 2x) dan susunan
  tab IHSG (kartu tersembunyi tidak dibangun, hero tetap di atas, swing dan ML
  sebaris atau tunggal atau terpisah, urutan pengguna dipakai).

## Hal PERLU DICEK

1. **Nama emiten di Intip dan kepala Detail (UX4).** Tidak ada di kontrak data,
   jadi tidak ditampilkan. Perlu sumber (kolom atau tabel) sebelum bisa ditulis.
2. **Ikon notifikasi "Z naik" (UX1e).** Desain `Logo.dc.html` tidak ada di repo,
   jadi ikon notifikasi belum diganti.
3. **Daftar kartu di desain `AturIHSG` hanya sembilan; di kode ada sepuluh (UX5).**
   Desain tidak memuat "Pasar global", padahal kartunya ada di tab IHSG. Saya
   memasukkannya sebagai kartu yang bisa diatur. Keterangan hidup (Watchlist saya
   "N saham berdata broker", Peta panas "..., N saham") sudah ditambahkan sesudah
   UX5 (lihat "Susulan"); kartu lain tetap keterangan statis.
4. **Peta panas dan ubah harian (UX2).** Sumbernya snapshot Orbit (`ubah_pct` hari
   ke-0), tanpa kueri baru. Kebutuhan view khusus dicatat sebagai bagian M di
   `docs/permintaan-skema.md`; belum diterapkan.
5. **Sektor di Peta panas layar lengkap (UX2).** Filter Sektor dibuat nonaktif
   karena `emiten_sektor` masih kosong.
6. **Batas zona Stoch RSI (UX4).** Kode memakai `< 20`, `20 sampai 80`, `> 80`.
   Artboard menulis `≤ 20` dan `≥ 80`. Saya ikut kode supaya konsisten dengan
   penanda di tab Teknikal.
7. **Intip hanya menampilkan persen (UX4).** Selisih rupiah tidak ada di data
   yang sudah diambil, jadi tidak ditulis.
8. **Uji di HP sungguhan.** Gestur seret, tekan lama, geser kepala Detail, dan
   pintasan ikon app baru diuji di tes widget, belum di perangkat.

## Hal USULAN yang dipakai

- Delapan kotak per daftar "Naik terbesar" dan "Turun terbesar" di tab IHSG
  (`panel_peta_panas_ihsg.dart`, rangkuman 11 Des).
- Skala warna Peta panas sembilan tingkat (UX2) dan bingkai lavender 2,5 px untuk
  Watchlist saya.
- Titik posisi "i/N" dan geser kiri atau kanan di kepala Detail untuk saham
  Watchlist saya (UX3).
- Riwayat Cari maksimal lima saham (UX1c).
- Teks tujuh istilah di `core/seluler/istilah.dart` ditulis dari kode dan
  definisi yang sudah ada (UX4); teks Saham B tanpa angka supaya tidak usang.
- Tidak ada skema baru yang diterapkan. Semua tetap di tingkat usulan di
  `docs/permintaan-skema.md`.

## Verifikasi

`flutter analyze` bersih. Tes UX5 (28) hijau. Lari penuh `flutter test` pertama mencatat 3 kegagalan yang peka beban (salah satunya `kesegaran_batas_test`, yang lulus bila dijalankan sendiri dan juga pada kode sebelum UX5). Lari penuh ulang pada commit `9d82030`: semua tes hijau, tanpa kegagalan. UX5 tidak menyentuh kode desktop.
Golden HP yang berubah sepanjang UX1 sampai UX4 sudah diperbarui dengan sengaja
dan ditinjau. UX5 tidak mengubah golden yang ada.
