# Z1. Analyze dan semua tes, dicatat dulu

Pertama kalinya analyze dan tes dijalankan. Tujuannya daftar kegagalan yang lengkap, bukan perbaikan sambil jalan.

1. `flutter pub get`, lalu `flutter analyze > build/z1-analyze.txt`. Baca berkasnya, jangan menjalankan ulang hanya untuk membaca.
2. Bila ada **error** (bukan warning atau info), betulkan dulu sampai error habis, karena tes tidak bisa dikompilasi. Betulkan semua error dalam satu putaran sebelum menjalankan analyze lagi. Warning dan info dicatat saja.
3. Jalankan tes per folder dan simpan keluarannya, tanpa memperbaiki apa pun di antaranya: `test/kebijakan`, `test/core`, `test/data`, `test/features/seluler`, `test/features` lainnya (per subfolder), `test/ui`, `test/desain`, `test/golden`, dan `test/app_smoke_test.dart`. Pakai `--concurrency=2` bila memori kurang.
4. Tulis `hasil-uji.md`: jumlah lulus, gagal, dilewati per folder, lalu tabel kegagalan:

| No | Tes | Pesan singkat | Sebab (dugaan) | Kelompok |
|---|---|---|---|---|

   Kelompok: A salah di kode baru, B tes lama yang memang harus berubah menurut dokumen tahap, C merusak yang sudah jalan, D sudah gagal di `main`. Untuk D buktikan dengan menjalankan tes itu saja pada `9270b8d` di worktree sementara.
5. Komit "z1: daftar hasil uji". Langsung lanjut ke Z2.
