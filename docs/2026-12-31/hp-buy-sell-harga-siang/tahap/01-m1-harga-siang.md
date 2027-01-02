# M1. Harga siang hidup di HP dan logika murni

Aturan: MU, MS1 sampai MS5, MD4, MD5, MP2, MP3, MN4 sampai MN8, MN10, MN13, MN14. Tidak ada tampilan baru.

## Berkas
| Berkas | Perubahan |
|---|---|
| `lib/features/seluler/kerangka_seluler.dart` | langganan kedua untuk `pemeriksaSiangProvider` |
| `lib/features/seluler/kontrol_cache.dart` | tarik untuk menyegarkan dan akhir sesi |
| `lib/bersama/data_siang.dart`, `pembaru_live.dart` | hanya komentar "desktop saja" |
| `lib/core/seluler/daftar_saham.dart` (baru) | urutan dan pencarian MD4, MD5 |
| `lib/core/seluler/notifikasi_bursa.dart` (baru) | mesin MN4 sampai MN8, MN10, MN13 |

## Langkah
1. **Pemeriksa siang.** `_sambung()` sekarang memakai `_pembaru ??= ref.listenManual<void>(pembaruLiveProvider, …)`. Tambah satu field langganan lagi untuk `pemeriksaSiangProvider`, dibuat di `_sambung()`, ditutup dan di-`invalidate` di `_putus()`, sama persis caranya. `dispose` memakai jalur yang sama.
2. **Kembali ke depan.** Pada cabang yang memanggil `_sambung(); _segarkanBilaPerlu()`, panggil juga `siangProvider.notifier.muat()` sekali. `muat()` sudah menolak panggilan ganda. `SiangNotifier.build()` juga memanggil `muat()` sendiri saat pertama dibaca, jadi jangan memanggilnya lagi saat app baru dibuka.
3. **Tarik untuk menyegarkan.** `segarkanSemua` ikut memanggil `muat()`. Kegagalannya tidak boleh menggagalkan penyegaran lain.
4. **Akhir sesi.** `akhiriSesiData` ikut meng-`invalidate` `pemeriksaSiangProvider`, `siangProvider`, `potretSiangProvider`, `kekuatanHarianProvider`, dan provider data di `features/buy_sell/data_calon.dart`, supaya data akun lama tidak terbawa.
5. **Daftar saham (murni).** Fungsi urut menerima daftar (kode, persen atau null) dan pilihan urutan. Persen null selalu paling bawah, juga saat urutan Turun.
6. **Mesin notifikasi (murni, tanpa `DateTime.now()`).** Masukan: kode Watchlist, harga, potret, titik siang, `refDate` (tanggal penutupan terakhir, dibutuhkan `barisSementara`), hari ini, sekarang, status, batas, tiga saklar, dan daftar hari itu. Keluaran: isi notifikasi atau null, dan daftar baru. Pakai `sahamBergerak` dan `barisSementara`; jangan menulis ulang rumusnya.
   - Daftar hari itu memuat: tanggal, batas saat dicatat, pasangan (kode, arah), pasangan tanda (kode, sisi), dan tanda yang gugurnya sudah dikabarkan. Beri `toJson` dan pembaca yang aman: isi rusak dianggap daftar kosong, tidak melempar.
   - "Hari ini" adalah tanggal WIB, bukan tanggal zona waktu HP.

## Jebakan
- `pemeriksaSiangProvider` hanya jalan bila `mode == ModeData.live`. Itu benar, jangan diubah.
- Perhitungan batang peta panas (MP2) **jangan** di `lib/core`: `TingkatPetaPanas` ada di `lib/ui/tema_seluler/warna_peta_panas.dart` karena memuat warna. Dikerjakan di M4.
- `^JKSE` ada di peta harga siang. Saring dengan `hargaSahamSaja` atau `kodeIhsgYahoo` sebelum menghitung.
- Persen negatif di teks notifikasi memakai "−" (U+2212), satu desimal, koma.

## Tes yang ditulis
- `test/core/seluler/notifikasi_bursa_test.dart`: tiap langkah dan kasus karangan di `contoh/harapan_notifikasi.json` (baca `cara` di berkas itu dulu); hari berganti; berbalik arah; naik lagi sesudah turun; batas diganti di tengah hari; status `basi`, `kosong`, `dimatikan`; saham janggal; titik di bawah Rp50; 13.29, 13.30, 14.59, 15.00; gugur hanya bila pernah dikabarkan; JSON daftar rusak.
- `test/core/seluler/daftar_saham_test.dart`: empat urutan, persen null, kode sama persen.
- `test/features/seluler/harga_siang_hp_test.dart`: pemeriksa berhenti saat app ke belakang, jalan lagi sekali saat kembali, tidak ganda saat `inactive` lalu `resumed`, bersih sesudah keluar akun.
