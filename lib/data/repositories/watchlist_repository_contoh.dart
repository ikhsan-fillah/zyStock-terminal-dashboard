import '../models/watchlist_item.dart';
import 'watchlist_repository.dart';

/// Implementasi contoh [WatchlistRepository]: empat saham tetap (sama dengan
/// watchlist aktif di kontrak data), tanpa jaringan.
class WatchlistRepositoryContoh implements WatchlistRepository {
  /// Membuat repositori contoh.
  const WatchlistRepositoryContoh();

  static const List<WatchlistItem> _item = [
    WatchlistItem(id: 'contoh-1', ticker: 'BBCA', isActive: true),
    WatchlistItem(id: 'contoh-2', ticker: 'CUAN', isActive: true),
    WatchlistItem(id: 'contoh-3', ticker: 'DOOH', isActive: true),
    WatchlistItem(id: 'contoh-4', ticker: 'MMIX', isActive: true),
  ];

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async =>
      hanyaAktif ? _item.where((e) => e.aktif).toList() : List.of(_item);
}
