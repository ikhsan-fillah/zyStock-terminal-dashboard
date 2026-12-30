# Uji 028 dan 029 di Postgres percobaan: impor data riset, bandingkan peringkat dengan pandas.
import sys;sys.path[:0]=["/tmp/pjb/paket"]
import pickle,subprocess,io,os,numpy as np,pandas as pd,semesta as S
P="/mnt/project-files/zystock/desktop/2026-12-27";q=lambda s,db="uji",ok=True:(lambda r:(r.stdout+r.stderr).strip())(subprocess.run(["psql","-h","/tmp/pguji","-p","5499","-U","postgres","-X","-q","-A","-t","-v","ON_ERROR_STOP=1",db],input=s,capture_output=True,text=True))
D=S.D;W=S.W;rows=[]
for t in S.ada:
    F=D[t];n=len(F["o"]);a=max(0,n-1000)
    for i in range(a,n):rows.append((t,str(F["tgl"][i])[:10],*(F[k][i]*F["f"][i] for k in"ohlc"),int(F["v"][i]/F["f"][i])))
open("/tmp/pjb/paket/ph.csv","w").write("\n".join(",".join(map(str,r)) for r in rows))
print(q("drop database if exists uji","postgres"),q("create database uji","postgres"))
print(q(f"""do $$ begin create role anon; exception when others then null; end $$;do $$ begin create role authenticated; exception when others then null; end $$;
create schema auth;create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('app.uid',true),'')::uuid$$;grant usage on schema auth to authenticated;
create schema cron;create function cron.schedule(a text,b text,c text) returns bigint language sql as $$select 1::bigint$$;
create table public.price_history(ticker text,trade_date date,open_price numeric,high_price numeric,low_price numeric,close_price numeric,volume bigint,primary key(ticker,trade_date));
\\copy public.price_history from '/tmp/pjb/paket/ph.csv' csv
create table public.watchlist(id uuid primary key default gen_random_uuid(),user_id uuid not null default auth.uid(),ticker text not null check(ticker=upper(ticker)),is_active boolean not null default true,note text,created_at timestamptz default now(),broker_collect boolean not null default false,unique(user_id,ticker));
alter table public.watchlist enable row level security;grant select,insert,update on public.watchlist to authenticated;
create policy a on public.watchlist for select to authenticated using(user_id=(select auth.uid()));create policy b on public.watchlist for insert to authenticated with check(user_id=(select auth.uid()));create policy c on public.watchlist for update to authenticated using(user_id=(select auth.uid())) with check(user_id=(select auth.uid()));
insert into public.watchlist(user_id,ticker,broker_collect) select '00000000-0000-0000-0000-000000000001',x,x=any(array['BBCA','CUAN','DOOH','MMIX','PACK','PTRO','PWON']) from unnest(string_to_array('{" ".join(W)}',' ')) x;"""))
print("028:",q(open(P+"/paket-watchlist/sql/028_watchlist_pilihan.sql").read()))
U="set role authenticated;set app.uid='00000000-0000-0000-0000-000000000001';"
print("hitung (154|39|7):",q("select count(*) filter(where is_active),count(*) filter(where pilihan),count(*) filter(where broker_collect) from public.watchlist"))
T=lambda n,s:print(f"{n}:",q(U+s).replace("\n"," / ")[:170])
T("3 lagi jadi 10","update public.watchlist set broker_collect=true where ticker in('BBRI','BMRI','ADRO');select count(*) from public.watchlist where broker_collect")
T("ke-11 harus ditolak","update public.watchlist set broker_collect=true where ticker='WIFI'")
T("ubah kolom lain saat penuh boleh","update public.watchlist set pilihan=true where ticker='BBCA' returning pilihan")
T("tulis ulang true pada yang sudah true boleh","update public.watchlist set broker_collect=true where ticker='BBCA' returning broker_collect")
T("lepas satu, 2 sekaligus harus ditolak","update public.watchlist set broker_collect=false where ticker='ADRO';update public.watchlist set broker_collect=true where ticker in('WIFI','ADRO')")
T("tersisa 9","select count(*) from public.watchlist where broker_collect")
T("nonaktif lalu aktif lagi saat penuh harus ditolak","update public.watchlist set is_active=false where ticker='BBCA';update public.watchlist set broker_collect=true where ticker in('WIFI','ADRO');update public.watchlist set is_active=true where ticker='BBCA'")
T("insert broker saat penuh harus ditolak","insert into public.watchlist(ticker,broker_collect) values('ZZZZ',true)")
T("insert app lama tanpa pilihan","insert into public.watchlist(ticker,is_active) values('YYYY',true) returning pilihan")
print("pengguna lain tidak terlihat:",q("set role authenticated;set app.uid='00000000-0000-0000-0000-000000000002';update public.watchlist set pilihan=true returning 1;insert into public.watchlist(ticker,broker_collect) values('BBCA',true);select count(*) from public.watchlist"))
print("fungsi jaga tak bisa dipanggil:",q(U+"select public.jaga_batas_broker()")[:120])
print("bersihkan:",q("update public.watchlist set broker_collect=false"),q("update public.watchlist set is_active=true"))
import time;t0=time.time();print("029:",q(open(P+"/paket-buy-sell/sql/029_kekuatan_harian.sql").read()),round(time.time()-t0,1),"dtk")
print("jalan kedua ubah 0:",q("select public.isi_kekuatan_harian()"));print("total",q("select count(*),count(distinct kode),min(tanggal),max(tanggal),min(jumlah),max(jumlah) from public.kekuatan_harian"))
for s in("insert into public.kekuatan_harian values('AAAA',now(),0,1,1)","delete from public.kekuatan_harian","select public.isi_kekuatan_harian()"):print("authenticated:",q(U+s)[:90])
print("anon baca:",q("set role anon;select count(*) from public.kekuatan_harian")[:90],"| authenticated baca:",q(U+"select count(*) from public.kekuatan_harian"))
