import '../models/news_item.dart';

/// Repositori berita (`news_item` dan `news_ticker`, lihat
/// `docs/kontrak-data.md` bagian 8). Dibuat bertahap (P13).
abstract interface class BeritaRepository {
  /// Berita terbaru, paling banyak [batas]. [kodeSaham] menyaring berita satu
  /// saham lewat `news_ticker`; [kodeIhsgYahoo] berarti berita bertag `IHSG`.
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50});
}
