# Rangkuman: Jenuh bawah dan bagian Broker di HP

Kanvas: https://claude.ai/artifact/RCyifw9n2DmFG3QbHLk3N4 . Gambar tiap keadaan ada di `acuan/` (strip abu-abu "Alat coba" di atas gambar bukan bagian app).

| Artboard | Layar |
|---|---|
| 10a JenuhIhsg | Tab IHSG: penanda di Watchlist saya, chip "Jenuh bawah" di Saring saham |
| 10b JenuhDaftar | Layar Saring saham dengan chip Jenuh bawah |
| 10c JenuhIstilah | Lembar istilah |
| 19a JenuhDetail | Detail saham, pilihan "Jenuh bawah" di Lebih dalam |
| 19b BrokerDetail | Detail saham, bagian Broker ditata ulang |

## Status keputusan
**PUTUSAN**
- 25 Des 2026 13.08 WIB, Ikhsan: "mantap nihh desain setuju semua", untuk lima artboard di atas.
- Dari desktop, tetap berlaku: Jenuh bawah adalah kondisi, bukan sinyal beli, tanpa harga masuk, cut loss, atau target; kalimat JB11 selalu tampil; angka semua saham dihitung server (K3).
- Dock tetap tiga tab.

**USULAN** (dipakai di kode dengan komentar USULAN)
- Semua ambang JB2 sampai JB8.
- Pilihan 5/15/30 hari dengan bawaan 15, tersimpan hanya selama app terbuka.
- Rentang bawaan Big player vs ritel tetap 1M seperti sekarang, dan terpisah dari rentang Broker summary.
- Kapan app mengunduh bar panjang untuk Jenuh bawah (HJ3).

**TERBUKA**
- SQL 025 dilaporkan sudah diterapkan pada 25 Des 2026 dan desktop sudah masuk main (87ce34a). Bila tabelnya kosong atau gagal dibaca, daftar, chip, dan penanda watchlist tetap "-".
- Uji app desktop butir a sampai f dan merge cabang desktop.
- Chat Claude di HP: desainnya belum disetujui dan TIDAK termasuk paket ini.

## Yang perlu diketahui
- Rumusnya sudah ada dan sudah diuji di desktop: `lib/core/pemindai/jenuh_bawah.dart`. HP memakai fungsi yang sama, tidak menulis ulang.
- Chart HP memuat bar bertahap, sedangkan Jenuh bawah butuh paling sedikit 286 bar dan memakai 1.300. Jadi hasilnya diambil dari `hasilJenuhBawahProvider` (lewat `dataChartProvider`), bukan dari bar chart HP.
- Kuning Pantau sama dengan kuning "Perlu keputusan" di HP. Ikhsan sudah diberi tahu dan menyetujui desainnya; ikon dan katanya yang membedakan.
- HP tidak memakai simbol ◇ ◆ ✕, tetapi ikon garis sendiri (lantai support dan jalur harga).

## Hasil uji
Desain dirender di tiap keadaan yang ada di `acuan/`: tidak ada teks rusak atau galat halaman. Harga dan kondisi di gambar asli sampai 23 Des 2026; semua angka broker data contoh. **Belum ada kode HP dan belum diuji di HP sungguhan.**
