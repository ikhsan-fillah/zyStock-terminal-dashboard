# M2. Daftar saham dan Ganti saham

Aturan: MD1 sampai MD10. Acuan 03, 03b, 03c, 03d, 03e.

## Berkas
| Berkas | Perubahan |
|---|---|
| `lib/features/seluler/data_tab_ihsg.dart` | `kodeBrokerProvider`, pilihan daftar |
| `lib/features/seluler/panel_watchlist_ihsg.dart` | `BagianWatchlist` jadi "Daftar saham" |
| `lib/features/seluler/layar_daftar_saham.dart` (baru) | halaman/lembar 03 |
| `lib/features/seluler/lembar_cari.dart` | tiga pilihan di Ganti saham |
| `lib/data/seluler/pengaturan_seluler.dart` | kunci pilihan daftar |
| `lib/features/seluler/rute_seluler.dart`, `router_seluler.dart` | rute di bawah `/ihsg` |

## Sumber data
| Daftar | Sumber |
|---|---|
| Broker | baru: `isActive != false`, bukan indeks, `brokerCollect == true` |
| Watchlist | `kodeWatchlistSayaProvider` yang ada (`pilihan`, dengan cadangan cache lama) |
| Semua | `kodeWatchlistProvider` yang ada (semua saham aktif) |

Harga malam dari `kartuSahamProvider`, harga siang dari `hargaSiangProvider`. Garis dari `potretSiangProvider`.

## Langkah
1. Simpan pilihan di satu notifier, dipakai tab IHSG, halaman daftar, dan Ganti saham. Nilai awal dari `PengaturanSeluler`; nilai tersimpan yang tidak dikenal kembali ke Broker.
2. **Setiap kunci baru wajib masuk `KunciPengaturan.semua`**; bila tidak, baca dan tulisnya melempar galat.
3. `BagianWatchlist` punya DUA jalur tampilan: `butir()` (dipakai daftar malas `BagianBerbutir`) dan `build()`. Ubah keduanya. Judul kartu dan namanya di Atur kartu menjadi "Daftar saham"; kunci simpan `KartuTabIhsg.watchlist` tidak diubah.
4. Di tab IHSG paling banyak 5 baris, lalu "Buka daftar saham".
5. Halaman daftar memakai `ListView.builder`, sehingga potret hanya diminta baris yang sedang dibangun.
6. Pencarian di semua daftar; aturan cocok sama dengan `LembarCari` (`startsWith`, huruf besar).

## Jebakan
- (MD10) Geser antar saham di Detail (`layar_detail_seluler.dart`, `daftarWl`), Intip, dan Atur kartu juga memakai `kodeWatchlistSayaProvider`. Isinya **tetap Watchlist**. Jangan mengubah provider itu menjadi Broker.
- Di `LembarCari` ada penjaga `ModalRoute.of(context)?.isCurrent` dan pesan galat; keduanya dipertahankan.
- Kalimat kosong yang lama menyebut bintang; untuk Broker kosong pakai MD6.
- Bila `watchlistProvider` gagal dibaca, tampilkan galatnya dengan tombol coba lagi, bukan daftar kosong.
- Tidak ada tombol menambah atau menghapus saham di HP.

## Tes yang ditulis
`daftar_saham_hp_test.dart`: bawaan Broker; pilihan bertahan dan sama di tiga tempat; nilai tersimpan rusak; cari semua daftar; tidak ketemu; Broker kosong; saham tanpa transaksi "-"; potret hanya untuk baris terlihat; geser saham di Detail tetap mengikuti Watchlist. Sesuaikan `watchlist_kosong_test.dart`, `watchlist_broker_collect_test.dart`, `riwayat_cari_lembar_test.dart`, dan `halaman_malas_test.dart` hanya untuk judul dan isi yang memang berubah.
