# Prompt CLI: harga siang di IHSG, Saham bergerak, dan Fundamental

29 Des 2026. Dijalankan dengan Claude Code di repo **zyStock-terminal-dashboard**, satu tahap per sesi bersama Aturan umum.

## Sebelum mulai
1. Paket ada di `docs/2026-12-29/harga-siang/`. Paket `buy-sell` dan `catatan-maju` 29 Des sudah selesai sampai Z2.
2. SQL 031 dan 032 sudah diterapkan. SQL 035 (`sql/035_ihsg_siang.sql`) sudah DITERAPKAN 29 Des 2026. Jangan dijalankan lagi. Tanpa baris ^JKSE, IHSG tetap memakai penutupan (LS2).
3. Analyze dan tes penuh hanya di Z1 (putusan Ikhsan 29 Des 15.26 WIB).

Urutan: 0, H1, H2, H3, Z1, Z2.

## Isi paket
- `rangkuman-harga-siang-2026-12-29.md`
- `batasan-logika-harga-siang-2026-12-29.md` (LS, FS). **Wajib dibaca di setiap tahap**, bersama bagian SG di batasan `docs/2026-12-29/buy-sell/`.
- `contoh/harapan_bergerak.json`: isi Saham bergerak yang diharapkan dari `docs/2026-12-29/buy-sell/contoh/harga_siang*.json`
- `acuan/`, `ukuran/`, `sql/`

## Aturan umum
```
Aturan umum:
- Baca CLAUDE.md dan berkas batasan logika paket ini dulu. Beri komentar nomor batasan
  di kode yang mengerjakannya, mis. "// LS1". Nilai bertanda (U) diberi komentar USULAN.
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
- Data, status, dan jam harga siang dipakai ulang dari paket buy-sell (SG), bukan dibuat lagi.
- Akhir tahap: satu commit "<tahap>: ringkasan". git add per nama berkas, jangan "git add ."
  Jangan push. Tutup dengan laporan: selesai, tidak dikerjakan, tes yang ditulis, PERLU DICEK.
```

## 0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain dibiarkan.
2. Pangkal: ujung fitur/catatan-maju-20261229 yang sudah selesai sampai Z2, atau main bila sudah
   memuatnya. Bila belum, BERHENTI.
   Buat cabang fitur/harga-siang-20261229, lalu komit hanya folder docs/2026-12-29/harga-siang/
   dan docs/2026-12-29/URUTAN-2026-12-29.md (bila belum terkomit) dengan pesan "0: paket dokumen".
3. Jangan menjalankan analyze atau test. Pembandingnya hasil-uji.md paket sebelumnya: catat jumlah
   tes lulus dan dilewati dari sana.
4. Pastikan masih ada: StripIhsg, UkuranIhsg, panel_pemindai.dart, panel_peta_panas.dart,
   panel_chart_ihsg.dart, panel_teknikal_ihsg.dart, panel_status_berita_swing.dart,
   kondisiPasarProvider, barisPemindaiProvider, hargaAcuanProvider, HargaAcuan, TampilanFundamental,
   susunKpi, panel_skala.dart, dan provider siang dari paket buy-sell.
5. Laporkan siapa saja yang memakai barisPemindaiProvider dan hargaAcuanProvider (HP, ML, swing,
   analisa B, chat) dan bagaimana isinya tetap dari penutupan untuk mereka.
6. Tulis docs/2026-12-29/harga-siang/laporan-0.md. Commit "0: laporan awal". BERHENTI.
```

## H1. Tab IHSG
```
LS1 sampai LS7. Acuan 01, 01b, 01c, 01d.
Tes: lima status; IHSG tanpa baris ^JKSE di harga_siang; saham tanpa transaksi dan ◐ di pemindai dan
peta panas; urutan Ubah dengan nilai "-" paling bawah; jumlah naik, turun, tetap, dan belum
transaksi sama dengan jumlah saham; saringan Jenuh bawah dan label tidak berubah; HP tidak berubah;
1080, 1280, dan 1920 px tanpa overflow.
```

## H2. Saham bergerak
```
LS8 sampai LS14. Hitungan menjadi fungsi murni di lib/core supaya nanti dipakai notifikasi HP.
Acuan 02, 02b, 02c, 02d.
Tes: harapan_bergerak.json untuk 2, 3, 5, dan 10%; tepat di batas ikut dihitung; saham yang sempat
naik dan sekarang turun ada di kedua sisi; janggal tidak ikut; tutup_kemarin null tidak ikut; jam
lewat dari potret; tidak ada saham bergerak; lima status; klik baris; kembali ke IHSG; batas
tersimpan; 1080 dan 1280 px tanpa overflow.
```

## H3. Fundamental dan tab Fundamental di Detail
```
FS1 sampai FS7. Satu hitungan untuk halaman dan sub tab. Acuan 03 dan 04.
Tes: PBV, PER, kapitalisasi, dan yield berubah dengan harga siang, sedangkan ROE, DER, margin, EPS,
BVPS, dan free float tidak; sumber Stockbit dan Yahoo; laporan USD; EPS 0, negatif, dan null; saham
tanpa transaksi; lima status; analisa B dan HP tetap memakai penutupan; angka halaman dan sub tab
sama persis; 1080 dan 1280 px tanpa overflow.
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
6. Tulis docs/2026-12-29/harga-siang/hasil-uji.md. Commit "z1: analyze, tes, build".
```

## Z2. Uji sungguhan bersama Ikhsan
```
Jalankan .exe dengan data live. Catat lulus atau gagal beserta buktinya; yang belum bisa diuji
ditulis BELUM DIUJI:
   a. Pada jam bursa: harga dan Ubah 5 saham di pemindai sama dengan bar saham di Detail.
   b. Saham bergerak: jumlah di sel IHSG sama dengan isi halaman; 3 saham dicocokkan dengan Stockbit.
   c. PBV dan PER BBCA dihitung tangan dari harga siang dan BVPS, EPS di layar.
   d. Repositori mode tes tanpa ^JKSE: strip IHSG menulis penutupan tanpa galat.
   e. Sesudah sekitar 20.00 WIB semua kembali ke penutupan.
   f. Satu hari bursa penuh tanpa app melambat atau galat.
Lalu:
- Naikkan versi app menurut aturan n di CLAUDE.md (fitur baru = MINOR) dan isi CHANGELOG.md. Bila
  aturan n atau CHANGELOG.md belum ada di cabang ini (PR #16 belum digabung), laporkan saja.
- Commit "z2: hasil uji". Tanya Ikhsan sebelum push dan PR draft.
```
