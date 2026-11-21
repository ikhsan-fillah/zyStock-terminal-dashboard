/// Penanda fitur yang tidak bisa diturunkan dari database.
library;

/// Apakah pengambilan berita menyala. USULAN (P13, Q8).
///
/// Pengambilan berita dimatikan sejak `market-ml` v7 dan tabel `market_news`
/// dikosongkan 18 Nov 2026; tidak ada kolom di database yang menandai hal itu,
/// jadi status "dimatikan" hanya bisa berasal dari konstanta ini. Selama
/// `false`, semua panel berita di mode live menampilkan status dimatikan dan
/// aplikasi tidak membaca `market_news`. Ubah ke `true` setelah pipeline
/// berita jalan dan skemanya ada (permintaan-skema B3). Mode sample selalu
/// memakai data contoh dan tidak terpengaruh.
const bool beritaDinyalakan = false;
