# Laporan tahap 0: gerak, chat, dan progres analisa di app HP (26 Des 2026)

Tanpa kode app. Berhenti sesudah laporan ini.

## 1 dan 2. Git dan cabang

- Tidak ada berkas terlacak yang berubah sebelum mulai.
- Paket Jenuh bawah HP (H1 sampai H5, Z) belum ada di `origin/main`, jadi pangkalnya ujung `fitur/jenuh-bawah-broker-hp-20261225` (`67b9cdb`).
- Commit `a492a32` bukan leluhur cabang ini, tetapi isinya ikut lewat `b0a8d13` (patch identik).
- Cabang baru `fitur/hp-gerak-chat-20261225`. Commit `e2d4285` "0: paket dokumen gerak dan chat HP" (239 berkas). `paket-hp-gerak-chat.zip` tidak ikut.

## 3. Baseline

| Hal | Hasil |
|---|---|
| Flutter | 3.47.5 (Dart 3.13.4) |
| `flutter analyze` | Bersih |
| `flutter test` | **3.986 lulus**, dijalankan pada kode H5 (`e61060d`). Sesudah itu hanya dokumen yang berubah, jadi tidak diulang di cabang ini |
| Build APK debug | **Tidak dijalankan.** APK rilis arm64 dari kode yang sama sudah jadi di tahap Z paket Jenuh bawah |

Ikhsan meminta (26 Des) analyze tidak dijalankan di tiap tahap, cukup kira-kira tiap 5 tahap. Tes penuh saya anggap ikut dijeda (tafsiran saya, belum dikonfirmasi).

## 4. Dokumen

Rangkuman dan batasan logika dibaca seluruhnya; 112 gambar `acuan/artboard` dilihat sekali.

## 5. Lokasi

| Nama | Berkas:baris (di `lib/`) |
|---|---|
| DockSeluler | features/seluler/dock_seluler.dart:23 |
| KerangkaSeluler | features/seluler/kerangka_seluler.dart:32 |
| routerSelulerProvider | features/seluler/router_seluler.dart:26 |
| HalamanTab | features/seluler/halaman_tab.dart:27 |
| gulirKeAtas | features/seluler/gulir_tab.dart:35 |
| KepalaSaham, StripSwing | features/seluler/layar_detail_seluler.dart:636, 753 |
| BarisChipLompat, TitikPosisi, BilahDetailMenempel | features/seluler/navigasi_detail.dart:22, 66, 98 |
| arahGeser | core/seluler/detail_navigasi.dart:108 |
| bukaDetail | features/seluler/panel_saring_ihsg.dart:46 |
| IsiIntip | features/seluler/lembar_intip.dart:69 |
| KartuChart | features/seluler/kartu_chart.dart:179 |
| silangDetailProvider | features/seluler/grafik_candle.dart:33 |
| KartuTabIhsg | core/seluler/susunan_ihsg.dart:16 |
| RingkasanJurnal | core/swing/jurnal/ringkasan_jurnal.dart:15 |
| periksaJadwal | core/seluler/jadwal_ringkasan.dart:54 |
| KunciPengaturan | data/seluler/pengaturan_seluler.dart:18 |
| levelTerdekat | core/seluler/ringkasan_malam.dart:502 |
| jarakMendesak | features/seluler/data_analisa_hp.dart:245 |
| PanelMintaAnalisaHp | features/seluler/panel_minta_analisa_hp.dart:41 |
| KartuLaptopHp | features/seluler/kartu_laptop_hp.dart:71 |
| KartuKemajuanAnalisa | features/seluler/kemajuan_analisa_hp.dart:27 |
| PekerjaAntreanLaptop | features/swing/analisa_b/pekerja_antrean_laptop.dart:42 |
| TahapAnalisaB | features/swing/analisa_b/keadaan_analisa_b.dart:16 |
| TahapLaptop | data/models/permintaan_laptop.dart:23 |
| KeadaanChat, ChatNotifier | features/chat/chat_notifier.dart:44, 102 |
| uraiJawaban | core/chat/format_jawaban.dart:42 |
| tandaiAngka | core/chat/teks_tampilan_chat.dart:85 |
| olahGambarChat | data/chat/olah_gambar_chat.dart:36 |
| terimaDariHpProvider | data/analisa_b/pengaturan_claude.dart:167 |
| akhiriSesiData | features/seluler/kontrol_cache.dart:107 |

Enam `showModalBottomSheet` (LB1): `lembar_analisa_hp.dart:25`, `lembar_broker_hp.dart:29`, `lembar_cari.dart:36`, `lembar_istilah.dart:18`, `lembar_minta_analisa_hp.dart:34`, `riwayat_jurnal_hp.dart:326`.

## 6. Jawaban

### a. `StatefulShellRoute` (go_router 18.1.4)

Konstruktor biasa meminta `required this.navigatorContainerBuilder` (`lib/src/route.dart:944-955`). Tandanya (`route.dart:1257-1262`):

```dart
Widget Function(BuildContext context, StatefulNavigationShell navigationShell, List<Widget> children)
```

App sekarang memakai `StatefulShellRoute.indexedStack` di `router_seluler.dart:38`.

### b. Isyarat kembali

- SDK terpasang (`flutter/lib/src/widgets/binding.dart:124-154`, `WidgetsBindingObserver`): `bool handleStartBackGesture(PredictiveBackEvent)`, `void handleUpdateBackGestureProgress(PredictiveBackEvent)`, `void handleCommitBackGesture()`, `void handleCancelBackGesture()`.
- `targetSdk` = `flutter.targetSdkVersion` = 36. `AndroidManifest.xml` **belum** punya `android:enableOnBackInvokedCallback`.
- Dokumen Flutter (docs.flutter.dev, predictive back) meminta `android:enableOnBackInvokedCallback="true"` untuk Android 13 ke atas; animasi bawaan sejak Android 14. Halaman Android tidak menyebut aturan per targetSdk. **Saran: tambahkan di G6.**
- `KerangkaSeluler` sudah memakai `PopScope(canPop: shell.currentIndex == 0)` (`kerangka_seluler.dart:187`), jadi di tab Detail framework yang menangani kembali. Mundur KM5 harus digabung dengan `PopScope` ini.
- PERLU DICEK di HP: kemajuan isyarat benar-benar sampai ke pengamat.

### c. `motor` 2.0.0

`flutter pub add motor:2.0.0 --dry-run` berhasil (2 paket akan berubah; `motor` bergantung pada `fixed_ticker`). Syarat Dart >= 3.5, Flutter >= 3.32. Semua API di GD1 ada di sumbernya: `SingleMotionController(motion:, vsync:, initialValue:)`, `animateTo(target, from:, withVelocity:)`, `velocity`, `isAnimating`, `motion`, `Motion.instant`, `SingleMotionBuilder`, `MotionBuilder`, `CupertinoMotion(duration:, bounce:)`. Belum dicoba dalam build app.

### d. Angka 2% "mendekati level" (JR8)

Server (`zyStock-machine-learning/sql/012`, baris 214-220): jarak terkecil ke zona atas atau bawah (menunggu entry), atau ke SL dan target berikutnya (sesudah entry), dibagi harga tutup, `<= 0.02`. `levelTerdekat` di HP memakai level yang sama.

| Tempat (`lib/`) | Bentuk |
|---|---|
| features/seluler/data_analisa_hp.dart:98-113 | penanda server |
| features/seluler/komponen_analisa_hp.dart:175-198 (`TandaMendekati`) | penanda server |
| features/seluler/layar_analisa_seluler.dart:520, 526 | teks "2% atau kurang" |
| features/seluler/layar_analisa_seluler.dart:789 | penanda server |
| features/seluler/tangga_level_hp.dart:71-83 | penanda server. **Tidak ada di daftar JR8** |
| features/seluler/lembar_analisa_hp.dart:162 | teks |
| features/seluler/layar_ringkasan.dart:141 | teks |
| features/seluler/layar_pengaturan.dart:209 | teks |
| data/seluler/pemeriksa_malam.dart:351, 376 | penanda server |
| core/seluler/ringkasan_malam.dart:586-590 (komentar baris 2) | penanda server |

Untuk G11: pembandingan di Dart perlu toleransi (mis. `+ 1e-9`), karena server memakai `numeric`. Harga tutup app bisa lebih baru daripada yang dipakai server saat evaluasi 21.30.

### e. Warna kunyit

**Berubah:**

| Tempat (`features/seluler/`) | Aturan |
|---|---|
| pelukis_candle.dart:227-240 (garis dan label MA50; dipakai chart Detail, layar penuh, dan Rincian) | TT4 |
| kartu_chart.dart:321 (legenda MA50) | TT4 |
| grafik_teknikal_hp.dart (MA50 di Teknikal saham) | TT4. Warnanya datang dari `adaptor_grafik.dart:130` (`WarnaContoh.warn`) yang **dipakai bersama desktop**, jadi pemetaannya harus di sisi HP |
| layar_detail_seluler.dart:793, 822 (`StripSwing`) | TT5 |

**Tetap:** badge dock dan titik lonceng; tag dan kartu "Perlu keputusan" (analisa, rincian, lembar, ringkasan, watchlist); status basi dan sebagian; spanduk offline; peringatan cek angka, hari janggal, dan sampel kecil; "Mendekati level" (artboard 20 dan 21); garis Ritel dan tag RITEL; sinyal MACD dan %D (juga di Teknikal saham); Pantau (warna paket Jenuh bawah); permintaan ditolak atau kedaluwarsa; baterai dibatasi dan "Notifikasi mati"; pesan galat dan batas pilihan broker; peringatan IHSG lemah.

**PERLU DICEK (tidak disebut TT4 sampai TT6):**

- Garis rata-rata volume 20 bar (`grafik_teknikal_hp.dart:319` dan `adaptor_grafik.dart:244`).
- Garis tengah Bollinger di Teknikal saham (`adaptor_grafik.dart:136`).
- Kartu utama Ringkasan malam (`layar_ringkasan.dart:233`) selalu kunyit, juga saat tidak ada yang perlu dilihat.

Usulan saya: dua garis pertama jadi putih redup; kartu ringkasan netral bila jumlahnya 0.

### f. Chat desktop bersamaan dengan analisa B (CP6)

**Bisa bersamaan.** Chat memakai `penjalanChatProvider` (`chat_notifier.dart:490`), analisa B memakai `penjalanClaudeProvider`; masing-masing satu proses dan tidak saling mengunci. `ChatNotifier.kirim` hanya menolak bila `kodeMenjawab` terisi (`chat_notifier.dart:158`). Pekerja HP mengikuti aturan yang sama.

### g. Pil "Kembali ke atas" (DK7)

**Belum ada.** Yang ada hanya `gulirKeAtas` lewat ketuk tab aktif. G4 membuatnya.

## 7. Berkas per tahap (perkiraan, di `lib/`)

| Tahap | Berkas yang disentuh atau dibuat |
|---|---|
| G1 | pubspec.yaml; ui/tema_seluler/gerak_seluler.dart (baru), warna_seluler.dart; data/seluler/pengaturan_seluler.dart; features/seluler/layar_pengaturan.dart |
| G2 | pelukis_candle, kartu_chart, grafik_teknikal_hp, layar_detail_seluler (StripSwing) |
| G3 | pembantu lembar (baru) dan keenam lembar di atas; pesan bawah (baru) |
| G4 | dock_seluler, kerangka_seluler, halaman_tab, gulir_tab |
| G5 | core/seluler/judul_menyusut.dart (baru); layar_detail_seluler, navigasi_detail |
| G6 | core/seluler/mekar.dart (baru); router_seluler, kerangka_seluler, panel_saring_ihsg, panel_watchlist_ihsg, layar_peta_panas, lembar_intip; detail_navigasi; AndroidManifest.xml |
| G7 | lembar_intip |
| G8 | kartu_chart, grafik_candle, pelukis_candle |
| G9 | core/seluler/susunan_ihsg; dua kartu IHSG baru; provider rekap |
| G10 | ringkasan_jurnal_hp; donat (baru) |
| G11 | core/seluler/jadwal_ringkasan, ringkasan_malam; data/seluler/pemeriksa_malam, pengaturan_seluler; layar_pengaturan, layar_ringkasan, data_analisa_hp, komponen_analisa_hp, tangga_level_hp, lembar_analisa_hp, layar_analisa_seluler |
| G12, G13 | panel_minta_analisa_hp, kartu_laptop_hp, kemajuan_analisa_hp; features/swing/analisa_b/pekerja_antrean_laptop (desktop, AL7) |
| G14, G15 | lapisan terbang dan geser baris (baru); layar_analisa_seluler, dock_seluler |
| C1, C2 | data/repositories/chat_hp_repository.dart, features/chat_hp/ (baru); features/chat/chat_notifier; test/kebijakan |
| C3 sampai C5 | layar chat HP (baru); dock_seluler; kontrol_cache |

## Beda dari dokumen

1. JR8 tidak menyebut `tangga_level_hp.dart`, padahal memakai penanda 2%.
2. Artboard 17 menulis MA20 kuning dan MA50 lavender. App sekarang kebalikannya. TT4 yang dipakai: MA20 lavender, MA50 putih putus-putus.
3. `docs/versi.md` masih menulis platform 37 belum terpasang. Sudah terpasang; APK rilis bisa dibuat.

## Menunggu Ikhsan

- Tahap C butuh persetujuan `sql/026_chat_hp.sql` dan teks CLAUDE.md di rangkuman bagian 5. C5 butuh `sql/027`.
- Tiga PERLU DICEK warna di bagian e.
