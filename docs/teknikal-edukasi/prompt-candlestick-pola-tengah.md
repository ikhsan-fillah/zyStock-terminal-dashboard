# Prompt tk22: candlestick dengan pola di tengah dan 10 bar sesudah pola (27 Nov 2026, malam)

Jalankan sesudah tk21 (bcd9de5), di cabang fitur/tab-teknikal. Tempel blok di bawah ke Claude CLI.

```
Tab Teknikal, sub tab Candlestick: pola dipindah ke TENGAH kartu dan bar sesudah pola ditambah dari 3 menjadi 10 (Ikhsan 27 Nov: "candlenya di tengah terus kanannya pola lanjutannya", dan sudah disetujui setelah melihat artboard 7h yang baru). Lanjutan tk21.

YANG SUDAH BERUBAH DI docs/teknikal-edukasi/ (belum dikomit):
- generator/gen_candle.py: tetap 21 bar per kartu, tetapi sekarang 11 bar konteks dan pola (pola berakhir di indeks 10) + 10 bar sesudah pola (indeks 11 sampai 20). Kotak pertama = pola, kotak kedua = indeks 11..20 dengan label "sesudah: naik · konfirmasi", "sesudah: turun · gagal", atau "sesudah: datar". Teks kartu menyebut "Sepuluh bar sesudahnya". Pembagian 5 konfirmasi, 5 gagal, 4 datar tetap (pilihan contoh, bukan peluang).
- aset-contoh/contoh_candlestick.json dibuat ulang dari generator itu (sha256 a10f0e4f...; sudah dicek: hasil generator di laptop identik byte per byte).
- prompt-candlestick-sesudah-pola.md ikut tersunting padahal itu catatan tk21. Kembalikan dengan: git checkout -- docs/teknikal-edukasi/prompt-candlestick-sesudah-pola.md

TUGAS (satu commit "tk22: candlestick pola di tengah dan 10 bar sesudah"):
1. git status: sesudah langkah checkout di atas, yang wajar hanya gen_candle.py, contoh_candlestick.json, file prompt ini, dan flutter_01.png (jangan dikomit). Selain itu berhenti dan tanya.
2. Salin docs/teknikal-edukasi/aset-contoh/contoh_candlestick.json ke assets/teknikal/ (salin, jangan sunting). Cek sha256 keduanya sama.
3. Format JSON tidak berubah (versi 2, 21 bar, dua kotak). Perbarui yang mengandaikan 3 bar sesudah pola:
   - test/features/teknikal/model_contoh_v2_test.dart, tes "candlestick: kotak pola lalu kotak 3 bar sesudahnya": kotak sesudah sekarang (11, g.bar.length - 1) dan kotak pola berakhir di 10. Ubah nama tes jadi "... kotak 10 bar sesudahnya". Jangan melonggarkan pemeriksaan lain di tes itu.
   - lib/features/teknikal/README.md: ganti uraian "3 bar sesudah" menjadi "pola di tengah, 10 bar sesudah".
   - Cari sisa angka 18 atau "3 bar" yang terkait candlestick di lib/ dan test/ (grep), lalu sesuaikan. Bila ada kode yang menghitung posisi pola dengan angka tetap, ganti agar membaca kotak dari JSON.
4. Tes isi edukasi tetap: tanpa kata beli, jual, target, stop loss, entry, take profit. Kata "konfirmasi" dan "gagal" boleh.
5. flutter analyze bersih, flutter test hijau (ulang hanya yang gagal; suite lengkap sekali di akhir).
6. Jalankan app, buka sub tab Candlestick, bandingkan dengan artboard 7h (pola di tengah, 10 candle lanjutan di kanan, dua kotak berlabel). Laporkan perbedaan dan lokasi tangkapan layar.

BATASAN: sama seperti prompt sebelumnya (tidak ada Supabase, tidak ada panggilan luar, tidak ada paket baru, warna lewat ZyColors, JSON tidak disunting tangan). Jangan push.

LAPOR SINGKAT: file yang diubah, jumlah tes, sha256 aset, perbedaan dengan artboard 7h.
```
