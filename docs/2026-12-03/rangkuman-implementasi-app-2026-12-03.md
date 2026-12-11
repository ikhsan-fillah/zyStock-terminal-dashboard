# Rangkuman implementasi di app: status sentuhan dan arah analisa swing (3 Des 2026)

Untuk Ikhsan. Isinya apa yang berubah di app Flutter, dalam urutan kerja, berdasarkan kode asli di `D:\PROJECT\zystock\zyStock-terminal-dashboard` (cabang `fitur/teknikal-saham`, dibaca baca-saja). Prompt siap tempel untuk Claude CLI ada di `prompt-cli-dashboard-2026-12-03.md`. Prompt untuk repo ML (migrasi dan cron) tetap `serah-terima-claude-cli-2026-12-03.md` bagian 6.

## Intinya

App tidak menghitung apa pun dari harga. Ia hanya membaca tabel `swing_status` (diisi fungsi SQL tiap malam) dan kolom baru `arah` di `swing_analisa`, lalu menampilkannya di halaman Analisa swing yang sudah ada. Hanya enam hal yang berubah. Susunan halaman, chart, Pemeriksaan data, Dasar argumen, Batal bila, dan donat hasil tidak disentuh.

Karena kolom dan tabel barunya belum ada di Supabase, pekerjaan dibagi dua tahap. Tahap A bisa jalan sekarang dengan data contoh. Tahap B menunggu migrasi dari repo ML diterapkan dan Ikhsan bilang.

## Enam perubahan tampilan

| # | Perubahan | Berkas yang diubah | Catatan |
|---|---|---|---|
| 1 | Tag status sentuhan menggantikan tag "7 HARI" di kolom STATUS daftar saham | `lib/features/swing/daftar_saham_swing.dart` (sekitar baris 170 sampai 299) | Teks bawahnya tetap "23 Nov · 7 hari bursa lalu". Tag BARU, DIMINTA, BELUM, dan tag hasil selesai tidak berubah. Tanpa baris status: "Belum dievaluasi". |
| 2 | Satu baris status menggantikan banner kuning "Harga bergerak ..." | `lib/features/swing/panel_hasil_analisa.dart` (`_KotakPeringatan`), `lib/core/swing/umur_analisa.dart` | Tag + satu kalimat rincian + "Harga ▲ +8,8% sejak analisa (7 hari bursa)." Status yang menuntut keputusan tetap kuning, ENTRY dan MENUNGGU netral. Tanpa baris status: banner lama tetap. |
| 3 | Antrean "perlu keputusan" satu baris di bawah kotak cari, dengan tombol "Salin permintaan" | `daftar_saham_swing.dart`, `permintaan_swing.dart`, `lib/core/swing/kalimat_permintaan.dart` | Satu kalimat berisi daftar saham, lewat mekanisme salin yang sudah ada. Meminta baris analisa baru dengan tanggal baru, bukan menimpa. |
| 4 | Kolom HASIL di Riwayat menjadi STATUS, kolom BIAS menjadi ARAH | `lib/features/swing/panel_donat_riwayat.dart`, `format_swing.dart` | `swing_analisa.hasil` tidak ditampilkan di kolom itu dan tidak diubah. Donat tetap hanya menghitung hasil selesai. |
| 5 | Baris "Status swing" di footer KESEGARAN DATA | `lib/features/shell/bar_status.dart`, `data_status.dart` | Memakai enum segar, sebagian, basi yang sudah ada, plus tanggal evaluasi terakhir. |
| 6 | Judul "Keputusan Claude" memakai arah: ▲ UP TREND, ◆ SIDEWAYS, ▼ DOWN TREND | `lib/features/swing/kartu_level.dart` (`KolomKeputusan`), `lib/core/swing/istilah_swing.dart` | Teks dan tanda tetap ada, warna bukan satu-satunya penanda. Keyakinan, segmen, dan kolom level tidak berubah. |

Sembilan tag status: MENUNGGU, ENTRY, TP1, TP2, SL, TERLEWAT, BATAL, AMBIGU, KEDALUWARSA. Semuanya menuntut keputusan kecuali MENUNGGU dan ENTRY. Artboard 3b hanya menggambar tiga (TERLEWAT, BATAL, ENTRY) karena itu yang muncul pada empat analisa nyata.

## Berkas baru dan perubahan di bawahnya

- `lib/core/swing/status_sentuh.dart` (baru): enum `StatusSentuh` dengan sembilan nilai ditambah `tidakDikenal`. Teks dari database yang tidak dikenal menjadi `tidakDikenal` (tampil "-", tercatat di log), bukan status lain.
- `lib/data/models/swing_status.dart` (baru): model satu baris `swing_status`.
- `istilah_swing.dart`: enum `ArahSwing` (naik, sideways, turun). Nama `sideways` di sini arah tren, berbeda dari `HasilSwing.sideways` (hasil analisa); jangan dicampur.
- `lib/data/models/swing_analisa.dart`: tambah `id`, `arah`, `levelBatal`, `menggantikanId` (semua nullable). Saat ini model belum punya `id`, padahal `swing_status` dicocokkan lewat `swing_id`.
- `SwingRepository` (+ `_contoh` dan `_live`): tambah `statusSemua()`. Di mode live Tahap A mengembalikan daftar kosong.
- `data_swing.dart`: provider status (dibaca ulang tiap 30 detik di mode live, sama seperti analisa), peta status per `swing_id`, dan provider antrean. Antrean berisi analisa yang statusnya menuntut keputusan dan belum punya baris pengganti (`menggantikan_id` baris lain yang menunjuk id-nya).
- `pembaru_live.dart` tidak diubah: status hanya berubah sekali sehari, jadi pembacaan 30 detik cukup, dan Realtime butuh `swing_status` didaftarkan di publikasi (`sql/011`).

## Dua tahap

**Tahap A, sekarang.** Model, enum, tampilan enam hal, data contoh yang mencakup kesembilan status, dan tes. Tidak membaca tabel atau kolom baru dari Supabase. Selama arah masih kosong (live belum membacanya), judul dan kolom Riwayat jatuh kembali ke tampilan bias yang sekarang, supaya app live tidak mundur. Fallback itu diberi komentar `USULAN` dan dihapus di Tahap B.

**Tahap B, setelah migrasi diterapkan dan Ikhsan bilang.** Verifikasi skema hidup (baca-saja), tambah `id, arah, level_batal, menggantikan_id` ke `kolomSwingAnalisa` dan kolom eksplisit `swing_status` (tanpa `select *`), status galat yang jelas bila gagal baca, hapus fallback bias, lalu perbarui `kalimat_permintaan.dart`. Bagian terakhir itu harus belakangan: `rincianSimpanSwing` di berkas itu sekarang menyuruh penulis analisa mengisi `bias` hanya `naik` atau `menunggu_konfirmasi`. Kalimat yang disalin app itulah yang mengarahkan Claude CLI saat menulis, jadi kalau diubah sebelum kolom ada, penyimpanan analisa baru akan gagal.

## Dokumen yang ikut diperbarui

- `docs/permintaan-skema.md`: bagian J baru berisi kebutuhan `swing_status` dan tiga kolom (aturan k). Dikerjakan di Tahap A.
- `docs/kontrak-data.md`: bagian baru untuk `swing_analisa` dan `swing_status`, ditandai USULAN. Saat ini `swing_analisa` belum tercatat di berkas itu. Diisi final di Tahap B setelah skema hidup diverifikasi.

## Yang sengaja tidak berubah

Pemeriksaan data, kolom level dan R:R, grafik, Dasar argumen, Batal bila, donat "Hasil analisa selesai", sistem tombol "Minta analisa", enum status data (aturan e), dan penulisan ke Supabase (tidak ada).

## Jawaban Ikhsan 3 Des 2026 dan yang masih terbuka

Sudah diputuskan:
1. **Backfill empat analisa lama: disetujui.** Nilainya: `arah` BBCA naik; MMIX, CBRE, COCO turun. `level_batal` MMIX 330, CBRE 350, dan COCO 67. COCO baru saya temukan saat memeriksa ulang isi `syarat_batal` (usul awal saya hanya menyebut CBRE dan MMIX), jadi nilai ketiga ini perlu dilihat Ikhsan di SQL-nya. SQL ada di `draf-isi-arah-analisa-lama-2026-12-03.sql`, diuji lokal, dan dijalankan CLI repo ML setelah migrasi terverifikasi (Prompt A langkah 6), dengan SQL ditampilkan dulu. Akibatnya setelah Tahap B keempat analisa punya arah, bukan "-".
2. **Tiga default final:** TP tersentuh sebelum zona entry = `terlewat`; kedaluwarsa 10 bar bursa; keyakinan menilai rencana (zona, SL, TP), bukan arah.

Masih terbuka:
3. **Panel ringkas swing di Detail saham** (`panel_swing_ringkas.dart`) memakai `TagBiasSwing`. Rekomendasi saya: ikut arah, hanya satu tag itu yang diganti. Alasannya konsistensi: tanpa itu halaman Analisa swing menulis DOWN TREND sementara Detail menulis "MENUNGGU KONFIRMASI" untuk analisa yang sama. Ini di luar enam perubahan semula, jadi di prompt ditandai butir 7 dan CLI diminta bertanya dulu sebelum mengerjakan.
4. **Level yang disesuaikan di app** tidak memengaruhi `swing_status` (dihitung dari level tersimpan). Default: tidak diubah; CLI melaporkan seperti apa tampilannya.
5. **Enum sentuhan terpisah dari enum data** (aturan e). Default: terpisah, ditandai `PERLU KEPUTUSAN` di kode.

## Soal edge function

Pembaruan otomatis belum terpasang, baik sebagai edge function maupun cron (dicek ulang 3 Des 2026 sekitar 14.42 WIB: 21 job cron dan 19 edge function, tak satu pun untuk swing). Rancangannya memang bukan edge function, melainkan fungsi SQL + pg_cron, karena hitungannya hanya membaca dua tabel di database yang sama. Prompt untuk repo ML sekarang menyatakan ini eksplisit: dilarang membuat atau mengubah edge function, dan di akhir CLI memeriksa bahwa daftar edge function tidak berubah. Prompt dashboard juga menyatakan app tidak memanggil edge function untuk ini.

## Urutan

1. Tempel Prompt B (`prompt-cli-dashboard-2026-12-03.md`) di CLI repo dashboard. Tahap A tidak menunggu apa pun.
2. Salin `draf-status-swing-2026-12-03.sql`, `draf-isi-arah-analisa-lama-2026-12-03.sql`, `serah-terima-claude-cli-2026-12-03.md`, dan `format-baris-swing_analisa.md` ke `docs/swing/` repo ML, lalu tempel Prompt A (migrasi, uji kering, tunggu "setuju", backfill, cron). Boleh bersamaan dengan langkah 1.
3. Setelah migrasi dan cron beres: beri tahu CLI dashboard untuk lanjut ke Tahap B.
4. Backfill `arah` dan `level_batal` jalan di repo ML sebagai langkah 6 Prompt A, sebelum cron dijadwalkan.
