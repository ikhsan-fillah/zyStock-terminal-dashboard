-- 027_chat_hp_gambar.sql
-- Status: DRAF 25 Des 2026. BELUM disetujui dan BELUM diterapkan. Butuh 026 lebih dulu, dan butuh
-- setuju tersendiri.
--
-- Gambar pada chat HP (artboard 41). HP mengunggah satu PNG ke bucket privat, app desktop
-- mengunduhnya lalu MENGHAPUS salinan di server. Bucket hanya tempat singgah.
--
-- Nama berkas: <user_id>/<uuid>.png. Kolom gambar menyimpan "<uuid>.png" saja.
-- Penyapu SQL tidak menghapus berkas Storage: penghapusan dilakukan app lewat Storage API
-- (aturan CG8 di batasan logika).

begin;

alter table public.chat_hp_pesan
  add column gambar text check (gambar ~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.png$'),
  -- null untuk pertanyaan tanpa gambar.
  add column sertakan_data boolean,
  add constraint chat_hp_pesan_gambar_lengkap check ((gambar is null) = (sertakan_data is null));

grant insert (gambar, sertakan_data) on public.chat_hp_pesan to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-hp-gambar', 'chat-hp-gambar', false, 4194304, array['image/png']);

create policy chat_hp_gambar_baca on storage.objects
  for select to authenticated
  using (bucket_id = 'chat-hp-gambar' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy chat_hp_gambar_tambah on storage.objects
  for insert to authenticated
  with check (bucket_id = 'chat-hp-gambar' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy chat_hp_gambar_hapus on storage.objects
  for delete to authenticated
  using (bucket_id = 'chat-hp-gambar' and (storage.foldername(name))[1] = (select auth.uid())::text);

commit;

-- Verifikasi (hanya membaca):
--   select id, public, file_size_limit, allowed_mime_types from storage.buckets where id = 'chat-hp-gambar';
--   select policyname, cmd from pg_policies where schemaname = 'storage' and policyname like 'chat_hp_gambar%';
--
-- Pembatalan: kosongkan dan hapus bucket lewat dashboard Storage, lalu:
-- begin;
-- drop policy chat_hp_gambar_baca on storage.objects;
-- drop policy chat_hp_gambar_tambah on storage.objects;
-- drop policy chat_hp_gambar_hapus on storage.objects;
-- alter table public.chat_hp_pesan drop constraint chat_hp_pesan_gambar_lengkap,
--   drop column gambar, drop column sertakan_data;
-- commit;
