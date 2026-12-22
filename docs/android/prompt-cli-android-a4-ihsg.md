# A4: Tab IHSG

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md` dan `docs/2026-12-06/rangkuman-kanvas-mobile-2026-12-06.md`. A1 dan A2 hijau. Commit `A4-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 4 (data) dan 5 (Tab IHSG). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/02-main-bagian1.png`
- `docs/android/desain/png/02-main-bagian2.png`
- `docs/android/desain/png/02-main-bagian3.png`
- `docs/android/desain/png/11-offline-bagian1.png`
- `docs/android/desain/png/11-offline-bagian2.png`
- `docs/android/desain/png/16-pertama-bagian1.png`
- `docs/android/desain/png/16-pertama-bagian2.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Tujuan
Tab awal, satu kolom digulir (artboard 2, 11, 16). Mockup memakai data contoh; app memakai repositori yang ada.

## Baca dulu
`lib/features/ihsg/*` (data_pasar, panel_kondisi_global, panel_status_berita_swing), `lib/features/utama/chart/*`, `lib/core/chart/*`, `lib/core/teknikal/*`, `lib/features/utama/ml/*`, `lib/data/repositories/providers.dart`, `lib/bersama/data_status.dart`. IHSG adalah `^JKSE` dan hanya ada di app, tidak di `watchlist`.

## Urutan isi (ikuti artboard 2)
1. Kartu hero IHSG: nilai, perubahan (ikon tren dan tanda +/−), waktu data (R21), status, dan chart dengan rentang 1B, 3B, 6B, 1T, Maks. Gerakan chart didefinisikan di A6; bila belum ada, chart statis dan catat.
2. Watchlist saya (R1, baca saja): harga, perubahan %, tag status swing, kategori BIG dan RITEL, penanda "perlu keputusan". Ketuk membuka Detail. Kategori belum ada: "-".
3. Tempat widget Saring saham (dikerjakan di A5).
4. Teknikal IHSG ringkas: gauge Stoch RSI, MA20, MA50, MACD.
5. Status data malam ini.
6. Analisa swing IHSG dan sinyal ML IHSG. Kanvas menulis "-" karena model dihitung per saham; PERLU DICEK apakah ada baris ML untuk `^JKSE`. Bila ada: `prob_up` adalah peluang menyentuh batas atas lebih dulu, banding `base_rate` sekitar 0,27, pendukung minor. Jangan membaca `ml_model.params`, jangan `select('*')`.
7. Pasar global sebagai daftar.
8. Berita pasar: judul saja, ketuk membuka tautan lewat `launchUrl` (pakai `lib/core/berita/tautan_aman.dart`). Rincian di A11.
Tarik untuk menyegarkan. Peta panas dan Pemindai tidak dikerjakan (fase 2).

## Aturan
Angka ringkas di layar sempit ("1,2 rb", "3,4 jt", "5,6 M"), angka penuh saat diketuk (R17, akhiran USULAN). Tiap kartu punya lima status. Angka penting tidak dipotong.

## Tes
Widget dengan data contoh untuk lima status tiap kartu; null jadi "-", nol jadi "0"; label Semantics arah; 360x800 dan 412x915 pada skala teks 1,0, 1,3, 2,0 tanpa overflow. Golden bila proyek mengizinkan (lihat `test/golden`).

## Selesai bila
analyze bersih, tes hijau, di HP tampil data sungguhan, offline menampilkan cache bertag.
