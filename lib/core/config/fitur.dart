/// Penanda fitur yang tidak bisa diturunkan dari database.
library;

/// Apakah pengambilan berita menyala. USULAN (P13, Q8).
///
/// Dinyalakan atas permintaan Ikhsan (24 Nov 2026) setelah pembacaan berita
/// pindah ke `news_item` dan `news_ticker` (`market_news` lama kosong dan tidak
/// dibaca). Tidak ada kolom di database yang menandai nyala atau mati
/// (permintaan-skema B3), jadi status ini tetap konstanta. Bila `false`, semua
/// panel berita di mode live menampilkan status dimatikan dan aplikasi tidak
/// membaca tabel berita. Mode sample selalu memakai data contoh dan tidak
/// terpengaruh.
const bool beritaDinyalakan = true;

/// Apakah panel Broker flow menyala (USULAN, D3). Tidak ada kolom di database
/// yang menandainya. Bila `false`, panel menampilkan status dimatikan.
const bool brokerFlowDinyalakan = true;

/// Apakah fitur Fundamental menyala (USULAN, D5). Bila `false`, panelnya
/// menampilkan status dimatikan.
const bool fundamentalDinyalakan = true;
