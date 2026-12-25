\set ON_ERROR_STOP off
\set VERBOSITY terse
\set A '''aaaaaaaa-0000-0000-0000-000000000001'''
\set B '''bbbbbbbb-0000-0000-0000-000000000002'''
set role authenticated; set request.jwt.sub='aaaaaaaa-0000-0000-0000-000000000001';
\echo 1 buat chat, tanya
insert into chat_hp(kode) values('BBCA') returning id \gset c_
insert into chat_hp_pesan(chat_id,pertanyaan) values(:'c_id','halo') returning id \gset p_
\echo 2 GAGAL: aktif kedua di chat sama
insert into chat_hp_pesan(chat_id,pertanyaan) values(:'c_id','dua');
\echo 3 GAGAL: kode salah / kosong / user_id diisi sendiri / status diisi sendiri
insert into chat_hp(kode) values('bbca');
insert into chat_hp_pesan(chat_id,pertanyaan) values(:'c_id','   ');
insert into chat_hp(kode,user_id) values('BBCA','bbbbbbbb-0000-0000-0000-000000000002');
insert into chat_hp_pesan(chat_id,pertanyaan,status) values(:'c_id','x','selesai');
\echo 4 GAGAL: loncat antre-selesai
update chat_hp_pesan set status='selesai' where id=:'p_id';
\echo 5 hapus pertanyaan antre: DELETE 0
delete from chat_hp_pesan where id=:'p_id';
\echo 6 ambil (UPDATE 1), ambil lagi (0), lapor, selesai, lapor setelah selesai (0)
update chat_hp_pesan set status='berjalan',tahap='ambil_data' where id=:'p_id' and status='antre';
update chat_hp_pesan set status='berjalan' where id=:'p_id' and status='antre';
update chat_hp_pesan set tahap='menulis',jawaban='BBCA' where id=:'p_id' and status='berjalan';
update chat_hp_pesan set status='selesai',jawaban='BBCA tutup',tanggal_acuan='2026-12-23',perlu_dicek='{}' where id=:'p_id' and status='berjalan';
update chat_hp_pesan set jawaban='ubah' where id=:'p_id';
select status,jawaban,mulai is not null m,kabar is not null k,selesai is not null s,perlu_dicek from chat_hp_pesan;
\echo 7 hentikan
insert into chat_hp_pesan(chat_id,pertanyaan) values(:'c_id','tiga') returning id \gset q_
update chat_hp_pesan set status='berjalan' where id=:'q_id';
update chat_hp_pesan set status='dihentikan' where id=:'q_id' and status='berjalan';
\echo 8 pengguna B: 0 baris, tulis ke chat A gagal, hapus 0
set request.jwt.sub='bbbbbbbb-0000-0000-0000-000000000002';
select count(*) from chat_hp_pesan; 
insert into chat_hp_pesan(chat_id,pertanyaan) values(:'c_id','nyusup');
delete from chat_hp where id=:'c_id';
\echo 9 anon ditolak
set role anon; select count(*) from chat_hp;
\echo 10 fungsi penyapu ditolak
set role authenticated; select sapu_chat_hp();
\echo 11 batas 50
set request.jwt.sub='aaaaaaaa-0000-0000-0000-000000000001';
do $$ declare c uuid; n int:=0; begin for i in 1..60 loop begin insert into public.chat_hp(kode) values('*') returning id into c; insert into public.chat_hp_pesan(chat_id,pertanyaan) values(c,'q'); n:=n+1; exception when others then raise notice 'berhenti setelah % (+2 sebelumnya): % %',n,sqlstate,sqlerrm; exit; end; end loop; end $$;
\echo 12 penyapu
reset role;
alter table chat_hp_pesan disable trigger chat_hp_pesan_peralihan;
create temp table t as select id,chat_id,row_number() over(order by id) n from chat_hp_pesan where status='antre';
update chat_hp_pesan p set dibuat=now()-interval '13 hours' from t where t.id=p.id and n=1;
update chat_hp_pesan p set status='berjalan',mulai=now()-interval '6 min',kabar=now()-interval '6 min' from t where t.id=p.id and n=2;
update chat_hp_pesan p set status='berjalan',mulai=now()-interval '9 min',kabar=now()-interval '1 min' from t where t.id=p.id and n=3;
update chat_hp_pesan p set status='selesai',dibuat=now()-interval '31 days' from t where t.id=p.id and n in(4,5);
update chat_hp c set dibuat=now()-interval '40 days' from t where t.chat_id=c.id and n in(4,6);
update chat_hp_pesan p set status='batal' from t where t.id=p.id and n=7;
update chat_hp c set dibuat=now()-interval '2 days' from t where t.chat_id=c.id and n=7;
alter table chat_hp_pesan enable trigger chat_hp_pesan_peralihan;
select sapu_chat_hp();
select n, p.status, p.alasan, c.id is not null chat_ada from t left join chat_hp_pesan p on p.id=t.id left join chat_hp c on c.id=t.chat_id where n<=7 order by n;
\echo 13 hapus chat oleh pemilik: pesan ikut
set role authenticated;
delete from chat_hp where id=:'c_id'; select count(*) from chat_hp_pesan where chat_id=:'c_id';
\echo 14 hak tabel
reset role;
select table_name,grantee,string_agg(privilege_type,',' order by privilege_type) from information_schema.table_privileges where table_name like 'chat_hp%' and grantee in('anon','authenticated') group by 1,2 order by 1,2;
\echo 15 gambar
\i :SQL27
set role authenticated;
insert into storage.objects(bucket_id,name) values('chat-hp-gambar','aaaaaaaa-0000-0000-0000-000000000001/x.png');
insert into storage.objects(bucket_id,name) values('chat-hp-gambar','bbbbbbbb-0000-0000-0000-000000000002/x.png');
insert into storage.objects(bucket_id,name) values('chat-hp-gambar','x.png');
delete from chat_hp_pesan where status in('gagal','kedaluwarsa');
insert into chat_hp(kode) values('*') returning id \gset d_
reset role; delete from chat_hp_pesan where status='antre'; set role authenticated;
insert into chat_hp_pesan(chat_id,pertanyaan,gambar) values(:'d_id','g','11111111-1111-1111-1111-111111111111.png');
insert into chat_hp_pesan(chat_id,pertanyaan,gambar,sertakan_data) values(:'d_id','g','../x.png',false);
insert into chat_hp_pesan(chat_id,pertanyaan,gambar,sertakan_data) values(:'d_id','g','11111111-1111-1111-1111-111111111111.png',false);
