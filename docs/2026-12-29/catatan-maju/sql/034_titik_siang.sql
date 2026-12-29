-- 034_titik_siang.sql
-- STATUS: DISETUJUI dan DITERAPKAN Ikhsan 29 Des 2026 (sekitar 16.12 WIB, SQL Editor). Jangan dijalankan lagi.
-- Butuh 030 (fungsi cm_indikator). Aditif: satu tabel, dua fungsi, satu job.
--
-- Untuk bagian "Sementara hari ini" di tab BUY SELL (semua saham sekaligus, jadi dihitung server, K3).
-- Tiap malam mencatat saham mana yang bar terakhirnya bisa menjadi BUY atau SELL besok, menurut aturan
-- letak titik BS2. Besok siang app cukup membandingkannya dengan rendah dan tinggi di harga_siang:
-- belum ditembus = masih ada, sudah ditembus = gugur (HS10, HS11).
-- Membaca: watchlist, price_history. Menulis: hanya titik_siang. Ini bukan sinyal beli.

begin;

create table public.titik_siang (
  kode          text not null check (kode ~ '^[A-Z]{4}$'),
  sisi          text not null check (sisi in ('BUY','SELL')),
  tanggal       date not null,
  harga_titik   numeric not null,
  tutup         numeric not null,
  atr           numeric,
  nilai         numeric,
  dihitung_pada timestamptz not null default now(),
  primary key (kode, sisi)
);
comment on table public.titik_siang is 'Titik yang mungkin menjadi BUY atau SELL baru besok. Ditulis ulang tiap malam.';
comment on column public.titik_siang.tanggal is 'Tanggal bar titik, yaitu malam terakhir. Dipakai hanya bila sama dengan penutupan terakhir di app.';
comment on column public.titik_siang.atr is 'Gerak wajar sehari: ATR14 pada penutupan itu.';
comment on column public.titik_siang.nilai is 'Rata-rata nilai transaksi 20 bar, rupiah per hari.';
alter table public.titik_siang enable row level security;
revoke all on public.titik_siang from anon, authenticated;
grant select on public.titik_siang to authenticated;
create policy titik_siang_baca on public.titik_siang for select to authenticated using (true);

create function public.ts_saham(p_kode text, p_malam date) returns integer
language plpgsql set search_path = '' as $f$
declare
  tgl date[]; h float8[]; l float8[]; c float8[]; v float8[]; atr float8[];
  lb float8[]; hb float8[]; lf float8[]; hf float8[];
  n integer; a integer := 1; lo boolean; hi boolean; cari boolean := true; ada boolean := false;
  bl float8 := 0; sh float8 := 0; akhir text; nl float8;
begin
  -- BT1: 1.300 bar terbaru, lalu hanya sejak lonjakan tutup > 36% yang terakhir.
  select array_agg(x.t order by x.t), array_agg(x.h order by x.t), array_agg(x.l order by x.t), array_agg(x.c order by x.t), array_agg(x.v order by x.t)
    into tgl, h, l, c, v
  from (select p.trade_date as t, p.high_price::float8 as h, p.low_price::float8 as l, p.close_price::float8 as c, coalesce(p.volume, 0)::float8 as v
        from public.price_history p
        where p.ticker = p_kode and p.trade_date <= p_malam and p.open_price is not null and p.high_price is not null
          and p.low_price is not null and p.close_price is not null
        order by p.trade_date desc limit 1300) x;
  n := coalesce(cardinality(c), 0);
  if n < 60 or tgl[n] <> p_malam then return 0; end if;
  for i in 2..n loop
    if c[i-1] <= 0 or abs(c[i] / c[i-1] - 1) > 0.36 then a := i; end if;
  end loop;
  if a > 1 then h := h[a:n]; l := l[a:n]; c := c[a:n]; v := v[a:n]; n := n - a + 1; end if;
  if n < 60 then return 0; end if;                                                       -- BS1

  select x.atr into atr from public.cm_indikator(h, l, c) x;
  select sum(c[i] * v[i]) / 20 into nl from generate_series(n - 19, n) i;

  -- Bar "besok" yang tidak menembus apa pun: semuanya seharga tutup terakhir. Jendela maju di bawah ini
  -- otomatis benar karena bar itu berada di dalam rentang bar terakhir.
  select array_agg(z.lb order by z.i), array_agg(z.hb order by z.i), array_agg(z.lf order by z.i), array_agg(z.hf order by z.i)
    into lb, hb, lf, hf
  from (select t.i, min(t.l) over w1 as lb, max(t.h) over w1 as hb, min(t.l) over w2 as lf, max(t.h) over w2 as hf
        from unnest(h, l) with ordinality t(h, l, i)
        window w1 as (order by t.i rows 10 preceding), w2 as (order by t.i rows between current row and 10 following)) z;

  -- BS2. Berbeda dari 030 hanya karena bar terakhir (n) ikut diperiksa.
  for i in 11..n loop
    lo := l[i] <= lb[i] and l[i] <= lf[i]; hi := h[i] >= hb[i] and h[i] >= hf[i]; akhir := null;
    if lo and hi then continue; end if;
    if lo and (cari or l[i] < bl) then akhir := 'BUY'; cari := false; bl := l[i]; ada := true;
    elsif hi and ada and (not cari or h[i] > sh) then akhir := 'SELL'; cari := true; sh := h[i];
    end if;
  end loop;
  if akhir is null then return 0; end if;
  insert into public.titik_siang (kode, sisi, tanggal, harga_titik, tutup, atr, nilai)
  values (p_kode, akhir, p_malam, case when akhir = 'BUY' then l[n] else h[n] end, c[n], atr[n], round(nl::numeric));
  return 1;
end $f$;

create function public.isi_titik_siang(p_malam date default null) returns integer
language plpgsql set search_path = '' as $f$
declare aktif text[]; hari_ini date; malam date; kd text; total integer := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('isi_titik_siang')) then return 0; end if;
  hari_ini := coalesce(p_malam, (now() at time zone 'Asia/Jakarta')::date);
  select array_agg(distinct w.ticker order by w.ticker) into aktif from public.watchlist w where w.is_active and w.ticker ~ '^[A-Z]{4}$';
  -- Hari bursa terakhir, sama dengan 030: harganya sudah masuk untuk paling sedikit separuh saham aktif.
  select max(x.trade_date) into malam from (
    select p.trade_date from public.price_history p
    where p.ticker = any(aktif) and p.trade_date > hari_ini - 45 and p.trade_date <= hari_ini and p.close_price is not null
    group by 1 having count(*) * 2 >= cardinality(aktif)) x;
  if malam is null then return 0; end if;
  delete from public.titik_siang;
  foreach kd in array aktif loop
    begin
      total := total + public.ts_saham(kd, malam);
    exception when others then raise warning 'titik siang % gagal: %', kd, sqlerrm;
    end;
  end loop;
  return total;
end $f$;

revoke all on function public.ts_saham(text, date), public.isi_titik_siang(date) from public, anon, authenticated;

select public.isi_titik_siang();

-- 21.46 WIB hari kerja, sesudah 'catatan-maju' (21.42).
select cron.schedule('titik-siang', '46 14 * * 1-5', 'select public.isi_titik_siang();');

commit;

-- Verifikasi (baca-saja): select sisi, count(*), max(tanggal), max(dihitung_pada) from public.titik_siang group by 1;
-- Pembatalan: select cron.unschedule('titik-siang'); drop function public.isi_titik_siang(date), public.ts_saham(text, date); drop table public.titik_siang;
