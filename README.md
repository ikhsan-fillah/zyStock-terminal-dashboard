# zyStock Terminal Dashboard

Terminal dashboard saham IDX. Flutter desktop (Windows dulu), data akhir hari, riset pribadi non-komersial. Aplikasi hanya membaca Supabase (satu-satunya penulisan: tabel `watchlist`).

## Dokumen
- Aturan tetap: `CLAUDE.md`
- Urutan kerja: `docs/fase1/prompt-fase1-build.md`
- Keputusan: `docs/fase1/keputusan-implementasi.md`
- Checklist akhir Fase 1: `docs/fase1/checklist-akhir.md`
- Kontrak data: `docs/kontrak-data.md`; permintaan skema: `docs/permintaan-skema.md`
- Arsitektur: `docs/arsitektur.md`; versi alat dan paket: `docs/versi.md`
- Hasil tes: `docs/hasil-tes-fase1.md`

## Menyiapkan lingkungan
- Flutter stable (lihat versi di `docs/versi.md`), Visual Studio dengan komponen "Desktop development with C++", Windows 10/11.
- `flutter pub get`
- Salin `env/app.example.json` ke `env/app.json` (diabaikan git) dan isi `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`. Hanya kunci publishable. Jangan isi email, kata sandi, atau kunci admin. Login dilakukan di dalam aplikasi.

## Menjalankan
- Live: `flutter run -d windows --dart-define-from-file=env/app.json`
- Data contoh tanpa jaringan: tambahkan `--dart-define=DATA_MODE=sample`

Tanpa `env/app.json` (mode live), aplikasi menampilkan layar galat env.

## Build
Satu perintah dari akar repo (PowerShell):

```
powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
```

Skrip memeriksa `env/app.json` (isinya tidak dicetak), menjalankan `flutter pub get`, `flutter analyze`, `flutter test`, build rilis, lalu menyalin hasilnya ke `dist/zyStock-<tanggal>/` dan membuat `zyStock-<tanggal>.zip`. `dist/` diabaikan git. Jalankan `zystock.exe` dari folder itu.

Folder hasil build tidak menyertakan runtime Visual C++ (`vcruntime140.dll` dan sejenisnya). Apakah komputer lain membutuhkannya belum diuji; lihat `docs/fase1/checklist-akhir.md`.

## Struktur folder
- `lib/core/`: Dart murni (format angka, indikator, tick IDX, status, swing, perintah). Tanpa Flutter.
- `lib/data/`: model, repositori, klien Supabase.
- `lib/features/`: layar dan panel (utama, detail, swing, berita, watchlist, shell).
- `lib/ui/`: tema dan komponen bersama (warna hanya di `ZyColors`).
- `test/`: uji unit, widget, dan uji kebijakan (`test/kebijakan/`).
- `tool/`: alat bantu acuan indikator (Python). `scripts/`: skrip build.
- `env/`: konfigurasi lokal. `docs/`: dokumentasi.

## Yang belum ada di Fase 1
Rincian dan statusnya ada di `docs/fase1/checklist-akhir.md`.
- Tombol "B" (ikut koleksi broker): kolom `watchlist.broker_collect` belum ada (Q3).
- Backfill riwayat 5 tahun untuk saham baru: belum ada pemicu (Q4).
- Data broker dan fungsi "net semua": tabel broker kosong; mode live menampilkan "-" (Q5).
- Skema hasil analisa swing dan penyimpanan zona (Q6, Q7).
- Pipeline berita dan penilaian AI: pengambilan berita dimatikan; Gemini API key belum dicek (Q8).
- Acuan indikator terhadap Stockbit (menunggu data), tabel tick IDX (Q11), penyesuaian split/dividen (Q12), RLS baca-saja (Q2).
- macOS, fundamental, menjalankan Claude Code dari tombol.

## Lisensi data
Aplikasi ini untuk riset pribadi non-komersial. Data harga berasal dari Yahoo dan data broker dari Stockbit, lewat Supabase. Bila aplikasi dibagikan ke orang lain, izin data Yahoo dan Stockbit harus dicek ulang (Q13).
