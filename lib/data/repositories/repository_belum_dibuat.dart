import '../models/news_item.dart';
import 'berita_repository.dart';

/// Kerangka repositori yang BELUM dibuat. Setiap metode melempar
/// [UnimplementedError] dengan pesan yang menyebut tahapnya, bukan
/// mengembalikan data kosong yang menyesatkan.
UnimplementedError _belum(String apa, String tahap, [String? catatan]) =>
    UnimplementedError(
      '$apa belum dibuat (dikerjakan di $tahap).'
      '${catatan == null ? '' : ' $catatan'}',
    );

/// Kerangka [BeritaRepository] live (P13).
class BeritaRepositoryLive implements BeritaRepository {
  /// Membuat kerangka.
  const BeritaRepositoryLive();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) =>
      throw _belum(
        'BeritaRepositoryLive.berita',
        'P13',
        'PERLU SKEMA (Q8): market_news kosong dan tanpa kolom kode saham.',
      );
}

/// Kerangka [BeritaRepository] contoh (P13).
class BeritaRepositoryContoh implements BeritaRepository {
  /// Membuat kerangka.
  const BeritaRepositoryContoh();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) =>
      throw _belum('BeritaRepositoryContoh.berita', 'P13');
}
