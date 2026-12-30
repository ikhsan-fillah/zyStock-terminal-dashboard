-- 026_chat_hp.sql
-- Status: DRAF 25 Des 2026. BELUM disetujui dan BELUM diterapkan. Jangan dijalankan sebelum
-- Ikhsan menyetujui berkas ini secara khusus.
--
-- Chat Claude dari HP lewat laptop. HP menambah pertanyaan; app desktop yang terbuka
-- mengambilnya, menjalankan claude.exe dengan alur chat yang sudah ada, lalu menulis jawaban
-- sedikit demi sedikit ke baris yang sama. Pola sama dengan 020_permintaan_laptop.sql.
--
-- Putusan Ikhsan 25 Des 2026: lewat antrean Supabase ke laptop (13.09 WIB); tersimpan 30 hari
-- lalu terhapus otomatis dan bisa dihapus manual (13.21 WIB).
--
-- Aditif: dua tabel baru, tiga fungsi, satu job pg_cron, satu tabel masuk publikasi Realtime.
-- Tidak mengubah tabel, kolom, data, atau policy lama.
--
-- PERHATIAN (aturan b dan c CLAUDE.md dasbor): berkas ini memberi pengguna login hak
--   (1) MENAMBAH chat dan pertanyaan miliknya,
--   (2) MENGUBAH status, tahap, dan isi jawaban miliknya selama belum berakhir,
--   (3) MENGHAPUS chat miliknya (pertanyaannya ikut terhapus) dan pertanyaan yang tidak terjawab.
-- HP dan desktop memakai login yang sama, jadi database tidak bisa membedakan keduanya.
--
-- Angka USULAN: 50 pertanyaan per hari WIB; antre kedaluwarsa 12 jam; berjalan dianggap terputus
-- setelah 5 menit tanpa kabar (batas waktu jawaban di app 3 menit).

begin;

-- ---------------------------------------------------------------------
-- 1. Tabel
-- ---------------------------------------------------------------------
create table public.chat_hp (
  -- Id ini juga dipakai app desktop sebagai id chat di riwayat laptop.
  id      uuid        primary key default gen_random_uuid(),
  user_id uuid        not null default auth.uid() references auth.users (id) on delete cascade,
  -- '*' = Umum, '^JKSE' = IHSG, selain itu kode saham. Sama dengan kode chat di app.
  kode    text        not null check (kode = '*' or kode = '^JKSE' or kode ~ '^[A-Z]{4}$'),
  dibuat  timestamptz not null default now(),
  unique (id, user_id)
);

create index chat_hp_user_dibuat on public.chat_hp (user_id, dibuat desc);

-- Satu baris = satu pertanyaan beserta jawabannya.
create table public.chat_hp_pesan (
  id            uuid        primary key default gen_random_uuid(),
  chat_id       uuid        not null,
  user_id       uuid        not null default auth.uid(),
  pertanyaan    text        not null
                check (char_length(btrim(pertanyaan)) > 0 and char_length(pertanyaan) <= 4000),
  status        text        not null default 'antre'
                check (status in ('antre', 'berjalan', 'selesai', 'dihentikan',
                                  'gagal', 'batal', 'kedaluwarsa')),
  tahap         text        check (tahap in ('ambil_data', 'berpikir', 'menulis')),
  -- Boleh terisi sebagian selama status masih berjalan. null = belum ada tulisan.
  jawaban       text        check (char_length(jawaban) <= 20000),
  tanggal_acuan date,
  -- null = tidak dicek; {} = semua angka ada di data app.
  perlu_dicek   text[],
  -- Nama PenyebabGagal di app; null = tidak dikenali atau bukan kegagalan.
  penyebab      text        check (penyebab in ('tidakada', 'login', 'kunci', 'langganan',
                                                'waktu', 'periksa', 'basi')),
  alasan        text        check (char_length(alasan) <= 300),
  dibuat        timestamptz not null default now(),
  mulai         timestamptz,
  kabar         timestamptz,
  selesai       timestamptz,
  -- Pertanyaan hanya bisa masuk ke chat milik pengguna yang sama.
  foreign key (chat_id, user_id) references public.chat_hp (id, user_id) on delete cascade
);

-- Satu pertanyaan aktif per chat.
create unique index chat_hp_pesan_satu_aktif
  on public.chat_hp_pesan (chat_id)
  where status in ('antre', 'berjalan');

create index chat_hp_pesan_user_dibuat on public.chat_hp_pesan (user_id, dibuat desc);
create index chat_hp_pesan_chat on public.chat_hp_pesan (chat_id, user_id);


-- ---------------------------------------------------------------------
-- 2. Batas pertanyaan per hari (hari menurut WIB)
-- ---------------------------------------------------------------------
create function public.batasi_chat_hp()
returns trigger
language plpgsql
set search_path = ''
as $fungsi$
declare
  batas    constant integer := 50;  -- USULAN
  terpakai integer;
begin
  perform pg_advisory_xact_lock(hashtext('chat_hp:' || new.user_id::text));

  select count(*) into terpakai
  from public.chat_hp_pesan p
  where p.user_id = new.user_id
    and p.dibuat >= date_trunc('day', now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta'
    and p.status not in ('batal', 'kedaluwarsa');

  if terpakai >= batas then
    raise exception 'batas harian % pertanyaan chat dari HP sudah tercapai', batas
      using errcode = 'P0001', hint = 'batas_harian';
  end if;

  return new;
end;
$fungsi$;

create trigger chat_hp_pesan_batas_harian
  before insert on public.chat_hp_pesan
  for each row execute function public.batasi_chat_hp();


-- ---------------------------------------------------------------------
-- 3. Peralihan status. Jam diisi server, bukan app, supaya jam HP atau laptop yang salah
--    tidak berpengaruh.
-- ---------------------------------------------------------------------
create function public.jaga_peralihan_chat_hp()
returns trigger
language plpgsql
set search_path = ''
as $fungsi$
begin
  if new.status is distinct from old.status and not (
       (old.status = 'antre'    and new.status in ('berjalan', 'batal', 'kedaluwarsa'))
    or (old.status = 'berjalan' and new.status in ('selesai', 'dihentikan', 'gagal', 'batal'))
  ) then
    raise exception 'peralihan status % -> % tidak diizinkan', old.status, new.status
      using errcode = 'P0001', hint = 'peralihan_status';
  end if;

  new.kabar := now();
  if old.status = 'antre' and new.status = 'berjalan' then
    new.mulai := now();
  elsif new.status is distinct from old.status then
    new.selesai := now();
  end if;

  return new;
end;
$fungsi$;

create trigger chat_hp_pesan_peralihan
  before update on public.chat_hp_pesan
  for each row execute function public.jaga_peralihan_chat_hp();


-- ---------------------------------------------------------------------
-- 4. Hak akses
-- ---------------------------------------------------------------------
alter table public.chat_hp       enable row level security;
alter table public.chat_hp_pesan enable row level security;

revoke all on public.chat_hp, public.chat_hp_pesan from anon, authenticated;

grant select, delete on public.chat_hp to authenticated;
grant insert (kode)  on public.chat_hp to authenticated;

grant select, delete               on public.chat_hp_pesan to authenticated;
grant insert (chat_id, pertanyaan) on public.chat_hp_pesan to authenticated;
grant update (status, tahap, jawaban, tanggal_acuan, perlu_dicek, penyebab, alasan)
  on public.chat_hp_pesan to authenticated;

grant select, insert, update, delete on public.chat_hp, public.chat_hp_pesan to service_role;

create policy chat_hp_baca_sendiri on public.chat_hp
  for select to authenticated using (user_id = (select auth.uid()));
create policy chat_hp_tambah_sendiri on public.chat_hp
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy chat_hp_hapus_sendiri on public.chat_hp
  for delete to authenticated using (user_id = (select auth.uid()));

create policy chat_hp_pesan_baca_sendiri on public.chat_hp_pesan
  for select to authenticated using (user_id = (select auth.uid()));
create policy chat_hp_pesan_tambah_sendiri on public.chat_hp_pesan
  for insert to authenticated
  with check (user_id = (select auth.uid()) and status = 'antre');
create policy chat_hp_pesan_ubah_sendiri on public.chat_hp_pesan
  for update to authenticated
  using      (user_id = (select auth.uid()) and status in ('antre', 'berjalan'))
  with check (user_id = (select auth.uid())
              and status in ('berjalan', 'selesai', 'dihentikan', 'gagal', 'batal'));
-- Satu pertanyaan hanya bisa dihapus bila tidak ada jawabannya (dipakai "Kirim ulang" dan "Hapus").
create policy chat_hp_pesan_hapus_gagal on public.chat_hp_pesan
  for delete to authenticated
  using (user_id = (select auth.uid()) and status in ('gagal', 'batal', 'kedaluwarsa'));


-- ---------------------------------------------------------------------
-- 5. Penyapu: menandai yang menggantung dan menghapus yang lewat 30 hari.
-- ---------------------------------------------------------------------
create function public.sapu_chat_hp()
returns void
language plpgsql
set search_path = ''
as $fungsi$
begin
  update public.chat_hp_pesan
     set status = 'kedaluwarsa', alasan = 'laptop tidak mengambil dalam 12 jam'
   where status = 'antre' and dibuat < now() - interval '12 hours';

  update public.chat_hp_pesan
     set status = 'gagal', alasan = 'terputus: tidak ada kabar dari laptop 5 menit'
   where status = 'berjalan' and coalesce(kabar, mulai, dibuat) < now() - interval '5 minutes';

  -- 30 hari sejak pertanyaan TERAKHIR di chat itu.
  delete from public.chat_hp c
   where c.dibuat < now() - interval '30 days'
     and not exists (select 1 from public.chat_hp_pesan p
                      where p.chat_id = c.id and p.dibuat >= now() - interval '30 days');

  -- Chat tanpa isi (kirim gagal di tengah, atau semua pertanyaannya dibatalkan).
  delete from public.chat_hp c
   where c.dibuat < now() - interval '1 day'
     and not exists (select 1 from public.chat_hp_pesan p
                      where p.chat_id = c.id and p.status <> 'batal');
end;
$fungsi$;

revoke execute on function public.sapu_chat_hp()           from public, anon, authenticated;
revoke execute on function public.batasi_chat_hp()         from public, anon, authenticated;
revoke execute on function public.jaga_peralihan_chat_hp() from public, anon, authenticated;

select cron.schedule('sapu-chat-hp', '*/5 * * * *', $cron$select public.sapu_chat_hp();$cron$);


-- ---------------------------------------------------------------------
-- 6. Realtime: membangunkan app desktop begitu ada pertanyaan (tetap dibatasi RLS).
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table public.chat_hp_pesan;

commit;

-- Verifikasi (hanya membaca), sesudah diterapkan:
--   select relname, relrowsecurity from pg_class where relname in ('chat_hp', 'chat_hp_pesan');
--   select tablename, policyname, cmd from pg_policies where tablename like 'chat_hp%' order by 1, 2;
--   select table_name, grantee, privilege_type from information_schema.table_privileges
--    where table_name like 'chat_hp%' and grantee in ('anon', 'authenticated') order by 1, 2, 3;
--   select jobname, schedule, active from cron.job where jobname = 'sapu-chat-hp';
--   select tablename from pg_publication_tables
--    where pubname = 'supabase_realtime' and tablename = 'chat_hp_pesan';
--
-- Pembatalan bila perlu (menghapus tabel baru beserta isinya):
-- begin;
-- select cron.unschedule('sapu-chat-hp');
-- drop table public.chat_hp_pesan;
-- drop table public.chat_hp;
-- drop function public.sapu_chat_hp();
-- drop function public.jaga_peralihan_chat_hp();
-- drop function public.batasi_chat_hp();
-- commit;
