# Hasil uji Z1 (31 Des 2026)

Analyze pertama: 12 error kompilasi (impor dan tipe), dibetulkan dulu; sesudahnya 0 error, 10 warning.

| Folder | Lulus | Gagal | Dilewati |
|---|---|---|---|
| test/kebijakan | 66 | 0 | 0 |
| test/core | 1527 | 5 | 0 |
| test/data | 397 | 0 | 0 |
| test/features/seluler | 834 | 71 | 0 |
| test/features/ihsg | 56 | 1 | 0 |
| test/features/berita | 64 | 0 | 0 |
| test/features/buy_sell | 28 | 0 | 0 |
| test/features/chat | 96 | 0 | 0 |
| test/features/chat_hp | 32 | 0 | 0 |
| test/features/detail | 269 | 0 | 0 |
| test/features/fundamental | 59 | 0 | 0 |
| test/features/ml_kalibrasi | 21 | 0 | 0 |
| test/features/orbit | 59 | 0 | 0 |
| test/features/shell | 127 | 0 | 0 |
| test/features/swing | 282 | 0 | 0 |
| test/features/teknikal | 215 | 0 | 0 |
| test/features/teknikal_saham | 203 | 0 | 0 |
| test/features/utama | 170 | 0 | 0 |
| test/features/watchlist | 38 | 0 | 0 |
| test/ui | 51 | 0 | 0 |
| test/desain | 197 | 0 | 13 |
| test/golden | 27 | 16 | 0 |
| test/app_smoke_test.dart | 2 | 0 | 0 |

Jumlah: 4.820 lulus, 93 gagal, 13 dilewati.

Pesan diambil otomatis dari keluaran; untuk golden, nama berkas gambarnya bisa bergeser satu baris. Sebab dan kelompok masih dugaan.

| No | Tes | Pesan singkat | Sebab (dugaan) | Kelompok |
|---|---|---|---|---|
| 1 | core/seluler/notifikasi_bursa_test.dart: satu hari sama dengan harapan_notifikasi.json | Expected: ['▼ 15 turun 3% ke atas, 5 lewat 5%', 'ARCI −6,8%, PACK −6,6%, ELTY −6,2%'] Actual: ['▼ 15 turun 3% ke atas, 5 | pembulatan satu desimal | A |
| 2 | core/seluler/susunan_ihsg_test.dart: SusunanIhsg pindah mengubah urutan dan tidak mengubah pilihan tampil | Expected: KartuTabIhsg:<KartuTabIhsg.petaPanas> Actual: KartuTabIhsg:<KartuTabIhsg.watchlist> | kartu Petak sinyal baru (M3) | B |
| 3 | core/seluler/susunan_ihsg_test.dart: SusunanIhsg tidak ada kartu yang bisa melewati IHSG ke atas | Expected: KartuTabIhsg:<KartuTabIhsg.teknikal> Actual: KartuTabIhsg:<KartuTabIhsg.saring> | kartu Petak sinyal baru (M3) | B |
| 4 | core/seluler/susunan_ihsg_test.dart: SusunanIhsg indeks di luar rentang diabaikan atau dijepit | Expected: KartuTabIhsg:<KartuTabIhsg.watchlist> Actual: KartuTabIhsg:<KartuTabIhsg.petakSinyal> | kartu Petak sinyal baru (M3) | B |
| 5 | core/seluler/susunan_ihsg_test.dart: SusunanIhsg kartu baru yang belum ada di simpanan muncul di posisi bawaan | Expected: KartuTabIhsg:<KartuTabIhsg.berita> Actual: KartuTabIhsg:<KartuTabIhsg.petakSinyal> | kartu Petak sinyal baru (M3) | B |
| 6 | features/ihsg/pemindai_watchlist_test.dart: WL12, WL14. ★ hanya berarti Watchlist tidak ada ★ di lib/ di luar panel saham Detail dan BUY SELL | Expected: empty Actual: [ | tanda ★ di luar berkas yang diizinkan | A |
| 7 | features/seluler/analisa_selesai_test.dart: hasil: perbandingan, catatan, "Baru", skala 2.0 | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "Saham pilihan | belum diperiksa | A/B |
| 8 | features/seluler/atur_ihsg_test.dart: keterangan hidup: data belum terbaca memakai teks statis | Expected: an object with length of <11> Actual: [ | kartu Petak sinyal baru (M3) | B |
| 9 | features/seluler/atur_ihsg_test.dart: susunKartuTabIhsg bawaan: semua bagian, hero dulu, swing dan ML sebaris | Expected: an object with length of <11> Actual: [ | kartu Petak sinyal baru (M3) | B |
| 10 | features/seluler/atur_ihsg_test.dart: susunKartuTabIhsg kartu tersembunyi tidak dibangun | Expected: an object with length of <10> Actual: [ | kartu Petak sinyal baru (M3) | B |
| 11 | features/seluler/big_ritel_seluler_test.dart: HB1: Broker flow sebelum Net per hari | TestFailure Expected: null Actual: FlutterError:<A RenderFlex overflowed by 57 pixels on the right.> | satu baris meluap 57 px (penyebab bersama) | A |
| 12 | features/seluler/berita_seluler_test.dart: layar berita muat di 360 dp, teks 2.0x | assertion A RenderFlex overflowed by 57 pixels on the right. | satu baris meluap 57 px (penyebab bersama) | A |
| 13 | features/seluler/big_ritel_seluler_test.dart: 360 px dan teks 200% tanpa overflow, angka tetap utuh | assertion Looking up a deactivated widget's ancestor is unsafe. At this point the state of the widget's element tree is  | belum diperiksa | A/B |
| 14 | features/seluler/broker_seluler_test.dart: lima status broker, teks sampai 2,0 tanpa potongan | TestFailure Expected: null Actual: FlutterError:<A RenderFlex overflowed by 57 pixels on the right.> | satu baris meluap 57 px (penyebab bersama) | A |
| 15 | features/seluler/detail_seluler_test.dart: muat bertahap: 250 lalu 500, tidak beruntun | TestFailure Expected: <500> Actual: <null> | belum diperiksa | A/B |
| 16 | features/seluler/detail_seluler_test.dart: semua indikator menyala tanpa overflow | - | belum diperiksa | A/B |
| 17 | features/seluler/detail_seluler_test.dart: layar penuh: miring dan tegak tanpa overflow | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "Watchlist say | belum diperiksa | A/B |
| 18 | features/seluler/halaman_malas_test.dart: watchlist 60 saham: hanya kartu yang terlihat dibangun | TestFailure Expected: null Actual: FlutterError:<A RenderFlex overflowed by 57 pixels on the right.> | satu baris meluap 57 px (penyebab bersama) | A |
| 19 | features/seluler/flow_seluler_test.dart: muat di 360 dp, teks 2.0x | - | belum diperiksa | A/B |
| 20 | features/seluler/jenuh_pil_seluler_test.dart: hanya server: pil dan garis dari daftar harian | TestFailure Expected: not contains <1300> Actual: [250, 1300, 120] | belum diperiksa | A/B |
| 21 | features/seluler/jenuh_detail_seluler_test.dart: bar panjang tidak diminta sebelum bagian dipilih | TestFailure Expected: not contains <1300> Actual: [250, 1300, 120] | belum diperiksa | A/B |
| 22 | features/seluler/jenuh_detail_seluler_test.dart: dimatikan: tidak dihitung dan tidak diunduh | TestFailure Expected: null Actual: FlutterError:<A RenderFlex overflowed by 57 pixels on the right.> | satu baris meluap 57 px (penyebab bersama) | A |
| 23 | features/seluler/jenuh_detail_seluler_test.dart: 360 px teks 2.0x tanpa overflow | - | belum diperiksa | A/B |
| 24 | features/seluler/mekar_hp_test.dart: isyarat Android: Detail ikut bergeser, batal kembali utuh (KM6) | StateError Bad state: No element | belum diperiksa | A/B |
| 25 | features/seluler/mekar_hp_test.dart: isyarat Android selesai: mundur ke IHSG (KM6) | StateError Bad state: No element | belum diperiksa | A/B |
| 26 | features/seluler/mekar_hp_test.dart: isyarat dari tombol navigasi: mundur biasa (KM6) | StateError Bad state: No element | belum diperiksa | A/B |
| 27 | features/seluler/mekar_hp_test.dart: tepi kiri: batal di 32%, jadi di 34% (KM5) | StateError Bad state: No element | belum diperiksa | A/B |
| 28 | features/seluler/mekar_hp_test.dart: seret tepi yang dibatalkan sistem tidak mundur | StateError Bad state: No element | belum diperiksa | A/B |
| 29 | features/seluler/mekar_hp_test.dart: tepi kiri tidak aktif bila Detail dibuka dari dock (KM5) | StateError Bad state: No element | belum diperiksa | A/B |
| 30 | features/seluler/mekar_hp_test.dart: ketuk kartu: Detail mekar di atas IHSG, kartu asal disembunyikan, lalu IHSG berhenti digambar (KM1, KM2) | StateError Bad state: No element | belum diperiksa | A/B |
| 31 | features/seluler/mekar_hp_test.dart: tombol Kembali: mundur ke IHSG dan kartu asal muncul lagi (KM4) | StateError Bad state: No element | belum diperiksa | A/B |
| 32 | features/seluler/mekar_hp_test.dart: Kembali di kepala kecil sesudah digulir juga mundur | StateError Bad state: No element | belum diperiksa | A/B |
| 33 | features/seluler/mekar_hp_test.dart: tombol kembali Android menjalankan mundur yang sama | StateError Bad state: No element | belum diperiksa | A/B |
| 34 | features/seluler/mekar_hp_test.dart: kembali lewat dock: kartu asal terlihat | StateError Bad state: No element | belum diperiksa | A/B |
| 35 | features/seluler/mekar_hp_test.dart: dock di tengah mekar: tidak ada yang tertinggal | StateError Bad state: No element | belum diperiksa | A/B |
| 36 | features/seluler/mekar_hp_test.dart: ketuk dua kartu cepat hanya membuka yang pertama (KM7) | TestFailure Expected: null Actual: FlutterError:<A RenderFlex overflowed by 5.2 pixels on the right.> | belum diperiksa | A/B |
| 37 | features/seluler/minta_analisa_test.dart: kartu kemajuan tanpa overflow pada teks 200% | StateError Bad state: No element | belum diperiksa | A/B |
| 38 | features/seluler/mekar_hp_test.dart: Detail dibuka dari dock tidak punya mundur (KM5) | StateError Bad state: No element | belum diperiksa | A/B |
| 39 | features/seluler/mekar_hp_test.dart: mekar dari Saring saham, mundur kembali ke halaman itu (KM1) | StateError Bad state: No element | belum diperiksa | A/B |
| 40 | features/seluler/mekar_hp_test.dart: mekar dari Peta panas, mundur kembali ke halaman itu (KM1) | StateError Bad state: No element | belum diperiksa | A/B |
| 41 | features/seluler/mekar_hp_test.dart: mekar dari Intip; kartunya sudah hilang, jadi mundur ke tengah bawah (KM1, KM4) | StateError Bad state: No element | belum diperiksa | A/B |
| 42 | features/seluler/mekar_hp_test.dart: versi diam: langsung pindah tanpa bayangan (GD6) | TestFailure Expected: exactly one matching candidate Actual: _TypeWidgetFinder:<Found 0 widgets with type "SinyalMlHp":  | belum diperiksa | A/B |
| 43 | features/seluler/navigasi_detail_test.dart: chip lompat bagian ketuk chip menggulir ke bagian itu dan chip menyala | assertion The finder "Found 0 widgets with type "KartuChart": []" (used in a call to "getTopLeft()") could not find any  | belum diperiksa | A/B |
| 44 | features/seluler/navigasi_detail_test.dart: chip lompat bagian lompat ke bagian di atas dari bawah | TestFailure Expected: null Actual: FlutterError:<A RenderFlex overflowed by 57 pixels on the right.> | satu baris meluap 57 px (penyebab bersama) | A |
| 45 | features/seluler/navigasi_detail_test.dart: bilah menempel teks 2.0x: bilah tidak terpotong | - | belum diperiksa | A/B |
| 46 | features/seluler/peta_panas_test.dart: layar lengkap hero menghitung naik, datar, turun | assertion The finder "Found 0 widgets with text "Watchlist saya": []" (used in a call to "tap()") could not find any mat | belum diperiksa | A/B |
| 47 | features/seluler/peta_panas_test.dart: layar lengkap filter Watchlist saya dan Saham B | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "LAYAR DETAIL" | belum diperiksa | A/B |
| 48 | features/seluler/peta_panas_test.dart: layar lengkap ketuk kotak memilih saham dan membuka Detail | TestFailure Expected: 'GOTO' | belum diperiksa | A/B |
| 49 | features/seluler/peta_panas_test.dart: pilihan saham dicatat saat kotak diketuk | TestFailure Expected: 'GOTO' Actual: '^JKSE' | belum diperiksa | A/B |
| 50 | features/seluler/pintasan_test.dart: kanal notifikasi tidak mematikan badge ikon app | TestFailure Expected: exactly one matching candidate Actual: _ElementPredicateWidgetFinder:<Found 0 widgets with a seman | belum diperiksa | A/B |
| 51 | features/seluler/riwayat_cari_lembar_test.dart: kolom kosong: chip Watchlist saya lalu Terakhir dibuka | assertion The finder "Found 0 widgets with a semantics label named "Buka DOOH": []" (used in a call to "tap()") could no | belum diperiksa | A/B |
| 52 | features/seluler/riwayat_cari_lembar_test.dart: ketuk chip memilih saham dan mencatatnya di riwayat | TestFailure Expected: exactly one matching candidate Actual: _ElementPredicateWidgetFinder:<Found 0 widgets with a seman | belum diperiksa | A/B |
| 53 | features/seluler/riwayat_cari_lembar_test.dart: Hapus riwayat mengosongkan riwayat, chip tetap ada | - | belum diperiksa | A/B |
| 54 | features/seluler/susur_hp_test.dart: SC1, SC2: seret mendatar = susur; harga dan tanggal mengikuti | TestFailure Expected: <190> Actual: <1240> | belum diperiksa | A/B |
| 55 | features/seluler/susur_hp_test.dart: SC2: ujung kiri dan kanan jendela | TestFailure Expected: '17 Nov 2026, tutup 2.060' Actual: '' | belum diperiksa | A/B |
| 56 | features/seluler/susur_hp_test.dart: SC6: pembaca layar pindah bar dengan naik dan turun | - | belum diperiksa | A/B |
| 57 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh digulir sampai bawah 360x800 skala 1.0 | StateError Bad state: No element | belum diperiksa | A/B |
| 58 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh digulir sampai bawah 360x800 skala 1.3 | TestFailure Expected: exactly one matching candidate Actual: _TypeWidgetFinder:<Found 0 widgets with type "TeknikalSaham | belum diperiksa | A/B |
| 59 | features/seluler/teknikal_seluler_test.dart: pilih Teknikal saham: ubin, kartu, penjelasan, tanpa broker | StateError Bad state: No element | belum diperiksa | A/B |
| 60 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh digulir sampai bawah 360x800 skala 2.0 | StateError Bad state: No element | belum diperiksa | A/B |
| 61 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh digulir sampai bawah 412x915 skala 1.0 | StateError Bad state: No element | belum diperiksa | A/B |
| 62 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh digulir sampai bawah 412x915 skala 1.3 | TestFailure Expected: exactly one matching candidate Actual: _DescendantWidgetFinder:<Found 0 widgets with widget matchi | belum diperiksa | A/B |
| 63 | features/seluler/teknikal_seluler_test.dart: lima status | StateError Bad state: No element | belum diperiksa | A/B |
| 64 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh digulir sampai bawah 412x915 skala 2.0 | StateError Bad state: No element | belum diperiksa | A/B |
| 65 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh ketuk kartu saham membuka Detail saham itu | StateError Bad state: No element | belum diperiksa | A/B |
| 66 | features/seluler/tab_ihsg_seluler_test.dart: layar utuh tanpa jaringan, watchlist tetap tampil dari cache | TestFailure Expected: null Actual: FlutterError:<A RenderFlex overflowed by 57 pixels on the right.> | satu baris meluap 57 px (penyebab bersama) | A |
| 67 | features/seluler/teknikal_seluler_test.dart: teks sampai 2,0 tanpa potongan, semua kartu dibuka | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "3 saham pilih | belum diperiksa | A/B |
| 68 | features/seluler/watchlist_broker_collect_test.dart: jumlah ganjil: label N dan keterangan di sel terakhir | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "2 saham pilih | belum diperiksa | A/B |
| 69 | features/seluler/watchlist_broker_collect_test.dart: jumlah genap: tanpa keterangan | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "Watchlist say | belum diperiksa | A/B |
| 70 | features/seluler/watchlist_broker_collect_test.dart: kosong: teks penjelas, bukan bagian hilang | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "Watchlist mas | belum diperiksa | A/B |
| 71 | features/seluler/watchlist_kosong_test.dart: tampil di atas Peta panas, tanpa tombol tambah atau hapus | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "Watchlist say | belum diperiksa | A/B |
| 72 | features/seluler/watchlist_kosong_test.dart: tidak tampil bila sudah ada saham berbintang | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "Watchlist say | belum diperiksa | A/B |
| 73 | features/seluler/watchlist_kosong_test.dart: Buka Cari: lembar Cari, memilih saham membuka Detail | StateError Bad state: No element | belum diperiksa | A/B |
| 74 | features/seluler/watchlist_kosong_test.dart: Buka Cari lalu ditutup: tetap di IHSG | StateError Bad state: No element | belum diperiksa | A/B |
| 75 | features/seluler/watchlist_kosong_test.dart: lembar ditutup saat kode masih diperiksa: jawaban telat diabaikan | StateError Bad state: No element | belum diperiksa | A/B |
| 76 | features/seluler/watchlist_kosong_test.dart: Buka Peta panas: ke halaman peta | StateError Bad state: No element | belum diperiksa | A/B |
| 77 | features/seluler/watchlist_kosong_test.dart: muat di 360 dp, teks 2x | TestFailure Expected: exactly one matching candidate Actual: _TextWidgetFinder:<Found 0 widgets with text "Watchlist mas | belum diperiksa | A/B |
| 78 | golden/golden_seluler_ihsg_test.dart: golden tab IHSG HP halaman penuh | assertion Golden "goldens/seluler_rincian_390.png": Pixel test failed, 28.86%, 393932px diff detected. Failure feedback  | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 79 | golden/golden_seluler_analisa_test.dart: golden Rincian analisa HP | assertion Golden "goldens/seluler_chart_swing_844.png": Pixel test failed, 29.39%, 96741px diff detected. Failure feedba | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 80 | golden/golden_seluler_analisa_test.dart: golden chart swing layar penuh dari Rincian | assertion Golden "goldens/seluler_teknikal_390.png": Pixel test failed, 41.80%, 1288003px diff detected. Failure feedbac | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 81 | golden/golden_seluler_ihsg_test.dart: golden Teknikal saham HP | TestFailure Expected: null Actual: FlutterError:<Golden "goldens/seluler_ukuran_ihsg_360_100.png": Pixel test failed, 18 | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 82 | golden/golden_seluler_ukuran_test.dart: tiga tab 360_100 tanpa overflow | TestFailure Expected: null Actual: FlutterError:<Golden "goldens/seluler_ukuran_ihsg_360_130.png": Pixel test failed, 16 | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 83 | golden/golden_seluler_ukuran_test.dart: tiga tab 360_130 tanpa overflow | assertion Golden "goldens/seluler_detail_390.png": Pixel test failed, 47.24%, 994793px diff detected. Failure feedback c | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 84 | golden/golden_seluler_ihsg_test.dart: golden tab Detail HP | TestFailure Expected: null Actual: FlutterError:<Golden "goldens/seluler_ukuran_detail_360_200.png": Pixel test failed, | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 85 | golden/golden_seluler_ukuran_test.dart: tiga tab 360_200 tanpa overflow | assertion Golden "goldens/seluler_cari_390.png": Pixel test failed, 29.45%, 96931px diff detected. Failure feedback can  | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 86 | golden/golden_seluler_ihsg_test.dart: golden lembar cari HP | TestFailure Expected: null Actual: FlutterError:<Golden "goldens/seluler_ukuran_ihsg_412_100.png": Pixel test failed, 27 | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 87 | golden/golden_seluler_ukuran_test.dart: tiga tab 412_100 tanpa overflow | assertion Golden "goldens/seluler_chart_844.png": Pixel test failed, 27.30%, 89852px diff detected. Failure feedback can | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 88 | golden/golden_seluler_ihsg_test.dart: golden chart layar penuh HP | TestFailure Expected: null Actual: FlutterError:<Golden "goldens/seluler_ukuran_ihsg_412_130.png": Pixel test failed, 21 | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 89 | golden/golden_seluler_ukuran_test.dart: tiga tab 412_130 tanpa overflow | TestFailure Expected: null Actual: FlutterError:<Golden "goldens/seluler_ukuran_ihsg_412_200.png": Pixel test failed, 7. | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 90 | golden/golden_seluler_ukuran_test.dart: tiga tab 412_200 tanpa overflow | assertion Golden "goldens/seluler_pilih_broker_390.png": Pixel test failed, 24.08%, 79271px diff detected. Failure feedb | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 91 | golden/golden_seluler_ihsg_test.dart: golden Tambah broker HP | assertion Golden "goldens/seluler_pilih_broker_390.png": Pixel test failed, 24.08%, 79271px diff detected. Failure feedb | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 92 | golden/golden_seluler_ihsg_test.dart: golden Berita saham HP | StateError Bad state: No element | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |
| 93 | golden/golden_seluler_ihsg_test.dart: chip "Latest" tidak patah di 360 dp, teks 1.3x | StateError Bad state: No element | tampilan HP berubah; diperiksa satu per satu di Z2 | B? |

# Hasil Z2 (31 Des 2026)

`flutter analyze`: bersih. `flutter test` penuh: 4.912 lulus, 1 gagal, 13 dilewati.

## Satu tes yang sengaja dibiarkan gagal
`notifikasi_bursa_test`, "satu hari sama dengan harapan_notifikasi.json": berkas harapan
menulis `ELTY −6,2%`, app menulis `ELTY −6,3%`. Nilainya tepat −6,25%: berkas dibuat dengan
pembulatan ke genap, app (semua layar, desktop juga) membulatkan menjauhi nol. Sudah dicek
dengan mengganti angka itu sementara: seluruh tes lulus, jadi hanya itu bedanya.
SELESAI 1 Jan 2027: Ikhsan menyetujui, angka di kedua berkas harapan diubah menjadi −6,3%.
Tes berkas itu dijalankan ulang: 9 lulus. Seluruh tes tidak dijalankan ulang.

## Cacat yang ditemukan tes dan dibetulkan
- Judul "Tanda BUY dan SELL" meluap 57 px pada 360 dp, teks 2.0x.
- Lompat chip di Detail berhenti di tengah bila tinggi halaman berubah sesudah lompat.
- "Lihat 9 kategori" tidak lagi menggulir ke Teknikal saham.
- Kata "Watchlist" patah di tengah pada segmen daftar, teks 2.0x (segmen kini tersusun ke bawah).
- Judul petak "Watchlist bergerak" menempel ke tanda ›.
- Layar Saham bergerak memakai ▲▼ (MU2); diganti ikon tren.
- Chart swing di Rincian ikut menggambar tanda BUY SELL; dimatikan di sana.

## Tes lama yang diubah karena perilakunya diganti batasan
Daftar saham bawaan Broker dan paling banyak 5 baris (MD1, MD8); petak baru di tab IHSG (MI4);
chart memakai riwayat panjang (MC4); layar penuh punya jendela sendiri (MC3); tombol indikator
sama dengan kartu (MC1); segmen daftar di Peta panas (MP3); ★ di BUY SELL HP (MU2); kanal
notifikasi keempat (MN). Data uji jenuh bawah diselaraskan `ref_date`-nya (SG4). Beberapa layar
uji ditinggikan karena Detail lebih panjang.

## Golden
Hanya golden HP yang diperbarui: cari, chart, chart swing, detail, ihsg, pilih broker, rincian,
teknikal, dan 11 gambar ukuran (tab IHSG dan Detail). Golden desktop
tidak berubah. Rincian berubah karena bawaan bidang Volume, Stoch RSI, MACD kini menyala.

## Beda dengan potongan (dilihat dari gambar data contoh)
- Daftar saham: layar penuh tanpa tag status; acuan berupa lembar dengan tag "Segar".
- Peta panas: chip saring dan urutan dua baris; acuan satu baris geser.
- Angka jumlah di segmen setebal namanya; acuan lebih kecil dan abu.
- Saring "Akum" menulis "Kosong" walau chip berangka 2: sama persis di `main`, bukan dari paket ini.
- Kartu potensi, Catatan maju, IHSG siang, dan Fundamental tidak dirender ulang di Z2
  (butuh data siang atau catatan contoh); periksa di HP.

## Belum diuji
Belum ada uji di HP sungguhan dan data live (Z3). Tinjauan akhir dilakukan penulisnya sendiri.

## Build
- Windows release: berhasil (`flutter build windows --dart-define-from-file=env/app.json`).
- APK debug arm64: berhasil, `build/app/outputs/flutter-apk/app-debug.apk` (151 MB, 31 Des 23.26).
  Percobaan pertama gagal (cache inkremental Kotlin, proyek di D: dan paket di C:); diulang dengan
  `--target-platform android-arm64 --android-project-arg=kotlin.incremental=false`. Penandatanganan
  tidak diubah (kunci debug).
