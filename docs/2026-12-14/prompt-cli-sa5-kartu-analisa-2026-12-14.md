# Prompt CLI SA5: kartu ringkas tab Analisa bisa diketuk, 14 Desember 2026

Jalankan di `D:\PROJECT\zystock\zyStock-terminal-dashboard`, cabang `fitur/android-ux-20261211`. Dasar: `docs/2026-12-14/rangkuman-sa5-kartu-analisa-2026-12-14.md`. Jangan jalankan bersamaan dengan SA1-SA4.

## Aturan tetap
- CLAUDE.md aturan a-m berlaku. App hanya membaca Supabase. Tidak ada kunci atau rahasia di repo.
- Kode hanya di `lib/features/seluler/`, `lib/ui/tema_seluler/`, `lib/data/seluler/`, `lib/core/seluler/`. Desktop tidak berubah.
- Ikon garis tren untuk arah, +/− tetap, "-" untuk data tidak ada, format angka Indonesia, target sentuh 48 dp.
- Tanpa push, tanpa flutter build. Commit hanya berkas SA5 (jangan add docs/2026-12-13 atau 2026-12-14 kecuali diminta, `.claude/`, `flutter_01.png`, `env/app.json`).

## SA5.0 Periksa keadaan (tanpa mengubah)
1. `git status --short` dan `git diff --stat`. Pastikan perubahan belum dikomit hanya di berkas tab Analisa HP (`data_analisa_hp.dart`, `layar_analisa_seluler.dart`, dan tesnya). Bila ada perubahan SA1-SA4 yang belum dikomit di berkas lain, berhenti dan tanya.
2. Baca perubahan itu dan cocokkan dengan bagian 1 rangkuman. Laporkan apa yang sudah sesuai dan apa yang kurang.

## SA5.1 Lengkapi perilaku
1. Chevron kecil di pojok kanan atas tiap kartu ringkas; seluruh kartu jadi target ketuk; Semantics berlabel (mis. "4 analisa aktif, lihat daftar").
2. Lembar: chip "Perlu keputusan N", "Aktif N", "Mendekati level N" untuk pindah daftar tanpa menutup lembar; chip awal = kartu yang diketuk atau bagian asal "Lihat semua". Baris: kode, arah (ikon tren), keterangan harga dan jarak ke level (mis. "9.250, 1,6% lagi ke TP1 9.400"), tag status, chevron. Ketuk = Rincian, tekan lama = intip (`tampilkanIntip`). Kosong: "Tidak ada saham di sini".
3. Definisi "aktif" = analisa berjalan saja (menunggu entry, entry, setelah TP1); Perlu keputusan tidak ikut. Angka kartu dan isi lembar dari fungsi yang sama.
4. Urutan lembar: jarak persen terkecil ke level mana pun dulu; Perlu keputusan dari tanggal status terbaru. Harga tidak ada = urutan terakhir, keterangan "-".
5. Periksa `pilihBerjalanTampil`: TP berikutnya = TP1, atau TP2 setelah TP1; bila saham sama, "dekat SL" diambil dari saham lain; 1 analisa = 1 kartu; 0 = keadaan kosong yang ada.

## SA5.2 Tes
- Unit `pilihBerjalanTampil`: 0, 1, 2, dan banyak saham; saham sama untuk TP dan SL; setelah TP1; harga tidak ada.
- Unit definisi aktif dan urutan paling mendesak.
- Widget: ketuk tiap kartu membuka lembar dengan chip benar; jumlah baris = angka kartu; daftar layar terpotong di 3; "Lihat semua" hanya bila lebih dari 3; chip pindah daftar; keadaan kosong; skala teks 2.0 tanpa overflow pada layar dan lembar.

## SA5.3 Selesai
`flutter analyze` bersih, `flutter test` hijau (semua, bukan hanya berkas Analisa). Commit "SA5: kartu ringkas Analisa bisa diketuk, daftar maks 3, Berjalan TP/SL". Laporkan berkas diubah, jumlah tes, dan hash commit ke `docs/2026-12-14/hasil-sa5-2026-12-14.md`. Tanpa push.
