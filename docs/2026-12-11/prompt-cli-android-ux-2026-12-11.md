# Prompt Claude CLI: fitur kemudahan app Android, 11 Desember 2026

Pendamping: `rangkuman-fitur-mobile-2026-12-11.md` (folder yang sama). Desain: kanvas https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 (rujuk nama file `.dc.html`).
Jalankan prompt satu per satu, berurutan. Tiap prompt diakhiri laporan dan berhenti; lanjut ke prompt berikutnya hanya setelah Ikhsan bilang "lanjut".

Pengelompokan:
- UX0 persiapan (wajib, kecil)
- UX1 gabungan fitur kecil: perbaikan Watchlist saya, ketuk tab aktif ke atas, riwayat Cari, badge tab Analisa, pintasan ikon app, ikon notifikasi
- UX2 Peta panas (besar, sendiri)
- UX3 Detail: lompat bagian, kepala menempel, geser antar saham (besar, sendiri)
- UX4 Intip (tekan lama) dan Penjelasan istilah (sedang, digabung karena sama-sama lembar/kartu di atas layar)
- UX5 Atur kartu tab IHSG (sedang, sendiri karena mengubah susunan tab IHSG)

---

## Aturan bersama (tempel di awal tiap sesi)

```
Baca CLAUDE.md, docs/kontrak-data.md, dan docs/2026-12-11/rangkuman-fitur-mobile-2026-12-11.md.
Patuhi aturan a sampai m CLAUDE.md. Khusus Android:
- App hanya MEMBACA Supabase. Android tidak menulis apa pun, termasuk watchlist. Preferensi (urutan kartu, riwayat Cari) disimpan lokal di HP.
- Jangan mengarang nama tabel, kolom, view, paket, atau API Flutter. Bila tidak ada di kontrak-data atau kode: tulis PERLU DICEK, berhenti, laporkan. Kebutuhan skema ke docs/permintaan-skema.md (aturan k).
- Aturan d: data tidak ada = "-", nol sungguhan = "0".
- Aturan e: tiap panel baru punya tampilan untuk segar, sebagian, basi, kosong, dimatikan.
- Aturan f versi Android (PUTUSAN 6 Des): naik/turun memakai ikon garis tren + tanda +/−, bukan ▲▼. ◆ netral tetap.
- Aturan g: format angka Indonesia, minus "−" (U+2212).
- Token warna/fonta Android memakai tema seluler yang sudah ada (lib/ui/tema_seluler/ atau setara), bukan ZyColors desktop.
- Target sentuh minimal 48 dp.
- Teks antarmuka dan komentar dalam Bahasa Indonesia. Hal yang masih USULAN diberi komentar "USULAN".
- Akhir tiap prompt: flutter analyze bersih, flutter test hijau (tambah tes untuk logika baru), commit kecil "UXn-android: ringkasan". JANGAN push.
- Bila dokumen berbeda dari kode (nama file, kelas, perilaku), berhenti dan laporkan dulu (aturan j).
```

---

## UX0 Persiapan

```
1. git status. Bila ada perubahan belum dikomit, berhenti dan tanya Ikhsan.
2. Cari cabang Android terbaru (fitur/android-revisi-20261209 atau fitur/android). Laporkan mana yang terbaru dan apakah revisi 9 Des (REV1-REV11) sudah selesai.
3. Buat cabang fitur/android-ux-20261211 dari cabang terbaru itu.
4. Petakan kode yang akan disentuh dan laporkan path aslinya: entry point Android (main_android.dart), shell tab dan dock, tab IHSG dan daftar kartunya, kartu Watchlist saya, layar Detail dan bagian-bagiannya, layar Cari, tab Analisa dan sumber status swing, lapisan cache JSON, tema seluler, konfigurasi notifikasi lokal, AndroidManifest.
5. Cek docs/kontrak-data.md untuk: kolom watchlist.broker_collect, sumber ubah harian semua saham, BIG/RITEL 7D, status analisa "perlu keputusan". Tandai yang tidak ada sebagai PERLU DICEK.
6. Jangan ubah kode di UX0. Laporkan lalu berhenti.
```

---

## UX1 Gabungan fitur kecil

Desain: Main.dc.html (kartu Watchlist saya), KeAtas.dc.html, CariRiwayat.dc.html, Badge.dc.html, Logo.dc.html.

```
Kerjakan berurutan, satu commit per butir.

UX1a Watchlist saya hanya saham ber-broker (PUTUSAN D11-1)
- Saring kartu Watchlist saya di tab IHSG: watchlist.is_active = true AND watchlist.broker_collect = true milik pengguna yang login. Bila broker_collect tidak ada di kontrak-data atau model Dart: PERLU DICEK, berhenti.
- Saring di kueri (bukan hanya di UI) bila repositori sudah punya fungsi baca watchlist; jangan ubah perilaku desktop.
- Label kecil "N saham berdata broker" dengan N dari data. Bila jumlah kotak ganjil, sel terakhir berisi keterangan "Hanya saham dengan data broker. Saham lain ada di Peta panas."
- Keadaan: kosong (0 saham ber-broker) tampil teks penjelas, bukan kartu hilang.
- Tes: saham broker_collect=false tidak tampil; urutan kode; label jumlah.

UX1b Ketuk tab aktif = gulir ke atas
- Di dock, mengetuk tab yang sedang aktif menggulir halaman tab itu ke posisi 0 dengan animasi singkat (hormati pengaturan kurangi animasi). Tiap tab memakai ScrollController sendiri.
- Tes widget: gulir ke bawah, ketuk tab aktif, posisi kembali 0.

UX1c Riwayat Cari
- Saat kolom cari kosong: chip saham Watchlist saya (hasil UX1a), lalu "Terakhir dibuka" maks 5 (terbaru di atas, dengan waktu relatif), tombol "Hapus riwayat".
- Riwayat ditambah saat Detail saham dibuka dari mana pun. Duplikat dipindah ke atas. Disimpan lokal (pakai mekanisme penyimpanan lokal yang sudah ada di app, misalnya cache JSON; jangan tambah paket baru tanpa bertanya).
- Tes: batas 5, urutan, duplikat, hapus.

UX1d Badge tab Analisa
- Badge kunyit di pojok ikon Analisa = jumlah analisa yang perlu keputusan. "9+" bila >9. Tanpa badge bila 0 atau bila status belum terambil.
- PERLU DICEK dulu: definisi "perlu keputusan" di kode (status swing mana). Bila tidak ada definisi tertulis, berhenti dan tanya Ikhsan; jangan menebak.
- Semantics label: "Analisa, N perlu keputusan".
- Tes: 0, 1, 10 (9+), data belum ada.

UX1e Pintasan tekan lama ikon app dan ikon notifikasi
- Pintasan statis Android (shortcuts.xml lewat AndroidManifest): Peta panas, Analisa swing, Cari saham. Arahkan ke deep link/route yang sama dengan notifikasi. Bila route Peta panas belum ada, pintasan itu ditambahkan di UX2.
- Ikon notifikasi kecil satu warna (Z yang naik tanpa kotak, lihat Logo.dc.html) sebagai drawable notifikasi. Titik di ikon app dari launcher: pastikan channel notifikasi tidak mematikan badge (setShowBadge default). Jangan tambah paket badge pihak ketiga.
- Bila perlu paket baru (mis. untuk pintasan dinamis), berhenti dan tanya; target cukup pintasan statis.

Akhir UX1: analyze, test, laporkan per butir (selesai / PERLU DICEK), berhenti.
```

---

## UX2 Peta panas

Desain: Main.dc.html (widget Peta panas), PetaPanas.dc.html (layar lengkap). Aturan warna: rangkuman bagian 3.2.

```
UX2a Sumber data
- Ubah harian persen = (close hari bursa terakhir / close hari bursa sebelumnya − 1) × 100 untuk semua saham watchlist aktif (102 saat ini).
- Cari sumber di kontrak-data dan kode yang ada (repositori harga, cache JSON). JANGAN memindai seluruh price_history: ingat batas 1000 baris PostgREST dan 504 pada v_price_freshness (temuan 9 Des). Bila tidak ada view/tabel ringkas yang memberi 2 close terakhir per saham, berhenti, tulis kebutuhan ke docs/permintaan-skema.md (mis. view "ubah harian per saham"), dan pakai data cache yang ada hanya bila Ikhsan setuju.
- Saham tanpa bar pada hari bursa terakhir = tidak ada data ("-"), bukan 0.
- Simpan ke cache JSON mengikuti pola write-through yang ada.

UX2b Skala warna 9 tingkat (PUTUSAN D11-3)
- Satu fungsi murni warnaPetaPanas(double? persen) -> (latar, teks) di lapisan tema seluler. Nilai dan batas persis seperti rangkuman 3.2; nilai tepat di batas masuk tingkat yang lebih dekat ke nol; null = kotak garis putus-putus.
- Tes unit untuk tiap batas: −5,5, −3,5, −1,5, −0,01, 0, +0,01, +1,5, +3,5, +5,5, null.

UX2c Widget di tab IHSG (setelah Watchlist saya)
- Bilah naik/datar/turun dengan jumlah, 8 naik terbesar dan 8 turun terbesar (USULAN), legenda bertingkat, tombol "Buka peta N saham".
- Kotak: kode, persen dengan tanda dan ikon garis; saham Watchlist saya diberi bingkai lavender.
- Keadaan segar/sebagian/basi/kosong/dimatikan.

UX2d Layar Peta panas
- Route baru (juga tujuan pintasan UX1e). Hero jumlah naik/turun/datar, cari kode, chip filter Semua / Watchlist saya / Saham B / Sektor (Sektor nonaktif dengan keterangan "menunggu data sektor"), urut Naik ke turun / Turun ke naik / Kode, grid 4 kolom kotak sama besar (bukan treemap).
- "Saham B": pakai definisi yang sudah ada di kode; bila tidak ada, PERLU DICEK.
- Ketuk kotak = Detail. Tekan lama disiapkan untuk Intip (UX4); sebelum UX4 cukup tidak melakukan apa pun.
- Grid memakai builder (lazy), bukan membangun 102 widget sekaligus.
- Tes widget: filter, urut, cari, kotak "-".

Akhir UX2: analyze, test, laporkan sumber data yang dipakai dan yang PERLU DICEK, berhenti.
```

---

## UX3 Detail: lompat bagian, kepala menempel, geser antar saham

Desain: Detail.dc.html (chip dan titik 1/5), DetailGulir.dc.html (kepala menempel), GeserSaham.dc.html.

```
UX3a Chip lompat bagian
- Baris chip di bawah harga: Chart, Analisa, Teknikal, Broker, Berita, ML; hanya bagian yang benar-benar ada di layar Detail saat ini (bagian yang belum dibangun tidak diberi chip).
- Ketuk chip = gulir ke bagian itu (GlobalKey + Scrollable.ensureVisible atau setara yang sudah ada). Chip aktif mengikuti bagian yang terlihat.

UX3b Kepala menempel
- Saat kepala saham keluar layar, tampil bilah ringkas menempel di atas: kode, harga, perubahan (ikon garis + tanda +/−), titik posisi, tombol cari, dan baris chip. Pakai sliver yang sudah ada di Flutter (mis. SliverPersistentHeader pinned); jangan tambah paket.
- Uji di teks sistem 200% (artboard Teks200): bilah tidak terpotong.

UX3c Geser antar saham watchlist
- Titik posisi "i/N" di kanan nama untuk saham Watchlist saya (hasil UX1a). Geser kiri/kanan hanya di area kepala dan chart untuk pindah saham berikutnya/sebelumnya. Area lain tetap gulir vertikal biasa; jangan bentrok dengan gestur chart (geser chart sendiri tetap berfungsi bila ada; laporkan bila bentrok).
- Saham yang dibuka dari Cari dan bukan watchlist: tanpa titik, tanpa geser.
- Tombol back tetap kembali ke layar sebelum Detail, bukan ke saham sebelumnya.

Tes widget: chip menggulir, bilah menempel muncul setelah gulir, geser mengganti saham, saham non-watchlist tanpa titik.
Akhir UX3: analyze, test, laporkan, berhenti.
```

---

## UX4 Intip dan Penjelasan istilah

Desain: Intip.dc.html, Istilah.dc.html.

```
UX4a Intip (tekan lama)
- Tekan lama kotak di Peta panas, Watchlist saya, dan daftar Saring saham membuka kartu di atas layar (lapisan gelap di belakang): kode, nama, status data, harga, perubahan, garis 20 hari, BIG 7D, RITEL 7D, status analisa, Stoch RSI, tanda Watchlist saya; tombol Tutup dan Buka Detail. Ketuk di luar atau back = tutup.
- Hanya dari data yang sudah ada di cache/repositori; nilai tidak ada = "-". BIG/RITEL 7D: pakai sumber yang dipakai panel Broker; bila saham tanpa data broker, tampil "-".
- Getaran haptik tidak dipakai (ditunda).

UX4b Penjelasan istilah
- Ikon info (target 48 dp) di samping label: Stoch RSI di tab IHSG, prob_up, Akum/Dist, BIG/RITEL, Wilson 95%, R : R, Saham B (letakkan di tempat label itu sudah muncul).
- Ketuk membuka lembar bawah: istilah yang diketuk terbuka di atas, istilah lain bisa dibuka/tutup. Teks statis dalam satu file Dart (salin isi dari Istilah.dc.html). prob_up wajib: "peluang menyentuh batas atas lebih dulu, bukan peluang naik; bandingkan dengan base rate 0,27".

Tes widget: tekan lama membuka Intip, Buka Detail menavigasi, ikon info membuka istilah yang benar.
Akhir UX4: analyze, test, laporkan, berhenti.
```

---

## UX5 Atur kartu tab IHSG

Desain: AturIHSG.dc.html, Pengaturan.dc.html (baris "Kartu tab IHSG").

```
- Pengaturan > Lainnya > Kartu tab IHSG membuka layar daftar kartu tab IHSG dengan saklar tampil/sembunyi dan pegangan seret (ReorderableListView bawaan Flutter).
- Kartu IHSG terkunci: selalu tampil dan selalu paling atas (tanpa saklar, dengan ikon kunci).
- Tombol "Kembalikan urutan awal".
- Simpan lokal (mekanisme yang sama dengan UX1c). Kartu baru yang belum ada di simpanan muncul di posisi bawaannya; kartu yang dihapus dari kode diabaikan.
- Tab IHSG membaca susunan ini. Kartu tersembunyi tidak dibangun di layar, tetapi data untuk ringkasan malam tetap diambil seperti sekarang.
- Tes: urut ulang tersimpan, kartu IHSG tidak bisa disembunyikan/dipindah, reset, kartu baru.

Akhir UX5: analyze, test, laporkan. Lalu tulis docs/2026-12-11/hasil-ux-android-2026-12-11.md: daftar commit, hal PERLU DICEK, hal USULAN yang dipakai. Jangan push. Berhenti.
```
