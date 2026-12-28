-- 028_watchlist_pilihan.sql
-- STATUS: disetujui Ikhsan 27 Des 2026 21.33 WIB, SUDAH diterapkan ke Supabase 27 Des 2026. Jangan dijalankan lagi.
-- Nomor 028 diambil dari catatan proyek (027 = gambar chat HP). Cek dulu nomor terakhir di sql/ laptop.
--
-- Tiga daftar dari satu tabel:
--   Semua saham : is_active = true            (arti lama, tidak berubah; semua cron tetap memakai ini)
--   Watchlist   : is_active dan pilihan       (kolom baru, saham pilihan Ikhsan)
--   Broker      : is_active dan broker_collect (sudah ada; sekarang batas 10 dijaga database juga)
-- pilihan dan broker_collect tidak saling bergantung.
--
-- Mengubah tabel lama hanya dengan MENAMBAH kolom ber-default, sama seperti broker_collect (22 Nov 2026).
-- App versi lama tetap jalan: ia menyebut kolomnya satu per satu dan tidak mengirim pilihan.

begin;

alter table public.watchlist add column pilihan boolean not null default false;

comment on column public.watchlist.pilihan is
  'Watchlist: saham pilihan pengguna dari semua saham. Tidak memengaruhi cron mana pun.';
comment on column public.watchlist.is_active is
  'Semua saham yang datanya diambil. Semua cron harga, sinyal, berita, dan fundamental memakai ini.';

create function public.jaga_batas_broker()
returns trigger
language plpgsql
set search_path = ''
as $f$
declare
  jumlah integer;
begin
  if not (new.is_active and new.broker_collect) then return new; end if;
  -- Dua penulisan bersamaan milik satu pengguna harus antre, supaya tidak lolos menjadi 11.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('batas_broker' || new.user_id::text, 0));
  select count(*) into jumlah from public.watchlist w
  where w.user_id = new.user_id and w.is_active and w.broker_collect and w.id <> new.id;
  if jumlah >= 10 then
    raise exception 'Batas 10 saham broker sudah tercapai.' using errcode = 'check_violation';
  end if;
  return new;
end;
$f$;
revoke all on function public.jaga_batas_broker() from public, anon, authenticated;

create trigger watchlist_batas_broker
  before insert or update of is_active, broker_collect, user_id on public.watchlist
  for each row execute function public.jaga_batas_broker();

-- Isi awal Watchlist: 39 saham dari tangkapan layar Ikhsan, 27 Des 2026 17.30 WIB.
do $$
declare n integer;
begin
  update public.watchlist set pilihan = true
  where is_active and ticker = any (string_to_array(
    'ARCI BAIK BIPI BNBR BRMS BRPT BULL BUMI BUVA CDIA COCO COIN CSMI CUAN DATA DEWA DOOH DWGL ELTY FOLK '
    'GTSI HRTA HUMI INET INPC IRSX JGLE KETR KIJA MINA NCKL NETV OASA PACK PADA PPRE PPRI SOCI WIFI', ' '));
  get diagnostics n = row_count;
  if n <> 39 then raise exception 'Isi awal seharusnya 39 baris, ternyata %', n; end if;
end $$;

commit;

-- Verifikasi (baca-saja). Harapan pada 27 Des 2026: 154, 39, 7.
--   select count(*) filter (where is_active), count(*) filter (where is_active and pilihan),
--          count(*) filter (where is_active and broker_collect) from public.watchlist;
--   select tgname from pg_trigger where tgrelid = 'public.watchlist'::regclass and not tgisinternal;
--
-- Pembatalan (pilihan Watchlist ikut hilang):
--   drop trigger watchlist_batas_broker on public.watchlist;
--   drop function public.jaga_batas_broker();
--   alter table public.watchlist drop column pilihan;
