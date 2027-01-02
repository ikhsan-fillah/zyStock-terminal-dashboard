# A10: Analisa, segmen Jurnal

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`, `docs/2026-12-04/rangkuman-implementasi-jurnal-swing-2026-12-04.md`. A9 hijau. Commit `A10-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 5 (Tab Analisa). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/05-jurnal-bagian1.png`
- `docs/android/desain/png/05-jurnal-bagian2.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Baca dulu
`lib/core/swing/jurnal/*`, `lib/core/swing/wilson.dart`, `lib/features/swing/jurnal/*`.

## Isi (artboard 5)
- Tile win rate = (TP1+TP2)/(TP1+TP2+SL), rentang Wilson 95% dan n. Banner sampel kecil bila n < 30.
- Kurva ekuitas dan distribusi R (pakai fungsi `grafik_jurnal.dart`, gambar ulang untuk lebar HP).
- Kartu per arah dan per keyakinan (bukan tabel).
- Daftar sedang berjalan dan riwayat dengan saringan dan urutan yang diingat di `seluler.saringan_jurnal`.
- Tag BASI bila evaluasi terakhir tertinggal (ikon ◔), sama dengan desktop.
- Tanpa ekspor CSV.
Jangan menghitung ulang aturan; pakai fungsi `core` yang ada agar angka sama dengan desktop.

## Tes
Angka sama dengan desktop untuk data contoh yang sama; n 0 jadi "-" (bukan 0%); banner pada n=29, hilang pada n=30; saringan bertahan setelah app dibuka ulang.

## Selesai bila
analyze bersih, tes hijau, angka di HP sama dengan desktop.
