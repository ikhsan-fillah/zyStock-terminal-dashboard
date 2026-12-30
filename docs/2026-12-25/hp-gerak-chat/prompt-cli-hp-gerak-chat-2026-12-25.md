# Prompt CLI: gerak, chat, dan progres analisa di app HP

Dijalankan dengan Claude Code (Sonnet cukup) di laptop, di repo **zyStock-terminal-dashboard**. **Satu tahap per sesi baru.** Tempel "Aturan umum" lalu blok tahapnya.

## Sebelum mulai

1. Paket Jenuh bawah HP (`docs/2026-12-25/jenuh-bawah-broker-hp/`, tahap 0, H1 sampai H5, Z) dikerjakan **lebih dulu**. Paket ini menyentuh berkas yang sama (Detail, Saring, Watchlist) dan tidak mengulang artboard 10a, 10b, 10c, 19a, 19b.
2. Paket ini ada di `docs/2026-12-25/hp-gerak-chat/` (belum dikomit).
3. Tahap G1 sampai G15 tidak butuh SQL. Tahap C1 dan sesudahnya menunggu dua hal dari Ikhsan: setuju `sql/026_chat_hp.sql` dan setuju teks pengecualian CLAUDE.md di rangkuman bagian 5. C5 menunggu `sql/027_chat_hp_gambar.sql`.

Urutan: 0, G1 sampai G15, C1 sampai C5, B1, A, Z. Bila SQL belum disetujui, sesudah G15 langsung A dan Z; C dan B1 menyusul.

| Tahap | Isi | Artboard | Aturan |
|---|---|---|---|
| 0 | Baca dan laporkan | - | - |
| G1 | Pegas, getar, sakelar, warna | 50, 31 | GD, TT1, TT2 |
| G2 | MA50 putih, kartu swing netral | 13, 16, 21 | TT |
| G3 | Lembar seragam, pesan bawah | 9, 12, 18, 25 | LB |
| G4 | Dock baru | 36, 10 | DK |
| G5 | Judul menyusut | 14, 43 | JS |
| G6 | Kartu mekar, mundur, geser saham | 42, 15 | KM |
| G7 | Intip | 42, 6 | IT |
| G8 | Susur chart | 43 | SC |
| G9 | Kota malam, kalender | 44, 4, 32 | RK |
| G10 | Donat Jurnal | 48, 22 | DN |
| G11 | Roda jam, ambang | 49, 31 | JR |
| G12 | Tombol server dan laptop, progres B | 26a, 13 | AL |
| G13 | Progres naik tinggi | 26b | AL |
| G14 | Permintaan terbang | 45 | TG |
| G15 | Geser analisa ulang | 47 | GB |
| C1 | Model, repositori, kebijakan chat | - | CP2 sampai CP4 |
| C2 | Pekerja chat di desktop | - | CP5 sampai CP12 |
| C3 | Layar chat, tombol Tanya | 36, 37, 38, 39 | CP13 sampai CP22, DK3 |
| C4 | Riwayat, hapus | 40, 47 | CP23 sampai CP27, GB2 |
| C5 | Gambar | 41 | CG |
| B1 | Menu busur | 46 | BS |
| A | Pemeriksaan semua artboard | 1 sampai 50 | semua |
| Z | Uji sungguhan | - | - |

## Isi paket

- `rangkuman-...md`: putusan, usulan, beda kanvas yang disengaja, tabel 58 artboard.
- `batasan-logika-...md`: aturan bernomor. **Wajib dibaca di setiap tahap.**
- `acuan/artboard/`: gambar tiap artboard (yang tinggi dipotong berurutan, 1dari5 paling atas). `acuan/keadaan/`: keadaan lain artboard 26a, 26b, 36, 38, 40, 41. `acuan/gerak/`: potongan gerak dengan milidetiknya.
- `acuan/sumber/*.dc.html`: sumber kanvas, untuk ukuran, warna, path ikon, dan teks yang persis.
- `contoh/gerak.json`: nilai acuan rumus, untuk tes Dart.
- `aset/tambahan_hp.v1.txt`: tambahan teks sistem chat untuk HP.
- `sql/`: draf 026 dan 027 beserta skrip ujinya. **Bukan untuk dijalankan.**

## Aturan umum (tempel bersama setiap tahap)

```
Aturan umum:
- Baca CLAUDE.md dan docs/2026-12-25/hp-gerak-chat/batasan-logika-hp-gerak-chat-2026-12-25.md
  (bagian awalan tahap ini, ditambah GD dan TT). Baca laporan-0.md dan laporan tahap sebelumnya.
- Sebelum menulis kode, LIHAT gambar acuan tahap ini dengan alat baca gambar, dan baca sumbernya di
  acuan/sumber/<Nama>.dc.html untuk ukuran, warna, path ikon, dan teks. Strip abu-abu "Alat coba"
  di atas gambar bukan bagian app. Angka, tanggal, dan nama di gambar hanya contoh: pakai data app.
- Bila gambar dan batasan berbeda, batasan yang menang.
- Beri komentar nomor aturan, misalnya "// KM3". Nilai bertanda (U) diberi komentar USULAN.
- Jangan mengarang nama tabel, kolom, provider, kelas, atau API paket. Cari dengan grep, dan untuk
  paket baca sumbernya di pub cache. Kalau kode berbeda dari dokumen, BERHENTI dan laporkan.
- Tidak menjalankan SQL apa pun, juga lewat MCP. Tidak menambah paket selain yang disebut tahap ini.
- lib/core tetap Dart murni. Warna HP hanya di lib/ui/tema_seluler/warna_seluler.dart. Kode HP tidak
  mengimpor lib/features/shell/ atau tema desktop. Tidak ada print atau debugPrint.
- Rumus gerak ditulis sebagai fungsi murni dan diuji dengan contoh/gerak.json (toleransi 0,01)
  SEBELUM dipasang ke tampilan.
- Tiap AnimationController, Timer, dan langganan ditutup di dispose. Sesudah await, periksa mounted.
- Teks Bahasa Indonesia, format angka Indonesia, minus "−", "-" untuk data tidak ada, 0 hanya untuk
  nol sungguhan. Jangan memakai ▲ ▼ di HP.
- Tampilan app desktop tidak berubah.
- Uji tampilan di 360x740, 390x844, dan teks 200%, tanpa overflow. Sasaran sentuh minimal 44 px.
- Golden: lihat dulu bedanya, perbarui hanya yang memang diubah tahap ini, sebutkan di laporan.
  Jangan menghapus, melewati, atau melonggarkan tes supaya hijau.
- Setelah selesai, buat golden atau tangkapan layar tiap keadaan tahap ini, buka berdampingan dengan
  gambar acuan, lalu tulis bedanya satu per satu. Beda yang tidak disengaja diperbaiki dulu.
- Selama memperbaiki, jalankan ulang tes yang gagal saja. Akhir tahap: flutter analyze bersih,
  flutter test penuh hijau (bandingkan dengan tahap 0), satu commit "<tahap>: ringkasan".
  git add per nama berkas. Jangan push.
- Tulis docs/2026-12-25/hp-gerak-chat/laporan-<tahap>.md: selesai, tidak dikerjakan, beda dari
  gambar, PERLU DICEK. Lalu BERHENTI, jangan lanjut ke tahap berikutnya.
```

---

## 0. Baca, periksa, laporkan (tanpa kode app)

```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang isinya berubah dan belum
   dikomit, BERHENTI dan tanya (beda akhir baris CRLF saja bukan perubahan). Berkas tak terlacak
   milik pekerjaan lain dibiarkan.
2. Pangkal cabang: cari commit "Z:" atau "H5:" dari paket jenuh-bawah-broker-hp. Bila sudah di
   origin/main, pakai origin/main; bila belum, ujung cabang fitur/jenuh-bawah-broker-hp-20261225.
   Bila paket itu belum dikerjakan sama sekali, BERHENTI dan tanya Ikhsan. Pastikan commit
   perapian a492a32 ikut. Buat cabang fitur/hp-gerak-chat-20261225 dan komit hanya folder
   docs/2026-12-25/hp-gerak-chat/ dengan pesan "0: paket dokumen gerak dan chat HP".
3. flutter --version, flutter analyze, flutter test, dan build APK debug dengan cara di
   docs/versi.md. Catat hasil dan jumlah tesnya.
4. Baca rangkuman, seluruh batasan logika, dan lihat semua gambar di acuan/artboard sekali.
5. Pastikan ada dan catat lokasinya: DockSeluler, KerangkaSeluler, routerSelulerProvider, HalamanTab,
   gulirKeAtas, KepalaSaham, BilahDetailMenempel, BarisChipLompat, TitikPosisi, arahGeser, StripSwing,
   bukaDetail, IsiIntip, KartuChart, silangDetailProvider, KartuTabIhsg, RingkasanJurnal,
   periksaJadwal, KunciPengaturan.semua, jarakMendesak, levelTerdekat, PanelMintaAnalisaHp,
   KartuLaptopHp, KartuKemajuanAnalisa, PekerjaAntreanLaptop, TahapAnalisaB, TahapLaptop,
   ChatNotifier, KeadaanChat, uraiJawaban, tandaiAngka, olahGambarChat, terimaDariHpProvider,
   akhiriSesiData, dan keenam showModalBottomSheet di LB1.
6. Jawab dari kode atau sumber SDK dan paket, bukan dugaan, dengan berkas:baris:
   a. Tanda tangan StatefulShellRoute dengan navigatorContainerBuilder di versi go_router terpasang.
   b. Tanda tangan handleStartBackGesture dan tiga metode pasangannya di SDK terpasang, dan apakah
      manifest perlu enableOnBackInvokedCallback pada targetSdk proyek (KM6).
   c. Apakah motor 2.0.0 bisa dipasang (flutter pub add motor:2.0.0 --dry-run) dan apakah semua API
      di GD1 ada.
   d. Semua tempat yang memakai angka 2% untuk "mendekati level" (JR8).
   e. Semua pemakaian WarnaSeluler.kunyit: tetap, atau berubah menurut TT4 sampai TT6.
   f. Apakah chat desktop boleh menjawab bersamaan dengan analisa B (CP6).
   g. Apakah pil "Kembali ke atas" sudah ada (DK7).
7. Tulis laporan-0.md: hasil 1 sampai 6, daftar berkas per tahap, dan perbedaan dari dokumen.
   Commit "0: laporan awal". BERHENTI.
```

## G1. Pegas, getar, sakelar, warna

```
Gambar: 50-GerakAturan, 31-Pengaturan (bagian Gerak dan getar), 49-GerakPengaturan.
Kerjakan GD1, GD3 sampai GD6, GD8, TT2. Paket yang boleh ditambah: motor, versi persis 2.0.0.
- lib/core/seluler/gerak.dart: karet, jepit, antara, keputusan lewat ambang (jarak atau kecepatan).
- lib/ui/tema_seluler/gerak_seluler.dart: tabel pegas GD1.
- Satu penyedia getar dan satu penyedia gerakPenuh. Dua sakelar di Pengaturan.
- Tes kebijakan baru: HapticFeedback hanya boleh dipanggil di satu berkas; pegas hanya dibuat di
  gerak_seluler.dart.
Belum ada layar lain yang berubah.
Tes: karet dari contoh/gerak.json; sakelar getar mati berarti nol panggilan platform; gerakPenuh
salah bila sakelar mati ATAU sistem meminta gerak dikurangi; kedua kunci lolos allowList dan bertahan
setelah app dibuka ulang; build APK dan build Windows berhasil dengan motor.
```

## G2. MA50 putih dan kartu swing netral

```
Gambar: 13-Detail (semua potongan), 16-Chart, 21-Rincian, 19a-JenuhDetail.
Kerjakan TT4, TT5, TT6, TT8.
Awas: garis putus-putus digambar di pelukis candle HP saja; pola putusnya tidak boleh bergeser saat
chart digeser; null di data MA50 memutus garis, bukan menyambungnya.
Tes: golden chart Detail, chart penuh, Rincian; StripSwing untuk perlu keputusan, tidak perlu, baru,
dan belum ada analisa.
```

## G3. Lembar seragam dan pesan bawah

```
Gambar: 49-GerakPengaturan, 09-Istilah, 12-Cari, 11-CariRiwayat, 18-PilihBroker, 25-MintaAnalisa.
Kerjakan LB1 sampai LB6 dan TT3. Pindahkan enam lembar satu per satu, jalankan tesnya tiap kali.
Awas: papan ketik di lembar Cari; lembar yang isinya lebih tinggi dari layar; tombol tutup tidak
menimpa judul panjang; pesan bawah yang tertinggal setelah pindah tab.
Tes: tutup lewat tarik pelan 34% (kembali) dan 36% (tutup), jentikan cepat, tirai, tombol kembali;
isi bergulir lalu ditarik; nilai kembalian lembar; versi diam; pesan bawah hilang setelah 5 detik
dan tidak ada di pohon widget; dua pesan berturut-turut.
```

## G4. Dock baru

```
Gambar: 36-ChatMasuk (susunan), 45-GerakTerbang (kaca dan huruf 13 px), 10-KeAtas, 23-Badge.
Kerjakan DK1, DK2, DK4 sampai DK7. DockSeluler menerima slot tombol kanan yang KOSONG dulu: tanpa
tombol Tanya dock tetap selebar layar.
Awas: isi halaman terakhir tidak tertutup dock; BackdropFilter hanya sebesar dock.
Tes: pil bergeser dan bisa dipotong; versi diam; badge 0, 3, 99; teks 200%; lebar 360 dengan slot
kosong dan slot terisi widget tiruan; ketuk tab aktif menggulir ke atas; jumlah pil Kembali ke atas
paling banyak satu.
```

## G5. Judul menyusut

```
Gambar: 14-DetailGulir, 43-GerakSusur, acuan/gerak/43-GerakSusur-Judul-menyusut.
Kerjakan JS1 sampai JS6. Baca dulu cara _bilahTampil dan bagianAktif bekerja di
layar_detail_seluler.dart: batas "bagian aktif" harus ikut tinggi kepala yang baru.
Awas: dua kode saham terlihat; kepala menutupi bagian yang dituju chip lompat; chip terakhir (ML)
tidak menyala di dasar halaman; tarik untuk menyegarkan (gulir negatif, t tetap 0).
Tes: judul_menyusut dari contoh/gerak.json; gulir naik turun cepat; ganti saham saat t = 1; IHSG;
offline; lebar 320; versi diam berganti sekali.
```

## G6. Kartu mekar, mundur, geser saham

```
Gambar: 42-GerakMekar, 15-GeserSaham, acuan/gerak/42-GerakMekar-Mekar dan -Mundur-dari-tepi.
Kerjakan KM1 sampai KM9. Ini tahap paling berisiko; kerjakan berurutan dan jalankan tes router
setelah tiap langkah:
1. Ganti indexedStack dengan navigatorContainerBuilder yang perilakunya SAMA PERSIS, tanpa gerak.
   Semua tes lama harus hijau. Commit "G6a: wadah tab".
2. Fungsi murni KM3 dan tesnya.
3. Mekar maju, lalu mundur lewat tombol kembali.
4. Isyarat kembali Android (KM6), lalu zona tepi 26 px.
5. Geser saham (KM8).
Awas: kartu asal hilang selamanya; sentuhan menembus ke halaman belakang; posisi gulir IHSG hilang;
notifikasi atau pintasan yang membuka Detail saat mekar berjalan; PopScope yang sudah ada.
Tes: kartu_mekar dari contoh/gerak.json; buka dari watchlist, saring, peta panas, Intip; ketuk dua
kartu cepat; mundur dibatalkan di 32% dan jadi di 34%; kembali lewat dock lalu kartu asal terlihat;
Detail dibuka dari dock tidak punya mundur; versi diam; geser saham di ujung daftar.
```

## G7. Intip

```
Gambar: 42-GerakMekar, 06-Intip, acuan/gerak/42-GerakMekar-Intip.
Kerjakan IT1 sampai IT4. Isi IsiIntip tidak dikurangi.
Tes: tahan 310 ms tidak membuka, 330 ms membuka; gerak 9 px membatalkan; gulir daftar tidak membuka;
lepas jari tidak membuka Detail; titik sentuh di pojok; tombol Buka Detail; teks 200%.
```

## G8. Susur chart

```
Gambar: 43-GerakSusur, acuan/gerak/43-GerakSusur-Susur-chart, 16-Chart.
Kerjakan SC1 sampai SC6. Layar chart penuh tidak berubah.
Awas: arena isyarat antara susur mendatar, gulir tegak, dan dua jari; jari kedua menempel saat susur
berjalan (susur berhenti rapi); membangun ulang seluruh Detail tiap bar (hanya kepala harga dan
lapisan sorotan yang berubah).
Tes: susur ke bar pertama dan terakhir; lepas; tegak tetap menggulir; dua jari tetap memperbesar;
harga saat susur sama dengan data; bar tanpa pendahulu "-"; saham kurang dari 60 bar.
```

## G9. Kota malam dan kalender bursa

```
Gambar: 44-GerakKalender, 32-AturIHSG, 04-Main, acuan/gerak/44-GerakKalender-*.
Kerjakan RK1 sampai RK10. Logika di lib/core/seluler/rekap_ihsg.dart dan kalender_bursa.dart dulu.
Awas: bulan berjalan dihitung dari tutup bulan sebelumnya, bukan bar pertama bulan itu; tanggal data
bukan jam HP; Januari; zona waktu.
Tes: hitungan bulan dan tahun dengan data buatan; pembanding tidak ada; bulan baru berisi satu hari;
semua tutup sama; libur, bolong, dan tanggal mendatang; kalender tahun belum tersedia;
kalender_tingkat dari contoh/gerak.json; susunan kartu lama yang tersimpan mendapat dua kartu baru
tanpa kehilangan urutan; lima status; tidak ada kerja animasi saat kartu di luar layar.
```

## G10. Donat Jurnal

```
Gambar: 48-GerakDonat, 22-Jurnal, acuan/gerak/48-GerakDonat-Putar-donat.
Kerjakan DN1 sampai DN5 dengan CustomPainter.
Tes: donat dari contoh/gerak.json; jumlah irisan = jumlah analisa selesai di RingkasanJurnal;
kategori nol; satu kategori 100%; kosong; ganti saringan saat irisan terpilih jadi nol; geser
memutar melewati titik atas; geser tegak tetap menggulir.
```

## G11. Roda jam dan ambang

```
Gambar: 49-GerakPengaturan, 31-Pengaturan, 03-Izin, 30-Ringkasan (jam 22.00 di gambar tidak dipakai).
Kerjakan JR1 sampai JR9. Logika jadwal dan ambang di lib/core/seluler dulu, tes lama tetap lulus.
Awas: isolate latar membaca pengaturan sendiri, jadi jam dan ambang harus terbaca di
pemeriksa_malam.dart juga, bukan hanya di layar.
Tes: roda_batas dari contoh/gerak.json; 21.44, 21.45, 22.14, 22.15 dengan bawaan; pilihan 23.30
diperiksa 23.59, 00.05 (ringkasan kemarin), 02.59, 03.00, dan malam Sabtu; nilai tersimpan rusak;
ambang 2% sama dengan penanda server; ambang 1 dan 5 mengubah semua tempat JR8 bersama-sama;
tutup tanpa Simpan tidak mengubah apa pun; aksi naik turun pembaca layar.
```

## G12. Tombol server dan laptop, progres B

```
Gambar: 26a-ProsesLaptop dan semua acuan/keadaan/26a-*, 13-Detail, 25-MintaAnalisa, 28-GagalAnalisa.
Kerjakan AL1 sampai AL5, AL7 sampai AL12. Kerjakan AL7 (desktop) dulu beserta tesnya, commit
"G12a: laporan tahap analisa B", baru HP.
Awas: dua jalur aktif bersamaan untuk saham yang sama; tahap yang mundur karena laporan datang
terlambat (tampilkan tahap terjauh); "Selesai" 1,5 detik tidak muncul lagi saat layar dibuka ulang.
Tes: tiap status dan tahap; tahap null; kuota habis; tabel antrean belum ada (jalur server tetap
jalan); batal kalah cepat dari laptop (0 baris); laptop melapor empat tahap berurutan sekali saja;
gagal di tengah tetap menutup langganan.
```

## G13. Progres naik tinggi

```
Gambar: 26b-ProsesNaik dan semua acuan/keadaan/26b-*, 20-Analisa.
Kerjakan AL6, AL8 sampai AL10 untuk jenis naik. Baca dulu _kerjakanNaik: status menunggu_pilihan
dipakai juga selama Claude menganalisa.
Tes: seluruh tabel AL6; Batalkan hanya di langkah 1 dan 3; 0 hasil lolos; 3 lolos 0 disimpan; gagal
"tidak ada kandidat".
```

## G14. Permintaan terbang

```
Gambar: 45-GerakTerbang, acuan/gerak/45-GerakTerbang-*.
Kerjakan TG1 sampai TG5.
Tes: terbang dari contoh/gerak.json; kirim gagal tidak menerbangkan; pindah tab, putar layar, dan ke
latar di tengah jalan tidak meninggalkan keping di Overlay; versi diam; getar sukses sekali per id.
```

## G15. Geser analisa ulang

```
Gambar: 47-GerakGeser, 23a-KartuAnalisa, acuan/gerak/47-GerakGeser-Geser-analisa-ulang.
Kerjakan GB1, GB3 sampai GB6. Buat komponen geser baris yang bisa dipakai lagi untuk riwayat chat.
Tes: 41% kembali, 43% jadi; jentikan 950 px per detik; ke kanan karet; gulir tegak; dua baris; batal
di lembar konfirmasi mengembalikan baris; aksi pembaca layar.
```

## C1. Model, repositori, kebijakan chat

```
Syarat: Ikhsan sudah menyetujui dan menerapkan SQL 026, dan menyetujui teks CLAUDE.md di rangkuman
bagian 5. Tanyakan dulu. Bila belum, BERHENTI.
Baca sql/026_chat_hp.sql. Kerjakan CP2 sampai CP4, CP16 (galat), CP27, CP28.
- Model dan status di lib/core/chat_hp/, repositori live dan contoh, provider, pengecualian di
  test/kebijakan/hanya_membaca_test.dart untuk berkas persis itu.
- Ubah CLAUDE.md aturan b dan c dengan teks yang disetujui, tidak lebih.
Contoh pola: permintaan_laptop_repository.dart.
Tes: kode 42P01, PGRST205, 42501, 23505, P0001, dan jaringan mati; perlu_dicek null dan kosong
dibedakan; status tak dikenal tidak merusak daftar; tes kebijakan menangkap upsert, rpc, tabel lain,
dan berkas lain.
```

## C2. Pekerja chat di desktop

```
Kerjakan CP5 sampai CP12 di lib/features/chat_hp/. Tidak ada layar yang berubah.
Baca ChatNotifier utuh, penjalan_chat_live.dart, dan pekerja_antrean_laptop.dart dulu.
1. Pisahkan inti _kirim supaya bisa menerima Chat tertentu, tanpa mengubah perilaku lama. Semua tes
   chat lama hijau TANPA diedit. Commit "C2a: inti kirim chat".
2. Pekerja, dibuat di app.dart seperti pekerjaAntreanLaptopProvider, hanya di app desktop.
3. Salin aset/tambahan_hp.v1.txt ke assets/chat/ dan daftarkan di pubspec.yaml.
Tes: sakelar mati; belum masuk; ambil kalah cepat; laptop sedang menjawab chat lain; dibatalkan di
tiap tahap; dihentikan saat menulis; chat dihapus dari HP di tengah jawaban; langganan penuh; batas
waktu; jaringan putus di update terakhir; riwayat laptop hilang (CP9); layar chat yang sedang dibuka
di laptop tidak berpindah; app ditutup di tengah jawaban.
```

## C3. Layar chat dan tombol Tanya

```
Gambar: 36, 37, 38, 39 di acuan/artboard dan semua acuan/keadaan/36-* dan 38-*.
Kerjakan CP13 sampai CP22, DK3, DK4. Rute /chat di luar kerangka tab, tanpa dock. Teks persis tabel
CP14.
Awas: papan ketik menutupi kotak tulis; daftar meloncat saat pengguna sedang membaca ke atas (ikut
gulir hanya bila sudah di dasar); kotak tulis terdorong keluar layar; tombol Tanya tampil padahal
tabel belum ada.
Tes: semua baris tabel CP14; "belum menjawab" muncul tepat sesudah 1 menit; kirim dua kali; batal
mengembalikan teks; hentikan; kirim ulang; jawaban tanpa format, sangat panjang, dan kosong;
perlu_dicek null, kosong, dan berisi; Siap hilang sesudah dibuka; pembacaan berkala berhenti di
latar; offline; teks 200% dengan papan ketik.
```

## C4. Riwayat dan hapus

```
Gambar: 40-ChatRiwayat, acuan/keadaan/40-*, 47-GerakGeser, acuan/gerak/47-GerakGeser-Geser-hapus.
Kerjakan CP23 sampai CP27, GB2, GB5. Pakai komponen geser dari G15 dan pesan bawah dari G3.
Tes: urungkan di detik 4; hapus dua chat berturut-turut (yang pertama tetap terhapus); keluar layar
sebelum 5 detik; app dimatikan sebelum 5 detik; hapus gagal; hapus chat yang sedang dijawab; hapus
semua saat tersaring; kosong; offline.
```

## C5. Gambar di chat

```
Syarat: SQL 027 disetujui dan diterapkan. Tanyakan dulu. Bila belum, BERHENTI.
Gambar: 41-ChatGambar dan semua acuan/keadaan/41-*.
Kerjakan CG1 sampai CG9. Paket yang boleh ditambah: image_picker 1.2.4. Bila Gradle gagal karena
image_picker_android (blok kotlin), kunci image_picker_android 0.8.13+17 di pubspec.yaml; jangan
mengubah AGP, Kotlin, atau gradle.properties. Bila tetap gagal, BERHENTI. Build APK DAN Windows.
Tes: batal memilih; bukan gambar; terlalu besar; unggah gagal lalu kirim ulang; kamera lalu app
dimatikan sistem (retrieveLostData); laptop menghapus dari bucket; sisa berkas lebih dari 1 hari;
sakelar Sertakan data mati dan hidup; berkas gambar hilang di HP.
```

## B1. Menu busur

```
Syarat: C3 selesai. Gambar: 46-GerakBusur, acuan/gerak/46-GerakBusur-Tahan-tombol.
Kerjakan BS1 sampai BS4.
Tes: busur dan busur_kena dari contoh/gerak.json; ketuk 200 ms membuka chat; tahan 280 ms membuka
busur dan TIDAK membuka chat saat dilepas; meluncur dan lepas di butir; lepas di luar; saham terpilih
IHSG; lebar 360 (butir Cari tidak keluar layar); pembaca layar.
```

## A. Pemeriksaan semua artboard

```
Tahap ini memeriksa, bukan menambah fitur.
1. Buat golden atau tangkapan layar app 390 px untuk setiap artboard di tabel rangkuman bagian 6.
2. Buka tiap pasang berdampingan. Tulis pemeriksaan-artboard.md dengan SATU baris per artboard, 58
   baris: sama, beda disengaja (sebut aturannya), atau beda tidak disengaja.
3. Perbaiki beda tidak disengaja yang berasal dari tahap G, C, atau B. Beda lama di layar yang tidak
   disentuh paket ini hanya dicatat, jangan diubah.
4. Cari sisa: warna di luar warna_seluler.dart, HapticFeedback langsung, SnackBar lama, kunyit yang
   melanggar TT4, teks "22.00" atau "2%" yang tertulis tetap, TODO.
5. flutter analyze dan flutter test penuh.
```

## Z. Uji sungguhan bersama Ikhsan

```
1. Build APK dan Windows dengan cara proyek. Jangan mengubah penandatanganan APK. Jangan push.
2. Bersama Ikhsan di HP sungguhan dan laptop dengan data live, catat lulus atau gagal beserta
   buktinya di hasil-uji.md:
   a. Kartu mekar dan mundur, dengan navigasi isyarat dan tiga tombol.
   b. Kelancaran: jalankan mode profile, buka DevTools, catat bingkai lebih dari 16 ms saat mekar,
      judul menyusut, susur chart, dan gulir dengan dock kaca.
   c. Getar terasa sesuai tabel GD5, dan sakelar Getar mematikan semuanya.
   d. "Hapus animasi" di setelan Android menyalakan versi diam.
   e. Angka kota malam dan kalender sama dengan IHSG di app desktop untuk 5 tanggal.
   f. Analisa di laptop: lima tahap berganti sesuai kenyataan. Naik tinggi: pilih di laptop.
   g. Ringkasan malam pada jam pilihan selain 21.45.
   h. Chat (bila C selesai): tanya, laptop mati, batal, hentikan, hapus, lanjut di laptop, gambar.
   i. Format jawaban chat: 5 pertanyaan berbeda, catat berapa yang menuruti format CP10.
   j. TalkBack: buka Detail, susur chart, kalender, donat, chat.
3. Tulis yang belum diuji apa adanya. BERHENTI dan tanya Ikhsan soal push dan PR.
```
