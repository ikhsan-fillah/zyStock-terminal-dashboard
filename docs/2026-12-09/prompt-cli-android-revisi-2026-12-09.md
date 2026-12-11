# Prompt Claude CLI: revisi app Android, 9 Desember 2026

Untuk Ikhsan. Dibagi dua bagian. Kerjakan BERURUTAN. Bagian 1 di repo ML, bagian 2 di repo terminal.
Baca dulu `rangkuman-revisi-2026-12-09.md` di folder ini. Rujukan lain:
- `CLAUDE.md` di repo terminal (aturan a sampai m dan Keputusan Android).
- `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian K (K1 sampai K21) dan R (R1 sampai R26).
- `docs/kontrak-data.md` bagian `v_price_freshness`.

Bila ada beda antara dokumen dan kode, laporkan dan berhenti (aturan j). Jangan menebak.

---

## Bagian 1: Database (repo `zyStock-machine-learning`)

Tujuan: view `v_price_freshness` (memindai seluruh `price_history`, 209.304 baris, 168 ticker, dua kali per panggilan) diganti tabel kecil yang diperbarui setelah ingest harian. Aplikasi tetap membaca nama `v_price_freshness`.

### Aturan untuk bagian ini

- JANGAN menerapkan SQL apa pun ke Supabase. Tulis draf saja. Penerapan dilakukan Ikhsan di thread ML setelah setuju (aturan k di `CLAUDE.md` terminal).
- Hanya SELECT untuk membaca. Jangan memakai `service_role`, kunci, atau rahasia.
- Jangan membaca kolom `ml_model.params`. Jangan memakai `select('*')` untuk ML.
- Nama berkas migrasi mengikuti `sql/`. File terakhir `sql/014_cabut_hak_tulis_publik.sql`, jadi draf ini `sql/015_freshness_tabel.sql`. Jangan menimpa berkas yang sudah ada (gunakan `set -C` atau cek dulu).

### Langkah 1: simpan definisi lama

Jalankan (baca saja):

```sql
select pg_get_viewdef('public.v_price_freshness'::regclass, true);
select reloptions from pg_class where relname = 'v_price_freshness';
```

Simpan hasilnya di awal berkas draf sebagai komentar. Itu dipakai untuk rollback.

### Langkah 2: tulis draf `sql/015_freshness_tabel.sql`

Isi draf (USULAN, belum diterapkan). Salin ekspresi regex dan daftar macro PERSIS dari hasil `pg_get_viewdef`. Jangan diketik ulang.

```sql
-- USULAN, BELUM DITERAPKAN. Definisi lama disimpan di komentar bawah.
begin;

create table if not exists public.freshness_harian (
  ticker text primary key,
  is_macro boolean not null,
  last_date date not null,
  ref_date date not null,
  lag_days integer not null,
  n_bars bigint not null,            -- bigint: hasil count(*), agar tipe kolom view tidak berubah
  status text not null,
  diperbarui_pada timestamptz not null default now()
);

create or replace function public.refresh_freshness_harian()
returns void
language plpgsql
set search_path = public
as $$
begin
  delete from public.freshness_harian;
  insert into public.freshness_harian
    (ticker, is_macro, last_date, ref_date, lag_days, n_bars, status)
  with ref as (
    select max(trade_date) as ref_date
    from price_history
    where ticker !~ '[\\^=.-]'                       -- SALIN PERSIS dari pg_get_viewdef
      and ticker <> all (array['EIDO', 'EEM'])
  ), last_bar as (
    select ticker, max(trade_date) as last_date, count(*) as n_bars
    from price_history
    group by ticker
  )
  select l.ticker,
         l.ticker ~ '[\\^=.-]' or l.ticker = any (array['EIDO', 'EEM']) as is_macro,
         l.last_date,
         r.ref_date,
         r.ref_date - l.last_date as lag_days,
         l.n_bars,
         case
           when (r.ref_date - l.last_date) <= 0 then 'segar'
           when (r.ref_date - l.last_date) <= 4 then 'terlambat'
           else 'basi'
         end as status
  from last_bar l cross join ref r;
end;
$$;

-- Hanya penjadwal dan admin yang boleh memanggil fungsi ini. App tidak boleh.
revoke execute on function public.refresh_freshness_harian() from public, anon, authenticated;

-- Akses baca saja, dan hanya untuk akun yang sudah login (semua tabel butuh login).
alter table public.freshness_harian enable row level security;
revoke all on public.freshness_harian from anon, authenticated;
grant select on public.freshness_harian to authenticated;
create policy "baca freshness untuk login" on public.freshness_harian
  for select to authenticated using (true);

-- Nama view tetap, supaya app tidak berubah.
create or replace view public.v_price_freshness with (security_invoker = true) as
  select ticker, is_macro, last_date, ref_date, lag_days, n_bars, status
  from public.freshness_harian;

commit;

-- Isi awal dan jadwal (dijalankan terpisah setelah draf disetujui):
-- select public.refresh_freshness_harian();
-- select cron.schedule('freshness-harian', '25 13 * * 1-5',
--                      $$select public.refresh_freshness_harian();$$);

-- ROLLBACK (menurut definisi lama di atas):
-- select cron.unschedule('freshness-harian');
-- drop view public.v_price_freshness;
-- create view public.v_price_freshness with (security_invoker = true) as <definisi lama>;
-- drop table public.freshness_harian;
-- drop function public.refresh_freshness_harian();
```

Catatan desain yang harus dibaca Ikhsan:
- Penjadwalan 13:25 UTC (20:25 WIB) setelah `ingest-50-saham-daily` (13:20 UTC). Itu dari `cron.job` (baca saja). USULAN.
- Ingest manual lewat skrip PowerShell (mis. `ingest-102-saham-2026-11-22.ps1`) TIDAK otomatis memicu refresh. Setelah ingest manual, jalankan `select public.refresh_freshness_harian();`.
- Ada jeda beberapa menit antara ingest dan refresh. Itu wajar, tetapi perlu dicatat di rangkuman.
- Definisi status memakai selisih hari KALENDER, sama seperti view lama. Itu dipertahankan. Perbedaannya dengan hari bursa ditangani app, bukan di sini.

### Langkah 3: verifikasi draf (tanpa menerapkan)

- Pastikan `sql/015_freshness_tabel.sql` ada dan tidak menimpa berkas lain.
- Siapkan kueri pembanding untuk Ikhsan jalankan SETELAH penerapan di thread ML:

```sql
-- Sebelum penerapan (simpan hasilnya):
select ticker, is_macro, last_date, ref_date, lag_days, n_bars, status
from v_price_freshness order by ticker;
-- Sesudah penerapan dan refresh: hasilnya harus identik, kecuali kolom diperbarui_pada (tidak ada di view).
```

- Tulis kebutuhan ini ke `docs/permintaan-skema.md` di repo terminal sebagai entri baru, dengan tanggal 9 Des 2026. Aturan k mewajibkan ini. Jangan mengubah entri lama.

### Kriteria selesai bagian 1

- Draf `sql/015_freshness_tabel.sql` ada di repo ML, berisi definisi lama sebagai komentar, dan langkah rollback.
- Tidak ada perubahan di Supabase.
- Entri baru di `docs/permintaan-skema.md` (repo terminal) sudah ditulis.
- Ringkasan untuk Ikhsan: satu paragraf, berisi path draf, risiko, dan langkah berikutnya (penerapan di thread ML).

---

## Bagian 2: App Android (repo `zyStock-terminal-dashboard`)

### Git dan aturan umum

- Mulai dari cabang `fitur/android` (HEAD `8e31157`). Buat cabang baru: `git checkout -b fitur/android-revisi-20261209 fitur/android`. Cek `git branch --show-current` dulu.
- JANGAN bekerja di `main`. JANGAN push. JANGAN buat PR kecuali Ikhsan minta.
- Commit kecil per langkah dengan pesan `REV<n>-android: ringkasan`. `git add` per berkas. Jangan add `env/app.json`, `flutter_01.png`, atau folder `.claude/`.
- Desktop tidak boleh berubah perilaku. Jangan menghapus atau melonggarkan tes.
- Akhir setiap langkah: `flutter analyze` bersih dan `flutter test` hijau (aturan l). Tes baru untuk perilaku yang diubah wajib.
- Entry point Android `lib/main_android.dart`. UI di `lib/features/seluler/` dan `lib/ui/tema_seluler/`. Jangan menyebar `Platform.isAndroid`. `lib/core/` tetap tanpa Flutter.
- Hanya membaca Supabase. Tidak ada insert, update, delete, upsert, atau rpc tulis (aturan b). Tidak ada rahasia di repo (aturan c).
- Nama tabel dan kolom hanya dari `docs/kontrak-data.md`, Lampiran B, dan kode yang sudah ada. Kolom `ref_date`, `last_date`, `lag_days`, `n_bars`, `is_macro`, `status` ada di `FreshnessRow`. Yang tidak ada: tandai PERLU DICEK, berhenti.
- Aturan d: data tidak ada ditulis "-", nilai nol ditulis "0". Aturan e: setiap panel punya tampilan untuk lima status.
- Keputusan yang sudah diambil Ikhsan ada di bagian 6 rangkuman (K-R1 sampai K-R5). Usulan yang belum disetujui ditandai "USULAN" di komentar kode (aturan m).

### Langkah REV1: klasifikasi galat (`lib/data/seluler/lapisan_cache.dart`)

- `TimeoutException` jangan lagi `JenisGagal.offline`. Masuk kategori server dan memakai tanda GAGAL MEMPERBARUI yang sudah ada. Tidak ada teks baru (K-R3).
- Galat 5xx dan `PostgrestException` tetap `server`.
- Galat jaringan sungguhan (`ClientException`, `SocketException`, `AuthRetryableFetchException`) tetap `offline`.
- Jangan menambah nilai pada enum status kesegaran (`FreshnessStatus`). Ini enum koneksi, bukan kesegaran.
- Tes: tiap jenis galat dipetakan benar. Pakai server tiruan, bukan server nyata.

### Langkah REV2: banner hanya dari kunci utama

- `LapisanCache.offline` hanya memeriksa kunci utama: bar (`bar|...`) dan watchlist. Kunci `kesegaran|...` tidak memicu banner.
- Kesegaran yang gagal tampil "-" di tag status, bukan banner.
- Tes: satu kunci kesegaran offline tidak membuat `offline` bernilai true bila bar berhasil.

### Langkah REV3: "Coba lagi" menghapus tanda lama (`kontrol_cache.dart`)

- `segarkanSemua` harus menghapus tanda gagal untuk setiap kunci yang akan diambil ulang, sebelum permintaan dikirim. Dengan begitu banner mengikuti hasil percobaan terbaru.
- Tes: setelah tanda gagal, panggilan ulang yang berhasil menghapus tanda. Panggilan ulang yang gagal menyetel tanda lagi.

### Langkah REV4: kesegaran tidak menunda ringkasan IHSG (`data_ihsg_seluler.dart`, `data_utama.dart`)

- `kesegaranProvider` punya batas tunggu sendiri (8 dtk, disetujui K-R4).
- `ringkasanIhsgProvider` tidak menunggu kesegaran lebih lama dari batas itu. Setelah batas, status "sebagian" atau "-" dan bar IHSG tetap tampil.
- Tes: kesegaran yang tidak pernah selesai tidak menahan ringkasan IHSG.

### Langkah REV5: cek tanggal bursa dari server (`hari_bursa.dart`, `data_ihsg_seluler.dart`)

- Acuan tanggal memakai `ref_date` dari baris kesegaran IHSG, bukan jam HP. `hariBursaSeharusnya(sekarang)` tetap ada sebagai cadangan bila kesegaran kosong.
- Bila hari ini bukan hari bursa dan `ref_date` sudah sama dengan hari bursa terakhir, app TIDAK mengunduh ulang dan TIDAK menghapus cache.
- Label: "data per <tanggal>" (format tanggal Indonesia, aturan g).
- Tes: fungsi murni untuk kasus akhir pekan, libur, hari kerja, dan `ref_date` tertinggal.

### Langkah REV6: tulis cache async dan atomik (`lib/data/seluler/cache_json.dart`)

- Ganti `writeAsStringSync` dengan `writeAsString(flush: true)` lalu `rename`. Jalur baca tidak lagi menunggu penulisan berkas.
- Tetap atomik: tulis ke `.tmp`, lalu rename.
- Tes: berkas utuh atau tidak ada sama sekali bila penulisan dibatalkan di tengah.

### Langkah REV7: chart (`lib/core/seluler/detail_saham.dart`, `repositori_cache.dart`, `data_detail.dart`)

- Default rentang TIDAK diubah: `barAwalDetail` tetap 250, tambah 250, maks 1300 (K-R2).
- Cache: satu kunci per saham (`bar|<ticker>`) yang menyimpan jumlah bar terbesar. Sekarang kunci dibuat per jumlah (`KunciCache.bar(ticker, jumlah)`), dan itu harus diubah.
- Langkah "tambah bar" membaca dari cache dulu, lalu hanya mengambil selisihnya.
- Pilihan Maks (1300 bar): unduh riwayat penuh sekali per saham. Saat Maks dipilih, berkas JSON cache saham itu diperbarui dengan data tersebut, dan tidak diunduh ulang sebelum cache basi.
- Tes: langkah tambah memakai cache. Kunci per saham tidak bertambah per langkah.

### Langkah REV8: daftar panjang dan skeleton

- Daftar yang bisa panjang (tab IHSG `halaman_tab.dart` baris 106, watchlist `panel_watchlist_ihsg.dart`, Saring, Berita, Jurnal) memakai `ListView.builder` atau sliver.
- Skeleton: kotak placeholder sederhana, tanpa animasi, tanpa paket baru (disetujui K-R5). Diberi `Semantics` label "memuat".
- Bila memakai paket baru, cek nama dan versi di pub.dev dulu. Jangan menyebut versi dari ingatan (CLAUDE.md, aturan i). Catat versi yang dibaca di komentar commit.

### Langkah REV9: splash hanya memuat hal kecil

- Yang ditunggu saat splash: tanggal (lokal), watchlist (dari cache), IHSG bar (dari cache). Yang lain dimuat saat layar dibuka.
- Periksa dulu apa yang ditunggu sekarang di `app_seluler.dart`, `layar_masuk.dart`, dan `kontrol_cache.dart`. Tulis hasilnya ke rangkuman sebelum mengubah.

### Langkah REV10: kartu kesegaran di Detail

- K-R1 sudah disetujui Ikhsan (9 Des 2026). Kerjakan langkah ini.
- Kartu muncul saat status bukan segar, punya tombol "Tutup" (untuk sesi itu), dan hilang otomatis saat status segar. Tag di kepala tetap.

### Langkah REV11: uji dan pengukuran

- `flutter analyze` bersih. `flutter test` hijau untuk seluruh suite.
- Jangan membuat APK rilis di langkah ini. APK uji ada di jalur Ikhsan.
- CLI TIDAK bisa mengukur HP. Pengukuran dilakukan Ikhsan sesuai bagian 8 rangkuman. Jangan menulis angka waktu muat yang belum diukur.
- Tulis hasil pengukuran Ikhsan ke `docs/2026-12-09/hasil-ukur-2026-12-09.md` (berkas baru, jangan menimpa).

### Kriteria selesai bagian 2

- Setiap langkah REV1 sampai REV9 punya commit sendiri, tes baru, dan `flutter analyze` bersih.
- REV10 dikerjakan (K-R1 disetujui).
- Laporan akhir ke Ikhsan: daftar commit, hasil `flutter analyze` dan `flutter test`, langkah yang ditunda, dan keputusan yang masih terbuka. Sertakan path rangkuman.
- Tidak ada perubahan pada `main`. Tidak ada push.

### Yang dilarang (ringkas)

- Insert, update, delete, upsert, atau rpc tulis dari app.
- `service_role`, kunci Gemini, kunci Anthropic, kata sandi, atau token di repo.
- Memanggil Yahoo, Google News, CNBC, Gemini, atau Anthropic dari kode app.
- Mengubah skema Supabase dari repo ini. Skema lewat `docs/permintaan-skema.md`.
