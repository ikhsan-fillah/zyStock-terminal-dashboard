# zyStock: keadaan per 25 Des 2026

Repo `zyStock-terminal-dashboard` (app desktop Flutter).

## Selesai
- PR #14 digabung ke `main` (87ce34a): chat Claude desktop (d0 sampai d11), tab Broker (B1, B2), dan kondisi "Jenuh bawah" (J1 sampai J4).
- `.exe` rilis sudah di-build dari commit 8f7aee7. Ikhsan sudah mencoba dan melapor aman, tanpa rincian per butir.
- SQL 025 diterapkan ke Supabase 25 Des (migrasi `025_kondisi_jenuh_harian`), dengan satu perbaikan: tidak membagi dengan harga tutup 0.
  - Tabel `kondisi_jenuh_harian`, pengguna login hanya membaca.
  - Job `kondisi-jenuh-harian` pukul 21.35 WIB, Senin sampai Jumat.
  - Isi pertama: 154 saham, semuanya terhitung; 10 Pantau, 2 Berbalik; data 23 Des.

## Keputusan
- Indikator Jenuh bawah dipertahankan apa adanya. Semua ambang tetap USULAN.
- Ini penanda "layak dilihat", bukan sinyal beli. Menurut rangkuman paket, uji 2010 sampai 2026 rugi setelah biaya (rata-rata -1,20% dan -1,16% per transaksi; 324 kombinasi ambang tidak ada yang untung).
- Tiga hal diterapkan sebagai USULAN (8f7aee7): baca ulang sesudah 21.40, acuan basi tabel IHSG sama dengan tab Detail, "diperbarui hari ini".

## Saran memakai (belum teruji)
Cek berurutan: Berbalik masih berlaku; IHSG tidak turun tajam; broker Big player cenderung beli beberapa hari; bukan saham sepi atau di bawah 100; tidak ada masalah di fundamental dan berita. Tentukan batas rugi sebelum beli, lalu catat hasilnya.

## Dirapikan sesudahnya (cabang fitur/perapian-jenuh-20261225)
- Baris harga di kepala chart yang terlipat pada lebar 1080 px sudah diperbaiki. Tes penuh 3887 lulus, `.exe` di-build ulang.
- Komentar kode tentang SQL 025 diperbarui; berkas SQL dan dokumen dikomit.

## Belum
- Bandingkan kondisi di tab IHSG dengan tab Detail (butir e di `hasil-uji.md`); butir lain belum ditandai satu per satu.
- Cabang perapian belum di-push.
