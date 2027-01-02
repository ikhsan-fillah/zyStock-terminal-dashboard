# Prompt CLI: Jenuh bawah dan Broker di HP

Dijalankan dengan Claude Code di laptop, di repo **zyStock-terminal-dashboard**. Tempel **satu tahap per sesi** bersama "Aturan umum".

## Sebelum mulai
1. Paket ini ada di `docs/2026-12-25/jenuh-bawah-broker-hp/` (belum dikomit).
2. SQL 025 dilaporkan sudah diterapkan pada 25 Des 2026 (tabel kondisi_jenuh_harian, data 23 Des: 10 Pantau, 2 Berbalik). H5 bisa langsung diuji dengan data live. App tetap harus menampilkan "-" bila tabelnya kosong atau gagal dibaca.

Urutan: 0, H1, H2, H3, H4, H5, Z.

## Isi paket
- `rangkuman-...md`: putusan, usulan, hal terbuka.
- `batasan-logika-...md`: HU, HB, HJ. **Wajib dibaca di setiap tahap.**
- `acuan/*.png`: gambar tiap keadaan. Strip abu-abu di atas gambar bukan bagian app. Angka broker di gambar data contoh.

## Aturan umum (tempel bersama setiap tahap)
```
Aturan umum:
- Baca CLAUDE.md, docs/2026-12-25/jenuh-bawah-broker-hp/batasan-logika-jenuh-bawah-broker-hp-2026-12-25.md,
  dan batasan JB di docs/2026-12-24/jenuh-bawah-broker/. Lihat gambar acuan tahap ini dengan alat
  baca gambar. Beri komentar "// HB<n>", "// HJ<n>", atau "// HU<n>". Nilai bertanda (U) diberi
  komentar USULAN.
- Jangan mengarang nama tabel, kolom, provider, atau kelas. Kalau kode berbeda dari dokumen,
  BERHENTI dan laporkan.
- Hitungan dipakai ulang dari lib/core. Jangan menulis ulang rumus jenuh bawah atau skala net.
- App hanya membaca Supabase. Jangan menjalankan SQL apa pun, juga lewat MCP.
- lib/core tetap Dart murni. Warna HP hanya di lib/ui/tema_seluler/warna_seluler.dart. Tidak ada
  print atau debugPrint.
- Teks Bahasa Indonesia, format angka Indonesia, "-" untuk data tidak ada, 0 hanya untuk nol
  sungguhan.
- Tampilan app desktop tidak berubah.
- Golden: lihat dulu bedanya, perbarui hanya layar yang memang diubah tahap ini, sebutkan di laporan.
- Akhir tahap: flutter analyze bersih, flutter test hijau (bandingkan dengan tahap 0), satu commit
  "<tahap>: ringkasan". git add per nama berkas. Jangan push.
- Tutup dengan laporan pendek: yang selesai, yang tidak dikerjakan, yang PERLU DICEK.
```

---

## 0. Baca, periksa, laporkan (tanpa kode app)
```
1. git status, git branch, git fetch. Bila ada berkas TERLACAK yang berubah dan belum dikomit,
   BERHENTI dan tanya. Berkas tak terlacak milik pekerjaan lain dibiarkan.
2. Pangkal cabang: origin/main bila sudah memuat commit aa0a12a; bila belum, ujung
   fitur/jenuh-bawah-broker-20261224. Buat cabang fitur/jenuh-bawah-broker-hp-20261225, lalu komit
   hanya folder docs/2026-12-25/jenuh-bawah-broker-hp/ dengan pesan "0: paket dokumen HP".
3. Jalankan flutter analyze dan flutter test, catat hasilnya.
4. Pastikan ada dan sesuai: BagianDetail, BagianLompat, bagianTersedia, BigVsRitelHp, NetHarianHp,
   GrafikNetHp, hariNetHp, BrokerFlowHp, RentangBroker, hitungTop5, susunSelNet, nilaiSelNet,
   skalaBarisNet, indeksSorot, geserSorot, hasilJenuhBawahProvider, kondisiSahamProvider,
   barisPemindaiProvider, kelompokSyaratJenuh, riwayatJenuh, statusJenuh (dua berkas), urutJenuh,
   PilihanSaring, LayarSaring, BagianSaring, BagianWatchlist, Istilah, SegmenSeluler, KartuSeluler.
5. Jawab dari kode, bukan dugaan:
   a. Bila simpanan HP hanya berisi sedikit bar, apa yang terjadi saat repositori cache diminta
      1.300 bar: seluruhnya diunduh, ditambah, atau dikembalikan seadanya? Berapa perkiraan ukuran
      JSON-nya?
   b. Apakah hasilJenuhBawahProvider dan kondisiJenuhProvider berjalan di entry point Android, dan
      bagaimana saat offline?
   c. Apakah segarkanSemua ikut memuat ulang keduanya?
   d. Apakah NetHarianBroker punya nilai persen Big dan Ritel yang dipakai desktop? Tulis nama
      kolomnya.
6. Tulis docs/2026-12-25/jenuh-bawah-broker-hp/laporan-0.md: hasil 1-5, berkas per tahap, dan
   perbedaan dari dokumen. Commit "0: laporan awal". BERHENTI.
```

## H1. Big player vs ritel dan urutan Broker
```
Acuan: acuan/BrokerDetail_awal.png dan BrokerDetail_5.png (3M kosong). Kerjakan HB1 sampai HB4.
Hitungan tinggi balok ditulis sebagai fungsi murni di lib/core/seluler/broker_hp.dart.
Tes: tiap rentang; rentang kosong; satu kelompok null dan satu kelompok nol; sebagian; balok sangat
pendek; ganti saham; Broker summary tidak ikut berubah saat rentang diganti; teks 200% dan lebar
360 px tanpa overflow.
```

## H2. Net per hari empat grafik
```
Acuan: acuan/BrokerDetail_awal.png, BrokerDetail_30.png, BrokerDetail_5.png. Kerjakan HB5 sampai
HB9 dengan CustomPainter.
Tes: 5, 15, 30 hari; panah di ujung kiri dan kanan; ketuk kolom; hari terpilih sama di empat grafik;
ganti saham dan rentang kembali ke hari terakhir; hari bolong, janggal, dan perlu cek; nol
sungguhan; net asing kosong; data lebih sedikit dari rentang; label pembaca layar; teks 200% dan
360 px tanpa overflow.
```

## H3. Bagian Jenuh bawah di Detail
```
Acuan: acuan/JenuhDetail_*.png. Kerjakan HU1, HU3, HJ1 sampai HJ8, kecuali pil dan garis di chart.
Tes: Pantau, Berbalik, Batal, tidak ada; belum dihitung (kurang dari 286 bar dan lonjakan harga);
basi; dimatikan; offline tanpa simpanan; IHSG tidak punya bagian ini; bar panjang TIDAK diminta
sebelum bagian dipilih; ganti saham tidak menampilkan hasil saham lama; chip lompat; teks 200% dan
360 px tanpa overflow. Golden untuk Pantau, Berbalik, dan Batal.
```

## H4. Pil di bawah harga, garis di chart, dan istilah
```
Kerjakan bagian kedua HJ3 dan HJ14. Garis support di chart HP hanya sepanjang hari kondisi berlaku
dan tidak mengubah rentang sumbu. Chart layar penuh tidak berubah.
Tes: hasil app ada; hanya server ada; keduanya tidak ada; tanggal server berbeda (JB17); support di
luar sumbu tidak digambar; ketuk pil menggulir ke bagian Jenuh bawah; lembar istilah.
```

## H5. Saring saham dan Watchlist saya
```
Acuan: acuan/JenuhIhsg_awal.png dan acuan/JenuhDaftar_*.png. Kerjakan HJ9 sampai HJ13 dan HJ15.
Tes: tabel server belum ada ("-", tanpa pesan galat); galat baca tidak merusak chip lain; segar,
sebagian, basi, kosong, 0 saham; ketuk blok menyaring dan melepas; tiga urutan; jarak negatif dan
jarak besar; jumlah di chip sama dengan jumlah tiga blok; kartu watchlist tanpa kondisi tidak
berubah tinggi; kembali dari Detail menyimpan pilihan chip; teks 200% dan 360 px tanpa overflow.
```

## Z. Uji sungguhan dan laporan
```
1. flutter analyze, flutter test, lalu build APK dengan cara yang sudah dipakai proyek. Jangan
   mengubah penandatanganan APK.
2. Bersama Ikhsan di HP sungguhan dengan data live, catat lulus atau gagal beserta buktinya:
   a. Detail BBCA: Big player vs ritel dan Net per hari angkanya sama dengan app desktop.
   b. Jenuh bawah satu saham sama dengan tab di desktop (kondisi, support, tiga syarat).
   c. Lama membuka bagian Jenuh bawah pertama kali dan kedua kali.
   d. Mode pesawat: tidak ada layar kosong atau angka 0 palsu.
   e. Gulir Detail tetap lancar.
   f. Jumlah di chip HP sama dengan Pemindai desktop.
3. Tulis docs/2026-12-25/jenuh-bawah-broker-hp/hasil-uji.md, perbarui "Status berjalan" di CLAUDE.md
   hanya dengan yang benar-benar lulus. Commit "Z: hasil uji". Jangan push sebelum Ikhsan meminta.
```
