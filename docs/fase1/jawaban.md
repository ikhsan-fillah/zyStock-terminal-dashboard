# Jawaban pertanyaan terbuka (Fase 1)

Diisi Ikhsan. Selama kolom "Jawaban" kosong, statusnya TERBUKA dan kode memakai
USULAN yang tertulis di kolom "Perilaku kode saat ini" (dengan catatan USULAN
di komentar, CLAUDE.md aturan m). Jawaban Q3, Q4, dan aturan hapus saham sudah diisi (20 Nov 2026).

| No | Tahap | Pertanyaan | Perilaku kode saat ini | Jawaban Ikhsan |
|---|---|---|---|---|
| Q3 | P7 | Di mana penanda "B" (ikut koleksi broker, maks. 7) disimpan? | Tombol B nonaktif dengan tooltip; "Broker -/7". Tidak menyimpan ke tabel mana pun. | DISETUJUI (20 Nov 2026): tambah kolom `broker_collect boolean not null default false` lewat thread ML (permintaan-skema B5). |
| Q4 | P7 | Siapa yang memicu backfill 5 tahun untuk saham baru? | Baris "backfill" dan tombol "Salin permintaan backfill"; aplikasi tidak memanggil ingest. | DISETUJUI (20 Nov 2026): tombol salin permintaan. |
| - | P7 | Arti "hapus dari watchlist". | Menonaktifkan baris (`is_active=false`) dengan konfirmasi satu klik. | DISETUJUI (20 Nov 2026): nonaktifkan, bukan hapus baris. |
| Q5 | P11 | Sumber data broker: dari mana "net semua" dan "net asing" per hari, definisi "asing", dan penanda broker asing. | Live: `BrokerRepositoryLive` hanya membaca `broker_daily` (kolom B.6) dan mengembalikan null karena tabel kosong sejak 18 Nov 2026; bila suatu saat ada baris, hanya baris beli/jual yang dikembalikan, net semua, net asing, dan seri 10 hari TIDAK dihitung di klien (rumus milik fungsi Python Ikhsan) sehingga tampil "-". Sample: data contoh deterministik, lima keadaan lewat pemilih debug. Bentuk data (kualitas, net 10 hari, penanda asing) USULAN. Lihat permintaan-skema B4 dan A10. | |
| Q9 | P10 | Arti "benar/menang" pada rekam jejak ML (`outcome_win`). | Aplikasi membaca kolom `outcome_win` dari ML apa adanya (tidak menghitung ulang). Keterangan di tabel riwayat: "menang = hasil bersih setelah biaya 0,4% di atas 0" ditandai USULAN. Permintaan klarifikasi kolom ada di permintaan-skema A9. | |
| Q10 | P9 | Volume 0 pada IHSG: 9 dari 2.425 bar `^JKSE` bervolume 0. Ditampilkan 0 atau "-"? | Diterapkan di P9 sebagai USULAN lewat satu fungsi `volumeBermakna` (belum dijawab Ikhsan): untuk indeks (kode berawalan `^`) volume 0 = tidak ada data, "-"; untuk saham 0 tetap 0. `formatLot(0)` sendiri tetap "0". | |
| Q11 | P3 | Tabel fraksi harga IDX (di bawah 200: 1; 200 sampai kurang dari 500: 2; 500 sampai kurang dari 2.000: 5; 2.000 sampai kurang dari 5.000: 10; 5.000 ke atas: 25) sudah sesuai sumber resmi BEI? | Dipakai apa adanya di `lib/core/idx/tick_size.dart` (`tabelTick`) dengan komentar PERLU DICEK. Tabel berasal dari kode mockup, BELUM diverifikasi ke BEI. Dipakai juga oleh generator data contoh. | |
| Q12 | P9 | Apakah harga Yahoo di `price_history` sudah disesuaikan untuk split dan dividen? | Belum diverifikasi (kontrak data). Indikator tidak menyesuaikan harga sendiri. Diterapkan di P9: tag "CEK AKSI KORPORASI" bila dua bar berurutan berubah > 40% dalam 250 bar terakhir (ambang dan jendela USULAN, `cariLonjakanHarga`). | |

## Keputusan kecil P3 yang perlu disetujui (USULAN)
- `FreshnessStatus.dariViewHarga`: `terlambat` menjadi basi untuk saham IDX, `terlambat` makro dengan `lag_days <= 1` menjadi segar, status tidak dikenal atau null menjadi kosong (bukan segar).
- Volume vs rata-rata 20 hari memakai rata-rata 20 bar TERMASUK bar hari itu (konsisten dengan SMA). Alternatif: 20 hari sebelumnya.
- IHSG ditampilkan 2 desimal dan tidak dibulatkan ke tick.
- Kalimat swing menutup dengan "Simpan hasilnya ke analysis_result." lewat konstanta `targetSimpanSwing` (Q7, PERLU DICEK).
