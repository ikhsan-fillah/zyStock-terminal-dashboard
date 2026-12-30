# Batasan desain desktop zyStock, 28 Des 2026

Awalan **DD**. (U) = USULAN Claude, belum diputuskan Ikhsan: beri komentar USULAN di kode. Tanpa (U) = mengikuti kanvas yang disetujui Ikhsan 28 Des 2026 atau aturan yang sudah berlaku di repo.

Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg (versi 1798426282-733f). Ikhsan 28 Des 09.42 WIB: rinci, "agar tidak ada kesalahan desain", dicocokkan dengan kanvas.

## A. Sumber kebenaran dan cara mencocokkan

- **DD1.** Bila sumber berbeda, urutannya: (1) CLAUDE.md, (2) berkas ini, (3) `ukuran/<nama>.md`, (4) `acuan/<nama>.png`. Gambar dipakai untuk melihat, `ukuran` untuk angka. Warna di PNG dikurangi menjadi 256, jadi jangan mengambil warna dari PNG.
- **DD2.** Semua angka px = piksel logis pada lebar 1440 dan zoom app 100%. App memakai zoom bawaan 125%, jadi uji dan perbandingan gambar harus memakai zoom 100%.
- **DD3.** `ukuran/kotak-uji.json` berisi x, y, lebar, dan tinggi tiap panel. Tiap panel yang dibuat atau diubah diberi `Key('dd-<layar>-<panel>')`, lalu diuji `tester.getRect` terhadap angka itu dengan toleransi 1 px. Sumbu y di json mencakup kepala 76 dan bar saham atau strip 56.
- **DD4.** Isi data di kanvas adalah contoh. Yang harus sama: susunan, ukuran, warna, bentuk tulisan, dan label tetap. Yang tidak ikut disalin: harga, tanggal, jumlah, nama broker, judul berita, dan tag "CONTOH", "JUDUL CONTOH", "Angka contoh", "Judul contoh". Tag contoh hanya muncul bila app memang dalam mode contoh.
- **DD5.** Yang ada di kanvas tetapi **bukan** bagian app: strip "Alat coba, bukan bagian app", tulisan `zyStock v0.1.0` (pakai `versiAplikasi`), dan "115%" (pakai zoom sebenarnya).
- **DD6.** Yang ada di app tetapi tidak digambar **tetap ada**; daftarnya di bagian L. Tidak digambar bukan berarti dihapus.
- **DD7.** Penyimpangan dari kanvas tidak boleh diam-diam. Tulis di laporan tahap: apa, berapa, kenapa.
- **DD8.** Paket ini hanya mengubah tampilan dan navigasi. Rumus, provider data, permintaan ke Supabase, dan logika Claude tidak diubah. Perkecualian: DD27, DD41, DD43.
- **DD9.** App HP (`lib/features/seluler`) tidak berubah. Semua golden `seluler_*` harus tetap sama persis. Bila ada yang berubah, komponen bersama ikut terubah: beri varian desktop, jangan perbarui golden HP.

## B. Warna, huruf, jarak

- **DD10.** Warna hanya dari `zy_colors.dart`. Di `ukuran`, nama tanpa tanda seru adalah nama di `ZyColors`. Kode bertanda "!" dipetakan begini:

| Di kanvas | Dipakai di app | Catatan |
|---|---|---|
| #A9B6C6 | token baru `tabPasif` (U) | teks tab yang tidak dipilih |
| #FFFFFF | token baru `tabAktif` (U) | teks tab yang dipilih |
| #0B1117 | token baru `kotakDalam` (U) | kotak di dalam panel swing |
| #6A5A9E | token baru `naikTinggiGaris` (U) | garis tombol "Analisa naik tinggi" |
| #0F2119, #1F4A35 | token baru `suksesLatar`, `suksesGaris` (U) | baris "TERSIMPAN" |
| #3A1618, #2A1214 | `tagNegBg` | beda sangat tipis, disatukan |
| #1C1A12 | `warnBoxBg` | disatukan |
| #1B2733 | `rowSel` | sorotan hari di grafik |
| #141C25 | `panel` | tombol dan chip di Broker flow |
| #4A586A, #4A5A6E, #4A5B70 | `beritaBatang` | garis tombol, tanda nol, batang "tetap" |
| #5A6678 | `lineControl` | kotak hari kosong, garis putus |
| #1E5A3E, #6A2A2A | `volUp`, `volDown` | |
| #3E8E69 | `volUp` | batang Distribusi R |
| #9C8FCC | `ml` | tombol "Sedang berjalan" |
| #3A3160 | `chatTanyaGaris` | garis dialog konfirmasi |
| #2C4A66 | warna rentang yang sudah dipakai `PanelSkala` | jangan tambah token |
| #FF6B7E, #D9475C, #2DB47D, dan warna kotak peta panas lain | skala peta panas yang sudah ada | jangan ubah skala |
| #FF7AB6, #A3E635, #E5E7EB | `flowPalet` yang sudah ada | jangan ubah urutan |
| semua warna di `10-orbit.md` | warna Orbit yang sudah ada | DD98 |
| #06170E, #2A0A0A | milik paket BUY SELL | jangan dikerjakan di sini |

- **DD11.** Huruf: IBM Plex Sans untuk kata, IBM Plex Mono untuk kode saham, angka, dan tanggal di tabel. Gaya baru di `ZyText` (nama U):

| Gaya | Ukuran/tebal | Warna | Dipakai untuk |
|---|---|---|---|
| `judulPanel` | sans 12,5/600 | `text` | judul panel desktop |
| `judulPanelBesar` | sans 14/600 | `text` | "Pemindai saham" saja |
| `keterangan` | sans 11,5/400 | `dim` | keterangan di samping judul, label kecil |
| `tab` | sans 12,5/400 atau 600 | `tabPasif` atau `tabAktif` | tab utama |
| `labelStatus` | sans 11,5/600 | menurut tag | tag di bar saham |

- **DD12.** Judul panel ditulis seperti kalimat ("Kondisi pasar"), **bukan** huruf kapital semua, tanpa jarak huruf tambahan. Berlaku untuk semua panel desktop, termasuk yang tidak digambar (Kalibrasi ML, dialog, tab Belajar teknikal).
- **DD13.** Panel: latar `panel`, garis 1 px `line`, sudut 3 px, jarak antarpanel 6 px, jarak tepi halaman 6 px. Garis bawah judul 1 px `line`.
- **DD14.** Tinggi judul panel: IHSG 31, Pemindai 37, Detail 33, baris 1 Detail 39, swing, berita, dan fundamental 35, panel tengah swing 47. `ZyPanel` menerima tinggi ini sebagai parameter; jangan membuat komponen panel kedua.
- **DD15.** Tombol pilihan (chip): sudut 3 px, garis 1 px `lineControl`, teks sans `dim`. Yang dipilih: latar `rowSel`, garis `accent`, teks `text`. Tinggi 22 sampai 26 px mengikuti `ukuran` halamannya.
- **DD16.** Warna tidak pernah menjadi satu-satunya tanda: ▲ ▼ ◆, +/−, dan kata status tetap ditulis. Tag status memakai simbol ● segar, ◐ sebagian, ◔ basi, ○ kosong atau dimatikan.
- **DD17.** Teks terkecil di halaman desktop 11 px, kecuali tag 10 px dan label sumbu grafik yang sudah ada. Fokus keyboard harus terlihat di semua tombol (`ZyFocusable`).

## C. Lebar layar

- **DD18.** Kolom samping lebarnya tetap, kolom tengah melar (U). Pada tabel ukuran, angka lebar kolom tengah berlaku di 1440.
- **DD19.** Diuji pada lebar 1080, 1280, 1440, dan 1920 tanpa overflow. Di 1080 kolom samping tetap pada lebarnya selama kolom tengah masih minimal 380 px; bila tidak, kolom kanan pindah ke bawah kolom tengah (U).
- **DD20.** Kepala dan bar saham (atau strip IHSG) tetap di atas saat halaman digulir (U). Bar status tetap di bawah jendela.
- **DD21.** Bilah gulir mengikuti aturan h di CLAUDE.md: hanya muncul bila isi melebihi tinggi, dengan ruang sendiri di kanan. Ruang itu mengurangi lebar kolom tengah, bukan menimpa isi.

## D. Kepala, tab, dan bar status (`01-kepala`, `03-bar-status`)

- **DD22.** Kepala = dua baris: bar perintah 40 px dan baris tab 36 px, total 76 px. Isi bar perintah dari kiri: logo `zyStock`, kolom perintah 470×27 di x 104, jarak kosong, "Penutupan" + tanggal, tombol − (26×24), persen zoom, tombol + (26×24), Keluar. Tombol jendela Windows yang sudah ada tetap di ujung kanan; Keluar bergeser ke kiri sebesar lebar tombol jendela.
- **DD23.** `KontrolZoom` pindah dari baris tab ke bar perintah. Perilakunya tetap.
- **DD24.** "Penutupan Rab 23 Des 2026" menggantikan tag DATA AKHIR HARI (U). Tanggalnya dari kesegaran harga yang dipakai `statusHargaProvider`. Tanpa data: "Penutupan -". Tooltip: "Data akhir hari, bukan harga berjalan."
- **DD25.** Urutan tab: **IHSG** | kelompok saham (**Detail saham, Analisa swing, Berita, Fundamental**) | **Belajar teknikal** | **Orbit**, lalu "Arti label" di ujung kanan. "BUY SELL" di kanvas dikerjakan paket Catatan maju, bukan di sini; sediakan tempatnya setelah IHSG. Tanpa BUY SELL, tab di kanannya bergeser 91 px ke kiri dari angka `ukuran`. Nama "Belajar teknikal" (sekarang "Teknikal") adalah (U).
- **DD26.** Kelompok saham berlatar `panel`, diawali kata "Saham" (`dim`) dan kode saham yang sedang dipakai (mono 600 `accent`). Tab aktif: garis bawah 2 px `accent`, teks 600 `tabAktif`.
- **DD27.** Tab pembuka: IHSG, bukan Orbit (U, menunggu Ikhsan). Yang diubah hanya tujuan setelah masuk dan saat app dibuka; rute `/` tetap Orbit.
- **DD28.** Bar status 28 px: tiap sumber = nama, simbol, kata status, keterangan. Enam sumber dan providernya tetap. Tulisan "KESEGARAN DATA" dihapus. Item Claude Code beserta tanda HP AKTIF dan DARI HP tetap ada, tepat di kiri versi. Versi di ujung kanan.
- **DD29.** Bila bar status tidak muat, keterangan disembunyikan dulu, lalu nama dipendekkan (`BarisSusut` yang sudah ada). Simbol dan kata status tidak pernah disembunyikan.

## E. Bar saham dan pemilih saham (`02-bar-saham`, `02b-pemilih-saham`)

- **DD30.** Bar saham 56 px tampil di Detail, Analisa swing, Berita, dan Fundamental. Satu komponen, bukan empat salinan. Tidak ada di IHSG, Belajar teknikal, dan Orbit.
- **DD31.** Isinya dari kiri: tombol kode dengan panah, harga dan perubahan, lalu enam sel: Sinyal, Big player, Ritel, Jenuh bawah, Perhatian, Analisa swing. Lebar enam sel dibagi menurut bobot di `ukuran` (161,8 : 202,3 : 202,3 : 161,8 : 194,2 : 153,8).
- **DD32.** Datanya memakai yang sudah ada: `barisPemindaiProvider` (tutup, ubah, sinyal, kategori, alasan, perhatian, jenuh) dan `swingTerbaruProvider` + `statusAnalisaSwingProvider`. Jangan menghitung ulang dengan rumus baru.
- **DD33.** Teks sel: Sinyal `↗ NAIK +5/8`, `→ NETRAL 0/8`, `↘ TURUN −4/8`; Big player dan Ritel `▲ AKUM 7D·1M·3M` atau `▼ DIST …`; Jenuh bawah `◇ Pantau`, `◆ Berbalik`, `✕ Batal`, atau "-" + "tidak dalam kondisi ini"; Perhatian = alasan pertama + "+n alasan"; Analisa swing = status + tanggal. Kosong ditulis "-".
- **DD34.** Saham tanpa tanda B: Big player dan Ritel berisi "-" dengan keterangan "bukan saham B".
  Keterangan kecil di kanan tag: Big player dan Ritel "belum konsisten" bila 7D dan 1M berbeda; Jenuh bawah "hari ini" atau "n hari lalu"; Perhatian tanpa alasan "tidak ada alasan". Aturan rentang yang ditulis mengikuti `kategoriTampil` di app.
- **DD35.** Menekan sel:
  - Di **Detail saham**, sel membawa ke tempat labelnya: Sinyal ke tab Teknikal di panel kanan; Big player dan Ritel ke sub tab Broker; Jenuh bawah ke sub tab Jenuh bawah; Analisa swing ke sub tab Analisa. Layar digulir ke sub tab itu. Perhatian membuka Arti label.
  - Di Analisa swing, Berita, dan Fundamental, semua sel membuka Arti label pada entri itu; menekan sel yang sama menutupnya.
  - Sel yang sedang dibuka isinya berlatar `rowSel`: Big player saat sub tab Broker, Jenuh bawah dan Analisa swing saat sub tabnya, dan Analisa swing di halaman Analisa swing.
  - Tooltip tiap sel ada di kanvas: "Skor aturan teknikal, bukan prediksi", "Kelompok broker besar", "Kelompok broker ritel", "Kondisi, bukan sinyal beli", dan daftar lengkap alasan untuk Perhatian.
- **DD36.** Bila tidak muat (di bawah 1440), yang dikurangi berurutan: keterangan kecil di sel, rentang 3M lalu 1M pada Big player dan Ritel. Nama sel dan tag tidak dihilangkan dan tidak boleh terpotong (U).
- **DD37.** Menekan kode membuka pemilih 338×393 tepat di bawah bar: kolom cari 312×30 "Cari kode, mis. ADRO", baris 30 px berisi kode, harga, perubahan. Urutan abjad. Baris terpilih berlatar `rowSel`.
- **DD38.** Pemilih **tidak** memuat IHSG (PUTUSAN Ikhsan 28 Des 09.40 WIB). IHSG hanya tampil di tab IHSG, dan header tab IHSG tidak punya pemilih.
- **DD39.** Keyboard: huruf menyaring, ↑ ↓ berpindah, Enter memilih, Esc menutup. Tidak ketemu: "Kode ini belum ada di zyStock." Menutup dengan klik di luar.
- **DD40.** Memilih saham mengganti `sahamTerpilihProvider` dan tetap di halaman yang sama. Chip, sub tab, dan rentang chart tidak kembali ke awal.
- **DD41.** Bila IHSG sedang terpilih lalu halaman saham dibuka: pakai saham terakhir yang dibuka, bila belum ada pakai saham pertama di daftar (U). Jadi bar saham dan kelompok tab tidak pernah menulis IHSG. Perintah `IHSG` di kolom perintah tetap membuka tab IHSG. Logika ini fungsi murni di `lib/core` dengan tes.
- **DD42.** `BarCariKode` di Detail digantikan pemilih ini. Hapus hanya setelah tidak ada yang memakainya.

## F. Arti label (`04`, `04b`, `04c`)

- **DD44.** Panel 440 px menempel di kanan, tepat di bawah kepala, setinggi isinya paling banyak sampai bar status (isi digulir), dibuka dari "Arti label" di baris tab dan dari sel bar saham (menurut DD35). Tiga tab: Label saham, Status data, Angka. Ditutup dengan ×, Esc, atau menekan "Arti label" lagi. Halaman di belakangnya tetap bisa dibaca.
- **DD45.** Teksnya disalin **persis** dari `ukuran/04*.md`, kecuali contoh nilai yang mengikuti app. Entri "BUY dan SELL" tidak ditulis di paket ini; ditambahkan oleh paket BUY SELL (lihat URUTAN).
- **DD46.** Teks Arti label berada di satu berkas. Sel bar saham, bilah sub tab, dan tab IHSG merujuk ke sana, jadi tidak ada dua penjelasan berbeda untuk satu label.
- **DD47.** Tiap entri punya "Lihat di" yang membuka halaman dan sub tabnya. "Buka penjelasan angka" di Jurnal membuka tab Angka.
- **DD48.** Kalimat keterbatasan tidak boleh hilang: Sinyal "belum di-backtest dan bukan prediksi"; Jenuh bawah "Ini kondisi, bukan sinyal beli" beserta hasil uji rugi; prob_up "bukan peluang naik".

## G. Halaman IHSG (`05-ihsg`, `05b-ihsg-saring-jenuh`)

| Panel | x | y | lebar | tinggi | tinggi judul |
|---|---|---|---|---|---|
| (tanpa judul) | 6 | 138 | 822 | 304 | - |
| Kondisi pasar | 834 | 138 | 302 | 304 | 31 |
| Teknikal IHSG | 1142 | 138 | 292 | 304 | 31 |
| Pemindai saham | 6 | 448 | 1428 | 626 | 37 |
| Peta panas saham | 6 | 1080 | 1082 | 422 | 31 |
| Pasar global dan kurs | 1094 | 1080 | 340 | 422 | 31 |
| Berita pasar | 6 | 1508 | 466 | 304 | 31 |
| Analisa swing | 478 | 1508 | 610 | 304 | 31 |
| Status data | 1094 | 1508 | 340 | 304 | 31 |

- **DD49.** Urutan dari atas: strip 56, baris 1 (chart, Kondisi pasar, Teknikal IHSG), Pemindai, baris Peta panas dan Pasar global, baris Berita pasar, Analisa swing, Status data. Pemindai naik ke baris kedua karena itulah yang paling sering dipakai.
- **DD50.** Strip: IHSG 22/600, nilai, perubahan, Tren IHSG, batang naik/tetap/turun, Sinyal naik, Sinyal turun, Jenuh bawah (pantau dan berbalik), Perhatian. Menggantikan `StripHariIni`; Stoch RSI %K pindah ke panel Teknikal IHSG.
- **DD51.** Menekan Sinyal naik, Sinyal turun, Jenuh bawah, atau Perhatian di strip memasang saringan yang sama di Pemindai dan menggulir ke sana. Angkanya harus sama dengan angka di chip.
- **DD43.** `FilterPemindai` ditambah dua nilai: sinyal naik dan sinyal turun. Fungsi saringnya di `lib/core/pemindai` dengan tes.
- **DD52.** Chart IHSG: pilihan 1B 3B 6B 1T dan MA20, MA50, Stoch RSI. Rentang dan zoom memakai `zoomIhsg`, tidak diubah. Tidak ada judul panel; baris pertamanya toolbar.
- **DD53.** Kondisi pasar 302 px: jumlah di atas MA20 dan MA50, Stoch RSI di atas 80 dan di bawah 20, tiga naik terbesar, tiga turun terbesar. Menekan saham membuka Detail.
- **DD54.** Teknikal IHSG 292 px: tujuh baris indikator dan "ML IHSG" di bawah garis. Baris ML pindah dari panel Analisa swing.
- **DD55.** Pemindai: judul 37 (14/600) dengan nama saringan dan "n dari N", saringan 43, kepala kolom 31, baris 30. Tinggi panel 626, isinya digulir sendiri. Kolom: Kode, B, Tutup, Ubah, vs MA20, vs MA50, Stoch RSI %K, Volume ×, Sinyal, Jenuh bawah, Big player, Ritel, Perhatian.
- **DD56.** Chip saringan berkelompok: Semua, B | Sinyal ↗ Naik, ↘ Turun | Kondisi ◇ Jenuh bawah, Perhatian | Big player ▲ Akum, ▼ Dist | Ritel ▲ Akum, ▼ Dist. Tiap chip memuat jumlah. Setelah paket Watchlist jalan, chip "B" bernama "Broker" dan ada "Watchlist" setelah "Semua": pertahankan hasil paket itu.
- **DD57.** Saringan Jenuh bawah mengganti isi tabel dengan `TabelJenuh` (gambar 05b), di panel yang sama, lengkap dengan dua kalimat peringatan. Isi kolomnya tidak diubah.
- **DD58.** Peta panas 1082×422: saringan Semua, B, Naik, Turun, skala warna, dan kartu saham saat disorot dengan "Buka Detail saham". Hitungan ukuran kotak dan skala warna tidak diubah.
- **DD59.** Berita pasar memuat berita 5 hari bursa terakhir (sesuai app). Analisa swing satu baris per saham. Status data enam baris.

## H. Halaman Detail saham (`06` sampai `06h`)

| Panel | x | y | lebar | tinggi | tinggi judul |
|---|---|---|---|---|---|
| Watchlist | 6 | 138 | 280 | 592 | 33 |
| (tanpa judul) | 292 | 138 | 766 | 592 | 39 |
| Teknikal | 1064 | 138 | 370 | 592 | 39 |
| Broker | 6 | 736 | 1428 | 38 | - |
| Broker · net per hari | 6 | 1206 | 1428 | 539 | 33 |
| Big player vs ritel | 6 | 780 | 500 | 420 | 33 |
| Broker flow · net kumulatif | 512 | 780 | 922 | 420 | 33 |

Tinggi baris 1 di kanvas 592 sudah memuat baris "Tanda" 33 px milik BUY SELL.

- **DD60.** Selama BUY SELL belum ada, baris 1 dibuat **559 px** dan semua di bawahnya naik 33 px. Tinggi area grafik harus sama dengan kanvas. Paket BUY SELL menambah barisnya dan mengembalikan 592.
- **DD61.** Baris 1: panel saham 280 | chart (melar) | kanan 370. Perbesar menambah tinggi baris 1 sebesar 190 px (592 menjadi 782), bukan mengubah lebar.
- **DD62.** Panel saham kiri memakai **hasil paket Watchlist W2**: judul "Saham", chip Semua, Watchlist, Broker, dan tombol ★. Kanvas masih menggambar versi sebelum itu ("Watchlist", chip Semua dan B). Yang diambil dari kanvas hanya lebar 280, tinggi judul 33, tinggi baris, dan kolom Kode, Label, 20 hari, Tutup, Ubah. Bila kolom ★ membuat harga terpotong, laporkan; jangan mengecilkan huruf.
- **DD63.** Toolbar chart 39 px, satu baris: tombol buka-tutup panel saham, 30H 60H 90H 120H, MA 20, MA 50, Bollinger, S/R, Fibo, Volume, Stoch RSI, MACD, lalu Perbesar atau Kecilkan di kanan. Bila tidak muat, tombol indikator digulir mendatar tanpa bilah; tombol di kedua ujung tetap terlihat.
- **DD64.** Nilai O H L C, volume, dan MA ditulis satu baris di atas grafik dengan huruf B T R P seperti sekarang.
- **DD65.** Panel kanan punya dua tab: Teknikal dan Broker summary. Pilihannya diingat selama app terbuka. Teknikal: tag sinyal, komponen skor dua kolom (baris 22), lalu indikator (baris 33). Broker summary: gambar 06c, isi dan logikanya tidak diubah.
- **DD66.** Panel saham ditutup: chart melebar 286 px (gambar 06h, 1052 px).
- **DD67.** Bilah sub tab 38 px: Broker, Analisa, Fundamental, Teknikal saham, Jenuh bawah. Keterangan satu kalimat di kanan. Sub tab ke-6 "BUY SELL" milik paket BUY SELL.
- **DD68.** Label "◆ Jenuh bawah" memakai simbol kondisi saham itu bila ada (sudah ada di app). Keterangannya menjadi "StochRSI dan MACD jenuh bawah di dekat support, bukan sinyal beli".
- **DD69.** Broker (06): Big player vs ritel 500 | Broker flow (melar) tinggi 420, lalu Net per hari selebar halaman, empat grafik 2×2.
- **DD70.** Analisa (06d): Analisa swing 480 | ML riwayat prediksi 420 | Berita (melar). Kalibrasi ML tetap di bawah kolom ML.
- **DD71.** Fundamental (06e): Fundamental ringkas (melar) | Profil ringkas 560.
- **DD72.** Teknikal saham (06f): ringkasan 46 px lalu 9 kartu, 3 kolom, tinggi 272. Di bawah 1280 menjadi 2 kolom (U).
- **DD73.** Jenuh bawah (06g): Kondisi sekarang 392 | Syarat 544 | Riwayat 60 hari (melar). Logika JB dan HJ tidak disentuh.

Ukuran keadaan lain ada di `kotak-uji.json`: 06b (Perbesar), 06d, 06e, 06f, 06g, 06h.

## I. Analisa swing (`07` sampai `07g`)

| Panel | x | y | lebar | tinggi | tinggi judul |
|---|---|---|---|---|---|
| Analisa | 6 | 138 | 1428 | 38 | - |
| Pilih saham | 6 | 182 | 280 | 954 | 35 |
| Analisa dengan Claude | 292 | 182 | 796 | 954 | 47 |
| Data yang dipakai | 1094 | 182 | 340 | 190 | 35 |
| Hasil analisa selesai | 1094 | 378 | 340 | 215,5 | 35 |
| Riwayat | 1094 | 599,5 | 340 | 536,5 | 35 |

- **DD74.** Bilah sub tab 38 px: Analisa, Jurnal dan evaluasi, keterangan di kanan. Lalu tiga kolom: Pilih saham 280 | panel analisa (melar) | kanan 340.
- **DD75.** Pilih saham: kolom cari dan tombol "Pilih"; kotak "n analisa perlu keputusan" dengan "Keputusan Claude (n)"; tombol "Analisa naik tinggi" dengan keterangannya; daftar saham yang pernah dianalisa (baris 40, dengan umur dan status); "Belum dianalisa (n)" sebagai kisi 3 kolom. Kotak keputusan hanya muncul bila n lebih dari 0.
- **DD76.** `KartuAnalisaNaik` pindah dari atas kolom tengah ke kolom kiri. Alur, dialog, dan batas sahamnya tidak diubah.
- **DD77.** Kepala panel tengah 47 px: "Analisa", kode, tanggal, lalu "Salin permintaan" dan "Analisa dengan Claude". Tag MENUNGGU · MANUAL tetap muncul setelah menyalin.
- **DD78.** Urutan isi bila analisa ada: baris status dan penjelasannya, tujuh sel rencana (Arah, Zona entry, Stop loss, TP 1, TP 2, R : R, dan keyakinan di bawah arah), chart 300 px dengan garis level, "Kenapa Claude memilih rencana ini" (Teknikal, ML, Broker), "Batal bila". Isian level tetap bisa diubah untuk mencoba (`KartuLevel`) dan tidak disimpan.
- **DD79.** Kolom kanan: Data yang dipakai, Hasil analisa selesai, Riwayat. Bila hari ini ada permintaan, `PanelPermintaanHariIni` tampil di antara Data yang dipakai dan Hasil (U). `PemeriksaanData` pindah ke panel "Data yang dipakai".
- **DD80.** Belum ada analisa: susunan 07c dipakai (Pemeriksaan data, Kesiapan laptop, penjelasan tombol) dan kalimat `_BelumAda` menggantikan blok "Analisa sekarang" (U).
- **DD81.** Keadaan analisa laptop mengikuti gambar: 07d konfirmasi, 07e berjalan, 07f selesai, 07g gagal. Kolom kanannya Permintaan hari ini dan "Yang terjadi saat tombol ditekan". Semua teks galat, penyebab, dan urutan tahap memakai yang sudah ada di app; baris "Penyebab gagal (pilih untuk melihat)" hanya alat coba di kanvas dan tidak dibuat.
- **DD82.** Batas tetap dari kode: `batasHarianAnalisaB` 10 per hari dan `batasWaktuAnalisaB` 3 menit. Jangan menulis angka itu sebagai teks tetap.

### Jurnal dan evaluasi

| Panel | x | y | lebar | tinggi | tinggi judul |
|---|---|---|---|---|---|
| Jurnal dan evaluasi | 6 | 138 | 1428 | 38 | - |
| (tanpa judul) | 6 | 218 | 1428 | 103 | - |
| Per arah | 6 | 327 | 711 | 204 | 35 |
| Per keyakinan Claude | 723 | 327 | 711 | 204 | 35 |
| Kurva ekuitas · R kumulatif | 6 | 537 | 472 | 232 | 35 |
| Distribusi R | 484 | 537 | 472 | 232 | 35 |
| Sedang berjalan | 962 | 537 | 472 | 232 | 35 |
| Riwayat analisa | 6 | 775 | 1428 | 302 | 35 |
| Yang perlu diingat saat membaca angka ini | 6 | 1083 | 1428 | 115 | 35 |

- **DD83.** Urutan: peringatan sampel kecil 30 px (hanya bila sampel kurang), ringkasan 103, Per arah dan Per keyakinan, tiga panel grafik, Riwayat analisa, "Yang perlu diingat saat membaca angka ini". Bila peringatan tidak ada, isi di bawahnya naik 36 px.
- **DD84.** Hitungan jurnal, tanda *, saringan, dan Ekspor CSV tidak diubah.

## J. Berita (`08-berita`)

| Panel | x | y | lebar | tinggi | tinggi judul |
|---|---|---|---|---|---|
| (tanpa judul) | 6 | 138 | 1428 | 87 | 43 |
| Daftar berita | 6 | 231 | 982 | 459 | 35 |
| Pratinjau | 994 | 231 | 440 | 459 | 35 |
| Sentimen 5 hari, IHSG dan saham broker | 6 | 696 | 520 | 290 | 35 |
| Berita per hari | 532 | 696 | 456 | 290 | 35 |
| Status pengambilan | 994 | 696 | 440 | 290 | 35 |

- **DD85.** Panel saringan kiri (`_PanelFilter`, 290 px) menjadi bar dua baris di atas: baris 1 "Berita tentang" (Semua saham, saham terpilih saja, IHSG) dan "Hari bursa terakhir" (1H, 3H, 5H); baris 2 "Sentimen" dan "Sumber". Saringan kode lain yang sudah ada tetap tersedia.
- **DD86.** Daftar berita (melar) | Pratinjau 440. Baris daftar: jam dan tanggal, judul dan sumber, saham, sentimen. Tanpa sentimen ditulis "? belum dinilai".
- **DD87.** Bawah: Sentimen 5 hari 520 | Berita per hari (melar) | Status pengambilan 440. Nol dan "-" mengikuti aturan d.
- **DD88.** Bila sumber lebih banyak dari yang muat, chip sumber turun ke baris berikutnya dan tinggi bar bertambah; tidak boleh terpotong (U).

## K. Fundamental, Belajar teknikal, Orbit

| Panel | x | y | lebar | tinggi | tinggi judul |
|---|---|---|---|---|---|
| Bank Central Asia Tbk. | 6 | 138 | 1428 | 94 | - |
| Laba dan pendapatan, 8 kuartal | 6 | 238 | 1022 | 424 | 35 |
| Valuasi dan profitabilitas | 1034 | 238 | 400 | 424 | 35 |
| Pemegang saham di atas 1% | 6 | 668 | 862 | 350 | 35 |
| Kelengkapan laporan | 874 | 668 | 560 | 350 | 35 |

- **DD89.** Baris identitas dan enam angka kunci 94 px; lalu grafik 8 kuartal (melar) | Valuasi dan profitabilitas 400; lalu Pemegang saham (melar) | Kelengkapan laporan 560.
- **DD90.** `PanelKepemilikan` (donat) dan `PanelPemegang` digabung menjadi satu panel "Pemegang saham di atas 1%". Tidak ada angka yang hilang.
- **DD91.** `StripFundamental` tetap ada bila isinya tidak kosong, di bawah baris terakhir. Kalimat "Tidak ada label bagus atau mahal, dan tidak ada skor" tetap.
- **DD92.** Belajar teknikal: isi halaman tidak diubah. Hanya judul panel (DD12), warna tab, dan nama tab.
- **DD93.** Orbit (`10-orbit`): kiri Orbit pasar 360×464, kiri bawah kartu IHSG 360×239 dengan "Buka halaman IHSG", kanan atas Cara membaca 360×273, kanan bawah Kondisi pasar 360×187, tengah bawah kontrol 640×80. Panel kaca: `orbitKaca`, garis `line`, sudut 6, jarak 14 px dari sisi dan bawah, 11 px dari bawah kepala. Kanvas Orbit tidak menggambar bar status; di app bar status tetap ada, jadi jarak bawah dihitung dari atas bar status.
- **DD94.** Kartu di kiri bawah menampilkan IHSG saat tidak ada pilihan, dan saham atau sektor saat dipilih (perilaku `KartuPilihan` tetap).
- **DD95.** Teks "Cara membaca" memakai versi pendek di `ukuran/10-orbit.md`. "Bukan prediksi" tetap ada lewat Arti label.
- **DD96.** Tanda ★ di Orbit mengikuti hasil paket Watchlist W3 (menjadi "B").
- **DD97.** Bila tinggi jendela kurang dari 900, panel kiri dan kanan mengecil dan isinya digulir; tidak boleh saling menimpa.
- **DD98.** Gerak, warna planet, dan pengujian performa Orbit tidak diubah.

## L. Fitur app yang tidak digambar dan harus tetap ada

- **DD99.** Tombol jendela dan area geser jendela; tag DATA CONTOH, mode, dan tanda putar ulang; item Claude Code dan HP AKTIF atau DARI HP; tombol Tanya dan jendela chat Claude; `PanelKalibrasiMl`; `PanelMl`; `PanelPermintaanHariIni`; dialog dan alur Analisa naik tinggi serta Keputusan Claude; `BannerAnalisaB`, `CatatanAnalisaB`, dan label Orbit di panel analisa; `PemilihKeadaanBroker` (hanya debug); semua keadaan memuat, gagal, dan penjelasannya.
- **DD100.** Tahap 0 mencatat di mana tiap butir DD99 berada. Tahap Z memeriksa satu per satu.

## M. Lima status

- **DD101.** Tiap panel tetap punya tampilan `segar`, `sebagian`, `basi`, `kosong`, `dimatikan`. Kanvas umumnya hanya menggambar keadaan segar.
- **DD102.** Kerangka (judul, kolom, tinggi panel) tetap sama di semua status; yang berubah isi dan tag. Data basi tetap tampil tetapi redup, seperti sekarang.
- **DD103.** Bar saham tanpa data: kode tetap tampil, sel lain "-". Memuat: ruangnya tetap, tidak melompat.
