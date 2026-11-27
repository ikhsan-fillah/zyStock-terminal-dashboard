# Prompt ukuran grafik tab Teknikal sesuai desain (27 Nov 2026)

Cara pakai: buka terminal di `D:\PROJECT\zystock\zyStock-terminal-dashboard`, jalankan `claude`, lalu tempel blok di bawah. Jalankan ini dulu (tk12), baru `prompt-crosshair.md` (tk13).

Acuan desain: kanvas artboard 7b, 7c, 7d, dan 7e (keempatnya sekarang sama isinya). Angka di bawah diambil dari generator kanvas, jadi app yang mengikuti angka ini akan sama besar dengan desain.

---

```
Revisi tab Teknikal: candle, volume, Stoch RSI, dan MACD dibuat sebesar desain kanvas (permintaan Ikhsan 27 Nov 2026). Sekarang grafik di app lebih kecil dari artboard. Lanjutkan di cabang fitur/tab-teknikal.

BACA DULU:
1. CLAUDE.md
2. docs/teknikal-edukasi/rangkuman-desain-tab-teknikal-2026-11-27.md, bagian 8 (riwayat 27 Nov 09.40 sampai 10.45)
3. docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md, bagian 1 (field garisLevel.sisiLabel), 4.2 dan 4.3 (ukuran dan padding), 4.4 (sisi label)

PENYEBAB GRAFIK APP LEBIH KECIL (sudah dicek dari kode tk11):
a. UkuranGrafik (lib/features/teknikal/painter_kartu.dart) memasukkan volume ke dalam tinggiHarga. Akibatnya area candle Chart cuma 150 − 36 − 4 = 110 px, padahal desain 170 px. Stoch RSI 150 − 30 − 4 = 116 px, desain 170. MACD 120, desain 160.
b. Padding harga MACD di app 6%, desain 3%.
c. Aset JSON masih yang lama (Chart 100 bar, Stoch RSI 120, MACD 110). Desain memakai 60, 80, dan 60 bar, jadi tiap candle lebih lebar. Rentang harga tiap pola Chart juga sudah disamakan sekitar 15%, supaya candle tidak tampak kecil.

UKURAN DESAIN (piksel logis, jendela 1440):
| Sub tab   | Bar | Candle | Volume (di BAWAH candle) | Panel bawah                  | Total grafik | Padding harga (bawah/atas) |
| Chart     | 60  | 170    | jarak 6, tinggi 30       | -                            | 206          | 10% / 14%                  |
| Stoch RSI | 80  | 170    | jarak 4, tinggi 30       | jarak 10, Stoch RSI 78       | 292          | 6% / 6%                    |
| MACD      | 60  | 160    | -                            | jarak 10, MACD/histogram 100 | 270          | 3% / 3%                    |
Lebar grafik di artboard: Chart dan MACD 428, Stoch RSI 664 (3, 2, dan 3 kartu per baris). Lebar boleh mengikuti jendela; tinggi tetap.
Yang sudah sama dengan desain dan JANGAN diubah: SkalaX (slot = (lebar − 8) / n, badan max(1,6, slot × 0,62), sumbu 1 px), padding Chart 10%/14%, padding Stoch RSI 6%, tebal garis indikator.

TUGAS (satu commit "tk12: grafik Teknikal sebesar desain"):
1. Cek git status. Yang wajar: perubahan dan file baru di docs/teknikal-edukasi/, dan flutter_01.png (jangan dikomit). Selain itu berhenti dan tanya.
2. Salin ketiga JSON dari docs/teknikal-edukasi/aset-contoh/ ke assets/teknikal/ (salin file, jangan sunting tangan).
3. Model dan parser: terima garisLevel.sisiLabel (wajib, nilai "kiri" atau "kanan"; nilai lain galat parse seperti field lain).
4. UkuranGrafik: ganti jadi tinggiCandle, jarakVolume, tinggiVolume, jarakBawah, tinggiBawah per tabel di atas. Volume digambar di bawah area candle (y mulai tinggiCandle + jarakVolume), bukan di dalamnya. total = candle (+ jarakVolume + volume) (+ jarakBawah + panel bawah). Perbarui komentar dan semua pemakai (atasBawah, posisi volume, panel Stoch dan MACD, deteksi label di bawah).
5. Padding harga MACD dan histogram 3%/3%. Chart dan Stoch RSI tetap.
6. Painter Chart: label garisLevel mengikuti sisiLabel: "kiri" di x = 3 rata kiri, "kanan" rata kanan di x = lebar − 3.
7. Cek ukuran:
   - tes satuan: UkuranGrafik.untuk(...).total = 206, 292, 270 dan tinggi area candle 170, 170, 160;
   - widget test di jendela 1440×900: catat lebar grafik kartu per sub tab. Targetnya Chart dan MACD minimal 420, Stoch RSI minimal 650 (padding halaman app sedikit berbeda dari artboard, jadi tidak harus persis 428/664). Bila ada panel lain di samping sehingga target tidak tercapai, jangan ubah tata letak halaman: laporkan lebar sebenarnya.
8. Perbarui tes yang bergantung pada ukuran, jumlah bar, atau label level. Golden yang memuat tab Teknikal boleh diperbarui hanya untuk perubahan ini; sebutkan di laporan.
9. flutter analyze bersih dan flutter test hijau. Bila gagal, ulang hanya tes yang gagal; suite lengkap sekali di akhir.
10. Commit "tk12: grafik Teknikal sebesar desain" (termasuk docs/teknikal-edukasi/).

BATASAN: sama seperti prompt awal (docs/teknikal-edukasi/prompt-mulai-claude-cli.md). Jangan ubah rumus indikator, jangan tambah paket, warna hanya lewat ZyColors, jangan push.
Bila dokumen berbeda dari kode, berhenti dan laporkan.

LAPOR SINGKAT: apa yang diubah, tinggi area candle sebelum dan sesudah per sub tab, lebar grafik di jendela 1440, jumlah tes, golden yang diperbarui, dan perbedaan yang masih ada dengan artboard 7b sampai 7e (bila ada).
```
