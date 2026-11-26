# Prompt untuk memulai implementasi tab Teknikal di Claude Code CLI

Cara pakai:
1. Buka terminal di `D:\PROJECT\zystock\zyStock-terminal-dashboard`.
2. Jalankan `claude`.
3. Tempel seluruh teks di dalam blok di bawah.

Claude akan berhenti setelah T0 untuk melapor. Ketik "lanjut" untuk meneruskan.

---

```
Kita mulai implementasi tab Teknikal (edukasi) di app zyStock.

BACA DULU, berurutan:
1. CLAUDE.md (aturan tetap a sampai m, wajib diikuti)
2. docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md  <- acuan utama, tahap T0 sampai T8
3. docs/teknikal-edukasi/rangkuman-desain-tab-teknikal-2026-11-27.md (keputusan K1 sampai K3)
4. docs/teknikal-edukasi/riset-indikator-2026-11-26.md (sumber rumus)
Data contoh siap pakai ada di docs/teknikal-edukasi/aset-contoh/ (3 JSON). Script pembuatnya ada di docs/teknikal-edukasi/generator/.

CABANG:
- Cek `git status`. Yang wajar belum terlacak: docs/teknikal-edukasi/ (dokumen ini) dan flutter_01.png (jangan dikomit, jangan dihapus). Bila ada perubahan lain yang belum dikomit, berhenti dan tanyakan.
- Cabang sekarang seharusnya `fase2/detail-tab` (commit terakhir D10). JANGAN pindah ke main: tidak ada main lokal, dan origin/main tertinggal 87 commit (belum ada Orbit, IHSG, bilah tab Detail). Bila cabang atau commit terakhir berbeda, berhenti dan tanyakan.
- Buat cabang baru `fitur/tab-teknikal` dari `fase2/detail-tab`.
- Commit pertama hanya folder docs/teknikal-edukasi/ dengan pesan "tk00: dokumen tab Teknikal".
- Tahapan T0 sampai T8 di sini BUKAN tahapan tab Orbit T0 sampai T12 di docs/revisi/. Awalan commit tab ini selalu "tk".

CARA KERJA:
- Kerjakan T0 dulu. Laporkan hasil pengecekannya (fungsi stochRsi dan macd, TabHalaman dan urutan tabnya, router, BilahTabDetail di lib/features/detail/tab_detail.dart sebagai contoh gaya sub tab, cara galat dipakai di fitur lain, perintah_service, golden yang akan berubah karena tab baru), lalu BERHENTI dan tunggu saya bilang "lanjut".
- Setelah itu kerjakan T1 sampai T8 berurutan, satu tahap satu commit "tkNN: ringkasan".
- Tiap akhir tahap: `flutter analyze` bersih dan `flutter test` hijau. Bila tes gagal, perbaiki dan jalankan ulang hanya tes yang gagal. Suite lengkap dijalankan lagi di akhir tahap.
- Laporkan singkat tiap tahap selesai: apa yang dibuat, jumlah tes, dan hal yang menyimpang dari dokumen.

BATASAN (tidak boleh dilanggar):
- Tab ini TIDAK membaca Supabase dan tidak memanggil layanan luar. Data hanya dari aset JSON.
- Jangan menyunting JSON dengan tangan. Bila isi kartu perlu diubah, tanyakan saya dulu.
- Jangan menulis ulang rumus indikator. Pakai stochRsi dan macd di lib/core/indikator/indikator.dart.
- Jangan mengubah painter chart Utama, tab_detail.dart, atau fitur lain di luar yang disebut dokumen (tab_halaman.dart, rute.dart, router.dart, pubspec.yaml). Golden lama hanya boleh diperbarui karena tab Teknikal baru di tab atas, dan sebutkan di laporan.
- Tidak ada paket baru di pubspec.yaml.
- Warna hanya lewat ZyColors (ada tes kebijakan untuk ini).
- Teks antarmuka dan komentar dalam Bahasa Indonesia. Pilihan yang belum diputuskan diberi komentar "USULAN".
- Bila dokumen berbeda dari kenyataan kode, atau sesuatu ditandai PERLU DICEK dan tidak jelas: berhenti, laporkan, tanya. Jangan menebak.
- Jangan push dan jangan membuat PR sampai saya minta.

SELESAI bila:
- T8 beres: app jalan di Windows; tab Teknikal tampil dengan 3 sub tab (Chart 21 kartu, Stoch RSI 14, MACD 11);
- tes paritas indikator lulus, dan semua tes hijau;
- ada daftar singkat bagian yang berbeda dari desain (artboard 7e di kanvas), kalau ada.
```
