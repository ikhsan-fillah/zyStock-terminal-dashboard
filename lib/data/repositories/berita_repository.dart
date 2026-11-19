import '../models/news_item.dart';

/// Repositori berita (`market_news`). Tabel kosong dan belum punya kolom kode
/// saham/label/ringkasan (Q8). Dibuat bertahap (P13).
abstract interface class BeritaRepository {
  /// Berita terbaru, paling banyak [batas]. [kodeSaham] menyaring berita satu
  /// saham (PERLU SKEMA, Q8: belum ada kolomnya di tabel).
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50});
}
