# Prompt untuk sisi app Flutter: badge status analisa swing

Untuk dijalankan di repo `zystock-terminal-dashboard` **setelah** tabel `swing_status` diterapkan oleh thread ML dan Ikhsan menyetujui. Sebelum itu, hanya kerjakan bagian A (model dan tampilan dengan data tiruan).

---

Kamu bekerja di repo terminal dashboard saham IDX (Flutter desktop, Windows dulu). Baca `CLAUDE.md` di repo lebih dulu. Aturannya berlaku penuh.

## Konteks

Setiap analisa swing yang dibuat Claude punya level entry (zona bawah dan atas), SL, TP1, dan TP2. Setelah harga akhir hari masuk, sebuah fungsi di Supabase menghitung status sentuhan untuk tiap analisa dan menulisnya ke `swing_status`. App hanya **menampilkan** status itu. App tidak menghitung apa pun dari harga, tidak memanggil Yahoo, dan tidak mengubah analisa. Level entry, SL, dan TP tidak diganti otomatis. Ikhsan yang memutuskan apakah minta analisa ulang lewat tombol yang sudah ada (menyalin kalimat permintaan ke clipboard).

Ini status **sentuhan**, bukan status data. Jangan campur dengan enum data (`segar`, `sebagian`, `basi`, `kosong`, `dimatikan`). Lihat bagian "Yang perlu diputuskan" di bawah.

## Kontrak data (USULAN, verifikasi dulu)

Tabel `swing_status`, satu baris per `swing_id` (= `swing_analisa.id`):
- `swing_id`, `ticker`, `tanggal_acuan` (date)
- `status` (text): `menunggu_entry`, `entry_tersentuh`, `tp1_tersentuh`, `tp2_tersentuh`, `sl_tersentuh`, `terlewat`, `batal_sebelum_entry`, `ambigu`, `kedaluwarsa`
- `entry_tanggal`, `tp1_tanggal`, `tp2_tanggal`, `sl_tanggal`, `batal_tanggal`, `gap_tanggal` (date, nullable). `batal_tanggal` diisi bila `batal_sebelum_entry` karena penutupan di bawah `level_batal`; bila karena SL, yang terisi `sl_tanggal`.
- `gap_keterangan` (text, nullable): `buka_di_bawah_sl`, `buka_di_atas_tp1`
- `mendekati_level` (bool)
- `bar_terakhir` (date, nullable), `catatan` (text, nullable), `dievaluasi_pada` (timestamptz)

**Sebelum menulis kode**, buka skema hidup (baca-saja) dan cocokkan nama dan tipe. Kalau berbeda dari daftar ini, berhenti dan laporkan. Jangan menebak (aturan j dan i di CLAUDE.md).

Akses: hanya `select`, lewat RLS (baris milik sendiri). Jangan pakai `service_role`, jangan pakai `insert`, `update`, `delete`, `upsert`, atau `rpc` yang menulis.

## Tugas A: model dan tampilan (bisa dikerjakan sekarang)

1. Buat `SwingStatusSentuh` sebagai sealed class (atau enum) dengan satu varian per status di atas. Pemetaan dari teks ke varian harus punya `default` yang **tidak** diam-diam: status tak dikenal menjadi varian `tidakDikenal` yang tampil sebagai "-" dan tercatat di log.
2. Tiap status punya **tag teks** yang terlihat (aturan f: warna bukan satu-satunya penanda). Contoh: `TP2 tersentuh`, `SL tersentuh`, `Menunggu entry`. Naik dan turun memakai ▲ ▼ dan tanda +/−.
3. Tiap status punya tampilan sendiri. Ini wajib untuk panel baru (aturan e): masing-masing dengan teks dan bentuk yang berbeda, tidak cukup dengan warna.
4. Tombol **"Minta update"** hanya menonjol untuk status yang menandakan keputusan: `entry_tersentuh`, `tp1_tersentuh`, `tp2_tersentuh`, `sl_tersentuh`, `ambigu`, `terlewat`. Untuk status lain, tombol tetap ada tetapi tidak menonjol. Pakai tombol yang sudah ada, jangan buat yang baru.
5. Tampilan **belum dievaluasi** bila tidak ada baris `swing_status` untuk analisa itu. Teks: "Belum dievaluasi". Bukan "0", bukan "kosong" (aturan d).
6. Level yang null ditulis "-". Angka pakai format Indonesia: titik ribuan, koma desimal, minus U+2212 (aturan g). Harga mengikuti tick IDX.
7. Scrollbar disembunyikan di semua halaman, area tetap bisa digulir (aturan h).
8. Teks antarmuka dalam Bahasa Indonesia. Istilah teknis (TP, SL, entry) tetap.

Uji wajib untuk bagian A:
- Setiap status punya tampilan dan tag yang berbeda (uji per varian).
- Null menjadi "-", bukan 0.
- Status tak dikenal tidak membuat app crash dan tidak tampil sebagai status lain.

## Tugas B: membaca dari Supabase (setelah tabel ada)

1. Repository baca: `swing_status` dibaca bersama `swing_analisa` lewat `swing_id`. Pilih kolom secara eksplisit. Jangan pakai `select *`.
2. Tampilkan badge di daftar analisa dan di Detail. Gunakan state provider yang sudah ada untuk daftar analisa. Jangan buat jalur baca baru yang duplikat.
3. Saat gagal memuat, tampilkan status error yang jelas, bukan badge kosong.
4. Tidak ada penulisan dari app.

## Yang tidak boleh dilakukan

- Tidak menghitung status dari harga di app. Status datang dari tabel.
- Tidak mengubah level entry, SL, TP, atau `hasil` di `swing_analisa`.
- Tidak memanggil Yahoo, Google News, CNBC, Gemini, atau Anthropic.
- Tidak membaca kolom `params` tabel ML.

## Yang perlu diputuskan Ikhsan dulu (jangan diselesaikan sendiri)

- **Enum sentuhan terpisah atau digabung?** CLAUDE.md aturan e meminta satu enum status untuk panel. Status sentuhan ini enum kedua. Sampai diputuskan, bagian A ditulis dengan enum terpisah dan ditandai `PERLU KEPUTUSAN`.
- **Status `terlewat`** (TP tersentuh sebelum entry): DIPUTUSKAN Ikhsan 3 Des 2026, tampil sebagai setup yang terlewat, bukan sebagai TP tercapai. Kedaluwarsa 10 bar bursa juga final.

## Verifikasi

- `flutter analyze` bersih.
- `flutter test` hijau.
- Commit kecil berpesan `N-swing: ...` (pola yang dipakai di riwayat repo, CLAUDE.md aturan l). Jangan push kecuali diminta.
- Catatan di komentar kode untuk hal yang masih USULAN: tulis `USULAN`.

## Laporkan ke Ikhsan

- Hasil bagian A, dan apakah kontrak `swing_status` cocok dengan skema hidup.
- Daftar nama yang berbeda dari kontrak di atas, kalau ada.

---

## Tambahan 3 Des 2026 (diringkas, menggantikan versi sebelumnya). Acuan tampilan: artboard `3b · Analisa swing + status sentuhan` di kanvas Desain Terminal zyStock

Dasar tampilannya adalah halaman Analisa swing yang sudah berjalan di app (tangkapan layar Ikhsan, 3 Des). Jangan ubah susunan lain. Yang berubah hanya enam hal berikut, dan setiap hal bisa dilepas sendiri-sendiri bila Ikhsan menolaknya.

1. **Kolom STATUS di daftar saham** menampilkan tag status sentuhan, bukan tag "7 HARI". Teks pendampingnya tetap "23 Nov · 7 hari bursa lalu". Saham tanpa analisa tetap "BELUM". Status belum ada di `swing_status` ditulis "Belum dievaluasi" (aturan d), bukan "0" atau "kosong".
2. **Banner kuning "Harga bergerak ..."** diganti satu baris: tag status + satu kalimat rincian + "Harga ▲ +8,8% sejak analisa (7 hari bursa)." Status yang menuntut keputusan memakai banner kuning yang sama seperti sekarang; `entry_tersentuh` dan `menunggu_entry` memakai banner netral.
3. **Antrean "perlu keputusan"** satu baris di ruang kosong di bawah kotak cari: jumlah saham yang statusnya menuntut keputusan dan satu tombol "Salin permintaan" yang menyalin SATU kalimat berisi daftar saham itu lewat mekanisme salin yang sudah ada. Kalimatnya meminta baris analisa BARU dengan tanggal baru, bukan menimpa.
4. **Kolom HASIL di Riwayat** menjadi STATUS dan memakai tag yang sama dengan daftar. `swing_analisa.hasil` tidak diubah dan tidak ditampilkan di kolom itu (semuanya masih `berjalan`, keputusan D5 belum diambil).
5. **Baris "Status swing"** di footer KESEGARAN DATA dengan tag segar, sebagian, atau basi (enum yang sudah ada, aturan e), plus tanggal evaluasi terakhir.
6. **Judul "Keputusan Claude" dan kolom BIAS di Riwayat** memakai `arah` (permintaan Ikhsan 3 Des): `▲ UP TREND`, `◆ SIDEWAYS`, `▼ DOWN TREND` (hijau, netral, merah; teks dan tanda ▲ ▼ ◆ tetap ada, warna bukan satu-satunya penanda, aturan f). Kolom Riwayat berjudul ARAH dengan teks kecil (`▲ up trend`, dst.). Keyakinan, segmen, dan kolom level tidak berubah. Bila `arah` null (analisa lama) setelah Tugas B: tulis "-" (aturan d), jangan menampilkan `bias` lama di judul. `bias` tidak dipakai lagi untuk tampilan setelah `arah` ada.

Tidak berubah dari app yang sekarang: Pemeriksaan data, keyakinan dan kolom level di Keputusan Claude, grafik, Dasar argumen tiga kolom, Batal bila, dan donat "Hasil analisa selesai". Donat tetap hanya menghitung hasil yang selesai. Status `terlewat`, `batal_sebelum_entry`, `kedaluwarsa`, dan `ambigu` TIDAK dihitung ke persen hasil. Bila belum ada hasil selesai, tampilannya tetap "-" dan "selesai".

### Tag status (USULAN, tiap status wajib punya teks tag yang berbeda; warna bukan satu-satunya penanda)

| Status | Tag | Menuntut keputusan |
|---|---|---|
| `menunggu_entry` | MENUNGGU | tidak |
| `entry_tersentuh` | ENTRY | tidak |
| `tp1_tersentuh` | TP1 | ya |
| `tp2_tersentuh` | TP2 | ya |
| `sl_tersentuh` | SL | ya |
| `terlewat` | TERLEWAT | ya |
| `batal_sebelum_entry` | BATAL | ya |
| `ambigu` | AMBIGU | ya |
| `kedaluwarsa` | KEDALUWARSA | ya |

Artboard 3b hanya menggambar tiga dari sembilan (TERLEWAT, BATAL, ENTRY), karena itu yang muncul pada empat analisa nyata. Enam tag lain mengikuti pola yang sama dan warnanya diputuskan saat implementasi.

### Belum dikerjakan, menunggu keputusan Ikhsan

- **Kolom `arah`, `level_batal`, `menggantikan_id`** belum ada di database. Jangan dibaca sebelum migrasi diterapkan dan skema hidup diverifikasi (Tugas B). Sebelum itu, kerjakan tampilan dengan data tiruan (Tugas A). Selama `arah` belum dibaca dari database, judul dan kolom Riwayat memakai tampilan `bias` yang sekarang sebagai fallback sementara (komentar `USULAN`), supaya app live tidak mundur. Fallback itu dihapus di Tugas B; sesudahnya `arah` null ditulis "-". `tipe_entry` ditunda dan tidak digambar.

Pembagian tahap, daftar berkas, dan urutan commit ada di `../2026-12-03/rangkuman-implementasi-app-2026-12-03.md` dan `../2026-12-03/prompt-cli-dashboard-2026-12-03.md`. Kalau ada perbedaan, dua berkas itu yang berlaku.
- **Antrean** tahu bahwa sebuah analisa sudah punya pengganti dari `menggantikan_id` baris lain yang menunjuk id-nya. Saham dengan status yang menuntut keputusan dan belum punya pengganti masuk hitungan.
- **Peringatan syarat batal**: sampai `level_batal` diisi untuk sebuah analisa, kalimat banner untuk `entry_tersentuh` memuat "Syarat batal belum dicek otomatis". Setelah diisi, fungsi di database yang menghasilkan `batal_sebelum_entry`.
