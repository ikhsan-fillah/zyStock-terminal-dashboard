-- 030_catatan_maju.sql
-- STATUS: SUDAH diterapkan ke Supabase 28 Des 2026 10.16 WIB (disetujui Ikhsan 10.13 WIB). JANGAN dijalankan lagi.
-- Diterapkan dalam empat bagian: 030a_catatan_maju_tabel, 030b_catatan_maju_hitungan, 030c_catatan_maju_malam, 030d_catatan_maju_jadwal.
-- Butuh 028 (watchlist.pilihan) dan 029 (kekuatan_harian), keduanya sudah ada.
--
-- Isi tab "BUY SELL": "Calon hari ini" dan "Catatan maju". Semua saham sekaligus, jadi dihitung server (K3).
-- Rumus sama dengan docs/2026-12-27/buy-sell (BS1-BS7, BS4a, BS4b, ST1-ST8) dan docs/2026-12-28/catatan-maju (CM).
--
-- Aditif: 4 tabel, 2 view, fungsi, 1 trigger, 1 job pg_cron.
-- Membaca : watchlist, price_history, kekuatan_harian.  Menulis : hanya 4 tabel baru di bawah.
-- Catatan dimulai KOSONG. Yang terisi saat dijalankan hanya calon hari ini.
-- Semua ambang USULAN. Ini bukan sinyal beli.

begin;

-- 1. Tabel ---------------------------------------------------------------------------------------

create table public.calon_harian (
  kode           text not null check (kode ~ '^[A-Z]{4}$'),
  sisi           text not null check (sisi in ('BUY','SELL')),
  tanggal_titik  date not null,
  tanggal        date not null,
  harga_titik    numeric not null,
  tutup          numeric not null,
  umur           smallint not null check (umur between 1 and 9),
  persen_awal    smallint,
  gabungan_awal  smallint,
  persen         smallint,
  gabungan       smallint,
  sumber         text check (sumber in ('saham','gabungan')),
  bawah          smallint,
  atas           smallint,
  titik_saham    smallint not null,
  titik_bertahan smallint not null,
  cek_stoch      boolean not null,
  cek_candle     boolean,
  cek_macd       boolean not null,
  nilai          numeric,
  harian         jsonb not null,
  primary key (kode, sisi, tanggal_titik)
);
comment on table public.calon_harian is 'Calon Titik balik malam terakhir saja. Ditulis ulang tiap malam.';
comment on column public.calon_harian.persen is 'Potensi saham itu (BS4a). null = harga titik di bawah Rp50 atau belum bisa dihitung.';
comment on column public.calon_harian.sumber is '"gabungan" bila riwayat saham itu kurang dari 20 titik.';
comment on column public.calon_harian.cek_candle is 'null untuk SELL (tidak berlaku).';
comment on column public.calon_harian.nilai is 'Rata-rata nilai transaksi 20 bar, rupiah per hari.';
comment on column public.calon_harian.harian is 'Per malam umur 1..9: tanggal, umur, tutup, persen, sumber, bawah, atas, gabungan, titik, bertahan.';

create table public.catatan_maju (
  id             bigint generated always as identity primary key,
  -- Dibekukan saat lahir (dijaga trigger).
  versi          text not null,
  jenis          text not null check (jenis in ('titik_balik','terkuat')),
  sisi           text not null check (sisi in ('BUY','SELL')),
  kode           text not null check (kode ~ '^[A-Z]{4}$'),
  sebab          text check (sebab in ('volume','tembus','lanjut')),
  tanggal_titik  date not null,
  harga_titik    numeric not null,
  tanggal_lahir  date not null,
  tutup_lahir    numeric not null,
  persen_awal    smallint,
  gabungan_awal  smallint,
  sumber_awal    text check (sumber_awal in ('saham','gabungan')),
  bawah_awal     smallint,
  atas_awal      smallint,
  peringkat      numeric,
  nilai          numeric not null,
  di_watchlist   boolean not null,
  di_broker      boolean not null,
  terlambat      boolean not null,
  dicatat_pada   timestamptz not null default now(),
  -- Diperbarui sampai selesai.
  harian         jsonb not null default '[]',
  status_titik   text check (status_titik in ('calon','pasti','gugur','berhenti')),
  tanggal_status date,
  status         text not null default 'menunggu' check (status in ('menunggu','berjalan','selesai','dihentikan')),
  faktor_harga   numeric not null default 1,
  tanggal_acuan  date,
  harga_acuan    numeric,
  hari           smallint not null default 0 check (hari between 0 and 15),
  minggu1        numeric,
  minggu2        numeric,
  minggu3        numeric,
  hasil          text check (hasil in ('target','batas','tidak')),
  tanggal_hasil  date,
  banding_jumlah smallint,
  banding_target numeric,
  banding_batas  numeric,
  banding_median numeric,
  diperbarui     timestamptz not null default now(),
  unique (versi, jenis, sisi, kode, tanggal_lahir)
);
create index catatan_maju_lahir on public.catatan_maju (tanggal_lahir desc, kode);
create index catatan_maju_terbuka on public.catatan_maju (kode) where status in ('menunggu','berjalan');
comment on table public.catatan_maju is 'Sinyal BUY SELL yang dicatat sekali saat lahir, lalu diikuti 15 hari bursa. Hanya diisi server.';
comment on column public.catatan_maju.harga_titik is 'Titik balik: low atau high titiknya. Terkuat: low terendah 10 bar (BUY) atau high tertinggi 4 bar (SELL).';
comment on column public.catatan_maju.hasil is 'target = naik (BUY) atau turun (SELL) 10% dulu; batas = harga titik ditembus dulu; tidak = tidak keduanya.';
comment on column public.catatan_maju.faktor_harga is 'Bukan 1 bila harga lama disesuaikan sesudah dicatat (stock split). Harga beku dikali faktor ini.';
comment on column public.catatan_maju.banding_target is 'Bagian (0..1) saham lain pada tanggal lahir yang sama, dengan jarak batas yang sama.';

create table public.catatan_maju_malam (
  tanggal       date primary key,
  versi         text not null,
  dihitung_pada timestamptz not null default now(),
  terlambat     boolean not null,
  saham_aktif   smallint not null,
  belum_masuk   text[] not null,
  gagal         text[] not null,
  calon         smallint not null,
  baru          smallint not null
);
comment on table public.catatan_maju_malam is 'Satu baris per malam yang dihitung. belum_masuk = saham aktif tanpa harga malam itu.';

create table public.catatan_maju_saham (
  kode   text primary key,
  sampai date not null
);
comment on table public.catatan_maju_saham is 'Bar terakhir yang sudah diperiksa per saham, supaya malam yang gagal bisa dikejar.';

do $$
declare t text;
begin
  foreach t in array array['calon_harian','catatan_maju','catatan_maju_malam','catatan_maju_saham'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    if t <> 'catatan_maju_saham' then
      execute format('grant select on public.%I to authenticated', t);
      execute format('create policy %I on public.%I for select to authenticated using (true)', t || '_baca', t);
    end if;
  end loop;
end $$;

-- 2. Isian beku tidak bisa diubah, juga oleh server ------------------------------------------------

create function public.jaga_catatan_maju() returns trigger
language plpgsql set search_path = '' as $f$
begin
  if (new.versi, new.jenis, new.sisi, new.kode, new.sebab, new.tanggal_titik, new.harga_titik, new.tanggal_lahir,
      new.tutup_lahir, new.persen_awal, new.gabungan_awal, new.sumber_awal, new.bawah_awal, new.atas_awal,
      new.peringkat, new.nilai, new.di_watchlist, new.di_broker, new.terlambat, new.dicatat_pada)
     is distinct from
     (old.versi, old.jenis, old.sisi, old.kode, old.sebab, old.tanggal_titik, old.harga_titik, old.tanggal_lahir,
      old.tutup_lahir, old.persen_awal, old.gabungan_awal, old.sumber_awal, old.bawah_awal, old.atas_awal,
      old.peringkat, old.nilai, old.di_watchlist, old.di_broker, old.terlambat, old.dicatat_pada) then
    raise exception 'Isian catatan maju yang dibekukan tidak boleh diubah.';
  end if;
  return new;
end $f$;
create trigger jaga_catatan_maju before update on public.catatan_maju
  for each row execute function public.jaga_catatan_maju();

-- 3. Indikator: ATR14, %K, %D, histogram MACD (BT3) ------------------------------------------------

create function public.cm_indikator(h float8[], l float8[], c float8[],
  out atr float8[], out k float8[], out d float8[], out hist float8[])
language plpgsql immutable set search_path = '' as $f$
declare
  n constant integer := cardinality(c);
  r float8[]; m float8[];
  u float8 := 0; t float8 := 0; s float8 := 0; g float8; b float8; x float8;
  e12 float8; e26 float8; sg float8 := 0; j integer := 0;
begin
  atr := array_fill(null::float8, array[n]); r := atr; hist := atr;
  s := 0;
  for i in 2..n loop
    x := c[i] - c[i-1]; g := greatest(x, 0); b := greatest(-x, 0);
    x := greatest(h[i] - l[i], abs(h[i] - c[i-1]), abs(l[i] - c[i-1]));
    if i <= 15 then u := u + g / 14; t := t + b / 14; s := s + x / 14;
    else u := (u * 13 + g) / 14; t := (t * 13 + b) / 14; s := (s * 13 + x) / 14; end if;
    if i >= 15 then
      atr[i] := s;
      if t = 0 then if u <> 0 then r[i] := 100; end if;
      else r[i] := 100 - 100 / (1 + u / t); end if;
    end if;
  end loop;
  -- Stochastic RSI 14, 14, 3, 3
  select array_agg(case when q.cnt = 14 and q.mx > q.mn then 100 * (q.v - q.mn) / (q.mx - q.mn) end order by q.i) into m
  from (select z.i, z.v, count(z.v) over w as cnt, min(z.v) over w as mn, max(z.v) over w as mx
        from unnest(r) with ordinality z(v, i) window w as (order by z.i rows 13 preceding)) q;
  select array_agg(case when q.cnt = 3 then round((q.sm / 3)::numeric, 6)::float8 end order by q.i) into k
  from (select z.i, count(z.v) over w as cnt, sum(z.v) over w as sm
        from unnest(m) with ordinality z(v, i) window w as (order by z.i rows 2 preceding)) q;
  select array_agg(case when q.cnt = 3 then round((q.sm / 3)::numeric, 6)::float8 end order by q.i) into d
  from (select z.i, count(z.v) over w as cnt, sum(z.v) over w as sm
        from unnest(k) with ordinality z(v, i) window w as (order by z.i rows 2 preceding)) q;
  -- MACD 12, 26, 9
  if n >= 26 then
    e12 := 0; e26 := 0;
    for i in 1..12 loop e12 := e12 + c[i]; end loop; e12 := e12 / 12;
    for i in 1..26 loop
      e26 := e26 + c[i];
      if i > 12 then e12 := c[i] * (2.0::float8 / 13) + e12 * (1 - 2.0::float8 / 13); end if;
    end loop;
    e26 := e26 / 26;
    for i in 26..n loop
      if i > 26 then
        e12 := c[i] * (2.0::float8 / 13) + e12 * (1 - 2.0::float8 / 13);
        e26 := c[i] * (2.0::float8 / 27) + e26 * (1 - 2.0::float8 / 27);
      end if;
      x := e12 - e26; j := j + 1;
      if j < 9 then sg := sg + x;
      else
        if j = 9 then sg := (sg + x) / 9; else sg := x * 0.2::float8 + sg * 0.8::float8; end if;
        hist[i] := x - sg;
      end if;
    end loop;
  end if;
end $f$;

-- 4. Potensi satu titik pada satu malam (BS4, BS4a, BS4b) ------------------------------------------
-- op, oe, ow, oy = contoh dari saham itu sendiri: letak titik, E, W, bertahan.

create function public.cm_potensi(buy boolean, umur integer, jarak float8, harga float8, e integer,
  op integer[], oe float8[], ow float8[], oy integer[],
  out persen integer, out sumber text, out bawah integer, out atas integer, out gabungan integer,
  out titik integer, out bertahan integer)
language plpgsql immutable set search_path = '' as $f$
declare
  -- Tabel gabungan BS4. Urutan: SELL umur 1..9 x 6 jarak, lalu BUY umur 1..9 x 6 jarak.
  pt constant integer[] := array[
    25,37,52,62,75,88,
    25,42,56,69,81,90,
    27,43,60,71,84,94,
    34,47,63,75,87,97,
    35,53,66,79,91,98,
    36,57,74,84,93,98,
    43,64,80,90,95,99,
    46,75,85,94,98,100,
    58,84,94,98,99,100,
    26,42,54,67,79,89,
    29,44,60,73,83,91,
    31,49,62,75,84,94,
    33,53,67,80,87,95,
    30,57,73,81,91,97,
    33,61,78,87,95,98,
    44,65,83,93,97,99,
    46,75,90,96,98,100,
    62,88,97,99,100,100];
  rt constant integer[] := array[
    10,40,25,50,35,65,45,80,60,90,80,90,
    10,40,25,55,40,70,55,85,65,95,85,95,
    5,40,25,60,45,75,55,85,70,95,85,95,
    10,45,30,65,40,80,60,90,75,95,90,100,
    15,50,30,70,50,85,65,95,80,100,90,100,
    15,50,40,75,55,90,70,95,85,100,90,100,
    20,55,55,80,70,95,75,100,90,100,95,100,
    25,60,65,90,65,95,85,100,90,100,95,100,
    35,70,75,100,85,100,90,100,95,100,100,100,
    10,40,25,60,40,70,45,85,55,95,70,95,
    10,45,25,60,40,75,50,90,60,100,70,95,
    20,40,30,60,45,80,55,90,65,100,75,100,
    20,45,30,70,45,85,65,95,80,100,75,100,
    15,40,40,70,55,90,65,100,80,100,85,100,
    20,45,40,75,60,90,75,100,85,100,90,100,
    30,55,55,80,65,95,85,100,90,100,95,100,
    35,60,65,90,80,100,90,100,95,100,100,100,
    50,75,80,100,90,100,95,100,95,100,100,100];
  q integer; a integer; g float8; geser float8; sE float8; sW float8; x integer; v integer; hasil integer[] := '{}';
begin
  select count(*), coalesce(sum(o.y), 0), coalesce(sum(o.ee), 0), coalesce(sum(o.w), 0)
    into titik, bertahan, sE, sW
  from unnest(op, oe, ow, oy) o(p, ee, w, y) where o.p between e - 1189 and e - 10;
  if jarak is null or harga < 50 then return; end if;
  q := case when jarak <= 0.5 then 0 when jarak <= 1 then 1 when jarak <= 1.5 then 2
            when jarak <= 2 then 3 when jarak <= 3 then 4 else 5 end;
  a := (case when buy then 54 else 0 end) + (umur - 1) * 6 + q + 1;
  gabungan := pt[a]; bawah := rt[2*a - 1]; atas := rt[2*a];
  if titik < 20 then persen := gabungan; sumber := 'gabungan'; return; end if;
  sumber := 'saham'; geser := sE / (sW + 30);
  g := least(0.995, greatest(0.005, gabungan / 100.0))::float8;
  persen := least(99, greatest(1, floor(100 / (1 + exp(-(ln(g / (1 - g)) + geser))) + 0.5)));
  foreach x in array array[bawah, atas] loop
    if x in (0, 100) then v := x;
    else g := x / 100.0::float8; v := 5 * floor(20 / (1 + exp(-(ln(g / (1 - g)) + geser))) + 0.5); end if;
    hasil := hasil || v;
  end loop;
  bawah := least(hasil[1], 5 * (persen / 5));
  atas := greatest(hasil[2], 5 * ((persen + 4) / 5));
end $f$;

-- 5. Satu saham pada satu malam --------------------------------------------------------------------
-- p_calon: tulis calon_harian. p_catat: catat sinyal yang lahir malam itu dan perbarui potensi catatan lama.

create function public.cm_saham(p_kode text, p_malam date, p_calon boolean, p_catat boolean, p_terlambat boolean)
returns integer
language plpgsql set search_path = '' as $f$
#variable_conflict use_column
declare
  versi_aturan constant text := 'bs-1';
  tgl date[]; o float8[]; h float8[]; l float8[]; c float8[]; v float8[];
  atr float8[]; k float8[]; d float8[]; hist float8[]; nil float8[];
  lb float8[]; hb float8[]; lf float8[]; hf float8[];
  n integer; a integer := 1; baru integer := 0; jml integer;
  pos_i integer[] := '{}'; pos_s boolean[] := '{}'; cari boolean := true; bl float8 := 0; sh float8 := 0; lo boolean; hi boolean;
  op integer[]; oe float8[]; ow float8[]; oy integer[];
  bp integer[]; be float8[]; bw float8[]; bb integer[]; sp integer[]; se float8[]; sw float8[]; sb integer[];
  pt constant integer[] := array[
    25,37,52,62,75,88,
    25,42,56,69,81,90,
    27,43,60,71,84,94,
    34,47,63,75,87,97,
    35,53,66,79,91,98,
    36,57,74,84,93,98,
    43,64,80,90,95,99,
    46,75,85,94,98,100,
    58,84,94,98,99,100,
    26,42,54,67,79,89,
    29,44,60,73,83,91,
    31,49,62,75,84,94,
    33,53,67,80,87,95,
    30,57,73,81,91,97,
    33,61,78,87,95,98,
    44,65,83,93,97,99,
    46,75,90,96,98,100,
    62,88,97,99,100,100];
  ee float8; ww float8; y integer; g float8; mn float8; mx float8; j float8; q integer; i integer; u integer; e integer;
  buy boolean; hg float8; r record; hr jsonb; aw record; ak record; cs boolean; cc boolean; cm boolean; hp float8[]; p10 float8; m10 float8;
  wl boolean; br boolean; cat record; akhir integer;
  m0 integer; m1 integer; pos integer; sudah boolean := false; b_ya boolean := false; b_sebab text; s_ya boolean := false; rk numeric;
begin
  -- BT1: 1.300 bar terbaru, lalu hanya sejak lonjakan tutup > 36% yang terakhir.
  select array_agg(x.trade_date order by x.trade_date), array_agg(x.o order by x.trade_date), array_agg(x.h order by x.trade_date),
         array_agg(x.l order by x.trade_date), array_agg(x.c order by x.trade_date), array_agg(x.v order by x.trade_date)
    into tgl, o, h, l, c, v
  from (select p.trade_date, p.open_price::float8 as o, p.high_price::float8 as h, p.low_price::float8 as l,
               p.close_price::float8 as c, coalesce(p.volume, 0)::float8 as v
        from public.price_history p
        where p.ticker = p_kode and p.trade_date <= p_malam and p.open_price is not null and p.high_price is not null
          and p.low_price is not null and p.close_price is not null
        order by p.trade_date desc limit 1300) x;
  n := coalesce(cardinality(c), 0);
  if n < 60 or tgl[n] <> p_malam then return 0; end if;
  for i in 2..n loop
    if c[i-1] <= 0 or abs(c[i] / c[i-1] - 1) > 0.36 then a := i; end if;
  end loop;
  if a > 1 then tgl := tgl[a:n]; o := o[a:n]; h := h[a:n]; l := l[a:n]; c := c[a:n]; v := v[a:n]; n := n - a + 1; end if;
  if n < 60 then return 0; end if;                                                       -- BS1

  select x.atr, x.k, x.d, x.hist into atr, k, d, hist from public.cm_indikator(h, l, c) x;
  select array_agg(z.lb order by z.i), array_agg(z.hb order by z.i), array_agg(z.lf order by z.i), array_agg(z.hf order by z.i),
         array_agg(z.nl order by z.i)
    into lb, hb, lf, hf, nil
  from (select t.i, min(t.l) over w1 as lb, max(t.h) over w1 as hb, min(t.l) over w2 as lf, max(t.h) over w2 as hf,
               case when t.i >= 20 then sum(t.c * t.v) over (order by t.i rows 19 preceding) / 20 end as nl
        from unnest(h, l, c, v) with ordinality t(h, l, c, v, i)
        window w1 as (order by t.i rows 10 preceding), w2 as (order by t.i rows between current row and 10 following)) z;

  -- BS2: letak BUY dan SELL.
  for i in 11..n-1 loop
    lo := l[i] <= lb[i] and l[i] <= lf[i]; hi := h[i] >= hb[i] and h[i] >= hf[i];
    if lo and hi then continue; end if;
    if lo and (cari or l[i] < bl) then
      pos_i := pos_i || i; pos_s := pos_s || true; cari := false; bl := l[i];
    elsif hi and cardinality(pos_i) > 0 and (not cari or h[i] > sh) then
      pos_i := pos_i || i; pos_s := pos_s || false; cari := true; sh := h[i];
    end if;
  end loop;

  -- BS4a: contoh dari saham itu sendiri, kedua sisi.
  foreach buy in array array[true, false] loop
    op := '{}'; oe := '{}'; ow := '{}'; oy := '{}';
    for i in 11..n-10 loop
      if (case when buy then l[i] > lb[i] else h[i] < hb[i] end) then continue; end if;
      if nil[i] is null or nil[i] < 5e9 then continue; end if;
      if tgl[i] < date '2026-09-28' and (case when buy then l[i] else h[i] end) <= 60 then continue; end if;
      y := case when (case when buy then l[i] <= lf[i] else h[i] >= hf[i] end) then 1 else 0 end;
      ee := 0; ww := 0; mn := lb[i]; mx := hb[i];
      for u in 1..9 loop
        e := i + u;
        exit when case when buy then l[e] < l[i] else h[e] > h[i] end;
        mn := least(mn, l[e]); mx := greatest(mx, h[e]);
        if atr[e] is null or atr[e] = 0 or (mn = l[i] and mx = h[i]) then continue; end if;
        j := abs(c[e] - (case when buy then l[i] else h[i] end)) / atr[e];
        q := case when j <= 0.5 then 0 when j <= 1 then 1 when j <= 1.5 then 2 when j <= 2 then 3 when j <= 3 then 4 else 5 end;
        g := least(0.995, greatest(0.005, pt[(case when buy then 54 else 0 end) + (u - 1) * 6 + q + 1] / 100.0))::float8;
        ee := ee + y - g; ww := ww + g * (1 - g);
      end loop;
      if ww > 0 then op := op || i; oe := oe || ee; ow := ow || ww; oy := oy || y; end if;
    end loop;
    if buy then bp := op; be := oe; bw := ow; bb := oy; else sp := op; se := oe; sw := ow; sb := oy; end if;
  end loop;

  select coalesce(bool_or(w.pilihan), false), coalesce(bool_or(w.broker_collect), false) into wl, br
  from public.watchlist w where w.ticker = p_kode and w.is_active;

  -- Calon malam ini: umur 1..9.
  hp := null;
  for r in select x.i, x.s from unnest(pos_i, pos_s) x(i, s) where x.i >= n - 9 order by x.i loop
    i := r.i; buy := r.s; u := n - i; hg := case when buy then l[i] else h[i] end; hr := '[]'; aw := null; ak := null;
    if not p_calon and not (p_catat and u = 1) then continue; end if;
    for w in 1..u loop
      e := i + w;
      select * into ak from public.cm_potensi(buy, w, case when atr[e] > 0 then abs(c[e] - hg) / atr[e] end, hg, e,
        case when buy then bp else sp end, case when buy then be else se end, case when buy then bw else sw end, case when buy then bb else sb end);
      if w = 1 then aw := ak; end if;
      hr := hr || jsonb_build_object('tanggal', tgl[e], 'umur', w, 'tutup', c[e], 'persen', ak.persen, 'sumber', ak.sumber,
        'bawah', ak.bawah, 'atas', ak.atas, 'gabungan', ak.gabungan, 'titik', ak.titik, 'bertahan', ak.bertahan);
    end loop;

    if p_calon then                                                                       -- BS7
      cs := false; cc := case when buy then false end; cm := false;
      for x in greatest(i, 2)..n loop
        if k[x] is not null and d[x] is not null and k[x-1] is not null and d[x-1] is not null then
          if buy and k[x] > d[x] and k[x-1] <= d[x-1] and (select min(z) from unnest(k[greatest(1, x-3):x]) z) < 20 then cs := true; end if;
          if not buy and k[x] < d[x] and k[x-1] >= d[x-1] and (select max(z) from unnest(k[greatest(1, x-4):x]) z) >= 80 then cs := true; end if;
        end if;
        if buy and c[x] > o[x] and h[x] > l[x]
           and ((c[x] - o[x]) / (h[x] - l[x]) >= 0.75 or (h[x] - c[x]) / (h[x] - l[x]) <= 0.1) then cc := true; end if;
        if buy and hist[x-1] is not null and hist[x] < 0 and hist[x] > hist[x-1] and x > 10 and not cm then
          if hp is null then
            select array_agg(z.a / z.b order by z.i) into hp from unnest(hist, c) with ordinality z(a, b, i);
          end if;
          if hp[x-9] is not null then
            select min(z) into m10 from unnest(hp[x-9:x]) z;
            select count(z), percentile_cont(0.1) within group (order by z) into jml, p10 from unnest(hp[greatest(1, x-250):x-1]) z where z is not null;
            if jml >= 200 and m10 <= p10 then cm := true; end if;
          end if;
        end if;
      end loop;
      if not buy then cm := coalesce(hist[n] > 0 and hist[n] < hist[n-1], false); end if;
      insert into public.calon_harian values (p_kode, case when buy then 'BUY' else 'SELL' end, tgl[i], p_malam, hg, c[n], u,
        aw.persen, aw.gabungan, ak.persen, ak.gabungan, ak.sumber, ak.bawah, ak.atas, ak.titik, ak.bertahan, cs, cc, cm, round(nil[n]::numeric), hr);
    end if;

    if p_catat and u = 1 and nil[n] >= 5e9 then
      insert into public.catatan_maju (versi, jenis, sisi, kode, tanggal_titik, harga_titik, tanggal_lahir, tutup_lahir, persen_awal, gabungan_awal,
        sumber_awal, bawah_awal, atas_awal, nilai, di_watchlist, di_broker, terlambat, harian, status_titik)
      values (versi_aturan, 'titik_balik', case when buy then 'BUY' else 'SELL' end, p_kode, tgl[i], hg, p_malam, c[n], aw.persen, aw.gabungan,
        aw.sumber, aw.bawah, aw.atas, round(nil[n]::numeric), wl, br, p_terlambat, hr, 'calon')
      on conflict do nothing;
      get diagnostics jml = row_count; baru := baru + jml;
    end if;
  end loop;

  if not p_catat then return baru; end if;

  -- Potensi per malam dan status titik untuk catatan Titik balik yang masih calon.
  for cat in select m.id, m.sisi, m.tanggal_titik, m.harian from public.catatan_maju m
             where m.kode = p_kode and m.jenis = 'titik_balik' and m.status_titik = 'calon' and m.tanggal_lahir < p_malam loop
    i := array_position(tgl, cat.tanggal_titik); buy := cat.sisi = 'BUY';
    if i is null or i < 11 then
      update public.catatan_maju m set status_titik = 'berhenti', tanggal_status = p_malam, diperbarui = now() where m.id = cat.id;
      continue;
    end if;
    hg := case when buy then l[i] else h[i] end; akhir := least(n, i + 10); u := null;
    for e in i+1..akhir loop
      if (case when buy then l[e] < hg else h[e] > hg end) then u := e; exit; end if;
    end loop;
    hr := cat.harian;
    for w in jsonb_array_length(hr) + 1 .. least(9, coalesce(u - 1, n) - i) loop
      e := i + w;
      select * into ak from public.cm_potensi(buy, w, case when atr[e] > 0 then abs(c[e] - hg) / atr[e] end, hg, e,
        case when buy then bp else sp end, case when buy then be else se end, case when buy then bw else sw end, case when buy then bb else sb end);
      hr := hr || jsonb_build_object('tanggal', tgl[e], 'umur', w, 'tutup', c[e], 'persen', ak.persen, 'sumber', ak.sumber,
        'bawah', ak.bawah, 'atas', ak.atas, 'gabungan', ak.gabungan, 'titik', ak.titik, 'bertahan', ak.bertahan);
    end loop;
    update public.catatan_maju m set harian = hr,
      status_titik = case when u is not null then 'gugur' when n >= i + 10 then 'pasti' else 'calon' end,
      tanggal_status = case when u is not null then tgl[u] when n >= i + 10 then tgl[i + 10] end, diperbarui = now()
    where m.id = cat.id;
  end loop;

  -- Saham terkuat: ST1 sampai ST8. Hanya BUY dan SELL yang jatuh tepat malam ini yang dicatat.
  if n <= 260 then return baru; end if;
  -- BUY butuh peringkat, jadi bar sebelum peringkat pertama tidak berpengaruh. m1 = bar pertama yang dinilai, m0 = awal rata-rata.
  select count(*) + 1 into m1 from unnest(tgl) x(t)
  where x.t < coalesce((select min(z.tanggal) from public.kekuatan_harian z where z.kode = p_kode), p_malam);
  m1 := least(m1, n - 5); m0 := greatest(1, m1 - 210);
  for r in
    with b as (
      select t.*, rk.peringkat as rk, sum(t.c) over w20 / 20 as m20,
        case when t.i >= 50 then sum(t.c) over (order by t.i rows 49 preceding) / 50 end as m50,
        case when t.i >= 200 then sum(t.c) over (order by t.i rows 199 preceding) / 200 end as m200,
        min(t.l) over (order by t.i rows between 10 preceding and 1 preceding) as l10,
        max(t.h) over (order by t.i rows between 20 preceding and 1 preceding) as h20,
        max(t.h) over w20 as h20k,
        sum(t.v) over (order by t.i rows 4 preceding) / 5 as v5,
        sum(t.v) over (order by t.i rows 59 preceding) / 60 as v60,
        sum(t.v) over (order by t.i rows between 20 preceding and 1 preceding) / 20 as v20,
        sum(t.v) over w20 as vj,
        min(t.v) over (order by t.i rows 24 preceding) as v25,
        t.c > lag(t.c) over w as naikhari, lag(t.k) over w as k1, lag(t.d) over w as d1,
        min(t.k) over (order by t.i rows 2 preceding) as k3, count(t.k) over (order by t.i rows 2 preceding) as k3n,
        max(t.k) over (order by t.i rows 4 preceding) as k5, count(t.k) over (order by t.i rows 4 preceding) as k5n
      from unnest(tgl, o, h, l, c, v, k, d, nil) with ordinality t(tg, o, h, l, c, v, k, d, nl, i)
      left join public.kekuatan_harian rk on rk.kode = p_kode and rk.tanggal = t.tg
      where t.i >= m0
      window w as (order by t.i), w20 as (order by t.i rows 19 preceding)
    ), s as (
      select b.*, b.i > 25 and b.c < b.l10 as patah,
        coalesce(b.k < b.d and b.k1 >= b.d1 and b.k5n = 5 and b.k5 >= 80, false) as pt,
        coalesce(b.k > b.d and b.k1 <= b.d1, false) as naik,
        b.k is not null and b.d is not null and b.k1 is not null and b.d1 is not null as ada,
        coalesce(b.h >= 1.10::float8 * b.m20, false) as ex,
        coalesce(sum(case when b.naikhari then b.v end) over (order by b.i rows 19 preceding), 0) as vn,
        lag(b.m50, 20) over (order by b.i) as m50l
      from b
    ), f as (
      select s.i, s.patah, s.nl, s.c, s.i > 260 and s.v25 > 0 as sah,
        coalesce(bool_or(s.pt) over (order by s.i rows 2 preceding) and s.ada and s.k < s.d and bool_or(s.ex) over (order by s.i rows 3 preceding)
          and (s.c < s.o or (s.h > s.l and s.c - s.o < 0.5::float8 * (s.h - s.l) and s.h - s.c >= s.o - s.l)), false) as jual,
        coalesce(s.v5 >= 2 * s.v60 and s.vn >= 0.6::float8 * s.vj and s.c > s.h20, false) as vb,
        coalesce(s.c > s.h20 and s.v >= 1.5::float8 * s.v20 and s.c > s.m50, false) as tb,
        coalesce(s.naik and not bool_or(s.patah) over (order by s.i rows 9 preceding) and s.c > s.m20 and s.h20k >= 1.1::float8 * s.m50 and s.c > s.m50, false) as lj,
        coalesce(s.c > s.m50 and s.m50 > s.m200 and s.m50 > s.m50l and s.rk >= 0.8, false) as ok
      from s
    ), z as (
      select f.i, f.patah, f.nl, f.c, f.sah and f.jual as jual, f.sah and f.vb as vb, f.sah and f.tb as tb,
        f.sah and f.lj and f.ok as lj, f.sah and f.ok and (f.vb or f.tb) as vt from f
    )
    select z.*, z.jual and not coalesce(bool_or(z.jual) over p5, false) as jb, z.vt and not coalesce(bool_or(z.vt) over p5, false) as vtb
    from z window p5 as (order by z.i rows between 5 preceding and 1 preceding) order by z.i
  loop
    if r.i <= 260 or r.i < m1 then continue; end if;
    if r.i = n and r.jb and r.nl >= 20e9 then s_ya := true; end if;
    if pos is not null then
      if r.jual and not sudah then sudah := true; if r.i = n then s_ya := true; end if; end if;
      if r.patah then pos := null; end if;
    elsif (r.vtb or r.lj) and r.nl >= 20e9 and r.c >= 100 and not r.patah then
      pos := r.i; sudah := false;
      if r.i = n then b_ya := true; b_sebab := case when r.vb then 'volume' when r.tb then 'tembus' else 'lanjut' end; end if;
    end if;
  end loop;
  if b_ya or s_ya then
    select x.peringkat into rk from public.kekuatan_harian x where x.kode = p_kode and x.tanggal = p_malam;
    insert into public.catatan_maju (versi, jenis, sisi, kode, sebab, tanggal_titik, harga_titik, tanggal_lahir, tutup_lahir, peringkat, nilai,
      di_watchlist, di_broker, terlambat)
    select versi_aturan, 'terkuat', x.sisi, p_kode, x.sebab, p_malam, x.batas, p_malam, c[n], rk, round(nil[n]::numeric), wl, br, p_terlambat
    from (values ('BUY', b_sebab, (select min(z) from unnest(l[n-9:n]) z), b_ya),
                 ('SELL', null, (select max(z) from unnest(h[n-3:n]) z), s_ya)) x(sisi, sebab, batas, ya)
    where x.ya
    on conflict do nothing;
    get diagnostics jml = row_count; baru := baru + jml;
  end if;
  return baru;
end $f$;

-- 6. Hasil 15 hari bursa dan pembanding ------------------------------------------------------------

create function public.cm_hasil(p_malam date) returns integer
language plpgsql set search_path = '' as $f$
declare awal date; jumlah integer;
begin
  select min(m.tanggal_lahir) - 60 into awal from public.catatan_maju m where m.status in ('menunggu','berjalan');
  if awal is null then return 0; end if;

  create temporary table _cm_bar on commit drop as
  select p.ticker as kode, p.trade_date as tgl, p.open_price::float8 as o, p.high_price::float8 as h, p.low_price::float8 as l, p.close_price::float8 as c,
    row_number() over w as rn,
    case when count(*) over w20 = 20 then avg(p.close_price::float8 * coalesce(p.volume, 0)) over w20 end as nilai,
    coalesce(abs(p.close_price::float8 / nullif(lag(p.close_price::float8) over w, 0) - 1) > 0.36, false) as lonjak
  from public.price_history p
  where p.trade_date between awal and p_malam and p.open_price > 0 and p.high_price is not null and p.low_price is not null and p.close_price > 0
    and p.ticker in (select w.ticker from public.watchlist w where w.is_active and w.ticker ~ '^[A-Z]{4}$'
                     union select m.kode from public.catatan_maju m where m.status in ('menunggu','berjalan'))
  window w as (partition by p.ticker order by p.trade_date), w20 as (partition by p.ticker order by p.trade_date rows 19 preceding);
  create unique index on _cm_bar (kode, rn);
  create index on _cm_bar (tgl);
  analyze _cm_bar;

  with buka as (
    select m.id, m.kode, m.sisi = 'BUY' as buy, m.harga_titik, m.tutup_lahir, m.tanggal_lahir, b.rn,
      -- Harga lama disesuaikan sesudah dicatat (stock split): geser batasnya juga.
      case when abs(b.c / m.tutup_lahir::float8 - 1) > 0.05 then round((b.c / m.tutup_lahir::float8)::numeric, 6) else 1 end as faktor
    from public.catatan_maju m left join pg_temp._cm_bar b on b.kode = m.kode and b.tgl = m.tanggal_lahir
    where m.status in ('menunggu','berjalan')
  ), jalan as (
    select k.id, x.rn - k.rn as ke, x.*, first_value(x.o) over (partition by k.id order by x.rn) as acu,
      k.harga_titik::float8 * k.faktor::float8 as btl, k.buy
    from buka k join pg_temp._cm_bar x on x.kode = k.kode and x.rn > k.rn and x.rn <= k.rn + 15
  ), kena as (
    select distinct on (j.id) j.id, j.tgl, case when (case when j.buy then j.l < j.btl else j.h > j.btl end) then 'batas' else 'target' end as hasil
    from jalan j
    where case when j.buy then j.l < j.btl or j.h >= 1.1::float8 * j.acu else j.h > j.btl or j.l <= 0.9::float8 * j.acu end
    order by j.id, j.ke
  ), ring as (
    select j.id, max(j.ke) as hari, bool_or(j.lonjak) as lonjak, min(j.acu) as acu, min(j.tgl) as tgl_acu, max(j.tgl) as tgl_akhir,
      max(j.c / j.acu - 1) filter (where j.ke = 5) as m1, max(j.c / j.acu - 1) filter (where j.ke = 10) as m2, max(j.c / j.acu - 1) filter (where j.ke = 15) as m3
    from jalan j group by j.id
  )
  update public.catatan_maju m set
    faktor_harga = k.faktor, hari = coalesce(r.hari, 0), harga_acuan = r.acu, tanggal_acuan = r.tgl_acu,
    minggu1 = round((r.m1 * 100)::numeric, 2), minggu2 = round((r.m2 * 100)::numeric, 2), minggu3 = round((r.m3 * 100)::numeric, 2),
    hasil = case when z.hasil is not null then z.hasil when r.hari = 15 then 'tidak' end,
    tanggal_hasil = coalesce(z.tgl, case when r.hari = 15 then r.tgl_akhir end),
    status = case when k.rn is null or r.lonjak or (coalesce(r.hari, 0) < 15 and coalesce(r.tgl_akhir, k.tanggal_lahir) < p_malam - 45) then 'dihentikan'
                  when r.hari = 15 then 'selesai' when r.hari > 0 then 'berjalan' else 'menunggu' end,
    diperbarui = now()
  from buka k left join ring r on r.id = k.id left join kena z on z.id = k.id
  where m.id = k.id;
  get diagnostics jumlah = row_count;

  -- Pembanding: saham lain bernilai >= Rp5 M pada tanggal lahir yang sama, jarak batas dari tutup dibuat sama.
  with s as (
    select m.id, m.kode, m.sisi = 'BUY' as buy, m.tanggal_lahir, m.harga_titik::float8 / m.tutup_lahir::float8 as jarak
    from public.catatan_maju m where m.status = 'selesai' and m.banding_jumlah is null
  ), lain as (
    select s.id, s.buy, b.kode, b.rn, b.c * s.jarak as btl
    from s join pg_temp._cm_bar b on b.tgl = s.tanggal_lahir and b.kode <> s.kode and b.nilai >= 5e9
    join public.watchlist w on w.ticker = b.kode and w.is_active
    group by 1, 2, 3, 4, 5
  ), jalan as (
    select y.id, y.kode, y.buy, y.btl, x.rn - y.rn as ke, x.h, x.l, x.c, x.lonjak, first_value(x.o) over (partition by y.id, y.kode order by x.rn) as acu
    from lain y join pg_temp._cm_bar x on x.kode = y.kode and x.rn > y.rn and x.rn <= y.rn + 15
  ), satu as (
    select j.id, j.kode, max(j.c / j.acu - 1) filter (where j.ke = 15) as m3,
      min(j.ke) filter (where case when j.buy then j.l < j.btl else j.h > j.btl end) as kb,
      min(j.ke) filter (where case when j.buy then j.h >= 1.1::float8 * j.acu else j.l <= 0.9::float8 * j.acu end) as kt
    from jalan j group by j.id, j.kode having count(*) = 15 and not bool_or(j.lonjak)
  ), g as (
    select x.id, count(*) as n, avg(case when x.kt < coalesce(x.kb, 99) then 1.0 else 0 end) as target,
      avg(case when x.kb <= coalesce(x.kt, 99) then 1.0 else 0 end) as batas, percentile_cont(0.5) within group (order by x.m3) as med
    from satu x group by x.id
  )
  update public.catatan_maju m set banding_jumlah = coalesce(g.n, 0), banding_target = round(g.target, 4), banding_batas = round(g.batas, 4),
    banding_median = round((g.med * 100)::numeric, 2)
  from s left join g on g.id = s.id where m.id = s.id;

  drop table pg_temp._cm_bar;
  return jumlah;
end $f$;

-- 7. Pekerjaan tiap malam --------------------------------------------------------------------------
-- p_malam hanya untuk uji atau perbaikan: menghitung seolah-olah malam itu. Terjadwal tanpa isian.

create function public.isi_catatan_maju(p_malam date default null) returns integer
language plpgsql set search_path = '' as $f$
declare
  aktif text[]; hari_ini date; malam date; hari date; kd text; kalender date[]; total integer := 0; terakhir date; pernah date; lewat boolean; sudah boolean;
  rusak text[] := '{}'; belum text[];
begin
  if not pg_try_advisory_xact_lock(hashtext('isi_catatan_maju')) then return 0; end if;
  hari_ini := coalesce(p_malam, (now() at time zone 'Asia/Jakarta')::date);
  select array_agg(distinct w.ticker order by w.ticker) into aktif from public.watchlist w where w.is_active and w.ticker ~ '^[A-Z]{4}$';
  -- Hari bursa = tanggal yang harganya sudah masuk untuk paling sedikit separuh saham aktif.
  select array_agg(x.trade_date order by x.trade_date) into kalender from (
    select p.trade_date from public.price_history p
    where p.ticker = any(aktif) and p.trade_date > hari_ini - 45 and p.trade_date <= hari_ini and p.close_price is not null
    group by 1 having count(*) * 2 >= cardinality(aktif)) x;
  if kalender is null then return 0; end if;
  malam := kalender[cardinality(kalender)];
  -- Dicatat sesudah pasar berikutnya buka = terlambat.
  lewat := p_malam is null and now() at time zone 'Asia/Jakarta' >= (malam + 1) + time '09:00';
  select max(x.tanggal) into pernah from public.catatan_maju_malam x;

  delete from public.calon_harian;
  foreach kd in array aktif loop
    begin
      sudah := false;
      select s.sampai into terakhir from public.catatan_maju_saham s where s.kode = kd;
      if not found then
        -- Pertama kali, atau saham baru: catatannya dimulai malam berikutnya.
        perform public.cm_saham(kd, malam, true, false, false);
        insert into public.catatan_maju_saham values (kd, malam);
        continue;
      end if;
      -- Malam yang terlewat dikejar satu per satu, paling banyak 5, memakai harga sampai malam itu saja.
      for hari in
        select z.trade_date from (
          select p.trade_date from public.price_history p
          where p.ticker = kd and p.trade_date > terakhir and p.trade_date = any(kalender) and p.close_price is not null
          order by 1 desc limit 5) z order by 1
      loop
        total := total + public.cm_saham(kd, hari, hari = malam, true, hari < malam or lewat);
        update public.catatan_maju_saham s set sampai = hari where s.kode = kd;
        sudah := hari = malam;
      end loop;
      -- Dijalankan ulang pada malam yang sama: hanya calonnya yang ditulis lagi.
      if not sudah then perform public.cm_saham(kd, malam, true, false, false); end if;
    exception when others then
      rusak := rusak || kd; raise warning 'catatan maju % gagal: %', kd, sqlerrm;
    end;
  end loop;
  perform public.cm_hasil(malam);

  select coalesce(array_agg(x.kd order by x.kd), '{}') into belum from unnest(aktif) x(kd)
  where not exists (select 1 from public.price_history p where p.ticker = x.kd and p.trade_date = malam and p.close_price is not null);
  insert into public.catatan_maju_malam as t (tanggal, versi, terlambat, saham_aktif, belum_masuk, gagal, calon, baru)
  select x.tgl, 'bs-1', pernah is not null and (x.tgl < malam or lewat), cardinality(aktif), case when x.tgl = malam then belum else '{}' end, case when x.tgl = malam then rusak else '{}' end,
    case when x.tgl = malam then (select count(*) from public.calon_harian) else 0 end, 0
  from unnest(kalender) x(tgl) where x.tgl = malam or x.tgl > pernah
  on conflict (tanggal) do update set dihitung_pada = now(), saham_aktif = excluded.saham_aktif, belum_masuk = excluded.belum_masuk,
    gagal = excluded.gagal, calon = excluded.calon;
  update public.catatan_maju_malam t set baru = (select count(*) from public.catatan_maju m where m.tanggal_lahir = t.tanggal)
  where t.tanggal = any(kalender);
  return total;
end $f$;

-- 8. Ringkasan. Persen baru keluar setelah 30 catatan selesai --------------------------------------

create view public.v_catatan_maju_ringkas with (security_invoker = true) as
select versi, jenis, sisi, count(*) as tercatat, count(*) filter (where status = 'selesai') as selesai,
  count(*) filter (where status = 'dihentikan') as dihentikan, min(tanggal_lahir) as mulai,
  case when count(*) filter (where status = 'selesai') >= 30 then round(100.0 * count(*) filter (where status = 'selesai' and hasil = 'target') / count(*) filter (where status = 'selesai')) end as target,
  case when count(*) filter (where status = 'selesai') >= 30 then round(100.0 * count(*) filter (where status = 'selesai' and hasil = 'batas') / count(*) filter (where status = 'selesai')) end as batas,
  case when count(*) filter (where status = 'selesai') >= 30 then round(100.0 * count(*) filter (where status = 'selesai' and hasil = 'tidak') / count(*) filter (where status = 'selesai')) end as tidak,
  case when count(*) filter (where status = 'selesai') >= 30 then round((percentile_cont(0.5) within group (order by minggu3) filter (where status = 'selesai'))::numeric, 1) end as median,
  case when count(*) filter (where status = 'selesai') >= 30 then round(100 * avg(banding_target) filter (where status = 'selesai')) end as banding_target,
  case when count(*) filter (where status = 'selesai') >= 30 then round(100 * avg(banding_batas) filter (where status = 'selesai')) end as banding_batas,
  case when count(*) filter (where status = 'selesai') >= 30 then round(100 * avg(1 - banding_target - banding_batas) filter (where status = 'selesai')) end as banding_tidak,
  case when count(*) filter (where status = 'selesai') >= 30 then round((percentile_cont(0.5) within group (order by banding_median) filter (where status = 'selesai'))::numeric, 1) end as banding_median
from public.catatan_maju group by versi, jenis, sisi;

create view public.v_catatan_maju_ketepatan with (security_invoker = true) as
select m.versi, x.angka, case when x.p <= 35 then 1 when x.p <= 50 then 2 when x.p <= 65 then 3 else 4 end as kelompok, count(*) as jumlah,
  case when count(*) >= 30 then round(avg(x.p)) end as ditulis,
  case when count(*) >= 30 then round(100.0 * count(*) filter (where m.status_titik = 'pasti') / count(*)) end as nyata
from public.catatan_maju m cross join lateral (values ('saham', m.persen_awal), ('gabungan', m.gabungan_awal)) x(angka, p)
where m.jenis = 'titik_balik' and m.status_titik in ('pasti','gugur') and x.p is not null
group by 1, 2, 3;
comment on view public.v_catatan_maju_ketepatan is 'kelompok 1 = sampai 35%, 2 = 36-50%, 3 = 51-65%, 4 = di atas 65%, menurut angkanya masing-masing.';

revoke all on public.v_catatan_maju_ringkas, public.v_catatan_maju_ketepatan from anon, authenticated;
grant select on public.v_catatan_maju_ringkas, public.v_catatan_maju_ketepatan to authenticated;

revoke all on function public.jaga_catatan_maju() from public, anon, authenticated;
revoke all on function public.cm_indikator(float8[], float8[], float8[]) from public, anon, authenticated;
revoke all on function public.cm_potensi(boolean, integer, float8, float8, integer, integer[], float8[], float8[], integer[]) from public, anon, authenticated;
revoke all on function public.cm_saham(text, date, boolean, boolean, boolean) from public, anon, authenticated;
revoke all on function public.cm_hasil(date) from public, anon, authenticated;
revoke all on function public.isi_catatan_maju(date) from public, anon, authenticated;

-- Isi calon malam terakhir. Catatan maju sendiri mulai malam berikutnya.
select public.isi_catatan_maju();

-- 21.42 WIB hari kerja, sesudah 'kekuatan-harian' (21.38).
select cron.schedule('catatan-maju', '42 14 * * 1-5', 'select public.isi_catatan_maju();');

commit;

-- Verifikasi (baca-saja):
--   select * from public.catatan_maju_malam order by tanggal desc limit 5;
--   select sisi, count(*), max(tanggal) from public.calon_harian group by 1;
--   select jenis, sisi, status, count(*) from public.catatan_maju group by 1, 2, 3;
--
-- Pembatalan (menghapus seluruh catatan maju yang sudah terkumpul):
--   select cron.unschedule('catatan-maju');
--   drop view public.v_catatan_maju_ringkas, public.v_catatan_maju_ketepatan;
--   drop function public.isi_catatan_maju(date), public.cm_hasil(date), public.cm_saham(text, date, boolean, boolean, boolean),
--     public.cm_potensi(boolean, integer, float8, float8, integer, integer[], float8[], float8[], integer[]), public.cm_indikator(float8[], float8[], float8[]);
--   drop table public.calon_harian, public.catatan_maju, public.catatan_maju_malam, public.catatan_maju_saham;
--   drop function public.jaga_catatan_maju();
