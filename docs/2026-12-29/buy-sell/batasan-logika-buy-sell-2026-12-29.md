# Batasan logika: BUY SELL di Detail saham, penutupan dan harga siang

29 Des 2026. Menggantikan berkas 27 Des 2026. Nomor BT, BS, ST, dan IN lama tetap dipakai. HS mengikuti nomor rancangan harga siang. SG (data harga siang) dan LB (tampilan) baru di sini.

Tanda **(U)** = USULAN. Semua ambang belum terbukti menguntungkan. Bila kalimat meragukan, rumus acuannya `skrip/acuan.py`. Hasil yang diharapkan ada di `contoh/penutupan/*.json` dan `contoh/siang/*.json`.

Dua lapisan yang tidak boleh tercampur:
- **Penutupan**: bar resmi `price_history`. Dari sinilah semua persen, label, dan tanda biasa.
- **Siang**: bar penutupan ditambah satu bar hari ini dari `harga_siang`. Hanya untuk yang disebut di LB.

## Umum

**BT1. Bar yang dipakai.** 1.300 bar terbaru dengan OHLC lengkap, terlama dulu. Cari lonjakan tutup lebih dari 36% (atau tutup sebelumnya ≤ 0) yang terakhir, lalu pakai bar mulai hari lonjakan itu. Semua indikator dihitung dari sisa bar itu. Candle di chart tetap tampil semua. Harga dari `price_history` apa adanya: deret itu sudah disesuaikan stock split (dicek 27 Des 2026 pada CUAN dan BMRI). Jangan mengembalikannya ke harga sebelum split. Bar bertanggal sesudah `ref_date` (`v_price_freshness`) belum selesai dan dibuang dari kedua lapisan (SG4).

**BT2. Jenuh bawah tidak diubah**, termasuk penanda ◇ ◆ ✕, tab, dan ambangnya. Label "Jenuh" (J) dan "K berbalik" (K) di sini berbeda dari kondisi Pantau dan Berbalik; tooltipnya menyebut syaratnya.

**BT3. Indikator dasar** dari `lib/core/indikator/indikator.dart`: `stochRsi`, `macd`, `atrWilder`, `sma`. Jangan menulis ulang. %K dan %D dibulatkan ke 6 desimal sebelum dibandingkan, supaya nilai yang seharusnya sama tidak dianggap memotong.

**BT4. IHSG** tidak punya tanda. Pilihan Tanda dan tab BUY SELL menulis "-" untuk IHSG.

**BT5. Lima status.** `kosong`: bar kurang (BS1, ST1). `sebagian`: Saham terkuat tanpa peringkat server. `basi`: mengikuti kesegaran harga yang sudah ada. `segar` dan `dimatikan` seperti panel lain.

## Titik balik

**BS1. Paling sedikit 60 bar (U).** Kurang dari itu: tidak ada tanda, tab menulis "Riwayat belum cukup".

**BS2. Menentukan tanda.** Untuk tiap bar i, dari bar ke-11 sampai satu bar sebelum terakhir:
1. Jendela = 10 bar sebelum i sampai 10 bar sesudahnya, atau sampai bar terakhir bila belum ada 10.
2. Dasar bila low[i] = low terendah jendela. Puncak bila high[i] = high tertinggi jendela.
3. Bila keduanya (harga datar), lewati.
4. Dasar menjadi BUY bila sedang mencari BUY, atau low[i] lebih rendah dari BUY terakhir. Setelah itu mencari SELL.
5. Selain itu, puncak menjadi SELL bila sudah pernah ada BUY, dan sedang mencari SELL atau high[i] lebih tinggi dari SELL terakhir. Setelah itu mencari BUY.

Awalnya mencari BUY.

**BS3. Pasti atau calon.** Umur = bar terakhir − i. Umur ≥ 10 = pasti. Umur 1 sampai 9 = calon. Calon yang ditembus hilang dengan sendirinya karena seluruh tanda dihitung ulang dari bar yang ada.

**BS4. Persen gabungan.** Dari `contoh/penutupan/tabel_peluang.json`, disalin menjadi konstanta di `lib/core`. Baris = umur. Kolom = |tutup − harga titik| ÷ ATR14: ≤ 0,5; ≤ 1; ≤ 1,5; ≤ 2; ≤ 3; > 3. ATR null atau 0: persen "-". Harga titik = low untuk BUY, high untuk SELL.

**BS4a. Persen saham itu** (PUTUSAN 27 Des 22.09: tanda memakai angka per saham, klik menampilkan gabungan). Inilah angka yang ditulis di tanda. Rumus acuan: `amati`, `rekam`, `persen_saham`, `rentang_saham`.
1. Contoh = semua titik saham itu di sisi yang sama yang nasibnya sudah pasti: low[p] terendah dari 10 bar sebelumnya (SELL: high tertinggi). Bertahan = tetap terendah atau tertinggi sampai p+10. Titik di harga datar dilewati. Titik yang nilai transaksi rata-rata 20 barnya < Rp5 miliar tidak dipakai (U), karena harga saham sepi sering diam dan membuat contohnya menyesatkan.
2. Pada malam bar e hanya dipakai titik e−1.189 sampai e−10. Titik yang belum pasti malam itu tidak boleh ikut, supaya tidak mengintip dan potensi awal tidak berubah.
3. Untuk tiap umur 1 sampai 9 selama belum ditembus: g = persen gabungan ÷ 100, dibatasi 0,005 sampai 0,995. E = jumlah (bertahan − g). W = jumlah g × (1 − g).
4. Persen = 1 ÷ (1 + e^−(ln(g ÷ (1 − g)) + E ÷ (W + 30))), dibulatkan, dibatasi 1 sampai 99. Angka 30 (U) menahan pengaruh contoh yang masih sedikit.
5. Kurang dari 20 titik (U): pakai persen gabungan, dan kartu menulis "Riwayat saham ini belum cukup, memakai gabungan".
6. Rentang digeser dengan cara yang sama, dibulatkan ke 5; 0 dan 100 tetap; tidak pernah lebih sempit dari persennya.

**BS4b. Kelompok harga titik** (pembagian di bawah Rp50 usul Ikhsan 27 Des 22.12; perlakuannya (U)). Rp1–24 dan Rp25–49: tanda tampil tanpa persen dan tanpa rentang, "BUY" saja, kartu menulis "Harga di bawah Rp50, peluang belum bisa dihitung". Rp50–99: persen tampil, kartu diberi "Harga murah, satu langkah harga 1 sampai 2%". Rp100 ke atas: satu kelompok. Harga minimum saham turun dari Rp50 ke Rp1 pada 28 Sep 2026, jadi titik ≤ Rp60 sebelum tanggal itu tidak dipakai sebagai contoh di BS4a. Kelompok Rp25–49 dibuka lagi setelah ada 30 titik selesai (U).

**BS5. Gambar.** Pasti: kotak penuh "BUY" di bawah low atau "SELL" di atas high, dengan segitiga ▲ atau ▼. Calon: kotak bergaris tepi "BUY 26%" atau "SELL 75%", memakai persen saham itu (BS4a). Bidang tipis dari BUY terendah sampai SELL tertinggi berikutnya. Tanda sementara dan gugur: LB4. Tanda tidak saling menimpa dan tidak menimpa candle bila masih ada tempat. Hijau `up` dan merah `down` yang sudah ada.

**BS6. Tekan dan tahan calon.** Saat ditekan (mouse, sentuh, atau Spasi ditahan saat berfokus) muncul "BUY 10%–40%" di atas tandanya; dilepas atau kursor keluar, hilang. Area tekan paling kecil 44 px tinggi. Crosshair disembunyikan selama ditahan. Rentangnya tidak keluar dari area chart. Tanda pasti tidak punya rentang.

**BS6a. Potensi awal** (PUTUSAN 27 Des 21.33). Potensi pada malam pertama tanda terlihat (umur 1) tidak boleh hilang. Hitung BS4 dan BS4a untuk tiap umur 1 sampai 9 memakai tutup, ATR14, dan contoh sampai malam bar i+umur, bukan bar terakhir. Umur 1 = potensi awal. Klik tanda (tekan singkat, atau Enter) membuka kartu: potensi awal, rentang, dan tanggalnya; potensi sekarang dan rentangnya; **persen gabungan** pada malam yang sama; "Dari N titik BUY saham ini, M bertahan"; dan nilai per hari. Tanda pasti juga punya kartu, dengan potensi awal dan tanggal pastinya. Tekan tahan lebih dari 300 ms (U) tetap BS6 dan tidak membuka kartu. Dihitung app dari bar, tanpa tabel server.

**BS7. Keterangan calon** (dipakai di tab): tiga centang untuk BUY dan dua untuk SELL, dihitung dari bar calon sampai bar terakhir.
- BUY, StochRSI berbalik: %K memotong %D ke atas, %K terendah 4 bar < 20.
- BUY, candle penuh: hijau, dan badan ≥ 75% rentang atau (high − tutup) ≤ 10% rentang.
- BUY, MACD jenuh lalu pudar: BS8 bernilai 2.
- SELL, StochRSI berbalik: %K memotong %D ke bawah, %K tertinggi 5 bar ≥ 80.
- SELL, MACD memudar: histogram terakhir > 0 dan lebih kecil dari kemarin.

**BS8. Baris MACD.** hp = histogram ÷ tutup; m = hp terendah 10 bar. Jenuh (1): histogram < 0 dan m ≤ persentil 10 dari hp 250 bar sebelumnya (paling sedikit 200 nilai, interpolasi linear). Jenuh dan memudar (2): jenuh dan histogram lebih tinggi dari kemarin. Sideways (3): %K < 20 dan m di atas median hp negatif 250 bar sebelumnya (paling sedikit 60 nilai). Urutan menang: 2, 1, 3.

**BS9. Dimainkan (U).** Pada salah satu dari 20 bar terakhir: tutup ≥ 100, rata-rata nilai transaksi 20 bar ≥ Rp20 miliar, ATR14 ≥ 4% tutup, dan rata-rata volume 5 bar ≥ 1,5 kali rata-rata 60 bar sebelum 5 bar itu.

## Saham terkuat

**ST1. Mulai bar ke-261** (indeks 260). Bar sebelumnya tidak punya label atau tanda. Bila ada bar bervolume 0 dalam 25 bar terakhir, semua label, BUY, dan SELL hari itu kosong.

**ST2. Peringkat** dari `kekuatan_harian` (SQL 029): imbal 60 bar dibanding saham aktif lain yang tutupnya ≥ 100, nilai transaksi rata-rata 20 bar ≥ Rp5 miliar, dan tanpa lonjakan di atas 36% dalam 60 bar. Terkuat = peringkat ≥ 0,80. Tidak ada baris = tidak terkuat, ditulis "-". Dicocokkan per tanggal; peringkat tanggal lain tidak boleh dipakai.

**ST3. Delapan label.** `s20` = low terendah 20 bar sebelum hari itu.

| Kode | Nama | Syarat |
|---|---|---|
| S | Dekat support | s20 ≤ tutup ≤ 1,03 × s20 |
| J | Jenuh | %K < 20 |
| K | K berbalik | %K memotong %D ke atas, %K terendah 3 bar < 20 |
| JP | Jebol palsu | Support = low terendah bar b−25 sampai b−6. Hari b menutup di bawahnya dan kemarinnya tidak. Label di bar pertama b+1 sampai b+5 yang hijau dan menutup ≥ support itu |
| D | Divergensi | histogram < 0; m = bar dengan low terendah di t−30 sampai t−5; low[t] < low[m] dan histogram[t] > histogram[m] |
| P | Puncak | tertinggi 4 bar = tertinggi 20 bar; high salah satu dari 4 bar ≥ 1,15 × MA20 hari itu; tutup < low kemarin |
| KT | K turun | %K memotong %D ke bawah, %K tertinggi 3 bar > 80 |
| JS | Jebol support | tutup < s20, dan kemarin tutup ≥ s20 miliknya |

Distribusi tidak ada. "Memotong ke atas" = hari ini %K > %D dan kemarin %K ≤ %D; ke bawah kebalikannya.

**ST4. Label muncul** = aktif hari ini dan tidak aktif di 5 bar sebelumnya. Hanya "muncul" yang digambar di chart; hari aktif lain tampil di baris tab.

**ST5. SELL.** %K memotong %D ke bawah pada salah satu dari 3 bar terakhir, dengan %K tertinggi 5 bar pada hari potong ≥ 80; %K masih < %D; high salah satu dari 4 bar ≥ 1,10 × MA20 hari itu; dan candle merah, atau badannya < 50% rentang dengan ekor atas ≥ ekor bawah. Digambar saat muncul (aturan ST4) dan nilai transaksi rata-rata 20 bar ≥ Rp20 miliar, ditambah SELL pertama setelah tiap BUY.

**ST6. Pemicu BUY.** `h20` = high tertinggi 20 bar sebelumnya.
- Volume bangun: rata-rata volume 5 bar ≥ 2 kali rata-rata 60 bar (termasuk 5 bar itu), ≥ 60% volume 20 bar terjadi di hari naik, tutup > h20.
- Menembus: tutup > h20, volume ≥ 1,5 kali rata-rata 20 bar sebelumnya, tutup > MA50.
- Lanjut: %K memotong %D ke atas, tidak ada tren patah dalam 10 bar terakhir, tutup > MA20 dan MA50, tertinggi 20 bar ≥ 1,10 × MA50.

**ST7. Syarat BUY.** Tutup > MA50 > MA200, MA50 lebih tinggi dari 20 bar lalu, dan terkuat (ST2). Volume bangun dan Menembus dipakai saat muncul (aturan ST4 atas gabungan pemicu dan syarat). Lanjut dipakai di hari terjadinya. Ditambah tutup ≥ 100 dan nilai transaksi rata-rata 20 bar ≥ Rp20 miliar.

**ST8. Satu BUY sampai Tren patah.** Tren patah = tutup < low terendah 10 bar sebelumnya. Selama satu BUY berjalan, tidak ada BUY baru. BUY tidak muncul di hari tren patah. SELL tidak mengakhiri BUY; ia hanya tanda. Bidang tipis digambar dari BUY sampai Tren patah.

**ST9. Tampilan label.** Delapan tombol di atas chart, hanya saat Saham terkuat dipilih. Tiap label dinyalakan sendiri-sendiri, tersimpan di SharedPreferences, awalnya semua mati. Label bawah (S, J, K, JP, D) di bawah candle, label atas (P, KT, JS) di atas candle, memakai kata, bukan warna saja. Bila candle terlihat lebih dari 130, tulis kodenya.

**ST10. Peringkat belum ada** (tabel belum dibuat, gagal dibaca, atau kosong): label, SELL, dan Titik balik tetap jalan. BUY dan Tren patah tidak digambar, dan tab menulis "BUY menunggu peringkat dari server".

## Tampilan dan penjelasan

**IN1. Pilihan Tanda (U)** di baris kedua toolbar chart Detail (LB3): "Mati", "Titik balik", "Saham terkuat". Satu saja yang tampil. Tersimpan. Chart IHSG dan HP tidak berubah.

**IN2. Tab "BUY SELL" (U)** di `TabDetail`, sesudah "Jenuh bawah". Isinya mengikuti pilihan Tanda. Saat Mati, tampilkan Titik balik dengan catatan bahwa tandanya sedang mati.

**IN3. Isi tab** (acuan 05 dan 05g). Tiga panel di atas, satu panel penjelasan di bawah.
- **Keadaan sekarang.** Titik balik: calon terakhir dari penutupan dengan persen saham itu, gabungan, rentang, potensi awal (BS6a), umur, jarak, dan BS7. Bila ada tanda sementara, panel ini menampilkan yang sementara (LB7). Tanpa calon: tanda terakhir dan "Belum ada calon baru". Saham terkuat: BUY yang berjalan, kekuatan, tren naik, dan label hari ini.
- **Keadaan per hari**, "sampai penutupan 28 Des". Titik balik: baris BS8 dan BS9. Saham terkuat: Tren naik, Saham terkuat, dan delapan label. Lebar waktunya sama dengan chart.
- **Tanda sebelumnya.** Titik balik: Sinyal, Tanggal, Harga, Potensi awal, Pasti (tanggal dan perubahan harga dari titik saat pasti). Saham terkuat: Potensi "-" dan Sebab. Klik baris membuka kartunya.

**IN4. Penjelasan**: "Cara membacanya", "Dari mana peluangnya", "Hasil uji", "Arti tiap label" untuk Titik balik; Saham terkuat tanpa "Dari mana peluangnya". Kalimat dan angkanya disalin dari `ukuran/05`, `05g`, `05i` sampai `05m`. Jangan menambah angka yang tidak ada di sana.

**IN5. Kalimat yang selalu terlihat di tab:**
- Titik balik: "Persen adalah peluang titik ini tetap menjadi dasar atau puncak, bukan peluang untung. Tanda penuh baru pasti 10 hari bursa kemudian."
- Saham terkuat: "Indikator pendukung, bukan saran beli atau jual. Keuntungannya belum terbukti."

**IN6. Keterangan saat tanda disentuh.** Tanda pasti: harga titik, tanggal baru pasti, dan sudah naik atau turun berapa persen saat itu, supaya jelas tanda itu tidak tersedia pada harinya.

## Data harga siang

**SG1. Sumber, hanya dibaca**: `harga_siang`, `harga_siang_potret`, `harga_siang_putaran`. Nama kolom dari `sql/031_harga_siang.sql` dan `sql/032_harga_siang_5_menit.sql`. App tidak memanggil Yahoo (aturan c).

**SG2. Jadwal server (HS1).** Watchlist tiap 5 menit, semua saham aktif tiap 10 menit, 09.10–12.15 dan 13.40–16.35 WIB hari kerja. Harga Yahoo sendiri terlambat sekitar 10 menit dan tidak bisa dipersingkat (HS2).

**SG3. Pembacaan ulang (U).** Realtime butuh pendaftaran publikasi di database, jadi dipakai pemeriksaan berkala: tiap 60 detik antara 09.05 dan 16.45 WIB hari kerja, baca baris terbaru `harga_siang_putaran` yang `diolah`-nya terisi. Hanya bila `id`-nya baru, baca ulang `harga_siang` (sekali untuk semua saham). Potret dibaca hanya bila dibutuhkan (LB6), dan sesudah pembacaan pertama hanya yang `waktu_harga`-nya lebih baru. Ikuti pola pemeriksaan berita di `pembaru_live.dart`. Jendela yang disembunyikan tidak memeriksa.

**SG4. Bar hari ini** dipakai bila semua ini benar; selain itu saham memakai penutupan:
1. `harga_siang.tanggal` = tanggal hari ini di WIB;
2. `ref_date` < hari ini. Begitu `ref_date` = hari ini (sekitar 20.00 WIB), seluruh app kembali ke penutupan (HS9);
3. status bukan `kosong` atau `dimatikan`.

`price_history` bisa sudah memuat bar hari ini yang belum selesai, misalnya saham yang baru ditambahkan pada jam bursa (kejadian BLTA 29 Des 2026). Bar bertanggal > `ref_date` selalu dibuang, lalu diganti bar dari `harga_siang` bila ada. Jangan pernah ada dua bar untuk tanggal yang sama.

**SG4a. `^JKSE` di `harga_siang`** (SQL 035, sejak 29 Des 2026 16.15 WIB) adalah IHSG, bukan saham. Tidak ikut dihitung di jumlah saham, naik, turun, atau Saham bergerak. Ia ikut terhitung di `diminta`, `berhasil`, `hari_ini`, dan bisa muncul di `belum`, jadi kurangi satu bila menulis "N saham". IHSG belum ditampilkan siang di paket ini.

**SG5. Bentuk bar hari ini**: buka, tinggi, rendah, harga sebagai tutup sementara, dan volume lembar. Ubah = `persen` dari server. `tutup_kemarin` null: Ubah "-".

**SG6. Lima status (HS8, U)** untuk seluruh app, dari `harga_siang_putaran` hari ini. Satu tempat, satu hasil, dipakai semua halaman.
- `dimatikan`: tabelnya belum ada.
- `kosong`: belum ada putaran hari ini dengan `hari_ini` > 0. Termasuk akhir pekan, libur, dan sebelum putaran pertama.
- `basi`: lebih dari 30 menit jadwal sejak `diolah` pada putaran berhasil terakhir. Menit 12.16–13.40 tidak dihitung. Sesudah 16.36 tidak bertambah.
- `sebagian`: `gagal` ÷ `diminta` > 10% pada putaran terakhir.
- `segar`: selain itu.
- Galat jaringan saat membaca bukan `dimatikan`: pertahankan data terakhir dan biarkan umurnya bertambah.

**SG7. Umur harga** = sekarang − `waktu_harga`. Di kepala dipakai `waktu_harga` terbaru dari semua saham. "telat 12 menit"; mulai 60 menit "telat 2 jam 38 menit". Sesudah 16.36 WIB kepala menulis "sesi selesai" (U), bukan "telat", supaya tidak tampak rusak sampai 20.00.

**SG8. Tiap saham (HS6, HS8a).**
- Belum bertransaksi hari ini: harga dan Ubah "-". Bar saham: "Belum ada transaksi. Tutup 165".
- `waktu_harga` lebih tua dari 30 menit padahal saham itu tidak ada di `belum` pada putaran terakhir yang memuatnya: "Transaksi terakhir 11.55 WIB". Ini saham sepi, bukan data terlambat.
- Status `sebagian`, dan saham itu tidak diperbarui oleh putaran terakhir yang memuatnya (`diambil` lebih lama dari `dikirim` putaran itu): "◐ 11.58 WIB, belum terambil lagi". Putaran `watchlist` hanya memuat saham `pilihan`.

**SG9. Janggal (HS7; teksnya U).** `janggal` = true: harga tetap tampil dengan "harga janggal, menunggu penutupan"; tidak ada bar hari ini di chart, tanda, atau indikator.

**SG10. Yang tetap dari penutupan (HS13g).** Sinyal dan semua label bar saham, Jenuh bawah, Teknikal saham, peringkat kekuatan, ML, analisa swing, analisa B, broker, chat, Orbit, dan app HP. Provider lama (`dataChartProvider`, `barUtamaProvider`, `hargaAcuanProvider`, `barisPemindaiProvider`, `teknikalProvider`) **tidak diubah isinya**; pembuangan bar yang belum selesai (SG4) hanya terjadi di hitungan BUY SELL dan lapisan siang. Lapisan siang memakai provider baru, misalnya satu `DataChart` lain yang dibentuk dari bar penutupan ditambah bar hari ini.

## Tanda sementara

**HS10. Tanda baru hari ini.** Tambahkan satu bar bayangan setelah bar penutupan terakhir dengan tinggi = rendah = tutup = tutup terakhir, lalu jalankan BS2. Bila bar penutupan terakhir terpilih, itulah titiknya: BUY pada low-nya atau SELL pada high-nya. Bandingkan dengan `harga_siang`:
- BUY sementara bila `rendah` ≥ titik. SELL sementara bila `tinggi` ≤ titik.
- Ditembus: gugur (HS11).

Cara ini tidak persis sama dengan menghitung ulang seluruh tanda: dari 5.323 kejadian setahun, 5.299 sama, 19 lebih, 5 kurang. Bedanya muncul bila calon lama ikut gugur pada hari yang sama (contoh ADRO 29 Des). Dipakai karena daftar semua saham memakai cara yang sama, sehingga Detail dan tab BUY SELL tidak berbeda. Kepastiannya tetap dari penutupan.

**HS11. Gugur.** BUY gugur bila `rendah` < titik; SELL bila `tinggi` > titik. Berlaku untuk tanda baru dan untuk calon tadi malam. Karena `rendah` dan `tinggi` dihitung sejak pembukaan, yang gugur tidak kembali hari itu walaupun harganya balik. Jam gugur = `waktu_harga` potret pertama hari itu yang menembus; tanpa potret, jamnya "-". Tanda **baru** yang sudah ditembus pada potret pertama hari itu tidak pernah ditampilkan (U).

**HS12. Tanpa persen baru.** Tanda sementara: potensi "-", "keluar sekitar 20.00 WIB". Calon tadi malam: persennya tetap, ditulis "Potensi tadi malam".

**HS13a, HS13b (U). Saham terkuat.** BUY tidak punya versi sementara. SELL dihitung ulang (ST5) dengan bar hari ini dan tampil sementara bila lahir hari ini; bila syaratnya hilang pada harga berikutnya, tandanya hilang tanpa riwayat gugur.

**HS13d, HS13e. Indikator** (PUTUSAN 29 Des 14.25). RSI, Stoch RSI, MACD, MA, Bollinger, dan ATR di chart dan panel Indikator dihitung dengan bar hari ini. Volume apa adanya, ditulis "hari belum penuh", dan tidak dipakai menyimpulkan volume sepi.

**HS13h. Jarak dalam gerak wajar** = (harga − titik) ÷ ATR14 penutupan terakhir, dibalik tandanya untuk SELL. ATR penutupan dipakai supaya sama dengan `titik_siang` di server.

**HS13i. Indikasi pendukung** pada kartu sementara = BS7 dari bar titik sampai bar hari ini. "Dari N titik BUY KODE, M bertahan" = contoh BS4a pada malam terakhir. N < 20: "Riwayatnya belum cukup, nanti memakai gabungan semua saham."

## Tampilan

Gambar di `acuan/`, letak dan warna di `ukuran/`. Kanvas: https://claude.ai/artifact/5eusEmVVVYphToKiGd5cvg. Bila gambar dan batasan berbeda, batasan yang dipakai. Batang "Alat coba" di kanvas bukan bagian app.

**LB1. Kepala** (acuan 01) di semua halaman: kotak harga siang di kiri "Label dari penutupan Sen 28 Des 2026". Teks per status: "Harga 13.38 WIB telat 12 menit"; "19 saham belum terambil"; "telat 2 jam 38 menit" merah; "Harga hari ini belum ada"; "Harga siang dimatikan". Tooltip: "Harga dari Yahoo, sumbernya selalu telat sekitar 10 menit. Watchlist diperbarui tiap 5 menit, saham lain tiap 10 menit." Sesudah `ref_date` = hari ini, kotak hilang dan tulisannya kembali "Penutupan …". Bar status: sumber "Harga siang" paling kiri (acuan 03).

**LB2. Bar saham** (acuan 02, 02b): baris kedua di bawah harga berisi jam dan keadaan (SG7, SG8). `basi`: harga diredupkan. `kosong` dan `dimatikan`: harga penutupan dengan "Penutupan 28 Des". Pemilih saham memakai harga yang sama. Enam sel label tidak berubah.

**LB3. Chart Detail.** Toolbar pertama (39 px) tetap. Baris kedua "Tanda" 33 px: pilihan IN1, dan di kanan "Klik tanda untuk potensi awal, tekan tahan untuk rentang". Saat Saham terkuat dipilih ada baris ketiga "Label" berisi delapan tombol ST9. Tinggi baris 1 Detail: kembalikan 559 menjadi 592 (hapus pengurang `tinggiBarisTanda`); baris ketiga menambah tinggi lagi sesuai `ukuran/05g`. Tinggi grafik harga tidak berkurang. Chart IHSG dan HP tidak ikut.

**LB4. Bar hari ini dan tanda.**
- Candle, volume, dan histogram MACD hari ini tanpa isi, garis tepi putus-putus; kolomnya diberi latar tipis dan tulisan "29 Des, belum tutup". Judul volume: "VOLUME (lot), hari ini belum penuh".
- **Sementara** (PUTUSAN 29 Des 15.07): kotak transparan bergaris putus-putus berisi "BUY" atau "SELL" saja, tanpa kata "sementara" dan tanpa persen. Saat kartunya terbuka garisnya penuh dan bercahaya. SELL Saham terkuat sementara di candle hari ini.
- **Gugur**: abu-abu "✕ BUY" atau "✕ SELL", tanpa persen di chart.
- (PUTUSAN 30 Des 09.37, LS-a) Tanda baru hari ini, baik masih berlaku maupun sudah gugur, digambar di candle hari ini: BUY di bawah rendah hari ini, SELL di atas tinggi hari ini. Titik, harga, dan isi kartunya tetap dari candle titiknya. (LS-d) Calon tadi malam dan tanda pasti tetap di candle titiknya, termasuk calon lama yang gugur hari ini.
- (LS-f) Label pembaca layar menyebut lengkap: "BUY sementara, muncul hari ini. Titik 1.370, 28 Des. Belum punya persen. Buka kartu."

**LB5. Kartu potensi** (acuan 06) untuk tanda pasti dan calon: BS6a. Satu komponen, dipakai lagi oleh tab BUY SELL di paket `catatan-maju`. Buat dengan masukan berupa data biasa, bukan membaca provider chart langsung.

**LB6. Kartu sementara** (acuan 07, 05h, 05n). Bingkai sama dengan LB5. Isi dari atas:
1. Kode dan tag "▲ BUY sementara" (putus-putus) atau "✕ BUY gugur 10.05" (abu-abu).
2. Kiri: "Potensi awal" "-" "keluar sekitar 20.00 WIB"; gugur "tidak jadi dihitung"; untuk calon lama "Potensi tadi malam" dengan rentangnya. Kanan: "Harga 13.38 WIB", harga, dan persen dari titik.
3. Riwayat titik (HS13i) dan "Itu riwayat 10 hari bursa, bukan peluang hari ini."
4. Jalur harga 09.00–16.15 dari `harga_siang_potret` saham itu, terputus saat istirahat, dengan garis titik "gugur bila turun ke sini" atau "gugur bila naik ke sini". Kurang dari 2 potret: tanpa garis, titik saja.
5. Jarak dari titik (HS13h), batang 0 sampai 2 dengan garis 0,25, 0,5, 1, 1,5; dan gerak wajar dalam rupiah.
6. Indikasi pendukung, "n dari 3" (BUY) atau "n dari 2" (SELL). "-" bila belum bisa dihitung.
7. Titik terendah atau tertinggi dan tanggalnya. Baris "Notifikasi HP" di gambar **tidak dibuat** sampai notifikasi HP ada.
8. "Gugur bila harga turun di bawah 1.370 sebelum bursa tutup." "Potensi per hari menyusul malam ini. Bukan saran beli." Gugur: "Harga turun di bawah X pukul T. Tanda ini tidak kembali hari ini, walaupun harganya naik lagi." "Kepastiannya tetap dari harga penutupan malam ini."
9. Tombol "Buka Detail saham" hanya bila kartu dipakai di luar Detail.

Kartu Saham terkuat sementara: tanpa bagian 3, 5, dan garis titik; "Saham terkuat tidak punya persen."

**LB7. Keadaan sekarang saat siang** (acuan 05, 05b, 05c, 05d). Tag, jam harga, "Buka kartu", jarak, potensi, tiga baris angka, dan satu kalimat gugur. Urutan yang ditampilkan bila ada beberapa: sementara baru, calon tadi malam yang masih ada, lalu yang gugur.

**LB8. Panel Teknikal di Detail.** Bagian Sinyal: "dari penutupan 28 Des", isinya tidak berubah. Bagian Indikator: "sementara 13.38" dan angka HS13d; "Tutup vs MA20" menjadi "Harga vs MA20"; volume "Volume, hari belum penuh". Support dan resist tetap dari penutupan. Tanpa bar hari ini: "dari penutupan 28 Des". Baris harga di atas chart: saham tanpa transaksi menulis "28 Des. Hari ini belum ada transaksi."

**LB9. Panel saham di Detail.** Kolom "Harga" (siang) atau "Tutup"; harga dan Ubah siang; "-" bila belum bertransaksi; label dan grafik 20 hari tetap dari penutupan.

**LB10. Bilah sub tab**: "BUY SELL" keenam di bilah 38 px. Link "Semua calon hari ini" di tab itu baru dipasang oleh paket `catatan-maju`; jangan membuat tombol yang tidak ke mana-mana.

**LB11. Arti label** (acuan 04, 04b): entri "BUY dan SELL", "Sementara" (tag sementara dan gugur), dan di Status data "Harga siang". Teks dari `ukuran/04` dan `04b`. "Lihat di" untuk dua entri pertama sementara membuka "Detail saham, tab BUY SELL"; paket `catatan-maju` mengubahnya.

**LB12. Putusan 29 Des 15.19 WIB.** Tab pembuka = IHSG: kodenya sudah begitu (`rutAwalUji` di `router.dart`), jadi hanya komentar USULAN DD27 menjadi PUTUSAN. Nama "Belajar teknikal" dipakai: komentar USULAN di `tab_halaman.dart` menjadi PUTUSAN. IHSG tidak ada di pemilih saham.
