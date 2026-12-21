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
- Fitur tambahan (revisi 21 sampai 22 Nov 2026, tahap N1 sampai N12): status per tahap dan blokirnya di `docs/revisi/checklist-fitur-tambahan.md`. Tahapan, keputusan, dan prasyarat ada di `docs/revisi/` (tab Orbit punya jalurnya sendiri, belum dikerjakan).

## Menyiapkan lingkungan
- Flutter stable (lihat versi di `docs/versi.md`), Visual Studio dengan komponen "Desktop development with C++", Windows 10/11.
- `flutter pub get`
- Salin `env/app.example.json` ke `env/app.json` (diabaikan git) dan isi `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`. Hanya kunci publishable. Jangan isi email, kata sandi, atau kunci admin. Login dilakukan di dalam aplikasi.

## Menjalankan
- Live: `flutter run -d windows --dart-define-from-file=env/app.json`
- Data contoh tanpa jaringan: tambahkan `--dart-define=DATA_MODE=sample`

Tanpa `env/app.json` (mode live), aplikasi menampilkan layar galat env. Ukuran jendela minimum 1280 px lebar (K9); desain acuan 1440 x 900. Jalankan ulang aplikasi (bukan hot reload) setelah mengubah ukuran minimum.

Mode sample memakai data contoh deterministik, jadi layar Pemindai, Peta panas, Kondisi pasar, dan Sinyal terisi. Di mode live panel itu kosong sampai server menyediakan angka hariannya (lihat "Batasan").

## Build
Satu perintah dari akar repo (PowerShell):

```
powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
```

Skrip memeriksa `env/app.json` (isinya tidak dicetak), menjalankan `flutter pub get`, `flutter analyze`, `flutter test`, build rilis, lalu menyalin hasilnya ke `dist/zyStock-<tanggal>/` dan membuat `zyStock-<tanggal>.zip`. `dist/` diabaikan git. Jalankan `zystock.exe` dari folder itu.

Folder hasil build tidak menyertakan runtime Visual C++ (`vcruntime140.dll` dan sejenisnya). Apakah komputer lain membutuhkannya belum diuji; lihat `docs/fase1/checklist-akhir.md`.

### Installer Windows
Agar zyStock muncul di Win + S dan daftar Apps, pasang dengan installer. Prasyarat: Inno Setup 6, unduh dari https://jrsoftware.org/isdl.php (atau `winget install --id JRSoftware.InnoSetup -e` bila winget tersedia). Dari akar repo:

```
powershell -ExecutionPolicy Bypass -File scripts\build_installer.ps1
```

Skrip membangun build rilis (memakai `env/app.json`, tidak dicetak), lalu menghasilkan `dist/zyStock-Setup-<versi>.exe`. Pemasangan per pengguna, tanpa admin, ke `%LOCALAPPDATA%\Programs\zyStock`. Pakai `-LewatBuild` untuk memakai folder Release yang sudah ada. Skrip installer: `windows/installer/zystock.iss`. Installer tidak memuat `env/app.json`. Belum diuji di Windows bersih (lihat PR draft).

## Struktur folder
- `lib/core/`: Dart murni (format angka, indikator, S/R dan Fibo, tick IDX, status, swing, perintah, kategori broker, Pemindai dan Sinyal, kalender hari bursa). Tanpa Flutter.
- `lib/data/`: model, repositori, klien Supabase.
- `lib/features/`: layar dan panel (utama, ihsg, detail, swing, berita, watchlist, shell).
- `lib/ui/`: tema dan komponen bersama (warna hanya di `ZyColors`).
- `test/`: uji unit, widget, dan uji kebijakan (`test/kebijakan/`).
- `tool/`: alat bantu acuan indikator (Python). `scripts/`: skrip build.
- `env/`: konfigurasi lokal. `docs/`: dokumentasi.

## Fitur tambahan (ringkas)
- Tab IHSG: hero candlestick IHSG, Teknikal IHSG, Pasar global, Peta panas, Kondisi pasar, Status data, Berita pasar, Analisa swing dan ML, Pemindai saham.
- Detail saham: chart dengan chip rentang, zoom, overlay S/R dan Fibo; Teknikal (termasuk Sinyal); Broker summary dengan info data hilang, Big player vs ritel, dan net per hari; Berita; watchlist dengan penanda B.
- Tab pertama "Orbit" masih SEMENTARA: isinya layar Utama lama sampai tab Orbit dikerjakan. Fundamental ditunda: tampil nonaktif dengan tag DITUNDA.

## Batasan (23 Nov 2026)
Status jujur per tahap ada di `docs/revisi/checklist-fitur-tambahan.md`; daftar Fase 1 di `docs/fase1/checklist-akhir.md`.
- Angka harian semua saham dan Sinyal dihitung di server (K3). Tabel `sinyal_harian` dan view `v_orbit_harian` (draf `sql/004` di repo ML, sudah disetujui) belum diterapkan, jadi di mode live Pemindai, Peta panas, Kondisi pasar, dan strip "Hari ini" kosong.
- Broker: rentang 7D, 1M, 3M dan batch investor `foreign` belum ada, jadi kategori BIG dan RITEL per rentang, bar top 5 selain Latest, dan net asing harian tampil "-".
- Pasar global hanya memuat simbol yang sudah di-ingest; `^IXIC`, `^N225`, `^STI`, dan `CL=F` menunggu ingest.
- Kalender libur BEI hanya untuk 2026 (K12); tahun lain hanya melewati akhir pekan.
- `sentiment_label` berita belum terisi di server (tampil "belum dinilai").
- Analisa swing: tempat simpan hasil belum diputuskan (K14); model ML IHSG belum ada.
- Belum ada: backfill otomatis saham baru (Q4), tabel tick IDX (Q11), penyesuaian split/dividen (Q12), RLS baca-saja (Q2), macOS, fundamental, menjalankan Claude Code dari tombol.
- Sinyal belum di-backtest dan bukan prediksi.

## Lisensi data
Aplikasi ini untuk riset pribadi non-komersial. Data harga berasal dari Yahoo dan data broker dari Stockbit, lewat Supabase. Bila aplikasi dibagikan ke orang lain, izin data Yahoo dan Stockbit harus dicek ulang (Q13).
