# A8: Detail, chip Teknikal saham (termasuk chip "Tidak ada")

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`, lalu SELURUHNYA `docs/teknikal-per-saham/implementasi-teknikal-per-saham-2026-12-01.md` (versi 7 Des, commit d9436c5) dan `prompt-teknikal-per-saham.md`. A6 hijau. Commit `A8-android: ...` (perubahan domain boleh commit terpisah `ts01: ...`). Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 5 (Tab Detail) dan 9 (keputusan). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/13-teknikalsaham-bagian1.png`
- `docs/android/desain/png/13-teknikalsaham-bagian2.png`
- `docs/android/desain/png/13-teknikalsaham-bagian3.png`
- `docs/android/desain/png/13-teknikalsaham-bagian4.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Langkah

**A8.1 Domain: keputusan 7 Des (berlaku desktop juga).** `lib/features/teknikal_saham/domain/model_hasil.dart` (sekitar baris 500-560) masih menghitung `TidakAda` sebagai netral. Ubah: `Ringkasan` punya hitungan `tidakAda` sendiri; total naik + turun + netral + data kurang + tidak ada = 9; `Galat` tetap dihitung data kurang. Perbarui `==`, `hashCode`, `toString`, teks di `teks/teks_teknikal.dart`, chip di `tampilan/halaman_teknikal_saham.dart`, dan tes. Tanpa label "bagus" atau "buruk"; tanda teknikal hanya tampil bila ada.
Spesifikasi bagian 4 masih menyebut pilihan A untuk breakout (menunggu konfirmasi Ikhsan): jangan diubah, laporkan bila kode berbeda.

**A8.2 Android.** Chip "Teknikal saham" di Detail (artboard 13): hanya kondisi yang cocok, dikelompokkan per kategori, chip ringkasan (naik, turun, netral, data kurang, tidak ada), penjelasan singkat bisa dibuka. Pakai ulang domain, teks, dan `adaptor_grafik.dart`; grafik kartu digambar ulang sesuai lebar HP, gerakan hanya tekan lama bila perlu. Tampilan awal 60 bar.

**A8.3 Kartu Teknikal ringkas di Detail.** Nyalakan kartu yang disembunyikan di A6, memakai ringkasan yang sama dengan chip ini.

## Tes
Ringkasan total 9 untuk kasus campuran, semua TidakAda, semua Galat. Widget: hanya kondisi cocok tampil; chip Tidak ada menunjukkan jumlah yang benar; label arah; teks 2,0.

## Selesai bila
analyze bersih, tes hijau (desktop juga, karena domain berubah), tampilan di HP sesuai spesifikasi.
