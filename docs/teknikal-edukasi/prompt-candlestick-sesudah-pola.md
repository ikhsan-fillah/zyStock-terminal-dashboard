# Prompt: candlestick dengan 3 bar sesudah pola (27 Nov 2026, sore)

Jalankan sesudah tk20, di cabang fitur/tab-teknikal. Tempel blok di bawah ke Claude CLI.

```
Tab Teknikal, sub tab Candlestick: kartu sekarang menampilkan 3 bar SESUDAH pola (keputusan Ikhsan 27 Nov: "konfirmasi dan gagal"). Artboard 7h di kanvas sudah diperbarui.

YANG SUDAH BERUBAH DI docs/teknikal-edukasi/ (belum dikomit):
- generator/gen_candle.py: 21 bar per kartu (18 konteks dan pola + 3 sesudah; dikurangi dari 30 supaya tidak rapat). Kotak kedua menandai 3 bar sesudah dengan label "sesudah: naik · konfirmasi", "sesudah: turun · gagal", atau "sesudah: datar". Teks kartu ditambah arti pola menurut StockCharts (dictionary dan Introduction to Candlesticks, dibaca 27 Nov) dan kalimat apakah contoh ini searah atau berlawanan. Panel Bukti menjelaskan bahwa 5 searah, 5 berlawanan, 4 datar adalah pilihan contoh, bukan peluang.
- aset-contoh/contoh_candlestick.json dibuat ulang dari generator itu (sudah dicek: hasil generator di laptop identik byte per byte).

TUGAS (satu commit "tk21: candlestick dengan bar sesudah pola"):
1. git status: yang wajar hanya dua file di atas, file prompt ini, dan flutter_01.png (jangan dikomit). Selain itu berhenti dan tanya.
2. Salin docs/teknikal-edukasi/aset-contoh/contoh_candlestick.json ke assets/teknikal/ (salin, jangan sunting).
3. Format JSON tidak berubah (versi 2). Bila ada tes atau kode yang mengandaikan 30 atau 33 bar, atau satu kotak per kartu candlestick, perbarui ke data baru (21 bar, dua kotak). Painter kotak ke-k sudah meletakkan label di baris 13 + 12·k.
4. Tes isi edukasi tetap: tanpa kata beli, jual, target, stop loss, entry, take profit. Kata "konfirmasi" dan "gagal" boleh.
5. flutter analyze bersih, flutter test hijau (ulang hanya yang gagal; suite lengkap sekali di akhir).
6. Jalankan app, buka sub tab Candlestick, bandingkan dengan artboard 7h. Laporkan perbedaan.

BATASAN: sama seperti prompt sebelumnya. Jangan push.
```
