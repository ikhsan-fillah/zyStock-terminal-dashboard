# Jawaban pertanyaan terbuka (Fase 1)

Diisi Ikhsan. Selama kolom "Jawaban" kosong, statusnya TERBUKA dan kode memakai
USULAN yang tertulis di kolom "Perilaku kode saat ini" (dengan catatan USULAN
di komentar, CLAUDE.md aturan m). Belum ada jawaban yang diisi.

| No | Tahap | Pertanyaan | Perilaku kode saat ini | Jawaban Ikhsan |
|---|---|---|---|---|
| Q10 | P9 | Volume 0 pada IHSG: 9 dari 2.425 bar `^JKSE` bervolume 0. Ditampilkan 0 atau "-"? | Belum diterapkan (dikerjakan di P9). Usulan: untuk indeks (kode berawalan `^`) volume 0 = tidak ada data, "-"; untuk saham 0 tetap 0. `formatLot(0)` saat ini mengembalikan "0". | |
| Q11 | P3 | Tabel fraksi harga IDX (di bawah 200: 1; 200 sampai kurang dari 500: 2; 500 sampai kurang dari 2.000: 5; 2.000 sampai kurang dari 5.000: 10; 5.000 ke atas: 25) sudah sesuai sumber resmi BEI? | Dipakai apa adanya di `lib/core/idx/tick_size.dart` (`tabelTick`) dengan komentar PERLU DICEK. Tabel berasal dari kode mockup, BELUM diverifikasi ke BEI. Dipakai juga oleh generator data contoh. | |
| Q12 | P9 | Apakah harga Yahoo di `price_history` sudah disesuaikan untuk split dan dividen? | Belum diverifikasi (kontrak data). Indikator tidak menyesuaikan harga sendiri. Di P9: tag "CEK AKSI KORPORASI" bila dua bar berurutan berubah > 40% (ambang USULAN). | |

## Keputusan kecil P3 yang perlu disetujui (USULAN)
- `FreshnessStatus.dariViewHarga`: `terlambat` menjadi basi untuk saham IDX, `terlambat` makro dengan `lag_days <= 1` menjadi segar, status tidak dikenal atau null menjadi kosong (bukan segar).
- Volume vs rata-rata 20 hari memakai rata-rata 20 bar TERMASUK bar hari itu (konsisten dengan SMA). Alternatif: 20 hari sebelumnya.
- IHSG ditampilkan 2 desimal dan tidak dibulatkan ke tick.
- Kalimat swing menutup dengan "Simpan hasilnya ke analysis_result." lewat konstanta `targetSimpanSwing` (Q7, PERLU DICEK).
