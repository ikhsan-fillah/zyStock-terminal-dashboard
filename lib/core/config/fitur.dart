/// Penanda fitur yang tidak bisa diturunkan dari database.
library;

/// Apakah pengambilan berita menyala. Menyala sejak Fase 2 (22 Nov 2026):
/// `news-ingest` berjalan harian lewat pg_cron dan menulis `news_item`,
/// `news_ticker`, dan `news_fetch_log`. Ubah ke `false` bila pengambilan
/// dihentikan lagi; selama `false`, semua panel berita di mode live menampilkan
/// status dimatikan dan aplikasi tidak membaca tabel berita. Mode sample selalu
/// memakai data contoh dan tidak terpengaruh.
const bool beritaDinyalakan = true;
