# F2: Fase 2 (jangan dikerjakan sebelum fase 1 selesai)

---

Repo zyStock-terminal-dashboard. Ini daftar, bukan perintah kerja. Rancangan fase 1 ada di `docs/2026-12-07/rangkuman-implementasi-mobile-2026-12-07.md` (fase 2 di bagian 11). Setiap butir butuh keputusan Ikhsan dan tahap tersendiri.

- Chip Fundamental ringkas di Detail (data: `lib/features/fundamental/*`).
- Peta panas dan Pemindai saham lengkap di IHSG.
- Widget layar utama: IHSG dan jumlah analisa perlu keputusan (`home_widget`; tata letak widget harus native, biaya besar).
- Push FCM, hanya bila notifikasi lokal terbukti sering terlambat di uji seminggu. Rekomendasi bila dipilih: topik FCM dengan nama acak, tanpa tulis ke Supabase; Edge Function dikerjakan lewat thread ML.
- Filter sektor IDX-IC (K19) setelah tabel sektor terisi.
- Mode hemat data (prefetch lewat Wi-Fi): ukur pemakaian dulu.
- Getar halus saat crosshair pindah bar.
- Level swing yang disesuaikan tersinkron (butuh tabel baru dan mengubah aturan b).

Dibuang: bagikan analisa, catatan pribadi per saham, pemeriksa pembaruan APK otomatis.
