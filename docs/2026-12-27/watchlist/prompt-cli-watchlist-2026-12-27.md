# Prompt CLI: Semua saham, Watchlist, Broker

Dijalankan dengan Claude Code di repo **zyStock-terminal-dashboard**. Tempel **satu tahap per sesi** bersama Aturan umum.

## Sebelum mulai
1. Paket ada di `docs/2026-12-27/watchlist/`.
2. Teks CLAUDE.md di rangkuman sudah disetujui Ikhsan 27 Des 2026 21.33 WIB.
3. SQL 028 sudah diterapkan ke Supabase 27 Des 2026. WL2 tetap dikerjakan sebagai pengaman.
4. Jangan dijalankan bersamaan dengan paket `buy-sell`. Kerjakan salah satu sampai selesai dulu.

Urutan: 0, W1, W2, W3, W4, Z.

## Isi paket
- `rangkuman-watchlist-2026-12-27.md`
- `batasan-logika-watchlist-2026-12-27.md` (WL1 sampai WL15)
- `sql/028_watchlist_pilihan.sql`: sudah diterapkan
- `skrip/`: uji SQL di Postgres percobaan, tidak dipakai app

## Aturan umum
```
Aturan umum:
- Baca CLAUDE.md dan berkas batasan logika paket ini dulu. Beri komentar nomor batasan
  (mis. "// WL1") di kode yang mengerjakannya. Nilai bertanda (U) diberi komentar USULAN.
- Jangan mengarang nama tabel, kolom, provider, atau kelas. Bila kode berbeda dari dokumen,
  BERHENTI dan laporkan.
- Jangan menjalankan SQL apa pun, juga lewat MCP.
- lib/core tetap Dart murni. Warna hanya di zy_colors.dart. Tanpa print atau debugPrint.
- Teks Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada, 0 hanya untuk nol
  sungguhan.
- Golden: lihat bedanya dulu, perbarui hanya yang memang diubah tahap ini, sebutkan di laporan.
- Akhir tahap: flutter analyze bersih, flutter test hijau (bandingkan dengan tahap 0), satu
  commit "<tahap>: ringkasan". git add per nama berkas, jangan "git add ." Jangan push.
- Tutup dengan laporan: selesai, tidak dikerjakan, PERLU DICEK.
```

## 0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain dibiarkan.
2. Pangkal cabang: origin/main bila sudah memuat commit a85034f (chat HP) atau penerusnya. Bila
   belum, pakai ujung fitur/chat-hp-20261227 dan sebutkan itu di laporan. Jangan menggabungkannya
   sendiri. Buat cabang fitur/tiga-daftar-saham-20261227, lalu komit hanya folder
   docs/2026-12-27/watchlist/ dengan pesan "0: paket dokumen watchlist".
3. Jalankan flutter analyze dan flutter test. Catat hasilnya sebagai pembanding.
4. Pastikan masih ada dan sesuai: WatchlistItem, WatchlistRepository, WatchlistRepositoryLive,
   WatchlistRepositoryContoh, WatchlistGalat, susunUniverse, FilterUniverse, labelChip,
   PanelWatchlistDetail, BarisWatchlistDetail, lebarWatchlistDetail, daftarUniverseProvider,
   filterUniverseProvider, FilterPemindai, kodeWatchlistBrokerProvider, codec_cache.dart, dan
   test/kebijakan/hanya_membaca_test.dart.
5. Cari semua pemakaian "★", watchlistProvider, dan brokerCollect di lib/. Tulis mana yang
   berarti Semua saham, mana yang Broker, dan cocokkan dengan WL14.
6. Cek nomor SQL terakhir di repo zyStock-machine-learning/sql/. Bila 028 sudah terpakai,
   laporkan nomor kosong berikutnya, jangan mengganti nama berkasnya sendiri.
7. Tulis docs/2026-12-27/watchlist/laporan-0.md. Commit "0: laporan awal". BERHENTI.
```

## W1. Model, repositori, dan aturan daftar
```
WL1 sampai WL4 dan WL10. Tanpa perubahan tampilan.
- WatchlistItem.pilihan, ubahPilihan di antarmuka, live, dan contoh. Repositori contoh harus
  mempertahankan pilihan dan brokerCollect saat salah satunya diubah.
- BarisUniverse.pilihan, FilterUniverse.watchlist, labelChip, urutan baru.
- Tambahkan teks aturan b yang sudah disetujui ke CLAUDE.md bila belum ada, dan kolom pilihan ke
  docs/kontrak-data.md dengan status SQL yang sebenarnya.
- Salin sql/028 dari paket ini ke zyStock-machine-learning/sql/ bila belum ada. Jangan dijalankan.
Tes: kolom ada, kolom tidak ada (42703, tepat satu kali ulang), galat lain diteruskan; saham bisa
Watchlist saja, Broker saja, keduanya, atau tidak keduanya; mengubah satu tidak mengubah yang
lain; Broker ke-11 ditolak app dan pesan 23514 dari database; tes kebijakan tetap hijau.
```

## W2. Panel saham di Detail
```
WL5 sampai WL9 dan WL11.
Tes: tiga chip dan jumlahnya; bintang menyala, mati, gagal, dan sedang menulis; keluar dari
Watchlist tidak mengganti saham di chart; pilihan chip tersimpan; kolom belum ada; daftar kosong;
harga lima dan enam digit tidak terpotong; panel terbuka dan tertutup di 1080, 1280, dan 1920 px
tanpa overflow; urutan fokus keyboard.
```

## W3. Pemindai dan Orbit
```
WL12, WL13, WL14.
Tes: chip Watchlist di Pemindai memberi jumlah yang sama dengan panel Detail; tidak ada lagi "★"
yang berarti Broker; Orbit lolos tes lama dengan tanda B; Berita, Fundamental, dan swing tidak
berubah.
```

## W4. App HP (disetujui 27 Des 2026)
```
WL15. Judul dan kalimat keadaan kosong disesuaikan: saham dipilih dengan bintang di app desktop.
Tes: cache lama tanpa kolom pilihan; Watchlist kosong; 39 saham tetap lancar digulir dan
permintaan datanya tidak satu per satu bila sebelumnya digabung; ringkasan malam tidak berubah.
```

## Z. Uji sungguhan
```
1. flutter analyze, flutter test, flutter build windows. Jalankan .exe dengan data live.
2. Bersama Ikhsan, catat lulus atau gagal beserta buktinya:
   a. Kolom belum ada: hanya lewat tes otomatis, karena SQL 028 sudah diterapkan.
   b. Semua 154, Watchlist 39, Broker 7/10 (atau jumlah terbaru).
   c. Tambah dan lepas bintang, tutup app, buka lagi.
   d. Penuhi Broker sampai 10, coba yang ke-11, lalu kembalikan pilihan semula.
   e. Esok malamnya, saham di luar Watchlist tetap mendapat harga baru.
3. Tulis docs/2026-12-27/watchlist/hasil-uji.md. Yang belum bisa diuji ditulis BELUM DIUJI.
4. Naikkan versi app menurut aturan n di CLAUDE.md (fitur baru = MINOR) dan isi CHANGELOG.md.
5. Commit "z: hasil uji". Tanya Ikhsan sebelum push dan PR draft.
```
