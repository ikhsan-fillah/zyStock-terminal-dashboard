# Implementasi tab Broker di Detail saham (Broker flow ringkas)

Tanggal: 25 Nov 2026. Status: **USULAN** (belum diputuskan final oleh Ikhsan; tulis "USULAN" di komentar kode).
Acuan visual: kanvas "Desain Terminal zyStock", artboard "2 · Detail saham", tab **Broker** (default). Artboard 2c (heatmap, konsentrasi) dan 2d (Broker flow lebar penuh) hanya usulan terpisah, JANGAN diimplementasi dari dokumen ini.
Semua angka di kanvas adalah **data contoh** yang dibuat acak-tetap dari kode saham, bukan data pasar.

Dokumen ini mengikuti `CLAUDE.md` repo (aturan a sampai m), `docs/kontrak-data.md`, dan Lampiran B di `docs/fase1/prompt-fase1-build.md`. Nama tabel dan kolom di bawah hanya yang ada di Lampiran B.6; yang bukan dari sana diberi label **PERLU DICEK** atau **USULAN nama**.

---

## 1. Ringkasan satu paragraf

Tab Broker punya tiga panel dalam satu baris: **Big player vs ritel** (sudah ada, dipersempit), **Net per hari** (sudah ada, diperlebar sedikit), dan **Broker flow · net kumulatif** (BARU). Broker flow menggambar garis net kumulatif harian untuk dua kelompok (Big, Ritel) dan lima broker bawaan (3 net beli terbesar, 2 net jual terbesar pada rentang terpilih), ditambah candle harga di sumbu kanan. Pengguna bisa menghapus garis lewat × pada chip, dan menambah atau mengganti broker lewat tombol **+** yang membuka popup berisi kotak cari dan daftar broker yang bisa digulir. Maksimal 8 garis.

## 2. Perubahan tata letak halaman Detail (revisi dari P11)

Kanvas sekarang berbeda dari tata letak yang sudah dibangun di app (baris 2 tinggi 330: Berita | ML | Broker net 10 hari). Perubahan:

| Bagian | Sekarang di app | Usulan kanvas |
|---|---|---|
| Baris 1 | tinggi 860 (chart besar + kolom kanan 396) | tinggi 830 |
| Baris 2 | tiga panel tetap: Berita, ML, Broker net 10 hari | **tab bar tinggi 30 + area tab tinggi 420** |
| Tab | tidak ada | **Broker** (default) · **Analisa** (swing, ML, berita) · **Fundamental** (ringkas) |
| Tinggi halaman | 1740 | **1400** |

Tab Broker: grid tiga kolom, jarak 6 px, tinggi 420.

| Kolom | Lebar | Isi |
|---|---|---|
| 1 | 392 px tetap | Big player vs ritel · net top 5 (isi lama, hanya dipersempit; grafik batang 3 kelompok 366 px) |
| 2 | fleksibel (sisa, sekitar 424 px pada layar 1440) | Net per hari (isi lama; grafik batang selebar panel; tombol rentang 15H/30H) |
| 3 | 600 px tetap | Broker flow · net kumulatif (BARU) |

Catatan: tab Analisa dan Fundamental juga memakai tinggi 420 (ikut tab Broker). Dua tab itu dibahas di dokumen terpisah (`implementasi-tab-fundamental.md`).

## 3. Anatomi panel Broker flow (600 x 420)

Dari atas ke bawah:

1. **Header** (28 px): "Broker flow · net kumulatif", kode saham, keterangan cakupan (mis. "15 hari · 28 Okt – 17 Nov"), lalu di kanan: harga terakhir saham dengan ▲/▼ dan persen ubah dari hari sebelumnya (teks biasa, tanpa kotak), lalu tag status.
2. **Baris kontrol** (30 px): label "Rentang" + tombol **7H**, **15H** (satu aktif), label "Satuan" + tombol **Lot** (statis), lalu di kanan tombol **Atur ulang** dan tombol **Harga** (menyalakan/mematikan candle; menyala bawaan).
3. **Baris chip** (44 px): satu chip per garis terpilih: titik warna, nama, tombol ×. Chip kelompok dinamai **Big** dan **Ritel**; chip broker memakai kode (mis. CC). Di ujung ada tombol **+**. Satu baris tanpa membungkus; ukuran chip dipadatkan agar 7 chip dan tombol + muat.
4. **Area chart** (576 x 292): lihat bagian 6. Dibungkus dengan jarak atas agar tidak menempel pada baris chip.
5. **Popup pilih broker** (312 x 346, melayang di kanan atas area chart, di atas chart): lihat bagian 5.

Tidak ada baris keterangan di bawah chart (sengaja dihapus agar chart lebih luas).

## 4. Kebutuhan data (bagian paling penting dan paling berisiko)

### 4.1 Yang sudah ada di kontrak data

| Kebutuhan UI | Sumber | Catatan |
|---|---|---|
| Candle harian (open, high, low, close) | `price_history`: `open_price`, `high_price`, `low_price`, `close_price`, `trade_date` | `volume` dalam LEMBAR. Tidak dipakai di panel ini. Sudah dibaca `HargaRepository`; pakai ulang. |
| Nama lengkap broker di popup | `broker_master`: `broker_code`, `nama_sekuritas` (89 baris, SELECT semua login) | Di kanvas nama lengkap belum ditampilkan; app boleh menampilkannya di baris popup. |
| Kelompok broker | `broker_group`: `broker_code`, `grp` (`ritel`, `bandar`, `asing`, `belum_diklasifikasi`, `big_player`), `rule_version` (35 baris) | **PERLU DICEK**: kanvas hanya mengenal Big, Ritel, Asing, dan Belum. Pemetaan `big_player` ke "Big", `ritel` ke "Ritel", `asing` ke filter "Asing" adalah usulan. Nasib `bandar` belum diputuskan (apakah termasuk Big?). |

### 4.2 Yang BELUM ada: net harian per broker

Broker flow butuh **net lot per broker per hari bursa** untuk banyak broker (kanvas memakai 20 broker, 15 hari). `broker_daily` (`ticker, trade_date, broker_code, side, rank_in_side, value_idr, lot, avg_price, captured_at`) hanya memuat broker teratas per sisi dan sedang kosong (dikosongkan 18 Nov 2026). Akibatnya:

- Broker yang tidak masuk daftar teratas pada suatu hari tidak punya baris pada hari itu, dan **tidak bisa dibedakan antara "net nol" dan "tidak terambil"**. Menjumlahkan hanya baris yang ada akan menghasilkan kumulatif yang salah.
- Ini sama dengan catatan di Lampiran B.6: net semua tidak bisa diturunkan dari `broker_daily`.

**Kebutuhan yang harus dibawa ke thread ML lewat `docs/permintaan-skema.md`** (aplikasi tidak mengubah skema, aturan k):

1. Satu keluaran per `(ticker, trade_date, broker_code)` berisi **net lot** (beli minus jual) dan penanda apakah broker itu terbaca penuh pada hari itu. Nama tabel atau view: **USULAN** `broker_net_daily`, bentuk final menunggu thread ML.
2. Aturan untuk broker yang tidak muncul di daftar harian: dianggap "tidak terbaca" (null), bukan 0, kecuali sumbernya memuat semua broker.
3. (Opsional) net dalam Rp (`value_idr` ada di `broker_daily`). Kanvas hanya menyediakan satuan **Lot**; mode Rp **PERLU DICEK** karena Stockbit sendiri tidak menyediakannya dan datanya belum ada.
4. Definisi **asing** (Q5): `broker_group.grp = 'asing'` atau tabel `foreign_panel_daily`. Belum diputuskan.
5. Penanda cakupan per hari: apakah hari itu terambil lengkap, sebagian, atau tidak (dipakai untuk status panel dan untuk memutus garis).

Sampai butir ini ada, `BrokerRepository` mengembalikan `null` untuk saham mana pun (status kosong), sama seperti panel Broker lain saat ini.

### 4.3 Pembagian tugas hitung (aturan PUTUSAN: "net semua" dari fungsi Python Ikhsan)

- **Server** (fungsi Python atau Edge Function, bukan app): net harian per broker. App tidak menghitung ulang "net semua" dari `broker_daily` hanya untuk mengisi angka (PUTUSAN di P11).
- **App** (hanya transformasi tampilan atas data yang sudah jadi, **USULAN**): akumulasi (cumulative sum) dari net harian, penjumlahan broker menjadi kelompok Big dan Ritel, peringkat top 3 net beli dan top 2 net jual pada rentang, dan semua skala sumbu. Alternatif: server juga mengirim kelompok dan peringkat. Mohon keputusan Ikhsan; bila server yang menghitung kelompok, aturan pembobotan kelompok harus diberi `rule_version` seperti `broker_group`.
- Peringatan keterbatasan yang harus tampil di app: Big dan Ritel hanya dari broker terklasifikasi (**35 dari 89 broker**), jadi net kelompok bukan net seluruh pasar.

## 5. Logika fitur

### 5.1 Model data (pure Dart, `lib/core/broker/`; nama USULAN)

```text
GarisFlow           kunci ('G:big' | 'G:rit' | 'B:<kode>'), nama, kelompok?, net per hari (double? — null = tidak ada data)
KumulatifFlow       daftar nilai kumulatif per hari bursa, null di hari tanpa data
SeriBrokerFlow      tanggal[], netPerBroker{kode: [double?]}, ohlc[] , status, cakupan
```

Nilai `null` berarti tidak ada data; **bukan 0** (aturan d). Angka 0 hanya bila datanya ada dan hasilnya nol.

### 5.2 Rentang

- Tombol **7H** = 7 hari bursa terakhir, **15H** = 15 hari bursa terakhir (hari bursa, bukan kalender; hari libur IDX tidak dihitung).
- Mengganti rentang **mengatur ulang pilihan garis ke bawaan** dan menghitung ulang peringkat.
- **PERLU DICEK**: cakupan data broker saat ini baru beberapa hari dan hanya 5 saham, jadi 15H bisa penuh hanya setelah koleksi berjalan cukup lama. Pakai status "sebagian" bila hari yang tersedia kurang dari rentang.

### 5.3 Net kumulatif

Untuk garis `g` dan hari bursa `i` dalam rentang (urut naik):

```text
kum[i] = null                    jika hari i tidak ada data untuk g
kum[i] = jumlah net[g][0..i]     (hanya hari yang ada datanya, mulai dari awal rentang, awal = 0)
```

- Garis **dimulai dari 0** pada awal rentang, bukan dari angka kumulatif sejarah.
- Hari tanpa data **memutus garis** (tidak diisi 0, tidak disambung lurus). Jumlah kumulatif tetap berlanjut setelah hari yang hilang (hari itu tidak menambah apa-apa).
- Titik terakhir tiap garis diberi titik penanda dan label ujung ("CC ▲", "RITEL ▼"): ▲ bila kumulatif akhir > 0, ▼ bila < 0, tanpa tanda bila tepat 0 (warna bukan satu-satunya penanda, aturan f).

### 5.4 Pilihan garis bawaan

```text
net[b]   = jumlah net harian broker b pada rentang (hanya hari yang ada datanya)
top beli = 3 broker dengan net[b] > 0 terbesar
top jual = 2 broker dengan net[b] < 0 terkecil (paling negatif)
bawaan   = [Big, Ritel] + top beli + top jual           // urut itu, warna palet dibagi berurutan
```

- Bila kurang dari 3 broker net beli atau kurang dari 2 broker net jual, tampilkan yang ada (tidak diisi broker lain).
- Kelompok "belum diklasifikasi" **tidak pernah** menjadi garis.
- Tombol **Atur ulang** kembali ke bawaan dan menghapus pesan peringatan.

### 5.5 Menambah, mengganti, dan menghapus garis

- **×** pada chip menghapus garis itu. Boleh sampai nol garis (chart kosong dengan teks "Pilih broker lewat +").
- **+** membuka atau menutup popup. Klik baris di popup **menambah** garis bila belum terpilih, **menghapus** bila sudah terpilih. "Mengganti broker" = hapus satu, tambah yang lain; popup tetap terbuka supaya bisa memilih beberapa.
- Maksimal **8 garis**. Bila penuh, klik baris baru menampilkan pesan amber singkat "Maksimal 8 garis. Hapus satu dulu." dan tidak menambah.
- Warna garis broker diambil dari palet 8 warna: indeks bebas terkecil. Warna dilepas saat garis dihapus, sehingga tidak ada dua garis dengan warna sama. Big dan Ritel punya warna tetap.

| Peran | Warna |
|---|---|
| Big | `#5AAEFF` (biru aksen) |
| Ritel | `#F2B544` (kuning-jingga) |
| Palet broker (urut) | `#4FD1C5` teal, `#B49CFF` ungu, `#FF7AB6` pink, `#A3E635` hijau limau, `#E5E7EB` putih, `#C08457` cokelat, `#9CA3AF` abu, `#D946EF` magenta |

Palet sengaja menghindari merah dan hijau naik/turun, biru Big, dan kuning-jingga Ritel supaya tidak ada dua garis yang mirip. Periksa kontras terhadap latar `#10161D` (target 3:1 untuk garis). Nilai persis masuk `ZyColors`/`lib/ui/tema` bukan di widget.

### 5.6 Popup pilih broker

- Posisi: melayang di kanan atas area chart, lebar 312, tinggi 346, di atas chart. Ditutup dengan **Batal**; chart tetap interaktif setelah ditutup. Disarankan juga menutup dengan tombol Esc (pengganti kanvas, USULAN).
- **Kotak cari**: mencocokkan kode broker (tidak peka huruf besar-kecil, cocok sebagian) dan nama kelompok ("big", "ritel") untuk baris kelompok. Nama sekuritas dari `broker_master.nama_sekuritas` boleh ikut dicocokkan (USULAN). Bila tidak ada yang cocok: "Tidak ada broker yang cocok dengan pencarian."
- **Filter** (pil): **Semua**, **Big**, **Ritel**, **Asing**. Filter Local dan BUMN milik Stockbit TIDAK dipakai karena klasifikasinya tidak kita punya. Filter Asing bergantung pada definisi asing (4.2 butir 4).
- **Daftar** (digulir vertikal, scrollbar disembunyikan, aturan h): bagian **Kelompok** (Big player, Ritel; hanya muncul pada filter Semua) lalu **▲ Akumulasi · net beli bersih** (urut dari terbesar) lalu **▼ Distribusi · net jual bersih** (urut dari paling negatif). Broker dengan net tepat 0 tidak punya bagian sendiri (belum diputuskan; **PERLU DICEK**).
- Baris: kotak centang berwarna garis, kode (atau nama kelompok), tag kelompok (BIG, RITEL, BELUM, GRUP), batang tipis proporsional terhadap net absolut terbesar, angka net rentang bertanda ▲/▼ atau +/− (aturan f dan g).
- Penghitung "N broker" di kanan filter.
- Catatan kecil di bawah popup: "Klik baris untuk menambah atau mengganti garis."

### 5.7 Candle harga dan tombol Harga

- Candle: hijau bila tutup >= buka, merah bila lebih kecil; badan 0,5 opacity agar garis broker tetap terbaca; lebar badan = min(16, 42% dari jarak antarhari), minimal 5 px; sumbu kanan sendiri.
- Tombol **Harga** mematikan candle dan sumbu kanan sekaligus.
- Harga terakhir di header: tutup hari terakhir dalam rentang dan persen ubah terhadap tutup sebelumnya (▲/▼ dan +/−, minus sebenarnya U+2212). Sumbu kanan **tidak** memakai kotak tag harga.
- Harga mengikuti aturan tick IDX untuk pembulatan label (tabel tick masih PERLU DICEK, Q11).

### 5.8 Sumbu: kiri, kanan, dan bawah (dinamis dan sejajar)

Syarat dari Ikhsan: ketiga sumbu **dinamis** (berubah mengikuti garis yang tampil dan rentang), angkanya bulat, kiri dan kanan **sejajar** pada garis bantu yang sama, tanggal hanya perwakilan dengan jarak sama.

**Sumbu kiri (net kumulatif, lot)**

```text
lo, hi    = min dan max semua nilai kumulatif garis yang tampil, termasuk 0; tambah 6% jarak
langkah   = langkah_bulat((hi - lo) / 6)          // kelipatan 1, 2, 5, 10 x 10^n
lo        = floor(lo / langkah) * langkah
hi        = ceil(hi / langkah) * langkah
K         = (hi - lo) / langkah                    // jumlah selang, minimal 2
tick ke k = lo + k * langkah, k = 0..K            // satu garis bantu per tick
```

Label ringkas dengan K dan M: `150K`, `1,5M`, `0`, `−50K` (koma desimal, minus U+2212). Format angka mengikuti `lib/core/format` (titik ribuan untuk angka penuh di tooltip dan popup). Garis putus-putus di nilai 0.

**Sumbu kanan (harga)**: memakai jumlah selang **K yang sama**, sehingga setiap tick kanan berada di garis bantu yang sama dengan tick kiri.

```text
langkahH  = langkah_bulat((hMax - hMin) / K)      // dinaikkan sampai pMin + K*langkahH >= hMax
pMin      = floor(hMin / langkahH) * langkahH
pMax      = pMin + K * langkahH
label k   = pMin + k * langkahH                    // angka bulat saham, tanpa tag kotak
```

Candle diskala ke [pMin, pMax] pada tinggi plot yang sama.

**Sumbu bawah (tanggal)**: label hanya tiap **2 hari bursa**, berjarak sama, mulai dari hari pertama dan berakhir di hari terakhir bila indeksnya genap (untuk 15H dan 7H selalu terpenuhi). Untuk rentang lain yang bukan jumlah ganjil, usulan: ambil mundur dari hari terakhir tiap 2 hari supaya hari terakhir selalu berlabel (ketentuan belum diuji; **PERLU DICEK**). Format "28 Okt", "3 Nov". Hari tanpa data memakai warna abu lebih redup.

**Jarak**: label kiri berhenti sekitar 16 px dari garis plot (tidak menempel). Label ujung garis di kanan ditaruh sekitar 9 px dari akhir plot dan diberi jarak vertikal minimal 13 px antarlabel (urut dari atas, geser ke bawah bila bertabrakan). Skala harga di kanan berjarak sekitar 62 px dari akhir plot.

### 5.9 Lima keadaan data (aturan e: enum `segar, sebagian, basi, kosong, dimatikan`)

| Keadaan | Tag | Tampilan panel |
|---|---|---|
| segar | `● SEGAR` hijau | Semua hari dalam rentang terisi; semua kontrol aktif. |
| sebagian | `◐ SEBAGIAN` amber | Hari yang hilang memutus garis dan label tanggalnya diredupkan. Keterangan "N dari M hari terambil". |
| basi | `◔ BASI` merah | Data terakhir tertinggal beberapa hari; hari terbaru kosong dan garis berhenti di sana. Keterangan "terakhir 13 Nov · 13 dari 15 hari". Candle harga tetap berlanjut karena sumbernya Yahoo, bukan broker. |
| kosong | `○ KOSONG` abu | Tidak ada garis dan kontrol disembunyikan. Teks: "Belum ada data broker untuk KODE. Net kumulatif tidak digambar dan tidak ada angka pengisi; ditulis -, bukan 0." |
| dimatikan | `○ DIMATIKAN` abu | Pengambilan data broker dimatikan; teks seperti kosong. (Di kanvas Detail hanya kondisi per saham yang disimulasikan.) |
| bukan watchlist broker | `○ BUKAN WATCHLIST` abu | Saham tidak ikut koleksi broker (`broker_collect`, maks. 7, Q3 masih TERBUKA). Teks: "Saham ini bukan watchlist broker, jadi tidak ada net kumulatif per broker. Ikutkan lewat tombol B di layar Utama." |

Sebelum kolom `watchlist.broker_collect` ada, perilaku mengikuti panel Broker lain: penanda B nonaktif dan panel bukan-watchlist tampil bila saham bukan watchlist broker.

### 5.10 Interaksi tambahan (USULAN, tidak ada di kanvas)

- Hover chart: garis tegak dan tooltip berisi tanggal, net kumulatif tiap garis (▲/▼, bertanda), dan OHLC hari itu. Dua lapis `RepaintBoundary` seperti chart utama (lapisan statis, lapisan crosshair).

## 6. Penggambaran (Flutter)

- Pakai `CustomPainter`, tanpa paket chart (PUTUSAN arsitektur). Pola yang sudah ada: `PetaX`, `PetaHarga`, `TataLetakChart` dan `label_sumbu.dart` di `lib/core/chart/`; `SceneChart` bernilai (`==`) dan `shouldRepaint` hanya membandingkan scene.
- Pembagian lapis yang disarankan (nama USULAN):
  - `lib/core/broker/flow/` (murni Dart, diuji): kumulatif, pilihan bawaan, langkah bulat, peta sumbu kiri-kanan sejajar, penyebaran label ujung.
  - `lib/features/detail/broker_flow/`: `PanelBrokerFlow` (header, kontrol, chip), `ChartBrokerFlow` + painter, `PopupPilihBroker`, `brokerFlowProvider(kode, rentang)`.
- Data dari `BrokerRepository` (antarmuka sudah ada); tambah metode seri harian per broker (nama USULAN `seriFlow(kode, jumlahHari)`) yang mengembalikan `null` bila kosong. Implementasi contoh memakai data deterministik berbenih kode saham (seperti kanvas) untuk mode sample; implementasi live membaca keluaran dari 4.2.
- Garis dan titik: tebal 2,6 px untuk kelompok, 1,8 px untuk broker, sambungan membulat (`StrokeJoin.round`).
- Label angka: IBM Plex Mono 9,5 px untuk sumbu, 10,5 px tebal untuk label ujung. Tulis semua teks lewat `TextPainter` atau widget teks, jangan gambar angka sebagai bentuk.
- Aksesibilitas: setiap garis punya ringkasan teks (`Semantics`) berisi nama, net kumulatif akhir, dan arah; popup bisa dijalankan dengan keyboard (Tab, Enter, Esc); tombol ×, + dan Harga memakai label aksesibilitas ("Hapus CC dari grafik", "Tambah atau ganti broker"). Ukuran target klik minimal 24 px (kanvas desktop; boleh lebih besar).

## 7. Catatan khusus mockup kanvas

- Di kanvas, angka sumbu dibuat sebagai teks HTML di atas SVG karena runtime kanvas tidak menampilkan teks dinamis di dalam SVG. Ini hanya soal kanvas, tidak berlaku di Flutter.
- Harga contoh di kanvas mengikuti seri harga contoh halaman Detail (mis. BBCA contoh = 825), bukan harga asli.
- Klasifikasi Big/Ritel di kanvas dibuat tetap per kode agar konsisten antara panel Big vs ritel dan Broker flow; di app klasifikasi dari `broker_group`.

## 8. Uji yang diminta

1. Murni Dart: kumulatif memutus garis di hari null dan melanjutkan jumlah setelahnya; garis mulai dari 0; pilihan bawaan (3 beli, 2 jual, kelompok tidak pernah masuk top); kurang dari 3/2 broker tetap aman.
2. Sumbu: langkah bulat; K sama di kiri dan kanan; label kiri dan kanan jatuh di garis bantu yang sama; nol ada di sumbu kiri; format `150K`, `1,5M`, `−50K`.
3. Tanggal: tiap 2 hari bursa, jarak sama, hari terakhir berlabel untuk 7H dan 15H.
4. Pilihan: tambah, hapus, penuh (8), warna tidak ganda, Atur ulang, ganti rentang me-reset pilihan.
5. Popup: cari, filter Semua/Big/Ritel/Asing, urutan bagian, pesan tidak ada hasil, gulir vertikal.
6. Lima keadaan ditambah bukan-watchlist-broker; "-" bukan 0 untuk data tidak ada; ▲▼ dan +/− pada angka bertanda.
7. Tata letak: uji dimensi (tab bar 30, area tab 420, kolom 392 / fleksibel / 600) pada lebar 1440.

## 9. Pertanyaan terbuka dan hal PERLU DICEK

| # | Hal | Dibutuhkan dari |
|---|---|---|
| 1 | Net harian per broker untuk banyak broker: bentuk tabel/view, aturan broker yang tidak terlihat, penanda cakupan harian (4.2) | thread ML lewat `docs/permintaan-skema.md` |
| 2 | Definisi asing (Q5) dan pemetaan `big_player`, `bandar`, `ritel` ke Big dan Ritel | Ikhsan |
| 3 | Pembagian hitung: akumulasi, kelompok, dan peringkat di app atau di server (4.3) | Ikhsan |
| 4 | Satuan Rp (`value_idr` ada di `broker_daily`; Stockbit tidak menyediakan) | Ikhsan dan thread ML |
| 5 | Penanda `watchlist.broker_collect` (Q3) agar status "bukan watchlist broker" bisa dibedakan dari "kosong" | thread ML |
| 6 | Tabel tick IDX untuk pembulatan label harga (Q11) | verifikasi |
| 7 | Net "semua broker" secara identitas sekitar 0 (catatan thread ML 23 Nov); panel Net per hari memakai grafik itu, perlu dicek ulang | thread ML |
| 8 | Aturan hari terakhir berlabel untuk rentang genap, dan perilaku broker dengan net tepat 0 di popup | Ikhsan |
| 9 | Tooltip hover dan tombol Esc untuk popup (usulan di luar kanvas) | Ikhsan |
| 10 | Nama lengkap broker di baris popup (tersedia di `broker_master`, belum ada di kanvas) | Ikhsan |

## 10. Batasan dan peringatan untuk pengguna aplikasi

- Edukatif dan teknis, bukan saran investasi. Net akumulasi atau distribusi hanya tanda arah, bukan sinyal beli atau jual.
- Big dan Ritel hanya dari 35 broker terklasifikasi (dari 89).
- Data akhir hari, bukan intraday. Hari yang hilang tidak sama dengan net nol.
- Net kumulatif dimulai dari awal rentang; mengganti rentang mengubah titik awal dan semua angka.
- Penafsiran akumulasi atau distribusi oleh broker tertentu bergantung pada klasifikasi yang belum divalidasi.
