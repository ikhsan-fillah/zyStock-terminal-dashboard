-- 035_ihsg_siang.sql
-- STATUS: DISETUJUI dan DITERAPKAN Ikhsan 29 Des 2026 (sekitar 16.12 WIB, SQL Editor). Jangan dijalankan lagi.
-- Pencatat harga siang (031 dan 032) hanya mengambil saham watchlist, jadi IHSG belum punya harga siang.
-- Berkas ini menambah ^JKSE ke tiap putaran. Tabel, jadwal, dan saham lain tidak berubah.
-- Hanya mengganti isi dua fungsi: minta_harga_siang (dari 032) dan olah_harga_siang (dari 031).

begin;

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
           where is_active and (semua or pilihan) and ticker ~ '^[A-Z0-9]{4,6}$'
           union select '^JKSE' order by 1 loop                                          -- IHSG ikut tiap putaran
    insert into public.harga_siang_permintaan (id, putaran, kode)
    values (net.http_get(url := 'https://query1.finance.yahoo.com/v8/finance/chart/' || case when k = '^JKSE' then '%5EJKSE' else k || '.JK' end || '?range=1d&interval=1d',
                         timeout_milliseconds := 20000), p, k);
    n := n + 1;
  end loop;
  update public.harga_siang_putaran set diminta = n where id = p;
  return n;
end $$;

create or replace function public.olah_harga_siang(p_saat timestamptz default now()) returns integer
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
        if j #>> '{meta,symbol}' is distinct from (case when r.kode = '^JKSE' then r.kode else r.kode || '.JK' end) or j #>> '{meta,currency}' is distinct from 'IDR' then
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

commit;

-- Verifikasi, sesudah satu putaran di jam bursa: select kode, harga, waktu_harga from public.harga_siang where kode = '^JKSE';
-- Pembatalan: jalankan lagi fungsi minta_harga_siang dari 032 dan olah_harga_siang dari 031,
--             lalu: delete from public.harga_siang where kode = '^JKSE'; delete from public.harga_siang_potret where kode = '^JKSE';
