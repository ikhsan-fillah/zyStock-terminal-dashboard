# Prompt enam sub tab baru di tab Teknikal (27 Nov 2026)

Cara pakai:
1. Pastikan tk14 (skala log tetap) sudah dikomit.
2. Salin isi folder `untuk-repo/docs/teknikal-edukasi/` dari folder proyek ke `D:\PROJECT\zystock\zyStock-terminal-dashboard\docs\teknikal-edukasi\`. Yang baru: enam `aset-contoh/contoh_*.json` (candlestick, ma, bav, sr_pivot, fibo, mtf), `implementasi-sub-tab-baru-2026-11-27.md`, file ini, dan di `generator/`: `dasar_kartu.py`, `gen_sr_fibo.py`, `gen_candle.py`, `gen_ma.py`, `gen_bav.py`, `gen_mtf.py`, `cek_paritas_v2.py`, `ukur_candle.py`. Jangan menimpa generator lama di laptop (gen7.py dan lainnya diubah di tk09).
3. Buka terminal di folder repo, jalankan `claude`, tempel **Bagian A**. Setelah laporannya beres, tempel **Bagian B** di sesi yang sama atau sesi baru.

Bagian A tidak mengubah tampilan (data, model, logika, tes). Bagian B menambah painter, kartu, dan sub tab.

---

## Bagian A (tk15 dan tk16)

```
Tab Teknikal: tambah data dan logika untuk enam sub tab baru (Candlestick, MA20 · MA50, Bollinger · ATR · Volume, S/R pivot, Fibonacci, Harian · Mingguan). Desainnya artboard 7f sampai 7k di kanvas; Ikhsan menjalankan prompt ini setelah menyetujui desain itu. Lanjutkan di cabang fitur/tab-teknikal, sesudah tk14.

BACA DULU:
1. CLAUDE.md
2. docs/teknikal-edukasi/implementasi-sub-tab-baru-2026-11-27.md (seluruhnya; ini spesifikasi utama)
3. docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md bagian 1.1, 4.3, 4.8 (format v1, skala log, crosshair)
4. lib/features/teknikal/ (model_contoh.dart, logika_teknikal.dart, painter_kartu.dart) dan lib/core/indikator/indikator.dart, sr_fibo.dart

CEK SEBELUM KODE (berhenti dan laporkan bila beda, aturan j):
- Fungsi sma, bollinger, atrWilder, volumeVsRataRata, cariPivot, hitungSupportResist, hitungFibo ada. Catat tanda tangannya (jenis masukan dan keluaran) di laporan.
- bollinger memakai simpangan baku populasi; volumeVsRataRata memakai rata-rata 20 termasuk bar itu; atrWilder nilai pertama di indeks 14. Bila beda dengan tabel 2.1 dokumen, berhenti.
- git status: yang wajar hanya file baru/berubah di docs/teknikal-edukasi/ dan flutter_01.png (jangan dikomit). Selain itu berhenti dan tanya.

TUGAS:
tk15 "tk15: aset dan model JSON v2" sesuai bagian 4 dokumen (salin enam JSON tanpa disunting, pubspec, README aset, model v2 murni Dart, parser ketat, validasi, tes parse).
tk16 "tk16: logika dan paritas sub tab baru" sesuai bagian 4 (hitung indikator per nama lewat fungsi lib/core, bandWidth, persenB, gabungMingguan sebagai fungsi murni baru, tes paritas semua deret, tes S/R dan Fibo bagian 2.2, tes mingguan bagian 2.3, tes skala).

Bila tes paritas gagal: JANGAN ubah rumus app dan JANGAN sunting JSON. Berhenti, laporkan kartu, nama indikator, indeks pertama yang beda, nilai app dan nilai acuan.

Tiap tahap: flutter analyze bersih, flutter test hijau (bila gagal, ulang hanya tes yang gagal; suite lengkap sekali di akhir tahap), commit kecil. docs/teknikal-edukasi/ ikut dikomit di tk15.

BATASAN: sama dengan prompt awal (docs/teknikal-edukasi/prompt-mulai-claude-cli.md). Tidak ada Supabase, tidak ada panggilan luar, tidak ada paket baru, warna hanya lewat ZyColors, logika murni tanpa Flutter, komentar dan teks dalam Bahasa Indonesia, pilihan yang belum diputuskan diberi komentar USULAN. Jangan push.

LAPOR SINGKAT: tanda tangan fungsi yang dicek, file baru, jumlah tes (lama dan baru), hasil paritas (jumlah deret dicek), dan hal yang berbeda dari dokumen.
```

---

## Bagian B (tk17 sampai tk19)

```
Tab Teknikal: tampilkan enam sub tab baru dari data JSON v2 (lanjutan tk16, cabang fitur/tab-teknikal).

BACA DULU: docs/teknikal-edukasi/implementasi-sub-tab-baru-2026-11-27.md bagian 3 dan 4 (tk17 sampai tk19), dan kode tk15 dan tk16.

TUGAS:
tk17 "tk17: painter grafik v2" sesuai bagian 3.2. Painter v1 (Chart, Stoch RSI, MACD) dan painter Utama tidak diubah. Deret indikator yang digambar = hasil hitung app, bukan acuan.
tk18 "tk18: kartu dan sub tab baru" sesuai bagian 3.1, 3.3, 3.4 dan tk18. Ukur bilah sembilan tab di 1440 dan 1100; bila tidak muat, ikuti USULAN di 3.3 dan laporkan. Crosshair (3.5) boleh ditunda ke tahap terpisah bila besar; catat keputusanmu.
tk19 "tk19: isi edukasi dan dokumen sub tab baru" sesuai tk19 (tes isi edukasi enam aset, komentar header sr_fibo.dart tanpa ubah logika, README fitur, docs/arsitektur.md).

Setelah tk19: jalankan app di Windows (flutter run -d windows), buka tiap sub tab baru, ambil tangkapan layar, dan bandingkan dengan artboard 7f sampai 7k. Ukuran candle harus tampak sama dengan sub tab Chart sesudah tk14 (kecuali Candlestick yang sengaja lebih besar). Tulis perbedaan yang masih ada.

Tiap tahap: flutter analyze bersih, flutter test hijau, commit kecil. Golden yang berubah hanya karena bilah tab boleh diperbarui; sebutkan.
BATASAN: sama dengan Bagian A. Jangan push.

LAPOR SINGKAT: file yang diubah, jumlah tes, golden yang diperbarui, lebar bilah tab, perbedaan dengan artboard, dan lokasi tangkapan layar.
```
