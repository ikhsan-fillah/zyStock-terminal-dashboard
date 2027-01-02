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
| B5 | Q3 | Tambah kolom `watchlist.broker_collect boolean not null default false` untuk penanda "B" (ikut koleksi broker, maks. 7). Disetujui Ikhsan 20 Nov 2026 sebagai arah; pembuatannya lewat thread ML. Aplikasi baru boleh menulis kolom ini setelah ada, dan kolom itu harus ikut ditambahkan ke `WatchlistItem.kolomSelect`. | Tombol B nonaktif dengan tooltip; "Broker -/7"; tidak ada yang disimpan ke tabel mana pun. |

## C. Informasi operasional (bukan perubahan skema)
- Batas baris per permintaan API (`max_rows`) di setelan project: PERLU DICEK. Aplikasi memakai `ambilBerhalaman` yang tidak bergantung pada angkanya.
- Q12: apakah harga Yahoo di `price_history` sudah disesuaikan untuk split dan dividen.
- Q2 (Lampiran D, RLS baca-saja) adalah keputusan Ikhsan dan dijalankan manual di SQL Editor, bukan dari repo ini.

## D. Aksi korporasi (USULAN, 2 Jan 2027; BELUM ada SQL)
Latar: Yahoo tidak menyesuaikan right issue dan tidak mencatat saham bonus atau reverse split (lihat `docs/aksi-korporasi/logika-v1.md`). Kebutuhan ini untuk thread ML. Nama tabel dan kolom di bawah adalah USULAN dan belum ada di kontrak; thread ML memutuskan nama final.
| # | Tabel (USULAN) | Yang dibutuhkan | Efek di aplikasi sekarang |
|---|---|---|---|
| D1 | `aksi_korporasi` (baru) | Satu baris per kejadian: `id`, `ticker`, `jenis` (split, reverse_split, dividen_tunai, dividen_saham, bonus, right_issue, lainnya), `tanggal_cum`, `tanggal_ex`, `tanggal_pencatatan` (nullable), `rasio_n`, `rasio_m`, `harga_pelaksanaan` (nullable), `dividen_per_saham` (nullable), `sumber_url`, `sumber_tanggal`, `status_verifikasi` (terkonfirmasi, belum_terkonfirmasi), `catatan`, `dibuat_pada`. | Belum ada. Kalkulator dan faktor penyesuaian belum bisa membaca kejadian nyata. |
| D2 | `aksi_korporasi` | Hanya dibaca aplikasi (RLS baca-saja). Penulisan dilakukan sisi ML/Claude Code, sesuai aturan b dan k. Isi awal yang sudah diketahui untuk diverifikasi: COCO right issue (ex 13 Jul 2026, 1:3, Rp120, KSEI-17977/JKU/0726); SINI right issue (rencana, 2:3, Rp5.000, ex date belum terkonfirmasi). | Tidak ada. |
| D3 | Ingest (logika ML, bukan skema) | Riwayat saham yang punya kejadian baru ditulis ulang penuh (bukan 1 bulan). Bar volume 0 ditandai, tidak dibuang diam-diam. Catatan: Yahoo adjclose tidak memasukkan right issue, jadi faktor dihitung dari D1. | Di luar skema; ditulis ke thread ML. |
Tidak ada perubahan tabel atau kolom yang diterapkan dari repo ini. Setiap SQL hanya setelah Ikhsan setuju per berkas.
