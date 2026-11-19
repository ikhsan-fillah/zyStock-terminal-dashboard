import '../models/watchlist_item.dart';

/// Repositori watchlist milik pengguna. Baru membaca; menambah dan
/// menonaktifkan baris (satu-satunya penulisan yang diizinkan) dibuat di P7.
abstract interface class WatchlistRepository {
  /// Baris watchlist urut kode. Bawaan hanya yang aktif.
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true});
}
