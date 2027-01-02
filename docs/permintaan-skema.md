# Permintaan skema dan klarifikasi kontrak untuk thread ML

Dibuat di P5 (20 Nov 2026). Perubahan skema TIDAK dikerjakan di repo ini
(CLAUDE.md aturan k); daftar ini untuk dibawa ke thread ML. Aplikasi hanya
membaca, jadi tidak ada permintaan yang memblokir tahap sekarang. Tiap butir
menyebut apa yang tidak ada di kontrak data v0.1 dan efeknya di aplikasi.

## A. Nama kolom yang tidak tercatat di kontrak (butuh klarifikasi)
| # | Tabel | Yang dibutuhkan | Efek di aplikasi sekarang |
|---|---|---|---|
| A1 | `ml_cycle` | Nama kolom penanda saham ("satu baris per siklus per saham"). | `MlRepositoryLive.siklus(ticker)` belum bisa memfilter per saham; dilempar `UnimplementedError` bertanda PERLU DICEK (P10). |
| A2 | `ml_cycle` | Nama persis kolom hasil nyata `out5_*` dan `out10_*` ("sama seperti `outcome_*`"). | Tidak dimuat di `MlCycle`; panel hasil siklus tidak bisa dibuat. |
| A3 | `market_signal` | Nama persis kolom berita `news_*`, dan bentuk JSON `drivers`. | `news_*` tidak dimuat; `drivers` disimpan mentah. |
| A4 | `watchlist`, `analysis_result`, `market_news` | Tipe kolom `id` (uuid, bigint, atau lain). | Dibaca sebagai teks; aman, tetapi penulisan watchlist di P7 perlu tahu tipenya. |
| A5 | `market_news` | Tipe kolom `topics` (larik teks atau teks/jsonb). | Model menerima larik dan teks tunggal. |
| A6 | `ml_cycle` | Apakah kolom `drivers5` memang ada (disebut di panduan, tidak di kontrak). | Tidak dimuat. |
| A7 | `ml_model` | Bentuk isi `metrics.gate` (kunci apa saja, apa arti lolos atau gagal). Kolomnya ada pada `ml-ta5` dan `ml-rev10`; model IHSG kandidat hanya punya `metrics.folds`. | Panel ML (P10) TIDAK menampilkan tag GAGAL GATE. Kandidat yang punya `metrics.gate` hanya diberi "gate: PERLU DICEK", dan di mode debug JSON mentahnya ditampilkan supaya bentuknya bisa dilihat. |
| A8 | `ml_prediction` | Tanda `lower_pct`: positif (jarak ke bawah) atau negatif? Kontrak hanya menulis "jarak batas atas/bawah dari close_price (pecahan)". | Panel memakai nilai mutlak: batas atas selalu "+x%" dan batas bawah selalu "−x%". |
| A9 | `ml_prediction` | Definisi persis `outcome_win` (Q9): apakah `outcome_ret_net > 0` setelah biaya 0,4%? | Aplikasi membaca `outcome_win` apa adanya dan tidak menghitung ulang; keterangan "menang = hasil bersih setelah biaya 0,4% di atas 0" ditulis sebagai USULAN. |
| A10 | `broker_daily` dll. | Penanda broker asing per `broker_code` (kolom atau tabel), dan sumber "net semua"/"net asing" harian untuk seri 10 hari (Q5). `broker_daily` tidak punya kolom asing. | Panel Broker (P11) menandai asing hanya bila `BrokerRow.asing` terisi; tanpa itu mode Asing menulis "Penanda broker asing belum ada di data" dan semua nilai "-". |

## B. Kolom atau tabel yang belum ada (butuh keputusan skema)
| # | Pertanyaan | Kebutuhan | Efek di aplikasi sekarang |
|---|---|---|---|
| B1 | Q6, analisa swing | `analysis_result` tidak punya entry (zona bawah/atas), SL, TP1, TP2, keyakinan 1 sampai 5, bias, argumen, syarat batal, hasil (berjalan/TP1/TP2/cut loss/sideways). Perlu kolom baru atau tabel baru. Bentuk yang dipakai aplikasi (`SwingAnalisa`, P12): `ticker`, tanggal penutupan acuan, bias (`naik` atau `menunggu_konfirmasi`), `zona_bawah`, `zona_atas`, `sl`, `tp1`, `tp2`, keyakinan 1 sampai 5, argumen (daftar pasangan sumber `teknikal`/`ml`/`broker`/`konteks` dan teks), syarat batal, hasil (`berjalan`/`tp1`/`tp2`/`cut_loss`/`sideways`, null = belum tercatat). Juga perlu penanda yang membedakan analisa Claude dari catatan otomatis di `analysis_result` (`rule_version` Claude belum tercatat). Aplikasi hanya membaca, jadi yang menulis adalah sisi Claude Code/ML. | `SwingRepositoryLive` sengaja mengembalikan daftar kosong tanpa membaca tabel apa pun (tidak menafsirkan `kondisi`/`technical_note` menjadi level). Mode live menulis "Belum ada analisa"; tampilan penuh hanya terlihat di mode sample dengan data contoh. |
| B2 | Q7 | Tempat menyimpan hasil analisa swing; kalimat permintaan menyebut `analysis_result`. Selama B1 belum diputuskan, kalimat yang disalin bisa menyuruh Claude Code menyimpan ke tempat yang salah. | Satu konstanta `targetSimpanSwing` di `lib/core/swing/kalimat_permintaan.dart` (sekarang `analysis_result`). Ganti konstanta itu dan ujinya setelah B1 jelas. |
| B6 | Q6, P12 | Penyimpanan perubahan level (zona entry, SL, TP1, TP2) yang diedit pengguna di aplikasi, dan tanda DISESUAIKAN. Pilihan: tidak disimpan (sekarang), atau tabel baru milik pengguna dengan kunci `(ticker, tanggal analisa)` dan lima kolom level. Menulisnya dari aplikasi berarti menambah tabel kedua yang boleh ditulis; aturan "hanya watchlist" di CLAUDE.md dan uji kebijakan harus diubah lebih dulu, jadi ini keputusan Ikhsan. | Perubahan hanya di memori aplikasi (`levelDisesuaikanProvider`) dan hilang saat aplikasi ditutup. |
| B7 | Q6, P12 | Apakah tombol "Salin permintaan analisa" sebaiknya juga mencatat permintaan di database (supaya status "MENUNGGU" bertahan antarsesi dan terlihat di perangkat lain). Itu juga penulisan baru. | Tidak dicatat; status menunggu hanya di memori dan disetel ulang saat analisa dengan tanggal sama atau lebih baru terbaca. |
| B8 | Q6, P12 | Definisi hasil analisa (USULAN, dikerjakan di sisi yang mencatat hasil): selesai = kena TP1/TP2, kena SL, atau kedaluwarsa 10 hari bursa tanpa menyentuh level (sideways); bar yang menyentuh SL dan TP1 sekaligus dihitung kena SL; setelah TP1 tersentuh SL tidak lagi dihitung; pengisian zona entry tidak diperiksa. Ambang "n kecil" donat: di bawah 30 analisa selesai. | Hanya implementasi contoh yang menilai hasil dari bar contoh (`evaluasiHasil`); aplikasi tidak menghitung hasil nyata sendiri. Donat dan riwayat menulis "Definisi USULAN". |
| B3 | Q8, berita | `market_news` tidak punya kode saham per berita, cuplikan RSS, label sentimen (positif/negatif/netral/belum dinilai), ringkasan AI, nama model, versi prompt, waktu penilaian. Tabel juga 0 baris. | Field itu di `NewsItem` hanya terisi dari implementasi contoh (P13). Live membaca kolom yang ada; label = "? belum dinilai", kode "-". Aturan konversi `sentiment` numerik menjadi label juga diperlukan bila ingin dipakai. Selain itu: penanda aktif/dimatikan (kolom atau tabel konfigurasi) supaya `beritaDinyalakan` tidak perlu konstanta di kode. |
| B4 | Q5, broker | Sumber "net semua" dan "net asing" per hari (fungsi Python), definisi "asing", dan penanda broker asing. Tabel broker kosong sejak 18 Nov 2026. | Bentuk `BrokerRow`/`BrokerRingkasan` USULAN; tanpa pemetaan kolom (P11). |
| B5 | Q3 | SELESAI: kolom `watchlist.broker_collect` sudah ada (22 Nov 2026) dan sudah ikut di `WatchlistItem.kolomSelect`. | Tombol B aktif. |
| B9 | Broker flow (Detail, tab Broker) | Net harian per saham per broker dalam lot untuk semua broker yang bertransaksi, minimal 15 hari bursa, plus penanda cakupan hari (lengkap, kurang, tidak tertangkap). **Belum tentu butuh objek baru:** `broker_capture_batch` + `broker_summary_row` (range `Latest`, basis `net`) mungkin sudah cukup; isinya belum dicek. Nama `broker_net_daily` hanya USULAN. Terkait: definisi broker asing (Q5), satuan Rp. | Broker flow hanya berisi di mode sample; mode live menulis "Belum ada data broker". Membaca tabel batch dikerjakan sebagai tahap terpisah (PUTUSAN 25 Nov 2026). |

## C. Informasi operasional (bukan perubahan skema)
- Batas baris per permintaan API (`max_rows`) di setelan project: PERLU DICEK. Aplikasi memakai `ambilBerhalaman` yang tidak bergantung pada angkanya.
- Q12: apakah harga Yahoo di `price_history` sudah disesuaikan untuk split dan dividen.
- Q2 (Lampiran D, RLS baca-saja) adalah keputusan Ikhsan dan dijalankan manual di SQL Editor, bukan dari repo ini.

## D. Keputusan dan keadaan fitur tambahan (22 Nov 2026)
- K3 (OK Ikhsan): angka harian dan sinyal dihitung di server, satu sumber untuk Pemindai, Peta panas, Orbit, dan Sinyal. App hanya membaca. Belum dibuat: fungsi hitung (edge function baru di `zyStock-machine-learning`) dan tabel `sinyal_harian`.
- K5 (OK Ikhsan): universe = saham dengan riwayat 5 tahun. Batas B tetap 7. Daftar kode: 44 saham universe ML, 59 saham lama yang basi (2 Okt atau 30 Okt 2026), dan watchlist aktif. `hapus-harga-saham-lama-2026-11-21.sql` tidak dijalankan.
- Sektor (T0): `sektor_master` dan `emiten_sektor` dibuat kosong (`sql/003_sektor_fitur_tambahan.sql`). Isi menunggu sumber klasifikasi yang diverifikasi (K4 masih MENYUSUL).
- Ingest: 59 saham basi dan 4 simbol makro baru (`^IXIC`, `^N225`, `^STI`, `CL=F`) dikirim lewat `scripts/ingest-fitur-tambahan.ps1`. Rahasia `x-cron-secret` diisi lewat variabel lingkungan, tidak disimpan di repo.
- Broker (K1): `broker_capture_batch` (5 batch) dan `broker_summary_row` (193 baris) terisi, rentang Latest 20 Nov saja, basis net. Tabel ini tidak sama dengan `broker_summary_daily` dalam rencana Fase 2. `broker_daily` masih kosong. Perlu pemetaan nama dan keputusan rentang 7D, 1M, 3M (blok kategori big player dan ritel).
- Watchlist: `CBRE` aktif lagi sejak 20 Nov (`created_at` 2026-11-20). Perlu konfirmasi Ikhsan apakah dikeluarkan.
- Berita: `news_item` 184, `news_ticker` 194, `news_fetch_log` 28 (terakhir 21 Nov). `market_news` masih kosong.

## E. Permintaan angka harian dan sinyal (S5, K3), 22 Nov 2026
Dicek 22 Nov 2026 lewat SELECT baca-saja: `v_orbit_harian` dan `sinyal_harian` BELUM ADA di Supabase. Akibatnya Pemindai, Peta panas, Kondisi pasar, dan strip "Hari ini" tab IHSG tampil kosong di mode live (hanya mode sample yang berisi).
- Draf SQL aditif: `zyStock-machine-learning/sql/004_angka_harian_fitur_tambahan.sql` (tabel `sinyal_harian`, view `v_orbit_harian`, RLS baca-saja). **Belum diterapkan.** Menunggu persetujuan Ikhsan.
- Yang diminta dari thread ML: fungsi harian (service_role) yang mengisi `sinyal_harian` untuk universe 5 tahun, dengan MA20, MA50, Stoch RSI 14.14.3.3, MACD 12.26.9, rasio volume 20 hari, dan komponen sinyal. Nilai tak terhitung = NULL.
- Terima bila: nilai satu saham dan tanggal cocok dengan hitungan app (Stoch RSI cocok TradingView, MACD cocok Stockbit untuk BBCA) dalam toleransi pembulatan.
- Pertanyaan terbuka: apakah `perhatian_alasan` ikut dihitung di server. Saat ini app menghitungnya (`lib/core/broker/perhatian.dart`, ambang USULAN K11) karena bergantung pada kategori broker yang belum ada (rentang 7D, 1M, 3M kosong). Draf SQL sengaja tidak memuat kolom itu supaya tidak ada dua sumber.
- Simbol makro baru `^IXIC`, `^N225`, `^STI`, `CL=F` belum ada di `v_price_freshness` (dicek 22 Nov), jadi belum dipakai di Pasar global.
- Pemetaan app (sudah dikerjakan, 22 Nov): `news_item`, `news_ticker`, `news_fetch_log`, `broker_capture_batch`, `broker_summary_row`. Kosakata `news_item.sentiment_label` belum diketahui (semua null); app membiarkannya "belum dinilai". Rentang broker 7D, 1M, 3M belum ada.
- Keputusan Ikhsan 22 Nov 2026: Q5 net asing = net batch filter Foreign (`broker_capture_batch.investor = 'foreign'`); K9 lebar minimum jendela 1280; K12 kalender libur BEI dari halaman IDX (2026 sudah dicatat di `lib/core/berita/libur_bursa.dart`, tahun lain belum). Batch Foreign belum ada isinya, jadi net asing masih "-" di live.

## F. Serah-terima ke thread ML (23 Nov 2026)
Keputusan Ikhsan 23 Nov 2026: K10 dan K11 disetujui (S/R, Fibo, ambang Perhatian jadi PUTUSAN); K13 ditunda dulu (Fundamental tetap tersembunyi). App tidak menulis ke database, jadi butir di bawah dikerjakan thread ML.

**F1. `sinyal_harian` dan `v_orbit_harian` (S5, K3): DISETUJUI Ikhsan.**
- Berkas: `zyStock-machine-learning/sql/004_angka_harian_fitur_tambahan.sql` (header sudah diberi status disetujui). Belum diterapkan.
- Diminta: terapkan migrasi, lalu buat fungsi harian (service_role) yang mengisi `sinyal_harian` untuk universe 5 tahun. Isi kolom: MA20, MA50, Stoch RSI 14.14.3.3, MACD 12.26.9, rasio volume 20 hari, komponen sinyal. Nilai tak terhitung = NULL, bukan 0.
- Terima bila: BBCA pada beberapa tanggal cocok dengan hitungan app (Stoch RSI cocok TradingView, MACD cocok Stockbit) dalam toleransi pembulatan, dan view `v_orbit_harian` memuat 11 tanggal bursa terakhir per kode.
- Setelah terisi, app live langsung mengisi Pemindai, Peta panas, Kondisi pasar, dan strip Hari ini tanpa perubahan kode (nama tabel dan kolom harus tetap seperti draf; kabari app bila berubah).

**F2. Broker: rentang 7D, 1M, 3M dan batch Foreign.**
- Diminta: `broker_capture_batch` untuk saham watchlist broker (`broker_collect`) dengan `range_label` 7D, 1M, 3M, investor `all`; plus batch investor `foreign` (rentang Latest dan harian) untuk saham yang sama.
- Efek di app: kategori BIG/RITEL per rentang dan baris Perhatian dari broker (saat ini hanya Latest), top 5 per kelompok selain Latest, dan net asing harian (sekarang "-", definisi net asing = net batch Foreign, putusan Ikhsan 22 Nov).
- Terima bila: tiap batch punya `quality` ok atau `perlu_cek` seperti sekarang, dan `v_broker_coverage` memuat investor `foreign`.

**F3. Simbol makro `^IXIC`, `^N225`, `^STI`, `CL=F`.**
- Belum ada di `v_price_freshness`, jadi belum dipakai di panel Pasar global.
- Cara ingest (dijalankan Ikhsan atau thread ML, karena butuh `x-cron-secret` yang tidak ada di repo): `scripts/ingest-fitur-tambahan.ps1` di repo ML sudah memuat keempat simbol ini (range 10y). Isi `$env:ZYSTOCK_CRON_SECRET` di sesi PowerShell yang sama, jalankan skrip, lalu hapus variabelnya. Cek baris "Makro: ok=... gagal=..." di keluaran; simbol di bagian gagal berarti nama Yahoo-nya perlu dikoreksi.
- Setelah masuk: SELECT `v_price_freshness` untuk keempat simbol, lalu kabari app supaya ditambahkan ke `daftarPasarGlobal`.

**F4. Kosakata `news_item.sentiment_label`: SELESAI (23 Nov 2026).** Dari rencana Fase 2 (disampaikan Ikhsan): `positif`, `negatif`, `netral`; null = belum dinilai (garis putus, bukan netral). App sudah memetakannya (`NewsItem.labelDariTeks`); nilai di luar daftar tampil "belum dinilai".

## G. Sektor IDX-IC (K4), 23 Nov 2026
Keputusan Ikhsan: sektor memakai IDX-IC tanpa subsektor. Berkas sumber: `docs/sektor/emiten_sektor_idx_ic_2026-11-22.csv` (cabang `docs/sektor-idx-ic-2026-11-22`, PR draft #4), 102 emiten.
- **Sudah terisi di Supabase** (dicek app 23 Nov lewat SELECT baca-saja): `sektor_master` 11 baris (A Energi sampai K Transportasi & Logistik) dan `emiten_sektor` 102 baris, sama dengan 102 baris `watchlist` aktif; tidak ada baris sektor di luar watchlist. Draf `005_isi_sektor_fitur_tambahan.sql` buatan app jadi usang dan DIHAPUS (tidak pernah diterapkan). Catatan sebelumnya bahwa berkas hanya punya 10 sektor benar untuk berkas, tetapi tabel `sektor_master` punya 11.
- **Asal angka 51:** kode di `v_price_freshness` selain simbol berawalan ^ atau berisi = (156 baris; 3 di antaranya bukan saham: `DX-Y.NYB`, `EEM`, `EIDO`, jadi 153 saham) yang TIDAK ada di `emiten_sektor` (153 - 102 = 51). Itu bukan kekurangan watchlist: 51 kode ini ada di `price_history` (riwayat 5 tahun, universe ML dan saham lama K5) tetapi bukan watchlist aktif. Daftar: AALI, ADMR, ASSA, AUTO, AVIA, BBTN, BJBR, BJTM, BNGA, BSSR, BTPS, BUKA, CMRY, DMAS, DSNG, DSSA, ELSA, ESSA, GGRM, GIAA, HEAL, HMSP, HRUM, INDY, LPKR, LPPF, LSIP, MAIN, MAPA, MARK, MBMA, MIKA, MNCN, MPMX, MTEL, NISP, PGEO, PSAB, PTPP, ROTI, SCMA, SILO, SMDR, SMRA, SRTG, TAPG, TBIG, TINS, TKIM, ULTJ, WIIM.
- **Keputusan app (diserahkan Ikhsan ke Claude, 23 Nov):** kode yang belum punya baris sektor diisi dari berkas IDX-IC yang sama (11 berkas sektor); gugus "Lainnya" hanya untuk kode yang tidak muncul di berkas mana pun. Pengisian itu menambah baris `emiten_sektor` lewat SQL aditif di thread ML dan butuh daftar IDX-IC untuk 51 kode tadi, yang belum ada di repo; app tidak mengarang sektornya. Sampai terisi, Orbit menaruh kode tanpa sektor di "Lainnya".
- Berkas ini juga memuat nama perusahaan CUAN ("Petrindo Jaya Kreasi Tbk.") untuk pencocokan berita. Kolom `nama_perusahaan` terpotong 30 karakter di beberapa baris, jadi jangan dipakai sebagai nama lengkap.
- **SELESAI (23 Nov 2026, dicek ulang lewat SELECT baca-saja):** `emiten_sektor` 153 baris, 153 kode unik, semuanya saham di `v_price_freshness`; `sektor_master` 11 baris; tidak ada `sektor_id` yatim. Per sektor: A=25 B=23 C=7 D=19 E=20 F=6 G=16 H=11 I=5 J=18 K=3. Butir 51 kode di atas sudah tertutup; Orbit tidak perlu gugus "Lainnya" untuk saham di universe ini.

## H. Berita live: kebutuhan tampilan tab Berita (24 Nov 2026)
Berita dinyalakan di app (`beritaDinyalakan = true`), membaca `news_item` dan `news_ticker`. Dua hal di kanvas Berita belum bisa diisi dari data yang ada:
- **H1. Pembeda umpan (Google News RSS vs CNBC RSS).** `news_item.source` berisi nama media asal (Tribunnews.com, ANTARA News, dan seterusnya), bukan umpan yang mengambilnya. Filter "Sumber" (Google News, CNBC) dan dua baris di panel Kualitas memerlukan kolom umpan, mis. `feed` dengan nilai `google_news` atau `cnbc`. Sementara filter Sumber hanya mencocokkan teks `source`, jadi "Google News" hampir selalu kosong.
- **H2. Jumlah duplikat yang dibuang per pengambilan.** Baris "Duplikat dibuang" di panel Kualitas ditulis "-" karena tidak ada kolomnya (mungkin cukup di `news_fetch_log`).
Aditif saja, tanpa mengubah tabel lama. Belum ada berkas SQL; menunggu persetujuan Ikhsan.

## I. Realtime: pembaruan otomatis panel (24 Nov 2026)
Permintaan Ikhsan: panel diperbarui sendiri saat isi database berubah, tanpa tombol segarkan.
- App sudah berlangganan lewat Supabase Realtime (`lib/features/shell/pembaru_live.dart`, hanya membaca). Berita juga diperiksa tiap 60 detik sebagai cadangan.
- Syarat di database: publikasi `supabase_realtime` saat ini KOSONG (dicek lewat SELECT baca-saja pada `pg_publication_tables`). Tabel harus didaftarkan.
- Berkas: `zyStock-machine-learning/sql/011_realtime_publikasi.sql` (aditif, USULAN, menunggu persetujuan Ikhsan, belum diterapkan). Memuat 8 tabel: `news_item`, `news_ticker`, `news_fetch_log`, `price_history`, `ml_prediction`, `ml_model`, `swing_analisa`, `broker_capture_batch`.

## J. Status sentuhan dan arah analisa swing (3 Des 2026)
Kebutuhan skema (aturan k). App hanya MENAMPILKAN hasilnya: tidak menghitung status dari harga, tidak menulis, dan tidak memicu evaluasi. Rujukan: `docs/swing/` (prompt, rangkuman, dan kontrak). DITERAPKAN ke Supabase 3 Des 2026 dengan persetujuan Ikhsan (repo ML `zyStock-machine-learning`, `sql/012_swing_status_dan_arah.sql`; cron `swing-status-harian`). Kolom dan nilai final ada di `docs/kontrak-data.md` bagian 11 dan 12. Tidak ada SQL di repo ini.
- **J1. Tabel `swing_status`**, satu baris per `swing_id` (= `swing_analisa.id`): `swing_id`, `ticker`, `tanggal_acuan`, `status` (`menunggu_entry`, `entry_tersentuh`, `tp1_tersentuh`, `tp2_tersentuh`, `sl_tersentuh`, `terlewat`, `batal_sebelum_entry`, `ambigu`, `kedaluwarsa`), `entry_tanggal`, `tp1_tanggal`, `tp2_tanggal`, `sl_tanggal`, `batal_tanggal`, `gap_tanggal`, `gap_keterangan` (`buka_di_bawah_sl`, `buka_di_atas_tp1`), `mendekati_level`, `bar_terakhir`, `catatan`, `dievaluasi_pada`. Akses app: `select` saja, lewat RLS baris milik sendiri.
- **J2. Tiga kolom nullable di `swing_analisa`:** `arah` (`naik`, `sideways`, `turun`), `level_batal`, `menggantikan_id`. Empat analisa lama diisi di repo ML (langkah terpisah, atas persetujuan Ikhsan 3 Des 2026).
- **J3. Fungsi evaluasi dan jadwal.** Fungsi SQL yang menghitung status tiap analisa dari harga akhir hari dan menulisnya ke `swing_status`, dijadwalkan lewat pg_cron tiap malam. BUKAN edge function. Aturan yang sudah final (Ikhsan 3 Des 2026): TP tersentuh sebelum zona entry = `terlewat`; kedaluwarsa setelah 10 bar bursa; analisa baru berupa baris baru.
- **J4. Realtime.** `swing_status` TIDAK didaftarkan di publikasi Realtime: status berubah sekali sehari, jadi app membaca ulang tiap 30 detik di mode live (sama seperti `swing_analisa`).
- **Status di app:** Tahap A dan Tahap B selesai (3 Des 2026): mode live membaca kolom baru dan `swing_status` dengan kolom eksplisit, fallback bias dihapus di halaman Analisa swing dan panel ringkas swing, dan kalimat permintaan meminta `arah`, `level_batal`, `menggantikan_id`. Panel "Analisa swing dan ML" di tab IHSG juga memakai `arah` (disetujui Ikhsan 4 Des 2026).

## K. Broker di app HP (A7, 8 Des 2026)

Belum ada SQL yang dibuat. Keputusan Ikhsan 8 Des 2026: butir 2 ditutup, butir 3 diteruskan ke thread ML, dan chip 7D, 1M, 3M di HP dinyalakan (K18).

1. **`v_broker_kategori_rentang` (PERLU DICEK).** Dokumen kebutuhan 6 Des menyebut view ini hanya membaca batch `Latest`. Kode app tidak merujuknya dan `docs/kontrak-data.md` tidak mencatatnya. Mohon konfirmasi apakah view itu ada dan dipakai siapa. Catatan: Detail desktop membaca ringkasan 7D, 1M, 3M langsung dari `broker_capture_batch` dan `broker_summary_row` menurut `range_label`, jadi chip rentang di HP (K18) tidak bergantung pada view itu.
2. **Porsi transaksi big player (DITUTUP 8 Des 2026: tidak diperlukan).** Artboard 3 menulis "62% transaksi oleh big player". Angka itu tidak ada di data mana pun, jadi HP menampilkan net 5 broker teratas seperti desktop. Bila porsi diinginkan, server perlu menyediakannya per saham dan rentang, dengan definisi yang jelas (lot atau nilai, sisi beli dan jual, broker belum diklasifikasi dihitung atau tidak) dan `rule_version`.
3. **Nama emiten (dari A6; DIMINTA ke thread ML, disetujui Ikhsan 8 Des 2026).** Kepala tab Detail artboard 3 menampilkan nama perusahaan. Tidak ada kolom nama emiten di kontrak, jadi app menulis "-". Mohon sediakan nama lengkap per kode (SQL aditif) dan catat di kontrak. Kolom `nama_perusahaan` dari berkas IDX-IC terpotong 30 karakter di beberapa baris, jadi bukan sumber nama lengkap.
4. **Definisi `v_broker_kategori` (PERLU DICEK).** App memakai view ini untuk huruf BIG dan RITEL, tetapi `docs/kontrak-data.md` tidak mencatat kolom maupun cara hitungnya. Mohon dicatat di kontrak.

## L. `v_price_freshness` diganti tabel kecil (9 Des 2026)

Kebutuhan skema (aturan k). Latar: di HP muncul 504 pada `GET /rest/v1/v_price_freshness`; penyebab 504 BELUM TERBUKTI (`docs/2026-12-09/rangkuman-revisi-2026-12-09.md`, T3). View lama memindai seluruh `price_history` (209.304 baris, 168 ticker) dua kali per panggilan. Perbaikan ini mengurangi kerja per panggilan, tetapi tidak menjamin 504 hilang.
- Berkas: `zyStock-machine-learning/sql/015_freshness_tabel.sql` (aditif, USULAN, menunggu persetujuan Ikhsan, BELUM diterapkan). Memuat definisi lama (dari `pg_get_viewdef`, baca saja) dan langkah rollback.
- **L1. Tabel `freshness_harian`** (satu baris per ticker): `ticker`, `is_macro`, `last_date`, `ref_date`, `lag_days`, `n_bars` (bigint), `status`, `diperbarui_pada`. RLS aktif, `select` hanya untuk `authenticated`.
- **L2. Fungsi `refresh_freshness_harian()`** mengisi ulang tabel. TIDAK boleh dipanggil app (aturan b); hak execute dicabut dari `public`, `anon`, `authenticated`. Dijadwalkan lewat `pg_cron` pukul 13:25 UTC (USULAN, 5 menit setelah `ingest-50-saham-daily` pukul 13:20 UTC).
- **L3. Nama `v_price_freshness` tetap** (view biasa `security_invoker = true` di atas tabel), kolom dan tipe identik; app tidak berubah. Bukan materialized view karena tidak mengikuti RLS.
- **Perhatian:** ingest manual lewat skrip PowerShell tidak memicu refresh; jalankan `select public.refresh_freshness_harian();` sesudahnya. Ada jeda beberapa menit antara ingest dan refresh. Status tetap memakai selisih hari kalender seperti view lama.
- **Verifikasi (Ikhsan, thread ML):** simpan hasil `select ticker, is_macro, last_date, ref_date, lag_days, n_bars, status from v_price_freshness order by ticker;` SEBELUM penerapan, ulangi sesudah refresh; hasilnya harus identik.
- Ketidaksesuaian kecil: contoh draf di prompt memakai regex `'[\\^=.-]'`; definisi sebenarnya `'[\^=.-]'`. Berkas SQL memakai yang sebenarnya.

## M. Ubah harian per saham untuk Peta panas (UX2, 11 Des 2026)

Kebutuhan skema (aturan k), USULAN, TIDAK mendesak. Peta panas di HP membaca `ubah_pct` hari ke-0 dari `v_orbit_harian` lewat snapshot Orbit yang sudah dimuat Saring saham (K3: angka dihitung server, app hanya membaca), jadi tidak ada kueri baru ke `price_history`. Kalau view itu terlalu lambat atau terlalu lebar untuk HP, ganti dengan view khusus:
- **M1. `v_ubah_harian`** (view aditif): `ticker`, `trade_date`, `close_price`, `close_sebelumnya`, `ubah_pct` untuk dua bar terakhir tiap saham aktif; `security_invoker = true`. Saham tanpa dua bar: `ubah_pct` null (app menulis "-").
- Rencana awal (kueri terbatas ke `price_history`, 10 hari kalender, filter watchlist aktif) divalidasi dengan satu `EXPLAIN` baca-saja 11 Des 2026: Index Scan `price_history_pkey`, kira-kira 652 baris. Izin `EXPLAIN` itu sudah dipakai dan habis; rencana tidak dipakai karena Orbit sudah menyediakan angkanya.

## N. Izin `rule_version` v2 untuk analisa B (AB3, 16 Des 2026)

**SELESAI 16 Des 2026**: disetujui Ikhsan dan diterapkan (`zyStock-machine-learning/sql/018_izin_rule_version_v2_analisa_b.sql`, migrasi `izin_rule_version_v2_analisa_b`). Verifikasi baca-saja `pg_policies` cocok.

```sql
-- Izinkan rule_version v2 untuk analisa B. Tidak mengubah tabel, kolom, atau data.
drop policy swing_analisa_tambah_sendiri_versi_b on public.swing_analisa;
create policy swing_analisa_tambah_sendiri_versi_b
  on public.swing_analisa
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and rule_version in ('swing-claude-cli-v1', 'swing-claude-cli-v2')
  );
```

## O. Izin `rule_version` v3 untuk analisa B (v3, 17 Des 2026)

**SELESAI 17 Des 2026**: disetujui Ikhsan dan diterapkan (`zyStock-machine-learning/sql/019_izin_rule_version_v3_analisa_b.sql`, migrasi `izin_rule_version_v3_analisa_b`). Verifikasi baca-saja `pg_policies`: INSERT menerima v1, v2, v3 dengan `user_id = auth.uid()`; hanya ada kebijakan SELECT dan INSERT (tanpa UPDATE atau DELETE); jumlah baris `swing_analisa` tidak berubah (10). Prompt v3 memuat bagian gap harga yang belum tertutup, aturan "-" berarti tidak diketahui, dan persen jarak dari tutup. Kode v3 aktif (`ruleVersionAnalisaB` v3, saklar gap menyala).

```sql
-- Izinkan rule_version v3 untuk analisa B. Tidak mengubah tabel, kolom, atau data.
drop policy swing_analisa_tambah_sendiri_versi_b on public.swing_analisa;
create policy swing_analisa_tambah_sendiri_versi_b
  on public.swing_analisa
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and rule_version in (
      'swing-claude-cli-v1',
      'swing-claude-cli-v2',
      'swing-claude-cli-v3'
    )
  );
```

## P. Antrean permintaan ke laptop (17 Des 2026, DISETUJUI 18 Des 2026, BELUM DITERAPKAN)

**Disetujui Ikhsan 18 Des 2026 apa adanya (SQL dan pengecualian aturan b; pilihan analisa naik tinggi dilakukan di laptop). BELUM DITERAPKAN ke Supabase: Ikhsan yang menjalankan `020_permintaan_laptop.sql`, lalu diverifikasi baca-saja.**

Berkas: `zyStock-machine-learning/sql/020_permintaan_laptop.sql`. Permintaan Ikhsan 17 Des 2026: HP punya tombol analisa versi B (satu saham) dan analisa naik tinggi, karena versi A (server) sering galat di kunci API. Versi B butuh `claude.exe` di laptop, jadi HP hanya mengantrekan permintaan dan app desktop yang terbuka mengerjakannya.

- Satu tabel baru `permintaan_laptop` (terpisah dari `permintaan_analisa` versi A), tiga fungsi, satu job pg_cron `sapu-permintaan-laptop`, dan masuk publikasi Realtime. Tidak mengubah apa pun yang lama.
- Pengguna login: baca milik sendiri; tambah (kolom `jenis`, `ticker`); ubah `status`, `mulai`, `selesai`, `tahap`, `kemajuan`, `alasan`, `jumlah_lolos`, `jumlah_tersimpan` milik sendiri menurut peralihan yang diizinkan trigger. Tidak ada delete.
- **Pengecualian aturan b (baru, perlu izin Ikhsan):** HP menambah dan membatalkan baris (dari antre atau menunggu_pilihan); desktop mengubah status baris yang sama. HP dan desktop memakai login yang sama, jadi database tidak bisa membedakan keduanya.
- Angka (disetujui Ikhsan 18 Des 2026): 20 permintaan per hari WIB, antre kedaluwarsa 12 jam, berjalan terputus 15 menit, menunggu pilihan kedaluwarsa 12 jam. Batas 10 analisa tersimpan per hari tetap di app (G5).
- Pengaman di desktop (PUTUSAN Ikhsan 18 Des 2026): pekerja antrean hanya jalan bila saklar "Terima permintaan analisa dari HP" menyala (mati bawaannya, disimpan per komputer), dan bar status menandai saat Claude berjalan atas permintaan HP. Saklar dimatikan di tengah jalan: permintaan yang belum diambil dibiarkan antre, yang baru diambil ditutup `gagal` tanpa menjalankan Claude, yang sudah berjalan diselesaikan dulu.
- Hasil analisa tetap masuk lewat insert `swing_analisa` versi B yang sudah diizinkan (017 sampai 019). Pilihan 0 sampai 5 untuk analisa naik tinggi tetap dilakukan pengguna di laptop.

## Q. Batas harian versi A jadi 10 (17 Des 2026, USULAN, BELUM DITERAPKAN)

Berkas: `zyStock-machine-learning/sql/021_batas_harian_permintaan_analisa_10.sql`. Mengganti isi fungsi `batasi_permintaan_analisa` (016) dari batas 5 menjadi 10, sama dengan analisa B tersimpan di desktop. Setelah diterapkan, `batasHarianAnalisa` di app HP diubah jadi 10.

## R. Label keputusan sesudah TP2 atau SL (23 Des 2026, DISETUJUI dan DITERAPKAN)

Berkas: `zyStock-machine-learning/sql/024_swing_keputusan.sql`. Permintaan Ikhsan 23 Des 2026: sesudah TP2 atau SL tersentuh, tunggu satu closing berikutnya, baca harga dan volumenya, lalu tampilkan label beserta alasannya. Analisa yang selesai keluar dari "Perlu keputusan".

- Satu tabel baru `swing_keputusan` (baca milik sendiri), satu fungsi `evaluasi_swing_keputusan`, satu job pg_cron `swing-keputusan-harian` (21.32 WIB). Tidak mengubah `swing_status`, fungsinya, atau jadwalnya.
- App menggabungkan label ke status lewat `swing_id`. Tabel belum ada = tanpa label, bukan galat.
- Uji lokal: `zyStock-machine-learning/sql/uji/024_uji.sql` (23 kasus sintetis).

## S. Kondisi jenuh bawah harian (24 Des 2026, USULAN, BELUM DITERAPKAN)

Berkas: `docs/2026-12-24/jenuh-bawah-broker/sql/025_kondisi_jenuh_harian.sql` (draf; belum disalin ke `zyStock-machine-learning/sql/`, belum disetujui, jangan dijalankan).

- Kebutuhan: chip dan tabel "Jenuh bawah" di Pemindai, strip "Hari ini", dan simbol di watchlist Detail (JB16 sampai JB19). App tidak menghitung seluruh saham sendiri (K3).
- Satu tabel baru `kondisi_jenuh_harian` (RLS, `authenticated` hanya `select`), dua fungsi (`hitung_kondisi_jenuh`, `isi_kondisi_jenuh_harian`), satu job pg_cron `kondisi-jenuh-harian` (21.35 WIB hari kerja). Aditif; tidak mengubah tabel lama.
- App hanya membaca. Selama tabel belum ada, jumlahnya tampil "-" tanpa pesan galat.
- PERLU DICEK sebelum diterapkan: ingest harga hari itu selesai sebelum 21.35 WIB.

## T. Harga siang dan peringkat kekuatan (29 Des 2026, SUDAH DITERAPKAN)

SQL 029 (27 Des), 031, 032, dan 033 (29 Des) sudah diterapkan; app desktop hanya membaca (kontrak data bagian 16). Tidak ada permintaan skema baru dari paket BUY SELL. Realtime tidak dipakai: app memeriksa `harga_siang_putaran` tiap 60 detik pada 09.05 sampai 16.45 WIB hari kerja.

## U. Catatan maju dan titik siang (29 Des 2026, SUDAH DITERAPKAN)

SQL 030 (28 Des) dan 034 (29 Des) sudah diterapkan; app desktop hanya membaca `calon_harian`, `catatan_maju`, `catatan_maju_malam`, `v_catatan_maju_ringkas`, `v_catatan_maju_ketepatan`, dan `titik_siang`. Tidak ada permintaan skema baru.

## V. Aksi korporasi (USULAN, 2 Jan 2027; BELUM ada SQL)
Latar: Yahoo menyesuaikan right issue hanya pada sebagian bar sebelum hari ex, sehingga ada lompatan palsu (COCO dan SINI 29 Jun 2026), dan kejadiannya tidak muncul di `events` (lihat `docs/aksi-korporasi/logika-v1.md`). Kebutuhan ini untuk thread ML. Nama tabel dan kolom di bawah adalah USULAN dan belum ada di kontrak; thread ML memutuskan nama final.
| # | Tabel (USULAN) | Yang dibutuhkan | Efek di aplikasi sekarang |
|---|---|---|---|
| V1 | `aksi_korporasi` (baru) | Satu baris per kejadian: `id`, `ticker`, `jenis` (split, reverse_split, dividen_tunai, dividen_saham, bonus, right_issue, lainnya), `tanggal_cum`, `tanggal_ex`, `tanggal_pencatatan` (nullable), `rasio_n`, `rasio_m`, `harga_pelaksanaan` (nullable), `dividen_per_saham` (nullable), `sumber_url`, `sumber_tanggal`, `status_verifikasi` (terkonfirmasi, belum_terkonfirmasi), `catatan`, `dibuat_pada`. | Belum ada. Kalkulator dan faktor penyesuaian belum bisa membaca kejadian nyata. |
| V2 | `aksi_korporasi` | Hanya dibaca aplikasi (RLS baca-saja). Penulisan dilakukan sisi ML/Claude Code, sesuai aturan b dan k. Isi awal yang sudah diketahui untuk diverifikasi: COCO right issue (cum reguler 8 Jul 2026, 1:3, Rp120, KSEI-17977/JKU/0726); SINI right issue (2:3, Rp5.000, cum 8 Jul 2026 menurut pola data Yahoo, belum dicek ke KSEI); INET right issue (cum 2 Jan 2026, 3:4, Rp250). | Tidak ada. |
| V3 | Ingest (logika ML, bukan skema) | Riwayat saham yang punya kejadian baru ditulis ulang penuh (bukan 1 bulan). Bar volume 0 ditandai, tidak dibuang diam-diam. Faktor dihitung dari V1 dan dikenakan ke semua bar sebelum hari ex. Bar yang sudah disesuaikan Yahoo harus dikenali dulu agar tidak dikali dua kali. | Di luar skema; ditulis ke thread ML. |
Tidak ada perubahan tabel atau kolom yang diterapkan dari repo ini. Setiap SQL hanya setelah Ikhsan setuju per berkas.
