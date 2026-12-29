-- 029_kekuatan_harian.sql
-- STATUS: SUDAH DITERAPKAN Ikhsan lewat SQL Editor 27 Des 2026 (job 31), diperiksa baca-saja 22.05 WIB.
-- JANGAN dijalankan lagi. Tidak bergantung pada 028.
--
-- Peringkat kekuatan harga 60 hari antar saham, untuk BUY pada "Saham terkuat".
-- Butuh semua saham sekaligus, jadi dihitung server (keputusan K3). Label dan tanda lain dihitung app.
--
-- Aditif: satu tabel, satu fungsi, satu job pg_cron.
-- Membaca : watchlist (kode aktif), price_history.  Menulis : kekuatan_harian saja.
-- Aturan: batasan ST2 di docs/2026-12-27/buy-sell/. Semua ambang USULAN. Ini bukan sinyal beli.

begin;

create table public.kekuatan_harian (
  kode          text not null check (kode ~ '^[A-Z]{4}$'),
  tanggal       date not null,
  imbal60       numeric not null,
  peringkat     numeric not null check (peringkat > 0 and peringkat <= 1),
  jumlah        smallint not null,
  dihitung_pada timestamptz not null default now(),
  primary key (kode, tanggal)
);
comment on table public.kekuatan_harian is
  'Peringkat imbal 60 bar antar saham aktif yang likuid, sekitar 2 tahun terakhir. Tidak ada baris = tidak diperingkat, app menulis "-".';
comment on column public.kekuatan_harian.peringkat is '1 = terkuat. Saham terkuat: peringkat >= 0,80.';
comment on column public.kekuatan_harian.jumlah is 'Banyak saham yang diperingkat hari itu, paling sedikit 30.';

alter table public.kekuatan_harian enable row level security;
revoke all on public.kekuatan_harian from anon, authenticated;
grant select on public.kekuatan_harian to authenticated;
create policy kekuatan_harian_baca on public.kekuatan_harian for select to authenticated using (true);

create function public.isi_kekuatan_harian()
returns integer
language plpgsql
set search_path = ''
as $f$
declare
  akhir date; jumlah_ubah integer;
begin
  select max(p.trade_date) into akhir from public.price_history p
  where p.ticker in (select w.ticker from public.watchlist w where w.is_active and w.ticker ~ '^[A-Z]{4}$');
  if akhir is null then return 0; end if;

  create temporary table _kekuatan on commit drop as
  with kode as (
    select distinct w.ticker from public.watchlist w where w.is_active and w.ticker ~ '^[A-Z]{4}$'
  ), bar as (
    select p.ticker, p.trade_date, p.close_price::float8 as c, p.volume::float8 as v,
           lag(p.close_price::float8) over w as c1, lag(p.close_price::float8, 60) over w as c60
    from public.price_history p join kode k on k.ticker = p.ticker
    where p.trade_date > akhir - 900
      and p.open_price is not null and p.high_price is not null
      and p.low_price is not null and p.close_price is not null
    window w as (partition by p.ticker order by p.trade_date)
  ), hitung as (
    select ticker, trade_date, c, c60,
           case when count(c * v) over w20 = 20 then avg(c * v) over w20 end as nilai,
           -- Lonjakan di atas 36% = kemungkinan aksi korporasi, imbalnya tidak bermakna.
           count(*) filter (where c1 <= 0 or abs(c / nullif(c1, 0) - 1) > 0.36) over w60 as lonjak
    from bar
    window w20 as (partition by ticker order by trade_date rows 19 preceding),
           w60 as (partition by ticker order by trade_date rows 59 preceding)
  ), layak as (
    select ticker, trade_date, c / c60 - 1 as imbal from hitung
    where c60 > 0 and c >= 100 and nilai >= 5e9 and lonjak = 0 and trade_date > akhir - 750
  ), urut as (
    select *, rank() over (partition by trade_date order by imbal) as r,
           count(*) over (partition by trade_date, imbal) as kembar,
           count(*) over (partition by trade_date) as n
    from layak
  )
  select ticker as kode, trade_date as tanggal, round(imbal::numeric, 6) as imbal60,
         round((r + (kembar - 1) / 2.0) / n, 6) as peringkat, n::smallint as jumlah
  from urut where n >= 30;

  insert into public.kekuatan_harian as z (kode, tanggal, imbal60, peringkat, jumlah)
  select t.kode, t.tanggal, t.imbal60, t.peringkat, t.jumlah from pg_temp._kekuatan t
  on conflict (kode, tanggal) do update
    set imbal60 = excluded.imbal60, peringkat = excluded.peringkat, jumlah = excluded.jumlah, dihitung_pada = now()
    where (z.imbal60, z.peringkat, z.jumlah) is distinct from (excluded.imbal60, excluded.peringkat, excluded.jumlah);
  get diagnostics jumlah_ubah = row_count;

  delete from public.kekuatan_harian z
  where not exists (select 1 from pg_temp._kekuatan t where t.kode = z.kode and t.tanggal = z.tanggal);
  drop table pg_temp._kekuatan;
  return jumlah_ubah;
end;
$f$;
revoke all on function public.isi_kekuatan_harian() from public, anon, authenticated;

select public.isi_kekuatan_harian();

-- 21.38 WIB hari kerja, sesudah 'kondisi-jenuh-harian' (21.35).
select cron.schedule('kekuatan-harian', '38 14 * * 1-5', 'select public.isi_kekuatan_harian();');

commit;

-- Verifikasi (baca-saja):
--   select max(tanggal), count(*), count(distinct kode) from public.kekuatan_harian;
--   select tanggal, max(jumlah), count(*) filter (where peringkat >= 0.8) from public.kekuatan_harian
--     group by 1 order by 1 desc limit 5;
--
-- Pembatalan:
--   select cron.unschedule('kekuatan-harian');
--   drop function public.isi_kekuatan_harian();
--   drop table public.kekuatan_harian;
