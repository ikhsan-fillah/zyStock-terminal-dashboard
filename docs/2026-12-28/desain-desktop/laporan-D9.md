# Laporan D9: Analisa swing, sub tab Analisa

Tanggal: 29 Desember 2026. Cabang `fitur/desain-desktop-20261228`. DD74 sampai DD79.

## Selesai

- Bilah sub tab 38 px: Analisa, Jurnal dan evaluasi, keterangan di kanan (DD74).
- Tiga kolom: Pilih saham 280 | panel analisa | kanan 340.
- Pilih saham (DD75): cari dan "Pilih", kotak "n analisa perlu keputusan", "Analisa naik tinggi", daftar saham yang pernah dianalisa (baris 40), lalu "Belum dianalisa (n)" sebagai kisi 3 kolom.
- `KartuAnalisaNaik` pindah ke kolom kiri; alur, dialog, dan batas sahamnya tidak diubah (DD76).
- Kepala panel tengah 47 px dengan "Salin permintaan" dan "Analisa dengan Claude"; tag MENUNGGU · MANUAL tetap muncul (DD77).
- Isi panel (DD78): baris status, enam sel rencana (keyakinan di bawah arah), chart 300 px, "Kenapa Claude memilih rencana ini", "Batal bila". Isian level tetap bisa diubah dan tidak disimpan.
- Kolom kanan (DD79): Data yang dipakai, Permintaan hari ini (bila ada), Hasil analisa selesai, Riwayat.

## Tabel cocok (1440×1170, zoom 100%)

| Panel | Kanvas (x, y, ukuran) | App | Hasil |
|---|---|---|---|
| Bilah sub tab | 6, 138, 1428×38 | sama | sama |
| Pilih saham | 6, 182, 280×954 | sama | sama |
| Panel analisa | 292, 182, 796×954 | x, y, lebar sama; tinggi mengikuti isi | sama |
| Data yang dipakai | 1094, 182, 340×190 | x, y, lebar sama; lebih tinggi | beda (lihat bawah) |
| Hasil analisa selesai | 1094, 378, 340×215,5 | x, lebar sama; turun mengikuti Data | beda (lihat bawah) |
| Riwayat | 1094, 599,5, 340×536,5 | x, lebar, tepi bawah sama | beda tinggi |

Diuji di `test/desain/swing_analisa_test.dart`, juga 1080×700, 1280×768, 1440×900, 1920×1080 tanpa overflow, dan alasan yang sangat panjang. Gambar: `hasil/D9/`.

## Beda dari kanvas, dengan alasan

- Data yang dipakai punya enam baris (app juga memakai Teknikal saham), jadi Hasil turun dan Riwayat lebih pendek.
- Hasil analisa selesai memuat peringatan jumlah sampel kecil bila n kecil (DD6).
- Judul kolom KODE/STATUS/TANGGAL di daftar dihapus sesuai kanvas 07.
- Keterangan umur tetap "hari bursa lalu" (kanvas menulis "hari lalu"), karena app menghitung hari bursa.

## Tidak dikerjakan

- Keadaan "belum ada analisa" susunan 07c dan keadaan analisa laptop: tahap D10.

## Tes

- Baru: `test/desain/swing_analisa_test.dart`.
- Diperbarui mengikuti susunan baru: `layar_swing_test`, `status_swing_test`, `keputusan_claude_test`, `perbaikan_tinjau_b5_test`, `tampilan_analisa_b_test`.
- Tes folder swing, shell, detail, watchlist, chat, desain, golden, dan smoke: 972 lulus, 13 dilewati. Golden tidak diubah. `flutter analyze` bersih.

## PERLU DICEK

1. DD77 mengembalikan "Salin permintaan" ke kepala panel (membalik perubahan 17 Des 2026).
2. DD75: tombol "Keputusan Claude" tidak tampil bila jumlah perlu keputusan 0.
3. USULAN: panel "Permintaan hari ini" disembunyikan bila hari ini 0 permintaan.
4. USULAN: Riwayat mengisi sisa kolom bila tinggi ≥ 880; di bawahnya tingginya 320 dan kolom digulir.
5. Legenda donat memakai nama kanvas "TP 1" dan "Kena stop loss" (dulu "TP1 tercapai" dan "Cut loss"); persentase tetap ditulis kecil.
6. USULAN: tag USULAN tetap di samping "Buka jurnal".
7. Tag alasan menjadi "Konteks" bila tidak ada argumen broker.
8. Temuan lama, belum diubah: daftar saham menulis "BELUM" bila status swing gagal dibaca; menurut aturan d seharusnya "-".
