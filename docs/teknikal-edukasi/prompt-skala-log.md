# Prompt skala harga log tetap di tab Teknikal (27 Nov 2026)

Cara pakai: jalankan SESUDAH commit tk13. Buka terminal di `D:\PROJECT\zystock\zyStock-terminal-dashboard`, jalankan `claude`, lalu tempel blok di bawah.

Latar: di tk12 painter memakai skala harga min-max per kartu (`rentangHarga` + padding). Akibatnya ukuran candle berbeda antar kartu: kartu yang rentang harganya lebar tampak bercandle kecil. Kanvas (artboard 7b sampai 7e) sekarang memakai skala log TETAP, dan JSON membawa nilai skalanya per kartu (`skalaLog`, `tengahLog`; keputusan Ikhsan 27 Nov).

---

```
Tab Teknikal: skala harga log tetap supaya ukuran candle sama di semua kartu (permintaan Ikhsan 27 Nov 2026). Lanjutkan di cabang fitur/tab-teknikal, sesudah tk13.

BACA DULU:
1. CLAUDE.md
2. docs/teknikal-edukasi/rangkuman-desain-tab-teknikal-2026-11-27.md, bagian 8 (riwayat 27 Nov 11.50)
3. docs/teknikal-edukasi/implementasi-tab-teknikal-v2-2026-11-27.md, bagian 1.1 (field baru skalaLog dan tengahLog) dan 4.3 (skala harga)
4. lib/features/teknikal/painter_kartu.dart (SkalaKartu.untuk) dan logika_teknikal.dart (SkalaY, rentangHarga)

YANG BERUBAH DI DOKUMEN DAN ASET (sudah ada di docs/teknikal-edukasi/, belum dikomit):
- Ketiga JSON di docs/teknikal-edukasi/aset-contoh/ dibuat ulang: semua contoh dicari ulang dengan gerak harian yang sama, dan tiap kartu punya skalaLog (double > 0) dan tengahLog (double).
- Generator: skala.py baru; gen7.py, gen_st2.py, gen_macd.py, silang.py memakai skala log tetap.
- Rumus y harga: y(p) = tinggiCandle / 2 − (ln p − tengahLog) / skalaLog × tinggiCandle. App TIDAK menghitung skalaLog dan tengahLog sendiri; ambil dari JSON.

TUGAS (satu commit "tk14: skala harga log tetap"):
1. Cek git status. Yang wajar: perubahan dan file baru di docs/teknikal-edukasi/, dan flutter_01.png (jangan dikomit). Selain itu berhenti dan tanya.
2. Salin ketiga JSON dari docs/teknikal-edukasi/aset-contoh/ ke assets/teknikal/ (salin file, jangan sunting tangan).
3. Model dan parser: skalaLog (wajib, double > 0) dan tengahLog (wajib, double) per kartu. Hilang atau salah tipe = galat parse seperti field lain.
4. Skala harga: buat skala log (mis. SkalaHargaLog dengan y(p) = atas + tinggi / 2 − (ln p − tengahLog) / skalaLog × tinggi) dan pakai di SkalaKartu.untuk untuk panel harga semua jenis kartu (Chart, Stoch RSI, MACD, histogram). Bila perlu, beri SkalaY dan skala log satu antarmuka kecil (mis. `double y(double nilai)`) supaya painter dan crosshair tidak berubah. Hapus padding persen harga dan rentangHarga bila tidak dipakai lagi. Panel volume, Stoch RSI (0 sampai 100), dan MACD (simetris di sekitar nol) TIDAK berubah.
5. Semua yang digambar di panel harga (candle, volume tidak, garis level, garis miring, label, garis divergensi harga, lingkaran crosshair di harga tutup) memakai skala yang sama lewat SkalaKartu.
6. Tes:
   - parser: kartu tanpa skalaLog atau tengahLog gagal parse; skalaLog <= 0 gagal;
   - skala: untuk SEMUA kartu di ketiga aset, y(high) dan y(low) tiap bar berada di dalam 0 sampai tinggiCandle;
   - skala: untuk satu kartu per sub tab, y(close) bar pertama sama dengan rumus di atas (selisih < 0,01 px);
   - perbarui tes lama yang bergantung pada rentangHarga, padding, atau isi aset lama (paritas indikator memakai acuan di JSON baru, jadi tetap harus lulus tanpa diubah rumusnya).
   Golden yang memuat tab Teknikal boleh diperbarui hanya untuk perubahan ini; sebutkan di laporan.
7. flutter analyze bersih dan flutter test hijau. Bila gagal, ulang hanya tes yang gagal; suite lengkap sekali di akhir.
8. Commit "tk14: skala harga log tetap" (termasuk docs/teknikal-edukasi/).

BATASAN: sama seperti prompt awal (docs/teknikal-edukasi/prompt-mulai-claude-cli.md). Jangan ubah rumus indikator, jangan sunting JSON, jangan tambah paket, warna hanya lewat ZyColors, jangan push.
Bila dokumen berbeda dari kode, berhenti dan laporkan.

LAPOR SINGKAT: file yang diubah, jumlah tes, golden yang diperbarui, dan perbedaan yang masih ada dengan artboard 7b sampai 7e (bila ada).
```
