# A9: Tab Analisa: daftar dan Rincian analisa

---

Repo zyStock-terminal-dashboard, cabang `fitur/android`. Baca `CLAUDE.md`, `docs/2026-12-03/rangkuman-implementasi-app-2026-12-03.md`. A6 hijau. Commit `A9-android: ...`. Tidak push.

## Rancangan: baca dulu
Baca `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` bagian 4 (fakta swing_status) dan 5 (Tab Analisa). Bila prompt ini berbeda dengan rangkuman, ikuti `CLAUDE.md` lalu rangkuman, dan laporkan bedanya.

## Desain: lihat dulu sebelum menulis UI
Sebelum membuat atau mengubah widget apa pun, buka SEMUA gambar ini dengan alat Read dan jelaskan singkat apa yang kamu lihat:
- `docs/android/desain/png/04-analisa-bagian1.png`
- `docs/android/desain/png/04-analisa-bagian2.png`
- `docs/android/desain/png/06-rincian-bagian1.png`
- `docs/android/desain/png/06-rincian-bagian2.png`
- `docs/android/desain/png/08-chart.png`
Ukuran, warna, dan jarak persisnya ada di HTML/CSS artboard yang sama di `docs/android/desain/sumber/`. Aturan bila berbeda ada di `docs/android/desain/README.md`.
Setelah layar jadi, ambil tangkapan layar app (`adb exec-out screencap -p`), bandingkan dengan gambar di atas, dan laporkan bedanya.

## Keadaan data
`swing_status` sudah terpasang (3 Des, `zyStock-machine-learning/sql/012`) dan `SwingRepositoryLive.statusSemua()` membacanya. Kolom yang tersedia ada di `docs/kontrak-data.md` bagian 11 (`swing_analisa`) dan 12 (`swing_status`). Analisa tanpa baris status ditulis "Belum dievaluasi". Jangan menjalankan kueri tanpa izin.

## Baca dulu
`lib/features/swing/*` (data_swing, daftar_saham_swing, panel_hasil_analisa, kartu_level, chart_swing, panel_donat_riwayat, format_swing, pemeriksaan), `lib/core/swing/*`.

## Segmen Analisa (artboard 4)
Daftar saham dianalisa: tag status sentuhan (sembilan status: MENUNGGU, ENTRY, TP1, TP2, SL, TERLEWAT, BATAL, AMBIGU, KEDALUWARSA), tanda "mendekati level" dari kolom `mendekati_level` (dihitung server, jangan dihitung ulang), baris "perlu keputusan" di atas. Tanpa tombol salin permintaan. Tanpa baris status: "Belum dievaluasi". Ketuk ke Rincian.

## Rincian analisa (artboard 6, rute `/analisa?kode=BBCA`)
Keputusan Claude (UP TREND, SIDEWAYS, DOWN TREND, dengan ikon tren/◆), keyakinan 1-5 (menilai rencana, bukan arah), tangga level hanya baca (zona entry, SL, TP1, TP2, R:R), satu baris status sejak analisa ("Harga naik +8,8% sejak analisa"), chart swing dengan garis level berlabel (gerakan sama dengan A6, landscape), Dasar argumen, Batal bila, Pemeriksaan data (bisa dibuka-tutup), donat hasil dan riwayat analisa saham itu. Tampilkan `catatan`, `gap_tanggal`, dan `gap_keterangan` bila ada. Level tidak bisa diedit (K4). Donat tidak menghitung terlewat, batal, kedaluwarsa, ambigu.

## Aturan
Saham terpilih dipakai bersama dengan Detail. Status galat tampil sebagai galat, bukan "tidak ada status". Warna bukan satu-satunya penanda.

## Tes
Sembilan status punya teks tag berbeda; `tidakDikenal`/null jadi "-"; antrean menyingkirkan analisa yang sudah punya pengganti; `?kode=` membuka saham yang benar; tidak ada kontrol edit level atau tombol salin.

## Selesai bila
analyze bersih, tes hijau, data sama dengan desktop untuk saham yang sama.
