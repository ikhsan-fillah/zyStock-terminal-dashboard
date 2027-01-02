-- 032_harga_siang_5_menit.sql: percepat pencatat harga siang (SQL 031). Disetujui Ikhsan 29 Des 2026 11.55 WIB dan diterapkan hari itu juga (migrasi 032_harga_siang_5_menit).
-- Saham Watchlist (pilihan) tiap 5 menit, semua saham aktif tiap 10 menit (permintaan Ikhsan 29 Des 11.54 WIB).
-- Sesi: 09.10 sampai 12.15 dan 13.40 sampai 16.35 WIB. Hanya tabel dan fungsi pencatat harga siang yang disentuh.
alter table public.harga_siang_putaran add column lingkup text not null default 'semua' check (lingkup in ('semua', 'watchlist'));

create or replace function public.minta_harga_siang(p_saat timestamptz default now()) returns integer
language plpgsql security definer set search_path = '' as $$
declare w timestamp := p_saat at time zone 'Asia/Jakarta'; p bigint; k text; n int := 0;
  semua boolean := extract(minute from w)::int % 10 = 0;
begin
  if extract(isodow from w) > 5
     or not (w::time between '09:09' and '12:16' or w::time between '13:39' and '16:36') then return 0; end if;
  -- Hari libur: enam putaran pertama (setengah jam) selesai diolah dan tidak satu pun saham punya harga hari ini.
  if (select count(*) >= 6 and coalesce(max(hari_ini), 0) = 0 from public.harga_siang_putaran
      where diolah is not null and berhasil > 0 and (dikirim at time zone 'Asia/Jakarta')::date = w::date) then return 0; end if;
  insert into public.harga_siang_putaran (dikirim, diminta, lingkup)
  values (p_saat, 0, case when semua then 'semua' else 'watchlist' end) returning id into p;
  for k in select distinct ticker from public.watchlist
           where is_active and (semua or pilihan) and ticker ~ '^[A-Z0-9]{4,6}$' order by 1 loop
    insert into public.harga_siang_permintaan (id, putaran, kode)
    values (net.http_get(url := 'https://query1.finance.yahoo.com/v8/finance/chart/' || k || '.JK?range=1d&interval=1d',
                         timeout_milliseconds := 20000), p, k);
    n := n + 1;
  end loop;
  update public.harga_siang_putaran set diminta = n where id = p;
  return n;
end $$;
revoke all on function public.minta_harga_siang(timestamptz) from public, anon, authenticated;

-- Nama job sama, jadi jadwal lama diganti, bukan ditambah.
select cron.schedule('harga-siang-minta', '*/5 2-9 * * 1-5', 'select public.minta_harga_siang();');
select cron.schedule('harga-siang-olah', '1-59/5 2-9 * * 1-5', 'select public.olah_harga_siang();');

-- Verifikasi: select jobname, schedule from cron.job where jobname like 'harga-siang%';
--             select lingkup, diminta, berhasil, gagal, dikirim from public.harga_siang_putaran order by id desc limit 4;
-- Membatalkan: jalankan lagi bagian 5 dan 7 dari 031_harga_siang.sql.
