# Batasan logika

Beri komentar `// JB<n>` atau `// TB<n>` di kode yang mengerjakan batasan itu. Tanda **(U)** = USULAN, tulis "USULAN" di komentar.

## Tab Broker

**TB1. Susunan.** Baris atas: Big player vs ritel 500 px (U) dan Broker flow mengisi sisa, paling sempit `UkuranTabDetail.lebarFlow`. Baris bawah: Net per hari selebar area. Jarak 6 px. Pada lebar 1280 tidak boleh ada overflow; bila 500 px tidak muat, yang mengecil Big player vs ritel. Lebar terkecil shell 1.080 px, jadi paling kecil sekitar 454 px; pada 1280 ke atas tetap 500. (Putusan Ikhsan 24 Des 2026, menggantikan "paling kecil 392 px".)

**TB2. Empat grafik 2x2, tanpa gulir di dalam panel.** Kiri atas net semua (lot), kanan atas net asing (lot), kiri bawah net Big (%), kanan bawah net ritel (%). Tinggi area gambar sekitar 160 px ditambah label tanggal.

**TB3. Skala sama per baris.** Maksimum mutlak dihitung dari kedua grafik di baris itu. Satu grafik kosong: pakai skala grafik yang ada. Tampilkan angka sumbu atas, nol, dan bawah.

**TB4. Sorot serentak.** Satu nilai "hari yang disorot" milik panel, dipakai keempat grafik. Bawaan = hari terakhir. Kursor keluar panel: kembali ke hari terakhir. Rentang atau saham berganti: ikut kembali. Tanggalnya tampil di kanan baris kontrol, nilainya di kanan judul tiap grafik. Bisa juga dipindah dengan panah kiri dan kanan saat panel berfokus (U).

**TB5. Arti tanda tidak berubah.** `!` perlu cek tetapi dihitung, `○` hari bolong, `✕` janggal dan tidak dihitung. Pakai `SelNet`, `susunSelNet`, `selTampil`, `selJanggal`, dan `lebarBarNet` yang ada; jangan membuat aturan kedua. Nilai hari bolong atau janggal ditulis "-", bukan 0. Nol sungguhan ditulis 0.

**TB6. Net asing kosong** menulis alasan yang sudah ada sekarang di tempat grafiknya. Grafik lain tidak bergeser.

**TB7. Big player vs ritel tanpa angka ganda.** Baris kesimpulan BIG dan RITEL diganti tabel Kelompok, Arah, Broker beli, Broker jual. Angka lot hanya di atas batangnya. Arah memakai aturan `kesimpulanKelompok` yang ada (▲ AKUM, ▼ DIST, ◆ 0, "-"). Rentang dan keadaan kosong tetap seperti sekarang. Tag status panel menjadi SEBAGIAN bila broker yang terbaca belum semua (Putusan Ikhsan 24 Des 2026), selain itu tetap. Peringatan data sebagian (`peringatanSebagian`) ditampilkan juga di desktop (Putusan Ikhsan 24 Des 2026; sebelumnya dihitung tetapi tidak tampil).

**TB8.** Broker flow hanya pindah tempat. Isi, state, dan popup-nya tidak diubah.

## Jenuh bawah: hitungan

Fungsi murni di `lib/core/pemindai/jenuh_bawah.dart`. Masukan: bar terlama dulu.

**JB1. Bar yang dipakai.** Ambil 1.300 bar terbaru, buang yang OHLC-nya tidak lengkap. Bila chart memuat riwayat lebih panjang, tetap potong ke 1.300 supaya hasilnya sama dengan server.

**JB2. Belum bisa dihitung** bila bar kurang dari 286, atau ada perubahan tutup harian lebih dari 36% pada 25 bar terakhir (U; batas naik harian BEI 35%, jadi kemungkinan aksi korporasi), atau ada tutup 0 atau kurang di jendela itu, termasuk tutup pembanding bar pertamanya (sama dengan SQL 025; Putusan Ikhsan 24 Des 2026). Hasilnya "belum dihitung" beserta alasannya, bukan "tidak ada kondisi".

**JB3. Angka dasar**, semua dari fungsi yang ada di `lib/core/indikator/indikator.dart`:
- `%K` = Stoch RSI 14, 14, 3 (`stochRsi`).
- `hist` = histogram MACD 12, 26, 9 (`macd`). `hn` = hist / tutup × 100.
- `p10` = persentil 10 dari `hn` pada 252 bar SEBELUM bar itu, interpolasi linear: posisi 0,1 × 251 pada data terurut. Jendela tidak penuh = null.
- `support` calon = low terendah 20 bar SEBELUM bar itu.
- `va` = rata-rata volume 20 bar SEBELUM bar itu. Ini berbeda dari `volumeVsRataRata`, yang menyertakan bar itu sendiri. Ada volume null = null.

**JB4. Tiga syarat Pantau** di bar t: (a) `%K` < 20; (b) `hist` < 0 dan `hn` ≤ `p10`; (c) support ≤ tutup ≤ support × 1,03.

**JB5. Tiga syarat berbalik** di bar t: (a) momentum: hist[t] > hist[t−1] > hist[t−2]; (b) harga: tutup[t] > high[t−1]; (c) volume: volume[t] > 1,2 × va. Angka null = syarat tidak terpenuhi.

**JB6. Urutan per bar** (mulai bar ke-261, indeks 260). Simpan `pantau` (indeks), `balik` (indeks), dan `S` (support terkunci).
1. Bila `pantau` atau `balik` terisi: tutup < S → **Batal** hari ini, kosongkan keduanya. Bila tidak: `pantau` dikosongkan bila t − pantau > 5; `balik` dikosongkan bila t − balik ≥ 5.
2. Bila `pantau` terisi dan JB5 terpenuhi semua → `balik` = t, `pantau` kosong.
3. Bila `balik` kosong, hari ini bukan Batal, dan JB4 terpenuhi semua → `pantau` = t, S = support hari ini. Pantau yang diperbarui mengulang hitungan 5 hari dan mengunci support baru.
4. Kondisi hari ini: Batal, kalau tidak Berbalik, kalau tidak Pantau, kalau tidak tidak ada.

Urutan ini tidak boleh ditukar. Akibatnya: Pantau dan Berbalik tidak bisa terjadi di bar yang sama dari keadaan kosong, dan Pantau baru tidak muncul selama Berbalik masih tampil.

**JB7. Hasil per bar:** kondisi, mulai, umur (bar), support terkunci, tiga syarat berbalik. Saat Berbalik, tiga syarat dibekukan pada hari berbalik, jadi selalu 3 dari 3.

**JB8. Catatan, bukan saringan (U).** Tutup < 100 → "Harga di bawah 100". Selain itu, rata-rata tutup × volume 20 bar terakhir di bawah Rp5 miliar → "Sepi transaksi". Saham tetap tampil.

**JB9. Sama dengan server.** Dart dan `sql/025_kondisi_jenuh_harian.sql` harus memberi hasil yang sama. Berkas `contoh/*.json` adalah acuan bersama. Mengubah satu ambang berarti mengubah keduanya dan membuat ulang contohnya.

## Jenuh bawah: tampilan

**JB10. Satu sumber simbol, kata, warna.** ◇ Pantau #F2B544 di #3A2B0E; ◆ Berbalik #5AAEFF di #10263D; ✕ Batal #B9C5D3 di #1B2430. Pakai warna yang sudah ada di `zy_colors.dart`; #10263D ditambahkan di sana bila belum ada. ◆ juga dipakai app untuk "netral", jadi simbol tanpa kata selalu punya tooltip dan label pembaca layar berisi katanya.

**JB11. Kata.** Tidak ada harga masuk, cut loss, target, "sinyal beli", atau ajakan. Kalimat ini selalu tampil di tab dan di tabel IHSG: "Ini kondisi, bukan sinyal beli. Pada uji 2010–2026, aturan masuk dari kondisi ini rugi setelah biaya."

**JB12. Tab Detail**, urutan tab: Broker, Analisa, Fundamental, Teknikal saham, Jenuh bawah. Label tab memuat simbol bila ada kondisi. Isi tiga kolom: 392 px, sisa, 480 px, tinggi terkecil 420.
- **Kondisi sekarang:** simbol dan nama, "mulai hari ini" / "hari ke-n dari 5" / "sejak n hari bursa lalu", satu kalimat arti, lalu Support, Tutup, Jarak ke support, dan baris IHSG.
- **Syarat:** dua kelompok (Pantau, Berbalik), masing-masing tiga baris dengan ✓ atau –, ambang, dan nilai. Kelompok yang sudah terpenuhi menampilkan nilai pada hari terpenuhinya dengan tulisan "terpenuhi <tanggal>"; selain itu nilai bar terakhir, "dihitung hari ini" (bila data basi: "dihitung <tanggal>").
- **Riwayat 60 hari bursa:** hari berurutan dengan kondisi sama digabung. Kolom Mulai, Kondisi, Lama, Tutup, Support, terbaru dulu. Tutup dan Support diambil dari hari pertama. Kosong: "0 kondisi dalam 60 hari bursa terakhir."

Kalimat arti: Pantau "Harga jenuh bawah dan dekat support. Belum ada tanda berbalik." Berbalik "Tekanan jual mereda dan harga menutup di atas high hari sebelumnya." Batal "Harga menutup di bawah support. Hitungan mulai lagi dari awal." Tidak ada: "Syarat Pantau belum terpenuhi, atau masa berlakunya sudah lewat."

**JB13. IHSG hanya peringatan.** IHSG di bawah MA20: "! IHSG <tutup>, di bawah MA20 (<nilai>). Pasar sedang lemah." Tutup IHSG di bawah tutup terendah 20 bar sebelumnya: "! IHSG <tutup>, tutup di bawah terendah 20 hari." Tidak mengubah kondisi saham. IHSG belum terbaca: "-".

**JB14. Chart Detail.** Garis support putus-putus hanya sepanjang hari kondisi berlaku; penanda simbol di hari kondisi mulai. Garis yang masih berlaku punya label harga di sumbu kanan. Tidak ikut mengubah rentang sumbu, S/R, atau data yang dikirim chat. Chart Utama dan tab IHSG tidak menampilkannya.

**JB15. Tag di samping harga** hanya bila ada kondisi. Klik membuka tab Jenuh bawah.

**JB16. Watchlist Detail.** Simbol di samping kode, dari data server, dan tidak boleh memotong kode empat huruf atau menggeser kolom lain. Tanpa kondisi atau tanpa data: kosong (penanda, bukan nilai; sama dengan `PenandaOrbitRingkas`). Kolom kode 42 px (dari 34) dan grafik mini 30 px (dari 38); kolom lain tidak bergeser (Putusan Ikhsan 24 Des 2026).

**JB17. Data server hanya dipakai bila tanggalnya sama** dengan tanggal saham itu di `v_orbit_harian`. Berbeda, `terhitung = false`, atau barisnya tidak ada = "belum dihitung", bukan "tidak ada kondisi". Tabel belum ada (`tabelBelumAda`) = daftar kosong. Galat baca kondisi tidak boleh menggagalkan Pemindai.

**JB18. Pemindai saham (IHSG).** Chip "◇ Jenuh bawah n", n = Pantau + Berbalik + Batal; tanpa data "-". Saat aktif, tabel diganti kolom: Kode, B, Kondisi, Sejak, Tutup, Ubah, Stoch RSI %K, Support, Jarak, Syarat berbalik, Catatan.
- Urutan bawaan: Berbalik, Pantau, Batal; di dalamnya yang terbaru dulu, lalu kode. Semua kolom kecuali B bisa diurutkan, nilai kosong selalu di bawah.
- Sejak: "Hari ini" atau "n hari lalu" (hari bursa). Jarak = (tutup / support − 1) × 100, dengan tanda.
- Syarat berbalik: tiga titik, "n dari 3", lalu "kurang momentum, harga, volume" sesuai yang belum, atau "lengkap". Batal: "-".
- Baris di atas tabel: IHSG terhadap MA20, kalimat JB11, dan "n saham belum masuk, jadi belum dihitung." bila ada.
- Kosong: "0 saham dalam kondisi jenuh bawah." Pencarian tanpa hasil: "Tidak ada <kode> di daftar jenuh bawah."
- Pada filter lain, simbol tampil di samping kode.

**JB19. Strip "Hari ini":** "Jenuh bawah" dengan jumlah yang selalu berkata: "◆ n berbalik", "◇ n pantau", "✕ n batal" (Putusan Ikhsan 24 Des 2026, karena "◆ n" di strip itu juga berarti "tetap"). Klik mengaktifkan filter dan mengosongkan pencarian. Tanpa data "-". Tidak boleh overflow pada 1280 px.

**JB20. Lima status** (aturan e) berlaku di tab baru dan tabel baru. "Basi" tetap menampilkan hasil dengan tanggalnya. "Kosong" menyebut alasannya, misalnya "Butuh 286 hari data, baru ada 120."
