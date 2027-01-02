# Kontrak data: ML (Supabase) ke aplikasi terminal

Versi 0.1, 18 November 2026. Aplikasi terminal **hanya membaca** tabel di bawah dengan sesi pengguna login (role `authenticated`).
Penulisan dilakukan Edge Function dengan service role. Semua tabel memakai RLS.

Aturan umum:
- Tanggal = tanggal hari bursa WIB (`date`), data **akhir hari** (Yahoo Finance). Tidak ada data intraday.
- Probabilitas disimpan sebagai pecahan 0-1 (`numeric`), bukan persen.
- Yang boleh ditampilkan sebagai "sinyal" harus selalu disertai `base_rate` dan label "bukan saran investasi".
- Cek `v_price_freshness` sebelum menampilkan harga. Tampilkan lencana "basi" kalau `status = 'basi'`.

## 1. `price_history` (harga harian)

Akses: semua pengguna login boleh `SELECT` (policy `true`). Kunci: `(ticker, trade_date)`.

| Kolom | Tipe | Catatan |
|---|---|---|
| `ticker` | text | Kode IDX tanpa `.JK` (mis. `BBCA`). Simbol makro memakai kode Yahoo (`^JKSE`, `^GSPC`, `BZ=F`, `IDR=X`, `DX-Y.NYB`, `^TNX`, `GC=F`, `^HSI`, `^VIX`, `EIDO`, `EEM`). |
| `trade_date` | date | |
| `open_price`, `high_price`, `low_price`, `close_price` | numeric | Rupiah (IDX) atau satuan simbol. |
| `volume` | bigint | **Lembar**, bukan lot (1 lot = 100 lembar). |
| `source` | text | Selalu `yahoo`. |
| `fetched_at` | timestamptz | |

Batasan: harga belum tentu disesuaikan aksi korporasi (split/dividen) secara konsisten; belum diverifikasi.
Hanya 44 saham universe, saham watchlist aktif, dan 11 simbol makro yang diperbarui harian. Saham lain di tabel ini data lama.

### `v_price_freshness` (view, baca-saja)

`ticker, is_macro, last_date, ref_date, lag_days, n_bars, status` dengan `status` salah satu `segar | terlambat | basi`.
`ref_date` = hari bursa terbaru di antara saham IDX. Simbol makro AS wajar `terlambat` 1 hari.

## 2. `watchlist`

Policy: pemilik saja (`user_id = auth.uid()`). Kolom: `id, user_id, ticker, is_active, note, created_at, broker_collect, pilihan`.

- `broker_collect` (boolean, sejak 22 Nov 2026): data broker saham ini dikumpulkan; paling banyak 10 per pengguna.
- `pilihan` (boolean, bawaan `false`): saham pilihan pengguna (Watchlist). Tidak memengaruhi cron mana pun.
  SQL: `zyStock-machine-learning/sql/028_watchlist_pilihan.sql`, diterapkan Ikhsan 27 Des 2026 (menurut catatan paket; tidak diperiksa ulang dari app). SQL yang sama menambah pemicu `watchlist_batas_broker` (kode `23514`).
- Tiga daftar di app: Semua saham = `is_active`; Watchlist = `is_active` dan `pilihan`; Broker = `is_active` dan `broker_collect`.
Saham aktif di sini otomatis di-ingest harian dan diberi prediksi **kalau riwayat harganya cukup** (lihat batasan di bawah).
Jumlah per 27 Des 2026: Semua saham 154, Watchlist 39, Broker 7.

Batasan penting: saham baru hanya di-ingest 1 bulan per hari. Sebelum prediksi muncul, riwayat harus diisi (kira-kira 2 tahun lebih
aman) lewat mode `ingest` pada `market-ml` (`range: "5y"`). Aplikasi harus menangani keadaan "belum ada prediksi" untuk saham baru.

Update 22 Des 2026: saham baru kini diisi riwayatnya otomatis (bagian 13), jadi app tidak lagi menolak kode yang belum punya bar.

## 3. `ml_prediction` (prediksi harian model produksi)

Policy: pemilik saja. Kunci unik: `(user_id, ticker, trade_date, model_version)`. Diisi cron 13:00 UTC (20:00 WIB) hari kerja.

| Kolom | Arti |
|---|---|
| `prob_up` | Peluang harga menyentuh batas **atas** lebih dulu daripada batas bawah dalam `horizon_days` hari bursa. **Bukan** peluang harga naik. |
| `base_rate` | Peluang rata-rata di data latih (sekitar 0,27). Bandingkan `prob_up` dengan ini, jangan dengan 0,5. |
| `signal` | `peluang` (prob >= base + 0,05), `risiko` (prob <= base - 0,05), `netral`. |
| `upper_pct`, `lower_pct` | Jarak batas atas/bawah dari `close_price` (pecahan). Lebar = 1 sigma harian 20 hari x akar(10). |
| `horizon_days` | 10 |
| `drivers` | JSON: 4 fitur dengan kontribusi terbesar `{feature, value, contribution}` (log-odds). |
| `outcome_*` | Diisi setelah hari ke-10: `outcome_date`, `outcome_entry` (buka hari berikutnya), `outcome_exit` (penutupan hari ke-10), `outcome_ret_net` (sudah dikurangi biaya 0,4%), `outcome_win`, `outcome_hit_upper`. `NULL` selama belum selesai. `outcome_hit_upper` = batas atas tersentuh LEBIH DULU daripada batas bawah (sepadan dengan arti `prob_up`); `outcome_win` dihitung dari hasil bersih setelah biaya, jadi bukan padanannya. Definisi dari Ikhsan, 6 Des 2026 (lisan; panel Kalibrasi skor ML memakainya). |

Kualitas model (jujur untuk ditampilkan): backtest AUC rata-rata 0,538; hasil bersih per transaksi di backtest negatif (-0,87% semua sinyal,
-0,21% untuk 10% teratas). Hasil nyata: 15 prediksi selesai, menang 53,3%, rata-rata bersih -4,05% (terlalu sedikit untuk disimpulkan).
Model yang sama menghasilkan baris untuk saham di luar data latihnya, dengan catatan di `analysis_result.technical_note`.

## 4. `ml_cycle` (siklus 5 hari + 10 hari + revisi hari ke-5)

Policy: pemilik saja. Satu baris per siklus per saham; prediksi tidak pernah ditimpa. Kolom utama:

| Kolom | Arti |
|---|---|
| `cycle_start`, `close0` | Hari sinyal dan harga penutupnya. |
| `model10`, `prob10`, `base10`, `signal10`, `upper10`, `lower10` | Prediksi 10 hari dikunci di hari ke-0. |
| `model5`, `prob5`, `base5`, `signal5`, `upper5`, `lower5` | Prediksi 5 hari (boleh `NULL` bila model 5 hari tidak aktif). |
| `out5_*`, `out10_*` | Hasil nyata, sama seperti `outcome_*` di atas. `NULL` selama berjalan. |
| `rev_date`, `rev_state`, `rev_prob`, `rev_z5`, `rev_max_up`, `rev_min_dn`, `rev_model`, `rev_base` | Revisi di hari ke-5. `rev_state` = `diperbarui` (dihitung model), `atas_tersentuh` (prob 1), `bawah_tersentuh` (prob 0). |

Peringatan: `rev_prob` saat `diperbarui` pada dasarnya fungsi jarak harga ke batas (lihat `fase0-temuan.md` bagian 5). Jangan tampilkan sebagai
"akurasi model". Siklus baru **tidak dimulai** sampai retrain mingguan diperbaiki. Saat ini hanya 5 siklus (5 Nov), hasil 10 hari baru terisi sekitar 19-20 Nov.

## 5. `ml_model` (metadata model)

Policy: semua pengguna login boleh `SELECT`. Kolom: `version, trained_at, horizon_days, barrier_k, features, params, metrics, universe, is_active`.
Aplikasi cukup membaca `version`, `trained_at`, `is_active`, `metrics` (untuk menampilkan rekam jejak). **Jangan** baca `params.model`
(koefisien) di klien; tidak perlu dan ukurannya besar.
Model aktif sekarang: `ml-logit-ta-tb10-2026-11-01` (produksi), `ml-ta5-2026-11-06`, `ml-rev10-2026-11-06`.

## 6. `market_signal` (IHSG)

Policy: semua pengguna login boleh `SELECT`. **Saat ini 0 baris** dan akan tetap kosong sampai ada model `ml-ihsg-%` yang lolos gate.
Aplikasi harus menganggap tabel ini boleh kosong. Kolom berita (`news_*`) akan 0/`NULL` karena pengambilan berita dimatikan (market-ml v7).

## 7. `analysis_result` (analisa swing Claude dan catatan otomatis)

Policy: pemilik saja. Kolom: `id, user_id, ticker, trade_date, range_label, kondisi, technical_note, broker_note, rule_version, created_at`.
Dipakai juga oleh cron harian untuk menulis catatan teknikal otomatis (`rule_version` = versi model, `range_label` = `Latest`).
Analisa swing Claude (dijalankan manual) memakai `rule_version` lain; **jangan hapus**. `broker_note` bisa berisi data broker lama yang tidak
lagi punya tabel pendukung (data broker dikosongkan 18 Nov).

## 8. `news_item` dan `news_ticker` (berita, pipeline baru)

Sumber salinan: `sql/009_fase2_skema_broker_berita.sql` di repo `zyStock-machine-learning` (bagian 4 dan 5, dibaca 24 Nov 2026). Perubahan dokumen
saja; tidak ada kolom yang ditambahkan dari sisi app. Menggantikan `market_news` (kosong, tidak dibaca lagi). Diisi Edge Function `news-ingest`
dari lima RSS penerbit langsung: CNBC Indonesia, Bloomberg Technoz, IDX Channel, IDN Financials, Investor.id (cabang `fase2/berita-rss` di repo ML).

`news_item`: `id` (bigint identity, PK), `url` (text, unik, wajib), `title` (text, wajib), `source` (text, boleh null), `published_at` (timestamptz, wajib),
`snippet` (text, null), `fetched_at` (timestamptz, default `now()`), `sentiment_label` (text, null; hanya `positif`, `negatif`, `netral`),
`sentiment_score` (numeric, null; -1 sampai 1), `summary_ai` (text, null), `model` (text, null), `prompt_version` (text, null), `scored_at` (timestamptz, null).
Constraint: bila `sentiment_label` terisi maka `model`, `prompt_version`, dan `scored_at` juga terisi. Indeks pada `published_at` menurun.
`sentiment_label` null berarti belum dinilai (bukan netral).

`news_ticker`: `news_id` (bigint, FK ke `news_item.id`, `on delete cascade`), `ticker` (text; empat huruf besar atau `IHSG`), `match_method`
(`kode_di_judul`, `nama_di_judul`, `kueri`, `pasar_umum`), `confidence` (numeric, null; 0 sampai 1). PK (`news_id`, `ticker`), jadi satu berita bisa
punya lebih dari satu ticker. Berita pasar umum bertag `ticker = 'IHSG'` (bukan kode saham).

`news_fetch_log`: `id`, `run_date` (date), `source` (text), `ticker` (text, null), `ok` (boolean), `n_items` (integer, null), `error` (text, null), `fetched_at`.
Satu baris per sumber per run; `ticker` null setelah pindah ke RSS penerbit langsung.

RLS: `news_item`, `news_ticker`, `news_fetch_log` (dan `emiten_alias`) hanya `SELECT` untuk role `authenticated`; `anon` tidak punya akses.
Masa simpan: cron `news-hapus-lama` menghapus `news_item` yang lebih lama dari 5 hari bursa (`news_ticker` ikut terhapus); `news_fetch_log` 30 hari.
Nilai nyata (SELECT baca-saja, 24 Nov 2026, setelah news-ingest v10 berjalan dan berita lama dihapus): `source` = `CNBC Indonesia`, `Bloomberg Technoz`,
`IDN Financials` (IDX Channel dan Investor.id belum muncul karena belum ada judul yang cocok); `news_ticker.ticker` = `IHSG` (`pasar_umum`), `BRIS`, `BBCA` (`kode_di_judul`).
Sebelum 24 Nov 2026 kolom `source` berisi 100+ nama media dari Google News; seluruhnya sudah dihapus.

## 9. Tabel lain yang boleh dibaca app tetapi bukan milik ML

`daily_snapshot`, `teknikal_terminal_daily` (masih dipakai, jangan dihapus), `broker_group`, `broker_master`, `ml_vol`
(prakiraan volatilitas: `ticker, as_of, model_version, forecast_move`; belum diaudit). Kosong sekarang: `broker_daily`, `broker_range_snapshot`,
`foreign_panel_daily`, `broker_flow_check`, `market_news` (cadangan di schema `backup_20261118`).

### `run_log` (catatan run; dipakai untuk tanda "update gagal", 2 Jan 2027)
Dibaca koordinator baca-saja 2 Jan 2027 (katalog DB dan kode market-ml v20 yang ter-deploy). Migrasinya tidak ada di repo.
Kolom: `id uuid`, `user_id uuid`, `started_at timestamptz`, `finished_at timestamptz` (null), `tickers text[]`, `status text` (default `berjalan`), `rereads int` (default 0), `note text` (null).
RLS aktif; policy `run_log_baca_sendiri` untuk `authenticated` (`user_id = auth.uid()`); grant SELECT ada.
- Run harian `market-ml` menulis SATU baris di akhir run, dengan `status` `selesai` atau `sebagian` dan `note` diawali `market-ml daily`.
- Run yang mati di tengah tidak menulis baris. Jadi tidak adanya baris untuk hari bursa acuan berarti gagal.
- Baris lain (run broker manual, ada yang `gagal`) disaring lewat note.
- Kode: `lib/core/status/run_harian.dart`, `lib/data/repositories/run_harian_repository.dart`. Belum dipasang ke bar status.
- Run yang mati di tengah tidak meninggalkan baris apa pun, termasuk `berjalan` (dicek koordinator di kode market-ml v20 yang ter-deploy, 2 Jan 2027).

## 10. `fundamental_*` (empat tabel, tab Fundamental)

**USULAN. Sumber: migrasi 24-25 Nov 2026 sebagaimana dicatat di Lampiran A `docs/2026-11-25/prompt-claude-cli-detail-saham-2026-11-25-v2.md`. Belum dicek ke database dari sisi app.**
Berkas migrasinya tidak ditemukan di salinan lokal repo `zyStock-machine-learning` (25 Nov 2026).

RLS: satu policy `select` untuk role `authenticated`; tanpa hak tulis untuk `authenticated` dan `anon`. Penulisan oleh Edge Function
`fundamental-ingest` (service role, Stockbit) dan `fundamental-yahoo-ingest` (service role, cron Senin-Jumat 20.25 WIB).
Cakupan: saham `watchlist` aktif dengan `broker_collect = true` dari Stockbit; saham aktif lain dari Yahoo (PUTUSAN 22 Des 2026,
hanya `fundamental_snapshot` dan `fundamental_kuartal`; kode dan catatannya `docs/2026-12-22/fundamental-yahoo.md`).

Makna nilai: `null` = tidak ada data (ditulis "-"), bukan 0. Persentase berupa pecahan 0-1. Rupiah penuh. `numeric` dan `bigint`
bisa datang dari API sebagai angka atau teks.

`fundamental_snapshot`, kunci `(ticker, periode_kode)`: `ticker` (text, wajib), `periode_kode` (text, wajib, mis. `2026-Q3`), `periode_label` (text),
`eps_ttm` (numeric), `nilai_buku_per_saham` (numeric), `dividen_ttm` (numeric), `saham_beredar` (numeric, lembar), `roe_ttm` (numeric),
`free_float` (numeric), `der` (numeric), `dividen_ex_date` (date), `kualitas` (text: `lengkap` atau `sebagian`),
`source` (text: `stockbit-keystats`, `yahoo-timeseries`, atau `yahoo-timeseries-kurs`), `captured_at` (timestamptz).
Baris dengan `source` null disaring di kueri (PUTUSAN 25 Nov 2026). App memakai baris Stockbit periode terbaru; kalau tidak
ada, baris Yahoo periode terbaru. Sumber berawalan `yahoo` ditandai "perkiraan". Yahoo tidak mengisi `periode_label` dan
`free_float`; `yahoo-timeseries-kurs` (laporan USD) mengosongkan `eps_ttm` dan tidak punya baris kuartal.
**Tidak dibaca app** (tidak diisi Stockbit maupun Yahoo): `per_ttm`, `pbv`, `market_cap`, `dividen_yield`, `harga_source`, `harga_captured_at`.

`fundamental_kuartal`, kunci `(ticker, periode_kode)`: `ticker`, `periode_kode` (text, wajib), `laba_bersih` (numeric), `pendapatan` (numeric),
`kualitas` (text, wajib), `source` (text, wajib), `captured_at` (timestamptz, wajib). Angka dari terminal sudah dibulatkan.

`fundamental_kepemilikan`, kunci `(ticker, periode_bulan)`: `ticker` (wajib), `periode_bulan` (date, wajib, tanggal 1 bulan data), `persen_publik` (numeric),
`jumlah_pemegang` (bigint), `jumlah_pemegang_perubahan` (bigint, jumlah orang), `tanggal_update` (date), `kualitas` (wajib),
`source` (wajib: `stockbit-profile`), `captured_at` (wajib).

`fundamental_pemegang`, kunci `(ticker, periode_bulan, nama_pemegang)`: `ticker`, `periode_bulan`, `nama_pemegang` (text, wajib), `persen` (numeric),
`jumlah_saham` (bigint, lembar), `perubahan_mom` (numeric; **satuan belum dipastikan**), `kualitas` (wajib), `source` (wajib), `captured_at` (wajib).

PER, PBV, yield dividen, dan kapitalisasi dihitung app dari `price_history.close_price` terbaru dan empat angka per saham di snapshot.

## 11. `swing_analisa` (analisa swing Claude)

Sumber: skema hidup, dicek baca-saja 3 Des 2026 setelah migrasi `sql/012_swing_status_dan_arah.sql` (repo ML). Ditulis dari sisi Claude/ML (service role); app hanya `select`. Aturan penulisan: `format-baris-swing_analisa.md` di repo ML.

Kolom: `id` (uuid, PK), `user_id` (uuid, wajib, default `auth.uid()`), `ticker` (text, wajib), `tanggal` (date, wajib, penutupan acuan), `rule_version` (text, wajib; analisa Claude diawali `swing-claude`), `bias` (text; `naik`, `menunggu_konfirmasi`), `zona_bawah`, `zona_atas`, `sl`, `tp1`, `tp2` (numeric), `keyakinan` (smallint 1 sampai 5), `argumen` (jsonb, wajib, default `[]`), `syarat_batal` (text), `hasil` (text; `berjalan`, `tp1`, `tp2`, `cut_loss`, `sideways`), `created_at` (timestamptz), `arah` (text; `naik`, `sideways`, `turun`), `level_batal` (numeric > 0), `menggantikan_id` (uuid, FK ke `swing_analisa.id`, `on delete set null`). Unik: `(user_id, ticker, tanggal, rule_version)`.

App membaca: `id, ticker, tanggal, bias, arah, zona_bawah, zona_atas, sl, tp1, tp2, keyakinan, argumen, syarat_batal, level_batal, menggantikan_id, hasil`. `arah` null ditulis "-"; `bias` tidak dipakai untuk tampilan halaman Analisa swing dan panel ringkas swing.

RLS: satu policy `select` baris milik sendiri. Hak tulis tingkat tabel `anon` dan `authenticated` (temuan 3 Des 2026) sudah dicabut: `TRUNCATE` 4 Des (sql/013), sisanya 8 Des 2026 (sql/014, berlaku untuk semua tabel `public` kecuali `insert` dan `update` `watchlist`).

## 12. `swing_status` (status sentuhan)

Sumber: sama dengan bagian 11. Satu baris per analisa. Diisi fungsi `evaluasi_swing_status` yang dijadwalkan pg_cron `swing-status-harian` (14:30 UTC, Senin sampai Jumat); app tidak memanggilnya.

Kolom: `swing_id` (uuid, PK, FK ke `swing_analisa.id`), `user_id` (uuid), `ticker` (text), `tanggal_acuan` (date), `status` (text, wajib; `menunggu_entry`, `entry_tersentuh`, `tp1_tersentuh`, `tp2_tersentuh`, `sl_tersentuh`, `terlewat`, `batal_sebelum_entry`, `ambigu`, `kedaluwarsa`), `entry_tanggal`, `tp1_tanggal`, `tp2_tanggal`, `sl_tanggal`, `batal_tanggal` (date), `mendekati_level` (boolean, wajib), `gap_tanggal` (date), `gap_keterangan` (text; `buka_di_bawah_sl`, `buka_di_atas_tp1`), `bar_terakhir` (date), `catatan` (text), `dievaluasi_pada` (timestamptz, wajib).

App membaca semua kolom kecuali `user_id`. RLS: `authenticated` hanya `select` baris milik sendiri; `anon` tanpa akses.

Batasan: dihitung dari bar harian, jadi urutan harga dalam satu hari tidak diketahui (`ambigu`). Status dihitung dari level tersimpan, bukan level yang disesuaikan di app. Analisa tanpa baris tampil "Belum dievaluasi".

## 13. `backfill_saham` (antrean backfill otomatis, baca-saja)

Sumber: `zyStock-machine-learning/sql/022_backfill_saham_baru.sql` (diterapkan Ikhsan 22 Des 2026). Job pg_cron `sapu-backfill-saham` (tiap 2 menit) mengambil riwayat 5 tahun untuk saham watchlist aktif yang barnya kurang dari 60 atau bar terakhirnya lebih tua dari 30 hari. Tiap saham dicoba paling banyak 3 kali, berjarak minimal 30 menit. Menonaktifkan lalu menambah lagi mengulang hitungan.

Kolom: `ticker` (text, PK, 4 huruf besar), `percobaan` (integer, 0 sampai 3), `terakhir` (timestamptz, waktu percobaan terakhir).

App membaca semua kolom. RLS: `authenticated` hanya `select`; tidak ada hak tulis, jadi app tidak menulis tabel ini (aturan b tidak berubah). Baris dibuang oleh fungsi sapu bila saham tidak aktif lagi atau riwayatnya sudah cukup, jadi saham tanpa baris berarti "belum pernah dicoba" atau "sudah selesai" (bedakan dengan jumlah bar).

Tampilan (dari `percobaan` dan jumlah bar): `percobaan` < 3 atau belum ada baris dengan bar < 60 = menunggu data; `percobaan` = 3 dan bar = 0 = tidak ada data di Yahoo; `percobaan` = 3 dan bar 1 sampai 59 = riwayat pendek.

## 14. `swing_keputusan` (label "Keputusan" sesudah TP2 atau SL)

Diterapkan 23 Des 2026 dengan izin Ikhsan. Berkas: `zyStock-machine-learning/sql/024_swing_keputusan.sql`. Bila tabelnya tidak ada, app berjalan tanpa label.

- Kolom: `swing_id` (PK, ke `swing_analisa.id`), `user_id`, `ticker`, `keputusan`, `level` (`tp2` atau `sl`), `tanggal`, `closing`, `persen`, `rasio_volume`, `selesai_tanggal`, `dievaluasi_pada`.
- Satu baris per analisa yang `swing_status.status`-nya `tp2_tersentuh` atau `sl_tersentuh`. Diisi fungsi `evaluasi_swing_keputusan` tiap hari kerja 21.32 WIB. App hanya membaca.
- `keputusan`: `menunggu_konfirmasi`, `target_tercapai`, `berisiko_turun`, `koreksi`, `belum_jelas`, `turun_di_bawah_tp1`, `pulih_sementara`, `rencana_gagal`. Aturan lengkapnya di komentar berkas SQL.
- `selesai_tanggal` null = analisa masih lanjut; terisi = analisa keluar dari "Perlu keputusan".
- `persen` dibanding closing hari level tersentuh. `rasio_volume` dibanding rata-rata 20 bar sebelum hari itu; null = tidak bisa dihitung, tampil "-".
- `swing_status.status` tidak berubah, jadi angka jurnal tetap memakai level yang tersentuh lebih dulu.

## 15. `kondisi_jenuh_harian` (kondisi jenuh bawah, baca-saja) - USULAN, BELUM DITERAPKAN

Sumber: `025_kondisi_jenuh_harian.sql` (draf di `docs/2026-12-24/jenuh-bawah-broker/sql/`). Tabelnya belum ada di Supabase. Bukan sinyal beli.

Satu baris per saham watchlist aktif, ditimpa tiap hari kerja. Kolom yang dibaca app:

| Kolom | Tipe | Catatan |
|---|---|---|
| `kode` | text, PK | 4 huruf besar. |
| `tanggal` | date | Tanggal bar terakhir yang dihitung. |
| `terhitung` | boolean | `false` = riwayat kurang dari 286 bar atau ada lonjakan harga tidak wajar. |
| `kondisi` | text | `pantau`, `berbalik`, `batal`, atau null (tidak ada kondisi). |
| `mulai` | date | Tanggal Pantau terakhir, Berbalik, atau Batal. |
| `umur_bar` | smallint | Bar sejak `mulai`; 0 = bar terakhir. |
| `support` | numeric | Support terkunci. |
| `s_momentum`, `s_harga`, `s_volume` | boolean | Tiga syarat berbalik; dibekukan pada hari berbalik. |
| `nilai_rata20` | numeric | Rata-rata tutup x volume (rupiah) 20 bar. |

Kolom `jumlah_bar` dan `dihitung_pada` tidak dibaca. RLS: `authenticated` hanya `select`.

Aturan pakai (JB17): baris dipakai hanya bila `terhitung` dan `tanggal` sama dengan tanggal saham itu di `v_orbit_harian`; selain itu "belum dihitung" ("-"), bukan "tidak ada kondisi". Tabel belum ada = daftar kosong. Galat baca tidak menggagalkan Pemindai.

## 16. Harga siang dan peringkat kekuatan (baca-saja, desktop)

SQL 029, 031, 032 (dan 033) SUDAH DITERAPKAN. Nama kolom dari `docs/2026-12-29/buy-sell/sql/`.

| Tabel | Kolom yang dibaca |
|---|---|
| `harga_siang` | `kode, tanggal, waktu_harga, buka, tinggi, rendah, harga, volume, tutup_kemarin, persen, janggal, diambil` |
| `harga_siang_potret` | `kode, waktu_harga, tinggi, rendah, harga, volume` |
| `harga_siang_putaran` | `id, dikirim, diolah, diminta, berhasil, hari_ini, gagal, belum, lingkup` |
| `kekuatan_harian` | `tanggal, peringkat` (disaring `kode`) |

Harga siang adalah harga Yahoo yang terlambat, bukan harga resmi penutupan. Volume dalam LEMBAR. Tabel yang belum ada = harga siang dimatikan; galat baca mempertahankan data terakhir.

## Hal yang belum diputuskan

- Apakah app membaca langsung tabel (disarankan, RLS sudah ada) atau lewat view per layar. View `v_price_freshness` adalah contoh pertama.
- Nasib 59 saham lama di `price_history` dan cara backfill saham baru.
- Apakah `ml-rev10` ditampilkan sama sekali.

## 17. Tab BUY SELL: calon dan Catatan maju (SQL 030 dan 034, diterapkan)

Baca-saja. Diisi server pukul 21.42 WIB (030) dan 21.46 WIB (034) hari kerja. Kolom lengkap: `docs/2026-12-29/catatan-maju/sql/`; yang dibaca app ada di `lib/data/models/catatan_maju.dart`.

| Tabel atau view | Isi |
|---|---|
| `calon_harian` | titik berumur 1 sampai 9 hari bursa, semua saham aktif |
| `titik_siang` | titik yang bisa menjadi BUY atau SELL baru besok; dipakai hanya bila `tanggal` = `ref_date` |
| `catatan_maju` | catatan sinyal yang diikuti 15 hari bursa |
| `catatan_maju_malam` | ringkasan tiap malam (status panel) |
| `v_catatan_maju_ringkas`, `v_catatan_maju_ketepatan` | ringkasan; persen null sebelum 30 catatan |
