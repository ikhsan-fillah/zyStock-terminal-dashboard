# Laporan tahap G2: MA50 putih dan kartu swing netral (26 Des 2026)

## Selesai

| Hal | Tempat (`lib/`) |
|---|---|
| Garis, label, dan legenda MA50 putih putus-putus (6, 5): chart Detail, layar penuh, Rincian, IHSG | features/seluler/pelukis_candle.dart, kartu_chart.dart |
| MA50 di kartu Teknikal saham putih putus-putus (6, 5). Pemetaannya di sisi HP; adaptor desktop tidak diubah | features/seluler/grafik_teknikal_hp.dart |
| Pola putus melekat pada data, tidak merayap saat chart digeser. Nilai null memutus garis | core/seluler/garis_putus.dart (baru) |
| `StripSwing` jadi kartu netral dengan tombol panah; tag "Baru" lavender, tag "Perlu keputusan" kunyit hanya bila perlu | features/seluler/layar_detail_seluler.dart |
| Ikon `buka` | ui/tema_seluler/ikon_seluler.dart |

## Hasil pemeriksaan

| Hal | Hasil |
|---|---|
| Tes baru | 14 lulus (dilihat gagal dulu) |
| `test/kebijakan`, `test/features/seluler`, `test/core/seluler`, golden HP | 879 tes; yang gagal hanya 9 golden yang memang berubah |
| Golden diperbarui | 9: `seluler_chart_844`, `chart_swing_844`, `detail_390`, `rincian_390`, `teknikal_390`, `ukuran_detail` (empat). Sesudah diperbarui, tiga berkas tes golden itu lulus |
| `flutter analyze`, tes penuh | Tidak dijalankan (dijeda, kira-kira tiap 5 tahap) |

Golden berselisih sampai 21% karena kartu swing sedikit lebih tinggi, sehingga isi di bawahnya bergeser.

## Beda dari gambar

- 13-Detail tidak menggambar tag "Perlu keputusan". Ditambahkan menurut TT5.
- Bila analisa perlu keputusan dan tidak ada jarak ke level, baris "Perlu keputusan" tidak ditulis lagi karena sudah jadi tag.
- Kanvas memakai putus 5, 4. Yang dipakai 6, 5 (batasan TT4).

## PERLU DICEK

- Masih kunyit dan tidak diatur TT4 sampai TT6: garis tengah Bollinger dan rata-rata volume 20 bar di Teknikal saham.
- `ikon_seluler.dart` di repo punya satu karakter CR liar, sehingga git memperlakukannya sebagai bukan teks. `dart format` pada berkas itu membuat seluruh isinya tampak berubah. Bentuk aslinya saya pertahankan.
- Belum dilihat di HP sungguhan.
