# Panduan kerja Claude Code CLI: Detail saham (tab), Broker flow, Fundamental (v2)

Tanggal: 25 Nov 2026. Status: **USULAN** (belum final sampai Ikhsan menyetujui; tulis "USULAN" di komentar kode, aturan m).
Pelengkap tiga dokumen spesifikasi: `../fase2/implementasi-tab-broker-2026-11-25.md`, `../fase2/implementasi-detail-saham-tab-2026-11-25.md`, dan `../fase2/implementasi-tab-fundamental.md`. Dokumen itu menjelaskan APA dan KENAPA. Dokumen ini menjelaskan BAGAIMANA mengerjakannya di repo, urutannya, dan kapan harus berhenti.

**Perubahan v2 (dari versi pertama, 25 Nov 2026):**
1. Skema `fundamental_*` yang SEBENARNYA ada kini dilampirkan (Lampiran A, dibaca baca-saja dari Supabase 25 Nov). Draf SQL 24 Nov sudah usang karena ada migrasi sesudahnya.
2. Bagian 2 sebelumnya menyuruh CLI membaca kolom ke draf SQL; itu salah dan diganti.
3. Bagian 2b baru: CLI belum tentu boleh query Supabase (CLAUDE.md membatasi izin), jadi disediakan jalur tanpa query dan teks izin siap tempel.
4. Bagian 3b baru: spesifikasi data Fundamental (kueri, kolom yang tidak boleh dibaca, saham yang tercakup, data kosong, data uji beserta nilai yang diharapkan).
5. P21 sampai P23 diperinci dengan tes dan kondisi berhenti. Tambah P21a (kontrak data) dan P24 (jangan dikerjakan).
6. Bagian 5 ditambah syarat verifikasi data nyata setelah tabel terisi.

## 0. Cara memakai

1. Salin keempat dokumen (tiga spesifikasi dan panduan ini) ke repo di `docs/fase2/` (buat folder). Jangan edit isinya; bila ada yang salah, laporkan ke Ikhsan.
2. Buat cabang baru dari `main` (mis. `fase2/detail-tab`). Tidak ada push kecuali diminta (aturan l).
3. Mulai sesi Claude Code di folder repo (CLAUDE.md terbaca otomatis), lalu tempel **Prompt 0** di bawah, tunggu laporannya, baru lanjut satu prompt per tahap. Jangan tempel semua sekaligus.
4. Tiap tahap berakhir dengan `flutter analyze` bersih, `flutter test` hijau, satu commit "pNN: ringkasan" (lanjutkan nomor dari P17, jadi P18 dan seterusnya).

## 1. Selisih app sekarang vs desain (sudah dicek di repo 25 Nov 2026)

| Hal | App sekarang | Desain baru | Akibat |
|---|---|---|---|
| Tinggi baris 1 Detail | 860 (`UkuranDetail.tinggiBaris1`) | 830 | ubah konstanta dan uji |
| Baris 2 Detail | 330, tiga panel (Berita, ML riwayat, Broker net 10 hari) | tab bar 30 + jarak 6 + area tab 420 | ganti seluruh baris 2 |
| Uji dimensi | `layar_detail_test.dart` menegaskan 860/330/420 | 830, tab bar 30, area 420, halaman 1400 | uji lama harus diganti, bukan dilonggarkan |
| Nav atas | `TabHalaman`: Utama, Detail saham, Analisa swing, Berita, Fundamental (nonaktif, DITUNDA) | desain kanvas: Orbit, IHSG, Detail saham, Analisa swing, Berita, Fundamental, Sistem desain | **PERLU DICEK**: app tidak punya item Orbit/IHSG/Sistem sekarang. Kerjakan HANYA mengaktifkan Fundamental; urutan lengkap menunggu Ikhsan |
| Panel broker | `panel_broker_summary.dart`, `panel_broker_net10.dart`, `BrokerRepository.ringkasan()` saja | Big vs ritel, Net per hari, Broker flow | `BrokerRepository` perlu metode seri baru (sample dulu) |
| Fundamental | belum ada fitur; empat tabel `fundamental_*` ada di Supabase, **kosong**, baca-saja | tab atas + dua widget ringkas di tab Fundamental Detail | fitur baru; live menampilkan status kosong sampai tabel terisi |
| Warna | semua heks di `lib/ui/tema/zy_colors.dart` (ditegakkan `warna_hanya_di_tema_test`) | palet 8 warna garis + Big + Ritel | tambah token di `zy_colors.dart`, jangan literal di fitur |
| `watchlist.broker_collect` | B5 di `docs/permintaan-skema.md` masih tertulis sebagai permintaan | kolom SUDAH ADA di Supabase (boolean, not null; dicek 24 Nov) | **PERLU DICEK**: apakah `WatchlistItem.kolomSelect` sudah memuatnya; bila belum, tambahkan (baca-saja). Perbarui B5 di dokumen sebagai "sudah ada" |

## 2. Aturan repo yang paling mungkin tersandung

- **Warna** hanya lewat `ZyColors`. Token baru yang dibutuhkan: Big `#5AAEFF`, Ritel `#F2B544`, palet garis broker (urut, pakai indeks bebas terkecil): `#4FD1C5 #B49CFF #FF7AB6 #A3E635 #E5E7EB #C08457 #9CA3AF #D946EF`. Pastikan tidak ada yang mirip Ritel dan saling mirip (Ikhsan pernah menolak warna ganda).
- **`lib/core/` murni Dart**, tanpa import Flutter (`core_tanpa_flutter_test`). Seluruh logika kumulatif, pilihan bawaan, langkah sumbu, rasio fundamental ada di core dan diuji tanpa widget.
- **Hanya membaca** (aturan b): `hanya_membaca_test` gagal bila ada insert/update/delete/upsert/rpc. Jangan menulis ke `fundamental_*`.
- **Tanpa panggilan luar** dan **tanpa rahasia**: tidak ada Yahoo/Stockbit dari app.
- **Nol vs tidak ada data** (aturan d): "-" untuk data tidak ada, "0" hanya untuk nol sungguhan. Tidak ada angka pengisi.
- **Lima status** (aturan e): `segar, sebagian, basi, kosong, dimatikan` di panel baru. Warna bukan satu-satunya penanda (aturan f); format angka Indonesia dan "−" U+2212 (aturan g); scrollbar disembunyikan (aturan h, pakai `zy_scroll_behavior.dart`).
- **Jangan mengarang nama tabel/kolom** (aturan i). Nama `broker_net_daily` dan semua nama berkas/kelas di dokumen spesifikasi adalah USULAN, bukan fakta. Untuk `fundamental_*`, sumber kebenaran adalah **Lampiran A** di bawah (skema aktual 25 Nov 2026), bukan `draf-skema-fundamental-2026-11-24.sql`. Bila kenyataan berbeda dari Lampiran A, berhenti dan laporkan (aturan j). Aturan i menyebut `docs/kontrak-data.md` sebagai rujukan, dan tabel fundamental belum ada di sana: lihat P21a.
- **Skema bukan di repo ini** (aturan k): kebutuhan baru ditulis ke `docs/permintaan-skema.md` (teks siap tempel di bagian 3).

## 2b. Izin Supabase untuk CLI (BARU v2)

CLAUDE.md mencatat izin kueri baca-saja ke `price_history` sudah dipakai dan HABIS, dan izin Supabase MCP hanya untuk RLS Q2. Jadi Prompt 0 langkah (2) ("kolom `fundamental_*` yang benar-benar ada") belum tentu boleh dijalankan.
- **Jalur default (tanpa query):** CLI memakai Lampiran A dan menandai semua nama kolom "VERIFIKASI: belum dicek ke database". Pengecekan nyata terjadi saat uji live setelah tabel terisi (bagian 5).
- **Jalur dengan izin:** Ikhsan menempel kalimat ini di awal sesi bila ingin CLI memeriksa sendiri:
  > Izin baca-saja satu kali: boleh lewat Supabase MCP menjalankan `select` ke `information_schema.columns` dan `pg_policies` untuk tabel `fundamental_snapshot`, `fundamental_kuartal`, `fundamental_kepemilikan`, `fundamental_pemegang`, serta `select` terbatas (maks. 20 baris) ke tabel itu. Dilarang insert, update, delete, DDL, dan menyentuh tabel lain.
- Tanpa kalimat itu, CLI tidak boleh query Supabase.

## 3. Blocker data dan teks permintaan skema (tempel ke `docs/permintaan-skema.md`)

Broker flow butuh net harian per broker untuk banyak broker. `broker_daily` hanya menyimpan broker teratas per sisi (kolom `ticker, trade_date, broker_code, side, rank_in_side, value_idr, lot, avg_price, captured_at`) dan kosong sejak 18 Nov 2026, jadi net per broker tidak bisa diturunkan dari sana. Tambahkan entri:

> **B9. Broker flow (Detail, tab Broker).** Butuh seri harian net per broker per saham: `ticker`, `trade_date`, `broker_code`, net dalam lot (dan nilai bila ada), minimal 15 hari bursa, untuk semua broker yang transaksi pada saham itu (bukan hanya top), plus penanda cakupan hari (hari terambil vs tidak) supaya "hari tanpa data" dibedakan dari net nol. Klasifikasi kelompok tetap dari `broker_group`; nama dari `broker_master.nama_sekuritas`. Nama objek (mis. `broker_net_daily`) USULAN, keputusan di thread ML. Juga: definisi asing (Q5), satuan Rp, dan penanda `watchlist.broker_collect` (B5, kolom sudah ada di Supabase; perbarui status). Efek di app sekarang: Broker flow hanya berjalan di mode sample; mode live menulis "BELUM ADA DATA".

Tanpa B9 jangan membuat implementasi live yang menebak. Kerjakan mode sample (deterministik dari kode saham) dan antarmuka repositori yang mengembalikan `null` bila kosong.

## 3b. Spesifikasi data Fundamental (BARU v2)

**Cakupan.** Data hanya untuk saham `watchlist` aktif dengan `broker_collect = true` (PUTUSAN 25 Nov; maks. 7; sekarang BBCA, CBRE, CUAN, DOOH, MMIX menurut prosedur broker v2). Saham lain tidak punya baris, jadi statusnya **kosong**. Pengisian oleh prosedur Stockbit (`prosedur_fundamental_v1_DRAFT.md`, belum dijadwalkan). **Tabel kosong sekarang**, jadi mode live menampilkan kosong untuk semua saham sampai ada run pertama.

**Yang dibaca app (pilih kolom eksplisit; tidak `select('*')`):**
- `fundamental_snapshot`: `ticker, periode_kode, periode_label, eps_ttm, nilai_buku_per_saham, dividen_ttm, saham_beredar, roe_ttm, free_float, der, dividen_ex_date, kualitas, source, captured_at`.
- `fundamental_kuartal`: `ticker, periode_kode, laba_bersih, pendapatan, kualitas, source, captured_at`.
- `fundamental_kepemilikan`: `ticker, periode_bulan, persen_publik, jumlah_pemegang, jumlah_pemegang_perubahan, tanggal_update, kualitas, source, captured_at`.
- `fundamental_pemegang`: `ticker, periode_bulan, nama_pemegang, persen, jumlah_saham, perubahan_mom, kualitas, source, captured_at`.

**Yang TIDAK boleh dibaca atau dipakai** di `fundamental_snapshot`: `per_ttm`, `pbv`, `market_cap`, `dividen_yield`, `harga_source`, `harga_captured_at`. Itu kolom untuk lapisan Yahoo tahap 2 (belum dibangun, fungsinya mati). Rasio saham Stockbit dihitung app dari harga. Penjaga: bila sebuah baris snapshot punya `source` null, anggap "belum ada data Stockbit" (status kosong), jangan tampilkan angka dari kolom Yahoo.

**Kueri (bentuk, semantik klien `supabase_flutter` VERIFIKASI ke dokumentasi):**
1. Snapshot: `ticker = X`, urut `periode_kode` menurun, batas 1. Urutan teks `YYYY-Qn` sudah benar secara leksikografis.
2. Kuartal: `ticker = X`, urut `periode_kode` menurun, batas 8; tampilkan urut naik. Kuartal yang tidak ada barisnya jangan diisi.
3. Kepemilikan: `ticker = X`, urut `periode_bulan` menurun, batas 1; lalu pemegang untuk `periode_bulan` itu.
4. Harga acuan: `close_price` dan `trade_date` terbaru di `price_history`. Cek `v_price_freshness`; bila `status = 'basi'`, beri tag pada nilai turunan ("harga basi") dan jangan menyembunyikannya.

**Penguraian angka.** `numeric` dan `bigint` dari API bisa datang sebagai angka atau teks (VERIFIKASI): parser harus menerima keduanya dan mengembalikan `null` untuk null, bukan 0. Rupiah dalam rupiah penuh; muat dalam `double` (nilai terbesar sekitar 1e15, di bawah batas 2^53).

**Pemetaan rumus** (fungsi murni di `lib/core/fundamental/`): sama dengan `../fase2/implementasi-tab-fundamental.md` bagian 4.3. Ringkas: PER = close / eps_ttm (hanya bila eps_ttm > 0), PBV = close / nilai_buku_per_saham (hanya bila > 0), yield = dividen_ttm / close, market cap = close × saham_beredar, margin = laba_bersih / pendapatan (keduanya ada, pendapatan > 0).

**Data uji (bacaan layar Stockbit 24 Nov 2026; harga acuan = market cap dibagi saham beredar). Nilai diharapkan, toleransi ±0,01 untuk rasio:**

| Saham | close | eps_ttm | nilai_buku_per_saham | dividen_ttm | saham_beredar | PER | PBV | yield | market cap |
|---|---|---|---|---|---|---|---|---|---|
| BBCA | 5.800 | 481,49 | 2.299,08 | 361,00 | 123,28e9 | 12,05 | 2,52 | 6,22% | Rp 715,0 T |
| TLKM | 2.080 | 173,92 | 1.234,54 | 223,17 | 99,06e9 | 11,96 | 1,68 | 10,73% | Rp 206,0 T |
| CUAN | 372 | 14,73 | 49,95 | 0,29 | 112,42e9 | 25,25 | 7,45 | 0,08% | Rp 41,8 T |

Kasus tepi: EPS −4,63 → PER "-"; `dividen_ttm` null → yield "-" (bukan "0,0%"); `dividen_ttm` 0 → "0,0%"; `pendapatan` 0 atau null → margin "-"; kuartal laba negatif tetap digambar dengan tanda −; tidak ada baris sama sekali → kosong.

**Data contoh (mode sample).** Karena tabel kosong, buat repositori sample deterministik untuk pengembangan UI: BBCA, CUAN, MMIX berisi, BBRI kosong. Semua nilai bertanda "CONTOH" di kode dan di UI debug; boleh memakai angka layar di atas sebagai pola tetapi jangan menyalinnya sebagai data nyata di app.

**Status (bagian 4.6 `../fase2/implementasi-tab-fundamental.md`).** Batas umur segar/basi (Keystats > 14 hari, Profile > 40 hari) adalah USULAN dan TERBUKA: simpan di SATU konstanta bertanda USULAN supaya mudah diganti setelah Ikhsan memutuskan.

## 4. Prompt per tahap

### Prompt 0: baca dan laporkan (tanpa mengubah kode)

> Baca `CLAUDE.md`, `docs/fase1/keputusan-implementasi.md`, `docs/permintaan-skema.md`, lalu tiga dokumen di `docs/fase2/` (implementasi-tab-broker, implementasi-detail-saham-tab, implementasi-tab-fundamental) dan panduan ini, termasuk Lampiran A. Periksa: (1) `layar_detail.dart`, `UkuranDetail`, `tab_halaman.dart`, `broker_repository.dart`, `watchlist_item.dart` (apakah `kolomSelect` memuat `broker_collect`), `lib/core/chart/*`, `lib/ui/tema/zy_colors.dart`, dan `docs/kontrak-data.md`; (2) kolom `fundamental_*`: hanya bila Ikhsan menempelkan izin baca-saja di bagian 2b, cocokkan Lampiran A dengan database; bila tidak, jangan query Supabase dan tandai semua nama kolom "VERIFIKASI". Laporkan semua perbedaan antara dokumen dan kenyataan (aturan j), nama USULAN yang bentrok dengan kode yang ada, dan pertanyaan yang harus dijawab Ikhsan. Jangan mengubah kode. Jangan menebak.

### P18: bilah tab dan tab Analisa
> Ganti baris 2 Detail menjadi tab bar tiga tab (Broker, Analisa, Fundamental) setinggi 30 + jarak 6 + area 420; baris 1 jadi 830. Pindahkan Berita, ML riwayat, dan analisa swing ke tab Analisa tanpa mengubah isinya. Tab bawaan Broker; ganti saham mempertahankan tab; berpindah tab tidak membangun ulang chart harga; panah kiri/kanan berpindah tab; `role`/`Semantics` selected. Ganti uji dimensi lama di `layar_detail_test.dart`. Spesifikasi: dokumen implementasi-detail-saham bagian 2, 3, 6. Tab Fundamental di tahap ini hanya penampung kosong.

### P19: fungsi murni Broker flow (core)
> Di `lib/core/broker/flow/` (murni Dart): net kumulatif dengan hari null memutus garis, pilihan bawaan (Big, Ritel, top 3 beli, top 2 jual dari net rentang; kelompok tidak masuk top), tambah/ganti/hapus maks 8 garis dengan warna bebas terkecil, langkah sumbu bulat (1/2/5/10), peta sumbu kiri-kanan dengan K interval sama, format ringkas (`150K`, `1,5M`, `−50K`), label tanggal tiap 2 hari bursa. Uji semua sesuai dokumen implementasi-tab-broker bagian 5 dan 8. Tanpa UI.

### P20: panel Broker flow + dua panel lama di tab Broker (mode sample)
> Tambah metode seri flow di `BrokerRepository` (USULAN, kembalikan `null` bila kosong), implementasi contoh deterministik berbenih kode saham, implementasi live mengembalikan `null` dengan komentar PERLU DICEK (menunggu B9). Susun tab Broker: kolom 392 / fleksibel / 600, jarak 6. Panel Broker flow: header, rentang 7H/15H, tombol Harga dan Atur ulang, chip dengan ×, tombol + dan popup (cari kode, filter Semua/Big/Ritel/Asing, gulir vertikal), `CustomPainter` dengan `SceneChart` bernilai, sumbu kiri/kanan/bawah dinamis sejajar, lima keadaan. Teks angka lewat `TextPainter`. Tambah token warna ke `zy_colors.dart`. Spesifikasi: dokumen implementasi-tab-broker bagian 3, 5, 6. Jangan mengimplementasi artboard 2c/2d.

### P21a: kontrak data fundamental (BARU v2, dokumentasi saja)
> Tambah bagian baru di `docs/kontrak-data.md` untuk empat tabel `fundamental_*` memakai Lampiran A panduan ini (kolom, tipe, kunci, makna nilai null, bahwa persen berupa pecahan 0-1, bahwa kolom `per_ttm`, `pbv`, `market_cap`, `dividen_yield`, `harga_source`, `harga_captured_at` tidak dipakai app, bahwa tabel kosong sampai prosedur Stockbit berjalan). Tulis "USULAN, sumber: migrasi 24-25 Nov 2026, belum dicek ke database" bila izin 2b tidak diberikan. Jangan mengubah `CLAUDE.md`. Satu commit docs terpisah sebelum P21. Dengan ini aturan i terpenuhi untuk nama kolom di P21.

### P21: Fundamental, fungsi murni dan repositori
> Ikuti `../fase2/implementasi-tab-fundamental.md` bagian 2 sampai 4 dan 7, dan bagian 3b panduan ini: model, `lib/core/fundamental/fundamental_calc.dart` (PER, PBV, yield, market cap, margin dari close `price_history` dan kolom per-saham), `fundamental_status.dart` (5 status; batas umur satu konstanta USULAN), repositori baca-saja dengan kolom eksplisit dan penjaga `source` null, serta repositori sample deterministik. Tes: tabel data uji bagian 3b (semua baris dan kasus tepi), status di batas 14 dan 40 hari, parser angka menerima angka dan teks, `null` tidak pernah menjadi 0. Tanpa UI. **Berhenti dan laporkan** bila nama kolom berbeda dari Lampiran A, bila `kolomSelect` perlu diubah untuk fitur lain, atau bila ada kebutuhan menulis ke database.

### P22: tab atas Fundamental dan nav
> Aktifkan item Fundamental di `TabHalaman` (ganti `_TabNonaktif`), buat halaman sesuai artboard 6 dengan chip pilih saham dari `watchlist` aktif dengan `broker_collect`, lima status tiap panel (simulasi 5 keadaan hanya di mode debug), strip periode/umur data/legenda/catatan terbuka. Mode live untuk saham tanpa baris menampilkan kosong dengan teks "Belum ada data fundamental. Tab ini hanya untuk saham yang ditandai B." Urutan item lain di nav: JANGAN diubah sebelum Ikhsan memutuskan (lihat bagian 1). Warna lewat `ZyColors`, format angka lewat fungsi format yang sudah ada.

### P23: dua widget ringkas di tab Fundamental Detail
> Fundamental · ringkas (6 KPI, bar 6 kuartal, YoY) dan Profil · ringkas (donut, daftar pemegang bisa digulir, "Publik lainnya" tersemat, tombol "Lihat lengkap" membuka tab atas dengan saham sama), memakai fungsi murni dari P21 tanpa menulis ulang rumus. Dokumen implementasi-detail-saham bagian 4 dan 6. Detail hanya punya keadaan segar dan kosong. Catatan: bagian "Detail saham (baris 4)" di `../fase2/implementasi-tab-fundamental.md` sudah usang; yang berlaku bagian 4 dokumen implementasi-detail-saham.

### P24: JANGAN dikerjakan (BARU v2)
Lapisan Yahoo untuk saham umum (tag "PERKIRAAN", aturan prioritas sumber) adalah tahap 2 dan memerlukan keputusan Ikhsan. Jangan membangun atau membaca kolom Yahoo di `fundamental_snapshot`.

## 5. Kriteria selesai tiap tahap
`flutter analyze` bersih; `flutter test` hijau (termasuk `test/kebijakan/*`); uji baru untuk fungsi murni dan dimensi; tidak ada literal warna di luar tema; keadaan kosong/basi/sebagian tampil (bukan hanya segar); commit kecil "pNN: ringkasan". Bila uji gagal, jalankan ulang hanya yang gagal sampai hijau, lalu satu kali penuh di akhir tahap. Setelah P20 dan P23 berikan Ikhsan daftar langkah melihat hasilnya di jendela sungguhan, karena `flutter test` tidak membuktikan tampilan.

**Verifikasi Fundamental dengan data nyata (BARU v2).** Hijau di mode sample belum membuktikan mode live. Setelah prosedur Stockbit menulis baris pertama (satu saham, misalnya BBCA, lewat dry run lalu tulis nyata), jalankan app mode live dan cocokkan: PER, PBV, yield, dan market cap di layar app harus sama dengan layar Stockbit pada hari yang sama dengan selisih beberapa persen saja (perbedaan jam harga), dan 8 kuartal laba sama dengan tabel Keystats. Selisih lebih dari 3% pada salah satu rasio: berhenti dan laporkan, jangan menyetel rumus supaya cocok.

## 6. Keputusan Ikhsan yang menggantung (tidak boleh diputuskan CLI sendiri)
1. Item nav Orbit/IHSG/Sistem desain: ada di app atau hanya di kanvas.
2. Pembagian hitung akumulasi/kelompok/peringkat: app atau server; pemetaan `big_player`/`bandar`/`ritel`/`asing` ke Big dan Ritel; definisi asing (Q5); satuan Rp.
3. Batas umur data status segar Fundamental dan Profil (usulan 14 dan 40 hari); rentang skala PER/PBV/ROE/DER; catatan terbuka 1 sampai 4 di `daftar-field-fundamental`; P1 sampai P4 di `permintaan-skema-fundamental`.
4. Apakah tab terakhir diingat antar sesi (usulan: tidak).
5. (BARU v2) Apakah CLI boleh menambah bagian fundamental ke `docs/kontrak-data.md` (usulan: ya, di P21a) dan apakah izin baca-saja bagian 2b diberikan.
6. (BARU v2) Jadwal pasti prosedur Stockbit mingguan/bulanan, karena menentukan seberapa cepat tabel terisi dan uji live bisa dilakukan.

## 7. Batasan
Semua angka di kanvas adalah contoh. Broker flow live tidak bisa berjalan sebelum B9. Fundamental live tidak menampilkan apa pun sebelum prosedur Stockbit mengisi tabel. Hanya 35 dari 89 broker terklasifikasi. Net "semua broker" secara identitas sekitar 0. Angka terminal Stockbit dibulatkan, jadi laba dan pendapatan kuartal berupa perkiraan. Edukatif, bukan saran investasi.

## Lampiran A. Skema aktual `fundamental_*` (dibaca baca-saja dari Supabase, 25 Nov 2026)

Semua tabel: RLS aktif, satu policy `select` untuk role `authenticated` (`using (true)`), tanpa hak tulis untuk `authenticated` dan `anon`. Penulisan hanya oleh Edge Function (service role). Persentase berupa pecahan 0-1. Rupiah penuh. `null` = tidak ada data. Saat ini 0 baris.

| Tabel | Kunci | Kolom (tipe; NN = not null) |
|---|---|---|
| `fundamental_snapshot` | `(ticker, periode_kode)` | `ticker` text NN, `periode_kode` text NN (mis. `2026-Q3`), `periode_label` text, `eps_ttm` numeric, `nilai_buku_per_saham` numeric, `dividen_ttm` numeric, `saham_beredar` numeric, `roe_ttm` numeric, `free_float` numeric, `der` numeric, `dividen_ex_date` date, `kualitas` text (`lengkap` atau `sebagian`), `source` text (`stockbit-keystats`), `captured_at` timestamptz. **Tidak dipakai app (tahap 2 Yahoo):** `per_ttm`, `pbv`, `market_cap`, `dividen_yield`, `harga_source`, `harga_captured_at` |
| `fundamental_kuartal` | `(ticker, periode_kode)` | `ticker` text NN, `periode_kode` text NN, `laba_bersih` numeric, `pendapatan` numeric, `kualitas` text NN, `source` text NN, `captured_at` timestamptz NN |
| `fundamental_kepemilikan` | `(ticker, periode_bulan)` | `ticker` text NN, `periode_bulan` date NN (tanggal 1 bulan data), `persen_publik` numeric, `jumlah_pemegang` bigint, `jumlah_pemegang_perubahan` bigint, `tanggal_update` date, `kualitas` text NN, `source` text NN (`stockbit-profile`), `captured_at` timestamptz NN |
| `fundamental_pemegang` | `(ticker, periode_bulan, nama_pemegang)` | `ticker` text NN, `periode_bulan` date NN, `nama_pemegang` text NN, `persen` numeric, `jumlah_saham` bigint (lembar), `perubahan_mom` numeric (satuan belum dipastikan, P3), `kualitas` text NN, `source` text NN, `captured_at` timestamptz NN |

Catatan: kolom di `fundamental_snapshot` yang boleh null mengikuti semantik "kunci absen = tidak dibaca, null = layar menampilkan '-'" dari prosedur Stockbit. `captured_at` dan `kualitas` pada baris Stockbit selalu terisi; baris tanpa `source` bukan baris Stockbit (lihat penjaga di bagian 3b).
