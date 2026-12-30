# Prompt CLI: desain desktop

Dijalankan dengan Claude Code di repo **zyStock-terminal-dashboard**. Tempel **satu tahap per sesi** bersama Aturan umum, bandingkan gambarnya, baru lanjut.

## Sebelum mulai
1. Paket ada di `docs/2026-12-28/desain-desktop/`.
2. Paket **Watchlist** sudah selesai sampai tahap Z. Paket BUY SELL dan Catatan maju belum dimulai. Urutannya di `docs/2026-12-28/URUTAN-2026-12-28.md`.
3. Tidak ada SQL di paket ini.

Urutan: 0, D1 sampai D13, Z. Tahap D1 sampai D4 harus berurutan. D5 sampai D13 boleh berhenti di tengah: app tetap bisa dipakai setelah tiap tahap.

## Isi paket
- `rangkuman-desain-desktop-2026-12-28.md`
- `batasan-logika-desain-desktop-2026-12-28.md` (DD1 sampai DD103). **Wajib dibaca di setiap tahap.**
- `acuan/*.png`: gambar kanvas, 2 kali ukuran
- `ukuran/*.md`: letak, ukuran, huruf, warna, teks tiap elemen
- `ukuran/kotak-uji.json`: kotak panel untuk tes

## Aturan umum
```
Aturan umum:
- Baca CLAUDE.md dan berkas batasan logika paket ini dulu. Beri komentar nomor batasan
  (mis. "// DD49") di kode yang mengerjakannya. Nilai bertanda (U) diberi komentar USULAN.
- MENCOCOKKAN DENGAN KANVAS, wajib di tiap tahap tampilan:
  1. SEBELUM menulis kode: buka acuan/<nama>.png dan baca SELURUH ukuran/<nama>.md yang disebut
     di tahap itu. Jangan mengira-ngira ukuran atau warna dari gambar.
  2. Beri Key pada tiap panel (DD3). Tulis tes letak terhadap ukuran/kotak-uji.json di 1440 px,
     zoom 100%, toleransi 1 px. Angka tes dibaca dari json, bukan diketik ulang.
  3. SESUDAH selesai: buat gambar halaman itu dengan font asli app (bukan Ahem), ukuran sama
     dengan artboard, zoom 100%, dan data contoh. Buka berdampingan dengan acuan. Bandingkan dari
     atas ke bawah: urutan, jarak, tebal huruf, warna, teks tetap, simbol, bentuk tombol.
  4. Di laporan, tulis TABEL COCOK: panel atau elemen | kanvas (x, y, ukuran, huruf, warna,
     teks) | app | sama atau beda. Semua yang beda diperbaiki, atau ditulis alasannya (DD7).
  5. Bila kanvas dan ukuran tidak bisa dipenuhi, BERHENTI dan laporkan. Jangan mengganti
     desainnya sendiri dan jangan melonggarkan toleransi tes.
- Isi contoh di kanvas tidak disalin ke kode (DD4, DD5). Fitur app yang tidak digambar tetap ada
  (DD6, DD99).
- Hanya tampilan yang diubah (DD8). Jangan mengubah rumus, permintaan data, atau logika Claude.
- Jangan mengarang nama tabel, kolom, provider, atau kelas. Bila kode berbeda dari dokumen,
  BERHENTI dan laporkan.
- Jangan menjalankan SQL apa pun, juga lewat MCP. Jangan menulis ke Supabase di luar yang sudah
  diizinkan CLAUDE.md.
- lib/core tetap Dart murni. Warna hanya di zy_colors.dart. Tanpa print atau debugPrint. Jangan
  menambah paket baru di pubspec.yaml.
- Teks Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada, 0 hanya untuk nol
  sungguhan.
- Fitur Jenuh bawah (JB, HJ) dan app HP tidak diubah. Golden seluler_* harus tetap sama (DD9).
- Tiap tahap tampilan diuji di 1080, 1280, 1440, dan 1920 px tanpa overflow, dan kelima status
  tetap punya tampilan (DD101 sampai DD103).
- Golden: lihat bedanya dulu, perbarui hanya yang memang diubah tahap ini, sebutkan di laporan.
- Akhir tahap: flutter analyze bersih, flutter test hijau (bandingkan dengan tahap 0), satu
  commit "<tahap>: ringkasan". git add per nama berkas, jangan "git add ." Jangan push.
- Tutup dengan laporan: selesai, tabel cocok, tidak dikerjakan, PERLU DICEK. Simpan juga gambar
  hasilnya di docs/2026-12-28/desain-desktop/hasil/<tahap>/.
```

## 0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain dibiarkan.
2. Baca docs/2026-12-28/URUTAN-2026-12-28.md. Pangkal cabang: ujung cabang paket Watchlist
   (fitur/tiga-daftar-saham-20261227) yang sudah selesai sampai Z, atau origin/main bila isinya
   sudah ada di sana. Bila Watchlist belum selesai, BERHENTI dan tanya. Buat cabang
   fitur/desain-desktop-20261228, lalu komit hanya folder docs/2026-12-28/desain-desktop/ dan
   berkas URUTAN dengan pesan "0: paket dokumen desain desktop".
3. Jalankan flutter analyze dan flutter test. Catat jumlah tes dan yang gagal sebagai pembanding.
   Simpan daftar golden yang ada.
4. Pastikan masih ada dan sesuai: ZyPanel, ZyText, ZyColors, KontrolZoom, BarPerintah, TabHalaman,
   BarStatus, BarisSusut, ItemClaudeCode, rutAwalUji, sahamTerpilihProvider, BarCariKode,
   daftarUniverseProvider, barisPemindaiProvider, sinyalSahamProvider, swingTerbaruProvider,
   statusAnalisaSwingProvider, FilterPemindai, filterPemindaiProvider, StripHariIni, PanelPemindai,
   TabelJenuh, PanelPetaPanas, PanelChart, PanelTeknikalDetail, PanelWatchlistDetail,
   PanelBrokerSummary, BilahTabDetail, AreaTabDetail, tabDetailProvider, mintaTampilTabProvider,
   DaftarSahamSwing, KartuAnalisaNaik, PanelAnalisa, HasilAnalisa, KartuLevel, PemeriksaanData,
   PanelPermintaanHariIni, PanelDonatHasil, PanelRiwayatSwing, LayarJurnal, LayarBerita,
   LayarFundamental, LayarOrbit.
5. Tulis di mana tiap fitur DD99 sekarang berada (berkas dan kelas).
6. Daftar semua tes yang mencari teks judul panel berhuruf kapital, nama tab, atau urutan tab.
   Itu yang akan berubah di D1 dan D2.
7. Laporkan apa yang diubah paket Watchlist di panel saham, Pemindai, dan Orbit, dan apakah
   bertentangan dengan DD56, DD62, DD96.
8. Periksa cara membuat gambar dengan font asli di tes (IBM Plex dari aset app) untuk langkah 3
   Aturan umum. Bila tidak bisa, usulkan cara lain.
9. Tulis docs/2026-12-28/desain-desktop/laporan-0.md. Commit "0: laporan awal". BERHENTI.
```

## D1. Warna, huruf, dan panel
```
DD10 sampai DD17 dan DD92 (judul panel di Belajar teknikal ikut berubah, isinya tidak).
Acuan: ukuran/05-ihsg.md dan ukuran/06-detail-broker.md untuk judul panel.
- Tambah token warna dan gaya huruf di DD10 dan DD11. Jangan menambah warna di luar daftar itu.
- ZyPanel: judul seperti kalimat, gaya judulPanel, sudut 3, tinggi judul sebagai parameter dengan
  nilai bawaan 33. Semua pemanggil di desktop ditinjau; judul yang memakai judulKustom ikut
  disamakan, termasuk _JudulAnalisa yang menulis "ANALISA" sendiri.
- Judul yang di kode sudah berhuruf kapital (singkatan ML, IHSG, MACD) tetap.
- Chip dan tombol pilihan desktop mengikuti DD15.
- Buat pembantu tes: pembaca kotak-uji.json dan pembuat gambar dengan font asli.
Belum ada panel yang dipindah di tahap ini.
Tes: judul tidak lagi dikapitalkan; tinggi judul sesuai parameter; label Semantics tetap ada;
panel tinggi terbatas dan tidak terbatas; semua golden seluler_* tidak berubah.
```

## D2. Kepala, tab, dan bar status
```
DD18 sampai DD29 (tanpa kode saham di pemilih; kode di kelompok Saham cukup dibaca dari
sahamTerpilihProvider). Acuan: 01-kepala, 03-bar-status.
- Bar perintah 40, baris tab 36, bar status 28. KontrolZoom pindah ke bar perintah.
- Urutan dan kelompok tab DD25, DD26. "Arti label" tampil tetapi belum membuka apa pun: sembunyikan
  sampai D4 supaya tidak ada tombol mati.
- "BUY SELL" TIDAK dibuat.
- Tab pembuka DD27: ubah hanya tujuan awal, bukan alamat rute. Tulis di laporan bahwa ini USULAN.
- Item Claude Code, HP AKTIF, DARI HP, tag DATA CONTOH, dan tombol jendela tetap ada (DD99).
Tes: urutan tab; tab aktif; tanggal penutupan ada dan "-" saat kosong; zoom 100, 125, 150%;
bar status sempit menyembunyikan keterangan dulu (DD29); fokus keyboard dan urutan Tab; geser
jendela tidak terganggu tombol baru; masuk dan keluar akun; perintah BBCA, SWING BBCA, dan IHSG.
```

## D3. Bar saham dan pemilih saham
```
DD30 sampai DD42. Acuan: 02-bar-saham, 02b-pemilih-saham.
Kerjakan berurutan:
a. lib/core: fungsi murni untuk saham yang dipakai halaman saham (DD41) dan penyusun teks sel
   (DD33, DD34). Tes dulu.
b. Komponen bar saham, dipasang di Detail, Analisa swing, Berita, Fundamental.
c. Pemilih saham dengan keyboard (DD37 sampai DD39). IHSG TIDAK ada di daftar.
d. BarCariKode dilepas dari Detail bila sudah tidak dipakai (DD42).
Di Detail, sel sudah membawa ke tempat labelnya (DD35), kecuali Perhatian. Sel yang membuka Arti
label dibuat di D4: sebelum itu tanpa kursor tangan dan tanpa aksi. "Panel kanan tab Teknikal" baru
ada di D7; sampai saat itu sel Sinyal menggulir ke panel Teknikal yang sekarang.
Tes: tiap sel di Detail membuka tempat yang benar dan menyala (DD35); saham B lengkap, saham bukan B, saham tanpa data, sedang memuat, galat; Jenuh bawah empat
keadaan; Perhatian 0, 1, dan 3 alasan; belum ada analisa; memilih saham tidak mengganti halaman,
sub tab, atau rentang; membuka Detail saat IHSG terpilih (dengan dan tanpa saham terakhir); header
tidak pernah menulis IHSG di halaman saham; cari "IHSG" di pemilih = tidak ada; ↑ ↓ Enter Esc;
klik di luar; 154 baris tetap lancar; pada 1080 tidak ada tag yang terpotong (DD36).
```

## D4. Arti label
```
DD44 sampai DD48, DD35. Acuan: 04-arti-label, 04b-arti-status-data, 04c-arti-angka.
Salin teksnya persis dari ukuran/. Entri "BUY dan SELL" dilewati. Tampilkan tombol "Arti label" di
baris tab dan aktifkan sel bar saham yang tersisa
menurut DD35.
Tes: buka dari tab dan dari tiap sel (langsung ke entrinya); ×, Esc, dan tombol yang sama menutup;
ketiga tab; tiap "Lihat di" membuka halaman dan sub tab yang benar; tinggi jendela 640; kalimat
keterbatasan DD48 ada; teks di app sama dengan teks di berkas ukuran.
```

## D5. IHSG: strip, baris 1, Pemindai
```
DD49 sampai DD57, DD43. Acuan: 05-ihsg, 05b-ihsg-saring-jenuh.
- lib/core/pemindai dulu: dua saringan baru (DD43) dengan tes.
- Strip 56, lalu chart 822 | Kondisi pasar 302 | Teknikal IHSG 292 setinggi 304, lalu Pemindai 626.
- Baris "ML IHSG" pindah ke Teknikal IHSG (DD54).
- Chip saringan yang dibuat paket Watchlist dipertahankan (DD56).
Tes: letak panel; angka strip sama dengan angka chip dan jumlah baris; klik strip menyaring dan
menggulir; mengurutkan kolom tetap jalan; saringan Jenuh bawah menampilkan dua peringatan; mencari
kode; klik baris membuka Detail dengan saham itu; daftar kosong; harga lima dan enam digit tidak
terpotong; zoom chart IHSG tidak berubah.
```

## D6. IHSG: peta panas, pasar global, berita, swing, status
```
DD58, DD59. Acuan: 05-ihsg, y 1080 ke bawah.
Tes: letak panel; empat saringan peta; kartu saham dan "Buka Detail saham"; berita kosong dan
gagal; "Semua berita" dan "Buka Analisa swing" membuka halamannya; enam baris Status data pada
kelima status.
```

## D7. Detail: baris 1
```
DD60 sampai DD66. Acuan: 06-detail-broker, 06b, 06c, 06h.
- Tinggi baris 1 = 559 (DD60). Di tes, kurangi 33 dari tinggi baris 1 dan dari y semua yang ada di
  bawahnya; tulis pengurangan itu sebagai satu konstanta bernama supaya paket BUY SELL mudah
  mengembalikannya.
- Panel saham memakai hasil Watchlist W2 (DD62). Jangan mengembalikan chip lama dari gambar.
- Tab Teknikal dan Broker summary di panel kanan (DD65); sel Sinyal di bar saham membuka tab
  Teknikal (DD35). Isi Broker summary tidak diubah.
- Tombol Tanya, tag Jenuh di samping harga, dan pemilih keadaan broker (debug) tetap ada (DD99);
  sebutkan di laporan tempat barunya.
Tes: panel terbuka, tertutup, Perbesar, dan kombinasinya; tiap tombol indikator; tab kanan diingat;
ganti saham; saham dengan sedikit bar; hover dan zoom scroll tetap jalan; harga lima dan enam digit.
```

## D8. Detail: sub tab
```
DD67 sampai DD73. Acuan: 06, 06d, 06e, 06f, 06g.
Kerjakan urut: bilah, Broker, Analisa, Fundamental, Teknikal saham, Jenuh bawah. Satu commit per
sub tab boleh ("d8a: …"). Kalibrasi ML tetap di bawah kolom ML.
Tes: letak tiap sub tab; panah kiri dan kanan di bilah; permintaan tampil tab dari tag Jenuh;
sub tab tidak berganti saat ganti saham; bukan saham B; tabel broker dan flow yang panjang;
semua tes JB dan HJ lama tetap hijau tanpa diubah.
```

## D9. Analisa swing: sub tab Analisa
```
DD74 sampai DD79. Acuan: 07-swing-analisa.
Yang dipindah: KartuAnalisaNaik ke kolom kiri, PemeriksaanData ke "Data yang dipakai". Logikanya
tidak diubah.
Tes: ada dan tidak ada keputusan; dialog Analisa naik tinggi dan Keputusan Claude terbuka dari
tempat baru; tiap status (MENUNGGU, ENTRY, TP1, TP2, SL, TERLEWAT, BATAL, AMBIGU); level tidak
lengkap = "-"; mengubah isian level tidak menyimpan; Salin permintaan dan tag MENUNGGU · MANUAL;
analisa dengan alasan sangat panjang; saringan daftar.
```

## D10. Keadaan analisa laptop dan Jurnal
```
DD80 sampai DD84. Acuan: 07c sampai 07g dan 07b.
Tes: semua keadaan yang ada di keadaan_analisa_b.dart punya tampilan, termasuk ditolak dan semua
penyebab gagal; angka batas dari konstanta (DD82); menutup app saat berjalan tetap bertanya;
permintaan dari HP; jurnal dengan 0, 4, dan lebih dari 30 analisa selesai; peringatan sampel
muncul dan hilang; saringan dan Ekspor CSV menghasilkan berkas yang sama seperti sebelumnya.
JANGAN menjalankan analisa Claude sungguhan di tahap ini.
```

## D11. Berita
```
DD85 sampai DD88. Acuan: 08-berita.
Tes: tiap saringan dan gabungannya sama hasilnya dengan sebelum dipindah; 1H, 3H, 5H; judul dua
baris; berita tanpa ringkasan; tanpa sentimen; sumber banyak (DD88); tautan sumber; hari tanpa
data "-" dan hari nol "0".
```

## D12. Fundamental
```
DD89 sampai DD91. Acuan: 09-fundamental.
Tes: saham dengan data lengkap, sebagian, dan tanpa data; laba negatif; DER tidak pasti = "-";
bank dan bukan bank; semua angka dari dua panel pemegang lama masih ada di panel gabungan;
StripFundamental muncul dan hilang.
```

## D13. Orbit
```
DD93 sampai DD98. Acuan: 10-orbit. Baca juga DD6: bilah status tetap ada di app.
Tes: letak lima panel di 1440×900; tinggi 640 dan 768 tidak saling menimpa; pilih sektor, saham, dan
batal; putar ulang; "Buka halaman IHSG"; tes performa Orbit lama tetap hijau; tanda B dari
Watchlist W3 tidak kembali menjadi ★.
```

## Z. Uji sungguhan
```
1. flutter analyze, flutter test, flutter build windows. Jalankan .exe dengan data live.
2. Buat docs/2026-12-28/desain-desktop/hasil/banding.md: tiap acuan di samping gambar app
   terakhir, dengan sisa perbedaannya.
3. Bersama Ikhsan, catat lulus atau gagal beserta buktinya:
   a. Buka app, cari satu saham lewat strip IHSG, buka Detail, lalu Analisa swing, tanpa bertanya.
   b. Ganti saham dari header di empat halaman; IHSG tidak ada di pemilihnya.
   c. Klik tiap label di bar saham; penjelasannya benar.
   d. Zoom 100%, 125%, dan 150%; jendela penuh dan jendela kecil.
   e. Jendela digeser, diperkecil, dan ditutup seperti biasa.
   f. Semua fitur di DD99 masih ada, dicentang satu per satu.
   g. App tetap ringan: bandingkan dengan versi sebelumnya saat menggulir dan pindah tab.
   h. Tab pembuka: IHSG atau Orbit (DD27).
4. Tulis docs/2026-12-28/desain-desktop/hasil-uji.md. Yang belum bisa diuji ditulis BELUM DIUJI.
5. Naikkan versi app menurut aturan n di CLAUDE.md (MINOR) dan isi CHANGELOG.md. Bila aturan n atau
   CHANGELOG.md belum ada di cabang ini, laporkan (lihat URUTAN).
6. Commit "z: hasil uji". Tanya Ikhsan sebelum push dan PR draft.
```
