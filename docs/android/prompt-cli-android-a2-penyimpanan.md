# A2: Penyimpanan lokal dan preferences (tahap 1)

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`. A1 harus sudah hijau. Commit `A2-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 4 (data, penyimpanan, status). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/11-offline-bagian1.png`
- `docs/android/desain/png/11-offline-bagian2.png`
- `docs/android/desain/png/16-pertama-bagian1.png`
- `docs/android/desain/png/16-pertama-bagian2.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Tujuan
Tiga tempat simpan: secure storage untuk sesi (sudah ada), shared_preferences untuk pengaturan kecil, cache berkas JSON untuk data terakhir. Desktop tidak diubah. Tanpa Drift (K5).

## Paket
`path_provider: ^2.1.6` (periksa pub.dev lagi). shared_preferences sudah ada (^2.5.6).

## Langkah

**A2.1 Pengaturan.** `lib/data/seluler/pengaturan_seluler.dart` memakai `SharedPreferencesWithCache` dengan daftar kunci yang diizinkan (baca README paket untuk API 2.5.x):
- `seluler.saham_terakhir` (kode saham terakhir di Detail)
- `seluler.saringan_jurnal` (saringan dan urutan riwayat jurnal)
- `seluler.notif.*` (saklar per jenis, daftar saham dibisukan, jam ringkasan)
- `seluler.izin_notif_ditanya`
- `seluler.notif.terakhir_diberitahu` (untuk dedup, dipakai A3)
Isinya hanya pengaturan: tidak ada rahasia, tidak ada data pasar. Tab terakhir tidak disimpan.

**A2.2 Cache JSON.** `lib/data/seluler/cache_json.dart`:
- Satu berkas per kunci kueri di folder dukungan aplikasi. Direktori disuntikkan lewat konstruktor agar bisa diuji tanpa plugin.
- Amplop `{versi, diambilPada, data}`; `diambilPada` disimpan UTC, ditampilkan WIB.
- Tulis atomik (berkas sementara lalu ganti nama). JSON rusak atau versi lama dianggap tidak ada, tidak membuat app crash.
- Yang di-cache: bar harga saham yang terakhir dilihat, ringkasan IHSG, `swing_analisa`, `swing_status`, watchlist (salinan; Supabase tetap sumber).

**A2.3 Pembungkus repositori.** Lapisan cache di `lib/data/seluler/` yang membungkus repositori live yang ada: tampilkan cache dulu, lalu segarkan (R10), dengan "diperbarui 20.14". Offline: tag teks "OFFLINE · diambil 5 Des 20.14" di atas status kesegaran dari tanggal data (enum yang sama; tag bukan status baru). Gagal muat tanpa cache: status galat/kosong, tombol "Coba lagi", tanpa angka pengisi (R12). Pasang lewat override provider di `main_android.dart`, bukan dengan mengubah provider desktop.

**A2.4 Latar belakang.** Observer lifecycle di shell seluler: saat app ke latar belakang, hentikan langganan Realtime dan pemeriksaan berita berkala (pakai `lib/bersama/pembaru_live.dart` yang dipindah di A1; jangan mengubah perilaku desktop). Saat dibuka lagi, sambung dan segarkan.

**A2.5 Keluar.** Tombol keluar (sementara di bar atas atau Pengaturan A3) menghapus cache JSON dan memanggil `keluar()` yang ada (`SignOutScope.local`). Pencabutan sesi jarak jauh bila HP hilang: PERLU DICEK, laporkan saja.

**A2.6 Zona waktu.** Semua tanggal bursa dan jam tampil dalam WIB (UTC+7), apa pun zona HP (R13). Pakai `lib/core/berita/hari_bursa.dart` (`tanggalWib`).

## Tes
Unit: kunci di luar daftar ditolak; cache simpan-baca; berkas rusak; versi lama; waktu WIB melewati tengah malam UTC. Widget: tag OFFLINE muncul dengan data cache. Pastikan tidak ada token di preferences atau cache (cek isinya di tes).

## Cara uji di HP
Buka, tunggu data, aktifkan mode pesawat, tutup dan buka lagi: data terakhir tampil dengan tag OFFLINE dan tanggal.

## Selesai bila
analyze bersih, tes hijau, desktop tidak berubah, perilaku offline terbukti di HP.
