# Laporan tahap 0: desain desktop

28 Des 2026. Cabang `fitur/desain-desktop-20261228`. Tidak ada kode app yang diubah, tidak ada SQL,
tidak ada push.

## 1. Pangkal cabang

- Tidak ada berkas terlacak yang berubah. Berkas tak terlacak milik pekerjaan lain dibiarkan
  (termasuk `docs/2026-12-28/catatan-maju/`, `paket-desain-desktop.zip`, `docs/2026-12-27/buy-sell/`).
- Paket Watchlist sudah sampai Z (`643f898`, `5f74b60`), lalu satu perbaikan `f27ce02`.
- `origin/main` belum memuatnya (tidak memuat `a85034f`), jadi pangkalnya ujung
  `fitur/tiga-daftar-saham-20261227` (`f27ce02`).
- Komit dokumen: `43c5cfb` "0: paket dokumen desain desktop" (59 berkas).
- PR #17 (Watchlist) masih draft. PR #16 (aturan versi) masih terbuka: di cabang ini tidak ada
  `CHANGELOG.md` dan aturan n, versi `0.9.0+3`. Tahap Z akan terbentur ini (lihat URUTAN).

## 2. Pembanding analyze dan tes

Di `f27ce02` (Flutter 3.47.5), sebelum ada perubahan kode:

| Langkah | Hasil |
|---|---|
| `flutter analyze` | bersih, "No issues found!" |
| `flutter test` | **4.431 lulus, 0 gagal, 0 dilewati** (sekitar 12 menit) |

### Golden yang ada (52, di `test/golden/goldens/`)

- Desktop (19): `chat_{baru,dimatikan,gagal,menjawab,riwayat,selesai,umum}`,
  `detail_{segar,basi,kosong}`, `ihsg_{segar,basi,kosong}`, `jenuh_{pantau,berbalik,kosong}`,
  `orbit_{segar,basi,kosong}`.
- App HP (33): `seluler_*`. Harus tetap sama persis (DD9).

## 3. Kelas dan provider (langkah 4)

Semua nama di daftar langkah 4 masih ada. `batasHarianAnalisaB`, `batasWaktuAnalisaB`, `zoomIhsg`,
`kategoriTampil`, `_BelumAda`, `_PanelFilter`, `_JudulAnalisa`, `PanelSkala`, `KartuPilihan` juga ada.
Token dan gaya baru di DD10 dan DD11 memang belum ada.

Yang berbeda dari bayangan dokumen:

| Hal | Kenyataan |
|---|---|
| `ZyPanel` | tinggi judul masih konstanta `tinggiHeader = 28`, judul selalu `toUpperCase()`, sudut 4. D1 mengubahnya sesuai DD12 sampai DD14 |
| `statusHargaProvider` (DD24) | per saham terpilih dan hanya memberi status dan keterangan, tanpa tanggal. Usul D2: pakai `tanggalAcuanProvider` (tanggal acuan kesegaran IHSG, sudah dipakai bar perintah) |
| `formatPenutupan(null)` | menghasilkan "-", sedangkan DD24 meminta "Penutupan -" |
| `rutAwalUji` (DD27) | tujuan awal = nilai bawaannya. Tujuan setelah masuk ada di `pengalihan.dart`. D2 mengubah keduanya; rute `/` tetap Orbit. `flutter_test_config.dart` sudah memakai IHSG |
| `PanelMl` | ada, tetapi tidak dipasang di layar mana pun (hanya dipakai tes) |

## 4. Letak fitur DD99 sekarang

| Fitur | Berkas (di `lib/`) | Kelas |
|---|---|---|
| Tombol jendela | `features/shell/tombol_jendela.dart` | `TombolJendelaZy`, di `BarPerintah` dan `bingkai_jendela.dart` |
| Area geser jendela | `features/shell/bar_perintah.dart`, `bingkai_jendela.dart` | `_AreaGeserJendela`, `DragToMoveArea` |
| Tag DATA CONTOH | `features/shell/bar_perintah.dart` (mode contoh, menggantikan Keluar); `features/teknikal/halaman_contoh.dart` | `ZyTag` |
| Mode (tafsiran saya, lihat PERLU DICEK) | `features/orbit/panel_orbit.dart`, `orbit_state.dart` | tombol "Mode label", `ModeLabelOrbit` |
| Tanda putar ulang | `features/orbit/layar_orbit.dart` | tag `REPLAY` di `_BarAtas` |
| Item Claude Code, HP AKTIF, DARI HP | `features/shell/item_claude_code.dart` | `ItemClaudeCode`, di `BarStatus` |
| Tombol Tanya | `features/chat/tampilan/tombol_tanya.dart` | `TombolTanyaSaham`, aksi `PanelChart` di `layar_detail.dart` |
| Jendela chat | `features/chat/tampilan/lapisan_chat.dart` | `LapisanChat`, di `shell_page.dart` |
| Kalibrasi ML | `features/detail/tab_detail.dart` | `PanelKalibrasiMl` di `_BarisKalibrasi` |
| `PanelMl` | `features/utama/ml/panel_ml.dart` | tidak terpasang |
| Permintaan hari ini | `features/swing/analisa_b/panel_permintaan_hari_ini.dart` | `PanelPermintaanHariIni`, di `layar_swing.dart` |
| Analisa naik tinggi, Keputusan Claude | `features/swing/analisa_b/tampilan_analisa_naik.dart` | `KartuAnalisaNaik` dan dialognya, di `layar_swing.dart` |
| Banner dan catatan analisa B | `features/swing/analisa_b/tampilan_analisa_b.dart` | `BannerAnalisaB`, `CatatanAnalisaB`, di `panel_hasil_analisa.dart` |
| Label Orbit di panel analisa | `features/orbit/penanda_orbit.dart` | `PenandaOrbitLabel`, di `panel_hasil_analisa.dart` |
| Pemilih keadaan broker (debug + mode contoh) | `features/detail/pemilih_keadaan_broker.dart` | `PemilihKeadaanBroker`, di atas baris 1 `layar_detail.dart` |
| Tag Jenuh di samping harga | `features/detail/jenuh_bawah/tag_jenuh_harga.dart` | `TombolTagJenuh` lewat `PanelChart.tagHarga` |
| Keadaan memuat dan gagal | di tiap panel | tidak satu tempat |

## 5. Tes yang akan berubah

### D1 (judul panel tidak lagi kapital)

Hasil pindaian teks tes terhadap judul panel; bisa ada yang terlewat bila tes mencari potongan di
tengah judul.

| Berkas di `test/` | Baris |
|---|---|
| `features/detail/layar_detail_test.dart` | 29 |
| `features/berita/layar_berita_test.dart` | 15 |
| `features/swing/layar_swing_test.dart` | 13 |
| `features/detail/jenuh_bawah/tab_jenuh_bawah_test.dart` | 8 |
| `features/swing/status_swing_test.dart` | 8 |
| `features/ihsg/layar_ihsg_test.dart` | 6 |
| `features/shell/alur_menyeluruh_test.dart` | 3 |
| `features/swing/jurnal/layar_jurnal_test.dart` | 3 |
| `features/detail/panel_broker_test.dart` | 2 |
| `features/utama/teknikal/panel_teknikal_test.dart` | 2 |
| `features/utama/ml/panel_ml_test.dart` (pakai `toUpperCase()`, baris 167 dan 336) | 2 |
| `features/teknikal_saham/halaman_teknikal_saham_test.dart` (juga baris 99, `toUpperCase()`) | 2 |
| `panel_broker_flow_test`, `panel_saham_test`, `yahoo_tampilan_test`, `layar_orbit_test`, `tampilan_analisa_b_test`, `grafik_jurnal_test`, `kartu_kategori_test` | masing-masing 1 |

Judul yang tidak lewat `ZyPanel.judul` atau ditulis kapital langsung di kode, jadi harus disamakan
sendiri di D1: `BERITA`, `RIWAYAT`, `RIWAYAT ANALISA` (`judulKustom`), `ANALISA` (`_JudulAnalisa`),
`ANALISA NAIK TINGGI DAN KEPUTUSAN`, `judulBrokerFlow.toUpperCase()`, `KartuKategori`, sub-judul
`panel_kondisi_global.dart`, dan `ORBIT PASAR`, `LEGENDA`, `KONDISI PASAR` di `panel_orbit.dart`.

### D2 (nama dan urutan tab, kepala, bar status)

Tidak ada tes yang memeriksa urutan tab. Yang tersentuh:

| Berkas di `test/` | Sebab |
|---|---|
| `features/teknikal/layar_teknikal_test.dart` (baris 57) | nama "Teknikal" menjadi "Belajar teknikal" |
| `features/shell/teks_terpotong_test.dart`, `zoom_test.dart`, `features/utama/chart/chart_jenuh_test.dart` | mencari tab di dalam `TabHalaman` |
| `features/fundamental/layar_fundamental_test.dart`, `ringkas_test.dart`, `yahoo_tampilan_test.dart`, `features/watchlist/tandai_b_gagal_test.dart`, `golden/golden_1440x900_test.dart` | menekan tab di dalam `TabHalaman` |
| `app_smoke_test.dart`, `features/shell/login_alur_test.dart`, `alur_menyeluruh_test.dart`, `features/chat/tampilan/chat_di_app_test.dart` | mencari teks "KESEGARAN DATA" yang dihapus (DD28) |
| `features/shell/pengalihan_test.dart` | tujuan setelah masuk (DD27) |
| golden desktop `detail_*`, `ihsg_*`, `jenuh_*`, `orbit_*`, `chat_*` | kepala dan bar status berubah |

`BarCariKode` diuji di `features/detail/layar_detail_test.dart` baris 413 dan 421 (D3).

## 6. Paket Watchlist terhadap DD56, DD62, DD96

| Tempat | Yang diubah Watchlist | Bertentangan? |
|---|---|---|
| Panel saham | judul "Saham"; chip Semua, Watchlist, Broker satu baris; kolom ★; lebar 256 menjadi 276 | **Ya, ruang kolom** (di bawah) |
| Pemindai | chip "Watchlist" baru, "B" menjadi "Broker"; judul kolom "B" tetap | Tidak. D5 tinggal menambah saringan sinyal naik dan turun serta mengelompokkan chip (DD56) |
| Orbit | tanda ★ menjadi "B" | Tidak, DD96 sudah terpenuhi |
| Peta panas | tidak diubah (Semua, B, Naik, Turun) | Tidak |

**DD62, angka untuk D7.** Lima kolom kanvas ditambah "B" mengisi tepat 262 px isi panel 280
(x15 sampai x277, jarak antarkolom 5,6 px). Kolom ★ (20 px) tidak muat di situ:

- Bila jarak kanvas dipertahankan, Tutup tinggal sekitar 18 px; "5.950" butuh 36 px.
- Bila jarak antarkolom dijadikan 0 (seperti app sekarang), semua kolom muat dan Tutup sekitar
  52 px, cukup untuk enam digit.
- Saham backfill menambah kolom × (20 px): Tutup tinggal sekitar 32 px, harga lima digit tidak muat.

Perbedaan lain di panel ini:

- Kolom "Label" kanvas berisi arah (↗ → ↘) dan simbol jenuh bawah. App sekarang menaruh simbol jenuh
  di samping kode, dan kolom penandanya berisi ▲ ▼ Big player serta ↗ ↘. ▲ ▼ Big tidak digambar.
- Kanvas menampilkan kolom isian "Kode" + "+ Tambah" terus; app membukanya lewat tombol di judul.
- Tinggi baris kanvas 32, app 26.

## 7. Gambar dengan font asli di tes

**Bisa.** Sudah dicoba: `hasil/0/detail-sekarang.png` (Detail saham app sekarang, 1440×900,
2 kali ukuran seperti acuan, zoom 100%, data contoh). Berguna juga sebagai gambar "sebelum".

- IBM Plex Sans dan Mono sudah dimuat untuk semua tes oleh `test/flutter_test_config.dart`
  (komentar "Font uji adalah Ahem" di `golden_1440x900_test.dart` sudah usang).
- Yang belum dimuat: fonta cadangan simbol dan ikon. Karena itu di golden sekarang ▲ ▼ ◆ ● ★ dan
  ikon tampil sebagai kotak.
- Pembuat gambar (D1) cukup memuat tiga fonta lagi dengan `FontLoader`, **hanya di berkasnya
  sendiri** supaya golden lain tidak berubah: `C:\Windows\Fonts\seguisym.ttf`,
  `C:\Windows\Fonts\segoeui.ttf`, dan `MaterialIcons-Regular.otf` dari `FLUTTER_ROOT`. Lalu
  `RepaintBoundary.toImage(pixelRatio: 2)` di dalam `tester.runAsync`.
- Akibatnya pembuat gambar hanya jalan di Windows. Uji coba tadi memakai berkas tes sementara yang
  sudah dihapus.

## 8. PERLU DICEK (sebelum tahap yang disebut)

1. **D2, D3, D4, D13:** `kotak-uji.json` kosong untuk `01` sampai `04c` dan `10-orbit`, padahal
   Aturan umum meminta angka tes dibaca dari json. Usul: tambahkan kotaknya ke json dari
   `ukuran/*.md` (dikomit terpisah), atau izinkan angka itu diketik di tes dengan rujukan baris.
2. **D7:** ruang kolom ★ di panel 280 px (bagian 6). Usul: jarak antarkolom 0, dan kolom ×
   ditumpangkan atau baris backfill memakai tata letaknya sendiri.
3. **D7:** kolom "Label": apakah ▲ ▼ Big player tetap ada? Menurut DD6 saya akan
   mempertahankannya.
4. **DD99:** "mode" tidak saya temukan sebagai tag. Tafsiran saya: tombol "Mode label" Orbit.
5. **DD99:** `PanelMl` sudah tidak terpasang sebelum paket ini. Apakah cukup dibiarkan di kode?
6. **D7:** ada di panel chart sekarang tetapi tidak digambar dan tidak disebut DD63 atau DD99:
   tombol **Gap**, tag "HARGA SEGAR", baris sumber dan tanggal harga, "n hari bursa terlihat". Menurut
   DD6 semuanya tetap ada; tempatnya perlu disepakati (usul: Gap di deretan indikator setelah Fibo,
   sisanya di baris nilai O H L C). Tombol Tanya juga perlu tempat baru.
7. **D10:** panel tengah swing berjudul 47 px di `07`, tetapi 35 px di `07c` sampai `07g`. Saya
   akan mengikuti json per keadaan kecuali dikatakan lain.
8. **Alat:** `rtk bulk-read` gagal (404, model `gemini-2.5-flash` sudah ditutup untuk pengguna
   baru). Pengait baca berkas besar masih menyuruh memakainya.
