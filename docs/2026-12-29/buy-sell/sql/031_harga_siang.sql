-- 031_harga_siang.sql: pencatat harga siang (delay).
-- Disetujui Ikhsan 29 Des 2026 11.45 WIB, diterapkan 11.46 WIB (migrasi 031_harga_siang; job 33 dan 34). Aditif: price_history, watchlist, dan job lama tidak disentuh.
--
-- Cara kerja (jam WIB, hari kerja):
--   tiap 12 menit (menit 00, 12, 24, 36, 48) minta_harga_siang() mengirim satu permintaan Yahoo per saham watchlist aktif;
--   satu menit sesudahnya olah_harga_siang() membaca jawabannya dan menyimpan harga hari ini.
-- Sesi: 09.12 sampai 12.12 (sesi 1) dan 13.36 sampai 16.36 (sesi 2). Harga Yahoo sendiri terlambat sekitar 10 sampai 15 menit.
-- Jumat: sesi 1 selesai 11.30 dan sesi 2 mulai 14.00; putaran yang tidak membawa harga baru tidak menulis potret.

-- 1. Harga terakhir per saham. tanggal < hari ini berarti belum ada transaksi yang tercatat hari ini.
create table public.harga_siang (
  kode text primary key,
  tanggal date not null,
  waktu_harga timestamptz not null,          -- waktu harga menurut sumber, bukan waktu diambil
  buka numeric not null check (buka > 0),
  tinggi numeric not null,
  rendah numeric not null check (rendah > 0),
  harga numeric not null check (harga > 0),
  volume bigint not null check (volume >= 0), -- lembar, sejak pembukaan
  tutup_kemarin numeric,                      -- close price_history terakhir sebelum tanggal
  persen numeric,                             -- perubahan dari tutup_kemarin, dalam persen
  janggal boolean not null default false,     -- lonjakan di luar batas wajar bursa: jangan dipakai untuk tanda atau alarm
  diambil timestamptz not null,
  check (rendah <= least(buka, harga) and tinggi >= greatest(buka, harga))
);
comment on table public.harga_siang is 'Harga hari berjalan yang terlambat (Yahoo). Bukan harga resmi penutupan; penutupan tetap price_history.';

-- 2. Potret per putaran, disimpan 60 hari, untuk menguji tanda siang.
create table public.harga_siang_potret (
  kode text not null, waktu_harga timestamptz not null,
  tinggi numeric not null, rendah numeric not null, harga numeric not null, volume bigint not null,
  primary key (kode, waktu_harga)
);

-- 3. Catatan tiap putaran, dipakai app untuk lima status data.
create table public.harga_siang_putaran (
  id bigint generated always as identity primary key,
  dikirim timestamptz not null default now(),
  diolah timestamptz,
  diminta int not null, berhasil int, hari_ini int, gagal int,
  belum text[] not null default '{}'          -- saham tanpa harga hari ini pada putaran ini
);

-- 4. Nomor permintaan pg_net. Hanya untuk server.
create table public.harga_siang_permintaan (
  id bigint primary key, putaran bigint not null references public.harga_siang_putaran(id) on delete cascade, kode text not null
);
create index on public.harga_siang_permintaan (putaran);

alter table public.harga_siang enable row level security;
alter table public.harga_siang_potret enable row level security;
alter table public.harga_siang_putaran enable row level security;
alter table public.harga_siang_permintaan enable row level security;
create policy baca on public.harga_siang for select to authenticated using (true);
create policy baca on public.harga_siang_potret for select to authenticated using (true);
create policy baca on public.harga_siang_putaran for select to authenticated using (true);
revoke all on public.harga_siang, public.harga_siang_potret, public.harga_siang_putaran, public.harga_siang_permintaan from anon, authenticated;
grant select on public.harga_siang, public.harga_siang_potret, public.harga_siang_putaran to authenticated;

-- 5. Kirim permintaan. p_saat hanya untuk uji.
create function public.minta_harga_siang(p_saat timestamptz default now()) returns integer
language plpgsql security definer set search_path = '' as $$
declare w timestamp := p_saat at time zone 'Asia/Jakarta'; p bigint; k text; n int := 0;
begin
  if extract(isodow from w) > 5
     or not (w::time between '09:10' and '12:15' or w::time between '13:34' and '16:40') then return 0; end if;
  -- Hari libur: tiga putaran pertama selesai diolah dan tidak satu pun saham punya harga hari ini.
  if (select count(*) >= 3 and coalesce(max(hari_ini), 0) = 0 from public.harga_siang_putaran
      where diolah is not null and berhasil > 0 and (dikirim at time zone 'Asia/Jakarta')::date = w::date) then return 0; end if;
  insert into public.harga_siang_putaran (dikirim, diminta) values (p_saat, 0) returning id into p;
  for k in select distinct ticker from public.watchlist where is_active and ticker ~ '^[A-Z0-9]{4,6}$' order by 1 loop
    insert into public.harga_siang_permintaan (id, putaran, kode)
    values (net.http_get(url := 'https://query1.finance.yahoo.com/v8/finance/chart/' || k || '.JK?range=1d&interval=1d',
                         timeout_milliseconds := 20000), p, k);
    n := n + 1;
  end loop;
  update public.harga_siang_putaran set diminta = n where id = p;
  return n;
end $$;

-- 6. Baca jawaban putaran yang belum diolah.
create function public.olah_harga_siang(p_saat timestamptz default now()) returns integer
language plpgsql security definer set search_path = '' as $$
declare p record; r record; j jsonb; q jsonb; d date := (p_saat at time zone 'Asia/Jakarta')::date;
  t timestamptz; o numeric; h numeric; l numeric; c numeric; v bigint; pc numeric; ok int; hr int; gg int; b text[]; total int := 0;
begin
  for p in select * from public.harga_siang_putaran where diolah is null and dikirim <= p_saat order by id loop
    ok := 0; hr := 0; gg := 0; b := '{}';
    for r in select m.kode, s.status_code, s.content from public.harga_siang_permintaan m
             left join net._http_response s on s.id = m.id where m.putaran = p.id order by m.kode loop
      begin
        if r.status_code is distinct from 200 then raise exception 'status %', r.status_code; end if;
        j := r.content::jsonb #> '{chart,result,0}';
        if j #>> '{meta,symbol}' is distinct from r.kode || '.JK' or j #>> '{meta,currency}' is distinct from 'IDR' then
          raise exception 'simbol lain'; end if;
        t := to_timestamp((j #>> '{meta,regularMarketTime}')::bigint);
        ok := ok + 1;
        -- Belum ada transaksi hari ini: jawabannya masih bar hari bursa sebelumnya.
        if (t at time zone 'Asia/Jakarta')::date <> d or t > p_saat + interval '2 minutes' then b := b || r.kode; continue; end if;
        q := j #> '{indicators,quote,0}';
        o := (q #>> '{open,0}')::numeric; h := (q #>> '{high,0}')::numeric; l := (q #>> '{low,0}')::numeric;
        c := (q #>> '{close,0}')::numeric; v := coalesce((q #>> '{volume,0}')::numeric::bigint, 0);
        if o is null or h is null or l is null or c is null then b := b || r.kode; continue; end if;
        select close_price into pc from public.price_history where ticker = r.kode and trade_date < d and close_price > 0
          order by trade_date desc limit 1;
        insert into public.harga_siang as z values (r.kode, d, t, o, h, l, c, v, pc, round((c / nullif(pc, 0) - 1) * 100, 2),
          -- Batas auto reject bursa paling lebar 35%; saham di bawah Rp50 bergerak per rupiah, jadi dilewati.
          coalesce(pc >= 50 and (h > pc * 1.36 or l < pc * 0.64), false), p_saat)
        on conflict (kode) do update set tanggal = excluded.tanggal, waktu_harga = excluded.waktu_harga, buka = excluded.buka,
          tinggi = excluded.tinggi, rendah = excluded.rendah, harga = excluded.harga, volume = excluded.volume,
          tutup_kemarin = excluded.tutup_kemarin, persen = excluded.persen, janggal = excluded.janggal, diambil = excluded.diambil
          where excluded.waktu_harga >= z.waktu_harga;
        insert into public.harga_siang_potret values (r.kode, t, h, l, c, v) on conflict do nothing;
        hr := hr + 1;
      exception when others then gg := gg + 1; b := b || r.kode;
      end;
    end loop;
    update public.harga_siang_putaran set diolah = p_saat, berhasil = ok, hari_ini = hr, gagal = gg, belum = b where id = p.id;
    delete from public.harga_siang_permintaan where putaran = p.id;
    total := total + hr;
  end loop;
  delete from public.harga_siang_potret where waktu_harga < p_saat - interval '60 days';
  delete from public.harga_siang_putaran where dikirim < p_saat - interval '60 days';
  return total;
end $$;

revoke all on function public.minta_harga_siang(timestamptz), public.olah_harga_siang(timestamptz) from public, anon, authenticated;

-- 7. Jadwal (UTC; 02 sampai 09 UTC = 09 sampai 16 WIB). Di luar jam bursa fungsinya langsung selesai.
select cron.schedule('harga-siang-minta', '*/12 2-9 * * 1-5', 'select public.minta_harga_siang();');
select cron.schedule('harga-siang-olah', '1-59/12 2-9 * * 1-5', 'select public.olah_harga_siang();');

-- Verifikasi (baca-saja), sesudah satu putaran di jam bursa:
--   select * from public.harga_siang_putaran order by id desc limit 3;
--   select count(*), max(waktu_harga), max(diambil - waktu_harga) from public.harga_siang where tanggal = (now() at time zone 'Asia/Jakarta')::date;
-- Membatalkan:
--   select cron.unschedule('harga-siang-minta'); select cron.unschedule('harga-siang-olah');
--   drop function public.minta_harga_siang(timestamptz); drop function public.olah_harga_siang(timestamptz);
--   drop table public.harga_siang_permintaan, public.harga_siang_putaran, public.harga_siang_potret, public.harga_siang;
