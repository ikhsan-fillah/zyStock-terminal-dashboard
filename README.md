# zyStock Terminal Dashboard

Terminal dashboard saham IDX. Flutter desktop (Windows dulu), data akhir hari, riset pribadi non-komersial.

- Aturan tetap: `CLAUDE.md`
- Urutan kerja: `docs/fase1/prompt-fase1-build.md`
- Keputusan: `docs/fase1/keputusan-implementasi.md`
- Kontrak data: `docs/kontrak-data.md`
- Arsitektur: `docs/arsitektur.md`; versi alat dan paket: `docs/versi.md`

## Menjalankan
1. Salin `env/app.example.json` ke `env/app.json` (diabaikan git) dan isi `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`. Jangan isi email atau kata sandi.
2. `flutter run -d windows --dart-define-from-file=env/app.json`
   Data contoh tanpa jaringan: tambahkan `--dart-define=DATA_MODE=sample`.

Tanpa `env/app.json` (mode live), aplikasi menampilkan layar galat env.
