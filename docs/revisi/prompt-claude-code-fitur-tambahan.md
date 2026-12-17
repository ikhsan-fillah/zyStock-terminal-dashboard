# Prompt awal: fitur tambahan zyStock (Claude Code)

Salin blok di bawah ini ke Claude Code. Jalankan dari folder repo `D:\PROJECT\zystock\zyStock-terminal-dashboard`.

---

Kamu bekerja di repo `zyStock-terminal-dashboard` (Flutter desktop, Windows). Tulis semua teks antarmuka dan komentar penjelas dalam Bahasa Indonesia. Istilah teknis tetap dalam bahasa aslinya.

Tugas ini hanya fitur tambahan hasil revisi desain 21 sampai 22 Nov 2026. Jangan membaca atau mengulang tahapan Fase 1 (P0 sampai P17) kecuali diminta.

## Baca dulu, dalam urutan ini

1. `CLAUDE.md`: aturan tetap. Wajib dipatuhi.
2. `docs/revisi/tahapan-fitur-tambahan.md`: tahapan N1 sampai N12, prasyarat, dan daftar keputusan TERBUKA (K1 sampai K14).
3. `docs/revisi/implementasi-tab-orbit.md`: tahapan tab Orbit T0 sampai T12. Dikerjakan sebagai jalur terpisah dan lebih dulu, sesuai permintaan Ikhsan.
4. `docs/revisi/revisi-app-detail-saham-2026-11-22.md`: rangkuman keputusan desain. Bagian 4n dan 4o adalah ringkasan terbaru. Bila bagian lama bertabrakan dengan 4n, yang berlaku 4n.
5. `docs/kontrak-data.md` dan `docs/permintaan-skema.md`: kontrak data dan permintaan skema yang sudah ada.

## Aturan kerja

- Mulai dari cabang baru dari `main`, misalnya `revisi/fitur-tambahan-2026-11-22`.
- Commit per tahap dengan pesan `N1: ringkasan singkat` (atau `T2: ...` untuk Orbit). Jangan push dan jangan buat PR kecuali Ikhsan memintanya.
- Akhir tiap tahap: `flutter analyze` bersih dan `flutter test` hijau. Saat memperbaiki kegagalan, jalankan ulang hanya tes yang gagal.
- Jangan menulis ke Supabase. Aplikasi hanya membaca, dengan satu pengecualian: kolom `watchlist` (tambah dan nonaktifkan baris milik sendiri). Skema baru (sektor, sinyal, penanda B, dan lainnya) TIDAK dibuat dari repo ini. Tulis kebutuhannya ke `docs/permintaan-skema.md` untuk dibawa ke thread ML.
- Jangan mengarang nama tabel, kolom, fungsi, endpoint, simbol Yahoo, atau paket. Bila nama belum ada di kontrak atau di kode, tulis PERLU DICEK, berhenti, dan tanyakan.
- Setiap aturan berlabel USULAN ditandai komentar `USULAN` di kode dan tidak dianggap final. Setiap butir TERBUKA jangan dipilih sendiri. Tanyakan ke Ikhsan.
- Setiap panel punya lima keadaan: segar, sebagian, basi, kosong, dan dimatikan. Nilai kosong ditulis `-`, bukan 0.
- Naik dan turun selalu disertai ▲ atau ▼, dan tanda `+` atau `−` (U+2212). Warna bukan satu-satunya penanda.
- Jangan tulis kata "bagus" atau "waspada" di UI. Kata itu hanya untuk komentar pengembang bila perlu.
- Angka Indonesia: titik untuk ribuan, koma untuk desimal.
- Jangan memanggil Yahoo, Google News, CNBC, Gemini, atau Anthropic dari kode app.
- Jangan memasukkan `service_role`, kunci Gemini, kunci Claude, kata sandi, atau token ke repo.

## Langkah pertama

1. Baca file di atas. Balas dengan ringkasan 10 baris: apa yang final, apa USULAN, dan apa TERBUKA.
2. Periksa keadaan repo: cabang, `git status`, dan hasil `flutter analyze` dan `flutter test` sebelum perubahan. Laporkan hasilnya apa adanya.
3. Kerjakan tahap N1 (aturan bersama di `lib/core`). Pakai data contoh bila tabel broker masih kosong. Tulis uji dengan contoh dari revisi 4l.
4. Sebelum N3 atau N5, tanyakan jawaban Ikhsan untuk K1, K3, K5, dan K7 di `docs/revisi/tahapan-fitur-tambahan.md`. Jangan mengambil keputusan itu sendiri.

Jika konteks sudah terlalu panjang, boleh mulai di chat baru; Ikhsan akan membuatkan prompt lanjutannya.
