# Rangkuman: BUY SELL, harga siang, dan notifikasi di HP

31 Des 2026. Repo `zyStock-terminal-dashboard`, app Android. Pangkal: `main` (`9270b8d`, sesudah PR #18).

Kanvas: https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 (versi 1798693151-8eaf). Gambar per layar ada di `acuan/`, potongannya di `potongan/`, ukurannya di `ukuran/`.

| Layar | Artboard | Acuan |
|---|---|---|
| Tab IHSG malam | [Main](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-Main) | 01 |
| Tab IHSG siang | [HargaSiangHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-HargaSiangHp) | 02 |
| Daftar saham | [DaftarSahamHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-DaftarSahamHp) | 03 |
| Peta panas siang | [PetaPanasSiangHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-PetaPanasSiangHp) | 04 |
| Saring siang | [SaringSiangHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-SaringSiangHp) | 05 |
| Detail malam | [Detail](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-Detail) | 06, 06c |
| Chart horizontal | [Chart](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-Chart) | 06b |
| Detail siang | [DetailSiangHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-DetailSiangHp) | 07 |
| BUY SELL, calon | [BuySellHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-BuySellHp) | 08 |
| Kartu potensi | [BuySellDetailHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-BuySellDetailHp) | 09 |
| Catatan maju | [CatatanMajuHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-CatatanMajuHp) | 10 |
| Cara membaca | [PenjelasanBuySellHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-PenjelasanBuySellHp) | 11 |
| Saham bergerak | [SahamBergerakHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-SahamBergerakHp) | 12 |
| Notifikasi | [NotifWatchlistHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-NotifWatchlistHp) | 13 |
| Atur notifikasi | [AturNotifHp](https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4#artboard-AturNotifHp) | 14 |

## Putusan Ikhsan (WIB)
| Waktu | Putusan | Batasan |
|---|---|---|
| 31 Des 15.29 | Semua tahap berjalan terus tanpa berhenti di tahap 0, dari satu prompt awal, semua berkas dalam satu zip | prompt |
| 31 Des 15.28 | Analyze dan semua tes dijalankan sesudah semua fitur dibuat, baru kemudian perbaikan | prompt, Z1, Z2 |
| 31 Des 14.59 | "mantap bosss … jika aman bisa lanjut seperti biasanya". Diartikan desain HP disetujui | acuan |
| 31 Des 11.52 | Petak BUY SELL, Cara membaca, Peta panas, Saring, dan Fundamental ikut di HP | MI4, MI5, MJ, MP, MR, ME3 |
| 31 Des 11.32 | Neon ramping di belakang candle BUY dan SELL ("okay mantap") | MT4 |
| 31 Des 10.25 | "Watchlist saya" jadi Daftar saham, bawaan Broker, dengan pilihan Watchlist dan Semua | MD1 sampai MD3 |
| 31 Des 09.57 | Semua indikator desktop ada di chart Detail dan chart horizontal | MC1 |
| 29 Des 14.27 | Notifikasi dicoba tanpa Firebase | MN1 |
| 29 Des 13.38 | Batas 3% dan isi notifikasi per arah | MN7 |
| 29 Des 11.47 | Satu notifikasi "ada gerak" yang membuka satu halaman | MN9, MG2 |
| 27 Des 21.33 | Potensi awal selalu terlihat di samping potensi harian | MK2 |
| 6 Des | HP memakai ikon tren, bukan ▲ ▼ | MU2 |

USULAN bertanda (U) di batasan. Yang paling terasa: BUY SELL dibuka dari tab IHSG tanpa tab dock baru (MH1), kode label di chart (MT7), tahan tanda untuk rentang (MT6), ketuk batang peta panas (MP3), saklar notifikasi bawaan mati (MX2), SELL Saham terkuat belum ikut notifikasi (MN6), dan candle turun di HP jadi berisi penuh (MC11).

## Apakah desktop perlu diubah?
Tidak. Paket BUY SELL, Catatan maju, harga siang, warna indikator, dan letak tanda sementara sudah ada di `main`. Paket ini hanya memindahkan beberapa teks dan fungsi murni ke berkas bersama; tampilan desktop harus tetap sama dan golden desktop menjadi pemeriksanya.

Yang belum tuntas di desktop: uji harga siang dengan data live (Z2) masih tertulis "Belum diuji". Sebaiknya diselesaikan pada jam bursa sebelum Z3 paket ini, karena HP memakai data yang sama.

## Cara kerja singkat
1. HP membaca `harga_siang` lewat provider yang sama dengan desktop, hanya saat app terbuka.
2. Persen, tanda, dan status dihitung fungsi yang sama, jadi angkanya harus sama dengan desktop pada jam harga yang sama.
3. Notifikasi menumpang tugas latar 15 menit yang sudah ada. App membandingkan harga terbaru dengan daftar hari itu di HP, lalu mengirim paling banyak satu notifikasi per pemeriksaan.

Tidak ada SQL baru, paket Flutter baru, atau kunci baru.

## Yang perlu diketahui
- **Uji di akhir ada harganya.** Kesalahan baru terlihat sesudah sebelas tahap, jadi perbaikannya bisa menumpuk. Karena itu tiap tahap punya pemeriksaan diri tanpa menjalankan alat, dan Z1 mencatat semua kegagalan dulu supaya diperbaiki menurut sebabnya.
- **Telat.** Harga Yahoo sekitar 10 menit di belakang, pencatat berjalan tiap 5 menit untuk Watchlist, dan Android memeriksa paling cepat 15 menit sekali serta boleh menundanya. Kabar bisa datang lebih dari 30 menit sesudah geraknya. Halaman Atur notifikasi mengukurnya.
- **Gerak bukan sinyal.** Pada uji, sesudah naik melewati batas, harga sampai tutup rata-rata turun 0,5% sampai 1%.
- **Persen BUY SELL bukan peluang untung.** Itu peluang titiknya tetap menjadi dasar atau puncak. Keuntungan Titik balik dan Saham terkuat belum terbukti.
- **Angka "masih ada saat tutup"** untuk tanda sementara diukur pada saham dengan harga ≥ Rp50 dan transaksi ≥ Rp5 miliar per hari. Watchlist juga memuat saham yang lebih sepi, jadi untuk saham itu angkanya belum diuji. Contohnya OASA pada gambar notifikasi, sekitar Rp3 miliar per hari.
- **Gambar notifikasi hanya contoh susunan.** Pada data 29 Des, SELL OASA sebenarnya sudah memenuhi syarat sejak 09.10, jadi kabarnya terkirim pagi, bukan 13.52.

## Yang sudah diperiksa
- Nama kelas, provider, dan berkas diambil dari kode `main` `9270b8d`.
- `contoh/harapan_notifikasi.json` dihitung dengan Python dari potret harga 29 Des yang ada di repo: tujuh pemeriksaan berurutan, enam mengirim dan satu diam, ditambah lima kasus karangan untuk susunan teks.
- 55 gambar acuan dirender ulang dari kanvas tanpa strip "Alat coba".

## Belum diuji
Kode app belum ada. Yang hanya bisa dipastikan di HP sungguhan: ketepatan tugas latar, nama menu baterai, pemakaian baterai, dan kelancaran chart dengan semua indikator menyala.
