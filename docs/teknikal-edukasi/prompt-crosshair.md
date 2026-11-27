# Prompt crosshair di tiap kartu tab Teknikal (27 Nov 2026)

Cara pakai: jalankan SETELAH commit tk12 (`prompt-revisi-candle.md`) selesai. Buka terminal di `D:\PROJECT\zystock\zyStock-terminal-dashboard`, jalankan `claude`, lalu tempel blok di bawah.

---

```
Tab Teknikal: crosshair di tiap kartu (permintaan Ikhsan 27 Nov 2026). Lanjutkan di cabang fitur/tab-teknikal, sesudah commit tk12.

BACA DULU:
1. CLAUDE.md
2. docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md, bagian 4.8 (spesifikasi crosshair)
3. lib/features/utama/chart/layer_crosshair.dart dan cara chart_harga.dart memasangnya (MouseRegion, ValueNotifier, RepaintBoundary). Itu pola yang ditiru.
4. lib/features/teknikal/kartu_contoh.dart, painter_kartu.dart (UkuranGrafik, PainterKartu), logika_teknikal.dart (SkalaX, SkalaY)

TUJUAN: Ikhsan bisa mengarahkan mouse ke grafik kartu mana pun dan melihat garis vertikal yang menembus candle, volume, dan panel indikator di bar yang sama, plus angkanya, untuk mengecek kesejajaran harga dengan indikator.

TUGAS (satu commit "tk13: crosshair kartu Teknikal"):
1. Cek git status. Yang wajar: flutter_01.png (jangan dikomit) dan perubahan docs/teknikal-edukasi/ (bagian 4.8, riwayat revisi, file prompt ini). Selain itu berhenti dan tanya.
2. Ambil peta koordinat dari satu sumber. SkalaX dan SkalaY yang dipakai PainterKartu juga dipakai lapisan crosshair (jangan hitung ulang rumusnya di tempat lain). Bila perlu, pisahkan pembuatan skala ke fungsi kecil yang dipanggil keduanya.
3. Lapisan crosshair baru (mis. lib/features/teknikal/layer_crosshair_kartu.dart):
   - painter dengan repaint: ValueNotifier<int?> indeks bar (null = tidak ada hover);
   - garis vertikal putus-putus 3/2 tebal 1 di pusat bar, setinggi UkuranGrafik.total;
   - lingkaran kosong r 3,2 garis 1,3 di harga tutup, dan di nilai indikator (Stoch RSI: %K; MACD: garis MACD; kartu histogram saja: histogram). Chart tanpa lingkaran kedua. Nilai null: lingkaran kedua tidak digambar.
   - Tanpa garis horizontal, tanpa tooltip.
4. Kartu: MouseRegion di atas grafik (onHover menghitung indeks dari dx lewat SkalaX dan dijepit 0..n−1, onExit set null), lapisan crosshair di RepaintBoundary sendiri di atas PainterKartu, di dalam ExcludeSemantics. Gerak mouse tidak boleh membangun ulang kartu atau menggambar ulang PainterKartu.
5. Baris info di kepala kartu, rata kanan sejajar judul, font angka (ZyText mono yang sudah ada) 10,5, lewat ValueListenableBuilder:
   - Chart: "Hari i  B …  T …  R …  P …"
   - Stoch RSI: "Hari i  P …  %K …  %D …"
   - MACD/histogram: "Hari i  P …  MACD …  Sinyal …  Hist …"
   Hari mulai 1. Harga dan MACD 2 desimal, %K/%D 1 desimal, pakai formatDesimal dari lib/core/format/format_angka.dart (minus "−", null "-"). Tinggi kepala kartu tetap saat baris info kosong.
6. Warna hanya lewat ZyColors: garis pakai token terdekat dengan #C5D3E3 (bila tidak ada, ZyColors.dim seperti crosshair Utama), lingkaran pakai token teks paling terang. Sebutkan token yang dipilih di laporan.
7. Tes:
   - widget test: hover di tengah grafik satu kartu per sub tab, baris info berisi teks yang diharapkan (hitung dari data JSON aset), onExit mengosongkan;
   - tes satuan: indeks dari dx (tepi kiri, tepi kanan, di luar dijepit) dan x garis sama dengan SkalaX pusat bar;
   - tes bahwa hover tidak memicu build ulang TampilanKartuContoh (mis. hitung build) bila mudah; bila tidak mudah, lewati dan sebutkan.
   Golden tidak perlu diubah (crosshair tidak tampil tanpa hover). Bila ada golden yang berubah, berhenti dan laporkan.
8. flutter analyze bersih dan flutter test hijau. Bila gagal, ulang hanya tes yang gagal; suite lengkap sekali di akhir.
9. Commit "tk13: crosshair kartu Teknikal" (termasuk docs/teknikal-edukasi/ yang berubah).

BATASAN: sama seperti prompt awal (docs/teknikal-edukasi/prompt-mulai-claude-cli.md). Jangan ubah rumus indikator, jangan sunting JSON, jangan tambah paket, warna hanya lewat ZyColors, teks antarmuka Bahasa Indonesia, jangan push.
Bila dokumen berbeda dari kode, berhenti dan laporkan.

LAPOR SINGKAT: file yang diubah atau ditambah, token warna yang dipilih, jumlah tes, dan perbedaan dengan artboard 7e di kanvas (bila ada).
```
