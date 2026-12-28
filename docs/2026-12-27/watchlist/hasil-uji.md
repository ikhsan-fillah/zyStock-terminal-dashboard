# Hasil uji paket Watchlist (tahap Z)

Diuji 28 Des 2026, cabang `fitur/tiga-daftar-saham-20261227`, commit `83c7125`.

## Uji otomatis dan build

| Langkah | Hasil |
|---|---|
| `flutter analyze` | Bersih, "No issues found!" |
| `flutter test` | 4.430 lulus, 0 gagal (tahap 0: 4.375 lulus) |
| `flutter build windows --release --dart-define-from-file=env/app.json` | Berhasil |

Di W1 sampai W4 hanya tes yang terkait yang dijalankan. Analyze dan tes penuh baru
dijalankan di tahap Z.

## Uji sungguhan (data live)

`.exe` hasil build dijalankan dan jendelanya dipotret. Data penutupan Rab 23 Des 2026.

| Uji | Isi | Hasil |
|---|---|---|
| a | Kolom `pilihan` belum ada | **LULUS lewat tes otomatis saja**, karena SQL 028 sudah diterapkan |
| b | Semua 154, Watchlist 39, Broker 7/10 | **LULUS**: ketiga chip menampilkan angka itu, chip Watchlist terpilih, ★ tampil, saham pertama (ARCI) terpilih |
| c | Tambah dan lepas bintang, tutup app, buka lagi | **LULUS** (dicoba Ikhsan 28 Des, dilaporkan "aman", tanpa rincian) |
| d | Penuhi Broker sampai 10, coba yang ke-11, kembalikan | **LULUS** (dicoba Ikhsan 28 Des, dilaporkan "aman", tanpa rincian) |
| e | Esok malam, saham di luar Watchlist tetap mendapat harga baru | **BELUM DIUJI** |

Juga **BELUM DIUJI** di layar sungguhan: chip Watchlist dan Broker di Pemindai, tanda B di
Orbit, ringkasan watchlist di chat, dan seluruh perubahan app HP (APK belum dibangun).

## Keputusan sementara (USULAN), mohon dicek

1. Semua "Watchlist saya" di HP memakai saham berbintang: tab IHSG, Peta panas, geser di
   Detail, lembar Cari, dan lembar Intip. Labelnya "N saham pilihan".
2. Ringkasan watchlist di chat memakai saham berbintang, bukan semua saham.
3. Saham pertama yang terpilih di Detail mengikuti chip yang sedang terbuka.
4. Panel saham dilebarkan 20 px (276) untuk kolom bintang.
5. Bintang pada saham yang baru ditambahkan lewat "+ Tambah" (WL9).

## Perubahan di luar batasan

- Tombol di dalam baris daftar saham sekarang terbaca pembaca layar (`ZyFocusable`,
  `anakTetapTerbaca`). Sebelumnya tertelan label baris.
- `docs/kontrak-data.md` bagian 2 diperbarui: kolom `broker_collect` dan `pilihan`, tiga daftar.
- Golden yang diperbarui: `detail_segar`, `detail_basi`, `detail_kosong`, `orbit_segar`,
  `orbit_basi`, `orbit_kosong`, `seluler_ihsg_412`, dan lima `seluler_ukuran_ihsg_*`.

## PERLU DICEK

1. **Teks "watchlist" lama** yang sekarang bisa salah dibaca (belum diubah, di luar batasan):
   - Lembar Cari HP: bagian berjudul "Watchlist" berisi semua saham, di lembar yang sama
     dengan "Watchlist saya" (saham berbintang).
   - "BUKAN WATCHLIST BROKER", "bukan watchlist broker", dan "Ikutkan lewat tombol B di
     watchlist." di panel broker (desktop dan HP). Contoh: ARCI ada di Watchlist tetapi
     bertag "Bukan watchlist broker".
   - "watchlist" yang berarti semua saham: tombol "< Watchlist" di Detail, "sudah ada di
     watchlist.", "Batalkan … dari watchlist", "belum di watchlist" (HP), pesan di
     `permintaan.dart`, `format_ml.dart`, `belum_ada_riwayat.dart`, `tambah_watchlist.dart`.
   - Judul "Sentimen 5 hari · IHSG & watchlist" di Berita (isinya daftar Broker).
2. **Jumlah chip Pemindai** hanya menghitung saham yang punya angka harian server, jadi bisa
   lebih kecil dari angka di panel Detail. Belum dibandingkan dengan data live.
3. **Versi app tidak dinaikkan** (langkah 4). Aturan n dan `CHANGELOG.md` ada di PR #16 yang
   masih terbuka. Versi di cabang ini masih `0.9.0+3`.
4. SQL 028 disalin ke `zyStock-machine-learning/sql/` tetapi belum dikomit di repo itu.
