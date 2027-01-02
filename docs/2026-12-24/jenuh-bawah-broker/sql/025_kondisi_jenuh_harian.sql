-- 025_kondisi_jenuh_harian.sql
-- STATUS: disetujui Ikhsan 25 Des 2026, termasuk perbaikan pembagian dengan tutup 0
-- di perhitungan MACD. Diterapkan sebagai migrasi 025_kondisi_jenuh_harian.
--
-- Kondisi "Jenuh bawah" per saham untuk daftar di tab IHSG dan penanda di watchlist Detail.
-- App tidak menghitung angka seluruh saham sendiri (keputusan K3), dan kondisi ini butuh
-- minimal 286 bar per saham, jadi dihitung di server sekali sehari.
--
-- Aditif: satu tabel baru, dua fungsi baru, satu job pg_cron.
-- Membaca : watchlist (kode aktif), price_history.
-- Menulis : kondisi_jenuh_harian saja.
--
-- INI KONDISI, BUKAN SINYAL BELI. Aturan masuk dari kondisi ini rugi setelah biaya pada
-- uji 2010-2026. Semua ambang adalah USULAN yang belum terbukti.
--
-- Definisi lengkap: batasan JB1 sampai JB9 di
-- zyStock-terminal-dashboard/docs/2026-12-24/jenuh-bawah-broker/. Rumus di sini harus sama
-- dengan lib/core/pemindai/jenuh_bawah.dart; keduanya diuji dengan contoh yang sama.

begin;

create table public.kondisi_jenuh_harian (
  kode            text primary key check (kode ~ '^[A-Z]{4}$'),
  tanggal         date,
  jumlah_bar      integer not null,
  terhitung       boolean not null,
  kondisi         text check (kondisi in ('pantau', 'berbalik', 'batal')),
  mulai           date,
  umur_bar        smallint,
  support         numeric,
  s_momentum      boolean,
  s_harga         boolean,
  s_volume        boolean,
  nilai_rata20    numeric,
  dihitung_pada   timestamptz not null default now(),
  constraint kondisi_jenuh_lengkap check (
    (kondisi is null and mulai is null and umur_bar is null and support is null)
    or (terhitung and kondisi is not null and mulai is not null
        and umur_bar is not null and support is not null))
);

comment on table public.kondisi_jenuh_harian is
  'Kondisi jenuh bawah pada bar terakhir, satu baris per saham watchlist aktif. Diisi isi_kondisi_jenuh_harian(), dibaca app. Bukan sinyal beli.';
comment on column public.kondisi_jenuh_harian.terhitung is
  'false = riwayat kurang dari 286 bar atau ada lonjakan harga tidak wajar; app menulis "-", bukan 0.';
comment on column public.kondisi_jenuh_harian.mulai is
  'Tanggal Pantau terakhir, tanggal Berbalik, atau tanggal Batal.';
comment on column public.kondisi_jenuh_harian.umur_bar is
  'Banyak bar sejak mulai; 0 = bar terakhir.';
comment on column public.kondisi_jenuh_harian.s_momentum is
  'Tiga syarat berbalik: bar terakhir, kecuali saat berbalik (dibekukan pada hari berbalik).';
comment on column public.kondisi_jenuh_harian.nilai_rata20 is
  'Rata-rata tutup x volume (rupiah) 20 bar terakhir. Di bawah 5 miliar = "Sepi transaksi".';

alter table public.kondisi_jenuh_harian enable row level security;
revoke all on public.kondisi_jenuh_harian from anon, authenticated;
grant select on public.kondisi_jenuh_harian to authenticated;
create policy kondisi_jenuh_harian_baca on public.kondisi_jenuh_harian
  for select to authenticated using (true);

-- Menghitung satu saham dari deret bar (terlama dulu). Murni: tidak membaca tabel.
create function public.hitung_kondisi_jenuh(
  tgl date[], h float8[], l float8[], c float8[], v float8[]
) returns table (
  terhitung boolean, kondisi text, mulai date, umur_bar integer, support float8,
  s_momentum boolean, s_harga boolean, s_volume boolean, nilai_rata20 float8
)
language plpgsql
immutable
set search_path = ''
as $f$
declare
  n   constant integer := coalesce(cardinality(c), 0);
  e12 float8; e26 float8; s9 float8; m float8; jml float8 := 0;
  hist float8[] := array_fill(null::float8, array[greatest(n, 1)]);
  hn   float8[] := array_fill(null::float8, array[greatest(n, 1)]);
  rsi  float8[] := array_fill(null::float8, array[greatest(n, 1)]);
  mth  float8[] := array_fill(null::float8, array[greatest(n, 1)]);
  ug float8 := 0; rg float8 := 0; d float8;
  mn float8; mx float8; jr integer;
  k float8; p10 float8; sup float8; va float8;
  pantau integer; balik integer; batal integer; s float8;
  a boolean; b boolean; w boolean; ba boolean; bb boolean; bw boolean;
  i integer; t integer;
begin
  terhitung := false;
  if n < 286 then return next; return; end if;

  -- Lonjakan tutup lebih dari 36% dalam 25 bar terakhir: kemungkinan aksi korporasi yang
  -- belum disesuaikan (batas naik harian BEI 35%), jadi support tidak bermakna.
  for i in n - 24 .. n loop
    if c[i - 1] <= 0 or abs(c[i] / c[i - 1] - 1) > 0.36 then return next; return; end if;
  end loop;

  -- MACD 12/26/9, benih SMA (sama dengan app).
  select avg(x) into e12 from unnest(c[1:12]) x;
  select avg(x) into e26 from unnest(c[1:26]) x;
  for i in 13 .. n loop
    e12 := c[i] * 2.0 / 13 + e12 * 11.0 / 13;
    if i > 26 then e26 := c[i] * 2.0 / 27 + e26 * 25.0 / 27; end if;
    if i >= 26 then
      m := e12 - e26;
      if i < 34 then jml := jml + m;
      elsif i = 34 then s9 := (jml + m) / 9;
      else s9 := m * 0.2 + s9 * 0.8;
      end if;
      if i >= 34 then
        hist[i] := m - s9;
        if c[i] > 0 then hn[i] := (m - s9) / c[i] * 100; end if;
      end if;
    end if;
  end loop;

  -- RSI 14 Wilder, lalu Stoch mentah 14. Jendela datar atau RSI tak terdefinisi = null.
  for i in 2 .. n loop
    d := c[i] - c[i - 1];
    if i <= 15 then
      ug := ug + greatest(d, 0) / 14; rg := rg + greatest(-d, 0) / 14;
    else
      ug := (ug * 13 + greatest(d, 0)) / 14; rg := (rg * 13 + greatest(-d, 0)) / 14;
    end if;
    if i >= 15 then
      rsi[i] := case when rg = 0 then case when ug = 0 then null else 100 end
                     else 100 - 100 / (1 + ug / rg) end;
    end if;
    if i >= 28 then
      select min(x), max(x), count(x) into mn, mx, jr from unnest(rsi[i - 13:i]) x;
      if jr = 14 and mx > mn then mth[i] := 100 * (rsi[i] - mn) / (mx - mn); end if;
    end if;
  end loop;

  for t in 261 .. n loop
    batal := null;
    if pantau is not null or balik is not null then
      if c[t] < s then batal := t; pantau := null; balik := null;
      elsif pantau is not null and t - pantau > 5 then pantau := null;
      elsif balik is not null and t - balik >= 5 then balik := null;
      end if;
    end if;

    a := hist[t] > hist[t - 1] and hist[t - 1] > hist[t - 2];
    b := c[t] > h[t - 1];
    select case when count(x) = 20 then avg(x) end into va from unnest(v[t - 20:t - 1]) x;
    w := coalesce(v[t] > 1.2 * va, false);
    if pantau is not null and a and b and w then
      balik := t; pantau := null; ba := a; bb := b; bw := w;
    end if;

    if balik is null and batal is null and hist[t] < 0 then
      select min(x) into sup from unnest(l[t - 20:t - 1]) x;
      if c[t] >= sup and c[t] <= sup * 1.03 then
        k := (mth[t] + mth[t - 1] + mth[t - 2]) / 3;
        if k < 20 then
          select case when count(x) = 252 then percentile_cont(0.1) within group (order by x) end
            into p10 from unnest(hn[t - 252:t - 1]) x;
          if hn[t] <= p10 then pantau := t; s := sup; end if;
        end if;
      end if;
    end if;
  end loop;

  terhitung := true;
  s_momentum := a; s_harga := b; s_volume := w;
  if batal is not null then kondisi := 'batal'; i := batal;
  elsif balik is not null then
    kondisi := 'berbalik'; i := balik; s_momentum := ba; s_harga := bb; s_volume := bw;
  elsif pantau is not null then kondisi := 'pantau'; i := pantau;
  end if;
  if kondisi is not null then mulai := tgl[i]; umur_bar := n - i; support := s; end if;
  select case when count(x * y) = 20 then avg(x * y) end into nilai_rata20
    from unnest(c[n - 19:n], v[n - 19:n]) as u(x, y);
  return next;
end;
$f$;

create function public.isi_kondisi_jenuh_harian()
returns integer
language plpgsql
set search_path = ''
as $f$
declare
  r record; o record; jumlah integer := 0;
begin
  for r in
    select k.ticker,
           count(p.trade_date)::integer as nb,
           array_agg(p.trade_date  order by p.trade_date) as tgl,
           array_agg(p.high_price::float8  order by p.trade_date) as h,
           array_agg(p.low_price::float8   order by p.trade_date) as l,
           array_agg(p.close_price::float8 order by p.trade_date) as c,
           array_agg(p.volume::float8      order by p.trade_date) as v
    from (select distinct w.ticker from public.watchlist w
          where w.is_active and w.ticker ~ '^[A-Z]{4}$') k
    -- 1.300 bar terbaru, lalu bar tanpa OHLC lengkap dibuang: sama dengan app.
    left join lateral (
      select q.* from (
        select x.trade_date, x.open_price, x.high_price, x.low_price, x.close_price, x.volume
        from public.price_history x
        where x.ticker = k.ticker
        order by x.trade_date desc limit 1300) q
      where q.open_price is not null and q.high_price is not null
        and q.low_price is not null and q.close_price is not null) p on true
    group by k.ticker
  loop
    select * into o from public.hitung_kondisi_jenuh(r.tgl, r.h, r.l, r.c, r.v);
    insert into public.kondisi_jenuh_harian as z (
      kode, tanggal, jumlah_bar, terhitung, kondisi, mulai, umur_bar, support,
      s_momentum, s_harga, s_volume, nilai_rata20, dihitung_pada)
    values (
      r.ticker, r.tgl[r.nb], r.nb, o.terhitung, o.kondisi, o.mulai, o.umur_bar, o.support::numeric,
      o.s_momentum, o.s_harga, o.s_volume, round(o.nilai_rata20::numeric), now())
    on conflict (kode) do update set
      tanggal = excluded.tanggal, jumlah_bar = excluded.jumlah_bar,
      terhitung = excluded.terhitung, kondisi = excluded.kondisi, mulai = excluded.mulai,
      umur_bar = excluded.umur_bar, support = excluded.support,
      s_momentum = excluded.s_momentum, s_harga = excluded.s_harga,
      s_volume = excluded.s_volume, nilai_rata20 = excluded.nilai_rata20,
      dihitung_pada = excluded.dihitung_pada;
    jumlah := jumlah + 1;
  end loop;

  -- Saham yang dikeluarkan dari watchlist tidak ikut daftar lagi.
  delete from public.kondisi_jenuh_harian z
  where not exists (select 1 from public.watchlist w where w.ticker = z.kode and w.is_active);
  return jumlah;
end;
$f$;

revoke all on function public.hitung_kondisi_jenuh(date[], float8[], float8[], float8[], float8[])
  from public, anon, authenticated;
revoke all on function public.isi_kondisi_jenuh_harian() from public, anon, authenticated;

-- Isi pertama.
select public.isi_kondisi_jenuh_harian();

-- 21.35 WIB hari kerja, sesudah 'swing-keputusan-harian' (21.32). USULAN: cek dulu di cron.job
-- bahwa ingest harga hari itu sudah selesai sebelum jam ini.
select cron.schedule('kondisi-jenuh-harian', '35 14 * * 1-5',
                     'select public.isi_kondisi_jenuh_harian();');

commit;

-- Verifikasi (baca-saja):
--   select kondisi, terhitung, count(*) from public.kondisi_jenuh_harian group by 1, 2;
--   select jobname, schedule, active from cron.job where jobname = 'kondisi-jenuh-harian';
--
-- Pembatalan:
--   select cron.unschedule('kondisi-jenuh-harian');
--   drop function public.isi_kondisi_jenuh_harian();
--   drop function public.hitung_kondisi_jenuh(date[], float8[], float8[], float8[], float8[]);
--   drop table public.kondisi_jenuh_harian;
