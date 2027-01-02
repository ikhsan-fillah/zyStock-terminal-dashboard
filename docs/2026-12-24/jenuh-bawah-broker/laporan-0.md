# Laporan tahap 0: tab Broker 2x2 dan Jenuh bawah

24 Des 2026. Tanpa perubahan kode app. Tidak ada SQL yang dijalankan.

## 1. Keadaan git

- Sebelum mulai: tidak ada berkas terlacak yang belum dikomit. Berkas tak terlacak milik pekerjaan lain dibiarkan.
- `git fetch` berhasil.

## 2. Pangkal cabang

- `origin/main` (`901dd2c`) **belum** memuat d11 (`92ae6aa`). Pangkal cabang: ujung `fitur/chat-claude-20261223`.
- Cabang baru: `fitur/jenuh-bawah-broker-20261224`.
- Commit di `origin/main` yang belum ada di cabang ini: `9ffa0c5` (fraksi: tabel tick ditandai terverifikasi, hanya `lib/core/idx/tick_size.dart`) dan merge-nya `901dd2c` (PR #13). Tidak saya gabungkan.
- Commit paket dokumen: `6492e5f` "0: paket dokumen jenuh bawah dan broker" (9 berkas).

## 3. Pembanding

Flutter 3.47.5.

| Perintah | Hasil |
|---|---|
| `flutter analyze` | Bersih |
| `flutter test test/core test/data` | 1.563 lulus |
| `flutter test test/features` | 2.009 lulus |
| `flutter test test/golden test/kebijakan test/ui test/app_smoke_test.dart` | 138 lulus |
| **Jumlah** | **3.710 lulus, 0 gagal** |

Dijalankan per bagian karena tes penuh sekaligus pernah dimatikan sistem (memori).

## 4. Kode yang disebut

Semua nama di langkah 4 ada: `TabDetail`, `UkuranTabDetail`, `BarisSamaTinggi`, `PanelBigRitel`, `PanelNetPerHari`, `PanelBrokerFlow`, `susunSelNet`, `selTampil`, `selJanggal`, `kesimpulanKelompok`, `stochRsi`, `macd`, `dataChartProvider`, `MemoTeknikalSaham`, `SceneChart`, `JudulHarga`, `PanelWatchlistDetail`, `PenandaOrbitRingkas`, `BarisPemindai`, `FilterPemindai`, `barisPemindaiProvider`, `HarianSahamRepositoryLive.tabelBelumAda`, `StripHariIni`, `ZyScrollBehavior`, `RuangGulirTetap`.

Diperiksa lebih jauh:

- **Contoh vs indikator yang ada:** `stochRsi` dan `macd` dibandingkan dengan `contoh/*.json` (5 saham x 135 baris): %K (toleransi 0,001), tiga syarat (kecuali hari Berbalik yang dibekukan), dan `nilai_rata20` (toleransi 1) **0 beda**. Aturan Pantau, Berbalik, dan Batal belum diuji karena kodenya belum ada (J1). Tes sementaranya sudah dihapus.
- **Rumus SQL 025 vs Dart:** benih SMA MACD, histogram mulai indeks 33, RSI Wilder, Stoch 14, dan potongan 1.300 bar lalu buang OHLC tidak lengkap, semuanya sejalan dengan `indikator.dart` dan `DataChart`.
- **Mode contoh:** bar contoh berjumlah 1.300, jadi kondisi bisa dihitung.
- **App HP:** tidak memakai `BarisPemindai` atau `barisPemindaiProvider`. Ia memakai `SceneChart`, jadi penanda J3 harus mati secara bawaan.
- **Kanvas:** bisa dibuka. Artboard 9c (500 px | sisa) dan 9 (392 | sisa | 480, tinggi 420) sama dengan dokumen.

## 5. Pemakaian "◆" di `lib/` (JB10)

| Arti | Tempat |
|---|---|
| Nol / tidak berubah / tetap | `zy_change_text`, `perubahan`, `teks_ubah`, `tooltip_chart`, `fundamental_tampilan`, `ringkas_fundamental`, `format_broker`, `format_flow`, `panel_big_ritel` ("◆ 0 lot"), `format_analisa_b`, `format_jurnal` (R nol), `umur_analisa`, `format_teknikal`, `format_ml` ("◆ sama dengan base"), `bar_pendorong`, `panel_pemindai` (kolom Ubah dan persen), strip Hari ini (`layar_ihsg`, "◆ tetap"), `panel_kondisi_global`, `panel_orbit` |
| Netral | `teks_teknikal`, `tag_arah`, `halaman_teknikal_saham`, `tanda_sentimen`, `panel_statistik_berita`, `format_ml` ("◆ NETRAL") |
| Sideways / menunggu / campuran | `istilah_swing`, `format_swing`, `daftar_saham_swing`, `panel_status_berita_swing`, `kartu_level`, `format_jurnal`, `tren_pasar` (CAMPURAN) |
| Ditolak (analisa naik tinggi) | `tampilan_analisa_naik` |
| App HP | `intip`, `istilah`, `ikon_seluler`, `penanda_arah`, `grafik_jurnal_hp`, `komponen_analisa_hp` |

`◇` belum dipakai di mana pun. `✕` sudah berarti "janggal, tidak dihitung" (grafik broker), galat, "GAGAL", dan "BATAL" analisa.

## 6. Berkas yang akan disentuh

Nama berkas baru adalah USULAN.

| Tahap | Berkas |
|---|---|
| B1 | `lib/features/detail/tab_detail.dart`, `lib/features/detail/broker/panel_big_ritel.dart`; tes `test/features/detail/layar_detail_test.dart`, `panel_broker_test.dart` atau `panel_n6_test.dart` |
| B2 | `lib/features/detail/broker/panel_net_per_hari.dart`, `lib/core/broker/skala_net.dart` (baru); tes core dan `panel_n6_test.dart` |
| J1 | `lib/core/pemindai/jenuh_bawah.dart` (baru), `test/core/pemindai/jenuh_bawah_test.dart`, `test/fixtures/jenuh_bawah/*.json` |
| J2 | `lib/features/detail/jenuh_bawah/` (baru), `tab_detail.dart`, `lib/features/utama/panel_chart.dart` (tag di samping harga), `layar_detail.dart`, `zy_colors.dart` (#10263D), satu berkas sumber simbol-kata-warna di `lib/ui/komponen/`; tes dan golden |
| J3 | `lib/features/utama/chart/scene_chart.dart`, `painter_chart.dart`, `chart_harga.dart`, `panel_chart.dart`; tes chart |
| J4 | model dan repositori `kondisi_jenuh` (live, contoh) di `lib/data/`, `providers.dart`, `lib/core/pemindai/pemindai.dart`, `lib/features/ihsg/data_pemindai.dart`, `panel_pemindai.dart`, `layar_ihsg.dart`, `panel_watchlist_detail.dart`, `lib/bersama/pembaru_live.dart`, `docs/permintaan-skema.md`, `docs/kontrak-data.md`; tes dan golden IHSG |
| Z | `docs/2026-12-24/jenuh-bawah-broker/hasil-uji.md` |

## 7. Perbedaan dari dokumen

### Perlu keputusan Ikhsan

**A. Peringatan data sebagian di Big player vs ritel (sebelum B1).** TB7 menulis peringatan ini "tetap seperti sekarang". Kenyataannya panel desktop menghitung `sebagian` tetapi **tidak pernah menampilkannya**. App HP menampilkannya, dan kanvas 9c juga ("Data sebagian: urutan top 5 bisa berubah.").
Usul: tampilkan di B1 memakai kalimat yang sudah ada (`peringatanSebagian`).

**B. Simbol di watchlist Detail tidak muat (sebelum J4, JB16).** Kolom kode 34 px. "BMRI" 28,8 px dan satu simbol 7,2 px (diukur dengan fonta app). Kanvas memakai kolom kode 46 px, tetapi di kanvas tidak ada kolom tanda Orbit dan kolom × yang ada di app.
Usul: kolom kode 34 menjadi 42 px dan kolom grafik mini 38 menjadi 30 px. Kolom Orbit, Tutup, Ubah, dan B tidak bergeser; grafik mini memendek 8 px.

### Catatan, tidak menghambat

- **Simbol bentrok (JB10, JB19).** Di strip "Hari ini", "◆ n" (tetap) sudah ada di sebelah tempat "Jenuh bawah ◆ n" akan muncul. Di Detail, saham yang tidak berubah menulis "◆ 0,00%" di dekat tag "◆ Berbalik". Saran: strip selalu menyertakan kata ("◆ 2 berbalik"), seperti di kanvas.
- **TB1.** Lebar terkecil shell 1.080 px, jadi Big player vs ritel paling kecil sekitar 454 px, tidak sampai 392. Pada 1280 ke atas tetap 500. Watchlist tidak mengubah lebar area tab, karena tab ada di bawah baris chart.
- **B1 mengubah tes.** Tes "net per hari dibatasi 460" dan lebar 256 px pada 1280 tidak berlaku lagi dan akan diganti dengan ukuran TB1.
- **JB2.** SQL 025 juga menganggap tutup 0 atau kurang sebagai belum bisa dihitung; dokumen tidak menyebutnya. J1 mengikuti SQL.
- **SQL 025 (aturan k).** Berkasnya ada di folder paket, belum di `zyStock-machine-learning/sql/`. Folder lokal repo itu baru sampai 022 (024 tidak ada di sana). Salin ke sana saat disetujui.
- **Golden J2.** Keadaan Pantau dan Berbalik kemungkinan perlu data dari `contoh/*.json`, bukan bar contoh bawaan.

## PERLU DICEK

- Jam ingest harga selesai sebelum job 21.35 WIB (catatan di SQL 025 sendiri).
- SQL 025 belum pernah dijalankan di Supabase asli.
