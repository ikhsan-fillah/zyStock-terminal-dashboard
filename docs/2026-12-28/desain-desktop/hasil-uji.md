# Hasil uji desain desktop (tahap Z)

Tanggal: 29 Desember 2026. Cabang `fitur/desain-desktop-20261228`.

## Otomatis

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | bersih |
| `flutter test` | 4.666 lulus, 13 dilewati (pembuat gambar), 0 gagal setelah perbaikan |
| `flutter build windows --profile` | berhasil |
| `flutter build windows` (release) | BELUM DIJALANKAN: `zystock.exe` di folder Release sedang terbuka |

Tes penuh dijalankan per kelompok karena laptop kehabisan memori pada satu putaran penuh. Tahap 0: 4.431 lulus.

## Temuan dan perbaikan

1. Daftar Analisa swing menulis "BELUM" (belum pernah dianalisa) saat data analisa gagal dibaca. Kini "-". Tes: `test/features/swing/daftar_saham_gagal_test.dart`.
2. Tes lama masih membaca daftar legenda Orbit yang diganti di D13. Disesuaikan.
3. Chip kesiapan laptop menulis `ANTHROPIC_API_KEY`, ditolak tes kebijakan rahasia. Kini "Kunci API Anthropic".
4. Teks Arti label (DD45) dan Fundamental (DD91) memuat "bagus", dilarang tes kebijakan lama. Teks tetap sesuai desain, tes diberi pengecualian untuk dua kalimat itu (USULAN).

## Uji sungguhan bersama Ikhsan

App hasil build ini tidak saya jalankan dengan data live: instans kedua bisa ikut melayani permintaan HP.

| Butir | Isi | Hasil |
|---|---|---|
| a | Cari saham lewat strip IHSG, buka Detail, lalu Analisa swing | BELUM DIUJI |
| b | Ganti saham dari header di empat halaman; IHSG tidak ada di pemilih | BELUM DIUJI |
| c | Klik tiap label di bar saham | BELUM DIUJI |
| d | Zoom 100%, 125%, 150%; jendela penuh dan kecil | BELUM DIUJI |
| e | Jendela digeser, diperkecil, ditutup | BELUM DIUJI |
| f | Semua fitur DD99 | BELUM DIUJI |
| g | App tetap ringan dibanding versi sebelumnya | BELUM DIUJI |
| h | Tab pembuka: IHSG atau Orbit (DD27) | BELUM DIPUTUSKAN (sekarang IHSG, USULAN) |

## Versi

Belum dinaikkan. `CHANGELOG.md` dan aturan n belum ada di cabang ini (PR #16 belum digabung), sesuai catatan URUTAN. Versi tetap `0.9.0+3`.

Perbandingan dengan kanvas: `hasil/banding.md`. PERLU DICEK per tahap: `laporan-D*.md`.
