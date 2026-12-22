# Rangkuman fitur app Android, 11 Desember 2026

Sumber: thread "Desain kanvas mobile Android zyStock" (Claude, 11 Des 2026).
Kanvas: https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 (30 artboard, disusun ulang per alur pada 11 Des).
Status: desain disetujui Ikhsan ("mantap", "sudah sesuai"). Semua angka di kanvas data contoh. Belum ada kode.
Prompt CLI: `prompt-cli-android-ux-2026-12-11.md` di folder yang sama.

## 1. Peta artboard (penomoran baru 11 Des, nomor lama tidak berlaku)

| Baris | No | Artboard (file) |
|---|---|---|
| Masuk dan pertama kali | 1-3 | Login, Pertama, Izin |
| Tab IHSG | 4-10 | Main (Tab IHSG), PetaPanas, Intip, Kategori (Saring saham), PilihSektor, Istilah, KeAtas |
| Cari dan Detail saham | 11-19 | CariRiwayat, Cari, Detail, DetailGulir, GeserSaham, Chart, TeknikalSaham, PilihBroker, BeritaSaham |
| Analisa swing | 20-23 | Analisa, Rincian, Jurnal, Badge |
| Notifikasi dan pengaturan | 24-27 | Notifikasi, Ringkasan, Pengaturan, AturIHSG |
| Keadaan data, teks besar, logo | 28-30 | Offline, Teks200, Logo |

Rujuk artboard dengan nama file `.dc.html`, bukan nomor.

## 2. Keputusan baru 11 Des 2026

PUTUSAN (Ikhsan):
- D11-1 Watchlist saya di tab IHSG hanya saham ber-broker: `watchlist.is_active = true AND watchlist.broker_collect = true` milik pengguna. Fakta (kueri baca-saja 11 Des): 102 baris aktif, 5 ber-broker (BBCA, CBRE, CUAN, DOOH, MMIX). CBRE masih ber-broker walau catatan lama menyebut dihapus: PERLU DICEK Ikhsan.
- D11-2 Peta panas masuk tahap sekarang (tadinya fase 2, keputusan K 6 Des). Grid kotak sama besar 4 kolom, bukan treemap.
- D11-3 Skala warna peta panas 9 tingkat, sama untuk HP dan desktop (desktop diteruskan ke koordinator 11 Des).
- D11-4 Dock tetap 3 tab (IHSG, Detail, Analisa). Fitur baru masuk di dalam tab atau berupa lembar.
- D11-5 Tujuh fitur kemudahan disetujui untuk didesain: lompat bagian + kepala menempel, geser antar saham, intip (tekan lama), penjelasan istilah, atur kartu IHSG, ketuk tab aktif ke atas, riwayat Cari. Ditambah badge tab Analisa, titik notifikasi di ikon, pintasan tekan lama ikon app.

USULAN (Claude, tandai "USULAN" di komentar kode bila dipakai):
- Grid peta panas: widget di IHSG menampilkan 8 naik terbesar + 8 turun terbesar; layar lengkap 102 kotak.
- Intip menampilkan BIG 7D dan RITEL 7D, Stoch RSI, status analisa.
- Riwayat Cari menyimpan 5 saham, lokal.

Tetap ditunda: widget layar utama Android (harus native; desain sudah ada di artboard Logo), getar, mode hemat data.

## 3. Fitur dan aturannya

### 3.1 Watchlist saya (perbaikan)
- Kartu berisi saham dari D11-1 saja, urut kode. Sel terakhir (bila ganjil) berisi keterangan "Hanya saham dengan data broker. Saham lain ada di Peta panas. Ubah daftar lewat terminal desktop." Android tetap baca saja.
- Judul kecil: "5 saham berdata broker" (angka dari data, bukan tetap).

### 3.2 Peta panas
- Widget di tab IHSG setelah Watchlist saya: bilah naik/datar/turun dengan jumlah, "Naik terbesar" 8 kotak, "Turun terbesar" 8 kotak, legenda bertingkat, tombol "Buka peta N saham".
- Layar lengkap: hero lavender jumlah naik/turun/datar, cari kode, chip filter Semua / Watchlist saya / Saham B / Sektor (Sektor nonaktif sampai tabel sektor ada), urut Naik ke turun / Turun ke naik / Kode, grid 4 kolom.
- Nilai = ubah harian persen = (close hari bursa terakhir / close hari bursa sebelumnya − 1) × 100. Hanya dari data yang ada; saham tanpa bar terakhir tampil kotak garis putus-putus "-" (aturan d). 0,00% hanya bila dua close sama.
- Skala 9 tingkat (latar / teks):
  - ≤ −5,5%: #FF6B7E / #0E1220
  - −5,5 s.d. −3,5: #D9475C / putih
  - −3,5 s.d. −1,5: #A6384B / putih
  - −1,5 s.d. < 0: #6E2D3D / #F3D9DE
  - 0,00%: #343B55 / #C9CEDF
  - > 0 s.d. +1,5: #1F5747 / #D8F5EA
  - +1,5 s.d. +3,5: #24855F / putih
  - +3,5 s.d. +5,5: #2DB47D / #0E1220
  - ≥ +5,5%: #4BE3A0 / #0E1220
  Batas: nilai tepat di batas masuk tingkat yang lebih dekat ke nol (mis. +1,50 di "> 0 s.d. +1,5").
- Persen selalu ditulis di kotak (warna bukan satu-satunya penanda). Saham watchlist diberi bingkai lavender 2,5 px. Ketuk kotak = Detail; tekan lama = Intip.
- Status kotak/layar ikut enum (segar/sebagian/basi/kosong/dimatikan): sebagian bila ada saham tanpa bar terakhir.

### 3.3 Detail: lompat bagian, kepala menempel, geser antar saham
- Baris chip Chart, Analisa, Teknikal, Broker, Berita, ML di bawah harga. Chip aktif mengikuti bagian yang terlihat; ketuk = gulir ke bagian itu.
- Saat kepala saham lewat dari layar, bilah ringkas menempel: kode, harga, perubahan (ikon garis + tanda), titik posisi, tombol cari, dan baris chip.
- Titik posisi "1/5" di kanan nama saham. Geser kiri/kanan hanya di area kepala dan chart untuk pindah saham watchlist berikutnya. Saham dari Cari yang bukan watchlist: tanpa titik, tanpa geser.

### 3.4 Intip (tekan lama)
- Tekan lama kotak di Peta panas, Watchlist saya, dan daftar Saring saham membuka kartu: kode, nama, status data, harga, perubahan, garis 20 hari, BIG 7D, RITEL 7D, status analisa ("-" bila tidak ada), Stoch RSI, tanda Watchlist saya; tombol Tutup dan Buka Detail. Ketuk di luar menutup.

### 3.5 Penjelasan istilah
- Ikon info (target 44 px) di samping istilah teknis; membuka lembar: penjelasan istilah yang diketuk di atas, lalu daftar lain yang bisa dibuka: prob_up, Akum dan Dist, BIG dan RITEL, Wilson 95%, R : R, Saham B. Teks statis di app (tidak dari server). Isi teks lihat artboard Istilah.
- Isi prob_up wajib: "peluang menyentuh batas atas lebih dulu, bukan peluang naik; bandingkan dengan base rate 0,27".

### 3.6 Atur kartu tab IHSG
- Pengaturan > Lainnya > Kartu tab IHSG. Daftar kartu dengan saklar tampil dan pegangan seret. Kartu IHSG terkunci (selalu tampil). Tombol "Kembalikan urutan awal". Disimpan lokal di HP. Kartu yang disembunyikan tetap boleh diambil datanya untuk ringkasan malam.

### 3.7 Ketuk tab aktif = ke atas
- Mengetuk ikon tab yang sedang aktif menggulir halaman itu ke atas (IHSG, Detail, Analisa).

### 3.8 Riwayat Cari
- Saat kolom kosong: chip 5 saham watchlist, lalu "Terakhir dibuka" (maks 5, terbaru di atas, dengan waktu), tombol "Hapus riwayat". Lokal di HP.

### 3.9 Badge tab Analisa
- Badge kunyit di pojok ikon Analisa = jumlah analisa berstatus perlu keputusan; "9+" bila lebih dari 9; tanpa badge bila 0; tidak tampil bila status belum terambil. Label aksesibilitas "Analisa, N perlu keputusan". Tab lain tanpa badge.
- PERLU DICEK: definisi "perlu keputusan" di kode (status swing yang mana). Jangan menebak.

### 3.10 Ikon app: titik notifikasi, pintasan, ikon notifikasi
- Titik di ikon otomatis dari launcher saat ada notifikasi aktif (Android 8+); tidak ada kode khusus selain channel notifikasi dengan badge aktif.
- Pintasan statis tekan lama ikon: Peta panas, Analisa swing, Cari saham; memakai deep link yang sama dengan notifikasi.
- Ikon notifikasi kecil satu warna (Z yang naik tanpa kotak).

## 4. Data dan batasan
- App hanya membaca Supabase (aturan b). Tidak ada penulisan baru; semua preferensi (urutan kartu, riwayat) lokal.
- Nama tabel/kolom untuk ubah harian 102 saham, BIG/RITEL 7D, status analisa: ambil dari `docs/kontrak-data.md` dan kode yang ada. Bila tidak ada: PERLU DICEK, berhenti, tulis ke `docs/permintaan-skema.md` (aturan i, k).
- Batas 1000 baris PostgREST: ambil 2 bar terakhir per saham dengan cara yang tidak memindai seluruh `price_history` (lihat temuan 9 Des soal `v_price_freshness`).
- Aturan f Android: semua ▲▼ diganti ikon garis tren naik/turun + tanda +/− (PUTUSAN 6 Des).

## 5. Menunggu / di luar prompt ini
- K16-K21 (berita per saham, broker flow kumulatif, rentang broker, filter sektor, target 48 dp, label sinyal) masih TERBUKA di rangkuman 7 Des; desainnya ada (BeritaSaham, PilihBroker, PilihSektor, Detail).
- Peta panas desktop: thread desain desktop (koordinator).
- Treemap per sektor: perlu data kapitalisasi pasar dan tabel sektor (belum ada).
