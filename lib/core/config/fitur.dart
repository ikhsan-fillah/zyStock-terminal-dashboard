/// Penanda fitur yang tidak bisa diturunkan dari database.
library;

/// Apakah pengambilan berita menyala. USULAN (P13, Q8).
///
/// Dinyalakan 24 Nov 2026: pipeline berita baru sudah mengisi `news_item`,
/// `news_ticker`, dan `news_fetch_log`, dan `BeritaRepositoryLive` membacanya
/// (`market_news` lama kosong dan tidak dibaca). Tidak ada kolom di database
/// yang menandai nyala atau mati (permintaan-skema B3), jadi status ini tetap
/// konstanta. Bila `false`, semua panel berita di mode live menampilkan status
/// dimatikan dan aplikasi tidak membaca tabel berita. Mode sample selalu
/// memakai data contoh dan tidak terpengaruh.
const bool beritaDinyalakan = true;
