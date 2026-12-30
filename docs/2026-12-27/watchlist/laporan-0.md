# Laporan tahap 0: Semua saham, Watchlist, Broker (28 Des 2026)

Tanpa kode app. Tidak ada SQL yang dijalankan.

## 1. Git dan pangkal cabang
- Berkas terlacak yang berubah: tidak ada. Berkas tak terlacak milik pekerjaan lain dibiarkan.
- `origin/main` (`87ce34a`, PR #14) **belum** memuat `a85034f`. Pangkal yang dipakai: ujung `fitur/chat-hp-20261227` (`5b119ee`), sesuai URUTAN nomor 1. Tidak ada penggabungan.
- `5b119ee` satu commit di depan `origin/fitur/chat-hp-20261227` (belum di-push). Isinya hanya satu baris di `docs/2026-12-25/hp-gerak-chat/hasil-uji.md`.
- Cabang baru `fitur/tiga-daftar-saham-20261227`; commit `f147d57` hanya folder `docs/2026-12-27/watchlist/`.
- **PR #16 (aturan n) belum di-merge** (`origin/claude/project-thread-3la1q1`, `37ecafb`). Di cabang ini versi masih `0.9.0+3`, tidak ada `CHANGELOG.md`, tidak ada aturan n. Tahap Z langkah 4 bergantung padanya. URUTAN menyarankan PR #16 di-merge dulu; tidak digabungkan dari sini.

## 2. Pembanding
Flutter 3.47.5, Dart 3.13.4.

| Perintah | Hasil |
|---|---|
| `flutter analyze` | bersih ("No issues found!") |
| `flutter test` | 4.375 lulus, 0 gagal, 0 dilewati (13 menit 21 detik) |

## 3. Simbol yang diperiksa
Semuanya ada.

| Simbol | Tempat | Keadaan sekarang |
|---|---|---|
| `WatchlistItem` | `lib/data/models/watchlist_item.dart` | punya `brokerCollect`, belum `pilihan` |
| `WatchlistRepository`, `Live`, `Contoh` | `lib/data/repositories/` | `baca`, `tambah`, `nonaktifkan`, `ubahBroker` |
| `WatchlistGalat` | `watchlist_galat.dart` | belum memetakan `23514` |
| `susunUniverse`, `FilterUniverse`, `labelChip` | `lib/core/watchlist/universe.dart` | filter `semua` dan `b`; urutan B dulu lalu abjad |
| `PanelWatchlistDetail`, `BarisWatchlistDetail`, `lebarWatchlistDetail` | `lib/features/detail/panel_watchlist_detail.dart` | lebar 256; judul "Watchlist · N saham"; chip dalam `Row` |
| `daftarUniverseProvider`, `filterUniverseProvider` | `lib/features/watchlist/data_universe.dart` | filter bawaan `semua` |
| `FilterPemindai` | `lib/core/pemindai/pemindai.dart` | chip B berlabel "B" |
| `kodeWatchlistBrokerProvider` | `lib/features/seluler/data_tab_ihsg.dart` | memakai `broker_collect` |
| `codec_cache.dart` | `lib/data/seluler/` | `watchlistKeJson` belum memuat `pilihan` |
| `hanya_membaca_test.dart` | `test/kebijakan/` | membatasi berkas, tabel, dan metode, bukan kolom; `ubahPilihan` di `watchlist_repository_live.dart` akan lolos |

## 4. Arti ★, `watchlistProvider`, dan `brokerCollect` di `lib/`

### ★
Hanya di Orbit dan semuanya berarti **Broker**: `orbit_scene.dart:284`, `panel_orbit.dart:371`, `:406`, `:453`. Cocok dengan WL12.

### Berarti Broker (`broker_collect`)
| Tempat | Disebut WL14 |
|---|---|
| Ringkasan broker (`ihsg/data_pasar.dart:61-96`), `swingBProvider` (`:294`) | ya |
| Tab Broker (`detail/broker/`, `broker_flow/`), `seluler/data_broker_hp.dart`, `panel_flow_hp.dart` | ya (tab Broker) |
| `fundamental/data_fundamental.dart` | ya |
| `berita/layar_berita.dart`, `panel_statistik_berita.dart` | ya (chip Berita) |
| `watchlist/data_watchlist.dart` (`jumlahBrokerProvider`) | tidak; tetap Broker |
| `seluler/data_saring.dart` (`sahamBProvider`), `data/seluler/pemeriksa_malam.dart` | tidak; tetap Broker |
| `adaB` di Orbit, Pemindai, panel Detail | WL5, WL12, WL13 |
| HP `kodeWatchlistBrokerProvider` | lihat PERLU DICEK 1 |

### Berarti Semua saham (`watchlistProvider` tanpa saringan broker)
`chat/tambahan_chat.dart` (PERLU DICEK 2), `detail/bar_cari_kode.dart`, `swing/daftar_saham_swing.dart`, `watchlist/form_tambah.dart`, `watchlist/data_universe.dart`, HP `kodeWatchlistProvider` (pencarian). Tidak ada yang bertentangan dengan WL14.

## 5. Nomor SQL
Nomor tertinggi di `zyStock-machine-learning/sql/` adalah **027**; 028 belum dipakai di cabang mana pun yang ada di laptop. Nama `028_watchlist_pilihan.sql` bisa dipakai apa adanya (disalin di W1).

Repo ML sedang di `fitur/analisa-otomatis-20261213` dengan perubahan belum dikomit: `sql/020` dan `broker-ingest` berubah; `sql/005`, `022`, `026`, `027` belum terlacak.

## PERLU DICEK (butuh keputusan Ikhsan)

**1. "Watchlist saya" di HP ada di lebih dari satu tempat (sebelum W4).** WL15 hanya menyebut tab IHSG, tetapi nama dan sumber yang sama dipakai di:
- bingkai dan saringan Peta panas (`data_peta_panas.dart`, `core/seluler/peta_panas.dart`; PUTUSAN D11-1: ber-broker),
- chip di lembar Cari (`lembar_cari.dart:122`),
- label di lembar intip (`lembar_intip.dart:334`),
- geser antarsaham dan titik "i/N" di Detail (`layar_detail_seluler.dart:399`),
- jumlah saham di layar atur IHSG (`layar_atur_ihsg.dart`).

Apakah semuanya ikut pindah ke `pilihan`? Usul: ya, supaya satu nama berarti satu daftar.

**2. "Ringkasan watchlist" di chat.** Sekarang berisi semua saham aktif (154). Tidak disebut WL mana pun. Tetap Semua saham, atau menjadi Watchlist (39)? Usul: Watchlist.

**3. Saham yang terbuka pertama kali di Detail (W2).** `_pilihAwal` (`layar_detail.dart`) memilih baris pertama seluruh daftar. Sesudah WL10 (abjad), itu bisa saham di luar Watchlist, padahal chip Watchlist yang terbuka (WL6). Usul: pilih baris pertama dari chip yang terbuka.

**4. `docs/kontrak-data.md` bagian 2 tertinggal.** Kolomnya tidak memuat `broker_collect`, dan isinya masih menyebut empat saham (BBCA, CUAN, DOOH, MMIX). Usul: W1 menambahkan `broker_collect` bersama `pilihan`.

**5. Jumlah chip Pemindai (W3).** Pemindai hanya memuat saham yang ada di angka harian server (`data_pemindai.dart:47`). Saham Watchlist yang tidak ada di sana tidak terhitung, jadi jumlahnya bisa berbeda dari panel Detail. Belum diperiksa terhadap data live.

## Catatan untuk W1 sampai W3 (tidak perlu keputusan)
- `WatchlistRepositoryCache` (`data/seluler/repositori_cache.dart:206`) juga mengimplementasikan antarmuka ini dan tidak disebut dokumen. `ubahPilihan` di sana harus menolak seperti `ubahBroker`.
- Tujuh berkas tes punya kelas `implements WatchlistRepository`; semuanya perlu metode baru.
- `WatchlistRepositoryContoh` membuang `note`, `createdAt`, dan penanda lain tiap kali membuat ulang baris (`tambah`, `nonaktifkan`, `ubahBroker`).
- Pemicu SQL 028 juga jalan saat `is_active` diubah: mengaktifkan lagi saham ber-B ketika Broker sudah 10 ditolak dengan `23514`. Pemetaan WL4 perlu mencakup `tambah`.
- `pesanBatasB` ada di `features/detail/`; pemetaan galat di lapisan data tidak boleh mengimpornya.
- Teks yang memakai "watchlist" untuk Semua saham dan belum disebut WL: tombol "< Watchlist" (`layar_detail.dart:151`), pesan "+ Tambah" (`tambah_watchlist.dart:34,37`), `swing/permintaan.dart:8`, `utama/ml/format_ml.dart:15`, `belum_ada_riwayat.dart:103`. Judul "Sentimen 5 hari · IHSG & watchlist" (Berita) sebenarnya berisi saham Broker.
