# Prompt CLI: sisa implementasi artboard Android, 13 Desember 2026 (revisi 2)

Untuk dijalankan di laptop, di folder `D:\PROJECT\zystock\zyStock-terminal-dashboard`, cabang `fitur/android-ux-20261211` (atau cabang turunannya).
Dasar: `docs/2026-12-13/rangkuman-detail-implementasi-mobile-2026-12-13.md` (tabel per artboard, koreksi, dan keputusan).

---

## Aturan tetap (wajib dibaca dulu)

1. Baca `CLAUDE.md` di root repo. Aturan a sampai m berlaku penuh.
2. Aplikasi hanya membaca Supabase. Satu-satunya penulisan yang diizinkan: `watchlist` milik sendiri (aturan b). Jangan tambah penulisan lain.
3. Tidak ada `service_role`, kunci Gemini, kunci Claude, atau kata sandi di kode atau repo. `env/app.json` tidak boleh masuk git.
4. Jangan mengarang nama tabel atau kolom. Rujukan hanya `docs/kontrak-data.md` dan Lampiran B di `docs/fase1/prompt-fase1-build.md`. Bila tidak ada di sana, tulis PERLU DICEK dan berhenti.
5. Kode HP hanya di `lib/features/seluler/`, `lib/ui/tema_seluler/`, `lib/data/seluler/`, `lib/core/seluler/`, dan yang dipakai bersama di `lib/bersama/`. Jangan impor `lib/features/shell/` atau tema desktop. Jangan menyebar `Platform.isAndroid`.
6. **Desktop tidak boleh berubah.** Jangan ubah `lib/core/format/format_ringkas.dart`, getter `ikon` di `lib/core/status/freshness_status.dart`, atau widget desktop yang memakainya. Bila sebuah perubahan menyentuh kode yang dipakai bersama, berhenti dan laporkan dulu.
7. Angka: data yang ada dan bernilai nol ditulis "0". Data yang tidak ada ditulis "-". Format Indonesia, minus "−".
8. Naik dan turun di HP memakai ikon garis tren berlabel, tanda +/− tetap, netral tetap ◆.
9. Tidak ada push. Tidak ada PR kecuali diminta.
10. Setiap tahap: `flutter analyze` bersih, `flutter test` hijau, commit kecil dengan pola `SAn: ringkasan`.
11. Jangan menulis nama model AI atau ID model di kode, komentar, atau berkas yang di-commit.
12. Keputusan yang masih USULAN ditandai komentar "USULAN" di kode.
13. Jangan jalankan `flutter build` kecuali diminta.

---

## Tahap kecil, urut

### SA1. Tes 200%, angka ringkas, dan glif dimatikan

Tiga pekerjaan kecil, satu commit.

**a. Tes skala teks 2.0 untuk Masuk dan Jurnal.**
Pola yang dipakai: `test/features/seluler/analisa_seluler_test.dart:385-386` dan `layar_notifikasi_test.dart:318-330`. Tambah tes `testWidgets` dengan skala 2.0 untuk:
- Layar Masuk (`lib/features/seluler/layar_masuk.dart`)
- Layar Jurnal (`lib/features/seluler/layar_jurnal_hp.dart`)

Selesai bila tes hijau dan tidak ada overflow. Bila ada overflow, perbaiki di widget (jangan mengecilkan teks secara paksa), tulis apa yang diubah.

**b. Angka ringkas HP: verifikasi saja.**
Fungsi HP `teksRingkasHp` di `lib/core/seluler/tab_ihsg.dart:105-117` sudah memakai rb, jt, M, T. Cari tesnya (`grep -rn teksRingkasHp test/`). Bila sudah ada, cukup catat. Bila belum ada tes untuk satuan rb, jt, M, T, tambahkan tes di `test/core/seluler/` (nilai 0, 999, 1.500, 2.500.000, nilai negatif, null). Jangan mengubah `teksRingkasHp` kecuali tes memperlihatkan bug, dan jangan menyentuh `format_ringkas.dart`.

**c. Glif dimatikan di HP: ⊘.**
PUTUSAN 7 Des 2026: di HP status dimatikan memakai ⊘. Desktop tetap.
- Di `lib/core/status/freshness_status.dart:73`, getter `ikon` untuk `dimatikan` masih `○`. Jangan ubah getter itu (dipakai desktop).
- Cari semua widget HP yang menampilkan ikon status: `grep -rn "\.ikon" lib/features/seluler lib/ui/tema_seluler` dan `ZyStatusTag` yang dipakai di HP.
- Tambah fungsi baru khusus HP, misalnya `ikonStatusHp(FreshnessStatus s)` di `lib/ui/tema_seluler/`, yang mengembalikan ⊘ untuk dimatikan dan sama dengan getter lain untuk status lain.
- Ganti pemakaian di widget HP ke fungsi baru. Bila `ZyStatusTag` (`lib/ui/komponen/zy_status_tag.dart`) dipakai bersama, jangan ubah perilakunya untuk desktop. Tambahkan parameter opsional atau pembungkus HP, dan laporkan pilihan itu.
- Tes: status `dimatikan` di HP tampil ⊘ dan berbeda dari `kosong` (○). Desktop tetap ○ (tes yang ada tidak boleh berubah).

**d. Teks prob_up di lembar istilah.**
`lib/core/seluler/istilah.dart:39-41` sudah menjelaskan bahwa prob_up adalah peluang menyentuh batas atas lebih dulu, bukan peluang naik. Ubah "Bandingkan dengan base rate 0,27, bukan 0,5." menjadi "Bandingkan dengan base_rate sekitar 0,27." (aturan proyek). Tambah tes teks bila belum ada.

Selesai bila `flutter analyze` bersih, `flutter test` hijau, commit `SA1: tes 200%, angka ringkas, glif dimatikan HP, teks prob_up`.

### SA2. Logo Z naik di Masuk, dan keadaan pertama kali

**a. Logo Z naik di layar Masuk.**
Aset sudah ada sebagai vektor: `android/app/src/main/res/drawable/ic_launcher_depan.xml` (konsep A "Z yang naik", K13). Di Flutter, vektor Android tidak bisa dipakai langsung. Langkah:
1. Baca `pathData` dari `ic_launcher_depan.xml` (ada dua `<path>`).
2. Buat widget logo di `lib/ui/tema_seluler/logo_seluler.dart` dengan `CustomPainter` yang menggambar path itu, skala dari ukuran yang diberikan, dan warna dari `WarnaSeluler`.
3. Pasang di `lib/features/seluler/layar_masuk.dart` di atas judul "Masuk", ukuran kira-kira 64 dp. Pastikan `Semantics` berlabel "Logo zyStock".
4. Tes: logo tampil di Masuk (`find.byType` atau `find.bySemanticsLabel`).
5. Bila `pathData` tidak bisa diurai atau bentuknya tidak jelas, berhenti dan tanya lokasi aset (`docs/android/logo` atau `Logo.dc.html` di kanvas).

**b. Keadaan pertama kali (artboard 2). PUTUSAN 13 Des 2026 (ikut rekomendasi).**
Aturan: HP hanya membaca. Tidak ada tombol tambah watchlist di HP (PUTUSAN K, 6 Des 2026).
1. Tampilkan keadaan kosong di tab IHSG, di atas Peta panas, saat Watchlist saya belum berisi saham berdata broker (`lib/features/seluler/data_tab_ihsg.dart:185-196` dan `layar_peta_panas.dart:372` sebagai rujukan teks).
2. Isi keadaan kosong: keterangan bahwa watchlist diatur dari aplikasi desktop, dan dua tombol: "Buka Cari" (lembar Cari di tab IHSG, `lembar_cari.dart`) dan "Buka Peta panas" (`rutPetaPanasSeluler` = `/ihsg/peta`).
3. Jangan ada tombol tambah atau hapus watchlist.
4. Tes: keadaan kosong tampil saat tidak ada saham berdata broker, dan tombol mengarah ke tujuan yang benar.

Selesai bila analyze bersih, test hijau, commit `SA2: logo Masuk, keadaan kosong watchlist`.

### SA3. Sisa notifikasi artboard 29

Empat pekerjaan, satu commit.

**a. Perhatian baru masuk ke teks ringkas notifikasi.**
Di `lib/core/seluler/teks_ringkasan.dart`, `potonganHal` (baris 64-75) belum memuat perhatian. Tambahkan potongan untuk `BagianRingkasan.perhatian` dengan bentuk singkat, misalnya "KODE perhatian baru", pakai `b.kode` dan batas tiga potongan seperti sekarang. Teks lengkap di `panjang` (baris 178-179) tidak diubah.
Tes: notifikasi dengan hanya perhatian menghasilkan `singkat` yang menyebut perhatian.

**b. Jadwal dan teks waktu notifikasi: 21.45 WIB, batas tunggu 22.15 WIB. PUTUSAN Ikhsan 13 Des 2026.**
Ini tahap langsung. Jam dimajukan dari 21.30 ke 21.45 dan batas tunggu dari 22.30 ke 22.15. Alasan: status level swing dihitung cron 21.30 WIB (14:30 UTC, `zyStock-machine-learning/sql/012_swing_status_dan_arah.sql`) dan sinyal masuk 21.05 WIB, jadi isi notifikasi tetap lengkap.

Ubah:
1. `lib/core/seluler/jadwal_ringkasan.dart:9`: `menitMulaiPeriksa = 21 * 60 + 45`. Perbarui komentar di `:7` menjadi "21.45 WIB".
2. `lib/core/seluler/jadwal_ringkasan.dart:12`: `menitBatasTunggu = 22 * 60 + 15`. Perbarui komentar di `:11` menjadi "22.15 WIB". Komentar `:22` dan `:41` ("sebelum 21.30", "22.30 WIB atau lebih") ikut diubah.
3. Teks "sekitar 22.00 WIB" menjadi "21.45-22.15 WIB" di tiga tempat:
   - `lib/data/seluler/pengirim_notifikasi.dart:93` (deskripsi kanal)
   - `lib/features/seluler/komponen_notifikasi.dart:160`
   - `lib/features/seluler/layar_pengaturan.dart:175`
4. Komentar di `lib/data/seluler/pemeriksa_malam.dart:118` ("belum 22.30") dan `:174` (jadwal) ikut diperbarui.
5. Perbarui tes: `test/core/seluler/jadwal_ringkasan_test.dart` (ada tes jam, misalnya baris 25 "15.00 UTC adalah 22.00 WIB"; sesuaikan batas 21.45 dan 22.15). Tes yang memeriksa teks lama juga diperbarui.

Cari tempat lain yang memakai jam lama dengan `grep -rn "21.30\|22.30\|1290\|1350" lib test`, lalu laporkan hasilnya. Jangan mengubah jadwal pekerjaan pg_cron di server.

**c. Deep link "ringkasan" saat peluncuran dingin dan saat app di latar: tes.**
Kode sudah tersambung (`lib/features/seluler/kerangka_seluler.dart:80-88`, `_ikuti` membuka `rutRingkasanSeluler`). Tes ketukan sudah ada (`layar_notifikasi_test.dart:305`). Tambahkan tes untuk peluncuran dingin: `dengarkan` mengembalikan `BukaRingkasan`, lalu aplikasi berakhir di `/ihsg/ringkasan`. Bila tes sulit dibuat karena plugin, catat dan laporkan, jangan menulis tes palsu.

**d. Kalimat status level swing: verifikasi.**
`potonganHal` sudah memuat status (`teks_ringkasan.dart:65-66`). Cukup periksa dengan tes bahwa status level berubah muncul di `singkat`. Catat hasilnya.

Selesai bila analyze bersih, test hijau, commit `SA3: notifikasi artboard 29 (perhatian, waktu, deep link)`.

### SA4. Izin notifikasi: layar penjelasan sekali. PUTUSAN 13 Des 2026 (disetujui)

Isi:
- Layar penjelasan sendiri, muncul sekali: saat pertama kali menyalakan notifikasi, atau setelah login pertama. Isi mengikuti `komponen_notifikasi.dart:150-165`.
- Lalu dialog sistem.
- Android 12 ke bawah: lewati penjelasan dan dialog (izin notifikasi tidak diminta di versi itu).

Buat layar, pasang di alur saklar, tambah tes untuk keadaan sudah ditanya dan Android 12. Selesai bila analyze bersih, test hijau, commit `SA4: layar penjelasan izin notifikasi`.

---

## Tahap yang tetap ditunda (jangan dikerjakan)

- **Pilih sektor** (artboard 8): menunggu tabel sektor (`sektor_master`, `emiten_sektor`) terisi dan sumber klasifikasi diverifikasi. Thread ML.
- **Widget layar utama** (artboard 35): ditunda, harus native.
- **Artboard 24 sampai 28** (analisa otomatis): di luar cakupan.

## Masih terbuka (jangan diputuskan sendiri)

- K16, K17, K18, K19 (rangkuman 7 Des).
- K21: Sinyal naik dan turun belum diuji (`lib/core/seluler/saring.dart:22, 25`).

## Pemeriksaan manual oleh Ikhsan di HP (bukan tahap kode)

Daftar ini tidak dikerjakan CLI. Cek di HP dan bandingkan dengan kanvas, lalu catat temuan:
- Artboard 4: hero lavender, 5 baris Watchlist, tombol Lihat semua, chip Saring.
- Artboard 5: skala warna, jumlah tingkat (9 tingkat).
- Artboard 9: teks istilah.
- Artboard 12: tampilan Cari saat mengetik.
- Artboard 13: rentang chart 7H, 1B, 3B.
- Artboard 16: chart saat miring.
- Artboard 17: tab Teknikal saham.
- Artboard 20: arah Sideways dan hero Perlu keputusan.
- Artboard 21: kotak keyakinan ink.
- Artboard 30: Ringkasan malam.
- Dock pil 3 tab.

---

## Laporan

Setelah tiap tahap selesai, catat di `docs/2026-12-13/hasil-sisa-artboard-2026-12-13.md`:
1. Nomor tahap (SA1 sampai SA4) dan status (selesai, diblokir, atau ditunda).
2. Daftar berkas yang diubah.
3. Hasil `flutter analyze` dan `flutter test` (jumlah tes lulus).
4. Hash commit dan pesannya. Tidak ada push.
5. Pertanyaan untuk Ikhsan bila ada tahap yang diblokir.
