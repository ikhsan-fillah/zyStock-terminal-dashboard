/// Aturan riwayat harga untuk saham watchlist. Murni Dart, tanpa Flutter.
library;

/// Jumlah bar minimum agar chart dan model ML bisa jalan. Dari kontrak data:
/// model butuh sekitar 60 bar; 2 tahun lebih aman untuk prediksi.
const int minimumBarRiwayat = 60;

/// Batas saham watchlist yang boleh ikut koleksi broker (PUTUSAN; dinaikkan dari 7 ke 10 oleh Ikhsan 22 Des 2026).
const int maksBrokerWatchlist = 10;

/// WL4. Pesan bila saham Broker ditolak karena batas [maksBrokerWatchlist]
/// tercapai, oleh app maupun oleh database.
const String pesanBatasB =
    'Batas B $maksBrokerWatchlist sudah tercapai. Lepas B pada saham lain dulu.';

/// Status riwayat harga sebuah saham.
enum StatusRiwayat {
  /// Riwayat cukup untuk chart dan prediksi.
  cukup,

  /// Riwayat kurang dari [minimumBarRiwayat]; butuh backfill.
  backfill,
}

/// Menentukan status riwayat. Acuan utama [nBars] dari `v_price_freshness`;
/// bila view tak punya baris untuk kode itu, dipakai [jumlahBar] (bar yang
/// berhasil dimuat). Keduanya null berarti belum diketahui (hasil null), supaya
/// baris yang masih memuat tidak salah ditandai backfill.
StatusRiwayat? statusRiwayat({int? nBars, int? jumlahBar}) {
  final n = nBars ?? jumlahBar;
  if (n == null) return null;
  return n < minimumBarRiwayat ? StatusRiwayat.backfill : StatusRiwayat.cukup;
}

/// Kalimat permintaan backfill yang disalin pengguna ke thread ML. Aplikasi
/// TIDAK memanggil fungsi ingest (butuh kunci admin).
///
/// Q4 disetujui Ikhsan (20 Nov 2026). [kode] dinormalkan ke huruf besar.
String bangunKalimatBackfill(String kode) =>
    'Backfill riwayat harga 5 tahun untuk saham ${kode.trim().toUpperCase()} '
    'di zyStock (mode ingest, range 5y) lalu pastikan ml_cycle dan prediksi '
    'bisa jalan.';

/// Teks "n/7" untuk jumlah saham ikut koleksi broker. [jumlah] null berarti
/// kolom penyimpanan belum ada (Q3), jadi ditulis "-".
String teksBrokerTerpakai(int? jumlah) =>
    '${jumlah ?? '-'}/$maksBrokerWatchlist';
