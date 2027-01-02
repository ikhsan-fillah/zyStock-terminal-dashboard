# Prompt CLI: tab Broker 2x2 dan Jenuh bawah

Dijalankan dengan Claude Code di laptop, di repo **zyStock-terminal-dashboard**. Tempel **satu tahap per sesi** bersama "Aturan umum", cek hasilnya, baru lanjut.

## Sebelum mulai
1. Paket ini ada di `docs/2026-12-24/jenuh-bawah-broker/` (belum dikomit).
2. Selesaikan atau komit dulu pekerjaan di cabang chat. Cabang baru berangkat dari sana.
3. SQL 025 **belum** disetujui. Tahap 0 sampai J3 tidak membutuhkannya. J4 bisa ditulis tanpa SQL itu, tetapi di app live angkanya "-" sampai SQL diterapkan.

Urutan: 0, B1, B2, J1, J2, J3, J4, Z. Tab Broker (B1, B2) sudah bisa dipakai tanpa menunggu Jenuh bawah.

## Isi paket
- `rangkuman-jenuh-bawah-broker-2026-12-24.md`: putusan, usulan, hasil uji, hal yang perlu diketahui.
- `batasan-logika-jenuh-bawah-broker-2026-12-24.md`: TB1 sampai TB8, JB1 sampai JB20. **Wajib dibaca di setiap tahap.**
- `contoh/*.json`: bar nyata 5 saham dan hasil yang diharapkan per hari.
- `sql/025_kondisi_jenuh_harian.sql`: draf SQL, sekaligus rumus acuan yang sudah diuji.

## Aturan umum (tempel bersama setiap tahap)
```
Aturan umum:
- Baca CLAUDE.md dan docs/2026-12-24/jenuh-bawah-broker/batasan-logika-jenuh-bawah-broker-2026-12-24.md
  dulu. Beri komentar "// TB<n>" atau "// JB<n>" di kode yang mengerjakan batasan itu. Nilai
  bertanda (U) dan semua ambang diberi komentar USULAN.
- Jangan mengarang nama tabel, kolom, provider, atau kelas. Cek kode yang ada. Kalau berbeda
  dari dokumen, BERHENTI dan laporkan.
- App hanya membaca Supabase. Jangan menjalankan SQL apa pun, juga lewat MCP.
- lib/core tetap Dart murni. Warna hanya di zy_colors.dart. Tidak ada print atau debugPrint.
- Teks antarmuka Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada, 0 hanya
  untuk nol sungguhan. Tidak ada kata "beli" selain di kalimat JB11 dan istilah broker.
- App HP tidak berubah.
- Golden: lihat dulu bedanya, perbarui hanya halaman yang memang diubah tahap ini, dan sebutkan
  di laporan.
- Akhir tahap: flutter analyze bersih, flutter test hijau (bandingkan dengan catatan tahap 0),
  satu commit "<tahap>: ringkasan". git add dengan nama berkas, jangan "git add ." atau "-A".
  Jangan push.
- Tutup dengan laporan pendek: yang selesai, yang tidak dikerjakan, yang PERLU DICEK.
```

---

## 0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain dibiarkan: jangan dihapus,
   dipindah, atau dikomit.
2. Tentukan pangkal cabang. Bila origin/main sudah memuat commit chat 92ae6aa (d11) atau
   penerusnya, pangkalnya origin/main. Bila belum, pangkalnya ujung
   fitur/chat-claude-20261223, dan sebutkan commit origin/main yang belum ada di sana (mis.
   PR #13 fraksi). Jangan menggabungkannya sendiri.
   Buat cabang fitur/jenuh-bawah-broker-20261224, lalu komit hanya folder
   docs/2026-12-24/jenuh-bawah-broker/ dengan pesan "0: paket dokumen jenuh bawah dan broker".
3. Jalankan flutter analyze dan flutter test. Catat hasilnya sebagai pembanding.
4. Pastikan kode ini masih ada dan sesuai: TabDetail, UkuranTabDetail, BarisSamaTinggi,
   PanelBigRitel, PanelNetPerHari, PanelBrokerFlow, susunSelNet, selTampil, selJanggal,
   kesimpulanKelompok, stochRsi, macd, dataChartProvider, MemoTeknikalSaham, SceneChart,
   JudulHarga, PanelWatchlistDetail, PenandaOrbitRingkas, BarisPemindai, FilterPemindai,
   barisPemindaiProvider, HarianSahamRepositoryLive.tabelBelumAda, StripHariIni,
   ZyScrollBehavior, RuangGulirTetap.
5. Cari semua pemakaian "◆" di lib/ dan tulis artinya masing-masing (JB10).
6. Tulis docs/2026-12-24/jenuh-bawah-broker/laporan-0.md: hasil 1-5, berkas yang akan disentuh
   per tahap, dan perbedaan dari dokumen. Commit "0: laporan awal". BERHENTI.
```

## B1. Susunan tab Broker dan Big player vs ritel
```
Acuan: artboard 9c di kanvas desktop. Bila tidak bisa dibuka, pakai TB1 sampai TB8 dan minta
Ikhsan tangkapan layarnya.
- tab_detail.dart: dua baris (TB1). Hapus ukuran lama yang tidak dipakai lagi.
- panel_big_ritel.dart: tabel kelompok menggantikan baris kesimpulan ganda (TB7).
- Broker flow hanya pindah tempat (TB8).
Net per hari di tahap ini cukup dipindah ke bawah dengan isi lama.
Tes: lebar 1280, 1440, dan 1920 tanpa overflow; watchlist terbuka dan tertutup; Broker flow
menyimpan pilihannya; data kosong, gagal, dan sebagian; angka lot tiap kelompok hanya muncul
sekali.
```

## B2. Net per hari 2x2
```
- Ubah isi panel_net_per_hari.dart sesuai TB2 sampai TB6. Skala per baris dan pemilihan hari
  sorot ditulis sebagai fungsi murni di lib/core/broker/ supaya bisa dites tanpa widget.
- Pakai CustomPainter bila susunan Column per hari yang lama tidak cukup. Label pembaca layar per
  hari tetap ada (tanggal, arah, nilai, perlu cek, bolong, janggal).
Tes: 15H dan 30H; skala dua grafik sebaris sama; kursor menyorot hari yang sama di empat grafik
dan kembali ke hari terakhir saat keluar; ganti saham dan rentang; net asing kosong; hari bolong
"-" sedangkan nol "0"; data baru beberapa hari; tidak ada area gulir di dalam panel.
```

## J1. Hitungan murni
```
Buat lib/core/pemindai/jenuh_bawah.dart (tanpa Flutter) sesuai JB1 sampai JB9: konstanta ambang
bernama, enum kondisi, model hasil per bar, alasan "belum dihitung", dan nilai tiap syarat yang
dibutuhkan JB12. Pakai stochRsi dan macd yang ada, jangan menulis ulang. sql/025 di paket adalah
rumus acuan bila ada kalimat yang meragukan.
Tes:
- Kelima berkas contoh/*.json: masukkan semua bar, bandingkan SETIAP baris "hasil" (kondisi,
  umur_bar, support, tiga syarat, stoch_k toleransi 0,001, nilai_rata20 toleransi 1). Salin
  berkasnya ke test/fixtures/jenuh_bawah/.
- 285 bar = belum dihitung, 286 = dihitung; lonjakan 40% di dalam dan di luar 25 bar terakhir;
  volume null; bar OHLC tidak lengkap; 1.500 bar memberi hasil yang sama dengan 1.300 terakhir.
- Deret buatan untuk JB6: Pantau diperbarui mengunci support baru; Pantau lewat 5 hari; Batal
  saat Pantau dan saat Berbalik; Pantau tidak muncul di hari Batal.
Bila satu baris contoh pun berbeda, BERHENTI dan laporkan. Jangan melonggarkan tes atau mengubah
berkas contoh.
```

## J2. Tab Jenuh bawah dan tag di Detail
```
- Provider hasil per kode dari dataChartProvider, dengan memo seperti MemoTeknikalSaham.
- lib/features/detail/jenuh_bawah/: isi tab tiga kolom (JB11, JB12, JB13, JB20). Simbol, kata,
  dan warna dari satu tempat (JB10).
- Tab kelima di TabDetail dan tag di samping harga (JB15).
Tes: tiap kondisi dan "tidak ada"; lima status; IHSG di atas MA20, di bawah MA20, dan belum
terbaca; saham dengan 120 bar; klik tag membuka tab; panah kiri kanan bilah tab dengan lima tab;
1280 px tanpa overflow; riwayat digabung benar. Golden untuk Pantau, Berbalik, dan kosong.
```

## J3. Chart Detail
```
Garis support dan penanda di chart Detail (JB14) lewat SceneChart, dimatikan bawaannya dan
dinyalakan hanya di Detail. Chart Utama, chart IHSG, dan app HP tidak berubah.
Tes: zoom dan geser; support di luar rentang sumbu tidak digambar dan tidak mengubah sumbu; kondisi
yang sudah lewat hanya bergaris sepanjang harinya; label sumbu tidak menimpa label harga terakhir;
level S/R yang dikirim ke chat sama seperti sebelumnya; golden chart Utama tidak berubah.
```

## J4. Watchlist dan tab IHSG (data server)
```
- Model dan repositori baca-saja untuk public.kondisi_jenuh_harian: live, contoh, dan tes. Nama
  kolom HANYA dari sql/025 di paket ini. Tabel belum ada = kosong (JB17). Mode contoh dihitung
  dari bar contoh dengan fungsi J1.
- Gabungkan ke BarisPemindai sebagai field opsional di barisPemindaiProvider, tambah nilai baru
  di FilterPemindai. Kandidat "analisa naik tinggi", Orbit, dan app HP tidak boleh berubah.
- panel_pemindai.dart (JB18), strip Hari ini (JB19), watchlist Detail (JB16). Pertahankan ruang
  bilah gulir yang sudah ada.
- Tambahkan bagian baru di docs/permintaan-skema.md yang merujuk SQL 025 dengan status
  "USULAN, BELUM DITERAPKAN", dan di docs/kontrak-data.md dengan status yang sama.
Tes: tabel belum ada; galat baca tidak merusak Pemindai; tanggal berbeda = belum dihitung;
terhitung false; 0 saham; pencarian tanpa hasil; urutan bawaan dan tiap kolom; jumlah di chip sama
dengan strip; klik strip; kode empat huruf di watchlist tidak terpotong; 1280 px tanpa overflow.
```

## Z. Uji sungguhan dan laporan
```
1. flutter analyze, flutter test, flutter build windows. Jalankan .exe dengan data live.
2. Bersama Ikhsan, catat lulus atau gagal beserta buktinya:
   a. Tab Broker BBCA: empat grafik terlihat tanpa menggulir di dalam panel, sorot hari serentak.
   b. Saham tanpa data broker.
   c. Tab Jenuh bawah pada satu saham Pantau, satu Berbalik, dan satu tanpa kondisi.
   d. %K dan histogram MACD di tab sama dengan di chart.
   e. Bila SQL 025 sudah diterapkan: kondisi di tab Detail sama dengan di tabel IHSG untuk SEMUA
      saham yang tampil di tabel, ditambah 5 saham yang tidak tampil.
   f. Bila belum diterapkan: "-" tampil, tanpa pesan galat.
3. Tulis docs/2026-12-24/jenuh-bawah-broker/hasil-uji.md. Yang belum bisa diuji ditulis BELUM
   DIUJI.
4. Commit "z: hasil uji". Tanya Ikhsan sebelum push dan PR draft.
```
