# A11: Berita pasar dan berita per saham

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`. A4 dan A6 hijau. Commit `A11-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 4 (data) dan 5 (Tab IHSG, Tab Detail). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/02-main-bagian1.png`
- `docs/android/desain/png/02-main-bagian2.png`
- `docs/android/desain/png/02-main-bagian3.png`
- `docs/android/desain/png/03-detail-bagian1.png`
- `docs/android/desain/png/03-detail-bagian2.png`
- `docs/android/desain/png/03-detail-bagian3.png`
- `docs/android/desain/png/03-detail-bagian4.png`
- `docs/android/desain/png/19-beritasaham-bagian1.png`
- `docs/android/desain/png/19-beritasaham-bagian2.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Pemeriksaan lebih dulu (K16 masih terbuka)
Tanyakan Ikhsan apakah berita per saham bersentimen masuk fase 1. Rekomendasi dokumen: ya, bila tabel berita (`news_item`, `news_ticker`, `news_fetch_log`) sudah punya ticker dan label sentimen dari server. Periksa `berita_repository_live.dart`, `log_berita_repository_live.dart`, dan `docs/kontrak-data.md`. Model app sudah punya `sentiment_label` dan `sentiment_score` (`lib/data/models/news_item.dart`); yang PERLU DICEK hanya seberapa lengkap isinya. Bila sentimen kosong, tampilkan judul tanpa label. App tidak boleh memanggil Gemini atau sumber berita luar (aturan c).

## Isi
- IHSG: Berita pasar, judul saja, ketuk membuka tautan (`launchUrl` langsung, `tautan_aman.dart`).
- Detail: bilah sentimen 7 hari, 3 judul berlabel Positif/Netral/Negatif, "Lihat semua" (artboard 19: filter sentimen, per tanggal). Label sentimen dari model dan bisa keliru: tulis keterangan itu.
- "0 berita" bila pengambilan hari itu berjalan tetapi kosong; "-" bila belum terambil (aturan d). Bila tidak bisa dibedakan, "-".
- Fitur berita dimatikan (`lib/core/config/fitur.dart`): status dimatikan.

## Tes
Bedakan 0 dan "-"; tautan tidak aman ditolak; tanpa sentimen label tidak tampil; lima status.

## Selesai bila
analyze bersih, tes hijau, tautan terbuka di HP.
