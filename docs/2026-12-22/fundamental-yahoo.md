# Fundamental Yahoo untuk saham non-broker (22 Des 2026)

PUTUSAN Ikhsan 22 Des 2026 ("setuju"): batas broker_collect 10 (app), fundamental dasar perkiraan dari Yahoo untuk semua saham aktif dengan `broker_collect=false`.

- Edge Function `fundamental-yahoo-ingest` (salinan kode: `fundamental-yahoo-ingest.ts`, dideploy ke Supabase v7). Cron `fundamental-yahoo-daily`, Senin-Jumat 13:25 UTC (20:25 WIB), setelah ingest harga.
- Menulis ke `fundamental_snapshot` dan `fundamental_kuartal` (tanpa perubahan skema). Penanda sumber: `source = 'yahoo-timeseries'` (rupiah) atau `'yahoo-timeseries-kurs'` (laporan USD, nilai buku dikonversi kurs USDIDR). App wajib menampilkan tag "perkiraan" untuk sumber berawalan `yahoo`.
- Disimpan: `eps_ttm` (hanya laporan rupiah), `nilai_buku_per_saham`, `saham_beredar`, `roe_ttm` (pecahan), `der` (kosong untuk sektor Keuangan, USULAN), `dividen_ttm`, `dividen_ex_date`; kuartal: `laba_bersih`, `pendapatan` (rupiah penuh, hanya laporan rupiah).
- PER, PBV, yield, market cap TIDAK disimpan: app hitung dari close `price_history` (PBV = close / nilai_buku_per_saham; null bila nilai buku null atau <= 0).
- Data tidak ada = null ("-"). Dividen 0 hanya bila chart Yahoo berhasil dan tidak ada dividen 1 tahun.
- Hasil run pertama: 145 diminta, 141 tertulis, tanpa data: BAIK, COCO, PADA, PPRI; PBV bisa untuk 138.
- Saham yang pindah ke broker_collect: barisnya tidak lagi diperbarui Yahoo; app harus memilih baris per ticker dengan periode terbaru dan memprioritaskan `stockbit-keystats`.

## Pengaman (v8, 22 Des 2026)
Baris bersumber `stockbit-keystats` TIDAK PERNAH ditimpa Yahoo (snapshot dan kuartal): Yahoo hanya mengisi (ticker, periode) yang belum ada atau sudah bersumber Yahoo; jumlah baris yang dilewati ada di laporan fungsi (`dilewati`). Kejadian awal: run pertama (v7) menimpa 1 baris snapshot dan 5 baris kuartal CBRE yang bersumber Stockbit; CBRE sengaja di luar broker_collect, data lama tidak dipulihkan (putusan Ikhsan 22 Des). App menampilkan sumber, periode, dan tanggal ambil di setiap angka fundamental.
