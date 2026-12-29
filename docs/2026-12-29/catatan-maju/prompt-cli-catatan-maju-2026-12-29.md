# Prompt CLI: tab BUY SELL (Calon hari ini dan Catatan maju)

29 Des 2026. Menggantikan paket 28 Des 2026. Dijalankan dengan Claude Code di repo **zyStock-terminal-dashboard**, satu tahap per sesi bersama Aturan umum.

## Sebelum mulai
1. Paket ada di `docs/2026-12-29/catatan-maju/`. Paket `buy-sell` 29 Des sudah selesai sampai Z2.
2. SQL 030 sudah diterapkan. Jangan dijalankan lagi.
3. SQL 034 (`sql/034_titik_siang.sql`) sudah DITERAPKAN 29 Des 2026. Jangan dijalankan lagi. App tetap harus berjalan tanpa tabelnya (CM32).
4. Analyze dan tes penuh hanya di Z1 (putusan Ikhsan 29 Des 15.26 WIB).

Urutan: 0, CM1, CM2, CM3, Z1, Z2.

## Isi paket
- `rangkuman-catatan-maju-2026-12-29.md`
- `batasan-logika-catatan-maju-2026-12-29.md` (CM). **Wajib dibaca di setiap tahap**, bersama batasan di `docs/2026-12-29/buy-sell/`.
- `contoh/*.json`: isi tabel dan view, dari hitungan mundur 45 malam. BUKAN hasil sungguhan
- `contoh/siang/*.json`: calon malam 28 Des, titik_siang, dan harapan terhadap harga siang 29 Des 13.38 WIB. Harga, potret, dan putarannya ada di `docs/2026-12-29/buy-sell/contoh/`
- `acuan/`, `ukuran/`, `sql/`

## Aturan umum
```
Aturan umum:
- Baca CLAUDE.md dan berkas batasan logika paket ini dulu. Beri komentar nomor batasan
  di kode yang mengerjakannya, mis. "// CM7". Nilai bertanda (U) diberi komentar USULAN.
- PENGUJIAN (putusan Ikhsan 29 Des 2026 15.26 WIB, pengecualian atas aturan l di CLAUDE.md untuk
  paket ini): jangan menjalankan flutter analyze, flutter test penuh, atau build di tiap tahap.
  Tulis tesnya di tahap itu, jalankan semuanya di tahap Z1. Hanya tahap yang menyebut
  "JALANKAN TES INI" boleh menjalankan satu berkas tes yang disebut. Di laporan tulis apa yang
  belum dijalankan; jangan menulis "lulus" untuk tes yang belum dijalankan.
- Nama tabel dan kolom HANYA dari sql/ di paket ini. Jangan mengarang provider atau kelas.
  Bila kode berbeda dari dokumen, BERHENTI dan laporkan.
- Jangan menjalankan SQL apa pun, juga lewat MCP. App hanya membaca. Jangan memanggil Yahoo.
- lib/core tetap Dart murni. Warna hanya di zy_colors.dart. Tanpa print atau debugPrint.
- Ukuran, huruf, dan warna dari ukuran/*.md, dicocokkan dengan acuan/*.png. Batang "Alat coba" dan
  tag CONTOH di gambar bukan bagian app. Isi data di gambar hanya contoh: jangan ditulis di kode.
- Teks Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada, 0 hanya untuk nol
  sungguhan. Tidak ada kalimat yang mengajak membeli atau menjual.
- App HP (lib/features/seluler, main_android) tidak berubah tampilannya.
- App tidak menghitung ulang potensi, hasil, atau persen ringkasan (CM2). Kartu, tag, status harga
  siang, dan aturan gugur dipakai ulang dari paket buy-sell, bukan dibuat lagi.
- Akhir tahap: satu commit "<tahap>: ringkasan". git add per nama berkas, jangan "git add ."
  Jangan push. Tutup dengan laporan: selesai, tidak dikerjakan, tes yang ditulis, PERLU DICEK.
```

## 0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain dibiarkan.
2. Pangkal: ujung fitur/buy-sell-20261229 yang sudah selesai sampai Z2, atau main bila sudah memuatnya.
   Bila belum, BERHENTI.
   Buat cabang fitur/catatan-maju-20261229, lalu komit hanya folder docs/2026-12-29/catatan-maju/
   dan docs/2026-12-29/URUTAN-2026-12-29.md (bila belum terkomit) dengan pesan "0: paket dokumen".
3. Jangan menjalankan analyze atau test. Pembandingnya hasil-uji.md paket sebelumnya: catat jumlah
   tes lulus dan dilewati dari sana.
4. Paket lama docs/2026-12-28/catatan-maju/ tidak dipakai.
5. Pastikan masih ada: TabHalaman dan tempat DD25, rute.dart, router.dart, HalamanPerintah,
   ZyToggleGroup, ambilBerhalaman, tabelBelumAda, FreshnessStatus, watchlist.pilihan, entriArti,
   kartu potensi, kartu sementara, provider status dan harga siang dari paket buy-sell. Kedua kartu
   harus bisa diberi data dari server tanpa provider chart; bila tidak, laporkan.
6. Laporkan apakah semua tab utama muat di 1080 dan 1280 px.
7. Tulis docs/2026-12-29/catatan-maju/laporan-0.md. Commit "0: laporan awal". BERHENTI.
```

## CM1. Model dan repositori
```
CM1 sampai CM4, CM9, CM21, CM27, CM32. (CM14 sampai CM23 dikerjakan server; app hanya
menampilkannya, kecuali perkalian harga di CM21.) Model dan repositori baca-saja (live, contoh, tes) untuk
calon_harian, titik_siang, catatan_maju, catatan_maju_malam, v_catatan_maju_ringkas, dan
v_catatan_maju_ketepatan. catatan_maju dibaca 30 baris per halaman dengan saringan CM26 di kueri.
Mode contoh diberi tanda DATA CONTOH. Teks CM27 dan penggabungan CM33 menjadi fungsi murni di
lib/core. Pembacaan malam sesudah 21.46 WIB ikut memuat tabel ini. Catat di docs/kontrak-data.md dan
docs/permintaan-skema.md dengan status SQL yang sebenarnya (034: diterapkan 29 Des 2026).
Tes: semua contoh terbaca tanpa nilai hilang; null tetap null dan 0 tetap 0; tiap tabel belum ada;
galat jaringan; enum tidak dikenal; lima status CM4; faktor_harga 0,2; hasil CM33 sama dengan
contoh/siang/harapan.json; tanggal titik_siang bukan penutupan terakhir: tidak dipakai; tidak ada
insert, update, delete, upsert, atau rpc.
```

## CM2. Tab BUY SELL dan "Calon hari ini"
```
CM5 sampai CM13, CM32 sampai CM38. Tab utama, rute, sub tab, "Sementara hari ini", "Calon tadi malam"
dengan bagian "Gugur sementara", saringan, urutan, kartu, kotak Saham terkuat. Ubah "Lihat di" pada
dua entri Arti label dan pasang link "Semua calon hari ini" di tab Detail (LB10, LB11). Acuan 01, 01b
sampai 01e.
Tes: tiap saringan dan urutan; saham < Rp5 M hanya di Watchlist; persen null paling bawah; sumber
gabungan; yang gugur selalu di bawah; tanda berpindah ke gugur saat harga baru masuk tanpa mengubah
pilihan baris; kartu tidak menunjuk baris yang tersaring; tombol membuka Detail kode yang benar; lima
status harga siang dikali status calon; titik_siang belum ada; tidak ada calon; sesudah ref_date maju
bagian sementara hilang; keyboard; label pembaca layar; 1080, 1280, dan 1920 px tanpa overflow;
semua tab utama terjangkau di 1080 px.
```

## CM3. "Catatan maju" dan pengingat machine learning
```
CM24 sampai CM31. Acuan 02.
Tes: ringkasan dengan 0, 29, dan 30 selesai; jenis tanpa baris tetap tampil dengan "-"; ketepatan per
kelompok; tiap saringan sampai ke kueri; muat 30 lagi tanpa baris dobel; setiap status, hasil, dan
status titik di contoh; dihentikan; terlambat; split; Saham terkuat tanpa persen; kalimat CM31 selalu
terlihat; harga siang tidak mengubah apa pun di sub tab ini; pengingat pada 0, 299, 300, dan dua
versi aturan; 1080, 1280, dan 1920 px tanpa overflow.
```

## Z1. Analyze, tes, dan build (satu-satunya pengujian penuh)
```
1. flutter analyze. Perbaiki sampai bersih.
2. flutter test seluruhnya. Pada paket desain desktop laptop kehabisan memori bila sekaligus, jadi
   jalankan per folder di test/ satu per satu, dan pakai --concurrency=2 bila masih kurang.
   Yang gagal diperbaiki lalu dijalankan ulang HANYA berkas itu, bukan semuanya.
3. Golden: lihat bedanya dulu. Perbarui hanya layar yang memang diubah paket ini, sebutkan satu per
   satu. Golden lain yang berubah berarti ada yang rusak: perbaiki kodenya.
4. Dilarang melewati, menghapus, atau melonggarkan tes supaya hijau. Berkas contoh tidak diubah.
5. Bandingkan jumlah tes dengan laporan-0. Tutup zystock.exe, lalu flutter build windows.
6. Tulis docs/2026-12-29/catatan-maju/hasil-uji.md. Commit "z1: analyze, tes, build".
```

## Z2. Uji sungguhan bersama Ikhsan
```
Jalankan .exe dengan data live. Catat lulus atau gagal beserta buktinya; yang belum bisa diuji
ditulis BELUM DIUJI:
   a. Calon tadi malam cocok dengan tanda calon di chart Detail untuk 5 saham: potensi, potensi awal,
      dan hari ke.
   b. Saringan Watchlist, Semua, dan Broker sesuai daftar di Detail.
   c. Pada jam bursa: satu tanda sementara dan satu yang gugur sama dengan yang tampil di Detail.
   d. Repositori mode tes tanpa titik_siang: kalimat CM32 tampil tanpa galat.
   e. Sesudah 21.46 WIB, "Dihitung" berganti ke hari itu dan bagian sementara hilang.
   f. Catatan baru muncul dan potensi awalnya tidak berubah pada malam berikutnya.
   g. Tab lain sama seperti sebelumnya.
Lalu:
- Naikkan versi app menurut aturan n di CLAUDE.md (fitur baru = MINOR) dan isi CHANGELOG.md. Bila
  aturan n atau CHANGELOG.md belum ada di cabang ini (PR #16 belum digabung), laporkan saja.
- Commit "z2: hasil uji". Tanya Ikhsan sebelum push dan PR draft.
```
