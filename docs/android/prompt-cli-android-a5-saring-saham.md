# A5: Saring saham (widget di IHSG dan layar lengkap)

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`. A4 hijau. Commit `A5-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 5 (Saring saham). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/02-main-bagian1.png`
- `docs/android/desain/png/02-main-bagian2.png`
- `docs/android/desain/png/02-main-bagian3.png`
- `docs/android/desain/png/18-kategori.png`
- `docs/android/desain/png/21-pilihsektor.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Baca dulu
`lib/features/orbit/orbit_state.dart`, `lib/core/orbit/orbit_filter.dart`, `orbit_math.dart`, `lib/core/pemindai/sinyal.dart`, `lib/data/repositories/orbit_repository*.dart`, `kategori_broker_repository*.dart`, `lib/core/broker/kategori_broker.dart`.

## Tujuan
- Di IHSG: satu baris chip geser horizontal: Akum, Dist, Sinyal naik, Sinyal turun, Perhatian, masing-masing dengan jumlah saham. Di bawahnya 5 saham, lalu "Lihat semua N saham" (tidak ada gulir di dalam gulir).
- Layar lengkap (artboard 18): chip yang sama, segmen BIG/RITEL, ringkasan, kelompok Akumulasi, Distribusi, Campur, Belum ada data, dengan kolom 7D/1M/3M.

## Aturan kategori (sama dengan Orbit desktop, jangan membuat aturan baru)
A = net beli, D = net jual; konsisten bila 7D = 1M; RITEL dihitung sendiri; hanya saham B; tanpa kata "bagus" atau "waspada".

## Hal yang masih terbuka
- K21: Sinyal naik/turun = 6 komponen teknikal, USULAN, belum di-backtest. Tampilkan dengan keterangan "belum diuji, bukan prediksi".
- K19: filter sektor IDX-IC (artboard 21) TUNDA; sembunyikan chip Sektor sampai tabel sektor (`sektor_master`, `emiten_sektor`, saat ini kosong) terisi.
- Bila rentang 7D/1M/3M tidak tersedia di data, tampilkan "-" dan status sebagian, jangan menghitung sendiri dari rentang Latest.

## Tes
Hitungan tiap chip sama dengan fungsi Orbit untuk data contoh yang sama; daftar maksimal 5; saham tanpa data masuk "Belum ada data"; null "-".

## Selesai bila
analyze bersih, tes hijau, angka chip cocok dengan Orbit desktop untuk tanggal data yang sama (cocokkan manual, laporkan).
