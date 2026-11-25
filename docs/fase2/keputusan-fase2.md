# Keputusan Fase 2 (Detail tab, Broker flow, Fundamental)

Dokumen spesifikasi di folder ini tidak diedit. Bila berbeda dengan berkas ini, yang berlaku berkas ini.

## PUTUSAN Ikhsan, 25 Nov 2026
- Cabang kerja `fase2/detail-tab`, bercabang dari `fase2/berita-live` (bukan `main`).
- Pesan commit tahap Fase 2: `D1`, `D2`, dan seterusnya (`p18` dan `p19` sudah terpakai 21 Nov). `D1` = P18 di panduan.
- Detail: baris 1 setinggi 830, bilah tab 30, area tab 420. Menggantikan susunan 900/340/380.
- Net per hari tetap empat grafik dan digulir di dalam panel.
- Pada lebar 1280, kolom tengah tab Broker sekitar 264 px diterima.

## USULAN yang dipakai di kode (belum diputuskan)
- Mengganti saham mempertahankan tab. Tab tidak disimpan antar sesi aplikasi, tetapi diingat selama aplikasi terbuka.
- Panah kiri/kanan berpindah tab dan berputar di ujung.
- Tinggi area gambar chart Detail 670 (dulu 740), mengikuti turunnya baris 1.

## Belum diputuskan (dibutuhkan sebelum D2 dan seterusnya)
- Sumber data Broker flow live: `broker_capture_batch` + `broker_summary_row`, atau menunggu B9.
- Broker yang tidak muncul pada satu hari: net 0 atau "-"; perlakuan batch `perlu_cek`.
- Garis Big/Ritel pada hari ketika sebagian anggotanya tidak ada datanya.
- Titik pertama kumulatif: 0 atau net hari pertama.
- `bandar` masuk Big atau tidak; definisi broker "asing" untuk filter.
- Widget Fundamental ringkas: dua status atau lima.
- Definisi irisan donat kepemilikan.
- Tampilan dividen nol, dan perubahan jumlah pemegang (jumlah atau persen).
- "Lihat lengkap" untuk saham tanpa penanda B.
- Penambahan bagian fundamental ke `docs/kontrak-data.md` dan izin baca-saja Supabase.
- Lokasi dokumen `daftar-field-fundamental`, `permintaan-skema-fundamental`, `prosedur_fundamental`, dan draf SQL.
- Apakah tab navigasi Fundamental diaktifkan (mencabut penundaan K13).
