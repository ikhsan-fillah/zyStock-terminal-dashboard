# Aturan umum (berlaku di semua tahap)

## Berjalan terus (PUTUSAN Ikhsan 31 Des 2026 15.29 WIB)
1. Kerjakan 0, M1 sampai M11, Z1, dan Z2 berurutan dalam satu jalan. Jangan berhenti, meminta persetujuan, atau menutup giliran di antara tahap. Berhenti hanya sesudah Z2.
2. Untuk paket ini, kata "berhenti dan laporkan" di aturan i dan j CLAUDE.md dijalankan begini: jangan menebak dan jangan mengarang; tulis di "PERLU DICEK" pada `progres.md`, lewati **bagian kecil itu** (tampilkan "-" atau biarkan perilaku lama), lalu lanjut.
3. Bila dokumen berbeda dari kode dan pilihannya aman serta mudah diubah, pakai cara yang paling dekat dengan kode yang ada, dan catat di "Keputusan kecil yang saya ambil".
4. Yang tetap dilarang tanpa izin Ikhsan, dan tidak boleh diakali: menjalankan SQL (juga lewat MCP), menulis ke Supabase, push, PR, merge, menghapus berkas yang bukan buatan paket ini, `git reset --hard`, `git stash`, `git clean`, menambah paket, mengubah penandatanganan APK, menampilkan isi `env/app.json`. Pekerjaan yang membutuhkannya dicatat dan dilewati.

## Pengujian (PUTUSAN Ikhsan 31 Des 2026 15.28 WIB, menggantikan aturan l CLAUDE.md untuk paket ini)
5. M1 sampai M11: **tidak menjalankan** `flutter analyze`, `flutter test`, `flutter build`, atau `flutter run`. Tidak ada pengecualian. Tesnya tetap ditulis di tahapnya.
6. Semuanya dijalankan di Z1, diperbaiki di Z2. Jangan pernah menulis "lulus" untuk yang belum dijalankan.
7. Sebagai gantinya, di akhir tiap tahap lakukan **pemeriksaan diri** (hanya membaca):
   - baca ulang seluruh diff tahap itu;
   - tiap kelas, provider, dan parameter yang dipakai dicek dengan grep: ada, namanya tepat, impornya benar, dan jumlah parameternya cocok;
   - `switch` atas `enum` dan `sealed` yang ditambah nilainya: cari semua pemakainya;
   - pemakai lama dari fungsi yang diubah: cari semua dan sesuaikan;
   - `const`, null, `await` tanpa `mounted`, dan `dispose`;
   - tiap nomor aturan tahap ini ada kodenya, dan tiap gambar acuannya sudah dibandingkan.

## Cara membaca paket
8. Per tahap baca: berkas `tahap/`-nya, awalan aturannya di batasan (ditambah MU), lalu gambarnya. Aturan desktop yang dirujuk (BT, BS, ST, IN, SG, HS, LB, CM, LS, FS) ada di `docs/2026-12-29/*/batasan-logika-*.md`; warna WI dan letak LS-a sampai LS-f ada di `docs/2026-12-30/`.
9. Gambar panjang di `acuan/` mengecil sampai tidak terbaca. Pakai `potongan/NN-nama--1.png`, `--2.png`, dan seterusnya (tumpang tindih 60 dp). Gambar tanpa potongan dibaca langsung dari `acuan/`. Semua gambar 2 kali ukuran asli; angka di `ukuran/` sudah dalam dp.
10. Bagian yang **bukan** app: bilah status HP di atas (jam, sinyal, baterai) dan kerangka HP. Angka, tanggal, kode saham, dan nama perusahaan hanya contoh. Bila gambar dan batasan berbeda, batasan menang.
11. `peta-kode.md` memuat nama dan letak fungsi yang ada. Tetap baca berkasnya sebelum memakai.

## Kode
12. Pakai fungsi dan provider yang sudah ada. Jangan membuat hitungan kedua untuk angka yang sudah dihitung desktop.
13. `lib/core` Dart murni. `lib/bersama` tanpa widget. Warna HP hanya di `lib/ui/tema_seluler/`. Kode HP tidak mengimpor `lib/features/shell/`, `lib/ui/tema/`, `lib/ui/komponen/`, atau `lib/app.dart`, **juga tidak lewat berkas lain**. Teks atau fungsi murni di berkas bertema desktop dipindah ke berkas tanpa tema dan dipakai dua app, bukan disalin.
14. Tampilan app desktop tidak berubah.
15. Pakai komponen HP yang ada (`KartuSeluler`, `TombolPil`, `SegmenSeluler`, `ChipPil`, `TagStatus`, `KartuKeadaan`, `KartuTunggu`, `HalamanTab`, `KepalaLayar`) sebelum membuat yang baru. Pesan memakai `PesanSeluler`, bukan SnackBar. Getar lewat `getarProvider`, gerak lewat `gerakPenuh` dan `gerak_seluler.dart`.
16. ▲ ▼ pada gambar menjadi ikon tren di app (MU2).
17. Tiap layar punya keadaan memuat, gagal dengan coba lagi, kosong, dan lima status. Data lama tetap tampil saat penyegaran gagal. "-" untuk data tidak ada, 0 hanya untuk nol sungguhan.
18. Kunci pengaturan baru masuk `KunciPengaturan.semua`. Nilai tersimpan yang rusak kembali ke bawaan, tidak melempar.
19. Bahasa Indonesia, format angka Indonesia, minus "−", harga menurut `formatHargaKode`. Tidak ada ajakan membeli atau menjual, tidak ada kata "bagus" atau "waspada". Tanpa `print`, `debugPrint`, atau `log`.
20. Sasaran sentuh minimal 44 dp, label pembaca layar, tetap utuh pada 360x740, 390x844, 844x390 (chart penuh), dan teks 200%.
21. Beri komentar nomor aturan, mis. `// MT4`. Nilai bertanda (U) diberi komentar USULAN.

## Akhir tahap
22. Satu commit: `m1: ringkasan`. `git add` per nama berkas, bukan `git add .`. `env/app.json` dan berkas pekerjaan lain tidak ikut.
23. Perbarui `progres.md`: status, commit, tes yang ditulis, keputusan kecil, PERLU DICEK. Lalu langsung buka berkas tahap berikutnya.
24. Bila percakapan diringkas atau sesi terputus: baca lagi berkas ini, `progres.md`, `git log --oneline -20`, dan `git status`, lalu lanjut dari tahap pertama yang belum selesai.
