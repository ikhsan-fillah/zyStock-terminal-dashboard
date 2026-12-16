# Permintaan skema: insert `swing_analisa` dari app desktop (versi B)

Dibuat 15 Des 2026 untuk thread ML (aturan k). Dasar: PUTUSAN Ikhsan 15 Des 09.36 WIB (jalur tulis lewat sesi login) dan 13.39 WIB (teks pengecualian aturan b disetujui).

## Keadaan sekarang (dicek 15 Des 2026 dengan kueri baca-saja)

- Kebijakan RLS: satu saja, `swing_analisa_baca_sendiri` (SELECT, authenticated, `user_id = (select auth.uid())`).
- Hak tabel: `authenticated` dan `anon` hanya SELECT. Jadi kebijakan RLS saja TIDAK cukup; perlu GRANT INSERT juga. GRANT berada di luar izin Q2 (yang hanya untuk RLS), maka lewat thread ML.
- Kolom pemilik: `user_id` uuid NOT NULL default `auth.uid()`. Dengan sesi login, default ini terisi sendiri.
- CHECK yang sudah ada: arah (naik/sideways/turun), bias (naik/menunggu_konfirmasi), keyakinan 1-5, level_batal > 0 atau null, hasil (berjalan/tp1/tp2/cut_loss/sideways).
- UNIQUE (user_id, ticker, tanggal, rule_version). Akibatnya: analisa versi B kedua untuk saham dan tanggal acuan yang sama akan DITOLAK (insert biasa, tanpa update).

## SQL (PUTUSAN Ikhsan 15 Des 2026 14.35 WIB "setuju"; DITERAPKAN 16 Des 2026)

Berkas: `zyStock-machine-learning/sql/017_insert_swing_analisa_versi_b.sql` (migrasi `insert_swing_analisa_versi_b`). Verifikasi baca-saja sesudahnya cocok; insert sungguhan dari app belum dicoba.

```sql
-- Hak insert hanya untuk kolom yang diisi app. user_id, id, created_at
-- terisi dari default; hasil diisi cron status, bukan app.
grant insert (ticker, tanggal, rule_version, bias, arah, zona_bawah, zona_atas,
              sl, tp1, tp2, keyakinan, argumen, syarat_batal, level_batal,
              menggantikan_id)
  on public.swing_analisa to authenticated;

-- Hanya baris milik sendiri dan hanya rule_version versi B.
create policy swing_analisa_tambah_sendiri_versi_b
  on public.swing_analisa
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and rule_version = 'swing-claude-cli-v1'
  );
```

Tetap dilarang: UPDATE dan DELETE untuk authenticated (tidak ada grant/policy).
Verifikasi sesudah diterapkan (baca-saja): `pg_policies` dan `information_schema.column_privileges` untuk tabel ini.

## Pertanyaan terbuka

- Analisa ulang di hari yang sama (tanggal acuan sama) bentrok dengan UNIQUE. PUTUSAN Ikhsan 15 Des 2026 14.33 WIB: app memeriksa dulu dan menolak sebelum memanggil Claude. Skema cukup insert saja.
- `rule_version` `swing-claude-cli-v1` masih USULAN (A memakai `swing-claude-api-v1`). Kalau nama berubah, kebijakan di atas ikut diubah.
