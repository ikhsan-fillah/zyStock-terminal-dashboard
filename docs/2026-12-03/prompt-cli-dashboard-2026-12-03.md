# Prompt Claude CLI: app dashboard, status sentuhan dan arah analisa swing

Untuk Ikhsan. Sebelum menempel, salin dua berkas ini ke folder `docs/swing/` di repo `zyStock-terminal-dashboard` (buat foldernya bila belum ada):
- `prompt-flutter-status-swing.md`
- `rangkuman-implementasi-app-2026-12-03.md`

Lalu tempel semua teks di bawah garis ke Claude CLI yang dibuka di folder repo itu. Prompt ini menggantikan "Prompt B" di `serah-terima-claude-cli-2026-12-03.md`.

---

Kamu bekerja di repo zyStock-terminal-dashboard (Flutter desktop, Windows dulu). Baca `CLAUDE.md` di repo lebih dulu; aturan a sampai m berlaku penuh. Lalu baca sampai habis `docs/swing/prompt-flutter-status-swing.md` (kontrak data, enam perubahan, tabel tag) dan `docs/2026-12-03/rangkuman-implementasi-app-2026-12-03.md` (berkas yang berubah dan alasannya). Acuan tampilan: artboard `3b · Analisa swing + status sentuhan` di kanvas Desain Terminal zyStock (https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg) dan halaman Analisa swing yang sudah berjalan di app. Jangan mengubah susunan lain.

## Konteks singkat

Setiap analisa swing Claude punya zona entry, SL, TP1, TP2. Sebuah fungsi SQL di Supabase (dibuat di repo ML, belum terpasang) menghitung status sentuhan tiap analisa tiap malam dan menulisnya ke tabel `swing_status`. Ia juga menambah tiga kolom nullable di `swing_analisa`: `arah` (`naik`, `sideways`, `turun`), `level_batal`, `menggantikan_id`. App hanya MENAMPILKAN hasilnya. App tidak menghitung status dari harga, tidak mengubah level, tidak menulis ke Supabase.

Pemantauan berjalan di database (fungsi SQL + pg_cron), BUKAN edge function, dan belum terpasang. App tidak memanggil edge function untuk ini, tidak memicu evaluasi, dan tidak membuat atau mengubah edge function apa pun.

Keputusan Ikhsan yang sudah final (3 Des 2026): keputusan Claude di judul kartu diganti tiga arah (▲ UP TREND, ◆ SIDEWAYS, ▼ DOWN TREND); untuk DOWN TREND zona entry, SL, dan TP tetap diisi sebagai rencana pantul; analisa baru berupa baris baru, bukan menimpa; TP yang tersentuh sebelum zona entry berstatus TERLEWAT (bukan TP tercapai); kedaluwarsa setelah 10 bar bursa; keyakinan menilai rencana (zona, SL, TP), bukan arah. `arah` dan `level_batal` untuk empat analisa lama diisi di repo ML (langkah terpisah), jadi setelah Tahap B keempatnya tidak lagi "-". Hal lain berstatus USULAN: tulis komentar `USULAN` di kode (aturan m).

## Persiapan

- Buat cabang baru `fitur/swing-status` dari cabang yang sedang aktif. Berkas tak terlacak yang ada (`docs/teknikal-per-saham/`, `flutter_01.png`, `docs/swing/`) bukan hasil kerjamu: jangan di-add. Selalu `git add` per berkas yang kamu ubah.
- Pesan commit `N-swing: ringkasan` (pola yang sudah dipakai di riwayat repo). Satu commit kecil per langkah. Jangan push.
- Sebelum mengubah suatu berkas, baca dulu. Daftar berkas di bawah berasal dari pembacaan 3 Des 2026; kalau kodenya berbeda dari yang kutulis (nama, perilaku), berhenti dan laporkan, jangan menebak (aturan j).
- Kerjakan Tahap A saja. Tahap B baru setelah Ikhsan menulis bahwa migrasi sudah diterapkan.

## TAHAP A: sekarang, dengan data contoh

Jangan membaca `swing_status` atau kolom `arah`, `level_batal`, `menggantikan_id` dari Supabase, dan jangan menambahkannya ke `kolomSwingAnalisa`.

**A1. Istilah dan model**
- `lib/core/swing/istilah_swing.dart`: tambah enum `ArahSwing` (naik, sideways, turun) dengan `dariTeks`, label `UP TREND`, `SIDEWAYS`, `DOWN TREND` dan simbol ▲ ◆ ▼, mengikuti gaya `BiasSwing` dan `HasilSwing`. `ArahSwing.sideways` adalah arah tren, bukan `HasilSwing.sideways` (hasil analisa); jangan dicampur di UI maupun tes.
- Berkas baru `lib/core/swing/status_sentuh.dart`: enum `StatusSentuh` berisi `menungguEntry`, `entryTersentuh`, `tp1Tersentuh`, `tp2Tersentuh`, `slTersentuh`, `terlewat`, `batalSebelumEntry`, `ambigu`, `kedaluwarsa`, ditambah `tidakDikenal`. `dariTeks(String?)` memetakan teks database (`menunggu_entry`, `entry_tersentuh`, dan seterusnya). Null atau teks tak dikenal menjadi `tidakDikenal`, tampil "-", dicatat di log (pakai mekanisme log yang sudah ada di repo; kalau tidak ada, `debugPrint`), dan tidak boleh tampil sebagai status lain. Beri tiap nilai `tag` (MENUNGGU, ENTRY, TP1, TP2, SL, TERLEWAT, BATAL, AMBIGU, KEDALUWARSA) dan `menuntutKeputusan` (benar untuk semua kecuali `menungguEntry` dan `entryTersentuh`). Ini enum kedua selain `segar/sebagian/basi/kosong/dimatikan`; tandai di komentar `PERLU KEPUTUSAN` (aturan e; Ikhsan belum memutuskan apakah digabung).
- Berkas baru `lib/data/models/swing_status.dart`: `SwingStatus` dengan `swingId`, `ticker`, `tanggalAcuan`, `status` (`StatusSentuh`), `entryTanggal`, `tp1Tanggal`, `tp2Tanggal`, `slTanggal`, `batalTanggal`, `gapTanggal`, `gapKeterangan`, `mendekatiLevel`, `barTerakhir`, `catatan`, `dievaluasiPada`. Tanggal dan teks opsional bisa null. Sediakan `dariJson` dan daftar kolom eksplisit (bukan `select *`). Ikuti pola model lain di folder itu.
- `lib/data/models/swing_analisa.dart`: tambah field nullable `id`, `arah` (`ArahSwing?`), `levelBatal` (double?), `menggantikanId`. Jangan mengubah `kunci` ("ticker|tanggal").

**A2. Repository dan provider**
- `SwingRepository`: tambah `Future<List<SwingStatus>> statusSemua()`.
- `swing_repository_contoh.dart`: beri analisa contoh `id` sintetis dan `arah`; sediakan baris status contoh yang mencakup kesembilan status, satu analisa tanpa baris status (tampil "Belum dievaluasi"), dan satu analisa yang punya pengganti (supaya antrean menyingkirkannya). Tombol "Simulasikan hasil masuk" tetap berfungsi.
- `swing_repository_live.dart`: `statusSemua()` mengembalikan daftar kosong, komentar `USULAN: baca swing_status di Tahap B`.
- `lib/features/swing/data_swing.dart`: tambah provider status (mode live dibaca ulang sama seperti `swingDasarProvider`, selang `selangBacaUlangSwing`; galat tidak diulang otomatis dan harus tampil sebagai status galat, bukan sebagai "tidak ada status"), peta status per `swingId`, dan provider antrean: analisa yang statusnya `menuntutKeputusan` dan tidak ada analisa lain yang `menggantikanId`-nya menunjuk `id`-nya.
- Jangan menambah `swing_status` ke `pembaru_live.dart`. Realtime butuh tabel itu didaftarkan di publikasi; status hanya berubah sekali sehari, jadi pembacaan berkala cukup.

**A3. Enam perubahan tampilan**

1. Daftar saham (`daftar_saham_swing.dart`, sekitar baris 170 sampai 299). Ganti hanya cabang tag "$n HARI" dengan tag status sentuhan. Teks bawahnya tetap "23 Nov · 7 hari bursa lalu". Cabang BARU, DIMINTA, BELUM, dan tag hasil selesai tidak berubah. Analisa tanpa baris status: tulis "Belum dievaluasi" (aturan d, bukan "0" atau "kosong").
2. Satu baris status (`panel_hasil_analisa.dart` `_KotakPeringatan`, `lib/core/swing/umur_analisa.dart`). Bila ada baris status: tag, satu kalimat rincian, lalu "Harga ▲ +8,8% sejak analisa (7 hari bursa)." (kalimat harga yang sudah ada, format angka Indonesia). Status yang menuntut keputusan memakai banner kuning seperti sekarang; ENTRY dan MENUNGGU memakai banner netral. Tanpa baris status: banner lama tidak berubah. Kalimat rincian (USULAN, `{d}` = tanggal pendek "26 Nov"):
   - menunggu_entry: "Menunggu harga masuk zona entry."
   - entry_tersentuh: "Zona entry tersentuh {d}." Bila `levelBatal` null tambahkan " Syarat batal belum dicek otomatis."
   - tp1_tersentuh: "TP1 tersentuh {d}." ; tp2_tersentuh: "TP2 tersentuh {d}." ; sl_tersentuh: "SL tersentuh {d}."
   - terlewat: "TP1 tersentuh {d}. Zona entry tidak pernah tersentuh." (pakai TP pertama yang berisi tanggal)
   - batal_sebelum_entry: bila `slTanggal` ada: "SL tersentuh {d} sebelum masuk zona entry."; bila tidak dan `batalTanggal` ada: "Penutupan di bawah {levelBatal} pada {d} sebelum masuk zona entry."
   - ambigu: "SL dan target tersentuh di hari yang sama; urutan tidak diketahui dari data harian." (boleh memakai `catatan`)
   - kedaluwarsa: "Zona entry tidak tersentuh dalam 10 bar bursa."
   Bila `gapKeterangan` ada, tambahkan satu kalimat pendek ("Buka di bawah SL {d}." atau "Buka di atas TP1 {d}.").
3. Antrean (`daftar_saham_swing.dart`, satu baris di ruang kosong di bawah kotak cari): jumlah saham di antrean dan satu tombol "Salin permintaan". Tombol menyalin SATU kalimat berisi daftar kode lewat mekanisme salin yang sudah ada (`permintaan_swing.dart`, `kalimat_permintaan.dart`). Kalimat (USULAN): "Buat analisa swing baru (tanggal baru, jangan menimpa yang lama) untuk KODE1, KODE2 dari data zyStock per penutupan {tanggal}: harga Yahoo, skor ML model aktif, dan broker summary bila ada. Beri arah (naik, sideways, atau turun), zona entry, stop loss, TP1, TP2, tingkat keyakinan, dasar argumen per sumber, dan syarat batal." Antrean kosong: baris disembunyikan atau tertulis "Tidak ada" (pilih mengikuti artboard 3b). Jangan mengubah `rincianSimpanSwing` di Tahap A (lihat Tahap B).
4. Riwayat (`panel_donat_riwayat.dart`, `format_swing.dart`). Kolom HASIL menjadi STATUS dan memakai tag yang sama dengan daftar; kolom BIAS menjadi ARAH dengan teks kecil (`▲ up trend`, `◆ sideways`, `▼ down trend`). `swing_analisa.hasil` tidak ditampilkan di kolom itu. Donat `PanelDonatHasil` tidak berubah dan hanya menghitung hasil selesai; status `terlewat`, `batalSebelumEntry`, `kedaluwarsa`, `ambigu` tidak dihitung ke persen. Belum ada hasil selesai: tetap "-" dan "selesai".
5. Footer (`bar_status.dart`, `data_status.dart`). Baris "Status swing" dengan tag `segar`, `sebagian`, atau `basi` (enum yang sudah ada) dan tanggal evaluasi terakhir. Ikuti pola `statusAnalisaProvider`. Aturan (USULAN): segar bila evaluasi terakhir (`dievaluasiPada` terbaru) sudah mencakup hari bursa terakhir; sebagian bila tertinggal satu hari bursa; basi bila lebih; kosong bila tabel terbaca tetapi tanpa baris. Pakai kalender hari bursa yang sudah ada di repo, jangan membuat sendiri.
6. Judul keputusan (`kartu_level.dart` `KolomKeputusan`, dan teks Semantics-nya). Tampilkan arah: `▲ UP TREND` (hijau), `◆ SIDEWAYS` (netral), `▼ DOWN TREND` (merah). Teks dan tanda tetap ada. Keyakinan, segmen, dan kolom level tidak berubah. Sementara `arah` masih null di data live (Tahap A tidak membacanya), jatuh kembali ke tampilan bias yang sekarang agar app live tidak mundur; beri komentar `USULAN: hapus fallback bias di Tahap B`. Hal yang sama untuk kolom ARAH di Riwayat.

7. Panel ringkas swing di Detail saham (`lib/features/swing/panel_swing_ringkas.dart`, `_Ringkas`; dipakai di `lib/features/detail/tab_detail.dart`) saat ini menampilkan `TagBiasSwing`. Setelah arah ada, halaman Analisa swing akan menulis DOWN TREND sementara Detail masih "MENUNGGU KONFIRMASI" untuk analisa yang sama. Usulan saya ke Ikhsan: ganti hanya tag itu menjadi tag arah dengan teks dan tanda yang sama seperti judul (tag baru `TagArahSwing` di `format_swing.dart`; null = "ARAH: -"), tidak ada perubahan lain di panel itu. **Tanyakan dulu ke Ikhsan; kerjakan hanya bila ia menjawab ya.** Bila belum dijawab, lewati dan laporkan bahwa butir ini belum dikerjakan. Selama `arah` belum dibaca (Tahap A), tag tetap bias seperti sekarang.

Tag status: tiap status punya teks tag berbeda dan tampilan berbeda (aturan e dan f), bukan hanya warna. Pakai komponen `ZyTag` yang sudah ada. Acuan warna dari artboard 3b: TERLEWAT amber, BATAL merah, ENTRY biru. Untuk enam lain pakai pola yang sama (TP1 dan TP2 hijau, SL merah, AMBIGU amber, KEDALUWARSA abu, MENUNGGU netral); tambah varian `ZyTagVarian` hanya bila warna yang dibutuhkan tidak ada, dan catat di laporan. Semantics tiap tag memuat teks status.

**A4. Dokumen dan tes**
- `docs/permintaan-skema.md`: tambah bagian J (aturan k): tabel `swing_status`, tiga kolom `swing_analisa`, fungsi evaluasi, dan jadwal cron, merujuk `docs/swing/` dan menyebut bahwa berkasnya ada di repo ML dan belum diterapkan. Tulis hanya kebutuhan; jangan menulis SQL di repo ini.
- Tes baru: tiap varian `StatusSentuh` punya tag dan tampilan berbeda; null menjadi "-" dan bukan 0; teks tak dikenal tidak membuat app crash, tampil "-", dan tidak tampil sebagai status lain; antrean menyingkirkan analisa yang sudah punya pengganti; kalimat antrean memuat semua kode dan tanggal baru; kolom Riwayat memakai tag yang sama dengan daftar; donat tidak menghitung terlewat, batal, kedaluwarsa, ambigu.
- Perbarui tes yang rusak karena perubahan (kemungkinan di `test/core/swing/swing_test.dart`, `swing_p12_test.dart`, `test/features/swing/layar_swing_test.dart`, `test/data/repositories/repository_data_test.dart`, `test/features/shell/panel_status_test.dart`). Jangan menghapus atau melonggarkan tes untuk mencapai hijau.
- Perbarui `lib/core/swing/README.md` dan `lib/features/swing/README.md` bila memuat daftar berkas.
- Akhir tahap: `flutter analyze` bersih, `flutter test` hijau (aturan l). Bila ada tes gagal, jalankan ulang hanya yang gagal sambil memperbaiki.

## TAHAP B: hanya setelah Ikhsan menulis bahwa migrasi sudah diterapkan

1. Verifikasi skema hidup, baca-saja. Minta Ikhsan memberi izin satu kueri baca-saja ke `information_schema` (atau minta ia menempelkan hasilnya) untuk `swing_status` dan tiga kolom baru `swing_analisa`. Cocokkan nama dan tipe dengan kontrak. Kalau ada yang berbeda: berhenti dan laporkan (aturan i dan j). Jangan membaca data harga.
2. Live: tambah `id, arah, level_batal, menggantikan_id` ke `kolomSwingAnalisa` dan baca `swing_status` dengan kolom eksplisit lewat `statusSemua()`. Hanya `select`. Tanpa `service_role`, tanpa insert, update, delete, upsert, atau rpc.
3. Hapus fallback bias: `arah` null ditulis "-" (aturan d) di judul dan kolom Riwayat. `bias` tidak dipakai lagi untuk tampilan.
4. Gagal memuat status: tampilkan status galat yang jelas, bukan badge kosong.
5. `lib/core/swing/kalimat_permintaan.dart`: ubah `rincianSimpanSwing` dan kalimat "Beri bias, ..." supaya penulis analisa mengisi `arah` (naik, sideways, turun, diputuskan dari chart dan teknikal, bukan menunggu konfirmasi), `level_batal` (hanya untuk syarat "penutupan di bawah X sebelum entry"), dan `menggantikan_id` bila menggantikan analisa lama; `bias` tetap diisi dengan nilai yang diizinkan CHECK lama (`naik` hanya bila arah naik dan zona entry dekat harga acuan, selain itu `menunggu_konfirmasi`). Sesuaikan dengan `format-baris-swing_analisa.md` versi terbaru di repo ML. Lakukan ini paling akhir dan hanya setelah Ikhsan memastikan kolomnya ada; kalau diubah lebih awal, penyimpanan analisa baru gagal. Perbarui tes yang menguji kalimat itu.
6. `docs/kontrak-data.md`: tambah bagian untuk `swing_analisa` (belum tercatat) dan `swing_status`, sesuai skema hidup yang baru diverifikasi. Perbarui bagian J di `docs/permintaan-skema.md` menjadi diterapkan.

## Jangan dilakukan

- Menghitung status dari harga di app; memanggil Yahoo, Google News, CNBC, Gemini, atau Anthropic; membaca `ml_model.params`; memakai `select *`; menulis ke Supabase selain yang sudah diizinkan aturan b.
- Membuat, mengubah, atau men-deploy edge function; memicu fungsi evaluasi dari app.
- Mengubah level entry, SL, TP, `hasil`, atau data analisa; mengubah panel ringkas swing di Detail saham tanpa jawaban ya dari Ikhsan (butir 7); mengubah susunan halaman di luar enam hal tadi.
- Menyelesaikan sendiri keputusan yang masih terbuka: enum sentuhan terpisah atau digabung (aturan e), dan perilaku status saat level disesuaikan di app (`levelDisesuaikanProvider`). Laporkan perilaku yang kamu temukan.

## Laporkan ke Ikhsan

- Apa yang berubah per langkah (commit), hasil `flutter analyze` dan `flutter test`.
- Nama atau perilaku di kode yang berbeda dari dokumen ini.
- Bagaimana tag untuk tiap status terlihat (sebut varian dan warna yang dipakai), dan apakah ada `ZyTagVarian` baru.
- Apakah butir 7 (panel ringkas Detail) sudah dijawab Ikhsan dan dikerjakan, atau dilewati.
- Apa yang tampil di kartu keputusan dan panel ringkas Detail ketika level disesuaikan di app.
- Apa yang menunggu: Tahap B menunggu migrasi dari repo ML.
